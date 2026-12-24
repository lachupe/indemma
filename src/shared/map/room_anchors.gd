class_name RoomAnchors
extends RefCounted


static func placed_ways(catalogue: MapCatalogue, id: String, asked: Array[String] = []) -> Dictionary:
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
	var places: Dictionary = RoomSpots.assemble(catalogue, overlay, id, vertical_exits, placed_ways(catalogue, id, vertical_exits), catalogue.layout,
		spiral(catalogue, id))
	PieceFloor.lay(PieceFloor.strips(catalogue, id, vertical_exits), places)
	return places
