class_name CaveDrawnRock
extends RefCounted

const SURFACES: Array[int] = [CaveShellMeshes.WALLS, CaveShellMeshes.HIGH]
const OVERHANG: float = 4.0
const MOST_TILES: int = 16

static func hit(from: Vector3, to: Vector3, held: WeakRef, frame: String, storey: int) -> Variant:
	var file: TileStore = held.get_ref()
	if file == null:
		return null
	var cells: Dictionary = file.frames[frame]["storeys"].get(str(storey), {})
	var low: Vector3 = from.min(to) - Vector3.ONE * OVERHANG
	var high: Vector3 = from.max(to) + Vector3.ONE * OVERHANG
	var nearest: Variant = null
	for tx: int in range(floori(low.x / file.tile), floori(high.x / file.tile) + 1):
		for tz: int in range(floori(low.z / file.tile), floori(high.z / file.tile) + 1):
			var cell: String = "%d,%d" % [tx, tz]
			if not cells.has(cell):
				continue
			var found: Dictionary = faces_of(file, "%s|%d|%s" % [frame, storey, cell], cells[cell]).intersect_segment(from, to)
			if found.is_empty():
				continue
			var at: Vector3 = found["position"]
			if nearest == null or from.distance_squared_to(at) < from.distance_squared_to(nearest):
				nearest = at
	return nearest

static func faces_of(file: TileStore, key: String, row: Array) -> TriangleMesh:
	if file.drawn_faces.has(key):
		return file.drawn_faces[key]
	var tile: Dictionary = TileStore.decode_tile(file.section(row), file, [TileStore.GEOMETRY] as Array[int], shape_arrays)
	var geometry: Dictionary = tile.get(TileStore.GEOMETRY, {})
	var held: Array[Array] = []
	for batch: Array in geometry.get("batches", []):
		if int(batch[1]) in SURFACES:
			held.append(batch[2])
	var faces: TriangleMesh = GpuReadback.triangles_of(held)
	file.drawn_faces[key] = faces
	while file.drawn_faces.size() > MOST_TILES:
		file.drawn_faces.erase(file.drawn_faces.keys()[0])
	return faces

static func shape_arrays(raw: PackedByteArray, at: int, points: int, count_indices: int, layer_count: int,
		base: Vector3i, flags: int, _uv_base: Vector2i, _uv2_base: Vector2i) -> Array:
	var extra: int = (4 if flags & TileStore.HAS_UV != 0 else 0) + (4 if flags & TileStore.HAS_UV2 != 0 else 0)
	var index: PackedInt32Array = TileStore.indices(raw, at + points * (11 + layer_count + extra), count_indices, points)
	if index.size() != count_indices:
		return []
	var arrays: Array
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = TileStore.positions(raw, at, points, base)
	arrays[Mesh.ARRAY_INDEX] = index
	return arrays
