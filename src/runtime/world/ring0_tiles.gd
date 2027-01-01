extends Node3D

const TILE: float = 32.0
const QUADS: int = 16
const TILES: int = 13
const SPACING: float = 2.0
const SUB: int = 4
const BUILD: StringName = &"land.ring0"
const BATCH: int = 8
const MAX_BATCHES: int = 2
const KEEP: int = 400
const REACH: float = 340.0

var material: ShaderMaterial
var ground: GroundHeight
var to_ground := Vector2.ZERO
var centre_tile := Vector2i(1 << 30, 0)
var shown: Dictionary[Vector2i, MeshInstance3D] = {}
var meshes: Dictionary[Vector2i, ArrayMesh] = {}
var lattice_mesh: ArrayMesh
var _wanted: Array[Vector2i] = []

class Tile:
	var at: Vector2i
	var first: Vector2i
	var cuts: Image
	var arrays: Array

var _cuts: Image
var _land: GroundLand
var _jobs := JobQueue.new()
var _pending: Dictionary[Vector2i, bool] = {}
var _ready: Array[Tile] = []
var built: int = 0
var built_ms: float = 0.0

static func tile_of(at: Vector2) -> Vector2i:
	return Vector2i(floori((at.x - 1.0) / TILE), floori((at.y - 1.0) / TILE))

static func tile_origin(tile: Vector2i) -> Vector2:
	return Vector2(1.0 + tile.x * TILE, 1.0 + tile.y * TILE)

static func square_centre(tile: Vector2i) -> Vector2:
	return tile_origin(tile) + Vector2.ONE * TILE * 0.5

static func square_half() -> float:
	return TILE * TILES * 0.5

static func tile_arrays(cut: PackedByteArray) -> Array:
	var row: int = QUADS + 2
	var side: int = QUADS * SUB + 1
	var step: float = SPACING / float(SUB)
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	var black := Color(0.0, 0.0, 0.0, 1.0)
	var index := PackedInt32Array()
	index.resize(side * side)
	index.fill(-1)
	var indices := PackedInt32Array()
	for j: int in range(QUADS):
		for i: int in range(QUADS):
			var even: bool = ((i + j) & 1) == 0
			if cut[(j + 1) * row + i + 1] == 0:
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
	var red := Color(1.0, 0.0, 0.0, 1.0)
	for edge: int in range(4):
		var line := PackedInt32Array()
		for k: int in range(side):
			var at: int
			match edge:
				0: at = k
				1: at = (side - 1) * side + k
				2: at = k * side
				_: at = k * side + side - 1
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

static func tile_cuts(ground: GroundHeight, tile: Vector2i, shift: Vector2 = Vector2.ZERO) -> PackedByteArray:
	return _cuts_at(ground, _first_quad(ground, tile, shift))

static func _first_quad(source: GroundHeight, tile: Vector2i, shift: Vector2) -> Vector2i:
	var origin: Vector2 = tile_origin(tile) + shift
	return Vector2i(source.quad_index(origin.x - SPACING * 0.5, origin.y - SPACING * 0.5).floor())

static func _cuts_at(source: GroundHeight, first: Vector2i) -> PackedByteArray:
	var row: int = QUADS + 2
	var cut := PackedByteArray()
	cut.resize(row * row)
	var wide: int = row + 2
	var own := PackedByteArray()
	own.resize(wide * wide)
	for j: int in range(wide):
		for i: int in range(wide):
			own[j * wide + i] = 1 if source.quad_cut(first.x + i - 1, first.y + j - 1) else 0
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

static func snapshot(source: GroundHeight, at: Vector2i, shift: Vector2) -> Tile:
	var image: Image = source.land.cuts
	if image == null:
		return null
	var first: Vector2i = _first_quad(source, at, shift)
	var region := Rect2i(first - Vector2i.ONE, Vector2i.ONE * (QUADS + 5))
	region = region.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	if not region.has_area():
		return null
	var cuts: Image = image.get_region(region)
	var bytes: PackedByteArray = cuts.get_data()
	if bytes.count(0) == bytes.size():
		return null
	var tile := Tile.new()
	tile.at = at
	tile.first = first - region.position
	tile.cuts = cuts
	return tile

static func topology(batch: Array[Tile]) -> Array[Tile]:
	var source := GroundHeight.new()
	for tile: Tile in batch:
		source.land.cuts = tile.cuts
		var cut: PackedByteArray = _cuts_at(source, tile.first)
		if any_own_cut(cut):
			tile.arrays = tile_arrays(cut)
	return batch

func setup(land_material: ShaderMaterial) -> void:
	material = land_material
	var none := PackedByteArray()
	none.resize((QUADS + 2) * (QUADS + 2))
	lattice_mesh = _mesh(tile_arrays(none))

func _mesh(arrays: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = AABB(Vector3(0.0, -REACH, 0.0), Vector3(TILE, REACH * 2.0, TILE))
	return mesh

func use_ground(cuts_from: GroundHeight, shift: Vector2 = Vector2.ZERO) -> void:
	var land: GroundLand = cuts_from.land if cuts_from != null else null
	var cuts: Image = land.cuts if land != null else null
	if ground == cuts_from and _land == land and _cuts == cuts and shift == to_ground:
		return
	_land = land
	_cuts = cuts
	_jobs.bump(BUILD)
	_pending.clear()
	_ready.clear()
	to_ground = shift
	ground = cuts_from
	meshes.clear()
	for tile: Vector2i in shown:
		shown[tile].mesh = lattice_mesh
	_want()

func touch(cuts_from: GroundHeight, points: Array[Vector2i]) -> void:
	if ground != cuts_from or ground == null:
		return
	_land = ground.land
	_cuts = _land.cuts
	_jobs.bump(BUILD)
	_pending.clear()
	_ready.clear()
	var far: Vector2 = Vector2.ONE * SPACING * 2.0
	for point: Vector2i in points:
		var at: Vector2 = ground.texel_xz(point.x, point.y) - to_ground
		for corner: Vector2 in [at - far, at + far, at + Vector2(far.x, -far.y), at + Vector2(-far.x, far.y)]:
			meshes.erase(tile_of(corner))
	_want()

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
		DrawReach.none(piece)
		add_child(piece)
		shown[at] = piece
	_want()

func _want() -> void:
	_wanted.clear()
	if ground == null or centre_tile.x == 1 << 30:
		return
	var reach: int = TILES / 2 + 1
	var all: Array[Vector2i] = []
	for j: int in range(-reach, reach + 1):
		for i: int in range(-reach, reach + 1):
			var at: Vector2i = centre_tile + Vector2i(i, j)
			if not meshes.has(at) and not _pending.has(at):
				all.append(at)
	var middle: Vector2i = centre_tile
	all.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return maxi(absi(a.x - middle.x), absi(a.y - middle.y)) < maxi(absi(b.x - middle.x), absi(b.y - middle.y)))
	_wanted = all

func waiting() -> bool:
	return not _wanted.is_empty() or not _ready.is_empty() or _jobs.pending() > 0

func _take(batch: Array[Tile]) -> void:
	_ready.append_array(batch)

func _apply(at: Vector2i, mesh: ArrayMesh) -> void:
	meshes[at] = mesh
	if shown.has(at):
		shown[at].mesh = mesh
	built += 1

func build_step(until: int, lane: GroundJobs) -> bool:
	var started: int = Time.get_ticks_usec()
	if _jobs.pending() > 0:
		_jobs.poll(MAX_BATCHES)
	while not _ready.is_empty() and (until < 0 or Time.get_ticks_usec() < until):
		var tile: Tile = _ready.pop_front()
		_pending.erase(tile.at)
		var offset: Vector2i = (tile.at - centre_tile).abs()
		if maxi(offset.x, offset.y) <= TILES / 2 + 1:
			_apply(tile.at, lattice_mesh if tile.arrays.is_empty() else _mesh(tile.arrays))
	while not _wanted.is_empty() and _jobs.pending() < MAX_BATCHES and (until < 0 or Time.get_ticks_usec() < until):
		var batch: Array[Tile] = []
		while not _wanted.is_empty() and batch.size() < BATCH and (until < 0 or Time.get_ticks_usec() < until):
			var at: Vector2i = _wanted.pop_front()
			var tile: Tile = snapshot(ground, at, to_ground)
			if tile == null:
				_apply(at, lattice_mesh)
			else:
				_pending[at] = true
				batch.append(tile)
		if not batch.is_empty():
			_jobs.run(BUILD, _jobs.stamp(BUILD), lane.guarded(topology.bind(batch)), _take)
	built_ms += (Time.get_ticks_usec() - started) / 1000.0
	if meshes.size() > KEEP:
		_forget_far()
	return waiting()

func _exit_tree() -> void:
	if not QuitExit.planned():
		_jobs.bump(BUILD)
		_jobs.drain(false)
		_jobs.poll()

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

func vertex_count() -> int:
	var total: int = 0
	for at: Vector2i in shown:
		total += shown[at].mesh.surface_get_array_len(0)
	return total
