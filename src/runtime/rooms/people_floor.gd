class_name PeopleFloor
extends RefCounted

const META: StringName = &"people_floor"
const TABLE: StringName = &"people_floor_rooms"
const EDGE_SLACK: float = 0.001
const LEAST_AREA: float = 6.0
const OPEN: String = "open"

static func measured(view: MapRoomView) -> ActiveArea:
	if TypedRead.flag(view.people_floor, OPEN) and DeckShape.deck_of(view) != null:
		return null
	var today: ActiveArea = RoomArea.of(view)
	var kept: Array = view.get_meta(META, [])
	if kept.size() == 3 and str(kept[0]) == view.id and kept[1] == today:
		return kept[2]
	var record: Dictionary = view.people_floor
	var found: ActiveArea = null
	if today.zone.is_empty() and not opened({}, record).is_empty():
		found = opened_area(record, today.stand)
	elif today.zone.is_empty() and not record.is_empty():
		var area := ActiveArea.zoned(PlayZone.outline_of(record), today.stand, 1.0, [])
		if area.in_zone(today.stand) and drawn_area(view, area.zone) >= LEAST_AREA:
			found = area
	view.set_meta(META, [view.id, today, found])
	return found

static func opened(play_zone: Dictionary, record: Dictionary) -> PackedVector2Array:
	var owner: Dictionary = record if play_zone.is_empty() else play_zone
	var outline: PackedVector2Array = PlayZone.outline_of(owner) if TypedRead.flag(owner, OPEN) else PackedVector2Array()
	return outline if outline.size() >= 3 else PackedVector2Array()

static func opened_area(record: Dictionary, stand: Vector3) -> ActiveArea:
	var zone: PackedVector2Array = PlayZone.outline_of(record)
	var at: Vector2 = FloorRoute.nearest(zone, Vector2(stand.x, stand.z), RoomArea.HOLD_MARGIN)
	return ActiveArea.zoned(zone, Vector3(at.x, 0.0, at.y), 1.0, [])

static func opened_here(view: MapRoomView) -> PackedVector2Array:
	if view == null or (view.play_zone.is_empty() and DeckShape.deck_of(view) != null):
		return PackedVector2Array()
	return opened(view.play_zone, view.people_floor)

static func opened_in(catalogue: MapCatalogue, id: String, view: MapRoomView) -> PackedVector2Array:
	return opened_here(view) if view != null else opened(PlayZone.of(catalogue, id), of(catalogue, id))

static func way(view: MapRoomView, from: Vector3, to: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	var zone: PackedVector2Array = opened_here(view)
	if not zone.is_empty() and view.is_inside_tree():
		var start: Vector3 = view.to_local(from)
		var goal: Vector3 = view.to_local(to)
		for stop: Vector2 in FloorRoute.stops(zone, Vector2(start.x, start.z), Vector2(goal.x, goal.z)):
			points.append(view.to_global(Vector3(stop.x, goal.y, stop.y)))
	points.append(to)
	return points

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
	var zone: PackedVector2Array = opened_here(view)
	if not zone.is_empty():
		var at: Vector2 = FloorRoute.nearest(zone, Vector2(local.x, local.z), margin)
		return Vector3(at.x, local.y, at.y)
	var area: ActiveArea = measured(view)
	if area == null or takes(view, local):
		return local
	var held: Vector3 = area.clamp_in(local, margin)
	return held if takes(view, held) else Vector3(area.stand.x, local.y, area.stand.z)

static func off_open(view: MapRoomView, local: Vector3) -> float:
	var zone: PackedVector2Array = opened_here(view)
	var at := Vector2(local.x, local.z)
	return 0.0 if zone.is_empty() else FloorRoute.nearest(zone, at).distance_to(at)

static func straight(view: MapRoomView, from: Vector3, to: Vector3) -> bool:
	var zone: PackedVector2Array = opened_here(view)
	return zone.is_empty() or FloorRoute.clear(zone, FloorRoute.nearest(zone, Vector2(from.x, from.z)), Vector2(to.x, to.z))

static func stand_in(view: MapRoomView) -> Vector3:
	var area: ActiveArea = measured(view)
	return area.stand if area != null else RoomArea.of(view).stand
