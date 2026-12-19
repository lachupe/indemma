class_name CommandVoices
extends Node

const LOOPS: int = 4
const SHOTS: int = 4

enum Start { PLAYING, LOADING, ZONE, MISSING, UNKNOWN, NO_FILE, FULL, SILENT }

var engine: SoundEngine
var sounds: SoundCatalogue
var loops: Dictionary[String, AudioStreamPlayer] = {}
var once: Array[AudioStreamPlayer] = []
var pending: Dictionary[AudioStreamPlayer, SoundEngine.Request] = {}

func _init(owner_engine: SoundEngine, catalogue: SoundCatalogue = null) -> void:
	name = "Commands"
	engine = owner_engine
	sounds = catalogue if catalogue != null else owner_engine.catalogue()

func start(id: String, looped: bool) -> Start:
	if not sounds.has(id):
		return Start.UNKNOWN
	var recording := engine.recording(sounds, id)
	match recording.kind:
		SoundCatalogue.Recording.Kind.ZONE:
			return Start.ZONE
		SoundCatalogue.Recording.Kind.SILENT:
			return Start.NO_FILE
		SoundCatalogue.Recording.Kind.MISSING:
			return Start.MISSING
	if engine.silent:
		return Start.SILENT
	if looped and loops.has(id):
		return Start.LOADING if pending.has(loops[id]) else Start.PLAYING
	if (looped and loops.size() >= LOOPS) or (not looped and once.size() >= SHOTS):
		return Start.FULL
	var voice: AudioStreamPlayer = engine.stream_voice(sounds.bus_of(recording.id))
	voice.name = id.validate_node_name()
	voice.volume_linear = sounds.gain_of(recording.id)
	voice.set_meta(&"loop", looped)
	voice.set_meta(&"id", id)
	add_child(voice)
	if looped:
		loops[id] = voice
	else:
		once.append(voice)
		voice.finished.connect(func() -> void: drop(voice))
	var ticket := engine.request(id, recording.path, arrived.bind(voice))
	pending[voice] = ticket
	engine.read_audio(ticket)
	if ticket.state == SoundEngine.Request.State.PENDING:
		return Start.LOADING
	return Start.PLAYING if ticket.state == SoundEngine.Request.State.LOADED else Start.MISSING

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

func loading(id: String) -> bool:
	for voice: AudioStreamPlayer in pending:
		if voice.get_meta(&"id", "") == id:
			return true
	return false

func looping(id: String) -> bool:
	return loops.has(id)

func sounding(id: String) -> bool:
	return loops.has(id) or once.any(func(voice: AudioStreamPlayer) -> bool: return voice.get_meta(&"id", "") == id)

func rebus() -> void:
	var all: Array[AudioStreamPlayer] = once.duplicate()
	all.append_array(loops.values())
	for voice: AudioStreamPlayer in all:
		var id: String = str(voice.get_meta(&"id", ""))
		if sounds.yours(id):
			voice.bus = sounds.bus_of(id)

func drop(voice: AudioStreamPlayer) -> void:
	for id: String in loops.keys():
		if loops[id] == voice:
			loops.erase(id)
	once.erase(voice)
	if pending.has(voice):
		pending[voice].cancel()
		pending.erase(voice)
	voice.stop()
	voice.queue_free()

func arrived(stream: AudioStream, voice: AudioStreamPlayer) -> void:
	pending.erase(voice)
	FrameBudget.begin(&"audio.commands")
	begin(voice, stream)
	FrameBudget.end(&"audio.commands")

func begin(voice: AudioStreamPlayer, stream: AudioStream) -> void:
	if stream == null:
		drop(voice)
		return
	var own: AudioStream = stream.duplicate() as AudioStream
	var looped: bool = voice.get_meta(&"loop", false)
	SoundEngine.looping(own, looped)
	voice.stream = own
	voice.play()
