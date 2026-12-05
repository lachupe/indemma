class_name RoomFactFixture
extends RefCounted

static func bake(catalogue: MapCatalogue, overlay: MapOverlay) -> BakedRooms:
	var parsed: Variant = JSON.parse_string(JSON.stringify(RoomFactRules.all_of(catalogue, overlay)))
	return BakedRooms.install(catalogue, parsed as Dictionary)
