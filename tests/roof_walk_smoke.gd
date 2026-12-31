# tier: fast
extends "res://tests/test_support.gd"

const OLD_TOWER := "res://data/house_kit/shells/tharbad-ruined-tower.json"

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

const SAMPLE := 0.05
const BUCKET := 0.5
const SEEN := 0.12
const WALK_PARTS: Array[String] = ["tower_roof", "tower_corbel"]

func floor_faces(view: Node3D, walk: RoofWalk) -> PackedVector3Array:
	var faces := PackedVector3Array()
	var part := view.get_node_or_null(RoofWalk.NODE) as MeshInstance3D
	if part != null:
		for point: Vector3 in part.mesh.get_faces():
			faces.append(point + part.position)
	if walk.form == RoofWalk.CAP:
		faces.append_array(shell_faces())
	return faces

func shell_faces() -> PackedVector3Array:
	var faces := PackedVector3Array()
	var plan := JsonFile.fixed(OLD_TOWER)
	for row_v: Variant in TypedRead.arr(plan, "placements"):
		var row := TypedRead.dict_of(row_v)
		if not TypedRead.text(row, "part") in WALK_PARTS:
			continue
		var origin := Vector3(TypedRead.num_of(TypedRead.arr(row, "origin")[0]), TypedRead.num_of(TypedRead.arr(row, "origin")[1]), TypedRead.num_of(TypedRead.arr(row, "origin")[2]))
		origin.y -= 3.0 * Grid.LEVEL_HEIGHT
		var points: Array[Vector3] = []
		for point_v: Variant in TypedRead.arr(row, "points"):
			var point := TypedRead.arr_of(point_v)
			points.append(origin + Vector3(TypedRead.num_of(point[0]), TypedRead.num_of(point[1]), TypedRead.num_of(point[2])))
		for face_v: Variant in TypedRead.arr(row, "faces"):
			var face := TypedRead.arr_of(face_v)
			for k: int in range(1, face.size() - 1):
				faces.append(points[TypedRead.int_val(face[0])])
				faces.append(points[TypedRead.int_val(face[k])])
				faces.append(points[TypedRead.int_val(face[k + 1])])
	return faces

func buckets(faces: PackedVector3Array) -> Dictionary[Vector2i, PackedInt32Array]:
	var made: Dictionary[Vector2i, PackedInt32Array] = {}
	for i: int in range(0, faces.size(), 3):
		var low := Vector2i(floori(minf(minf(faces[i].x, faces[i + 1].x), faces[i + 2].x) / BUCKET), floori(minf(minf(faces[i].z, faces[i + 1].z), faces[i + 2].z) / BUCKET))
		var high := Vector2i(floori(maxf(maxf(faces[i].x, faces[i + 1].x), faces[i + 2].x) / BUCKET), floori(maxf(maxf(faces[i].z, faces[i + 1].z), faces[i + 2].z) / BUCKET))
		for x: int in range(low.x, high.x + 1):
			for z: int in range(low.y, high.y + 1):
				var held: PackedInt32Array = made.get(Vector2i(x, z), PackedInt32Array())
				held.append(i)
				made[Vector2i(x, z)] = held
	return made

func top_at(faces: PackedVector3Array, held: Dictionary[Vector2i, PackedInt32Array], at: Vector2) -> float:
	var best := -INF
	var near: PackedInt32Array = held.get(Vector2i(floori(at.x / BUCKET), floori(at.y / BUCKET)), PackedInt32Array())
	for i: int in near:
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(at.x, 40.0, at.y), Vector3.DOWN, faces[i], faces[i + 1], faces[i + 2])
		if hit is Vector3:
			best = maxf(best, (hit as Vector3).y)
	return best

func bare_spots(faces: PackedVector3Array, area: Rect2, stands: Callable) -> PackedStringArray:
	var held := buckets(faces)
	var bare := PackedStringArray()
	for i: int in range(floori(area.size.x / SAMPLE)):
		for j: int in range(floori(area.size.y / SAMPLE)):
			var at := area.position + Vector2((i + 0.5) * SAMPLE, (j + 0.5) * SAMPLE)
			var y: float = stands.call(at)
			if not is_nan(y) and absf(top_at(faces, held, at) - y) >= SEEN:
				bare.append(str(at))
	return bare

func tiled(area: Rect2, side: float, skip: Vector2i) -> PackedVector3Array:
	var faces := PackedVector3Array()
	for i: int in range(roundi(area.size.x / side)):
		for j: int in range(roundi(area.size.y / side)):
			if Vector2i(i, j) == skip:
				continue
			var a := Vector3(area.position.x + i * side, 0.0, area.position.y + j * side)
			var b := a + Vector3(side, 0.0, 0.0)
			var c := a + Vector3(side, 0.0, side)
			var d := a + Vector3(0.0, 0.0, side)
			faces.append_array([a, b, c, a, c, d])
	return faces

func check_hole_finder() -> void:
	var area := Rect2(-0.6, -0.6, 1.2, 1.2)
	var flat := func(_at: Vector2) -> float: return 0.0
	check(bare_spots(tiled(area, 0.06, Vector2i(-1, -1)), area, flat).is_empty(), "a whole floor shows no bare spot")
	check(not bare_spots(tiled(area, 0.06, Vector2i(7, 9)), area, flat).is_empty(), "a hole of 6 cm in the floor is found")
	check(not bare_spots(tiled(area, 0.1, Vector2i(3, 8)), area, flat).is_empty(), "a hole of 10 cm in the floor is found")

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
			var sample := field.surface(at.x, at.y, y, false)
			check(is_equal_approx(TypedRead.num(sample, "ground_y"), y) and TypedRead.text(sample, "room") == room, "footing %s %s" % [room, at])
	var half := RoofWalk.TOWER_HALF if walk.form == RoofWalk.CAP else RoofWalk.HALF
	var bare := bare_spots(floor_faces(view, walk), Rect2(-half, -half, half * 2.0, half * 2.0), func(at: Vector2) -> float:
		var point := Vector3(at.x, 0.0, at.y)
		return walk.height(point) if walk.holds(point) else NAN)
	check(bare.is_empty(), "%s: %d spots of the walk with no floor drawn under them, the first at %s" % [room, bare.size(), bare[0] if not bare.is_empty() else ""])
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
	check_hole_finder()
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
	var wide := made["11582"]
	wide.fit(Rect2(0, 0, 1.375, 1), Rect2(2, 0, 1, 1))
	check_route(made, "11581", "11582", Vector3.RIGHT * 19.0)
	check_route(made, "11582", "11583", Vector3.RIGHT * 29.0)
	var points := RoofWalk.route(wide, made["11583"], Vector3.ZERO, Vector3.RIGHT * 29.0)
	check(points.size() == 33 and is_equal_approx(points[15].x, 11.0) and is_equal_approx(points[16].x, 21.0), "the gap between unequal roofs")
	check(is_equal_approx(wide.reach(east * 0.5).x * wide.units.x, 21.0), "beams reach the far eave")
	check(wide.holds(Vector3.RIGHT * 20.9 / wide.units) and not wide.holds(Vector3.RIGHT * 21.1 / wide.units), "support only across the gap")
	end_test()
