class_name RoomFactRules
extends RefCounted

const SCHEMA: int = 1
const DIRECTIONS: Array[String] = ["west", "north", "east", "south", "up", "down"]

static func all_of(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var rooms: Dictionary = {}
	for key: Variant in catalogue.rooms:
		var id: String = str(key)
		rooms[id] = room_of(catalogue, overlay, id)
	return {"schema": SCHEMA, "rooms": rooms}

static func room_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	var patch: Dictionary = overlay.resolve(catalogue, id)
	var terrain: String = str(catalogue.field(id, "terrain", "FIELD"))
	var wears: Dictionary = KitFace.room_kit(catalogue, overlay, id, patch, str(patch.get("masonry", CaveRule.default_family(terrain))))
	var exits: Dictionary = {}
	var own: Dictionary = catalogue.rooms[id].get("exits", {})
	for direction: String in DIRECTIONS:
		if own.has(direction):
			exits[direction] = exit_of(catalogue, id, direction, own[direction])
	return {
		"indoor": MapPresentation.is_indoor(catalogue, overlay, id),
		"sky": RoomSky.sky_of(catalogue, overlay, id),
		"look_sky": RoomSky.look_sky_of(catalogue, overlay, id),
		"deathtrap": MapPresentation.is_deathtrap(catalogue, id),
		"built": MapPresentation.built_room(catalogue, overlay, id),
		"house_inside": Settlements.house_inside(catalogue, overlay, [id]),
		"kit": str(wears.get("kit", "")),
		"kit_roofed": bool(wears.get("roofed", false)),
		"exits": exits,
	}

static func exit_of(catalogue: MapCatalogue, id: String, direction: String, entry: Dictionary) -> Dictionary:
	var named: Dictionary = MapPresentation.named_door(catalogue, id, direction, entry)
	return {
		"visible": MapPresentation.visible_exit(entry),
		"secret": MapPresentation.secret_door(entry),
		"seamless": MapPresentation.seamless_door(entry),
		"delayed": MapPresentation.delayed_door(entry),
		"label": MapPresentation.door_label(named),
	}
