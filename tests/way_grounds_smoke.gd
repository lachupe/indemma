# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const PILE_ROOM: String = "119134"
const TOP_ROOM: String = "22650"
const FOOT_ROOM: String = "9108"
const PIECES: Array[String] = ["way_rubble_climb", "way_rock_face_holds", "way_rock_shaft", "rock_tor_flat_top"]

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
		check_without_pieces(loaded.catalogue, loaded.overlay)
		if PIECES.all(func(piece: String) -> bool: return ImportedPieces.has(piece)):
			check_rooms(loaded.catalogue, loaded.overlay)
	end_test(1 if failed else 0)

func check_without_pieces(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var rows: Dictionary = ImportedPieces.rows()
	var taken: Dictionary = {}
	for piece: String in PIECES:
		if rows.has(piece):
			taken[piece] = rows[piece]
			rows.erase(piece)
	check(RockTop.piece().is_empty(), "no rock is at hand once its row is gone")
	for id: String in [PILE_ROOM, FOOT_ROOM, TOP_ROOM]:
		var view: MapRoomView = built_view(catalogue, overlay, id)
		var places: Dictionary = RoomAnchors.resolve(catalogue, overlay, id, view.vertical_exits)
		for direction: String in view.vertical_exits:
			check_eq(view.anchors["exit:" + direction], places["exit:" + direction], "without the pieces a way lies where it lay")
			check(not RockTop.draws_way(catalogue, id, direction), "without the rock the old way is drawn")
		check_eq(view.find_children("StairModel", "MeshInstance3D", true, false).size() + view.find_children(RockTop.NODE, "MeshInstance3D", true, false).size(), 0,
			"without the pieces nothing new is drawn")
		check(not view.floor_undrawn or view.has_meta(CaveRoomField.META), "without the rock its top keeps its floor")
		view.free()
	rows.merge(taken)

func check_rooms(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	check_eq(RockTop.foot_of(catalogue, TOP_ROOM), FOOT_ROOM, "the smaller room on top of a rock stands over its foot room")
	check_eq(RockTop.top_over(catalogue, FOOT_ROOM), TOP_ROOM, "and the foot room knows the rock stands in it")
	var climbed: MapRoomView = built_view(catalogue, overlay, PILE_ROOM)
	var drawn: Array[Node] = climbed.find_children("StairModel", "MeshInstance3D", true, false)
	check(not drawn.is_empty(), "a climb over a pile of rubble draws a piece, not a bare rope")
	for piece: Node in drawn:
		check(climbed.built_facts.shell_face != null and (piece as MeshInstance3D).material_override == climbed.built_facts.shell_face,
			"the heap wears the rock of its own cave")
	check_mouth(climbed, "StairModel", "up")
	check_open(climbed, "StairModel", RoomGroundFrame.ground_node(climbed).transform * WayShape.point(climbed.anchors["spot:player"]), "the standing place")
	climbed.free()
	var foot: MapRoomView = built_view(catalogue, overlay, FOOT_ROOM)
	var top: MapRoomView = built_view(catalogue, overlay, TOP_ROOM)
	var drop: float = catalogue.layout.ground.stand_height(TOP_ROOM) - catalogue.layout.ground.stand_height(FOOT_ROOM)
	check_eq(top.find_children(RockTop.NODE, "MeshInstance3D", true, false).size(), 0, "the room on the rock leaves its rock to the foot room")
	var tors: Array[Node] = foot.find_children(RockTop.NODE, "MeshInstance3D", true, false)
	check_eq(tors.size(), 1, "the foot room draws the rock")
	check_eq(RockTop.draws_way(catalogue, FOOT_ROOM, "up"), tors.size() == 1, "the rock takes the place of the way up only where it is drawn")
	if tors.size() == 1:
		var tor := tors[0] as MeshInstance3D
		var box: AABB = NatureMeshes.relative_transform(tor, foot) * tor.get_aabb()
		check(absf(box.end.y - drop) < 0.25 and box.position.y < -1.0, "the rock stands in the ground and reaches the upper floor (%s, drop %.2f)" % [box, drop])
		check(tor.material_override == LandRock.skin_of(LandRock.under(foot)), "the rock wears the land's rock")
		check_mouth(foot, RockTop.NODE, "up")
	check(top.floor_undrawn, "one stands on the rock itself, not on a laid floor")
	var route: PackedVector3Array = foot.anchors["exit:up"]["ground_route"]
	var back: PackedVector3Array = top.anchors["exit:down"]["ground_route"]
	check(absf(route[0].y - drop) < 0.3 and absf(route[-1].y) < 0.3, "the way up leads down the rock to the foot floor (%s)" % [route])
	check(absf(back[0].y + drop) < 0.3 and absf(back[-1].y) < 0.3, "the way down leads up the rock to the top (%s)" % [back])
	foot.free()
	top.free()

func check_mouth(view: MapRoomView, named: String, direction: String) -> void:
	var anchor: Dictionary = view.anchors["exit:" + direction]
	check_open(view, named, WayShape.walk_in_room(direction, anchor, WayShape.mouth(anchor)), "the foot of the way " + direction)

func check_open(view: MapRoomView, named: String, spot: Vector3, said: String) -> void:
	var at: Vector3 = spot + Vector3.UP * 0.9
	var ray: Vector3 = Vector3.UP * 20.0
	for found: Node in view.find_children(named, "MeshInstance3D", true, false):
		var piece := found as MeshInstance3D
		var into: Transform3D = NatureMeshes.relative_transform(piece, view).affine_inverse()
		var faces: PackedVector3Array = piece.mesh.get_faces()
		var covered: bool = false
		for i: int in range(0, faces.size(), 3):
			if Geometry3D.segment_intersects_triangle(into * at, into * (at + ray), faces[i], faces[i + 1], faces[i + 2]) != null:
				covered = true
		check(not covered, "%s lies before %s, not inside it (%s)" % [said, named, at])

func built_view(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	return view
