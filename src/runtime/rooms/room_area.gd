class_name RoomArea
extends RefCounted

const META: StringName = &"active_area"
const HOLD_MARGIN: float = 0.3

static func of(view: MapRoomView) -> ActiveArea:
	if view == null:
		return plain()
	var kept: Array = view.get_meta(META, [])
	if kept.size() == 2 and str(kept[0]) == view.id:
		return kept[1]
	return keep(view, make(view))

static func keep(view: MapRoomView, area: ActiveArea) -> ActiveArea:
	view.set_meta(META, [view.id, area])
	return area

const LAID_META: StringName = &"active_area_laid"
static func dressing_of(view: MapRoomView) -> ActiveArea:
	var area: ActiveArea = of(view)
	if area.zone.is_empty() or area.play_scale >= 1.0:
		return area
	var kept: Array = view.get_meta(LAID_META, [])
	if kept.size() == 2 and str(kept[0]) == view.id:
		return kept[1]
	var laid: ActiveArea = area.laid()
	view.set_meta(LAID_META, [view.id, laid])
	return laid

static func plain() -> ActiveArea:
	return ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side())

static func make(view: MapRoomView) -> ActiveArea:
	var catalogue: MapCatalogue = view.catalogue_of()
	var sides: Array[Dictionary] = []
	if catalogue != null:
		sides = BakedRooms.all_side_facts(catalogue, view.id)
	return ActiveArea.of_room(view.play_zone, view.anchors, view.ground_facts.road_lines, sides, built_interior(view), catalogue, view.id)

static func built_interior(view: MapRoomView) -> bool:
	return view != null and view.indoor and view.terrain == "INDOORS"

static func hold_in(view: MapRoomView, point: Vector3) -> Vector3:
	if view == null or not view.is_inside_tree():
		return point
	var local: Vector3 = view.to_local(point)
	var held: Vector3 = PeopleFloor.hold(view, of(view).clamp_in(local, HOLD_MARGIN), HOLD_MARGIN)
	return point if held.is_equal_approx(local) else view.to_global(Vector3(held.x, local.y, held.z))

const OFF_FLOOR: float = 1.5
static func walked_in(layout: MapLayout, places: Dictionary, id: String, local: Vector3, stands: Callable = Callable()) -> Vector3:
	var plate: Dictionary = {}
	if layout != null and layout.ground != null and layout.ground.owns_any() and layout.ground.land_holds(id) and layout.frame_of(id) == MapLayout.WORLD:
		var middle: Vector2 = layout.centre_of(id) * Grid.SIZE
		if absf(layout.ground.at(middle.x + local.x, -middle.y + local.z) - layout.ground.stand_height(id)) > OFF_FLOOR:
			plate = PlateRim.plate_of(layout, id)
	var at := Vector2(local.x, -local.z)
	if not plate.is_empty():
		at = PlateRim.clip_slot(plate, at)
	at = RoomSpots.clear_of_ways(at, plate, RoomSpots.ways_kept(places, ["up", "down"]), stands)
	return Vector3(at.x, local.y, -at.y)
