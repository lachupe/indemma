class_name RoomLayout
extends RefCounted

const MapElevation = preload("res://tools/found_gd/ground/map_elevation.gd")


static func resolve(catalogue: MapCatalogue, overlay: MapOverlay, id: String, vertical_exits: Array[String],
		cache: Dictionary = {}, layout: MapLayout = null) -> Dictionary:
	var ways: Dictionary = placed_ways(catalogue, overlay, id, vertical_exits, cache, layout)
	return RoomSpots.assemble(catalogue, overlay, id, vertical_exits, ways, layout, SpiralStair.share_of(catalogue, id))

static func placed_ways(catalogue: MapCatalogue, overlay: MapOverlay, id: String, asked: Array[String] = [],
		cache: Dictionary = {}, on: MapLayout = null) -> Dictionary:
	var layout: MapLayout = on if on != null else catalogue.layout
	if WayRules.records_apply(catalogue):
		return RoomAnchors.sized(layout, catalogue, id, WayRecords.ends(catalogue, id, asked))
	var result: Dictionary = (WayRules.placed_ways(catalogue, overlay, id, asked, cache, on) as Dictionary).duplicate()
	if FrontStairsRead.holds(catalogue, id):
		result.merge(FrontStairsRead.ends(catalogue, id, asked), true)
	WayHeights.into_rules(catalogue, id, result, func(far: String, direction: String) -> Dictionary:
		return (WayRules.placed_ways(catalogue, overlay, far, [direction], cache, on) as Dictionary).get(direction, {}))
	return RoomAnchors.sized(layout, catalogue, id, result)
