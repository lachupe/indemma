class_name WindowLight
extends RefCounted

enum Use { HOME, SHOP, WATCH, INN }
enum Floor { GROUND, UPPER, GABLE }

const STEPS: Dictionary[Use, Array] = {
	Use.INN: [Vector2(0.95, 1.0), Vector2(0.55, 0.6), Vector2(0.2, 0.4)],
	Use.WATCH: [Vector2(0.8, 0.9), Vector2(0.5, 0.6), Vector2(0.2, 0.4)],
	Use.SHOP: [Vector2(0.75, 0.9), Vector2(0.4, 0.55), Vector2(0.15, 0.4)],
	Use.HOME: [Vector2(0.65, 0.8), Vector2(0.3, 0.5), Vector2(0.12, 0.35)],
}
const RANKED: Array[Use] = [Use.INN, Use.WATCH, Use.SHOP]
const SERVICES: Dictionary[Use, PackedStringArray] = {
	Use.INN: ["inn"],
	Use.WATCH: [],
	Use.SHOP: ["shop", "food shop", "armour shop", "weapon shop", "pet shop", "post", "guild", "scout guild", "mage guild", "cleric guild", "warrior guild", "ranger guild"],
}
const WORDS: Dictionary[Use, PackedStringArray] = {
	Use.INN: ["inn", "tavern", "taphouse", "alehouse", "pub"],
	Use.WATCH: ["guard", "guards", "guardhouse", "barracks", "gatehouse", "watchtower"],
	Use.SHOP: ["shop", "store", "workshop", "forge", "smithy", "bakery", "market"],
}
const TOGETHER: float = 0.75
const INWARD: float = 2.0
const MODEL_UPPER: float = 2.0
const MODEL_GABLE: float = 5.0

static var _letters: RegEx = RegEx.create_from_string("[a-z]+")


static func use_of(catalogue: MapCatalogue, rooms: Array) -> Use:
	var services := PackedStringArray()
	var names := PackedStringArray()
	if catalogue != null:
		for room: String in rooms:
			if catalogue.rooms.has(room):
				services.append_array(BakedRooms.ids(catalogue, room, "services"))
				names.append(RoomWords.name_of(catalogue, room))
	return use_told(services, " ".join(names))


static func use_told(services: PackedStringArray, names: String) -> Use:
	var said := PackedStringArray()
	for word: RegExMatch in _letters.search_all(names.to_lower()):
		said.append(word.get_string())
	for use: Use in RANKED:
		for service: String in SERVICES[use]:
			if services.has(service):
				return use
		for word: String in WORDS[use]:
			if said.has(word):
				return use
	return Use.HOME


static func step_of(use: Use, storey: Floor) -> Vector2:
	var row: Array = STEPS[use]
	return row[storey]


static func floor_of(key: String) -> Floor:
	var head := key.get_slice("/", 0)
	if head == "roof":
		return Floor.GABLE
	return Floor.UPPER if head.begins_with("s") and head.substr(1).is_valid_int() else Floor.GROUND


static func model_floor(above_lowest: float) -> Floor:
	if above_lowest > MODEL_GABLE:
		return Floor.GABLE
	return Floor.UPPER if above_lowest > MODEL_UPPER else Floor.GROUND


static func house_name(crown: Dictionary, fallback: String) -> String:
	var rooms := TypedRead.arr(crown, "rooms")
	return fallback if rooms.is_empty() else str(rooms[0])


static func kit_pane(house: String, use: Use, row: Dictionary) -> Color:
	var key := TypedRead.text(row, "key")
	var at := HouseKitParts.point(row, "origin")
	var within := (at - Vector3.BACK.rotated(Vector3.UP, deg_to_rad(TypedRead.num(row, "yaw"))) * INWARD) / Grid.SIZE
	var room := "%s|%d|%d" % [key.get_slice("/", 0), roundi(within.x), roundi(within.z)]
	var window := "%d|%d" % [roundi(at.x), roundi(at.z)] if key.is_empty() else key.get_base_dir()
	return pane(house, use, floor_of(key), room, window)


static func pane(house: String, use: Use, storey: Floor, room: String, window: String) -> Color:
	var own := _draws("%s|%s|%s|window" % [house, room, window])
	var shared := _draws("%s|%s|room" % [house, room])
	var agrees := own.randf() < TOGETHER
	var alone := own.randf()
	var step := step_of(use, storey)
	var lit := (shared.randf() if agrees else alone) < step.x
	return Color(step.y if lit else 0.0, own.randf(), 0.0, 0.0)


static func _draws(name: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = name.hash()
	return rng
