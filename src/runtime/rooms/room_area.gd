class_name RoomArea
extends RefCounted

const META: StringName = &"active_area"
const ROAD_STEP: float = 0.25
const ON_ROAD: float = 0.2
const HOLD_MARGIN: float = 0.3

static func of(view: MapRoomView) -> ActiveArea:
	if view == null:
		return plain()
	var kept: Array = view.get_meta(META, [])
	if kept.size() == 2 and str(kept[0]) == view.id:
		return kept[1]
	var area: ActiveArea = make(view)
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
	var out := PackedVector2Array()
	var middle := Vector2(area.stand.x, area.stand.z)
	for point: Vector2 in area.zone:
		out.append(middle + (point - middle) / area.play_scale)
	var doors: Array[Vector3] = []
	for way: PackedVector3Array in area.ways:
		doors.append(area.stand + (way[1] - area.stand) / area.play_scale)
	var laid: ActiveArea = ActiveArea.zoned(out, area.stand, 1.0, doors)
	view.set_meta(LAID_META, [view.id, laid])
	return laid

static func plain() -> ActiveArea:
	return ActiveArea.outdoor(Vector3.ZERO, doors_of(null))

static func make(view: MapRoomView) -> ActiveArea:
	var doors: Array[Vector3] = doors_of(view)
	var zone: Dictionary = PlayZone.of(view.room_build.catalogue, view.id)
	if not zone.is_empty():
		return ActiveArea.zoned(PlayZone.outline_of(zone), PlayZone.stand_of(zone), PlayZone.scale_of(view.room_build.catalogue, view.id), doors)
	if built_interior(view):
		var half: float = Grid.SIZE * 0.5
		return ActiveArea.inside(Rect2(-half, -half, Grid.SIZE, Grid.SIZE), doors)
	return ActiveArea.outdoor(stand_of(view), doors)

static func built_interior(view: MapRoomView) -> bool:
	return view != null and view.indoor and view.terrain == "INDOORS"

static func stand_of(view: MapRoomView) -> Vector3:
	var hand: Dictionary = view.anchors.get("spot:player", {})
	if bool(hand.get("by_hand", false)):
		var at: Vector3 = WayShape.point(hand)
		return Vector3(at.x, 0.0, at.z)
	var on_road: Vector3 = road_point(view.ground_facts.road_lines)
	return on_road if on_road.is_finite() else Vector3.ZERO

static func road_point(record: Dictionary) -> Vector3:
	if record.is_empty():
		return Vector3.INF
	var scale: Vector2 = record["scale"]
	var best := Vector3.INF
	var steps: int = int(ActiveArea.RADIUS / ROAD_STEP)
	for ix: int in range(-steps, steps + 1):
		for iz: int in range(-steps, steps + 1):
			var point := Vector3(ix * ROAD_STEP, 0.0, iz * ROAD_STEP)
			if point.length() > ActiveArea.RADIUS or (best.is_finite() and point.length() >= best.length()):
				continue
			var at := Vector2(point.x * scale.x, point.z * scale.y)
			for part: Dictionary in record["parts"]:
				if MapTerrain.road_distance(part, at, record["widths"], record["styles"], record["offsets"], record["reach"]) < ON_ROAD:
					best = point
					break
	return best

static func hold_in(view: MapRoomView, point: Vector3) -> Vector3:
	if view == null or not view.is_inside_tree():
		return point
	var local: Vector3 = view.to_local(point)
	var held: Vector3 = of(view).clamp_in(local, HOLD_MARGIN)
	return point if held.is_equal_approx(local) else view.to_global(Vector3(held.x, local.y, held.z))

const OFF_FLOOR: float = 1.5
static func walked_in(layout: MapLayout, places: Dictionary, id: String, local: Vector3) -> Vector3:
	var plate: Dictionary = {}
	if layout != null and layout.ground != null and layout.ground.owns_any() and layout.ground.land_holds(id) and layout.frame_of(id) == MapLayout.WORLD:
		var middle: Vector2 = layout.centre_of(id) * Grid.SIZE
		if absf(layout.ground.at(middle.x + local.x, -middle.y + local.z) - layout.ground.stand_height(id)) > OFF_FLOOR:
			plate = PlateRim.plate_of(layout, id)
	var at := Vector2(local.x, -local.z)
	if not plate.is_empty():
		at = PlateRim.clip_slot(plate, at)
	at = RoomSpots.clear_of_ways(at, plate, RoomSpots.ways_kept(places, ["up", "down"]))
	return Vector3(at.x, local.y, -at.y)

static func doors_of(view: MapRoomView) -> Array[Vector3]:
	var doors: Array[Vector3] = []
	var half: float = Grid.SIZE * 0.5
	if view == null:
		for normal: Vector3 in [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]:
			doors.append(normal * half)
		return doors
	if view.sides_known.size() != 4:
		return doors
	for side: int in range(4):
		var facts: Dictionary = view.sides_known[side]
		if (facts.get("targets", []) as Array).is_empty():
			continue
		var toward: Vector3 = facts.get("toward", Vector3.ZERO)
		doors.append(view.normals[side] * half + Vector3(toward.x, 0.0, toward.z))
	return doors
