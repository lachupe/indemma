class_name MusicPlayer
extends Node

var engine: SoundEngine
var ports: Contexts
var track: LoopVoices
var room: String = ""
var map: MapCatalogue = null

func _init(owner_engine: SoundEngine, contexts: Contexts) -> void:
	name = "Music"
	engine = owner_engine
	ports = contexts
	track = LoopVoices.new(engine, SoundMix.MUSIC, "Track", path_of)
	add_child(track)

static func track_of(catalogue: MapCatalogue, id: String) -> String:
	if catalogue == null or id.is_empty() or not catalogue.rooms.has(id):
		return ""
	return ZoneBook.key_of(catalogue.field(id, "area"))

func path_of(key: String) -> String:
	return ports.map.zones.music_path(key) if ports.map.zones != null else ""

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
		track.fade.want(track_of(catalogue, here))
	var off: bool = not engine.settings.on(SoundSettings.MUSIC_ON) or engine.settings.on(SoundSettings.MUTE)
	track.tick(delta, engine.settings.level(SoundSettings.MUSIC_FADE), 1.0, off)
