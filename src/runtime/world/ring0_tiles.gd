extends Node3D

# Ring 0 as world-fixed tiles (Graphics > Land mesh "Adaptive", 2026-10-23): ring 0's cost on the laptop is its vertices,
# 590 k at the 4x4 cut, and a GPU fold of the extra ones gave nothing (they still ran). So each TILE-unit tile is built
# here once, from the cuts GroundHeight loaded with the map: the lattice quads a cut crosses (one of their four edges
# cut) and the ring of quads round them (GroundHeight.quad_refined(): the drawn land follows at() beside a cut too, where
# a wandering cut's face leans into the quads next to it; FIX.268) cut 4x4 as WorldTerrain.ring0_arrays() cuts them,
# every other quad the lattice's own two triangles. A vertex on
# a lattice edge stays only where both quads beside it are cut; elsewhere it folds to an end of the edge (folded()), so
# every edge is whole on both sides, no vertex in the middle of the other's: no crack. The triangles the folding leaves
# of no area are dropped. Tiles without a cut share one mesh. ring0_tiles_smoke.gd.
#
# The square is TILES x TILES tiles round the tile of the point the rings follow (WorldTerrain.follow_point()); missing
# meshes are built a few a frame (build_step()), the square's first, then the tiles round it, and drawn meanwhile as
# the lattice (the shared mesh). The shader stands the vertices on the cut lines and drops the skirt on the square's
# own edge only (ring_centre, ring_half).

## A tile's width in world units, its lattice quads across, and the square's tiles across.
const TILE: float = 32.0
const QUADS: int = 16
const TILES: int = 13
## Ring 0's lattice spacing (WorldTerrain.FINEST) and the cut of a cut quad (WorldTerrain.RING0_SUB).
const SPACING: float = 2.0
const SUB: int = 4
## How long build_step() builds tiles a frame, and how many meshes are kept (the square and more, the nearest kept).
const BUILD_BUDGET_MS: float = 3.0
const KEEP: int = 400
## Up and down from a tile's vertices its box reaches (WorldTerrain.REACH: the shader lifts and drops them).
const REACH: float = 340.0

## The land's material (ring 0's, the bake's variant swapped on it) and the cuts read (GroundHeight, the fine grid).
var material: ShaderMaterial
var ground: GroundHeight
## What is added to a point of this node to read `ground` there (world units): the map window's origin (use_ground()). The tiles
## stand in the node's frame, the fine grid's cuts in the map's; read unshifted, a cut drew as a ramp across its quad (Wolf's Gate).
var to_ground := Vector2.ZERO
## The tile under the point the rings follow, and its square's tiles: shown, by tile index.
var centre_tile := Vector2i(1 << 30, 0)
var shown: Dictionary[Vector2i, MeshInstance3D] = {}
## Meshes built, by tile index (the shared lattice mesh for a tile with no cut), and the tiles still to build.
var meshes: Dictionary[Vector2i, ArrayMesh] = {}
var lattice_mesh: ArrayMesh
var _wanted: Array[Vector2i] = []
var _ground_id: int = 0
## How many tiles were built and how long it took (WorldTerrain stats, the probes).
var built: int = 0
var built_ms: float = 0.0

## The tile of world (node-local) point `at`, and the world point of a tile's north-west corner (a lattice point).
static func tile_of(at: Vector2) -> Vector2i:
	return Vector2i(floori((at.x - 1.0) / TILE), floori((at.y - 1.0) / TILE))

static func tile_origin(tile: Vector2i) -> Vector2:
	return Vector2(1.0 + tile.x * TILE, 1.0 + tile.y * TILE)

## The middle of the square round tile `tile` (ring 0's centre, a lattice point) and its half width.
static func square_centre(tile: Vector2i) -> Vector2:
	return tile_origin(tile) + Vector2.ONE * TILE * 0.5

static func square_half() -> float:
	return TILE * TILES * 0.5

## A tile's arrays (VERTEX, COLOR, INDEX), its vertices from (0, 0) to (TILE, TILE): `cut` holds whether each lattice
## quad is cut, (QUADS + 2) a row from quad (-1, -1) (the tile's own and one round it), index (j + 1) * (QUADS + 2) + i + 1.
## Quad (i, j) is cut north-west to south-east where i + j is even (a tile's first quad has an even global index, so this
## is the land's parity, WorldTerrain.ring_arrays()). A skirt round the edge (vertex colour red), as ring0_arrays()'s.
static func tile_arrays(cut: PackedByteArray) -> Array:
	var row: int = QUADS + 2
	var side: int = QUADS * SUB + 1
	var step: float = SPACING / float(SUB)
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	var black := Color(0.0, 0.0, 0.0, 1.0)
	# Each small grid point's vertex, -1 until made; a folded one is its quad's north-west point's.
	var index := PackedInt32Array()
	index.resize(side * side)
	index.fill(-1)
	var indices := PackedInt32Array()
	for j: int in range(QUADS):
		for i: int in range(QUADS):
			var even: bool = ((i + j) & 1) == 0
			if cut[(j + 1) * row + i + 1] == 0:
				# The lattice's two triangles, clockwise seen from above (ring_arrays()).
				var a: int = _vertex(index, vertices, colours, side, step, i * SUB, j * SUB, black)
				var b: int = _vertex(index, vertices, colours, side, step, (i + 1) * SUB, j * SUB, black)
				var c: int = _vertex(index, vertices, colours, side, step, i * SUB, (j + 1) * SUB, black)
				var d: int = _vertex(index, vertices, colours, side, step, (i + 1) * SUB, (j + 1) * SUB, black)
				indices.append_array(PackedInt32Array([a, b, d, a, d, c]) if even else PackedInt32Array([a, b, c, b, d, c]))
				continue
			var corners := PackedInt32Array()
			corners.resize((SUB + 1) * (SUB + 1))
			for sj: int in range(SUB + 1):
				for si: int in range(SUB + 1):
					var p: Vector2i = folded(cut, i, j, si, sj) + Vector2i(i * SUB, j * SUB)
					corners[sj * (SUB + 1) + si] = _vertex(index, vertices, colours, side, step, p.x, p.y, black)
			for sj: int in range(SUB):
				for si: int in range(SUB):
					var a: int = corners[sj * (SUB + 1) + si]
					var b: int = corners[sj * (SUB + 1) + si + 1]
					var c: int = corners[(sj + 1) * (SUB + 1) + si]
					var d: int = corners[(sj + 1) * (SUB + 1) + si + 1]
					var tris: Array = [[a, b, d], [a, d, c]] if even else [[a, b, c], [b, d, c]]
					for tri: Array in tris:
						if tri[0] != tri[1] and tri[1] != tri[2] and tri[0] != tri[2]:
							indices.append_array(PackedInt32Array(tri))
	# The skirt: each border segment between the border's vertices, twice, the copies red (the shader drops them on the
	# square's edge only).
	var red := Color(1.0, 0.0, 0.0, 1.0)
	for edge: int in range(4):
		var line := PackedInt32Array()
		for k: int in range(side):
			var at: int
			match edge:
				0: at = k  # north
				1: at = (side - 1) * side + k  # south
				2: at = k * side  # west
				_: at = k * side + side - 1  # east
			if index[at] >= 0:
				line.append(index[at])
		for k: int in range(line.size() - 1):
			var p: int = line[k]
			var q: int = line[k + 1]
			var dp: int = vertices.size()
			vertices.append(vertices[p])
			colours.append(red)
			vertices.append(vertices[q])
			colours.append(red)
			var dq: int = dp + 1
			indices.append_array(PackedInt32Array([p, q, dp, q, dq, dp, p, dp, q, q, dp, dq]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays

## Where point (si, sj) of cut quad (i, j)'s 4x4 cut stands, in the quad (0 .. SUB): its corners and inner points stay, and
## a point of an edge whose quad beyond is cut too; one of an edge with an uncut quad beyond folds to an end of that edge,
## the end on the quad's diagonal side (north-west to south-east where i + j is even: west on the north and south edges;
## else east), north on the west and east edges, so the small quads' triangles left fan from it (none flipped: every
## pattern of cut quads up to 3x3 checked, 2026-10-23). Only the cut quad's own triangles meet the folded points, the
## other quad being the lattice's two, so the edge is whole on both sides.
static func folded(cut: PackedByteArray, i: int, j: int, si: int, sj: int) -> Vector2i:
	var row: int = QUADS + 2
	var corner: bool = (si == 0 or si == SUB) and (sj == 0 or sj == SUB)
	if corner or (si > 0 and si < SUB and sj > 0 and sj < SUB):
		return Vector2i(si, sj)
	var even: bool = ((i + j) & 1) == 0
	if sj == 0:
		return Vector2i(si, sj) if cut[j * row + i + 1] != 0 else Vector2i(0 if even else SUB, 0)
	if sj == SUB:
		return Vector2i(si, sj) if cut[(j + 2) * row + i + 1] != 0 else Vector2i(0 if even else SUB, SUB)
	if si == 0:
		return Vector2i(si, sj) if cut[(j + 1) * row + i] != 0 else Vector2i(0, 0)
	return Vector2i(si, sj) if cut[(j + 1) * row + i + 2] != 0 else Vector2i(SUB, 0)

static func _vertex(index: PackedInt32Array, vertices: PackedVector3Array, colours: PackedColorArray, side: int, step: float,
		si: int, sj: int, colour: Color) -> int:
	var at: int = sj * side + si
	if index[at] < 0:
		index[at] = vertices.size()
		vertices.append(Vector3(si * step, 0.0, sj * step))
		colours.append(colour)
	return index[at]

## The flags tile_arrays() reads for tile `tile` from `ground`: a quad is cut 4x4 where it or one of its eight neighbours is
## cut (GroundHeight.quad_refined(); a quad is cut where one of its four edges is: the cut bits of its north-west point's
## east and south edges, its south-west point's east edge, its north-east point's south edge). any_own_cut(): whether one of
## the tile's own quads is (a tile with none is the lattice, its border too). `shift`: from the tile's frame to the ground's (to_ground).
static func tile_cuts(ground: GroundHeight, tile: Vector2i, shift: Vector2 = Vector2.ZERO) -> PackedByteArray:
	var row: int = QUADS + 2
	var cut := PackedByteArray()
	cut.resize(row * row)
	var origin: Vector2 = tile_origin(tile) + shift
	# The fine grid's point under the first quad round the tile (its middle, so no edge's rounding), then one a quad.
	var first: Vector2 = ground.quad_index(origin.x - SPACING * 0.5, origin.y - SPACING * 0.5).floor()
	var i0: int = int(first.x)
	var j0: int = int(first.y)
	# each quad's own cut once, a quad more round the flags' ring (their neighbours), then the ring round every cut quad
	var wide: int = row + 2
	var own := PackedByteArray()
	own.resize(wide * wide)
	for j: int in range(wide):
		for i: int in range(wide):
			own[j * wide + i] = 1 if ground.quad_cut(i0 + i - 1, j0 + j - 1) else 0
	for j: int in range(row):
		for i: int in range(row):
			var refined: int = 0
			for dj: int in range(3):
				for di: int in range(3):
					refined |= own[(j + dj) * wide + i + di]
			cut[j * row + i] = refined
	return cut

static func any_own_cut(cut: PackedByteArray) -> bool:
	var row: int = QUADS + 2
	for j: int in range(1, QUADS + 1):
		for i: int in range(1, QUADS + 1):
			if cut[j * row + i] != 0:
				return true
	return false

## Set up on ring 0's material.
func setup(land_material: ShaderMaterial) -> void:
	material = land_material
	var none := PackedByteArray()
	none.resize((QUADS + 2) * (QUADS + 2))
	lattice_mesh = _mesh(tile_arrays(none))

func _mesh(arrays: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = AABB(Vector3(0.0, -REACH, 0.0), Vector3(TILE, REACH * 2.0, TILE))
	return mesh

## The cuts come from `cuts_from` (null: none, every tile the lattice), read at a tile's point plus `shift` (to_ground); a new one
## or a new shift forgets the tiles built.
func use_ground(cuts_from: GroundHeight, shift: Vector2 = Vector2.ZERO) -> void:
	var id: int = cuts_from.get_instance_id() if cuts_from != null else 0
	if id == _ground_id and shift == to_ground:
		return
	_ground_id = id
	to_ground = shift
	ground = cuts_from
	meshes.clear()
	for tile: Vector2i in shown:
		shown[tile].mesh = lattice_mesh
	_want()

## The square round tile `tile`: its tiles shown, the rest freed; the missing ones wanted, the square's first.
func show_square(tile: Vector2i) -> void:
	if tile == centre_tile:
		return
	centre_tile = tile
	var reach: int = TILES / 2
	var keep: Dictionary[Vector2i, bool] = {}
	for j: int in range(-reach, reach + 1):
		for i: int in range(-reach, reach + 1):
			keep[tile + Vector2i(i, j)] = true
	for at: Vector2i in shown.keys():
		if not keep.has(at):
			shown[at].queue_free()
			shown.erase(at)
	for at: Vector2i in keep:
		if shown.has(at):
			continue
		var piece := MeshInstance3D.new()
		piece.name = "Tile_%d_%d" % [at.x, at.y]
		var origin: Vector2 = tile_origin(at)
		piece.position = Vector3(origin.x, 0.0, origin.y)
		piece.mesh = meshes.get(at, lattice_mesh)
		piece.material_override = material
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)
		shown[at] = piece
	_want()

## The tiles to build: the square's without a mesh, nearest first, then the ring round it.
func _want() -> void:
	_wanted.clear()
	if ground == null or centre_tile.x == 1 << 30:
		return
	var reach: int = TILES / 2 + 1
	var all: Array[Vector2i] = []
	for j: int in range(-reach, reach + 1):
		for i: int in range(-reach, reach + 1):
			var at: Vector2i = centre_tile + Vector2i(i, j)
			if not meshes.has(at):
				all.append(at)
	var middle: Vector2i = centre_tile
	all.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return maxi(absi(a.x - middle.x), absi(a.y - middle.y)) < maxi(absi(b.x - middle.x), absi(b.y - middle.y)))
	_wanted = all

## Builds wanted tiles for up to `budget_ms` this frame. Whether any is left.
func build_step(budget_ms: float = BUILD_BUDGET_MS) -> bool:
	if _wanted.is_empty():
		return false
	var started: int = Time.get_ticks_usec()
	while not _wanted.is_empty() and (Time.get_ticks_usec() - started) < budget_ms * 1000.0:
		var tile: Vector2i = _wanted.pop_front()
		if meshes.has(tile):
			continue
		var cut: PackedByteArray = tile_cuts(ground, tile, to_ground)
		meshes[tile] = _mesh(tile_arrays(cut)) if any_own_cut(cut) else lattice_mesh
		if shown.has(tile):
			shown[tile].mesh = meshes[tile]
		built += 1
	built_ms += (Time.get_ticks_usec() - started) / 1000.0
	if meshes.size() > KEEP:
		_forget_far()
	return not _wanted.is_empty()

## Whether every tile of the square has its own mesh (the probes wait for it).
func complete() -> bool:
	for at: Vector2i in shown:
		if not meshes.has(at):
			return false
	return true

func _forget_far() -> void:
	var far: Array[Vector2i] = []
	for at: Vector2i in meshes:
		if maxi(absi(at.x - centre_tile.x), absi(at.y - centre_tile.y)) > TILES:
			far.append(at)
	for at: Vector2i in far:
		meshes.erase(at)

## How many vertices the shown tiles draw (stats).
func vertex_count() -> int:
	var total: int = 0
	for at: Vector2i in shown:
		total += shown[at].mesh.surface_get_array_len(0)
	return total
