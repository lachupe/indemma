class_name LoopVoices
extends Node

var fade: MusicFade = MusicFade.new()
var voices: Array[AudioStreamPlayer] = []
var pending: Array[String] = []
var starts: Array[float] = []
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

func want(key: String) -> void:
	fade.want(key)

func settled() -> bool:
	return fade.slots.all(func(slot: MusicFade.Slot) -> bool: return not slot.loading)

func tick(delta: float, fade_seconds: float, scale: float, paused: bool) -> void:
	poll()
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
	if not path.begins_with("res://"):
		begin(order.slot, AudioStreamMP3.load_from_file(path))
		return
	KitLoad.request(path)
	pending[order.slot] = path

func poll() -> void:
	KitLoad.poll()
	for index: int in pending.size():
		var path: String = pending[index]
		if path.is_empty() or KitLoad.reading(path):
			continue
		pending[index] = ""
		var stream: AudioStream = KitLoad.take(path) as AudioStream
		begin(index, stream if stream != null else load(path) as AudioStream)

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
		KitLoad.release(pending[order.slot])
		pending[order.slot] = ""
	elif voice.stream != null:
		fade.keep(order.key, voice.get_playback_position())
	voice.stop()
	voice.stream = null
