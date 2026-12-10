class_name BankMesh
extends RefCounted
## A low earth bank drawn as one continuous mesh (FIX.415). The bake lays a bank (and a gully's or ditch's lip, a dune) as a chain of "mound"
## pieces; drawn one stand-in a piece they read as loose boulders on the grass. SideDraw hands the mound pieces of a tile (and those of its
## neighbours reaching into it) to build(), which lays them over one lattice as a height field and draws that: each piece a soft cap, the caps
## joined (their maximum, and each piece to its two nearest by a capsule so a gap in the chain is bridged), the outline and the height wandering with value noise of the world's place, so no two banks and no two
## places on one bank alike and the ends taper to nothing where the chain ends. Grass on the top, soil where it is steep and at its foot.
##
## The ground is the land's own (`land`, GroundHeight: the triangles the terrain draws), read at every vertex, so the bank lies on the land
## wherever the land runs, a steep step too (FIX.544: the pieces' own z blended by distance stood off a steep step as a light-green sheet,
## "ribbons", where a run's pieces sat at different heights across the step). Only where no land is known (`land` NAN: a local frame's tiles)
## is the ground the pieces' z, blended by distance (inverse of the cap's shape). The whole bank is sunk SINK into the ground and the land
## hides its edge, so no floating end and no seam. Cells are laid on a lattice of STEP units from the mesh's own origin, so two tiles' meshes share their vertices
## at the border (a cell belongs to the tile its lower corner is in) and meet without a seam.

## The mesh name of the file this draws (SideDraw does not draw it any other way).
const MESH: String = "mound"
## Lattice step (units; divides the tile).
const STEP: float = 0.5
## How far the bank is sunk into the ground estimate (the visible edge is where the cap rises past it).
const SINK: float = 0.1
## Past the visible edge the skirt falls this much more into the ground (the land across a slope is lower than the pieces' own row say).
const SKIRT: float = 0.7
## The pieces' base is under the land by a little (bake FOOT: [-bury, +0.05]); the ground is this above it.
const GROUND_LIFT: float = 0.0
## Where the land is read (`land`), the bank's base stands this far under it: the bake seats a mound a share of its height into the land
## (bake/side_pieces/side_pieces.py SPEC "bank": 0.1 to 0.5 of 0.7, about 0.2), and the bank's approved height is the one it had on its pieces' own z.
const LAND_SINK: float = 0.2
## A piece whose land rises this much a unit or more has no cap: a bank is a rise on near-level land; on a hillside or a step the land is
## the bank, and a mound laid on it read as a pale torn sheet (FIX.544: 2736, 2733, 118878, 13882 at slopes of 0.3 to 0.6; the room
## bands' STEEP_BANK, 0.7, let them stand). The chain tapers to such a piece as to an end. Read over STEEP_REACH either way, the larger axis's.
const STEEP: float = 0.25
const STEEP_REACH: float = 2.0
## Visible height of a piece's cap against the piece's height, and the most any bank stands (the caps' sum is held to it).
const HEIGHT_SHARE: float = 0.9
const MIN_HEIGHT: float = 0.4
const MAX_PIECE: float = 0.7
const CAP: float = 0.85
## A piece's cap reaches this share of its width past its middle, wandering by OUTLINE_WANDER of itself.
const REACH_SHARE: float = 0.5
## No piece's cap reaches further than this from its line (units): a bank is a narrow ridge whatever footprint the bake gave the piece.
const MAX_REACH: float = 1.25
## A piece is joined to its two nearest within this (units).
const LINK: float = 6.5
## A neighbouring tile's piece within this of the window joins in (its cap and its noise reach).
const REACH_MARGIN: float = 5.0
const OUTLINE_WANDER: float = 0.22
const HEIGHT_WANDER: float = 0.4
## The noise's wavelengths (units): the outline and the crest.
const OUTLINE_WAVE: float = 2.6
const CREST_WAVE: float = 3.4
## The ground's own grass as drawn (sampled off the terrain around the banks in the pictures), so the bank's foot fades into it.
const GRASS := Color(0.41, 0.46, 0.35)
const GRASS_DARK := Color(0.36, 0.42, 0.31)
const SOIL := Color(0.36, 0.29, 0.20)
## A tint is earth (a bank, a ditch's lip: grass over soil) within this distance of the soil colour in RGB, sand (a dune) beyond SAND_FROM.
const EARTH_TINT := Color8(0x6b, 0x5a, 0x45)
const EARTH_NEAR: float = 0.18
const SAND_FROM: float = 0.38

## The mesh of the bank the pieces make, or null where they make none. `centres` holds each piece's place in the mesh's frame (x east, y the
## piece's z, z south), `widths` and `heights` the bake's footprint diameter and height, `tints` the bake's colour. Only the lattice cells
## whose lower corner lies in `window` (x, z of the mesh's frame) are drawn; `world` is the place of the mesh's origin in the bake's frame
## (east, north), for the noise. `sides` holds each piece's edge id: a piece is linked only to pieces of its own side, and only along the run
## (one neighbour each way), so two sides' banks, or parallel runs, never merge into one mass; empty means all one side. Where caps overlap the
## higher wins (a maximum), so no bank is wider or taller than one piece's own bounds. `land` (x, z of the mesh's frame) -> the land's height
## there in the mesh's frame, NAN where no land is known (then the pieces' estimate); every caller says it (SideDraw.land_of()).
static func build(centres: PackedVector3Array, widths: PackedFloat32Array, heights: PackedFloat32Array, tints: PackedColorArray,
		window: Rect2, world: Vector2, land: Callable, sides: PackedInt32Array = PackedInt32Array()) -> ArrayMesh:
	return mesh_of(arrays_of(centres, widths, heights, tints, window, world, land, sides))

## The mesh of surface arrays `arrays` (arrays_of()), null where they are empty: the main thread's half of build().
static func mesh_of(arrays: Array) -> ArrayMesh:
	if arrays.is_empty():
		return null
	var made := ArrayMesh.new()
	GpuReadback.add_shown(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made

## build()'s surface arrays (Mesh.ARRAY_MAX long), [] where the pieces make no bank: on any thread `land` may be called from
## (PERF.14: SideDraw.pose_tile() on a worker, its land a GroundHeight.frozen()).
static func arrays_of(centres: PackedVector3Array, widths: PackedFloat32Array, heights: PackedFloat32Array, tints: PackedColorArray,
		window: Rect2, world: Vector2, land: Callable, sides: PackedInt32Array = PackedInt32Array()) -> Array:
	if centres.is_empty():
		return []
	var x0: int = floori(window.position.x / STEP) - 1
	var z0: int = floori(window.position.y / STEP) - 1
	var nx: int = ceili(window.size.x / STEP) + 3
	var nz: int = ceili(window.size.y / STEP) + 3
	var total: int = nx * nz
	var covered := PackedByteArray()
	covered.resize(total)
	var sumsq := PackedFloat32Array()
	sumsq.resize(total)
	var ground := PackedFloat32Array()
	ground.resize(total)
	var weight := PackedFloat32Array()
	weight.resize(total)
	var soil := PackedColorArray()
	soil.resize(total)
	var wander := PackedFloat32Array()   # the outline's noise at a vertex, NAN until read
	wander.resize(total)
	wander.fill(NAN)
	# A piece standing on steep land has no cap (STEEP).
	var flat := PackedFloat32Array()
	flat.resize(centres.size())
	for k: int in range(centres.size()):
		flat[k] = 0.0 if land_slope(land, centres[k].x, centres[k].z, STEEP_REACH) >= STEEP else 1.0
	# Each piece is a capsule to its nearest neighbours (the chain's links), so a gap in the bake's chain is bridged and the bank is one ridge.
	var links: Array[Vector2i] = []
	for k: int in range(centres.size()):
		links.append(Vector2i(k, k))
		# The run's neighbours: the nearest piece of the same side, then the nearest of that side lying the other way (the run goes on, not beside).
		var first: int = -1
		var first_gap: float = INF
		var first_dir := Vector2.ZERO
		for j: int in range(centres.size()):
			if j == k or (not sides.is_empty() and sides[j] != sides[k]):
				continue
			var off := Vector2(centres[j].x - centres[k].x, centres[j].z - centres[k].z)
			if off.length() <= LINK and off.length() < first_gap:
				first = j
				first_gap = off.length()
				first_dir = off
		if first < 0:
			continue
		if first > k or first_gap > 0.0:
			links.append(Vector2i(k, first))
		var second: int = -1
		var second_gap: float = INF
		for j: int in range(centres.size()):
			if j == k or j == first or (not sides.is_empty() and sides[j] != sides[k]):
				continue
			var off := Vector2(centres[j].x - centres[k].x, centres[j].z - centres[k].z)
			if off.length() <= LINK and off.length() < second_gap and off.dot(first_dir) < 0.0 and off.normalized().dot(first_dir.normalized()) < -0.3:
				second = j
				second_gap = off.length()
		if second >= 0:
			links.append(Vector2i(k, second))
	for link: Vector2i in links:
		var a: Vector3 = centres[link.x]
		var b: Vector3 = centres[link.y]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var along: float = maxf(ab.length_squared(), 0.000001)
		var reach_a: float = minf(widths[link.x] * REACH_SHARE, MAX_REACH)
		var reach_b: float = minf(widths[link.y] * REACH_SHARE, MAX_REACH)
		var peak_a: float = (clampf(heights[link.x], MIN_HEIGHT, MAX_PIECE) * HEIGHT_SHARE + SINK) * flat[link.x]
		var peak_b: float = (clampf(heights[link.y], MIN_HEIGHT, MAX_PIECE) * HEIGHT_SHARE + SINK) * flat[link.y]
		var far: float = maxf(reach_a, reach_b) * (1.0 + OUTLINE_WANDER) * 1.25 + STEP
		var ia: int = maxi(floori((minf(a.x, b.x) - far) / STEP) - x0, 0)
		var ib: int = mini(ceili((maxf(a.x, b.x) + far) / STEP) - x0, nx - 1)
		var ja: int = maxi(floori((minf(a.z, b.z) - far) / STEP) - z0, 0)
		var jb: int = mini(ceili((maxf(a.z, b.z) + far) / STEP) - z0, nz - 1)
		for j: int in range(ja, jb + 1):
			for i: int in range(ia, ib + 1):
				var v: int = j * nx + i
				var px: float = (x0 + i) * STEP
				var pz: float = (z0 + j) * STEP
				if is_nan(wander[v]):
					wander[v] = noise(world.x + px, world.y - pz, OUTLINE_WAVE, 11)
				var s: float = clampf(((px - a.x) * ab.x + (pz - a.z) * ab.y) / along, 0.0, 1.0)
				var d2: float = (px - a.x - ab.x * s) * (px - a.x - ab.x * s) + (pz - a.z - ab.y * s) * (pz - a.z - ab.y * s)
				var radius: float = lerpf(reach_a, reach_b, s) * (1.0 + OUTLINE_WANDER * wander[v])
				if d2 > pow(radius * 1.25 + STEP, 2.0):
					continue
				covered[v] = 1
				var cap: float = pow(maxf(1.0 - d2 / (radius * radius), 0.0), 2.0)   # a smooth hump: highest on the line, level with the ground at the edge
				var rise: float = lerpf(peak_a, peak_b, s) * cap
				sumsq[v] = maxf(sumsq[v], rise)
				var w: float = cap + 0.05
				ground[v] += w * (lerpf(a.y, b.y, s) + GROUND_LIFT)
				weight[v] += w
				soil[v] += lerp(tints[link.x], tints[link.y], s) * w
	# Height and ground per covered vertex.
	var up := PackedFloat32Array()
	up.resize(total)
	var low := PackedFloat32Array()
	low.resize(total)
	for v: int in range(total):
		if covered[v] == 0:
			continue
		var px: float = (x0 + v % nx) * STEP
		var pz: float = (z0 + v / nx) * STEP
		var crest: float = 1.0 + HEIGHT_WANDER * (0.65 * noise(world.x + px, world.y - pz, CREST_WAVE, 29) + 0.35 * noise(world.x + px, world.y - pz, CREST_WAVE * 0.4, 31))
		var rise: float = sumsq[v] * crest
		rise = rise / pow(1.0 + pow(rise / CAP, 4.0), 0.25)   # held to CAP
		var under: float = float(land.call(px, pz)) if land.is_valid() else NAN
		low[v] = under - LAND_SINK if is_finite(under) else ground[v] / weight[v]
		up[v] = low[v] + rise - SINK - SKIRT * (1.0 - smoothstep(0.0, SINK + 0.1, rise))   # the foot drops away under the land
	var order := PackedInt32Array()   # vertex -> index in the mesh
	order.resize(total)
	order.fill(-1)
	var cells := PackedInt32Array()
	var first_x: int = floori(window.position.x / STEP)
	var first_z: int = floori(window.position.y / STEP)
	var last_x: int = ceili((window.position.x + window.size.x) / STEP) - 1
	var last_z: int = ceili((window.position.y + window.size.y) / STEP) - 1
	for cz: int in range(first_z, last_z + 1):
		for cx: int in range(first_x, last_x + 1):
			var a: int = (cz - z0) * nx + (cx - x0)
			if covered[a] == 1 and covered[a + 1] == 1 and covered[a + nx] == 1 and covered[a + nx + 1] == 1:
				if sumsq[a] + sumsq[a + 1] + sumsq[a + nx] + sumsq[a + nx + 1] > 0.0:
					cells.append(a)
	if cells.is_empty():
		return []
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	for a: int in cells:
		var corners: Array[int] = [a, a + 1, a + nx, a + nx + 1]
		for v: int in corners:
			if order[v] >= 0:
				continue
			order[v] = vertices.size()
			var px: float = (x0 + v % nx) * STEP
			var pz: float = (z0 + v / nx) * STEP
			vertices.append(Vector3(px, up[v], pz))
			var slope := Vector3(
				_at(up, covered, v - 1, v) - _at(up, covered, v + 1, v), 2.0 * STEP, _at(up, covered, v - nx, v) - _at(up, covered, v + nx, v))
			slope = slope.normalized()
			normals.append(slope)
			colours.append(paint(slope.y, up[v] - low[v], soil[v] / weight[v], noise(world.x + px, world.y - pz, 1.3, 53)))
		indices.append_array([order[a], order[a + 1], order[a + nx], order[a + 1], order[a + nx + 1], order[a + nx]])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays

## How steep the land `land` is at (x, z) of the mesh's frame: its rise a unit over `reach` either way, the larger axis's; 0 where the land
## is unknown (no `land`, or NAN there).
static func land_slope(land: Callable, x: float, z: float, reach: float = STEP) -> float:
	if not land.is_valid():
		return 0.0
	var east: float = float(land.call(x + reach, z)) - float(land.call(x - reach, z))
	var south: float = float(land.call(x, z + reach)) - float(land.call(x, z - reach))
	if not is_finite(east) or not is_finite(south):
		return 0.0
	return maxf(absf(east), absf(south)) / (2.0 * reach)

## Height of the field at neighbour vertex `v` where it is covered, else `own` (the edge of the mesh leans no way).
static func _at(heights: PackedFloat32Array, covered: PackedByteArray, v: int, own: int) -> float:
	if v < 0 or v >= covered.size() or covered[v] == 0:
		return heights[own]
	return heights[v]

## How much of earth a tint is, 1 for the soil colour of the bake's bank, ditch and gully, 0 for sand (a dune): by its nearness to the soil colour.
static func earthiness(tint: Color) -> float:
	var gap: float = Vector3(tint.r - EARTH_TINT.r, tint.g - EARTH_TINT.g, tint.b - EARTH_TINT.b).length()
	return 1.0 - smoothstep(EARTH_NEAR, SAND_FROM, gap)

## The colour of a vertex. An earth piece is the ground's grass on its top and low edge (so the foot fades into the ground, no rim), soil only on
## the steep part of its face; a sand piece is its own tint all over, no grass. `rise` is the height above the ground, `patch` -1..1 patchiness.
static func paint(ny: float, rise: float, tint: Color, patch: float) -> Color:
	var earth: float = earthiness(tint)
	var shade: float = clampf(0.5 + 0.5 * patch, 0.0, 1.0)
	var green: Color = GRASS.lerp(GRASS_DARK, shade * 0.8)
	var steep: float = 0.85 * smoothstep(0.78, 0.5, ny) * smoothstep(0.06, 0.25, rise)
	var soil: Color = SOIL.lerp(tint, 0.15)
	var grassy: Color = green.lerp(soil, steep)
	var sand: Color = tint.lerp(tint.darkened(0.12), shade * 0.6)
	return sand.lerp(grassy, earth)

## Smooth value noise in -1..1 at (x, y), one lattice cell `wave` units across, `salt` a different field.
static func noise(x: float, y: float, wave: float, salt: int) -> float:
	var fx: float = x / wave
	var fy: float = y / wave
	var ix: int = floori(fx)
	var iy: int = floori(fy)
	var tx: float = smoothstep(0.0, 1.0, fx - ix)
	var ty: float = smoothstep(0.0, 1.0, fy - iy)
	var top: float = lerpf(_lattice(ix, iy, salt), _lattice(ix + 1, iy, salt), tx)
	var bottom: float = lerpf(_lattice(ix, iy + 1, salt), _lattice(ix + 1, iy + 1, salt), tx)
	return lerpf(top, bottom, ty)

static func _lattice(ix: int, iy: int, salt: int) -> float:
	var n: int = (ix * 73856093) ^ (iy * 19349663) ^ (salt * 83492791)
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xFFFF) / 32767.5 - 1.0
