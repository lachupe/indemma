# tier: fast
extends "res://tests/test_support.gd"

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var failed: bool = false

func run() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.layout = MapLayout.new(catalogue)
	BakedRooms.hold(catalogue, BakedRooms.new())
	catalogue.set_meta(BakedEdges.HELD, BakedEdges.new())
	catalogue.set_meta(&"way_records", WayRecords.new())
	var arrow: Dictionary = {"at": [2.0, 0.0], "way": "trapdoor", "facing_way": "arrow", "drawn_here": false, "to": "2"}
	var drawn: Dictionary = {"at": [2.0, 0.0], "way": "trapdoor", WayShape.REACH: RoomCeiling.standard_edge() + 1.0, "to": "1"}
	var door: Dictionary = {"flags": ["EXIT", "DOOR"]}
	var near: MapRoomView = room_with_up("1", arrow, catalogue)
	check(near.find_child(RoomExits.WAY_ARROW + "up", true, false) != null, "The arrow still marks the way up")
	check(not near.stair_frames.has("up"), "The arrow has no local stair frame")
	check(not ceiling_hole(near).has_area(), "An arrow up leaves the ceiling intact")
	check(WayShape.hatch(arrow, "up").is_empty(), "An arrow up has no hatch placement")
	RoomExits.build_vertical_door(near, catalogue, door, "up")
	check(not near.has_node("Hatch_up"), "An arrow up with a door flag builds no local hatch")
	near.free()

	var across: MapRoomView = room_with_up("2", drawn, catalogue)
	check(ceiling_hole(across).has_area(), "A drawn flight that reaches the ceiling cuts an opening")
	RoomExits.build_vertical_door(across, catalogue, door, "up")
	check(across.has_node("Hatch_up"), "A drawn trapdoor up builds its hatch")
	across.free()
	check(_script_errors.count == 0, "The ceilings and hatches build without script errors")
	end_test(1 if failed else 0)

func room_with_up(id: String, anchor: Dictionary, catalogue: MapCatalogue) -> MapRoomView:
	var view := MapRoomView.new()
	view.id = id
	view.sky = BakedRooms.ROOFED
	view.trim = view.make_material(Color.BROWN)
	view.room_build = RoomBuild.new(catalogue, null)
	view.vertical_exits = ["up"]
	view.anchors["exit:up"] = anchor
	root.add_child(view)
	view.build_vertical_exit("up")
	return view

func ceiling_hole(view: MapRoomView) -> Rect2:
	var ceiling: MeshInstance3D = RoomCeiling.build(view)
	check(ceiling != null and ceiling.mesh != null, "The room builds a ceiling mesh")
	if ceiling == null:
		return Rect2()
	var plan: Dictionary = ceiling.get_meta("ceiling_plan")
	ceiling.free()
	return plan["room_hole"]
