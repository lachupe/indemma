extends RefCounted

const HAND: String = "res://data/overlays/play_zones_hand.json"

static func stage(catalogue: MapCatalogue) -> Array[String]:
	var staged: Array[String] = []
	var rooms: Dictionary = PlayZone.rooms(catalogue)
	for entry: Variant in TypedRead.arr(TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string(HAND))), "play_zones"):
		var row: Dictionary = TypedRead.dict_of(entry)
		var named: Dictionary = TypedRead.dict(row, "rooms")
		for key: String in named:
			var own: Dictionary = TypedRead.dict(named, key)
			var id: String = catalogue.room_table.by_server(key.trim_prefix("mume:"))
			if not own.has(PieceFloor.RECORD) or id.is_empty():
				continue
			staged.append(id)
			if not rooms.has(id):
				rooms[id] = {"scale": TypedRead.num(row, "scale", 1.0), "zone": TypedRead.arr(TypedRead.dict(own, "zone"), "polygon"),
					"stand": own["stand"], "dressing": own["dressing"], PieceFloor.RECORD: own[PieceFloor.RECORD]}
	return staged

class Stone:
	extends RefCounted

	const CELL: float = 0.5
	var faces: Dictionary[Vector2i, PackedVector3Array] = {}
	var deck: float = NAN

	static func of(drawn: MeshInstance3D) -> Stone:
		var stone := Stone.new()
		var place: Transform3D = drawn.global_transform
		for surface: int in range(drawn.mesh.get_surface_count()):
			var arrays: Array = GpuReadback.arrays(drawn.mesh, surface)
			var points: PackedVector3Array = place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for i: int in range(0, order.size(), 3):
				stone.keep(points[order[i]], points[order[i + 1]], points[order[i + 2]])
		return stone

	func keep(a: Vector3, b: Vector3, c: Vector3) -> void:
		var box: Rect2 = Rect2(a.x, a.z, 0.0, 0.0).expand(Vector2(b.x, b.z)).expand(Vector2(c.x, c.z))
		if box.size.x * box.size.y < 1e-8:
			return
		for x: int in range(floori(box.position.x / CELL), floori(box.end.x / CELL) + 1):
			for z: int in range(floori(box.position.y / CELL), floori(box.end.y / CELL) + 1):
				var key := Vector2i(x, z)
				var here: PackedVector3Array = faces.get(key, PackedVector3Array())
				here.append_array(PackedVector3Array([a, b, c]))
				faces[key] = here

	func under(point: Vector3) -> float:
		var found: float = NAN
		var here: PackedVector3Array = faces.get(Vector2i(floori(point.x / CELL), floori(point.z / CELL)), PackedVector3Array())
		for i: int in range(0, here.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(point, Vector3.DOWN, here[i], here[i + 1], here[i + 2])
			if hit is Vector3 and (is_nan(found) or (hit as Vector3).y > found):
				found = (hit as Vector3).y
		if not is_nan(deck) and point.y >= deck and (is_nan(found) or found < deck):
			return deck
		return found
