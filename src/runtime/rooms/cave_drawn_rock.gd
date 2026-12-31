class_name CaveDrawnRock
extends RefCounted
const LapSpy_cave_drawn_rock = preload("res://tools/lap_spy.gd")

const SURFACES: Array[int] = [CaveShellMeshes.WALLS, CaveShellMeshes.HIGH]
const OVERHANG: float = 4.0
const MOST_TILES: int = 16
const HELD: StringName = &"drawn_faces"

static func wanted(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> Callable:
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:10")
	var field: CaveRoomField = CaveRoomField.of(view)
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:11")
	if field == null or not field.rock.is_valid() or overlay == null or not hangs(catalogue, overlay, view.id):
		LapSpy_cave_drawn_rock.lap("cave_drawn_rock:12")
		return Callable()
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:13")
	var file: TileStore = TileStore.of(catalogue)
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:14")
	var frame: String = str(file.frame_of[view.id])
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:15")
	var storey: int = catalogue.layout.cell_of(view.id).z
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:16")
	var cells := file.frames[frame]["storeys"].get(str(storey), {}) as Dictionary
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:17")
	var dims: Vector2 = catalogue.layout.dims_of(view.id)
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:18")
	var reach: float = CaveRoomField.WALL_REACH + CaveRoomField.LOOK_MOST + OVERHANG + maxf(dims.x, dims.y)
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:19")
	var centre: Vector3 = field.to_rock.origin
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:20")
	var rows: Dictionary[String, Array] = {}
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:21")
	var held: Array[TriangleMesh] = []
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:22")
	for tx: int in range(floori((centre.x - reach) / file.tile), floori((centre.x + reach) / file.tile) + 1):
		LapSpy_cave_drawn_rock.lap("cave_drawn_rock:23")
		for tz: int in range(floori((centre.z - reach) / file.tile), floori((centre.z + reach) / file.tile) + 1):
			LapSpy_cave_drawn_rock.lap("cave_drawn_rock:24")
			var cell: String = "%d,%d" % [tx, tz]
			LapSpy_cave_drawn_rock.lap("cave_drawn_rock:25")
			if not cells.has(cell):
				LapSpy_cave_drawn_rock.lap("cave_drawn_rock:26")
				continue
			LapSpy_cave_drawn_rock.lap("cave_drawn_rock:27")
			var faces: TriangleMesh = file.held_faces(key_of(frame, storey, cell))
			LapSpy_cave_drawn_rock.lap("cave_drawn_rock:28")
			if faces != null:
				LapSpy_cave_drawn_rock.lap("cave_drawn_rock:29")
				held.append(faces)
			else:
				LapSpy_cave_drawn_rock.lap("cave_drawn_rock:31")
				rows[key_of(frame, storey, cell)] = cells[cell]
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:32")
	view.set_meta(HELD, held)
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:33")
	return make.bind(file, rows) if not rows.is_empty() else Callable()

static func hangs(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:36")
	var items: Array[Dictionary] = overlay.room_items(catalogue, id)
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:37")
	var key: String = OverlayKeys.stable_key(catalogue, id)
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:38")
	if not PropWallArt.mural_item(key, items).is_empty() or not (PropWallArt.wall_art(key).get("pieces", []) as Array).is_empty():
		LapSpy_cave_drawn_rock.lap("cave_drawn_rock:39")
		return true
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:40")
	return items.any(func(item: Dictionary) -> bool: return item.get("anchor", "") == "wall" or PropNames.kind_of(str(item["prop"])) == PropWallArt.MURAL \
		or reaches_up(PropNames.kind_row(PropNames.kind_of(str(item["prop"])))))

static func reaches_up(spec: Dictionary) -> bool:
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:44")
	return bool(spec.get("to_ceiling", false)) or (spec.get("arranged") is bool and bool(spec["arranged"]))

static func make(file: TileStore, rows: Dictionary[String, Array]) -> Array[TriangleMesh]:
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:47")
	var made: Array[TriangleMesh] = []
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:48")
	for key: String in rows:
		LapSpy_cave_drawn_rock.lap("cave_drawn_rock:49")
		made.append(file.kept_faces(key, MOST_TILES, faces_of.bind(file, rows[key])))
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:50")
	return made

static func key_of(frame: String, storey: int, cell: String) -> String:
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:53")
	return "%s|%d|%s" % [frame, storey, cell]

static func hit(from: Vector3, to: Vector3, held: WeakRef, frame: String, storey: int) -> Variant:
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:56")
	var file: TileStore = held.get_ref()
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:57")
	if file == null:
		LapSpy_cave_drawn_rock.lap("cave_drawn_rock:58")
		return null
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:59")
	var cells := file.frames[frame]["storeys"].get(str(storey), {}) as Dictionary
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:60")
	var low: Vector3 = from.min(to) - Vector3.ONE * OVERHANG
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:61")
	var high: Vector3 = from.max(to) + Vector3.ONE * OVERHANG
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:62")
	var nearest: Variant = null
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:63")
	for tx: int in range(floori(low.x / file.tile), floori(high.x / file.tile) + 1):
		LapSpy_cave_drawn_rock.lap("cave_drawn_rock:64")
		for tz: int in range(floori(low.z / file.tile), floori(high.z / file.tile) + 1):
			LapSpy_cave_drawn_rock.lap("cave_drawn_rock:65")
			var cell: String = "%d,%d" % [tx, tz]
			LapSpy_cave_drawn_rock.lap("cave_drawn_rock:66")
			if not cells.has(cell):
				LapSpy_cave_drawn_rock.lap("cave_drawn_rock:67")
				continue
			LapSpy_cave_drawn_rock.lap("cave_drawn_rock:68")
			var found := file.kept_faces(key_of(frame, storey, cell), MOST_TILES, faces_of.bind(file, cells[cell])).intersect_segment(from, to)
			LapSpy_cave_drawn_rock.lap("cave_drawn_rock:69")
			if found.is_empty():
				LapSpy_cave_drawn_rock.lap("cave_drawn_rock:70")
				continue
			LapSpy_cave_drawn_rock.lap("cave_drawn_rock:71")
			var at: Vector3 = found["position"]
			LapSpy_cave_drawn_rock.lap("cave_drawn_rock:72")
			if nearest == null or from.distance_squared_to(at) < from.distance_squared_to(nearest):
				LapSpy_cave_drawn_rock.lap("cave_drawn_rock:73")
				nearest = at
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:74")
	return nearest

static func faces_of(file: TileStore, row: Array) -> TriangleMesh:
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:77")
	if Threads.main():
		LapSpy_cave_drawn_rock.lap("cave_drawn_rock:78")
		file.faces_made_on_main += 1
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:79")
	var tile := TileStore.decode_tile(file.section(row), file, [TileStore.GEOMETRY] as Array[int], shape_arrays)
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:80")
	var geometry := tile.get(TileStore.GEOMETRY, {}) as Dictionary
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:81")
	var held: Array[Array] = []
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:82")
	for batch: Array in geometry.get("batches", []):
		LapSpy_cave_drawn_rock.lap("cave_drawn_rock:83")
		if int(batch[1]) in SURFACES:
			LapSpy_cave_drawn_rock.lap("cave_drawn_rock:84")
			held.append(batch[2])
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:85")
	var made: TriangleMesh = GpuReadback.triangles_of(held)
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:86")
	return made if made != null else TriangleMesh.new()

static func shape_arrays(raw: PackedByteArray, at: int, points: int, count_indices: int, layer_count: int,
		base: Vector3i, flags: int, _uv_base: Vector2i, _uv2_base: Vector2i) -> Array:
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:90")
	var extra: int = (4 if flags & TileStore.HAS_UV != 0 else 0) + (4 if flags & TileStore.HAS_UV2 != 0 else 0)
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:91")
	var index: PackedInt32Array = TileStore.indices(raw, at + points * (11 + layer_count + extra), count_indices, points)
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:92")
	if index.size() != count_indices:
		LapSpy_cave_drawn_rock.lap("cave_drawn_rock:93")
		return []
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:94")
	var arrays: Array
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:95")
	arrays.resize(Mesh.ARRAY_MAX)
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:96")
	arrays[Mesh.ARRAY_VERTEX] = TileStore.positions(raw, at, points, base)
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:97")
	arrays[Mesh.ARRAY_INDEX] = index
	LapSpy_cave_drawn_rock.lap("cave_drawn_rock:98")
	return arrays
