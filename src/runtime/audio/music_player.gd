class_name MusicPlayer
extends Node

var engine: SoundEngine
var ports: Contexts
var fade: MusicFade = MusicFade.new()
var voices: Array[AudioStreamPlayer] = []
var pending: Array[String] = []
var starts: Array[float] = []
var abandoned: Array[String] = []
var room: String = ""
var map: MapCatalogue = null

func _init(owner_engine: SoundEngine, contexts: Contexts) -> void:
	name = "Music"
	engine = owner_engine
	ports = contexts
	for index: int in fade.slots.size():
		var voice: AudioStreamPlayer = engine.stream_voice(SoundMix.MUSIC)
		voice.name = "Voice%d" % index
		voices.append(voice)
		pending.append("")
		starts.append(0.0)
		add_child(voice)

static func track_of(catalogue: MapCatalogue, id: String) -> String:
	if catalogue == null or id.is_empty() or not catalogue.rooms.has(id):
		return ""
	return ZoneBook.key_of(catalogue.field(id, "area"))

func _process(delta: float) -> void:
	FrameBudget.begin(&"audio.music")
	tick(delta)
	FrameBudget.end(&"audio.music")

func tick(delta: float) -> void:
	if engine.silent or ports.map.loading():
		return
	var here: String = ports.body_view.body_room
	var catalogue: MapCatalogue = ports.map.catalogue()
	if here != room or catalogue != map:
		room = here
		map = catalogue
		fade.want(track_of(catalogue, here))
	poll()
	for order: MusicFade.Order in fade.step(delta, engine.settings.level(SoundSettings.MUSIC_FADE)):
		if order.verb == MusicFade.LOAD:
			start(order)
		else:
			stop(order)
	var off: bool = not engine.settings.on(SoundSettings.MUSIC_ON) or engine.settings.on(SoundSettings.MUTE)
	for index: int in voices.size():
		voices[index].volume_linear = fade.gain(index)
		voices[index].stream_paused = off

func start(order: MusicFade.Order) -> void:
	var path: String = ports.map.zones.music_path(order.key) if ports.map.zones != null else ""
	if path.is_empty():
		fade.loaded(order.slot, false)
		return
	starts[order.slot] = order.at
	if not path.begins_with("res://"):
		begin(order.slot, AudioStreamMP3.load_from_file(path))
		return
	if ResourceLoader.load_threaded_request(path, "AudioStream") != OK:
		fade.loaded(order.slot, false)
		return
	pending[order.slot] = path

func poll() -> void:
	for index: int in pending.size():
		if not pending[index].is_empty() and not busy(pending[index]):
			var path: String = pending[index]
			pending[index] = ""
			begin(index, ResourceLoader.load_threaded_get(path) as AudioStream)
	for path: String in abandoned.duplicate():
		if not busy(path):
			ResourceLoader.load_threaded_get(path)
			abandoned.erase(path)

static func busy(path: String) -> bool:
	return ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS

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
		abandoned.append(pending[order.slot])
		pending[order.slot] = ""
	elif voice.stream != null:
		fade.keep(order.key, voice.get_playback_position())
	voice.stop()
	voice.stream = null
