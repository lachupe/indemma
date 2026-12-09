extends RefCounted

const MapSource = preload("res://tests/map_source.gd")


static func laid(map_path: String) -> LayoutPipeline.LayoutResult:
	var options := LayoutPipeline.Options.new()
	options.seeding = RoomSeeding.seeded_items
	options.check_edits = false
	LayoutPipeline.warm()
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, MapSource.stack([MapSource.OVERLAY]), options)
	if result.error.is_empty():
		LayoutPipeline.commit(result)
	return result
