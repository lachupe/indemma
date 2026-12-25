# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false


func _initialize() -> void: call_deferred("run")


func built(map: MapCatalogue, overlay: MapOverlay, id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	return view


func run() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "SHALLOW", {}, {"description": "A grassy bank."})
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 0), "SHALLOW", {}, {"description": "The river runs here."})
	map.room_table.set_exit("1", "east", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["2"]})
	map.room_table.set_exit("2", "west", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["1"]})
	overlay.set_room_entry("1", {"water_dry": {"ground": "land", "origin": "reading", "evidence": "a grassy bank"}})
	map.dry_rooms = RoomLook.dry_rooms(overlay)
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	BakedFixture.rooms(map, overlay)
	check_eq(map.field("1", "terrain"), "SHALLOW", "the map still shows MUME's terrain")
	for asked: String in ["1", "2"]:
		var expected: String = "FIELD" if asked == "1" else "SHALLOW"
		check_eq(BakedRooms.water_terrain(map, asked), expected, "room %s: the bake's answer" % asked)
		check_eq(PlaceFloor.water_terrain(map, asked), expected, "room %s: the owner's answer" % asked)
	check_eq(BakedRooms.vector(map, "2", "water_kinds"), Vector4.ZERO, "the river has no water on its dry side")
	var field := GroundField.new(map)
	var dry: MapRoomView = built(map, overlay, "1")
	var wet: MapRoomView = built(map, overlay, "2")
	check_eq(field.water_at(dry, Vector2.ZERO), GroundField.LAND, "the dry room is walked as land")
	check_eq(field.water_at(wet, Vector2.ZERO), GroundField.SHALLOW, "the river beside it is waded")
	print("Dry ground smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
