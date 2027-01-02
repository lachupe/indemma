class_name MusicPlayer
extends Node

const KEPT_TRACKS: int = 3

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
	track.kept = KEPT_TRACKS
	add_child(track)

static func track_of(catalogue: MapCatalogue, id: String) -> String:
	if catalogue == null or id.is_empty() or not catalogue.room_table.has(id):
		return ""
	return ZoneBook.key_of(catalogue.field(id, "area"))

func path_of(key: String) -> String:
	var game: String = ports.map.zones.music_path(key) if ports.map.zones != null else ""
	if engine.settings.choice(SoundSettings.MUSIC_SOURCE) != SoundSettings.MUSIC_MINE:
		return game
	var own: PlayerSounds = engine.catalogue().own
	if not own.zone_path(key).is_empty():
		return own.zone_path(key)
	return game if not game.is_empty() else own.default_path()

func wanted(here: String) -> String:
	if engine.settings.choice(SoundSettings.MUSIC_SOURCE) == SoundSettings.MUSIC_NONE:
		return ""
	var key: String = track_of(map, here)
	if key.is_empty():
		return ""
	var path: String = path_of(key)
	var held: String = track.holding_path(path)
	if not held.is_empty():
		return held
	if engine.settings.choice(SoundSettings.MUSIC_SOURCE) == SoundSettings.MUSIC_MINE:
		var fallback: String = engine.catalogue().own.default_path()
		if not fallback.is_empty() and path == fallback:
			return PlayerSounds.DEFAULT
	return key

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
		track.fade.want(wanted(here))
	var off: bool = not engine.settings.on(SoundSettings.MUSIC_ON) or engine.settings.on(SoundSettings.MUTE)
	track.tick(delta, engine.settings.level(SoundSettings.MUSIC_FADE), 1.0, off)
