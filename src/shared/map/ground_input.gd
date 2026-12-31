class_name GroundInput
extends RefCounted
const LapSpy_ground_input = preload("res://tools/lap_spy.gd")


var layout: MapLayout = null
var catalogue: MapCatalogue = null
var offsets: Dictionary[String, PackedByteArray] = {}
var cells: Dictionary[String, Vector2i] = {}
var sensitive: Dictionary[String, Dictionary] = {}
var stats: Dictionary = {}
var table: GroundTable = null

func offsets_at(id: String, cell: Vector2i, enabled: bool, secrets: Dictionary) -> PackedByteArray:
	LapSpy_ground_input.lap("ground_input:14")
	if not offsets.has(id):
		LapSpy_ground_input.lap("ground_input:15")
		return PackedByteArray()
	LapSpy_ground_input.lap("ground_input:16")
	if not cells.has(id) or cells[id] != cell:
		LapSpy_ground_input.lap("ground_input:17")
		return RoadOffsets.zero()
	LapSpy_ground_input.lap("ground_input:18")
	if sensitive.has(id):
		LapSpy_ground_input.lap("ground_input:19")
		return RoadOffsets.offsets(sensitive[id], enabled, secrets)
	LapSpy_ground_input.lap("ground_input:20")
	return offsets[id]

static func of(catalogue: MapCatalogue, layout: MapLayout, _overlay: MapOverlay) -> GroundInput:
	LapSpy_ground_input.lap("ground_input:23")
	if layout == null or catalogue == null:
		LapSpy_ground_input.lap("ground_input:24")
		return null
	LapSpy_ground_input.lap("ground_input:25")
	var input: GroundInput = of_rows(layout.room_rows, GroundTable.of(catalogue, layout))
	LapSpy_ground_input.lap("ground_input:26")
	input.layout = layout
	LapSpy_ground_input.lap("ground_input:27")
	input.catalogue = catalogue
	LapSpy_ground_input.lap("ground_input:28")
	return input

static func of_rows(source: RoomRowsFile, table: GroundTable) -> GroundInput:
	LapSpy_ground_input.lap("ground_input:31")
	var input := GroundInput.new()
	LapSpy_ground_input.lap("ground_input:32")
	var started: int = Time.get_ticks_usec()
	LapSpy_ground_input.lap("ground_input:33")
	for id: String in source.rooms:
		LapSpy_ground_input.lap("ground_input:34")
		var taken: PackedByteArray = source.road_offsets(id)
		LapSpy_ground_input.lap("ground_input:35")
		if taken.is_empty():
			LapSpy_ground_input.lap("ground_input:36")
			continue
		LapSpy_ground_input.lap("ground_input:37")
		input.offsets[id] = taken
		LapSpy_ground_input.lap("ground_input:38")
		var cell: Variant = source.road_cell(id)
		LapSpy_ground_input.lap("ground_input:39")
		if cell is Vector2i:
			LapSpy_ground_input.lap("ground_input:40")
			input.cells[id] = cell
		LapSpy_ground_input.lap("ground_input:41")
		var shot: Dictionary = source.road_snapshot(id)
		LapSpy_ground_input.lap("ground_input:42")
		if not shot.is_empty():
			LapSpy_ground_input.lap("ground_input:43")
			input.sensitive[id] = shot
	LapSpy_ground_input.lap("ground_input:44")
	input.table = table
	LapSpy_ground_input.lap("ground_input:45")
	input.stats = {"rooms": input.offsets.size(), "centred": input.cells.size(), "sensitive": input.sensitive.size(),
		"ms": (Time.get_ticks_usec() - started) / 1000.0}
	LapSpy_ground_input.lap("ground_input:47")
	return input
