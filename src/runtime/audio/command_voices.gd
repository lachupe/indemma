class_name CommandVoices
extends Node

const LOOPS: int = 4

enum Start { PLAYING, UNKNOWN, NO_FILE, FULL, SILENT }

var engine: SoundEngine
var sounds: SoundCatalogue
var loops: Dictionary[String, AudioStreamPlayer] = {}
var once: Array[AudioStreamPlayer] = []
var pending: Dictionary[AudioStreamPlayer, String] = {}

func _init(owner_engine: SoundEngine, catalogue: SoundCatalogue = null) -> void:
	name = "Commands"
	engine = owner_engine
	sounds = catalogue if catalogue != null else SoundCatalogue.shipped()

func start(id: String, looped: bool) -> Start:
	if not sounds.has(id):
		return Start.UNKNOWN
	var playable: String = sounds.playable(id)
	if playable.is_empty():
		return Start.NO_FILE
	if engine.silent:
		return Start.SILENT
	if looped and loops.has(id):
		return Start.PLAYING
	if looped and loops.size() >= LOOPS:
		return Start.FULL
	var voice: AudioStreamPlayer = engine.stream_voice(sounds.bus_of(playable))
	voice.name = id.validate_node_name()
	voice.volume_linear = sounds.gain_of(playable)
	voice.set_meta(&"loop", looped)
	voice.set_meta(&"id", id)
	add_child(voice)
	if looped:
		loops[id] = voice
	else:
		once.append(voice)
		voice.finished.connect(func() -> void: drop(voice))
	var path: String = sounds.path_of(playable)
	pending[voice] = path
	KitLoad.request(path)
	poll()
	return Start.PLAYING

func stop(id: String) -> int:
	var stopped: int = 0
	if loops.has(id):
		drop(loops[id])
		stopped += 1
	for voice: AudioStreamPlayer in once.duplicate():
		if voice.get_meta(&"id", "") == id:
			drop(voice)
			stopped += 1
	return stopped

func stop_all() -> int:
	var stopped: int = loops.size() + once.size()
	var all: Array[AudioStreamPlayer] = once.duplicate()
	all.append_array(loops.values())
	for voice: AudioStreamPlayer in all:
		drop(voice)
	return stopped

func looping(id: String) -> bool:
	return loops.has(id)

func sounding(id: String) -> bool:
	return loops.has(id) or once.any(func(voice: AudioStreamPlayer) -> bool: return voice.get_meta(&"id", "") == id)

func drop(voice: AudioStreamPlayer) -> void:
	for id: String in loops.keys():
		if loops[id] == voice:
			loops.erase(id)
	once.erase(voice)
	if pending.has(voice):
		KitLoad.release(pending[voice])
		pending.erase(voice)
	voice.stop()
	voice.queue_free()

func _process(_delta: float) -> void:
	FrameBudget.begin(&"audio.commands")
	if not pending.is_empty():
		poll()
	FrameBudget.end(&"audio.commands")

func poll() -> void:
	KitLoad.poll()
	for voice: AudioStreamPlayer in pending.keys():
		var path: String = pending[voice]
		if KitLoad.reading(path):
			continue
		pending.erase(voice)
		var held: AudioStream = KitLoad.take(path) as AudioStream
		begin(voice, held if held != null else load(path) as AudioStream)

func begin(voice: AudioStreamPlayer, stream: AudioStream) -> void:
	if stream == null:
		drop(voice)
		return
	var own: AudioStream = stream.duplicate() as AudioStream
	var looped: bool = voice.get_meta(&"loop", false)
	if own is AudioStreamOggVorbis:
		(own as AudioStreamOggVorbis).loop = looped
	elif own is AudioStreamMP3:
		(own as AudioStreamMP3).loop = looped
	elif own is AudioStreamWAV:
		(own as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if looped else AudioStreamWAV.LOOP_DISABLED
	voice.stream = own
	voice.play()
