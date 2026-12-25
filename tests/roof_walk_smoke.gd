# tier: fast
extends "res://tests/test_support.gd"

const OLD_TOWER := "res://data/house_kit/shells/tharbad-old-tower.json"

func _initialize() -> void:
	run.call_deferred()

func plans() -> Dictionary[String, RoofWalk]:
	var made: Dictionary[String, RoofWalk] = {}
	var rows := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(RoofWalk.PLANS)), "rooms")
	for key: String in rows:
		var row := TypedRead.dict(rows, key)
		var room := TypedRead.text(row, "room")
		made[room] = RoofWalk.read(row, 3 if TypedRead.text(row, "form") in [RoofWalk.CAP, RoofWalk.AIR] else 2)
	return made

func highest(view: Node3D, at: Vector2) -> float:
	var best := -INF
	for label: String in [RoofWalk.NODE]:
		var part := view.get_node_or_null(label) as MeshInstance3D
		if part == null:
			continue
		var faces := part.mesh.get_faces()
		for i: int in range(0, faces.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(at.x, 20.0, at.y) - part.position, Vector3.DOWN, faces[i], faces[i + 1], faces[i + 2])
			if hit is Vector3:
				var point: Vector3 = hit
				best = maxf(best, point.y + part.position.y)
	return best

func shell_height(at: Vector2) -> float:
	var best := -INF
	var plan := JsonFile.fixed(OLD_TOWER)
	for row_v: Variant in TypedRead.arr(plan, "placements"):
		var row := TypedRead.dict_of(row_v)
		if TypedRead.text(row, "part") != "tower_roof":
			continue
		var origin := Vector3(TypedRead.num_of(TypedRead.arr(row, "origin")[0]), TypedRead.num_of(TypedRead.arr(row, "origin")[1]), TypedRead.num_of(TypedRead.arr(row, "origin")[2]))
		var points: Array[Vector3] = []
		for point_v: Variant in TypedRead.arr(row, "points"):
			var point := TypedRead.arr_of(point_v)
			points.append(origin + Vector3(TypedRead.num_of(point[0]), TypedRead.num_of(point[1]), TypedRead.num_of(point[2])))
		for face_v: Variant in TypedRead.arr(row, "faces"):
			var face := TypedRead.arr_of(face_v)
			for k: int in range(1, face.size() - 1):
				var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(at.x, 40.0, at.y), Vector3.DOWN, points[TypedRead.int_val(face[0])], points[TypedRead.int_val(face[k])], points[TypedRead.int_val(face[k + 1])])
				if hit is Vector3:
					var found: Vector3 = hit
					best = maxf(best, found.y)
	return best

func corners(view: Node3D) -> int:
	var count := 0
	for child: Node in view.get_children():
		var part := child as MeshInstance3D
		if part != null:
			count += part.mesh.get_faces().size()
	return count

func check_roof(room: String, walk: RoofWalk) -> void:
	var view := MapRoomView.new()
	view.roof_walk = walk
	view.id = room
	root.add_child(view)
	walk.build(view)
	var field := GroundField.new(null, null, {room: view})
	if not walk.walked():
		check(view.get_child_count() == 0 and field.level_room(Vector3.ZERO) == null, "a fall has no floor " + room)
		view.free()
		return
	check(view.has_node(RoofWalk.NODE), "drawn " + room)
	check(corners(view) < 4500, "modest %s: %d corners" % [room, corners(view)])
	for n: int in range(-15, 16):
		for at: Vector2 in [Vector2(0.03, n * 0.5), Vector2(n * 0.5, 0.07)]:
			var point := Vector3(at.x, 0.0, at.y)
			if not walk.holds(point):
				check(field.level_room(point) != view, "a fall off the edge " + room)
				continue
			var y := walk.height(point)
			if walk.form == RoofWalk.CAP and at.length() > RoofWalk.CAP_RADIUS:
				check(absf(shell_height(at) - (y + 3.0 * Grid.LEVEL_HEIGHT)) < 0.12, "the shell's cone under the feet %s %s: %.3f, stands %.3f" % [room, at, shell_height(at), y + 3.0 * Grid.LEVEL_HEIGHT])
			var sample := field.surface(at.x, at.y, y, false)
			check(is_equal_approx(TypedRead.num(sample, "ground_y"), y) and TypedRead.text(sample, "room") == room, "footing %s %s" % [room, at])
			if walk.form != RoofWalk.CAP or at.length() <= RoofWalk.CAP_RADIUS:
				var board := at + Vector2(0.0, 0.05) if walk.form == RoofWalk.CAP else at
				check(absf(highest(view, board) - y) < 0.12, "drawn under the feet %s %s: %.3f, stands %.3f" % [room, at, highest(view, board), y])
	if walk.beams != Vector3.ZERO:
		check(field.level_room(walk.beams * Grid.SIZE) == view, "the crossing holds")
		check(field.level_room(walk.beams * Grid.SIZE + Vector3(0.0, 0.0, 1.0)) == null, "the street is open beside the beams")
	if walk.form == RoofWalk.CAP:
		check(field.level_room(Vector3(5.2, 0.0, 5.2)) == null, "no square corners on the tower")
		check(not walk.holds(Vector3(RoofWalk.TOWER_HALF + 0.2, 0.0, 0.0)), "the walk ends at the tower's wall")
	check(view.has_node("Rungs") != walk.ladder.is_empty(), "ladder " + room)
	view.free()

func check_route(made: Dictionary[String, RoofWalk], from: String, to: String, step: Vector3) -> void:
	var there := RoofWalk.route(made[from], made[to], Vector3.ZERO, step)
	var back := RoofWalk.route(made[to], made[from], step, Vector3.ZERO)
	check(there.size() == 33 and back.size() == 33, "%s and %s join" % [from, to])
	if there.size() != 33 or back.size() != 33:
		return
	for i: int in range(32):
		check(there[i].is_equal_approx(back[31 - i]), "the same way back %s %s" % [from, to])
	check(is_equal_approx(there[-1].y, step.y + made[to].height(Vector3.ZERO)), "it ends on the roof " + to)

func run() -> void:
	var made := plans()
	check(made.size() == 9, "nine rooms")
	for room: String in made:
		check_roof(room, made[room])
	var east := Vector3.RIGHT * Grid.SIZE
	var north := Vector3.FORWARD * Grid.SIZE
	check_route(made, "11579", "11584", east)
	check_route(made, "11579", "11581", north)
	check_route(made, "11581", "11582", east)
	check_route(made, "11584", "11582", north)
	check_route(made, "11582", "11583", east * 2.0)
	check_route(made, "11583", "11586", north + Vector3.UP * Grid.LEVEL_HEIGHT)
	check(RoofWalk.route(made["11586"], made["11587"], Vector3.ZERO, east).is_empty(), "never a walk on air")
	check(RoofWalk.route(made["11579"], made["11584"], Vector3.ZERO, east * 2.0).is_empty(), "no walk over a gap without beams")
	end_test()
