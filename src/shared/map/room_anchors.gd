class_name RoomAnchors
extends RefCounted


static func placed_ways(catalogue: MapCatalogue, id: String, asked: Array[String] = []) -> Dictionary:
	return sized(catalogue.layout, catalogue, id, read_ways(catalogue, id, asked))

static func sized(layout: MapLayout, catalogue: MapCatalogue, id: String, ends: Dictionary) -> Dictionary:
	if ends.is_empty() or layout == null or not catalogue.room_table.has(id):
		return ends
	var back: Vector3 = RectIndex.shape_back_of(layout, id).get_scale()
	if Vector2(back.x, back.z).is_equal_approx(Vector2.ONE):
		return ends
	var turned: Dictionary = {}
	for direction: String in ends:
		var end: Dictionary = (ends[direction] as Dictionary).merged({WayShape.BACK: [back.x, back.z]})
		if end.has(WayRecords.MOUTH_OF_ROUTE):
			WayRecords.off_the_route(end, direction)
		turned[direction] = end
	return turned

static func read_ways(catalogue: MapCatalogue, id: String, asked: Array[String]) -> Dictionary:
	if WayRecords.ours(catalogue):
		return WayRecords.ends(catalogue, id, asked)
	if FrontStairsRead.holds(catalogue, id):
		return FrontStairsRead.ends(catalogue, id, asked)
	return {}

static func spiral(catalogue: MapCatalogue, id: String) -> Dictionary:
	if not BakedRooms.flag(catalogue, id, "spiral"):
		return {}
	return SpiralShape.share_at(catalogue.layout.storey_of(id))

static func resolve(catalogue: MapCatalogue, overlay: MapOverlay, id: String, vertical_exits: Array[String]) -> Dictionary:
	return RockSite.climbed(catalogue, id, vertical_exits, RoomSpots.assemble(catalogue, overlay, id, vertical_exits,
		placed_ways(catalogue, id, vertical_exits), catalogue.layout, spiral(catalogue, id)))
