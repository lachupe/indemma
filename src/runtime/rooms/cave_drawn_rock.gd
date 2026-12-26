class_name CaveDrawnRock
extends RefCounted

const SURFACES: Array[int] = [CaveShellMeshes.WALLS, CaveShellMeshes.HIGH]
const OVERHANG: float = 4.0
const MOST_TILES: int = 16
const HELD: StringName = &"drawn_faces"

## The work a worker thread must do before `view`'s room may lay its props: the triangles of every tile a cast from one of its
## hung pieces can reach and nobody holds yet. An invalid Callable when the room hangs nothing on the drawn rock or they are all
## held. The view keeps what is held (meta HELD), so no cast of its own unpacks a tile again.
static func wanted(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> Callable:
	var field: CaveRoomField = CaveRoomField.of(view)
	if field == null or not field.rock.is_valid() or overlay == null or not hangs(catalogue, overlay, view.id):
		return Callable()
	var file: TileStore = TileStore.of(catalogue)
	var frame: String = str(file.frame_of[view.id])
	var storey: int = catalogue.layout.cell_of(view.id).z
	var cells := file.frames[frame]["storeys"].get(str(storey), {}) as Dictionary
	var dims: Vector2 = catalogue.layout.dims_of(view.id)
	var reach: float = CaveRoomField.WALL_REACH + CaveRoomField.LOOK_MOST + OVERHANG + maxf(dims.x, dims.y)
	var centre: Vector3 = field.to_rock.origin
	var rows: Dictionary[String, Array] = {}
	var held: Array[TriangleMesh] = []
	for tx: int in range(floori((centre.x - reach) / file.tile), floori((centre.x + reach) / file.tile) + 1):
		for tz: int in range(floori((centre.z - reach) / file.tile), floori((centre.z + reach) / file.tile) + 1):
			var cell: String = "%d,%d" % [tx, tz]
			if not cells.has(cell):
				continue
			var faces: TriangleMesh = file.held_faces(key_of(frame, storey, cell))
			if faces != null:
				held.append(faces)
			else:
				rows[key_of(frame, storey, cell)] = cells[cell]
	view.set_meta(HELD, held)
	return make.bind(file, rows) if not rows.is_empty() else Callable()

static func hangs(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var items: Array[Dictionary] = overlay.room_items(catalogue, id)
	var key: String = OverlayKeys.stable_key(catalogue, id)
	if not PropWallArt.mural_item(key, items).is_empty() or not (PropWallArt.wall_art(key).get("pieces", []) as Array).is_empty():
		return true
	return items.any(func(item: Dictionary) -> bool: return item.get("anchor", "") == "wall" or PropNames.kind_of(str(item["prop"])) == PropWallArt.MURAL)

static func make(file: TileStore, rows: Dictionary[String, Array]) -> Array[TriangleMesh]:
	var made: Array[TriangleMesh] = []
	for key: String in rows:
		made.append(file.kept_faces(key, MOST_TILES, faces_of.bind(file, rows[key])))
	return made

static func key_of(frame: String, storey: int, cell: String) -> String:
	return "%s|%d|%s" % [frame, storey, cell]

static func hit(from: Vector3, to: Vector3, held: WeakRef, frame: String, storey: int) -> Variant:
	var file: TileStore = held.get_ref()
	if file == null:
		return null
	var cells := file.frames[frame]["storeys"].get(str(storey), {}) as Dictionary
	var low: Vector3 = from.min(to) - Vector3.ONE * OVERHANG
	var high: Vector3 = from.max(to) + Vector3.ONE * OVERHANG
	var nearest: Variant = null
	for tx: int in range(floori(low.x / file.tile), floori(high.x / file.tile) + 1):
		for tz: int in range(floori(low.z / file.tile), floori(high.z / file.tile) + 1):
			var cell: String = "%d,%d" % [tx, tz]
			if not cells.has(cell):
				continue
			var found := file.kept_faces(key_of(frame, storey, cell), MOST_TILES, faces_of.bind(file, cells[cell])).intersect_segment(from, to)
			if found.is_empty():
				continue
			var at: Vector3 = found["position"]
			if nearest == null or from.distance_squared_to(at) < from.distance_squared_to(nearest):
				nearest = at
	return nearest

static func faces_of(file: TileStore, row: Array) -> TriangleMesh:
	if Threads.main():
		file.faces_made_on_main += 1
	var tile := TileStore.decode_tile(file.section(row), file, [TileStore.GEOMETRY] as Array[int], shape_arrays)
	var geometry := tile.get(TileStore.GEOMETRY, {}) as Dictionary
	var held: Array[Array] = []
	for batch: Array in geometry.get("batches", []):
		if int(batch[1]) in SURFACES:
			held.append(batch[2])
	var made: TriangleMesh = GpuReadback.triangles_of(held)
	return made if made != null else TriangleMesh.new()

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
