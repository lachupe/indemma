class_name GroundInput
extends RefCounted


var layout: MapLayout = null
var catalogue: MapCatalogue = null
var offsets: Dictionary[String, PackedByteArray] = {}
var cells: Dictionary[String, Vector2i] = {}
var sensitive: Dictionary[String, Dictionary] = {}
var stats: Dictionary = {}
var table: GroundTable = null

func offsets_at(id: String, cell: Vector2i, enabled: bool, secrets: Dictionary) -> PackedByteArray:
	if not offsets.has(id):
		return PackedByteArray()
	if not cells.has(id) or cells[id] != cell:
		return RoadOffsets.zero()
	if sensitive.has(id):
		return RoadOffsets.offsets(sensitive[id], enabled, secrets)
	return offsets[id]

static func of(catalogue: MapCatalogue, layout: MapLayout, _overlay: MapOverlay) -> GroundInput:
	if layout == null or catalogue == null:
		return null
	var input: GroundInput = of_rows(layout.room_rows, GroundTable.of(catalogue, layout))
	input.layout = layout
	input.catalogue = catalogue
	return input

static func of_rows(source: RoomRowsFile, table: GroundTable) -> GroundInput:
	var input := GroundInput.new()
	var started: int = Time.get_ticks_usec()
	for id: String in source.rooms:
		var taken: PackedByteArray = source.road_offsets(id)
		if taken.is_empty():
			continue
		input.offsets[id] = taken
		var cell: Variant = source.road_cell(id)
		if cell is Vector2i:
			input.cells[id] = cell
		var shot: Dictionary = source.road_snapshot(id)
		if not shot.is_empty():
			input.sensitive[id] = shot
	input.table = table
	input.stats = {"rooms": input.offsets.size(), "centred": input.cells.size(), "sensitive": input.sensitive.size(),
		"ms": (Time.get_ticks_usec() - started) / 1000.0}
	return input
