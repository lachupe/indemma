class_name GroundPath
extends RefCounted
const LapSpy_ground_path = preload("res://tools/lap_spy.gd")


var from: String = ""
var to: String = ""
var doors: Array = []
var cells: Array[Vector2i] = []
var roads: PackedColorArray = []
var offsets: Array[PackedByteArray] = []

static func rows(source: RoomRowsFile) -> Array[GroundPath]:
	LapSpy_ground_path.lap("ground_path:13")
	var found: Array[GroundPath] = []
	LapSpy_ground_path.lap("ground_path:14")
	for record: Dictionary in source.paths:
		LapSpy_ground_path.lap("ground_path:15")
		var row := GroundPath.new()
		LapSpy_ground_path.lap("ground_path:16")
		row.from = str(record["from"])
		LapSpy_ground_path.lap("ground_path:17")
		row.to = str(record["to"])
		LapSpy_ground_path.lap("ground_path:18")
		row.doors = record.get("doors", [])
		LapSpy_ground_path.lap("ground_path:19")
		var cells: Array = record.get("cells", [])
		LapSpy_ground_path.lap("ground_path:20")
		var offsets: Array = record.get("offsets", [])
		LapSpy_ground_path.lap("ground_path:21")
		row.cells.assign(cells)
		LapSpy_ground_path.lap("ground_path:22")
		row.roads = record.get("roads", PackedColorArray())
		LapSpy_ground_path.lap("ground_path:23")
		row.offsets.assign(offsets)
		LapSpy_ground_path.lap("ground_path:24")
		found.append(row)
	LapSpy_ground_path.lap("ground_path:25")
	return found

static func shown(row: GroundPath, enabled: bool, visited: Dictionary, secrets: Dictionary) -> bool:
	LapSpy_ground_path.lap("ground_path:28")
	if not enabled:
		LapSpy_ground_path.lap("ground_path:29")
		return true
	LapSpy_ground_path.lap("ground_path:30")
	if not visited.has(row.from) or not visited.has(row.to):
		LapSpy_ground_path.lap("ground_path:31")
		return false
	LapSpy_ground_path.lap("ground_path:32")
	for door: Array in row.doors:
		LapSpy_ground_path.lap("ground_path:33")
		if not TypedRead.dict(secrets, str(door[0])).has(str(door[1])):
			LapSpy_ground_path.lap("ground_path:34")
			return false
	LapSpy_ground_path.lap("ground_path:35")
	return true
