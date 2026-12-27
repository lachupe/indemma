# tier: fast
extends "res://tests/test_support.gd"


const Ring0TilesScript = preload("res://src/runtime/world/ring0_tiles.gd")

var failed: bool = false

func run() -> void:
	var row: int = Ring0TilesScript.QUADS + 2
	var none := PackedByteArray()
	none.resize(row * row)
	var lattice: Array = Ring0TilesScript.tile_arrays(none)
	var side: int = Ring0TilesScript.QUADS + 1
	check_eq(surface_vertices(lattice).size(), side * side, "a tile without a cut has the lattice's vertices")
	check_eq(surface_triangles(lattice).size(), Ring0TilesScript.QUADS * Ring0TilesScript.QUADS * 2,
		"a tile without a cut has the lattice's two triangles a quad")
	whole(lattice, "the lattice tile")
	var one := none.duplicate()
	one[(5 + 1) * row + 7 + 1] = 1
	var single: Array = Ring0TilesScript.tile_arrays(one)
	whole(single, "a tile with one cut quad")
	check_eq(surface_vertices(single).size(), side * side + 9, "one cut quad alone adds its nine inner points")
	var odd := none.duplicate()
	odd[(6 + 1) * row + 7 + 1] = 1
	whole(Ring0TilesScript.tile_arrays(odd), "a tile with one cut quad of odd parity")
	var pair := odd.duplicate()
	pair[(6 + 1) * row + 8 + 1] = 1
	whole(Ring0TilesScript.tile_arrays(pair), "a tile with two cut quads side by side")
	for seed: int in [1, 2, 3, 4]:
		for tile: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 2)]:
			whole(Ring0TilesScript.tile_arrays(field_cuts(tile, seed)), "seed %d tile %s" % [seed, str(tile)])
		seams(seed)
	var all := PackedByteArray()
	all.resize(row * row)
	all.fill(1)
	var full: Array = Ring0TilesScript.tile_arrays(all)
	var fine: int = Ring0TilesScript.QUADS * Ring0TilesScript.SUB
	check_eq(surface_vertices(full).size(), (fine + 1) * (fine + 1), "a tile all cut has the 4x4 cut's vertices")
	check_eq(surface_triangles(full).size(), fine * fine * 2, "a tile all cut has the 4x4 cut's triangles")
	whole(full, "the tile all cut")
	shifted()
	sparse()
	worker()
	print("ring0_tiles_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

class OneCut extends GroundHeight:
	var quad := Vector2i.ZERO
	func quad_index(x: float, z: float) -> Vector2:
		return Vector2((x - 1.0) / Ring0TilesScript.SPACING, (z - 1.0) / Ring0TilesScript.SPACING)
	func quad_cut(i: int, j: int) -> bool:
		return Vector2i(i, j) == quad

func shifted() -> void:
	var ground := OneCut.new()
	var shift := Vector2(416.0, 560.0)
	ground.quad = Vector2i(5 + int(shift.x / Ring0TilesScript.SPACING), 7 + int(shift.y / Ring0TilesScript.SPACING))
	var row: int = Ring0TilesScript.QUADS + 2
	check(Ring0TilesScript.tile_cuts(ground, Vector2i.ZERO, shift)[(7 + 1) * row + 5 + 1] != 0, "a tile refines the cut under it through the window's origin")
	check(not Ring0TilesScript.any_own_cut(Ring0TilesScript.tile_cuts(ground, Vector2i.ZERO)), "the same cut is not under the tile without the shift")

func fixture() -> GroundHeight:
	var ground := GroundHeight.new()
	ground.land.per = 8
	ground.land.west = -15
	ground.land.north = 15
	ground.land.cuts = Image.create_empty(256, 256, false, Image.FORMAT_R8)
	return ground

func sparse() -> void:
	var ground := fixture()
	var cuts: Image = ground.land.cuts
	check(Ring0TilesScript.snapshot(ground, Vector2i.ZERO, Vector2.ZERO) == null, "skip a blank cut region")
	for point: Vector2i in [Vector2i.ZERO, Vector2i(255, 255), Vector2i(123, 123), Vector2i(141, 140), Vector2i(140, 141)]:
		cuts.set_pixel(point.x, point.y, Color8(3, 0, 0))
	for shift: Vector2 in [Vector2.ZERO, Vector2(16, 0), Vector2(0, 16), Vector2(16, 16)]:
		for i: int in [-8, -1, 0, 1, 8]:
			var at := Vector2i(i, i)
			var cut: PackedByteArray = Ring0TilesScript.tile_cuts(ground, at, shift)
			var tile: Ring0TilesScript.Tile = Ring0TilesScript.snapshot(ground, at, shift)
			if Ring0TilesScript.any_own_cut(cut):
				check(tile != null, "keep a refined tile at %s shift %s" % [at, shift])
				if tile != null:
					Ring0TilesScript.topology([tile])
					check(tile.arrays == Ring0TilesScript.tile_arrays(cut), "clipped snapshot preserves the full halo at %s shift %s" % [at, shift])
	ground.land.cuts = null
	check(Ring0TilesScript.snapshot(ground, Vector2i.ZERO, Vector2.ZERO) == null, "absent or disabled cuts share the lattice")

class ObservedTiles extends Ring0TilesScript:
	var received: Dictionary[Vector2i, Array] = {}

	func _take(batch: Array[Ring0TilesScript.Tile]) -> void:
		for tile: Ring0TilesScript.Tile in batch:
			received[tile.at] = tile.arrays
		super._take(batch)

	func synchronous() -> Dictionary[Vector2i, Array]:
		var expected: Dictionary[Vector2i, Array] = {}
		for at: Vector2i in _wanted:
			var cut: PackedByteArray = tile_cuts(ground, at, to_ground)
			if any_own_cut(cut):
				expected[at] = tile_arrays(cut)
				_mesh(expected[at])
		return expected

	func requested() -> int:
		return _wanted.size()

	func pending(at: Vector2i) -> bool:
		return _pending.has(at) and not _wanted.has(at)

	func queued() -> bool:
		return _jobs.pending() > 0

	func outstanding() -> bool:
		return not _pending.is_empty() or _jobs.pending() > 0

	func drain() -> void:
		_jobs.drain()
		_jobs.poll()

	func finish(lane: GroundJobs) -> void:
		while build_step(-1, lane):
			_jobs.drain()

func worker() -> void:
	var ground := fixture()
	for i: int in range(256):
		ground.land.cuts.set_pixel(i, i, Color8(3, 0, 0))
	var tiles := ObservedTiles.new()
	root.add_child(tiles)
	tiles.setup(null)
	tiles.use_ground(ground)
	tiles.show_square(Vector2i.ZERO)
	var lane := GroundJobs.new()
	lane.guarded(Callable())
	var requested: int = tiles.requested()
	var started: int = Time.get_ticks_usec()
	var expected: Dictionary[Vector2i, Array] = tiles.synchronous()
	var live: int = Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	tiles.finish(lane)
	var elapsed: int = Time.get_ticks_usec() - started
	print("Adaptive diagonal cliff, %d requested, %d refined. Synchronous %.2f ms, worker main %.2f ms, drained wall %.2f ms" % [
		requested, expected.size(), live / 1000.0, tiles.built_ms, elapsed / 1000.0])
	check(tiles.complete() and tiles.built == requested and not expected.is_empty(), "a worker arrival resolves every requested tile once")
	for at: Vector2i in tiles.meshes:
		check((tiles.meshes[at] != tiles.lattice_mesh) == expected.has(at), "share exactly the plain tiles at %s" % at)
	for at: Vector2i in expected:
		check(tiles.received.get(at) == expected[at], "the worker preserves vertices, colours and indices at %s" % at)
	tiles.received.clear()
	tiles.use_ground(ground, Vector2(16, 0))
	tiles.build_step(-1, lane)
	check(tiles.queued(), "a shift requests new topology")
	tiles.use_ground(ground, Vector2(0, 16))
	tiles.drain()
	check(tiles.received.is_empty() and tiles.meshes.is_empty(), "a second shift rejects old worker results")
	tiles.build_step(-1, lane)
	check(tiles.queued(), "the current ground has outstanding work")
	var replacement := fixture()
	replacement.land.cuts.set_pixel(130, 130, Color8(3, 0, 0))
	tiles.use_ground(replacement, Vector2(0, 16))
	tiles.drain()
	check(tiles.received.is_empty() and tiles.meshes.is_empty(), "replacing the ground rejects old worker results")
	tiles.build_step(-1, lane)
	check(tiles.queued(), "replacement cuts request topology")
	replacement.land.cuts = null
	tiles.use_ground(replacement, Vector2(0, 16))
	tiles.drain()
	tiles.build_step(-1, lane)
	check(tiles.received.is_empty() and tiles.complete() and tiles.meshes.values().count(tiles.lattice_mesh) == requested, "disabling cuts discards outstanding topology")
	walk(tiles, lane)
	tiles.free()

func walk(tiles: ObservedTiles, lane: GroundJobs) -> void:
	var ground := fixture()
	var reach: int = Ring0TilesScript.TILES / 2 + 1
	var departing := Vector2i(-reach, 0)
	var arriving := Vector2i(reach + 1, 0)
	var step := Vector2i(1, 0)
	ground.land.cuts = Image.create_empty(288, 256, false, Image.FORMAT_R8)
	for at: Vector2i in [departing, Vector2i.ZERO, arriving]:
		var centre: Vector2 = Ring0TilesScript.square_centre(at)
		var point := Vector2i(ground.quad_index(centre.x, centre.y))
		ground.land.cuts.set_pixel(point.x, point.y, Color8(3, 0, 0))
	tiles.use_ground(ground)
	tiles.build_step(-1, lane)
	check(tiles.pending(departing) and tiles.pending(Vector2i.ZERO), "departing and overlapping tiles are pending before a step")
	var before: float = tiles.built_ms
	var started: int = Time.get_ticks_usec()
	tiles.show_square(step)
	check(tiles.pending(Vector2i.ZERO), "the overlap reuses work already requested")
	tiles.finish(lane)
	var elapsed: int = Time.get_ticks_usec() - started
	print("Adaptive pending step, build main %.2f ms, drained wall with window move %.2f ms" % [tiles.built_ms - before, elapsed / 1000.0])
	check(tiles.complete() and not tiles.outstanding(), "walking resolves the new window")
	check(tiles.received.has(departing) and not tiles.meshes.has(departing), "a departed worker result is never uploaded")
	check(tiles.received.has(Vector2i.ZERO) and tiles.received.has(arriving), "the overlap and new column both receive geometry")
	for j: int in range(-reach, reach + 1):
		for i: int in range(-reach, reach + 1):
			var at := Vector2i(i, j) + step
			var cut: PackedByteArray = Ring0TilesScript.tile_cuts(ground, at)
			if Ring0TilesScript.any_own_cut(cut):
				check(tiles.meshes.has(at) and tiles.meshes[at] != tiles.lattice_mesh and tiles.received.get(at) == Ring0TilesScript.tile_arrays(cut), "walk preserves refined geometry at %s" % at)
			else:
				check(tiles.meshes.get(at) == tiles.lattice_mesh, "walk preserves plain geometry at %s" % at)
			if tiles.shown.has(at):
				check(tiles.shown[at].mesh == tiles.meshes.get(at), "walk displays the resolved mesh at %s" % at)

func field(gx: int, gy: int, seed: int) -> bool:
	var a: float = sin(gx * 0.37 + seed * 1.7) + sin(gy * 0.29 - seed) + sin((gx + gy) * 0.11 + seed * 0.5)
	var hash: int = (gx * 73856093) ^ (gy * 19349663) ^ (seed * 83492791)
	return absf(a) < 0.45 or (hash & 31) == 0

func field_cuts(tile: Vector2i, seed: int) -> PackedByteArray:
	var row: int = Ring0TilesScript.QUADS + 2
	var cut := PackedByteArray()
	cut.resize(row * row)
	for j: int in range(row):
		for i: int in range(row):
			var gx: int = tile.x * Ring0TilesScript.QUADS + i - 1
			var gy: int = tile.y * Ring0TilesScript.QUADS + j - 1
			cut[j * row + i] = 1 if field(gx, gy, seed) else 0
	return cut

func surface_vertices(arrays: Array) -> Dictionary[Vector2i, bool]:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var out: Dictionary[Vector2i, bool] = {}
	for k: int in range(vertices.size()):
		if colours[k].r < 0.5:
			out[small(vertices[k])] = true
	return out

func small(v: Vector3) -> Vector2i:
	var step: float = Ring0TilesScript.SPACING / float(Ring0TilesScript.SUB)
	return Vector2i(roundi(v.x / step), roundi(v.z / step))

func surface_triangles(arrays: Array) -> Array[Array]:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var out: Array[Array] = []
	for t: int in range(0, indices.size(), 3):
		if colours[indices[t]].r > 0.5 or colours[indices[t + 1]].r > 0.5 or colours[indices[t + 2]].r > 0.5:
			continue
		out.append([small(vertices[indices[t]]), small(vertices[indices[t + 1]]), small(vertices[indices[t + 2]])])
	return out

func whole(arrays: Array, what: String) -> void:
	var triangles: Array[Array] = surface_triangles(arrays)
	var points: Dictionary[Vector2i, bool] = surface_vertices(arrays)
	var span: int = Ring0TilesScript.QUADS * Ring0TilesScript.SUB
	var area: int = 0
	var flat: int = 0
	var anticlockwise: int = 0
	var edges: Dictionary[Vector4i, int] = {}
	var middles: int = 0
	for tri: Array in triangles:
		var a: Vector2i = tri[0]
		var b: Vector2i = tri[1]
		var c: Vector2i = tri[2]
		var twice: int = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
		if twice == 0:
			flat += 1
		elif twice < 0:
			anticlockwise += 1
		area += absi(twice)
		for e: Array in [[a, b], [b, c], [c, a]]:
			var p: Vector2i = e[0]
			var q: Vector2i = e[1]
			var key := Vector4i(p.x, p.y, q.x, q.y)
			edges[key] = edges.get(key, 0) + 1
			var d: Vector2i = q - p
			var g: int = gcd(absi(d.x), absi(d.y))
			for k: int in range(1, g):
				if points.has(p + d / g * k):
					middles += 1
	check(flat == 0, "%s: no triangle of no area (%d)" % [what, flat])
	check(anticlockwise == 0, "%s: every triangle clockwise seen from above (%d not)" % [what, anticlockwise])
	check_eq(area, span * span * 2, "%s: the triangles cover the tile once" % what)
	check(middles == 0, "%s: no vertex in the middle of an edge (%d)" % [what, middles])
	var bad: int = 0
	for key: Vector4i in edges:
		var back := Vector4i(key.z, key.w, key.x, key.y)
		var border: bool = (key.x == key.z and (key.x == 0 or key.x == span)) or (key.y == key.w and (key.y == 0 or key.y == span))
		if edges[key] != 1 or (border and edges.has(back)) or (not border and edges.get(back, 0) != 1):
			bad += 1
	check(bad == 0, "%s: every inner edge between two triangles of opposite winding, every border edge one (%d not)" % [what, bad])

func seams(seed: int) -> void:
	var span: int = Ring0TilesScript.QUADS * Ring0TilesScript.SUB
	var here: Dictionary[Vector2i, bool] = surface_vertices(Ring0TilesScript.tile_arrays(field_cuts(Vector2i(0, 0), seed)))
	var east: Dictionary[Vector2i, bool] = surface_vertices(Ring0TilesScript.tile_arrays(field_cuts(Vector2i(1, 0), seed)))
	var south: Dictionary[Vector2i, bool] = surface_vertices(Ring0TilesScript.tile_arrays(field_cuts(Vector2i(0, 1), seed)))
	var east_wrong: int = 0
	var south_wrong: int = 0
	for k: int in range(span + 1):
		if here.has(Vector2i(span, k)) != east.has(Vector2i(0, k)):
			east_wrong += 1
		if here.has(Vector2i(k, span)) != south.has(Vector2i(k, 0)):
			south_wrong += 1
	check(east_wrong == 0 and south_wrong == 0, "seed %d: the tiles beside each other share their edge's vertices (%d east, %d south)"
		% [seed, east_wrong, south_wrong])

func gcd(a: int, b: int) -> int:
	while b != 0:
		var t: int = a % b
		a = b
		b = t
	return a
