class_name GroundPath
extends RefCounted


var from: String = ""
var to: String = ""
var doors: Array = []
var cells: Array[Vector2i] = []
var roads: PackedColorArray = []
var offsets: Array[PackedByteArray] = []

static func rows(source: RoomRowsFile) -> Array[GroundPath]:
	var found: Array[GroundPath] = []
	for record: Dictionary in source.paths:
		var row := GroundPath.new()
		row.from = str(record["from"])
		row.to = str(record["to"])
		row.doors = record.get("doors", [])
		var cells: Array = record.get("cells", [])
		var offsets: Array = record.get("offsets", [])
		row.cells.assign(cells)
		row.roads = record.get("roads", PackedColorArray())
		row.offsets.assign(offsets)
		found.append(row)
	return found

static func shown(row: GroundPath, enabled: bool, visited: Dictionary, secrets: Dictionary) -> bool:
	if not enabled:
		return true
	if not visited.has(row.from) or not visited.has(row.to):
		return false
	for door: Array in row.doors:
		if not TypedRead.dict(secrets, str(door[0])).has(str(door[1])):
			return false
	return true
