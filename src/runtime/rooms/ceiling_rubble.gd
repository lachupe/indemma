extends RefCounted

const CEILINGS: String = "res://data/house_kit/ceilings.json"
const PLACE_RUBBLE: StringName = &"ceiling_place_rubble"

static func rubble_room(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var held: Dictionary = TypedRead.dict(JsonFile.fixed(CEILINGS), "stone_picture")
	return rubble_kit(BakedRooms.word(catalogue, id, "kit")) or _walls(catalogue, overlay, id) in TypedRead.arr(held, "rubble_walls")

static func rubble_kit(kit: String) -> bool:
	for word: String in TypedRead.arr(TypedRead.dict(JsonFile.fixed(CEILINGS), "stone_picture"), "rubble_kits"):
		if kit.contains(word):
			return true
	return false

static func place_rubble(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName) -> bool:
	var kept: Variant = catalogue.derived_get(PLACE_RUBBLE, space)
	if kept is bool:
		return kept
	var rubble := 0
	var read := 0
	for room: String in SpaceRead.members_of(catalogue.layout, space):
		if not _walls(catalogue, overlay, room).is_empty() or not BakedRooms.word(catalogue, room, "kit").is_empty():
			read += 1
			rubble += int(rubble_room(catalogue, overlay, room))
	var most: bool = rubble * 2 > read
	catalogue.derived_set(PLACE_RUBBLE, space, most)
	return most

static func _walls(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	return TypedRead.text(TypedRead.dict(overlay.resolve(catalogue, id), "materials"), "walls")
