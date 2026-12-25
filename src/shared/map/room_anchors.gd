class_name RoomAnchors
extends RefCounted


static func placed_ways(catalogue: MapCatalogue, id: String, asked: Array[String] = []) -> Dictionary:
	var ends: Dictionary = read_ways(catalogue, id, asked)
	if ends.is_empty() or not catalogue.room_table.has(id):
		return ends
	var back: Vector3 = RectIndex.shape_back_of(catalogue.layout, id).get_scale()
	if Vector2(back.x, back.z).is_equal_approx(Vector2.ONE):
		return ends
	var turned: Dictionary = {}
	for direction: String in ends:
		turned[direction] = (ends[direction] as Dictionary).merged({WayShape.BACK: [back.x, back.z]})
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
	return RoomSpots.assemble(catalogue, overlay, id, vertical_exits, placed_ways(catalogue, id, vertical_exits), catalogue.layout,
		spiral(catalogue, id))
