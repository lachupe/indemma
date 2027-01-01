class_name PeopleFloor
extends RefCounted

const META: StringName = &"people_floor"
const TABLE: StringName = &"people_floor_rooms"
const EDGE_SLACK: float = 0.001
const LEAST_AREA: float = 6.0

static func measured(view: MapRoomView) -> ActiveArea:
	var today: ActiveArea = RoomArea.of(view)
	var kept: Array = view.get_meta(META, [])
	if kept.size() == 3 and str(kept[0]) == view.id and kept[1] == today:
		return kept[2]
	var record: Dictionary = view.people_floor
	var found: ActiveArea = null
	if today.zone.is_empty() and not record.is_empty():
		var area := ActiveArea.zoned(PlayZone.outline_of(record), today.stand, 1.0, [])
		if area.in_zone(today.stand) and drawn_area(view, area.zone) >= LEAST_AREA:
			found = area
	view.set_meta(META, [view.id, today, found])
	return found

static func drawn_area(view: MapRoomView, zone: PackedVector2Array) -> float:
	var twice: float = 0.0
	for index: int in zone.size():
		twice += zone[index - 1].cross(zone[index])
	return absf(twice) * 0.5 * view.scale.x * view.scale.z

static func read_ahead(catalogue: MapCatalogue) -> void:
	if not catalogue.bake_folder.is_empty():
		catalogue.derived_set(TABLE, catalogue.bake_folder, _read_rooms(catalogue, true))

static func _read_rooms(catalogue: MapCatalogue, fresh: bool) -> Dictionary:
	var path: String = MapBake.in_map(catalogue, BakeFolder.PEOPLE_FLOORS)
	var parsed: Variant = WorldPack.read(path) if fresh else WorldPack.cached(path)
	return TypedRead.dict(TypedRead.dict_of(parsed), "rooms")

static func of(catalogue: MapCatalogue, id: String) -> Dictionary:
	if catalogue == null:
		return {}
	var rooms: Variant = catalogue.derived_get(TABLE, catalogue.bake_folder)
	if rooms == null:
		return TypedRead.dict(_read_rooms(catalogue, false), id)
	return TypedRead.dict(TypedRead.dict_of(rooms), id)

static func takes(view: MapRoomView, local: Vector3) -> bool:
	var area: ActiveArea = measured(view)
	if area == null:
		return RoomArea.of(view).takes(local)
	return area.in_zone(local) or area.zone_edge(local) <= EDGE_SLACK

static func hold(view: MapRoomView, local: Vector3, margin: float) -> Vector3:
	return DrawnGround.ashore(view, _held_in(view, local, margin), RoomArea.of(view).stand)

static func _held_in(view: MapRoomView, local: Vector3, margin: float) -> Vector3:
	var area: ActiveArea = measured(view)
	if area == null or takes(view, local):
		return local
	var held: Vector3 = area.clamp_in(local, margin)
	return held if takes(view, held) else Vector3(area.stand.x, local.y, area.stand.z)
