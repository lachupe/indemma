class_name LoopVoices
extends Node

class FileRead:
	var ticket: SoundEngine.Request
	var task: int = -1
	var stream: AudioStream = null

var owner_engine: SoundEngine
var fade: MusicFade = MusicFade.new()
var voices: Array[AudioStreamPlayer] = []
var pending: Array[SoundEngine.Request] = []
var starts: Array[float] = []
var reads: Array[FileRead] = []
var path_of: Callable
var gain_of: Callable

func _init(engine: SoundEngine, bus: StringName, label: String, paths: Callable, gains: Callable = Callable()) -> void:
	owner_engine = engine
	name = label
	path_of = paths
	gain_of = gains
	for index: int in fade.slots.size():
		var voice: AudioStreamPlayer = engine.stream_voice(bus)
		voice.name = "Voice%d" % index
		voices.append(voice)
		pending.append(null)
		starts.append(0.0)
		add_child(voice)

func settled() -> bool:
	return fade.slots.all(func(slot: MusicFade.Slot) -> bool: return not slot.loading)

func tick(delta: float, fade_seconds: float, scale: float, paused: bool) -> void:
	take_reads()
	for order: MusicFade.Order in fade.step(delta, fade_seconds):
		if order.verb == MusicFade.LOAD:
			start(order)
		else:
			stop(order)
	for index: int in voices.size():
		var key: String = fade.slots[index].key
		var own: float = TypedRead.num_of(gain_of.call(key)) if gain_of.is_valid() and not key.is_empty() else 1.0
		voices[index].volume_linear = fade.gain(index) * scale * own
		voices[index].stream_paused = paused

func start(order: MusicFade.Order) -> void:
	var path: String = str(path_of.call(order.key))
	starts[order.slot] = order.at
	var ticket := owner_engine.request(order.key, path, arrived.bind(order.slot))
	pending[order.slot] = ticket
	if path.is_empty() or path.begins_with("res://"):
		owner_engine.read_audio(ticket)
		return
	var read := FileRead.new()
	read.ticket = ticket
	read.task = Workers.start(LoopVoices.read_file.bind(read))
	reads.append(read)

static func read_file(read: FileRead) -> void:
	if FileAccess.file_exists(read.ticket.path):
		read.stream = AudioStreamMP3.load_from_file(read.ticket.path)

func take_reads() -> void:
	if reads.is_empty():
		return
	var out: Array[FileRead] = []
	for read: FileRead in reads:
		if not Workers.is_done(read.task):
			out.append(read)
			continue
		Workers.wait(read.task)
		Workers.forget(read.task)
		read.ticket.finish(read.stream)
	reads = out

func arrived(stream: AudioStream, index: int) -> void:
	pending[index] = null
	if stream == null:
		fade.loaded(index, false)
		return
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	var voice: AudioStreamPlayer = voices[index]
	voice.stream = stream
	voice.play(starts[index])
	fade.loaded(index, true)

func stop(order: MusicFade.Order) -> void:
	var voice: AudioStreamPlayer = voices[order.slot]
	if pending[order.slot] != null:
		pending[order.slot].cancel()
		pending[order.slot] = null
	elif voice.stream != null:
		fade.keep(order.key, voice.get_playback_position())
	voice.stop()
	voice.stream = null
