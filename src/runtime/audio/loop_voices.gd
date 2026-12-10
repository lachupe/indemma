class_name LoopVoices
extends Node

class FileRead:
	var path: String = ""
	var slot: int = -1
	var task: int = -1
	var stream: AudioStream = null

var fade: MusicFade = MusicFade.new()
var voices: Array[AudioStreamPlayer] = []
var pending: Array[String] = []
var starts: Array[float] = []
var reads: Array[FileRead] = []
var path_of: Callable
var gain_of: Callable

func _init(engine: SoundEngine, bus: StringName, label: String, paths: Callable, gains: Callable = Callable()) -> void:
	name = label
	path_of = paths
	gain_of = gains
	for index: int in fade.slots.size():
		var voice: AudioStreamPlayer = engine.stream_voice(bus)
		voice.name = "Voice%d" % index
		voices.append(voice)
		pending.append("")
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
	if path.is_empty():
		fade.loaded(order.slot, false)
		return
	starts[order.slot] = order.at
	pending[order.slot] = path
	if path.begins_with("res://"):
		KitLoad.late(path, arrived.bind(order.slot, path))
		return
	var read := FileRead.new()
	read.path = path
	read.slot = order.slot
	read.task = Workers.start(LoopVoices.read_file.bind(read))
	reads.append(read)

static func read_file(read: FileRead) -> void:
	read.stream = AudioStreamMP3.load_from_file(read.path)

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
		arrived(read.stream, read.slot, read.path)
	reads = out

func arrived(got: Resource, index: int, path: String) -> void:
	if pending[index] != path:
		return
	pending[index] = ""
	begin(index, got as AudioStream)

func begin(index: int, stream: AudioStream) -> void:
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
	if not pending[order.slot].is_empty():
		if pending[order.slot].begins_with("res://"):
			KitLoad.release(pending[order.slot])
		pending[order.slot] = ""
	elif voice.stream != null:
		fade.keep(order.key, voice.get_playback_position())
	voice.stop()
	voice.stream = null
