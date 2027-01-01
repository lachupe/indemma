# tier: fast
extends "res://tests/test_support.gd"

# GroundHeight.room_drawn_at() is the floor's mesh (GroundProducer.relief_arrays()) as it is drawn, so that what stands on
# the ground through DrawnGround.in_room() -- the crowd, the player, the exit markers -- stands on the triangles,
# not on the function between their points (up to 0.19 off on steep rooms, tools/figures_ground_probe.gd). It rests on
# the mesh splitting every square of its grid the same way (corner a to corner c) on a grid of RELIEF_STEP from -8: a
# change to the mesh's triangles fails here. Needs no map.
#
#   ./run.sh --headless --script tests/drawn_height_smoke.gd

var failed: bool = false

class CountedLayout extends MapLayout:
	var asked: int = 0

	func terrain_of(id: String) -> String:
		asked += 1
		return super.terrain_of(id)

func run() -> void:
	# Hill country rising to 3.4 round a room at an odd place of the map, its neighbours higher and lower: knolls,
	# swells and the level disc in the middle all come into it.
	var relief := PackedFloat32Array([3712.0, -928.0, 3.4, 2.0, 4.6, 3.4, 1.0, 4.6, 3.4, 2.0, 1.0, 0.0])
	var arrays: Array = GroundProducer.relief_arrays(relief, [] as Array[Rect2], 0.0, PackedFloat32Array(), PackedFloat32Array())
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var worst: float = 0.0
	var off_function: float = 0.0
	var found: int = 0
	for k: int in range(400):
		var at := Vector2(rng.randf_range(-7.99, 7.99), rng.randf_range(-7.99, 7.99))
		var mesh: float = NAN
		for t: int in range(0, indices.size(), 3):
			var h: float = height_in(vertices[indices[t]], vertices[indices[t + 1]], vertices[indices[t + 2]], at)
			if not is_nan(h):
				mesh = h
				break
		if is_nan(mesh):
			continue
		found += 1
		worst = maxf(worst, absf(GroundHeight.room_drawn_at(relief, PackedFloat32Array(), at) - mesh))
		off_function = maxf(off_function, absf(GroundHeight.room_ground_at(relief, PackedFloat32Array(), at) - mesh))
	check(found == 400, "Every point found its triangle: %d" % found)
	check(worst < 0.001, "drawn_height() is the mesh: %.5f off at worst" % worst)
	check(off_function > 0.01, "The function itself is off the mesh between its points (or this relief is too flat to tell): %.4f" % off_function)
	# The grid kept with the mesh (RoomRelief.relief_grid(), R.3): the mesh's own points, so it is the mesh where holes add
	# lines too (a stair's opening and a miniature's inner floor off the RELIEF_STEP lattice), which drawn_height() is not;
	# and the copy laid under the floor (`drop`) is not taken for a row of it.
	var holes: Array[Rect2] = [Rect2(-1.3, 2.15, 2.7, 1.9), Rect2(3.05, -6.4, 3.3, 2.2)]
	var cut: Array = GroundProducer.relief_arrays(relief, holes, 0.32, PackedFloat32Array(), PackedFloat32Array())
	var grid: Dictionary = RoomRelief.relief_grid(cut)
	var cut_vertices: PackedVector3Array = cut[Mesh.ARRAY_VERTEX]
	var cut_indices: PackedInt32Array = cut[Mesh.ARRAY_INDEX]
	var laid: int = (grid["xs"] as PackedFloat32Array).size() * (grid["zs"] as PackedFloat32Array).size()
	check(laid * 2 == cut_vertices.size() and (grid["ys"] as PackedFloat32Array).size() == laid,
		"The grid is the floor's points without the copy under it: %d of %d" % [laid, cut_vertices.size()])
	var grid_worst: float = 0.0
	var drawn_worst: float = 0.0
	var on_cut: int = 0
	for k: int in range(600):
		var at := Vector2(rng.randf_range(-7.99, 7.99), rng.randf_range(-7.99, 7.99))
		var mesh: float = NAN
		# The floor's own triangles only, not the copy under it.
		for t: int in range(0, cut_indices.size() / 2, 3):
			var h: float = height_in(cut_vertices[cut_indices[t]], cut_vertices[cut_indices[t + 1]], cut_vertices[cut_indices[t + 2]], at)
			if not is_nan(h):
				mesh = h
				break
		if is_nan(mesh):
			continue
		on_cut += 1
		grid_worst = maxf(grid_worst, absf(RoomRelief.grid_height(grid, at) - mesh))
		drawn_worst = maxf(drawn_worst, absf(GroundHeight.room_drawn_at(relief, PackedFloat32Array(), at) - mesh))
	check(on_cut > 400, "Most points of the cut floor found their triangle: %d" % on_cut)
	check(grid_worst < 0.001, "The kept grid is the cut mesh: %.5f off at worst" % grid_worst)
	check(drawn_worst > grid_worst, "drawn_height() is not, by the holes' lines (or this cut adds none): %.4f" % drawn_worst)
	var whole: Dictionary = RoomRelief.relief_grid(arrays)
	var same: float = 0.0
	for k: int in range(200):
		var at := Vector2(rng.randf_range(-7.99, 7.99), rng.randf_range(-7.99, 7.99))
		same = maxf(same, absf(RoomRelief.grid_height(whole, at) - GroundHeight.room_drawn_at(relief, PackedFloat32Array(), at)))
	check(same < 0.001, "Uncut, the grid and drawn_height() agree: %.5f" % same)
	# A floor a worker is still making (RoomPlans.defer_floor()): what stands on it meanwhile reads deferred_height() off
	# the worker's arguments, which must be the grid kept once the arrays are laid, to the bit, past the edges too (a band's
	# pieces across the side): a room built in steps is then the room built at once (tests/reach_preload_smoke.gd).
	var unequal: int = 0
	var none: Array[Rect2] = []
	for k: int in range(300):
		var at := Vector2(rng.randf_range(-9.5, 9.5), rng.randf_range(-9.5, 9.5))
		unequal += int(RoomRelief.deferred_height([relief, holes, 0.32, PackedFloat32Array(), PackedFloat32Array()], at) != RoomRelief.grid_height(grid, at))
		unequal += int(RoomRelief.deferred_height([relief, none, 0.0, PackedFloat32Array(), PackedFloat32Array()], at) != RoomRelief.grid_height(whole, at))
	check(unequal == 0, "A deferred floor's ground is its grid's, cut and uncut, to the bit: %d of 600 differ" % unequal)
	check_deferred_once(relief, holes, grid)
	check_deferred_once(relief, none, whole)
	check_swum_answer()
	print("drawn height smoke: mesh within %.5f, the function within %.3f; cut: the grid within %.5f, drawn_height() %.4f %s" % [
		worst, off_function, grid_worst, drawn_worst, "FAILED" if failed else "OK"])
	end_test(1 if failed else 0)

func check_deferred_once(relief: PackedFloat32Array, holes: Array[Rect2], grid: Dictionary) -> void:
	var said: String = "with %d holes" % holes.size()
	var job := FloorJob.new([relief, holes, 0.0, PackedFloat32Array(), PackedFloat32Array(), holes.slice(0, 1)])
	var facts := RoomGroundFacts.new()
	facts.relief = relief
	var xs: PackedFloat32Array = grid["xs"]
	var zs: PackedFloat32Array = grid["zs"]
	var points: Array[Vector2] = []
	for x: float in xs:
		for z: float in zs:
			points.append(Vector2(x, z))
			points.append(Vector2(x + 0.31, z + 0.17))
			points.append(Vector2(x - 0.11, z + 0.43))
	var before: Array[float] = []
	for turn: int in range(3):
		for at: Vector2 in points:
			before.append(DrawnGround.relief_floor(facts, job.mesh, Vector3(at.x, 5.0, at.y)))
	var deferred: RoomRelief.Deferred = job.mesh.get_meta(RoomRelief.FLOOR_INPUTS)
	check_eq(deferred.worked_out, xs.size() * zs.size(), "a floor still being made works each of its points out once (%s)" % said)
	job.compute(false)
	job.lay(null, 0)
	var unequal: int = 0
	for index: int in range(before.size()):
		var at: Vector2 = points[index % points.size()]
		unequal += int(before[index] != DrawnGround.relief_floor(facts, job.mesh, Vector3(at.x, 5.0, at.y)))
	check_eq(unequal, 0, "and is read the same, to the bit, before and after it is laid (%s)" % said)

func check_swum_answer() -> void:
	var map := MapCatalogue.new()
	for room: Array in [["1", 0, "CITY"], ["2", 1, "RAPIDS"]]:
		map.index_room({"room_id": room[0], "server_id": "", "name": "Room", "attributes": {}, "map_position_enu": [room[1], 0, 0],
			"fields": {"terrain": [room[2]]}, "sundeath": ["SUNDEATH"], "exits": {}})
	var layout := CountedLayout.new(map)
	map.layout = layout
	layout.take_grounds({"1": {"surfaced": true}, "2": {"surfaced": true}})
	layout.ground.attach_sampler(func(x: int, y: int) -> float: return 3.0 * x + 0.5 * y)
	for id: String in ["1", "2"]:
		var view := MapRoomView.new()
		view.id = id
		view.surfaced = true
		Placement.keep_land(view, layout)
		layout.asked = 0
		var placed: Transform3D = RectIndex.room_transform(layout, id)
		var unequal: int = 0
		for step: int in range(40):
			var local := Vector3(step * 0.4 - 8.0, 0.0, 7.5 - step * 0.37)
			var at: Vector3 = placed * local
			unequal += int(DrawnGround.in_room(view, local) != layout.ground.at(at.x, at.z) - placed.origin.y)
		check_eq(unequal, 0, "room %s on the land is read as the land" % id)
		check((layout.asked == 0) == (id == "1"), "only a room that may be swum is asked for its water at each read (%s: %d)" % [id, layout.asked])
		view.free()

static func height_in(a: Vector3, b: Vector3, c: Vector3, at: Vector2) -> float:
	var v0 := Vector2(b.x - a.x, b.z - a.z)
	var v1 := Vector2(c.x - a.x, c.z - a.z)
	var v2 := Vector2(at.x - a.x, at.y - a.z)
	var den: float = v0.x * v1.y - v1.x * v0.y
	if absf(den) < 1e-9:
		return NAN
	var u: float = (v2.x * v1.y - v1.x * v2.y) / den
	var v: float = (v0.x * v2.y - v2.x * v0.y) / den
	if u < -1e-6 or v < -1e-6 or u + v > 1.0 + 1e-6:
		return NAN
	return a.y + u * (b.y - a.y) + v * (c.y - a.y)
