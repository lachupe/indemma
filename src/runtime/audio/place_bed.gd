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

func heard(map: MapCatalogue, id: String, doors: RoomHearing.DoorStateScript = null, window: MapWindow = null,
		ear: Vector3 = Vector3.ZERO) -> Heard:
	if map == null or not map.room_table.has(id):
		return Heard.new()
	var here: String = place_of(map, id)
	if not here.is_empty():
		return Heard.new(here, 1.0)
	var best := Heard.new()
	var nearest: float = INF
	for there: String in RoomHearing.reached(map, id, doors, 1):
		if there == id:
			continue
		var beside: String = place_of(map, there)
		if beside.is_empty():
			continue
		var distance: float = 0.0
		if window != null and window.is_inside_tree() and window.catalogue == map:
			distance = ear.distance_to(window.to_global(window.center(there)) + Vector3.UP * SoundEngine.HEAD)
		var share: float = NEXT_DOOR * SoundMix.heard(Grid.SIZE, Grid.SIZE * 2.0, distance)
		if share <= 0.0 or distance > nearest or (distance == nearest and beside >= best.sound):
			continue
		nearest = distance
		best = Heard.new(beside, share)
	return best

func place_of(map: MapCatalogue, id: String) -> String:
	if not map.room_table.has(id):
		return ""
	var key: String = RoomKey.of(map, id, RoomKey.Purpose.PORTABLE)
	return catalogue.playable(str(places[key])) if places.has(key) else ""

func by_night(id: String, daylight: float) -> float:
	return db_to_linear(catalogue.number(id, NIGHT_DB, 0.0) * (1.0 - clampf(daylight, 0.0, 1.0)))
