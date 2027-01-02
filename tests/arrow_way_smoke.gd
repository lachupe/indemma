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

	var arrow_down: Dictionary = {"at": [4.45, 0.0], "facing": 90.0, "way": "ladder", "facing_way": "arrow", "drawn_here": false, "column": "117903"}
	var encoded: Dictionary = WayRecords.encode("down", arrow_down)
	check(encoded.has("opening_off") and encoded.has("arrow_off") and not encoded.has("footprint_off"),
		"An arrow-only down record carries opening_off and arrow_off without footprint_off")

	var deck: MapRoomView = room_with_down("118101", arrow_down, catalogue, true)
	check(RoomExits.stair_hole(deck).has_area(), "A tree deck arrow-only way down cuts its floor opening")
	check(deck.find_child(RoomExits.WAY_ARROW + "down", true, false) != null, "The tree deck keeps its down arrow glyph")
	var deck_way: Node = deck.find_child("Way", true, false)
	check(deck_way != null and deck_way.get_node_or_null("Timber") != null and deck_way.get_node_or_null("Dark") == null
			and deck_way.get_node_or_null("Well") == null,
		"A tree deck arrow-only way down draws a timber frame without a dark shaft blocking the climb below")
	deck.free()

	var column_indoor: MapRoomView = room_with_down("102815", {"at": [0.0, 0.0], "facing": 180.0, "way": "stairs", "way_material": "stone",
		"facing_way": "arrow", "drawn_here": false, "column": "102814"}, catalogue, false)
	check(RoomExits.stair_hole(column_indoor).has_area(), "A linked indoor arrow-only way down cuts its floor opening")
	var col_way: Node = column_indoor.find_child("Way", true, false)
	check(col_way != null and col_way.get_node_or_null("Well") != null and col_way.get_node_or_null("Dark") == null,
		"A linked indoor arrow-only way down draws an open-bottom collar without a dark cap over the room below")
	column_indoor.free()

	var side_by_side: MapRoomView = room_with_down("60219", {"at": [-4.2, -2.4], "facing": 180.0, "way": "stairs", "way_material": "stone",
		"facing_way": "arrow", "drawn_here": false}, catalogue, false)
	check(RoomExits.stair_hole(side_by_side).has_area(), "A side-by-side arrow-only way down cuts its floor opening")
	var side_way: Node = side_by_side.find_child("Way", true, false)
	check(side_way != null and side_way.get_node_or_null("Well") != null and side_way.get_node_or_null("Dark") != null,
		"A side-by-side arrow-only way down draws a full dark shaft so no void shows through the floor")
	side_by_side.free()

	var shelled: MapRoomView = room_with_down("60219s", {"at": [-4.2, -2.4], "facing": 180.0, "way": "stairs", "way_material": "stone",
		"facing_way": "arrow", "drawn_here": false, "shell_cut": true}, catalogue, false)
	var shell_way: Node = shelled.find_child("Way", true, false)
	check(shell_way != null and shell_way.get_child_count() == 0,
		"A shell_cut arrow-only way down leaves the cave shell as the one drawer of its opening")
	shelled.free()

	check(_script_errors.count == 0, "The ceilings and hatches build without script errors")
	end_test(1 if failed else 0)

func room_with_down(id: String, anchor: Dictionary, catalogue: MapCatalogue, is_aloft: bool) -> MapRoomView:
	var view := MapRoomView.new()
	view.id = id
	view.aloft = is_aloft
	view.sky = BakedRooms.OPEN if is_aloft else BakedRooms.ROOFED
	view.trim = view.make_material(Color.BROWN)
	view.room_build = RoomBuild.new(catalogue, null)
	view.vertical_exits = ["down"]
	view.anchors["exit:down"] = anchor
	root.add_child(view)
	view.finish_vertical_exit(view.begin_vertical_exit("down"))
	return view

func room_with_up(id: String, anchor: Dictionary, catalogue: MapCatalogue) -> MapRoomView:
	var view := MapRoomView.new()
	view.id = id
	view.sky = BakedRooms.ROOFED
	view.trim = view.make_material(Color.BROWN)
	view.room_build = RoomBuild.new(catalogue, null)
	view.vertical_exits = ["up"]
	view.anchors["exit:up"] = anchor
	root.add_child(view)
	view.finish_vertical_exit(view.begin_vertical_exit("up"))
	return view

func ceiling_hole(view: MapRoomView) -> Rect2:
	var ceiling: MeshInstance3D = RoomCeiling.build(view)
	check(ceiling != null and ceiling.mesh != null, "The room builds a ceiling mesh")
	if ceiling == null:
		return Rect2()
	var plan: Dictionary = ceiling.get_meta("ceiling_plan")
	ceiling.free()
	return plan["room_hole"]
