class_name CaveRockTop
extends RefCounted

const DRAWN: Array[int] = [CaveShellMeshes.WALLS, CaveShellMeshes.TOP]

static func fill(field: CaveRoomField, catalogue: MapCatalogue, id: String) -> void:
	var layout: MapLayout = catalogue.layout
	var store: TileStore = TileStore.of(catalogue)
	if field == null or not field.tops.is_empty() or layout == null or not store.frame_of.has(id):
		return
	var frame: String = store.frame_of[id]
	var cell: Vector3i = layout.cell_of(id)
	var lift := Vector3(0.0, cell.z * Grid.LEVEL_HEIGHT, 0.0)
	var seat: Transform3D = RectIndex.room_transform(layout, id, layout.frame_of(id))
	var back: Transform3D = seat.affine_inverse()
	var held: Dictionary = TypedRead.dict(TypedRead.dict_of(store.frames[frame]), "storeys")
	var tiles: Dictionary = TypedRead.dict(held, str(cell.z))
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for corner: Vector2 in [Vector2(field.west, field.north), Vector2(field.west + field.columns, field.north),
			Vector2(field.west, field.north + field.rows), Vector2(field.west + field.columns, field.north + field.rows)]:
		var there: Vector3 = seat * Vector3(corner.x, 0.0, corner.y)
		low = Vector2(minf(low.x, there.x), minf(low.y, there.z))
		high = Vector2(maxf(high.x, there.x), maxf(high.y, there.z))
	var tops := PackedFloat32Array()
	tops.resize(field.columns * field.rows)
	tops.fill(CaveRoomField.NONE)
	for key: String in tiles:
		var tx: int = key.get_slice(",", 0).to_int()
		var tz: int = key.get_slice(",", 1).to_int()
		if (tx + 1) * store.tile < low.x or tx * store.tile > high.x or (tz + 1) * store.tile < low.y or tz * store.tile > high.y:
			continue
		var row: Array = TypedRead.arr(tiles, key)
		for one: Array in CaveShellMeshes.batches_of(store, row):
			var arrays: Array = one[1]
			var batch: int = one[0]
			if batch in DRAWN and arrays[Mesh.ARRAY_VERTEX] != null:
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				bin(field, tops, vertices, back, lift)
	field.tops = tops

static func bin(field: CaveRoomField, tops: PackedFloat32Array, vertices: PackedVector3Array, back: Transform3D, lift: Vector3) -> void:
	for vertex: Vector3 in vertices:
		var local: Vector3 = back * (vertex + lift)
		var column: int = roundi((local.x - field.west) / CaveRoomField.STEP)
		var row: int = roundi((local.z - field.north) / CaveRoomField.STEP)
		if column < 0 or row < 0 or column >= field.columns or row >= field.rows:
			continue
		var at: int = row * field.columns + column
		tops[at] = maxf(tops[at], local.y)
