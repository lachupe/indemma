class_name RoomLayout
extends RefCounted

const MapElevation = preload("res://bake/ground/map_elevation.gd")


static func resolve(catalogue: MapCatalogue, overlay: MapOverlay, id: String, vertical_exits: Array[String],
		cache: Dictionary = {}, layout: MapLayout = null) -> Dictionary:
	var ways: Dictionary = placed_ways(catalogue, overlay, id, vertical_exits, cache, layout)
	return RoomSpots.assemble(catalogue, overlay, id, vertical_exits, ways, layout, SpiralStair.share_of(catalogue, id))

static func placed_ways(catalogue: MapCatalogue, overlay: MapOverlay, id: String, asked: Array[String] = [],
		cache: Dictionary = {}, on: MapLayout = null) -> Dictionary:
	if FrontStairsRead.holds(catalogue, id):
		return FrontStairsRead.ends(catalogue, id, asked)
	if not WayRules.records_apply(catalogue):
		return WayRules.placed_ways(catalogue, overlay, id, asked, cache, on)
	return WayRecords.ends(catalogue, id, asked)
