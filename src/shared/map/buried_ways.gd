class_name BuriedWays
extends RefCounted

const LAID: StringName = &"found_ways"
const BARE: StringName = &"found_bare"
const HIDDEN: String = "hidden"

static func seats(catalogue: Object) -> Dictionary:
	if catalogue == null:
		return {}
	return TypedRead.dict_of(WorldPack.cached(MapBake.in_map(catalogue, BakeFolder.MOUTH_SEATS)))

static func key_of(room: String, direction: String) -> String:
	return room + ":" + direction

static func buried(catalogue: MapCatalogue, room: String, direction: String) -> bool:
	if catalogue == null or direction.is_empty():
		return false
	var key: String = key_of(room, direction)
	if not key in TypedRead.arr(seats(catalogue), HIDDEN):
		return false
	if catalogue.has_meta(LAID):
		return not (catalogue.get_meta(LAID) as Dictionary).has(key)
	return not known(catalogue, key)

static func known(catalogue: MapCatalogue, key: String) -> bool:
	var knowledge := catalogue.discovery as WayKnowledge
	return knowledge == null or not knowledge.way_buried(catalogue, key.get_slice(":", 0), key.get_slice(":", 1))

static func bare(catalogue: MapCatalogue) -> Dictionary:
	if catalogue == null or not catalogue.has_meta(BARE):
		return {}
	return catalogue.get_meta(BARE)

static func bare_at(at: Dictionary, x: float, z: float) -> bool:
	if at.is_empty():
		return false
	var per: float = float(at["per"])
	var point := Vector2i(floori((x / Grid.SIZE - (float(at["west"]) - 0.5)) * per), floori(((float(at["north"]) + 0.5) + z / Grid.SIZE) * per))
	return (at["points"] as Dictionary).has(point)
