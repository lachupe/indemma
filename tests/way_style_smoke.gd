# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

const FIXTURE: String = "res://tests/fixtures/parity/way_style.json"

func hall(id: String, x: int, room: Dictionary, direction: String, target: String) -> Dictionary:
	var words: String = TypedRead.text(room, "description") if room.has("description") else "A place."
	return {"room_id": id, "server_id": "", "name": "Hall " + id, "attributes": {}, "map_position_enu": [x, 0, 0],
		"fields": {"terrain": [TypedRead.text(room, "terrain")], "description": [words]},
		"exits": {direction: {"flags": ["EXIT", "ROAD"], "door_flags": [], "door_name": "", "outgoing": [target], "fields": {}}}}

func check_side(case: Dictionary, road: Dictionary, own: String, partner: String) -> void:
	var name: String = TypedRead.text(case, "name")
	check_eq(TypedRead.text(road, "style"), own, name + ": the way's style")
	check_eq(TypedRead.text(road, "partner_style"), partner, name + ": the style across")
	check(is_equal_approx(TypedRead.num(road, "edge_width"), TypedRead.num(case, "edge_width")), name + ": the width at the side: %s" % [road])

func run() -> void:
	var cases: Array = TypedRead.arr(TypedRead.dict_of(JsonFile.read(FIXTURE)), "cases")
	check(not cases.is_empty(), "the way style fixture has cases")
	for raw: Variant in cases:
		var case: Dictionary = TypedRead.dict_of(raw)
		var west: Dictionary = TypedRead.dict(case, "west_room")
		var east: Dictionary = TypedRead.dict(case, "east_room")
		var map := MapCatalogue.new()
		BakedFixture.bake_input(map)
		map.index_room(hall("1", 0, west, "east", "2"))
		map.index_room(hall("2", 1, east, "west", "1"))
		var overlay: MapOverlay = RoomLook.adopt(MapOverlay.new())
		overlay.set_room_entry("1", TypedRead.dict(west, "patch"))
		overlay.set_room_entry("2", TypedRead.dict(east, "patch"))
		var west_style: String = TypedRead.text(case, "west_style")
		var east_style: String = TypedRead.text(case, "east_style")
		check_side(case, TypedRead.dict(MapPresentation.roads(map, overlay, "1"), "east"), west_style, east_style)
		check_side(case, TypedRead.dict(MapPresentation.roads(map, overlay, "2"), "west"), east_style, west_style)
	if failed:
		end_test(1)
		return
	print("PASS: a way takes the hand's line, then a laid stone floor under a roof, then its terrain")
	end_test(0)
