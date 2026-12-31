# tier: map
extends "res://tests/test_support.gd"

const START: String = "117616"
const OTHER_STRIDE: int = 61
const SHORT_WALLS: int = 3
const FILL_WAIT_MSEC: int = 180000

func run() -> void:
	var whole_world: String = str(PerformanceSwitches.row(PerformanceSwitches.PREPARE_WORLD)["env"])
	var asked_before: String = OS.get_environment(whole_world)
	OS.set_environment(whole_world, "1")
	var loaded: BakedMapLoad.Loaded = open_baked_map(real_map_path())
	var map: MapCatalogue = loaded.catalogue
	var ground: GroundHeight = map.layout.ground
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, loaded.overlay, START)
	window.settle_now()
	walls_hold_drops()
	walled_drop_has_one_face(map, window)
	walls_short_of_their_drop(map, window)
	var by_building: Array[String] = []
	var others: Array[String] = []
	var at: int = 0
	for id: String in map.room_table.ids():
		if ground.building_sockets.has(id) or ground.building_approaches.has(id):
			by_building.append(id)
		elif at % OTHER_STRIDE == 0:
			others.append(id)
		at += 1
	var fill := RoomFill.of(map)
	var deadline: int = Time.get_ticks_msec() + FILL_WAIT_MSEC
	while fill.stage != RoomFill.READY and Time.get_ticks_msec() < deadline:
		await process_frame
	check(fill.prepare_faces and fill.stage == RoomFill.READY, "the fill has prepared the faces")
	var compared: int = 0
	var differ: Array[String] = []
	for id: String in by_building + others:
		if not map.drawn(id) or ground.surfaced(id):
			continue
		var view: MapRoomView = window.ladder.build_now(id, map.layout.frame_of(id))
		var live: FaceInput = view.face_input(RoomGroundFrame.ground_segment(view))
		live.catalogue = map
		for side: int in range(view.side_steps.size()):
			var step: Dictionary = view.side_steps[side]
			if not bool(step.get("face", false)) and not bool(step.get("lip", false)):
				continue
			for call: Dictionary in [step, RoomSides.held_by_wall(step), RoomSides.unseen(step)]:
				var stored: FaceRows = fill.face_rows(id, side, view.land_segment, {}, call)
				if stored == null:
					continue
				compared += 1
				var made: FaceRows = RoomFaces.face_rows(live, side, FaceInput.NORMALS[side] * Grid.SIZE / 2, call)
				if made.nothing != stored.nothing or made.arrays != stored.arrays or made.crest != stored.crest or var_to_str(made.rocks) != var_to_str(stored.rocks):
					differ.append("%s:%d" % [id, side])
					break
		window.retire(view)
	print("  %d faces compared: every room by a building (%d) and every %dth other (%d)" % [compared, by_building.size(), OTHER_STRIDE, others.size()])
	check(compared > 200, "enough prepared faces were compared: %d" % compared)
	check(differ.is_empty(), "a prepared face is the face worked out as the room is built: %d differ %s" % [differ.size(), differ.slice(0, 12)])
	climbed_walls_have_no_rock(map, window)
	window.queue_free()
	await process_frame
	OS.set_environment(whole_world, asked_before)
	end_test(0)

func walled_drop_has_one_face(map: MapCatalogue, window: MapWindow) -> void:
	var view: MapRoomView = window.ladder.build_now("34372", map.layout.frame_of("34372"))
	var faces: Array = RoomGroundFrame.ground_pieces(view, 2).filter(func(node: Node) -> bool: return str(node.name).begins_with("Face"))
	check(view.side_steps.size() > 2 and bool(view.side_steps[2].get("face", false)), "the room's east side steps down to the sunk room")
	check(faces.is_empty(), "the bake's wall holds that drop alone, no second face stands before it: %s" % [faces])
	window.retire(view)

func walls_short_of_their_drop(map: MapCatalogue, window: MapWindow) -> void:
	var met: int = 0
	for id: String in map.room_table.ids():
		if met >= SHORT_WALLS:
			break
		if not map.drawn(id) or map.layout.ground.surfaced(id):
			continue
		var view: MapRoomView = window.ladder.build_now(id, map.layout.frame_of(id))
		met += int(face_starts_where_the_wall_ends(map, view))
		window.retire(view)
	check(met > 0, "a wall stopping short of its drop was met: %d" % met)

func face_starts_where_the_wall_ends(map: MapCatalogue, view: MapRoomView) -> bool:
	var south: int = Grid.SIDES.find("south")
	if view.side_steps.size() <= south or not bool(view.side_steps[south].get("face", false)) or RoomBuild.new(map, null).in_shell(view.id):
		return false
	var side: Dictionary = RoomBuild.side(view, south)
	var rise: float = float(str(view.side_steps[south].get("rise", 0.0)))
	var reach: float = 0.0
	for course: Vector2 in TypedRead.arr(side, "heights"):
		reach = maxf(reach, course.y)
	var open: bool = TypedRead.arr(side, "stretches").any(func(stretch: Dictionary) -> bool: return str(stretch.get("kind", "")) != "wall")
	if open or reach <= 1.0 or reach >= rise:
		return false
	var lowest: float = INF
	var seen: int = 0
	for piece: Node in RoomGroundFrame.ground_pieces(view, south):
		if not str(piece.name).begins_with("Face"):
			continue
		for found: Node in [piece] + piece.find_children("*", "MeshInstance3D", true, false):
			var drawn := found as MeshInstance3D
			if drawn == null or drawn.mesh == null:
				continue
			var into: Transform3D = view.global_transform.affine_inverse() * drawn.global_transform
			for vertex: Vector3 in drawn.mesh.get_faces():
				var at: Vector3 = into * vertex
				if absf(at.x) > 2.5:
					lowest = minf(lowest, at.y)
					seen += 1
	check(seen > 0, "a face stands above the wall of room %s, which stops at %.2f of a %.2f drop" % [view.id, reach, rise])
	check(seen == 0 or lowest > reach - 0.4, "room %s's face begins where the wall ends, not at the lower floor: %.2f, wall %.2f" % [view.id, lowest, reach])
	return true

func walls_hold_drops() -> void:
	var whole: Array = [{"from": -8.0, "to": 8.0, "kind": "wall", "face": 7.6}]
	var stacked: Dictionary = {"walled": true, "outside_model": false, "stretches": whole,
		"heights": [Vector2(-4.6, 0.0), Vector2(0.0, 4.0)] as Array[Vector2]}
	check(RoomFaces.wall_holds_drop(stacked, -4.6), "a wall with a lower course holds the drop below its room: no second face stands there")
	check(RoomFaces.wall_holds_drop(stacked, 4.0), "a wall as high as the land holds the drop above its room")
	check(not RoomFaces.wall_holds_drop(stacked, -9.2), "a lower course that ends above the lower floor leaves the face")
	check(not RoomFaces.wall_holds_drop(stacked, 5.0), "a wall lower than the land leaves the face")
	var gapped: Dictionary = stacked.duplicate()
	gapped["heights"] = [Vector2(-9.2, -5.2), Vector2(-4.05, 4.0)] as Array[Vector2]
	check(not RoomFaces.wall_holds_drop(gapped, -9.2), "a gap between two courses leaves the face")
	var doored: Dictionary = stacked.duplicate()
	doored["stretches"] = [{"from": -8.0, "to": -2.0, "kind": "wall", "face": 7.6}, {"from": -2.0, "to": 2.0, "kind": "gate", "face": 7.6},
		{"from": 2.0, "to": 8.0, "kind": "wall", "face": 7.6}]
	check(not RoomFaces.wall_holds_drop(doored, -4.6), "a way through the wall leaves the face")
	check(RoomFaces.wall_holds_drop(doored, -4.6, true), "a wall with a gate in it holds the drop a stair through that gate climbs")
	check(not RoomFaces.wall_holds_drop({}, -4.6), "a side the bake did not wall keeps its face")

func climbed_walls_have_no_rock(map: MapCatalogue, window: MapWindow) -> void:
	var held: Array[String] = []
	var rocky: Array[String] = []
	var shut: Array[String] = []
	var build := RoomBuild.new(map, window.overlay)
	for id: String in map.room_table.ids():
		if not map.drawn(id) or map.layout.ground.surfaced(id) or build.in_shell(id):
			continue
		var steps: Array[Dictionary] = MapRoomView.steps_across(map, id, map.layout.realised(id))
		var facts: Array[Dictionary] = []
		for side: int in steps.size():
			var step: Dictionary = steps[side]
			if not bool(step.get("face", false)) or bool(step.get("plinth", false)) or not (bool(step.get("climb", false)) or bool(step.get("ledge", false))):
				continue
			if facts.is_empty():
				facts = build.read_sides(id)
			if RoomFaces.wall_holds_drop(facts[side], float(step["rise"]), true):
				held.append("%s %s" % [id, Grid.SIDES[side]])
	print("climbed sides whose wall holds the drop: %d: %s" % [held.size(), ", ".join(held)])
	check(not held.is_empty(), "the map holds stairs through a wall that holds the drop")
	for known: bool in [false, true]:
		DiscoveryPolicy.of(map).configure(map, {}, not known)
		for place: String in held.slice(0, 24):
			var id: String = place.get_slice(" ", 0)
			var side: int = Grid.SIDES.find(place.get_slice(" ", 1))
			var view: MapRoomView = window.ladder.build_now(id, map.layout.frame_of(id))
			for node: Node in RoomGroundFrame.ground_pieces(view, side):
				if str(node.name).begins_with("Face"):
					rocky.append(place)
			var dark: Array[Vector3] = view.side_steps[side].get("blind", [] as Array[Vector3])
			if not dark.is_empty() and view.find_children("Blind*", "MeshInstance3D", true, false).is_empty():
				shut.append(place)
			window.retire(view)
	check(rocky.is_empty(), "no rock face stands before a wall a stair passes through: %s" % ", ".join(rocky))
	check(shut.is_empty(), "the dark behind the stair's opening still stands: %s" % ", ".join(shut))
