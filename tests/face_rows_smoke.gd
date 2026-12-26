# tier: map
extends "res://tests/test_support.gd"

const START: String = "117616"
const OTHER_STRIDE: int = 61
const FILL_WAIT_MSEC: int = 180000

func run() -> void:
	var loaded: BakedMapLoad.Loaded = open_baked_map(real_map_path())
	var map: MapCatalogue = loaded.catalogue
	var ground: GroundHeight = map.layout.ground
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, loaded.overlay, START)
	window.settle_now()
	walls_hold_drops()
	walled_drop_has_one_face(map, window)
	face_starts_where_the_wall_ends(map, window)
	walled_drop_keeps_the_floor_level(map)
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
				if made.nothing != stored.nothing or made.arrays != stored.arrays or var_to_str(made.rocks) != var_to_str(stored.rocks):
					differ.append("%s:%d" % [id, side])
					break
		window.retire(view)
	print("  %d faces compared: every room by a building (%d) and every %dth other (%d)" % [compared, by_building.size(), OTHER_STRIDE, others.size()])
	check(compared > 200, "enough prepared faces were compared: %d" % compared)
	check(differ.is_empty(), "a prepared face is the face worked out as the room is built: %d differ %s" % [differ.size(), differ.slice(0, 12)])
	window.queue_free()
	await process_frame
	end_test(0)

func walled_drop_has_one_face(map: MapCatalogue, window: MapWindow) -> void:
	var view: MapRoomView = window.ladder.build_now("34372", map.layout.frame_of("34372"))
	var faces: Array = RoomGroundFrame.ground_pieces(view, 2).filter(func(node: Node) -> bool: return str(node.name).begins_with("Face"))
	check(view.side_steps.size() > 2 and bool(view.side_steps[2].get("face", false)), "the room's east side steps down to the sunk room")
	check(faces.is_empty(), "the bake's wall holds that drop alone, no second face stands before it: %s" % [faces])
	window.retire(view)

func walled_drop_keeps_the_floor_level(map: MapCatalogue) -> void:
	var ground: GroundHeight = map.layout.ground
	var build := RoomBuild.new(map, null)
	var held: int = 0
	var banked: Array[String] = []
	var moved: Array[String] = []
	var unclimbed: Array[String] = []
	for id: String in map.room_table.ids():
		if not ground.built(id) or build.in_shell(id) or ground.building_approaches.has(id):
			continue
		var baked: PackedFloat32Array = ground.baked_relief(id)
		if not ReliefMaths.built_floor(baked) or baked.size() < ReliefMaths.LIFT_AT + 9:
			continue
		var facts: Array[Dictionary] = []
		var shape: PackedFloat32Array = ground.relief(id)
		for side: int in range(4):
			var rise: float = ReliefMaths.side_rise(baked, side)
			if rise <= SidePieces.STANDS_FROM:
				continue
			if facts.is_empty():
				facts = build.read_sides(id)
			var ramped: bool = ReliefMaths.ramped(baked, side)
			var holds: bool = RoomFaces.wall_holds_drop(facts[side], rise, ramped)
			var worst: float = 0.0
			var lost: float = 0.0
			for along: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
				var at: Vector2 = beside(side, along)
				var lift: float = ReliefMaths.built_lift(shape, ReliefMaths.LIFT_AT, at)
				worst = maxf(worst, lift - ramp_lift(baked, at))
				lost = maxf(lost, ReliefMaths.built_lift(baked, ReliefMaths.LIFT_AT, at) - lift)
			if holds:
				held += 1
				if worst > SidePieces.STANDS_FROM:
					banked.append("%s:%s %.1f" % [id, Grid.SIDES[side], worst])
			elif lost > SidePieces.STANDS_FROM:
				moved.append("%s:%s" % [id, Grid.SIDES[side]])
			for k: int in ramp_rows(baked, side):
				var top: Vector2 = beside(side, (baked[k + 1] + baked[k + 2]) * 0.5)
				if ReliefMaths.built_lift(shape, ReliefMaths.LIFT_AT, top) < baked[k + 3] - SidePieces.STANDS_FROM:
					unclimbed.append("%s:%s" % [id, Grid.SIDES[side]])
	print("  %d sides of built floors where the room's own wall holds the rise" % held)
	check(held > 0, "some built floor has a rise its own wall holds")
	check(banked.is_empty(), "the floor runs level to a wall that holds the rise, no bank before it: %d banked %s" % [banked.size(), banked.slice(0, 40)])
	check(moved.is_empty(), "a floor with no wall holding the rise keeps its bank: %d moved %s" % [moved.size(), moved.slice(0, 12)])
	check(unclimbed.is_empty(), "a way's ramp still climbs to its doorway: %d do not %s" % [unclimbed.size(), unclimbed.slice(0, 12)])

func beside(side: int, along: float) -> Vector2:
	var out: Vector2 = Vector2(FaceInput.NORMALS[side].x, FaceInput.NORMALS[side].z) * (Grid.SIZE * 0.5 - 0.01)
	return out + Vector2(0.0, along) if side % 2 == 0 else out + Vector2(along, 0.0)

func ramp_rows(relief: PackedFloat32Array, side: int) -> Array[int]:
	var found: Array[int] = []
	for k: int in range(ReliefMaths.LIFT_AT + 10, relief.size() - 5, 6):
		var coded: int = int(relief[k])
		if coded >= ReliefMaths.RAMP_CODE and coded % ReliefMaths.ABUTMENT_CODE == side:
			found.append(k)
	return found

func ramp_lift(relief: PackedFloat32Array, at: Vector2) -> float:
	var most: float = 0.0
	for way: int in range(4):
		for k: int in ramp_rows(relief, way):
			most = maxf(most, ReliefMaths.ramp_height(relief, k, at))
	return most

func face_starts_where_the_wall_ends(map: MapCatalogue, window: MapWindow) -> void:
	var view: MapRoomView = window.ladder.build_now("38534", map.layout.frame_of("38534"))
	var south: int = Grid.SIDES.find("south")
	var rise: float = float(view.side_steps[south]["rise"])
	var reach: float = 0.0
	for course: Vector2 in TypedRead.arr(RoomBuild.side(view, south), "heights"):
		reach = maxf(reach, course.y)
	check(reach > 1.0 and reach < rise, "the wall of the room's south side stops short of its drop: %.2f of %.2f" % [reach, rise])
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
	check(seen > 0, "a face stands above that wall")
	check(lowest > reach - 0.4, "the face begins where the wall ends, not at the lower floor: %.2f, wall %.2f" % [lowest, reach])
	window.retire(view)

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
	check(not RoomFaces.wall_holds_drop({}, -4.6), "a side the bake did not wall keeps its face")
