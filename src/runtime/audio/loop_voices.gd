class_name LoopVoices
extends Node

const KEPT: int = 8

class Resting:
	var voice: AudioStreamPlayer
	var path: String

	func _init(held: AudioStreamPlayer, file: String) -> void:
		voice = held
		path = file

var owner_engine: SoundEngine
var fade: MusicFade = MusicFade.new()
var voices: Array[AudioStreamPlayer] = []
var pending: Array[SoundEngine.Request] = []
var starts: Array[float] = []
var files: Array[String] = []
var path_of: Callable
var gain_of: Callable
var output: StringName
var kept: int = KEPT
var resting: Dictionary[String, Resting] = {}
var idle: Array[AudioStreamPlayer] = []

func _init(engine: SoundEngine, bus: StringName, label: String, paths: Callable, gains: Callable = Callable()) -> void:
	owner_engine = engine
	name = label
	path_of = paths
	gain_of = gains
	output = bus
	for index: int in fade.slots.size():
		voices.append(empty_voice())
		pending.append(null)
		starts.append(0.0)
		files.append("")

func empty_voice() -> AudioStreamPlayer:
	if not idle.is_empty():
		return idle.pop_back()
	var voice: AudioStreamPlayer = owner_engine.stream_voice(output)
	voice.name = "Voice%d" % get_child_count()
	add_child(voice)
	return voice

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
	if resume(order, path):
		return
	starts[order.slot] = order.at
	files[order.slot] = path
	var ticket := owner_engine.request(order.key, path, arrived.bind(order.slot), path_of.bind(order.key))
	pending[order.slot] = ticket
	owner_engine.read_audio(ticket)

func resume(order: MusicFade.Order, path: String) -> bool:
	if not resting.has(order.key):
		return false
	var held: Resting = resting[order.key]
	resting.erase(order.key)
	if held.path != path or not held.voice.has_stream_playback():
		release(held.voice)
		return false
	idle.append(voices[order.slot])
	voices[order.slot] = held.voice
	files[order.slot] = path
	fade.loaded(order.slot, true)
	return true

func rest(key: String, index: int) -> void:
	var voice: AudioStreamPlayer = voices[index]
	voice.stream_paused = true
	resting[key] = Resting.new(voice, files[index])
	if resting.size() > kept:
		var oldest: String = resting.keys()[0]
		release(resting[oldest].voice)
		resting.erase(oldest)
	voices[index] = empty_voice()

func release(voice: AudioStreamPlayer) -> void:
	voice.stop()
	voice.stream = null
	idle.append(voice)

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
	for held: Resting in resting.values():
		release(held.voice)
	resting.clear()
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
	var voice: AudioStreamPlayer = voices[index]
	voice.stream = SoundEngine.for_playback(stream, true)
	voice.play(starts[index])
	fade.loaded(index, true)

func stop(order: MusicFade.Order) -> void:
	var voice: AudioStreamPlayer = voices[order.slot]
	if pending[order.slot] != null:
		pending[order.slot].cancel()
		pending[order.slot] = null
	elif voice.stream != null:
		fade.keep(order.key, voice.get_playback_position())
		rest(order.key, order.slot)
	files[order.slot] = ""
