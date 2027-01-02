class_name MaterialFacts
extends RefCounted

const FLOOR: String = "floor"
const STREET: String = "street"
const CULTURE: String = "culture"
const VARIANT: String = "variant"
const CLOSED: String = "closed"
const WEARS: String = "_wall_kit"
const ROOFED: String = "_roofed"
const LOOK: String = "_look"
const TINT: String = "_tint"
const BY_CULTURE: String = "_by_culture"

static func own_wear(catalogue: MapCatalogue, overlay: MapOverlay, id: String, wall_kit: String, roofed: bool) -> Dictionary:
	var own: Dictionary = with_look(catalogue, id, {}) if overlay.resolve(catalogue, id).get("materials") is Dictionary else {}
	if not wall_kit.is_empty() or roofed:
		own[WEARS] = wall_kit
		own[ROOFED] = roofed
	return own

static func floor_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	var patch: Dictionary = overlay.resolve(catalogue, id)
	var said: Variant = patch.get("materials")
	return {FLOOR: RoomFloors.on_ground(catalogue, id, RoomFloors.of(catalogue, id)), STREET: str(patch.get("street_floor", "")),
		FloorLook.SMOOTH_ROCK: FloorLook.smooth_rock(patch),
		CULTURE: RoomFloors.on_ground(catalogue, id, BakedRooms.word(catalogue, id, "culture")),
		VARIANT: str((said as Dictionary).get("floor_look", "")) if said is Dictionary else "", CLOSED: closed_sides(catalogue, id)}

static func materials_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	if id.is_empty() or not catalogue.room_table.has(id):
		return {}
	var found: Variant = overlay.resolve(catalogue, id).get("materials")
	return with_look(catalogue, id, (found as Dictionary).duplicate()) if found is Dictionary else {}

static func with_look(catalogue: MapCatalogue, id: String, materials: Dictionary) -> Dictionary:
	materials[LOOK] = BakedRooms.word(catalogue, id, "wall_look")
	materials[TINT] = BakedRooms.tint(catalogue, id, "wall_tint")
	materials[BY_CULTURE] = BakedRooms.flag(catalogue, id, "tint_by_culture")
	return materials

static func wearing_of(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> Dictionary:
	var found: Dictionary = {}
	var kit: String = ""
	var roofed: bool = false
	for room: Variant in rooms:
		var id: String = str(room)
		if id.is_empty() or not catalogue.room_table.has(id):
			continue
		var patch: Dictionary = overlay.resolve(catalogue, id)
		if found.is_empty() and patch.get("materials") is Dictionary:
			found = with_look(catalogue, id, {})
		var wears: Dictionary = BakedRooms.kit(catalogue, id)
		var covered: bool = bool(wears["roofed"])
		if kit.is_empty():
			kit = str(wears["kit"])
		roofed = roofed or covered
	if not kit.is_empty() or roofed:
		found[WEARS] = kit
		found[ROOFED] = roofed
	return found

static func closed_sides(catalogue: MapCatalogue, id: String) -> Vector4:
	var exits: Dictionary = catalogue.exits_of(id)
	var sides: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for side: int in range(4):
		sides[side] = 0.0 if exits.has(Grid.SIDES[side]) else 1.0
	return Vector4(sides[0], sides[1], sides[2], sides[3])

static func across_cell_rooms(layout: MapLayout, id: String, cell: Vector3i, beside: Array) -> Array:
	var found: Array = []
	for room: Variant in layout.index_of(layout.frame_of(id)).get(cell, []):
		if room in beside:
			found.append(room)
	return found
