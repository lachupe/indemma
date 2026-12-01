class_name RoomRelief
extends RefCounted

## The meta a floor mesh a worker is still making keeps its arrays' inputs under (RoomPlans.defer_floor()).
const FLOOR_INPUTS: StringName = &"floor_inputs"

# The ground a room's own floor draws (moved out of MapTerrain, 2026-10-17 part B): what stands in a room reads its height
# here. A room the surface owns reads GroundHeight.at() (the land is its ground); a room with a plate of its own (an indoor or
# built floor, a deck, a room of a space) reads the grid its floor mesh was laid on.

## The grid a shaped floor was laid on (R.3, docs/current/ground-and-ways.md, "Heights: GroundHeight": the floor as drawn is the truth, never the
## function worked out again): its lines east (`xs`) and north (`zs`), and the height where they cross (`ys`, row by
## row), read back from relief_arrays()' vertices, the lines a hole adds included and the copy laid under it (`drop`)
## left out. Kept on the floor's mesh as its "floor_grid" (keep_grid()).
static func relief_grid(arrays: Array) -> Dictionary:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if vertices.is_empty():
		return {}
	var xs := PackedFloat32Array()
	var zs := PackedFloat32Array()
	var ys := PackedFloat32Array()
	var width: int = 0
	while width < vertices.size() and vertices[width].z == vertices[0].z:
		xs.append(vertices[width].x)
		width += 1
	var row: int = 0
	while (row + 1) * width <= vertices.size():
		var z: float = vertices[row * width].z
		# The copy laid under the floor starts again from the first row.
		if row > 0 and z <= zs[row - 1]:
			break
		zs.append(z)
		for column: int in range(width):
			ys.append(vertices[row * width + column].y)
		row += 1
	return {"xs": xs, "zs": zs, "ys": ys}

## Keeps the grid `arrays` were laid on with the floor's `mesh` they are added to (relief_grid()).
static func keep_grid(mesh: ArrayMesh, arrays: Array) -> void:
	mesh.set_meta("floor_grid", relief_grid(arrays))

## The height of a kept grid (relief_grid()) at `at`, on the triangle its mesh splits the square round `at` into
## (corner a to corner c, as relief_arrays() does), clamped to the grid at its edges. NAN for no grid.
static func grid_height(grid: Dictionary, at: Vector2) -> float:
	var xs: PackedFloat32Array = grid.get("xs", PackedFloat32Array())
	var zs: PackedFloat32Array = grid.get("zs", PackedFloat32Array())
	var ys: PackedFloat32Array = grid.get("ys", PackedFloat32Array())
	if xs.size() < 2 or zs.size() < 2 or ys.size() != xs.size() * zs.size():
		return NAN
	var column: int = clampi(xs.bsearch(at.x, true) - 1, 0, xs.size() - 2)
	var row: int = clampi(zs.bsearch(at.y, true) - 1, 0, zs.size() - 2)
	var fx: float = clampf((at.x - xs[column]) / (xs[column + 1] - xs[column]), 0.0, 1.0)
	var fz: float = clampf((at.y - zs[row]) / (zs[row + 1] - zs[row]), 0.0, 1.0)
	var width: int = xs.size()
	var a: float = ys[row * width + column]
	var c: float = ys[(row + 1) * width + column + 1]
	if fx >= fz:
		var b: float = ys[row * width + column + 1]
		return a + fx * (b - a) + fz * (c - b)
	var d: float = ys[(row + 1) * width + column]
	return a + fz * (d - a) + fx * (c - d)

## The lines a shaped floor is laid on (relief_arrays()): [xs, zs, cuts] -- its lines east and north, the regular
## RELIEF_STEP lattice with lines added along the edges of the openings so that they are cut exactly, and the openings
## that cut it. Shared with deferred_height(), so the ground read before a worker's arrays come is the mesh's.
static func relief_lines(holes: Array[Rect2]) -> Array:
	var cuts: Array[Rect2] = []
	for hole: Rect2 in holes:
		if hole.has_area() and hole.intersects(Rect2(-8.0, -8.0, 16.0, 16.0)):
			cuts.append(hole)
	var xs := PackedFloat32Array()
	var zs := PackedFloat32Array()
	var count: int = int(round(Grid.SIZE / TerrainFacts.RELIEF_STEP)) + 1
	for i: int in range(count):
		xs.append(-8.0 + i * TerrainFacts.RELIEF_STEP)
		zs.append(-8.0 + i * TerrainFacts.RELIEF_STEP)
	for hole: Rect2 in cuts:
		for edge: float in [hole.position.x, hole.end.x]:
			if absf(edge) < 7.99 and not xs.has(edge):
				xs.append(edge)
		for edge: float in [hole.position.y, hole.end.y]:
			if absf(edge) < 7.99 and not zs.has(edge):
				zs.append(edge)
	if not cuts.is_empty():
		xs.sort()
		zs.sort()
	return [xs, zs, cuts]

## The height a floor whose arrays a worker is still making (RoomPlans.defer_floor(): relief_arrays()' arguments as
## `inputs`) will have at `at`, exactly as grid_height() will read it off the grid kept with its mesh once they are laid:
## the same lines (relief_lines()), the same corners worked out by the same function and kept as the mesh keeps its
## vertices (32-bit), the same triangle, clamped at the edges alike. drawn_height() is the even lattice, unclamped: on a
## floor cut by an opening and past the edges it stood up to 0.2 off, so a room built in steps differed from the room
## built at once in everything its build stood on the ground (props, sides' pieces, markers).
static func deferred_height(inputs: Array, at: Vector2) -> float:
	var relief: PackedFloat32Array = inputs[0]
	var holes: Array[Rect2] = []
	holes.assign(inputs[1])
	var land_edge: PackedFloat32Array = inputs[4]
	var lines: Array = relief_lines(holes)
	var xs: PackedFloat32Array = lines[0]
	var zs: PackedFloat32Array = lines[1]
	var column: int = clampi(xs.bsearch(at.x, true) - 1, 0, xs.size() - 2)
	var row: int = clampi(zs.bsearch(at.y, true) - 1, 0, zs.size() - 2)
	var cell_xs := PackedFloat32Array([xs[column], xs[column + 1]])
	var cell_zs := PackedFloat32Array([zs[row], zs[row + 1]])
	var ys := PackedFloat32Array()
	for z: float in cell_zs:
		for x: float in cell_xs:
			ys.append(ReliefHeight.ground_height(relief, land_edge, Vector2(x, z)))
	return grid_height({"xs": cell_xs, "zs": cell_zs, "ys": ys}, at)

