class_name LoopVoices
extends Node

var owner_engine: SoundEngine
var fade: MusicFade = MusicFade.new()
var voices: Array[AudioStreamPlayer] = []
var pending: Array[SoundEngine.Request] = []
var starts: Array[float] = []
var files: Array[String] = []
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
		files.append("")
		add_child(voice)

func holding_path(path: String) -> String:
	if path.is_empty():
		return ""
	for index: int in fade.slots.size():
		if not fade.slots[index].key.is_empty() and files[index] == path:
			return fade.slots[index].key
	return ""

func settled() -> bool:
	return fade.slots.all(func(slot: MusicFade.Slot) -> bool: return not slot.loading)

func tick(delta: float, fade_seconds: float, scale: float, paused: bool) -> void:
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
	files[order.slot] = path
	var ticket := owner_engine.request(order.key, path, arrived.bind(order.slot), path_of.bind(order.key))
	pending[order.slot] = ticket
	owner_engine.read_audio(ticket)

func renew() -> void:
	fade.missing.clear()
	for index: int in voices.size():
		var slot: MusicFade.Slot = fade.slots[index]
		if slot.key.is_empty():
			continue
		stop(MusicFade.Order.new(MusicFade.STOP, index, slot.key))
		slot.key = ""
		slot.level = 0.0
		slot.loading = false
	fade.places.clear()

func arrived(stream: AudioStream, index: int) -> void:
	var ticket: SoundEngine.Request = pending[index]
	pending[index] = null
	if stream == null:
		files[index] = ""
		fade.loaded(index, false)
		return
	if ticket != null:
		files[index] = ticket.path
	SoundEngine.looping(stream, true)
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
	files[order.slot] = ""
	voice.stop()
	voice.stream = null
