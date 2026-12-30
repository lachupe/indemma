class_name ArrivalWalls
extends RefCounted

const HELD: StringName = &"arrival_walls"

static func hold(catalogue: MapCatalogue, keys: PackedStringArray) -> void:
	var held: Dictionary[String, bool] = {}
	for key: String in keys:
		held[key] = true
	catalogue.set_meta(HELD, held)

static func key_of(id: String, side: int) -> String:
	return "%s:%s|" % [id, Grid.SIDES[side]]

static func closed(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var held: Dictionary = catalogue.get_meta(HELD, {})
	return held.has(key_of(id, side)) and arrives(catalogue, id, side)

static func arrives(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var edge: EdgeWay = ways.record_at(id, side) if ways != null and ways.loaded() else null
	return edge != null and edge.one_way and edge.far_of(id).is_empty()
