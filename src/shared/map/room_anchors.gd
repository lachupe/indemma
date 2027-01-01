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
	return RoomSpots.assemble(catalogue, overlay, id, vertical_exits, placed_ways(catalogue, id, vertical_exits), catalogue.layout,
		spiral(catalogue, id))

static func linked_down(catalogue: MapCatalogue, id: String, up: Dictionary) -> Dictionary:
	if catalogue == null or catalogue.layout == null or not WayShape.drawn_room_end(up) or TypedRead.flag(up, "way_door"):
		return {}
	if not catalogue.has_meta(WayRecords.HELD) or WayRecords.of(catalogue) == null or not WayRecords.ours(catalogue):
		return {}
	var map := catalogue.layout
	var rooms := catalogue.room_table
	var ways := WayRecords.of(catalogue)
	var lower := TypedRead.dict(TypedRead.dict(ways.rooms, id), "up")
	var far := TypedRead.text(lower, "far")
	var upper := TypedRead.dict(TypedRead.dict(ways.rooms, far), "down")
	if TypedRead.text(upper, "column") != id or TypedRead.text(upper, "far") != id or TypedRead.text(upper, "placed_by") != "linked" or TypedRead.text(lower, "reach_by") != "pair":
		return {}
	if not rooms.has(id) or not rooms.has(far) or rooms.leads(id, "up") != [far] or rooms.leads(far, "down") != [id] or TypedRead.text(lower, "room_name") != rooms.name_of(id):
		return {}
	if map.frame_of(id) != map.frame_of(far) or not map.rect_of(id).is_equal_approx(map.rect_of(far)) or not is_equal_approx(MapLayout.room_scale(map, id), MapLayout.room_scale(map, far)):
		return {}
	if KnownWays.secret_of(catalogue, id, "up") or KnownWays.secret_of(catalogue, far, "down"):
		return {}
	if not BakedEdges.lid_on(catalogue, id, "up").is_empty() or not BakedEdges.lid_on(catalogue, far, "down").is_empty():
		return {}
	var down := TypedRead.dict(placed_ways(catalogue, far), "down")
	if not WayShape.has_down_opening(down) or TypedRead.flag(down, "way_door") or down.get("way") != up.get("way") or not WayShape.size_of(up).is_equal_approx(WayShape.size_of(down)):
		return {}
	if not WayShape.point(up).is_equal_approx(WayShape.point(down)) or not WayShape.back_of(up).is_equal_approx(WayShape.back_of(down)):
		return {}
	if up.get("way") == "stairs" and not is_equal_approx(TypedRead.num(up, "facing"), TypedRead.num(down, "facing")):
		return {}
	return down
