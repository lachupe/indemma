class_name SeaRead
extends RefCounted
const LapSpy_sea_read = preload("res://tools/lap_spy.gd")

static func water_drop_across(catalogue: MapCatalogue, id: String, side: int) -> float:
	LapSpy_sea_read.lap("sea_read:5")
	var layout: MapLayout = catalogue.layout
	LapSpy_sea_read.lap("sea_read:6")
	var lowest: float = INF
	LapSpy_sea_read.lap("sea_read:7")
	for other: String in layout.beside(id, side):
		LapSpy_sea_read.lap("sea_read:8")
		if BakedRooms.water_terrain(catalogue, other) in Vocab.terrain("water"):
			LapSpy_sea_read.lap("sea_read:9")
			lowest = minf(lowest, layout.ground.room_floor(other))
	LapSpy_sea_read.lap("sea_read:10")
	return NAN if lowest == INF else lowest - layout.ground.room_floor(id)

static func sea_level(layout: MapLayout, space: StringName, storey: int) -> float:
	LapSpy_sea_read.lap("sea_read:13")
	var held: Variant = TypedRead.dict(layout.sea_levels, str(space)).get(str(storey))
	LapSpy_sea_read.lap("sea_read:14")
	return TypedRead.num_of(held) if held != null else NAN

static func of_room(layout: MapLayout, id: String) -> float:
	LapSpy_sea_read.lap("sea_read:17")
	var frame: StringName = layout.frame_of(id)
	LapSpy_sea_read.lap("sea_read:18")
	if frame == MapLayout.WORLD:
		LapSpy_sea_read.lap("sea_read:19")
		return NAN
	LapSpy_sea_read.lap("sea_read:20")
	return sea_level(layout, frame, RectIndex.authored_cell(layout, id).z)
