class_name MallornFrames
extends RefCounted
const LapSpy_mallorn_frames = preload("res://tools/lap_spy.gd")

const TABLE: String = "res://data/house_kit/mallorn_frames.json"
const CITY: String = "city"


static func table() -> Dictionary:
	LapSpy_mallorn_frames.lap("mallorn_frames:9")
	return TypedRead.dict_of(JsonFile.fixed(TABLE))


static func row_of(space: StringName) -> Dictionary:
	LapSpy_mallorn_frames.lap("mallorn_frames:13")
	return TypedRead.dict(TypedRead.dict(table(), "frames"), str(space))


static func flet_of(id: String) -> Dictionary:
	LapSpy_mallorn_frames.lap("mallorn_frames:17")
	return TypedRead.dict(TypedRead.dict(table(), "flets"), id)


static func screen_opening() -> Dictionary:
	LapSpy_mallorn_frames.lap("mallorn_frames:21")
	return TypedRead.dict(table(), "screen_opening")


static func laid(id: String) -> bool:
	LapSpy_mallorn_frames.lap("mallorn_frames:25")
	return TypedRead.dict(table(), "laid").has(id)


static func gate_of(key: String) -> Dictionary:
	LapSpy_mallorn_frames.lap("mallorn_frames:29")
	return TypedRead.dict(TypedRead.dict(table(), "gates"), key)


static func walk_between(from: String, to: String) -> PackedVector3Array:
	LapSpy_mallorn_frames.lap("mallorn_frames:33")
	var out := PackedVector3Array()
	LapSpy_mallorn_frames.lap("mallorn_frames:34")
	var walks := TypedRead.dict(table(), "walks")
	LapSpy_mallorn_frames.lap("mallorn_frames:35")
	for value: Variant in TypedRead.arr(walks, from + "|" + to):
		LapSpy_mallorn_frames.lap("mallorn_frames:36")
		var spot := pair(value)
		LapSpy_mallorn_frames.lap("mallorn_frames:37")
		out.append(Vector3(spot.x, 0.0, spot.y))
	LapSpy_mallorn_frames.lap("mallorn_frames:38")
	if out.is_empty() and walks.has(to + "|" + from):
		LapSpy_mallorn_frames.lap("mallorn_frames:39")
		out = walk_between(to, from)
		LapSpy_mallorn_frames.lap("mallorn_frames:40")
		out.reverse()
	LapSpy_mallorn_frames.lap("mallorn_frames:41")
	return out


static func kept_clear(id: String) -> Array[Rect2]:
	LapSpy_mallorn_frames.lap("mallorn_frames:45")
	var out: Array[Rect2] = []
	LapSpy_mallorn_frames.lap("mallorn_frames:46")
	for value: Variant in TypedRead.arr(TypedRead.dict(table(), "clear"), id):
		LapSpy_mallorn_frames.lap("mallorn_frames:47")
		var said: Array = value
		LapSpy_mallorn_frames.lap("mallorn_frames:48")
		out.append(Rect2(TypedRead.num_of(said[0]), TypedRead.num_of(said[1]), TypedRead.num_of(said[2]), TypedRead.num_of(said[3])))
	LapSpy_mallorn_frames.lap("mallorn_frames:49")
	return out


static func pair(value: Variant) -> Vector2:
	LapSpy_mallorn_frames.lap("mallorn_frames:53")
	var row: Array = value
	LapSpy_mallorn_frames.lap("mallorn_frames:54")
	return Vector2(TypedRead.num_of(row[0]), TypedRead.num_of(row[1]))


static func middle_of(row: Dictionary, origin: Vector3i) -> Vector3:
	LapSpy_mallorn_frames.lap("mallorn_frames:58")
	var centre := pair(row["centre"])
	LapSpy_mallorn_frames.lap("mallorn_frames:59")
	return Vector3((centre.x - origin.x) * Grid.SIZE, -TypedRead.num(row, "down") - origin.z * Grid.LEVEL_HEIGHT, -(centre.y - origin.y) * Grid.SIZE)


static func cuts(space: StringName, origin: Vector3i) -> Array[Rect2]:
	LapSpy_mallorn_frames.lap("mallorn_frames:63")
	var out: Array[Rect2] = []
	LapSpy_mallorn_frames.lap("mallorn_frames:64")
	var row := row_of(space)
	LapSpy_mallorn_frames.lap("mallorn_frames:65")
	if row.is_empty():
		LapSpy_mallorn_frames.lap("mallorn_frames:66")
		return out
	LapSpy_mallorn_frames.lap("mallorn_frames:67")
	var middle := middle_of(row, origin)
	LapSpy_mallorn_frames.lap("mallorn_frames:68")
	for value: Variant in TypedRead.arr(row, "cuts"):
		LapSpy_mallorn_frames.lap("mallorn_frames:69")
		var said: Array = value
		LapSpy_mallorn_frames.lap("mallorn_frames:70")
		out.append(Rect2(TypedRead.num_of(said[0]) + middle.x, TypedRead.num_of(said[1]) + middle.z, TypedRead.num_of(said[2]), TypedRead.num_of(said[3])))
	LapSpy_mallorn_frames.lap("mallorn_frames:71")
	return out
