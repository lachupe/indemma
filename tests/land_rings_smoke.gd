# tier: fast
extends "res://tests/test_support.gd"

const LandRings = preload("res://src/runtime/world/land_rings.gd")

var failed: bool = false

func run() -> void:
	check(LandRings.hole(0) == Rect2i(), "ring 0 is a full square")
	for index: int in range(1, LandRings.LEVELS):
		var made: Array = LandRings.arrays(LandRings.grid(index), LandRings.spacing(index), LandRings.hole(index))
		var missing: Rect2i = whole(made, index)
		check(missing.size.x > 0 and missing.size.y > 0, "ring %d leaves a hole under the finer ring" % index)
		covered_everywhere(index, missing)
	print("land_rings_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func covered_everywhere(index: int, missing: Rect2i) -> void:
	var step: float = LandRings.spacing(index)
	var reach: float = LandRings.half(index)
	var left_out := Rect2(Vector2(missing.position) * step - Vector2.ONE * reach, Vector2(missing.size) * step)
	var guard: float = LandRings.GUARD * step
	var offsets: Array[float] = []
	for k: int in range(int(LandRings.period(index) / LandRings.FINEST)):
		offsets.append(LandRings.LATTICE + k * LandRings.FINEST)
	var worst: String = ""
	var forms: Array[bool] = [false, true] if index == 1 else [false]
	for tiled: bool in forms:
		for y: float in offsets:
			for x: float in offsets:
				var at := Vector2(x, y)
				var hole_there := Rect2(left_out.position + LandRings.centre(index, at), left_out.size)
				var finer: Rect2 = LandRings.square(index - 1, at, tiled).grow(-guard)
				if worst.is_empty() and not finer.encloses(hole_there):
					worst = "at %s (ring 0 %s): hole %s, finer square less the guard %s" % [at, "tiled" if tiled else "one mesh", hole_there, finer]
	check(worst.is_empty(), "ring %d: every quad left out lies inside the finer ring's square with a guard quad to spare, at every snap offset %s" % [index, worst])

func whole(made: Array, index: int) -> Rect2i:
	var across: int = LandRings.grid(index)
	var step: float = LandRings.spacing(index)
	var reach: float = LandRings.half(index)
	var vertices: PackedVector3Array = made[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = made[Mesh.ARRAY_COLOR]
	var indices: PackedInt32Array = made[Mesh.ARRAY_INDEX]
	var used := PackedInt32Array()
	used.resize(vertices.size())
	var quads: Dictionary[Vector2i, Array] = {}
	var edges: Dictionary[Vector4i, int] = {}
	var clockwise: bool = true
	var skirt_on_edge: bool = true
	for t: int in range(indices.size() / 3):
		var corner: Array[Vector3] = []
		var skirt: bool = false
		for k: int in range(3):
			used[indices[t * 3 + k]] += 1
			corner.append(vertices[indices[t * 3 + k]])
			skirt = skirt or colours[indices[t * 3 + k]].r > 0.5
		if skirt:
			for point: Vector3 in corner:
				skirt_on_edge = skirt_on_edge and (is_equal_approx(absf(point.x), reach) or is_equal_approx(absf(point.z), reach))
			continue
		var a: Vector3 = corner[0]
		var b: Vector3 = corner[1]
		var c: Vector3 = corner[2]
		clockwise = clockwise and ((b.x - a.x) * (c.z - a.z) - (b.z - a.z) * (c.x - a.x)) > 0.0
		var middle: Vector3 = (a + b + c) / 3.0
		var quad := Vector2i(floori((middle.x + reach) / step), floori((middle.z + reach) / step))
		if not quads.has(quad):
			quads[quad] = []
		quads[quad].append(corner)
		for k: int in range(3):
			var p: Vector3 = corner[k]
			var q: Vector3 = corner[(k + 1) % 3]
			var key := Vector4i(roundi(minf(p.x, q.x)), roundi(minf(p.z, q.z)), roundi(maxf(p.x, q.x)), roundi(maxf(p.z, q.z)))
			edges[key] = edges.get(key, 0) + 1
	check(clockwise, "ring %d: every face of its surface looks up (clockwise from above)" % index)
	check(skirt_on_edge, "ring %d: its skirt hangs on its outer edge only" % index)
	check(not used.has(0), "ring %d: no vertex is left unused" % index)
	var cut_right: bool = true
	var low := Vector2i(across, across)
	var high := Vector2i(-1, -1)
	var gone: int = 0
	for j: int in range(across):
		for i: int in range(across):
			var quad := Vector2i(i, j)
			if not quads.has(quad):
				gone += 1
				low = low.min(quad)
				high = high.max(quad)
				continue
			cut_right = cut_right and diagonal_of(quads[quad], i, j, step, reach)
	check(cut_right, "ring %d: each quad is two triangles cut on the diagonal of its parity" % index)
	var missing := Rect2i(low, high - low + Vector2i.ONE) if gone > 0 else Rect2i()
	check(gone == missing.get_area(), "ring %d: the quads left out are one square" % index)
	var once: int = 0
	var more: int = 0
	for key: Vector4i in edges:
		once += 1 if edges[key] == 1 else 0
		more += 1 if edges[key] > 2 else 0
	check(more == 0 and once == 4 * across + 2 * (missing.size.x + missing.size.y),
		"ring %d: its surface is closed but for its outer edge and the hole's rim (%d edges with one face, %d with more than two)" % [index, once, more])
	return missing

func diagonal_of(triangles: Array, i: int, j: int, step: float, reach: float) -> bool:
	if triangles.size() != 2:
		return false
	var north_west := Vector3(i * step - reach, 0.0, j * step - reach)
	var ends: Array[Vector3] = []
	if ((i + j) & 1) == 0:
		ends.append_array([north_west, north_west + Vector3(step, 0.0, step)])
	else:
		ends.append_array([north_west + Vector3(step, 0.0, 0.0), north_west + Vector3(0.0, 0.0, step)])
	for end: Vector3 in ends:
		if not ((triangles[0] as Array).has(end) and (triangles[1] as Array).has(end)):
			return false
	return true
