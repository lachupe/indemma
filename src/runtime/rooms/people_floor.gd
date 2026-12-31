class_name PeopleFloor
extends RefCounted
const LapSpy_people_floor = preload("res://tools/lap_spy.gd")

const META: StringName = &"people_floor"
const TABLE: StringName = &"people_floor_rooms"
const EDGE_SLACK: float = 0.001
const LEAST_AREA: float = 6.0

static func measured(view: MapRoomView) -> ActiveArea:
	LapSpy_people_floor.lap("people_floor:10")
	var today: ActiveArea = RoomArea.of(view)
	LapSpy_people_floor.lap("people_floor:11")
	var kept: Array = view.get_meta(META, [])
	LapSpy_people_floor.lap("people_floor:12")
	if kept.size() == 3 and str(kept[0]) == view.id and kept[1] == today:
		LapSpy_people_floor.lap("people_floor:13")
		return kept[2]
	LapSpy_people_floor.lap("people_floor:14")
	var record: Dictionary = view.people_floor
	LapSpy_people_floor.lap("people_floor:15")
	var found: ActiveArea = null
	LapSpy_people_floor.lap("people_floor:16")
	if today.zone.is_empty() and not record.is_empty():
		LapSpy_people_floor.lap("people_floor:17")
		var area := ActiveArea.zoned(PlayZone.outline_of(record), today.stand, 1.0, [])
		LapSpy_people_floor.lap("people_floor:18")
		if area.in_zone(today.stand) and drawn_area(view, area.zone) >= LEAST_AREA:
			LapSpy_people_floor.lap("people_floor:19")
			found = area
	LapSpy_people_floor.lap("people_floor:20")
	view.set_meta(META, [view.id, today, found])
	LapSpy_people_floor.lap("people_floor:21")
	return found

static func drawn_area(view: MapRoomView, zone: PackedVector2Array) -> float:
	LapSpy_people_floor.lap("people_floor:24")
	var twice: float = 0.0
	LapSpy_people_floor.lap("people_floor:25")
	for index: int in zone.size():
		LapSpy_people_floor.lap("people_floor:26")
		twice += zone[index - 1].cross(zone[index])
	LapSpy_people_floor.lap("people_floor:27")
	return absf(twice) * 0.5 * view.scale.x * view.scale.z

static func read_ahead(catalogue: MapCatalogue) -> void:
	LapSpy_people_floor.lap("people_floor:30")
	if not catalogue.bake_folder.is_empty():
		LapSpy_people_floor.lap("people_floor:31")
		catalogue.derived_set(TABLE, catalogue.bake_folder, _read_rooms(catalogue, true))

static func _read_rooms(catalogue: MapCatalogue, fresh: bool) -> Dictionary:
	LapSpy_people_floor.lap("people_floor:34")
	var path: String = MapBake.in_map(catalogue, BakeFolder.PEOPLE_FLOORS)
	LapSpy_people_floor.lap("people_floor:35")
	var parsed: Variant = WorldPack.read(path) if fresh else WorldPack.cached(path)
	LapSpy_people_floor.lap("people_floor:36")
	return TypedRead.dict(TypedRead.dict_of(parsed), "rooms")

static func of(catalogue: MapCatalogue, id: String) -> Dictionary:
	LapSpy_people_floor.lap("people_floor:39")
	if catalogue == null:
		LapSpy_people_floor.lap("people_floor:40")
		return {}
	LapSpy_people_floor.lap("people_floor:41")
	var rooms: Variant = catalogue.derived_get(TABLE, catalogue.bake_folder)
	LapSpy_people_floor.lap("people_floor:42")
	if rooms == null:
		LapSpy_people_floor.lap("people_floor:43")
		return TypedRead.dict(_read_rooms(catalogue, false), id)
	LapSpy_people_floor.lap("people_floor:44")
	return TypedRead.dict(TypedRead.dict_of(rooms), id)

static func takes(view: MapRoomView, local: Vector3) -> bool:
	LapSpy_people_floor.lap("people_floor:47")
	var area: ActiveArea = measured(view)
	LapSpy_people_floor.lap("people_floor:48")
	if area == null:
		LapSpy_people_floor.lap("people_floor:49")
		return RoomArea.of(view).takes(local)
	LapSpy_people_floor.lap("people_floor:50")
	return area.in_zone(local) or area.zone_edge(local) <= EDGE_SLACK

static func hold(view: MapRoomView, local: Vector3, margin: float) -> Vector3:
	LapSpy_people_floor.lap("people_floor:53")
	var area: ActiveArea = measured(view)
	LapSpy_people_floor.lap("people_floor:54")
	if area == null or takes(view, local):
		LapSpy_people_floor.lap("people_floor:55")
		return local
	LapSpy_people_floor.lap("people_floor:56")
	var held: Vector3 = area.clamp_in(local, margin)
	LapSpy_people_floor.lap("people_floor:57")
	return held if takes(view, held) else Vector3(area.stand.x, local.y, area.stand.z)
