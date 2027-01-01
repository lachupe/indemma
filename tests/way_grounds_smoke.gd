# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const PILE_ROOM: String = "119134"
const TOP_ROOM: String = "22650"
const FOOT_ROOM: String = "9108"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_eq(WayGround.named("a pile of rubble rises up"), "rubble", "loose rock under a climb is a rubble slope")
	check_eq(WayGround.named("handholds lead up the rock face"), "rock", "climbing on rock is a face with holds")
	check_eq(WayGround.named("a rope leads up over the rubble"), "", "a named rope stays a rope")
	check_eq(WayGround.named("a hole leads up"), "", "a way nothing is said of stays as it is")
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty():
		print("no --map= given: the map check was skipped")
		end_test(1 if failed else 0)
		return
	check(RoomProps.load_rules(), "Rules load: " + RoomProps.error)
	var loaded: BakedMapLoad.Loaded = open_baked_map(map_path)
	if loaded.error.is_empty():
		check_rooms(loaded.catalogue, loaded.overlay)
	end_test(1 if failed else 0)

func check_rooms(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	check_eq(RockTop.foot_of(catalogue, TOP_ROOM), FOOT_ROOM, "the smaller room on top of a rock stands over its foot room")
	check(RockTop.holds_one(catalogue, FOOT_ROOM), "and the foot room knows the rock stands in it")
	var climbed: MapRoomView = built_view(catalogue, overlay, PILE_ROOM)
	var drawn: Array[Node] = climbed.find_children("StairModel", "MeshInstance3D", true, false)
	check(not drawn.is_empty(), "a climb over a pile of rubble draws a piece, not a bare rope")
	climbed.free()
	var top: MapRoomView = built_view(catalogue, overlay, TOP_ROOM)
	var tors: Array[Node] = top.find_children("RockTor", "MeshInstance3D", true, false)
	check_eq(tors.size(), 1, "the room on the rock draws its rock")
	if tors.size() == 1:
		var tor := tors[0] as MeshInstance3D
		var box: AABB = NatureMeshes.relative_transform(tor, top) * tor.get_aabb()
		var drop: float = catalogue.layout.ground.stand_height(TOP_ROOM) - catalogue.layout.ground.stand_height(FOOT_ROOM)
		check(absf(box.end.y) < 0.05 and absf(box.position.y + drop) < 0.05,
			"the rock reaches from the foot room's floor to the upper floor (%s, drop %.2f)" % [box, drop])
	top.free()

func built_view(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	return view
