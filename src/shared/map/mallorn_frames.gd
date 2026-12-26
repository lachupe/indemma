class_name MallornFrames
extends RefCounted

const TABLE: String = "res://data/house_kit/mallorn_frames.json"
const CITY: String = "city"


static func table() -> Dictionary:
	return TypedRead.dict_of(JsonFile.fixed(TABLE))


static func row_of(space: StringName) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(table(), "frames"), str(space))


static func flet_of(id: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(table(), "flets"), id)


static func screen_opening() -> Dictionary:
	return TypedRead.dict(table(), "screen_opening")


static func laid(id: String) -> bool:
	return TypedRead.dict(table(), "laid").has(id)


static func gate_of(key: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(table(), "gates"), key)


static func walk_between(from: String, to: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	var walks := TypedRead.dict(table(), "walks")
	for value: Variant in TypedRead.arr(walks, from + "|" + to):
		var spot := pair(value)
		out.append(Vector3(spot.x, 0.0, spot.y))
	if out.is_empty() and walks.has(to + "|" + from):
		out = walk_between(to, from)
		out.reverse()
	return out


static func kept_clear(id: String) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for value: Variant in TypedRead.arr(TypedRead.dict(table(), "clear"), id):
		var said: Array = value
		out.append(Rect2(TypedRead.num_of(said[0]), TypedRead.num_of(said[1]), TypedRead.num_of(said[2]), TypedRead.num_of(said[3])))
	return out


static func pair(value: Variant) -> Vector2:
	var row: Array = value
	return Vector2(TypedRead.num_of(row[0]), TypedRead.num_of(row[1]))


static func middle_of(row: Dictionary, origin: Vector3i) -> Vector3:
	var centre := pair(row["centre"])
	return Vector3((centre.x - origin.x) * Grid.SIZE, -TypedRead.num(row, "down") - origin.z * Grid.LEVEL_HEIGHT, -(centre.y - origin.y) * Grid.SIZE)


static func cuts(space: StringName, origin: Vector3i) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var row := row_of(space)
	if row.is_empty():
		return out
	var middle := middle_of(row, origin)
	for value: Variant in TypedRead.arr(row, "cuts"):
		var said: Array = value
		out.append(Rect2(TypedRead.num_of(said[0]) + middle.x, TypedRead.num_of(said[1]) + middle.z, TypedRead.num_of(said[2]), TypedRead.num_of(said[3])))
	return out
