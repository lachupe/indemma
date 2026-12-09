class_name GroundPath
extends RefCounted


var from: String = ""
var to: String = ""
var doors: Array = []
var cells: Array[Vector2i] = []
var roads: PackedColorArray = []
var offsets: Array[PackedByteArray] = []

const PATH_CORNER_CLEAR: float = PathRecord.CORNER_CLEAR

static func path_offset_byte(side: int, offset: float, width: float) -> int:
	var units: float = offset * Grid.SIZE
	if side % 2 == 0:
		units = -units
	var reach: float = maxf(Grid.SIZE * 0.5 - width * 0.5 - PATH_CORNER_CLEAR, 0.0)
	units = clampf(units, -reach, reach)
	return clampi(roundi(units * RoadOffsets.OFFSET_STEP) + RoadOffsets.OFFSET_ZERO, 0, 255)

static func rows(catalogue: MapCatalogue, layout: MapLayout) -> Array[GroundPath]:
	var found: Array[GroundPath] = []
	var seen: Dictionary[PathRecord, bool] = {}
	var width: float = float(WayShape.TRAIL["width"])
	for key: String in layout.paths:
		var record: PathRecord = layout.paths[key]
		if seen.has(record):
			continue
		seen[record] = true
		if record.river or record.cells.is_empty() or record.crossings.size() != record.cells.size() + 1:
			continue
		if not catalogue.rooms.has(record.from) or not catalogue.rooms.has(record.to) \
				or GroundTable.listed_storey(layout, record.from) != 0 or GroundTable.listed_storey(layout, record.to) != 0:
			continue
		var row := GroundPath.new()
		row.from = record.from
		row.to = record.to
		if DiscoveryPolicy.secret_of(catalogue, record.from, record.dir):
			row.doors.append([record.from, record.dir])
		for index: int in range(record.cells.size()):
			var coming: PathRecord.Crossing = record.crossings[index]
			var leaving: PathRecord.Crossing = record.crossings[index + 1]
			var widths := Color(0, 0, 0, 0)
			var bytes := PackedByteArray([RoadOffsets.OFFSET_ZERO, RoadOffsets.OFFSET_ZERO, RoadOffsets.OFFSET_ZERO, RoadOffsets.OFFSET_ZERO])
			var into: int = (coming.side + 2) % 4
			widths[into] = width
			bytes[into] = path_offset_byte(into, coming.offset, width)
			widths[leaving.side] = width
			bytes[leaving.side] = path_offset_byte(leaving.side, leaving.offset, width)
			row.cells.append(record.cells[index])
			row.roads.append(widths)
			row.offsets.append(bytes)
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
