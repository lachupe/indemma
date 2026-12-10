class_name PlaceBed
extends RefCounted

const NEXT_DOOR: float = 0.3
const GLIDE: float = 1.5
const NIGHT_DB: String = "night_db"

class Heard:
	var sound: String = ""
	var share: float = 0.0

	func _init(id: String = "", part: float = 0.0) -> void:
		sound = id
		share = part

var places: Dictionary = {}
var catalogue: SoundCatalogue

func _init(table: Dictionary, sounds: SoundCatalogue) -> void:
	places = TypedRead.dict(table, "places")
	catalogue = sounds

static func shipped(sounds: SoundCatalogue) -> PlaceBed:
	return PlaceBed.new(TypedRead.dict_of(JsonFile.fixed(BedChoice.TABLE)), sounds)

func heard(map: MapCatalogue, id: String) -> Heard:
	if map == null or not map.rooms.has(id):
		return Heard.new()
	var here: String = place_of(map, id)
	if not here.is_empty():
		return Heard.new(here, 1.0)
	var ways: Array = map.exits_of(id).keys()
	ways.sort()
	for way: Variant in ways:
		for there: String in map.known_targets(id, str(way)):
			var beside: String = place_of(map, there)
			if not beside.is_empty():
				return Heard.new(beside, NEXT_DOOR)
	return Heard.new()

func place_of(map: MapCatalogue, id: String) -> String:
	if not map.rooms.has(id):
		return ""
	var key: String = RoomKey.of(map, id, RoomKey.Purpose.PORTABLE)
	return catalogue.playable(str(places[key])) if places.has(key) else ""

func by_night(id: String, daylight: float) -> float:
	return db_to_linear(catalogue.number(id, NIGHT_DB, 0.0) * (1.0 - clampf(daylight, 0.0, 1.0)))
