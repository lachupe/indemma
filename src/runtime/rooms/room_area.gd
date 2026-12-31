class_name RoomArea
extends RefCounted
const LapSpy_room_area = preload("res://tools/lap_spy.gd")

const META: StringName = &"active_area"
const HOLD_MARGIN: float = 0.3

static func of(view: MapRoomView) -> ActiveArea:
	LapSpy_room_area.lap("room_area:8")
	if view == null:
		LapSpy_room_area.lap("room_area:9")
		return plain()
	LapSpy_room_area.lap("room_area:10")
	var kept: Array = view.get_meta(META, [])
	LapSpy_room_area.lap("room_area:11")
	if kept.size() == 2 and str(kept[0]) == view.id:
		LapSpy_room_area.lap("room_area:12")
		return kept[1]
	LapSpy_room_area.lap("room_area:13")
	return keep(view, make(view))

static func keep(view: MapRoomView, area: ActiveArea) -> ActiveArea:
	LapSpy_room_area.lap("room_area:16")
	view.set_meta(META, [view.id, area])
	LapSpy_room_area.lap("room_area:17")
	return area

const LAID_META: StringName = &"active_area_laid"
static func dressing_of(view: MapRoomView) -> ActiveArea:
	LapSpy_room_area.lap("room_area:21")
	var area: ActiveArea = of(view)
	LapSpy_room_area.lap("room_area:22")
	if area.zone.is_empty() or area.play_scale >= 1.0:
		LapSpy_room_area.lap("room_area:23")
		return area
	LapSpy_room_area.lap("room_area:24")
	var kept: Array = view.get_meta(LAID_META, [])
	LapSpy_room_area.lap("room_area:25")
	if kept.size() == 2 and str(kept[0]) == view.id:
		LapSpy_room_area.lap("room_area:26")
		return kept[1]
	LapSpy_room_area.lap("room_area:27")
	var laid: ActiveArea = area.laid()
	LapSpy_room_area.lap("room_area:28")
	view.set_meta(LAID_META, [view.id, laid])
	LapSpy_room_area.lap("room_area:29")
	return laid

static func plain() -> ActiveArea:
	LapSpy_room_area.lap("room_area:32")
	return ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side())

static func make(view: MapRoomView) -> ActiveArea:
	LapSpy_room_area.lap("room_area:35")
	return ActiveArea.of_room(view.play_zone, view.anchors, view.ground_facts.road_lines, view.built_facts.area_sides,
		built_interior(view), null, view.id, view.built_facts.area_swings)

static func built_interior(view: MapRoomView) -> bool:
	LapSpy_room_area.lap("room_area:39")
	return view != null and view.indoor and view.terrain == "INDOORS"

static func hold_in(view: MapRoomView, point: Vector3) -> Vector3:
	LapSpy_room_area.lap("room_area:42")
	if view == null or not view.is_inside_tree():
		LapSpy_room_area.lap("room_area:43")
		return point
	LapSpy_room_area.lap("room_area:44")
	var local: Vector3 = view.to_local(point)
	LapSpy_room_area.lap("room_area:45")
	var held: Vector3 = PeopleFloor.hold(view, of(view).clamp_in(local, HOLD_MARGIN), HOLD_MARGIN)
	LapSpy_room_area.lap("room_area:46")
	return point if held.is_equal_approx(local) else view.to_global(Vector3(held.x, local.y, held.z))

const OFF_FLOOR: float = 1.5
static func walked_in(layout: MapLayout, places: Dictionary, id: String, local: Vector3, stands: Callable = Callable()) -> Vector3:
	LapSpy_room_area.lap("room_area:50")
	var plate: Dictionary = {}
	LapSpy_room_area.lap("room_area:51")
	if layout != null and layout.ground != null and layout.ground.owns_any() and layout.ground.land_holds(id) and layout.frame_of(id) == MapLayout.WORLD:
		LapSpy_room_area.lap("room_area:52")
		var middle: Vector2 = layout.centre_of(id) * Grid.SIZE
		LapSpy_room_area.lap("room_area:53")
		if absf(layout.ground.at(middle.x + local.x, -middle.y + local.z) - layout.ground.stand_height(id)) > OFF_FLOOR:
			LapSpy_room_area.lap("room_area:54")
			plate = PlateRim.plate_of(layout, id)
	LapSpy_room_area.lap("room_area:55")
	var at := Vector2(local.x, -local.z)
	LapSpy_room_area.lap("room_area:56")
	if not plate.is_empty():
		LapSpy_room_area.lap("room_area:57")
		at = PlateRim.clip_slot(plate, at)
	LapSpy_room_area.lap("room_area:58")
	at = RoomSpots.clear_of_ways(at, plate, RoomSpots.ways_kept(places, ["up", "down"]), stands)
	LapSpy_room_area.lap("room_area:59")
	return Vector3(at.x, local.y, -at.y)
