class_name SeaRead
extends RefCounted

static func water_drop_across(catalogue: MapCatalogue, id: String, side: int) -> float:
	var layout: MapLayout = catalogue.layout
	var lowest: float = INF
	for other: String in layout.beside(id, side):
		if BakedRooms.water_terrain(catalogue, other) in Vocab.terrain("water"):
			lowest = minf(lowest, layout.ground.room_floor(other))
	return NAN if lowest == INF else lowest - layout.ground.room_floor(id)

static func sea_level(layout: MapLayout, space: StringName, storey: int) -> float:
	var held: Variant = TypedRead.dict(layout.sea_levels, str(space)).get(str(storey))
	return TypedRead.num_of(held) if held != null else NAN

static func of_room(layout: MapLayout, id: String) -> float:
	var frame: StringName = layout.frame_of(id)
	if frame == MapLayout.WORLD:
		return NAN
	return sea_level(layout, frame, RectIndex.authored_cell(layout, id).z)
