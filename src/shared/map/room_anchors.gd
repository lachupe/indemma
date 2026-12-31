class_name RoomAnchors
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")


static func placed_ways(catalogue: MapCatalogue, id: String, asked: Array[String] = []) -> Dictionary:
	LapSpy.lap("room_anchors:6")
	return sized(catalogue.layout, catalogue, id, read_ways(catalogue, id, asked))

static func sized(layout: MapLayout, catalogue: MapCatalogue, id: String, ends: Dictionary) -> Dictionary:
	LapSpy.lap("room_anchors:9")
	if ends.is_empty() or layout == null or not catalogue.room_table.has(id):
		LapSpy.lap("room_anchors:10")
		return ends
	LapSpy.lap("room_anchors:11")
	var back: Vector3 = RectIndex.shape_back_of(layout, id).get_scale()
	LapSpy.lap("room_anchors:12")
	if Vector2(back.x, back.z).is_equal_approx(Vector2.ONE):
		LapSpy.lap("room_anchors:13")
		return ends
	LapSpy.lap("room_anchors:14")
	var turned: Dictionary = {}
	LapSpy.lap("room_anchors:15")
	for direction: String in ends:
		LapSpy.lap("room_anchors:16")
		var end: Dictionary = (ends[direction] as Dictionary).merged({WayShape.BACK: [back.x, back.z]})
		LapSpy.lap("room_anchors:17")
		if end.has(WayRecords.MOUTH_OF_ROUTE):
			LapSpy.lap("room_anchors:18")
			WayRecords.off_the_route(end, direction)
		LapSpy.lap("room_anchors:19")
		turned[direction] = end
	LapSpy.lap("room_anchors:20")
	return turned

static func read_ways(catalogue: MapCatalogue, id: String, asked: Array[String]) -> Dictionary:
	LapSpy.lap("room_anchors:23")
	if WayRecords.ours(catalogue):
		LapSpy.lap("room_anchors:24")
		return WayRecords.ends(catalogue, id, asked)
	LapSpy.lap("room_anchors:25")
	if FrontStairsRead.holds(catalogue, id):
		LapSpy.lap("room_anchors:26")
		return FrontStairsRead.ends(catalogue, id, asked)
	LapSpy.lap("room_anchors:27")
	return {}

static func spiral(catalogue: MapCatalogue, id: String) -> Dictionary:
	LapSpy.lap("room_anchors:30")
	if not BakedRooms.flag(catalogue, id, "spiral"):
		LapSpy.lap("room_anchors:31")
		return {}
	LapSpy.lap("room_anchors:32")
	return SpiralShape.share_at(catalogue.layout.storey_of(id))

static func resolve(catalogue: MapCatalogue, overlay: MapOverlay, id: String, vertical_exits: Array[String]) -> Dictionary:
	LapSpy.lap("room_anchors:35")
	return RoomSpots.assemble(catalogue, overlay, id, vertical_exits, placed_ways(catalogue, id, vertical_exits), catalogue.layout,
		spiral(catalogue, id))
