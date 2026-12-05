class_name BakedRooms
extends RefCounted

const NAME: String = "rooms.json.gz"
const HELD: StringName = &"baked_rooms"
const SIDES: Array[String] = ["west", "north", "east", "south"]
const OFFSETS: Array[Vector3i] = [Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, -1, 0)]
const OPEN: String = "open"
const ROOFED: String = "roofed"
const UNDERGROUND: String = "underground"
const VESSEL: String = "vessel"
const TIMBER: String = "timber"
const ROUGH: String = "rough"
const EARTH: String = "earth"
const CANVAS: String = "canvas"
const LEATHER: String = "leather"
const PIECE_LOOKS: Array[String] = [TIMBER, ROUGH, EARTH, CANVAS, LEATHER]
const PLAIN: Dictionary = {"indoor": false, "sky": OPEN, "look_sky": OPEN, "deathtrap": false, "built": false, "house_inside": false,
	"kit": "", "kit_roofed": false, "exits": {}}
const NO_EXIT: Dictionary = {"visible": false, "secret": false, "seamless": false, "delayed": false, "label": ""}

var rooms: Dictionary = {}

static func of(catalogue: MapCatalogue) -> BakedRooms:
	if catalogue == null:
		return null
	if not catalogue.has_meta(HELD):
		var made := BakedRooms.new()
		var parsed: Variant = WorldPack.cached(BakeFolder.named(NAME))
		if parsed is Dictionary:
			made.rooms = (parsed as Dictionary).get("rooms", {})
		catalogue.set_meta(HELD, made)
	return catalogue.get_meta(HELD) as BakedRooms

static func install(catalogue: MapCatalogue, table: Dictionary) -> BakedRooms:
	var made := BakedRooms.new()
	made.rooms = table.get("rooms", {})
	catalogue.set_meta(HELD, made)
	return made

static func room(catalogue: MapCatalogue, id: String) -> Dictionary:
	var held: BakedRooms = of(catalogue)
	return held.rooms.get(id, PLAIN) if held != null else PLAIN

static func exit(catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	return (room(catalogue, id)["exits"] as Dictionary).get(direction, NO_EXIT)

static func indoor(catalogue: MapCatalogue, id: String) -> bool:
	return bool(room(catalogue, id)["indoor"])

static func sky(catalogue: MapCatalogue, id: String) -> String:
	return str(room(catalogue, id)["sky"])

static func look_sky(catalogue: MapCatalogue, id: String) -> String:
	return str(room(catalogue, id)["look_sky"])

static func deathtrap(catalogue: MapCatalogue, id: String) -> bool:
	return bool(room(catalogue, id)["deathtrap"])

static func built(catalogue: MapCatalogue, id: String) -> bool:
	return bool(room(catalogue, id)["built"])

static func house_inside(catalogue: MapCatalogue, ids: Array) -> bool:
	for id: Variant in ids:
		if bool(room(catalogue, str(id))["house_inside"]):
			return true
	return false

static func kit(catalogue: MapCatalogue, id: String) -> Dictionary:
	var held: Dictionary = room(catalogue, id)
	return {"kit": str(held["kit"]), "roofed": bool(held["kit_roofed"])}

static func visible(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return bool(exit(catalogue, id, direction)["visible"])

static func secret(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return bool(exit(catalogue, id, direction)["secret"])

static func seamless(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return bool(exit(catalogue, id, direction)["seamless"])

static func delayed(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return bool(exit(catalogue, id, direction)["delayed"])

static func label(catalogue: MapCatalogue, id: String, direction: String) -> String:
	return str(exit(catalogue, id, direction)["label"])

static func shown(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return visible(catalogue, id, direction) and not catalogue.discovery.secret_unknown(catalogue, id, direction)

static func opposite(direction: String) -> String:
	return {"west": "east", "east": "west", "north": "south", "south": "north", "up": "down", "down": "up"}.get(direction, "")

static func secret_known(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return secret(catalogue, id, direction) and not catalogue.discovery.secret_unknown(catalogue, id, direction)
