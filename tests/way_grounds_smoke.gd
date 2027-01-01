# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const PILE_ROOM: String = "119134"
const TOP_ROOM: String = "22650"
const FOOT_ROOM: String = "9108"
const PAST_ROOM: String = "109448"
const SLIM_ROOM: String = "17784"
const FACE_PIECE: String = "way_rock_face_holds"
const PIECES: Array[String] = ["way_rubble_climb", "way_rock_face_holds", "way_rock_shaft", "rock_tor_flat_top"]

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_eq(WayGround.named("a pile of rubble rises up"), "rubble", "loose rock under a climb is a rubble slope")
	check_eq(WayGround.named("handholds lead up the rock face"), "rock", "climbing on rock is a face with holds")
	check_eq(WayGround.named("a rope leads up over the rubble"), "", "a named rope stays a rope")
	check_eq(WayGround.named("a hole leads up"), "", "a way nothing is said of stays as it is")
	check_near_look()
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
		check_late_look(loaded.catalogue)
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
	check(RockSite.piece().is_empty(), "no rock is at hand once its row is gone")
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
	check_eq(RockSite.foot_of(catalogue, TOP_ROOM), FOOT_ROOM, "the smaller room on top of a rock stands over its foot room")
	check_eq(RockSite.top_over(catalogue, FOOT_ROOM), TOP_ROOM, "and the foot room knows the rock stands in it")
	var climbed: MapRoomView = built_view(catalogue, overlay, PILE_ROOM)
	var drawn: Array[Node] = climbed.find_children("StairModel", "MeshInstance3D", true, false)
	check(not drawn.is_empty(), "a climb over a pile of rubble draws a piece, not a bare rope")
	for piece: Node in drawn:
		check_skin(climbed, piece as MeshInstance3D)
	check_mouth(climbed, "StairModel", "up")
	check_floor_under(climbed)
	check_open(climbed, "StairModel", RoomGroundFrame.ground_node(climbed).transform * WayShape.point(climbed.anchors["spot:player"]), "the standing place")
	var skin: ShaderMaterial = (drawn[0] as MeshInstance3D).material_override as ShaderMaterial if not drawn.is_empty() else null
	climbed.free()
	check_in_window(catalogue, overlay, skin)
	check_past_opening(catalogue, overlay)
	check_slimmed(catalogue, overlay)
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
	check_kept(foot)
	foot.free()
	top.free()

## Nothing the foot room lays or stands on its floor is inside the floor the rock takes.
func check_kept(foot: MapRoomView) -> void:
	var taken: Array[Rect2] = RoomSpots.route_kept(TypedRead.dict(foot.anchors, RoomSpots.ROCK_KEPT))
	check_eq(taken.size(), 1, "the foot room's places say where the rock stands")
	for key: String in foot.anchors:
		if not (key.begins_with("spot:") or key.begins_with("slot:")):
			continue
		var at: Array = (foot.anchors[key] as Dictionary).get("at", [])
		var spot := Vector2(float(at[0]), -float(at[1])) if at.size() >= 2 else Vector2.INF
		check(taken.all(func(box: Rect2) -> bool: return not box.has_point(spot)), "%s is not inside the rock (%s, %s)" % [key, spot, taken])
	var kept: Array[Rect2] = KeptClear.of_ways(foot.vertical_exits, foot.anchors)
	check(taken.all(func(box: Rect2) -> bool: return kept.has(box)), "the room's dressing keeps off the rock")

## The floor under the drawn heap is kept clear where the heap lies, moved or turned, and no spot or slot is left under it.
func check_floor_under(view: MapRoomView) -> void:
	var ground: Transform3D = RoomGroundFrame.ground_node(view).transform.affine_inverse()
	var floor_y: float = WayShape.foot_of(view.anchors["exit:up"])
	var outside: int = 0
	var low: int = 0
	for found: Node in view.find_children("StairModel", "MeshInstance3D", true, false):
		var piece := found as MeshInstance3D
		for vertex: Vector3 in piece.mesh.get_faces():
			var at: Vector3 = ground * (NatureMeshes.relative_transform(piece, view) * vertex)
			if at.y > floor_y + 0.5:
				continue
			low += 1
			if not view.kept_clear.any(func(box: Rect2) -> bool: return box.grow(0.6).has_point(Vector2(at.x, at.z))):
				outside += 1
	check(low > 0 and outside == 0, "the floor under the heap is kept clear (%d of %d low points outside %s)" % [outside, low, view.kept_clear])
	var lane: Array[Rect2] = RoomSpots.route_kept(view.anchors["exit:up"])
	for key: String in view.anchors:
		if key.begins_with("spot:") or key.begins_with("slot:"):
			var at: Array = (view.anchors[key] as Dictionary)["at"]
			check(lane.is_empty() or not lane[-1].has_point(Vector2(float(at[0]), -float(at[1]))), "%s is not under the heap (%s)" % [key, at])

## A face that finds rock and free floor only when pushed past half its opening is not laid: the way keeps its rope.
func check_past_opening(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var view: MapRoomView = built_view(catalogue, overlay, PAST_ROOM)
	var anchor: Dictionary = view.anchors["exit:up"]
	var high: float = WayShape.reach_of(anchor, "up") / NatureKit.height_of(FACE_PIECE)
	var broad: float = clampf(high, RoomWaysBuilder.CLIMB_NARROWEST, RoomWaysBuilder.CLIMB_BROADEST)
	var seat: Transform3D = RoomWaysBuilder.climb_place(FACE_PIECE, "up", anchor, broad, high, 0)
	check(RoomWaysBuilder.climb_lies_free(view, catalogue, FACE_PIECE, "up", anchor, seat), "pushed into its box the face would lie free")
	check(not RoomWaysBuilder.climb_under_opening(FACE_PIECE, anchor, seat, broad, high, 0), "but that is past half its opening")
	check_eq(RoomWaysBuilder.climb_choice(view, catalogue, FACE_PIECE, "up", anchor).x, 0.0, "so the way keeps its rope")
	view.free()

## A face that would be pushed too far at its full width fits slimmer, at the same height.
func check_slimmed(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var view: MapRoomView = built_view(catalogue, overlay, SLIM_ROOM)
	var anchor: Dictionary = view.anchors["exit:up"]
	var high: float = WayShape.reach_of(anchor, "up") / NatureKit.height_of(FACE_PIECE)
	var broad: float = clampf(high, RoomWaysBuilder.CLIMB_NARROWEST, RoomWaysBuilder.CLIMB_BROADEST)
	var chosen: Vector2 = RoomWaysBuilder.climb_choice(view, catalogue, FACE_PIECE, "up", anchor)
	check(chosen.x >= broad * RoomWaysBuilder.CLIMB_SHARES[-1] - 0.001 and chosen.x < broad - 0.001,
		"the face is slimmed, not given up (%.3f of %.3f)" % [chosen.x, broad])
	if chosen.x > 0.0:
		var seat: Transform3D = RoomWaysBuilder.climb_place(FACE_PIECE, "up", anchor, chosen.x, high, int(chosen.y))
		check(RoomWaysBuilder.climb_under_opening(FACE_PIECE, anchor, seat, chosen.x, high, int(chosen.y)), "and stays under its opening")
		check(is_equal_approx(seat.basis.y.length(), high), "as high as the climb")
	view.free()

## A piece asked after the looks' job was ordered has no look in it and stays waiting for the next.
func check_late_look(catalogue: MapCatalogue) -> void:
	var view := MapRoomView.new()
	view.set_meta(ShellSkin.ASKED, [[null, "up", Vector3.ZERO], [null, "down", Vector3.ZERO]])
	var made: Dictionary[String, Dictionary] = {"up": {}}
	ShellSkin.take(view, catalogue, made)
	var waiting: Array = view.get_meta(ShellSkin.ASKED, [])
	check(waiting.size() == 1 and str(waiting[0][1]) == "down", "a look asked late stays asked (%s)" % [waiting])
	made = {"down": {}}
	ShellSkin.take(view, catalogue, made)
	check(not view.has_meta(ShellSkin.ASKED), "and is gone once it was made")
	view.free()

func check_near_look() -> void:
	check(ShellSkin.look_of(PackedColorArray(), PackedColorArray()).is_empty(), "with no wall near, a piece keeps the plain rock")
	var tones := PackedColorArray([Color(0.8, 0.7, 0.6, 0.0), Color(0.8, 0.7, 0.6, 0.0), Color(0.2, 0.175, 0.15, 0.0)])
	var overlays := PackedColorArray([Color(0.3, 0.0, 0.6, 0.0), Color(0.0, 0.0, 0.3, 0.0), Color(0.0, 0.0, 0.3, 0.0)])
	var look: Dictionary[StringName, Variant] = ShellSkin.look_of(tones, overlays)
	check((look[ShellSkin.TONE] as Vector3).is_equal_approx(Vector3(0.8, 0.7, 0.6)), "the piece takes the open wall's tone, not its shade (%s)" % [look])
	check((look[ShellSkin.OVERLAYS] as Vector4).is_equal_approx(Vector4(0.1, 0.0, 0.4, 0.0)), "and what lies over the walls near it, evenly (%s)" % [look])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(1, 9, 1), Vector3(ShellSkin.NEAR + 2.0, 0, 0)])
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray([Color(1.4, 0.5, 0.5), Color.BLACK])
	arrays[Mesh.ARRAY_CUSTOM0] = PackedByteArray([0, 0, 255, 51, 0, 0, 255, 255])
	arrays[Mesh.ARRAY_CUSTOM1] = PackedByteArray([0, 102, 153, 255, 255, 255, 255, 255])
	var near_tones := PackedColorArray()
	var near_overlays := PackedColorArray()
	ShellSkin.add_near(arrays, Vector3.ZERO, near_tones, near_overlays)
	check(near_tones.size() == 1 and near_overlays.size() == 1, "only the walls near the way are asked")
	if near_tones.size() == 1:
		check(near_tones[0].is_equal_approx(Color(1.0, 0.5, 0.5, 0.0)), "a tone is read as the wall draws it (%s)" % near_tones[0])
		check(near_overlays[0].is_equal_approx(Color(0.2, 0.0, 0.4, 0.6)), "wet, moss, growth and crust in the wall's order (%s)" % near_overlays[0])

func check_skin(view: MapRoomView, piece: MeshInstance3D) -> void:
	var skin := piece.material_override as ShaderMaterial
	var face: ShaderMaterial = view.built_facts.shell_face
	check(face != null and skin != null and Palette.root_of(skin) == face, "the heap wears the rock of its own cave")
	if skin == null or skin == face:
		check(false, "and the tone and growth of the walls beside it")
		return
	var over: Vector4 = skin.get_shader_parameter(ShellSkin.OVERLAYS)
	check(over.z > 0.2, "what covers the walls beside the heap covers the heap (%s)" % over)
	check(face.get_shader_parameter(ShellSkin.OVERLAYS) == null, "the room's other rock keeps its look")

func check_in_window(catalogue: MapCatalogue, overlay: MapOverlay, wanted: ShaderMaterial) -> void:
	catalogue.derived_drop(ShellSkin.KEPT)
	var window := MapWindow.new()
	window.radius = 1
	root.add_child(window)
	window.configure(catalogue, overlay, PILE_ROOM)
	window.build_all_pending()
	var drawn: Array[Node] = window.views[PILE_ROOM].find_children("StairModel", "MeshInstance3D", true, false)
	check(not drawn.is_empty() and wanted != null, "the window draws the heap too")
	for piece: Node in drawn:
		var skin := PieceSurfaces.own_override(piece as MeshInstance3D) as ShaderMaterial
		check(skin != null and wanted != null and skin.get_shader_parameter(ShellSkin.OVERLAYS) == wanted.get_shader_parameter(ShellSkin.OVERLAYS)
			and skin.get_shader_parameter(ShellSkin.TONE) == wanted.get_shader_parameter(ShellSkin.TONE), "a heap dressed by the window's job looks as one built at once")
	window.free()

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
