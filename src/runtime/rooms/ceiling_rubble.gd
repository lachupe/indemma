extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")

const CEILINGS: String = "res://data/house_kit/ceilings.json"
const PLACE_RUBBLE: StringName = &"ceiling_place_rubble"

static func rubble_room(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	LapSpy.lap("ceiling_rubble:7")
	var held: Dictionary = TypedRead.dict(JsonFile.fixed(CEILINGS), "stone_picture")
	LapSpy.lap("ceiling_rubble:8")
	return rubble_kit(BakedRooms.word(catalogue, id, "kit")) or _walls(catalogue, overlay, id) in TypedRead.arr(held, "rubble_walls")

static func rubble_kit(kit: String) -> bool:
	LapSpy.lap("ceiling_rubble:11")
	for word: String in TypedRead.arr(TypedRead.dict(JsonFile.fixed(CEILINGS), "stone_picture"), "rubble_kits"):
		LapSpy.lap("ceiling_rubble:12")
		if kit.contains(word):
			LapSpy.lap("ceiling_rubble:13")
			return true
	LapSpy.lap("ceiling_rubble:14")
	return false

static func place_rubble(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName) -> bool:
	LapSpy.lap("ceiling_rubble:17")
	var kept: Variant = catalogue.derived_get(PLACE_RUBBLE, space)
	LapSpy.lap("ceiling_rubble:18")
	if kept is bool:
		LapSpy.lap("ceiling_rubble:19")
		return kept
	LapSpy.lap("ceiling_rubble:20")
	var rubble := 0
	LapSpy.lap("ceiling_rubble:21")
	var read := 0
	LapSpy.lap("ceiling_rubble:22")
	for room: String in SpaceRead.members_of(catalogue.layout, space):
		LapSpy.lap("ceiling_rubble:23")
		if not _walls(catalogue, overlay, room).is_empty() or not BakedRooms.word(catalogue, room, "kit").is_empty():
			LapSpy.lap("ceiling_rubble:24")
			read += 1
			LapSpy.lap("ceiling_rubble:25")
			rubble += int(rubble_room(catalogue, overlay, room))
	LapSpy.lap("ceiling_rubble:26")
	var most: bool = rubble * 2 > read
	LapSpy.lap("ceiling_rubble:27")
	catalogue.derived_set(PLACE_RUBBLE, space, most)
	LapSpy.lap("ceiling_rubble:28")
	return most

static func _walls(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	LapSpy.lap("ceiling_rubble:31")
	return TypedRead.text(TypedRead.dict(overlay.resolve(catalogue, id), "materials"), "walls")
