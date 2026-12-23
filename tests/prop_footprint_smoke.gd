# tier: fast
extends "res://tests/test_support.gd"


func run() -> void:
	var spans := [{"kind":"wall", "from":-8.0, "to":8.0, "face":7.5}]
	for normal: Vector3 in ActiveArea.SIDE_NORMALS:
		var point := normal * 7.25
		var fitted := PropSlots.wall_clearance(point, normal, spans, 1.1)
		check(is_equal_approx(fitted.dot(normal) + 1.1, 7.5), "The bed footprint ends at the lining")
		check_eq(PropSlots.wall_clearance(fitted, normal, spans, 1.1), fitted, "An already fitted pose is stable")
		check_eq(PropSlots.wall_clearance(point, normal, [], 1.1), point, "Open plots keep their placement")
	var wall := {"walled": true, "drawn": true, "foot": 0.0, "top": 4.15, "stretches": [
		{"from": 5.0, "to": 8.0, "kind": "wall", "face": 7.5},
		{"from": -8.0, "to": 2.0, "kind": "wall", "face": 7.5},
		{"from": 2.0, "to": 5.0, "kind": "gate", "face": 7.5}]}
	check(RoomFaces.full_wall(wall, true) and not RoomFaces.full_wall(wall, false), "A header spans the gate while retaining fill leaves it free")
	check(RoomWindows.wall_holds(wall, 0, 2.0) and not RoomWindows.wall_holds(wall, 3.5, 2.0), "Windows respect the displaced opening")
	var room := MapRoomView.new()
	room.bake_sides.append(wall)
	var normal: Vector3 = room.normals[0]
	var tangent := Vector3(-normal.z, 0, normal.x)
	var seat := {"side": 0, "position": normal * 7.25}
	check_eq(PropSlots.room_faces(room), PropSlots.UNIT_FACES, "A room off the map has walls a cell apart")
	check(PropSlots.clear_of_opening(room, [], seat, 1.1), "The middle of the side is solid")
	seat["position"] += tangent * 1.5
	check(not PropSlots.clear_of_opening(room, [], seat, 1.1), "A footprint must clear the displaced jamb")
	room.free()
	check_standing_poses()
	var area := ActiveArea.inside(Rect2(-8, -8, 16, 16), [])
	var way := {"states": ["open", "closed"], "leaf": {"kind":"plank", "size":[3.0, 3.5]},
			"faces": {"b":{"room":"house", "dir":"north", "window":{"at":[3.5, 8.0]}}}}
	var outside := ActiveArea.outdoor(Vector3.ZERO, [])
	outside.reserve_swing(way, "house", Grid.SIDES.find("north"))
	check(not PropSlots.clear_lane(outside, Vector3(3.5, 0, -6.8), 0.25, true), "Preferred street props must leave doors free")
	check(not outside.grows(Vector3(3.5, 0, -6.8)), "No planting in the door sweep")
	check(outside.grows(Vector3(0, 0, -6.8)), "Planting beside the displaced opening remains possible")
	area.reserve_swing(way, "house", Grid.SIDES.find("north"))
	check(not PropSlots.clear_lane(area, Vector3(3.5, 0, -6.8), 0.25, true), "Even a preferred slot must clear the moving leaf")
	check(PropSlots.clear_lane(area, Vector3(3.5, 0, -6.0), 0.25, false), "Paired leaves only need half the entrance depth")
	check(PropSlots.clear_lane(area, Vector3(0, 0, -7.0), 0.25, false), "The swing follows the displaced opening")
	check(not PropSlots.clear_lane(area, Vector3(1.9, 0, -7.0), 0.25, false), "The footprint must clear the whole door")
	var checked := 0
	for kind: String in PropNames.kind_rows():
		var spec: Dictionary = PropNames.kind_row(kind)
		if spec.get("place") != "edge" or not spec.has("length"):
			continue
		var group := Node3D.new()
		root.add_child(group)
		var slot := {"position": Vector3.ZERO, "yaw": 0.0}
		var holder := MapProps.place(group, spec, "", slot, null)
		var extent: AABB = holder.get_meta("extent", AABB())
		var width := float(spec["footprint"]) * 2.0
		var length := float(spec["length"])
		check(
			extent.has_volume() and extent.size.x <= width + 0.05 and extent.size.z <= length + 0.05,
			"%s must fit %.2f x %.2f, got %s" % [kind, width, length, extent.size]
		)
		checked += 1
		group.free()
	check(checked > 0, "The fixture exercised a long prop")
	end_test()

func check_standing_poses() -> void:
	check_eq(PropSlots.WALL_FACE, CaveKit.FACE_DEPTH, "A wall's face is one depth for furniture and kit")
	var course: Dictionary = SideKitDraw.course_spans({}, "1")[0]
	check(is_equal_approx(float(course["face"]), PropSlots.UNIT_FACES[0]), "A planned house's wall has the same face")
	var area := ActiveArea.inside(Rect2(-8, -8, 16, 16), [])
	var closed: Array[Dictionary] = []
	for side: int in Grid.SIDES.size():
		closed.append({"kind": "stone", "opening": false})
	var bed: Dictionary = {"place": "wall", "footprint": 1.1, "depth": 2.0}
	var narrow: Array[float] = [7.0, 7.5, 7.0, 7.5]
	var taken: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	for faces: Array[float] in [PropSlots.UNIT_FACES, narrow]:
		for turn: int in range(12):
			rng.seed = turn
			var pose: Dictionary = PropSlots.placement(bed, closed, area, taken, rng, faces)
			check(not pose.is_empty(), "A bed finds a wall")
			if pose.is_empty():
				continue
			var slot: Dictionary = pose["slot"]
			var side: int = slot["side"]
			var reach: float = (slot["position"] as Vector3).dot(ActiveArea.SIDE_NORMALS[side]) + 1.1
			check(is_equal_approx(reach, faces[side]), "The baked bed ends at the wall's face: %.2f of %.2f" % [reach, faces[side]])
	var picture: Dictionary = {"place": "wall", "footprint": 1.1, "pieces": [{"hang": 2.0}]}
	check_eq(PropSlots.wall_backs(picture, narrow), PropSlots.NO_BACKS, "What hangs keeps to the wall's line")
	var doored: Array[Dictionary] = []
	for side: int in Grid.SIDES.size():
		doored.append({"kind": "stone" if side == 1 else "none", "opening": side == 1})
	for turn: int in range(12):
		rng.seed = turn
		var pose: Dictionary = PropSlots.placement(bed, doored, area, taken, rng)
		if not pose.is_empty():
			var at: Vector3 = (pose["slot"] as Dictionary)["position"]
			check(absf(at.x) - 1.1 >= PropSlots.OPENING_HALF, "A bed stands clear of the opening: %.2f" % at.x)
