class_name PeopleFloor
extends RefCounted

const META: StringName = &"people_floor"
const EDGE_SLACK: float = 0.001

static func measured(view: MapRoomView) -> ActiveArea:
	var kept: Array = view.get_meta(META, [])
	if kept.size() == 2 and str(kept[0]) == view.id:
		return kept[1]
	return keep(view, record_of(view))

static func keep(view: MapRoomView, record: Dictionary) -> ActiveArea:
	var today: ActiveArea = RoomArea.of(view)
	var found: ActiveArea = null
	if today.zone.is_empty() and not record.is_empty():
		var area := ActiveArea.zoned(PlayZone.outline_of(record), today.stand, 1.0, [])
		if area.in_zone(today.stand):
			found = area
	view.set_meta(META, [view.id, found])
	return found

static func record_of(view: MapRoomView) -> Dictionary:
	var catalogue: MapCatalogue = view.catalogue_of()
	if catalogue == null:
		return {}
	var parsed: Variant = WorldPack.cached(MapBake.in_map(catalogue, BakeFolder.PEOPLE_FLOORS))
	return TypedRead.dict(TypedRead.dict(TypedRead.dict_of(parsed), "rooms"), view.id)

static func takes(view: MapRoomView, local: Vector3) -> bool:
	var area: ActiveArea = measured(view)
	if area != null:
		return area.in_zone(local) or area.zone_edge(local) <= EDGE_SLACK
	var most: float = Grid.SIZE * ActiveArea.INDOOR_SHARE * 0.5 + EDGE_SLACK
	return absf(local.x) <= most and absf(local.z) <= most and RoomArea.of(view).takes(local)

static func hold(view: MapRoomView, local: Vector3, margin: float) -> Vector3:
	var area: ActiveArea = measured(view)
	return local if area == null or takes(view, local) else area.clamp_in(local, margin)
