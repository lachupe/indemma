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
<<<<<<< ours
	walled_drop_has_one_face(map, window)
=======
	walls_hold_drops()
>>>>>>> theirs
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

<<<<<<< ours
func walled_drop_has_one_face(map: MapCatalogue, window: MapWindow) -> void:
	var view: MapRoomView = window.ladder.build_now("38534", map.layout.frame_of("38534"))
	var faces: Array = RoomGroundFrame.ground_pieces(view, 3).filter(func(node: Node) -> bool: return str(node.name).begins_with("Face"))
	check(view.side_steps.size() > 3 and bool(view.side_steps[3].get("face", false)), "the sunk room's south side steps up to the land")
	check(faces.is_empty(), "the bake's wall holds that drop alone, no second face stands before it: %s" % [faces])
	window.retire(view)
=======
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
>>>>>>> theirs
