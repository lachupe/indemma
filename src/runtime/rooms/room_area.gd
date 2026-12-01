class_name RoomArea
extends RefCounted
## A built room's active area (ActiveArea, FEAT.303), worked out once from what the room was built with and kept on the room:
## where its stand point is (stand_of(): the one place new rules for it go), its shape (a disc outdoors, the floor drawn in
## indoors) and its ways to the exits (the crossing of each side a way leaves by, RoomFacts.side_facts()' `toward`).
##
## A room with a play zone (FEAT.268, PlayZone) takes the zone's outline and stand point instead.
##
## Stand points decided (FEAT.303, 2026-11-16): a hand's `spot:player` where one is set; else on the road nearest the
## room's middle (where roads meet, the crossing); else the middle. Water rooms, rooms with a building or an entrance model
## keep the middle for now (FEAT.297 asks for a door's forecourt; a bank's stand point is open, see the ticket).

const META: StringName = &"active_area"
## How fine the road is searched for the stand point, and how near its middle line a point counts as on it (road units).
const ROAD_STEP: float = 0.25
const ON_ROAD: float = 0.2
## How far inside the area's edge a figure walking in is brought.
const HOLD_MARGIN: float = 0.3

## The room's active area (made once, kept on the room). A room not built (a test's, a tool's) gets the plain one: the
## middle, a way to each side.
static func of(view: MapRoomView) -> ActiveArea:
	if view == null:
		return plain()
	# Kept with the room's id: a view is used again for another room (the resting pool).
	var kept: Array = view.get_meta(META, [])
	if kept.size() == 2 and str(kept[0]) == view.id:
		return kept[1]
	var area: ActiveArea = make(view)
	view.set_meta(META, [view.id, area])
	return area

## The area the room's dressing keeps off (TerrainDressing, FeatureDressing, PropSlots, PropAmounts, DialRanks): of(), but in a play
## zone (FEAT.268) the zone and its ways drawn back out to full size about the stand point: the dressing is laid as a full-size room
## and drawn at the zone's scale about that point (ZoneDressing.lay()), so the area comes out exactly as the zone, its ways as wide.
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

## The area of a room with no record: the middle, a way to the middle of each side.
static func plain() -> ActiveArea:
	return ActiveArea.outdoor(Vector3.ZERO, doors_of(null))

static func make(view: MapRoomView) -> ActiveArea:
	var doors: Array[Vector3] = doors_of(view)
	# A play zone (FEAT.268, the bake's record): the area is its outline, whatever the room is.
	var zone: Dictionary = PlayZone.of(view.id)
	if not zone.is_empty():
		return ActiveArea.zoned(PlayZone.outline_of(zone), PlayZone.stand_of(zone), PlayZone.scale_of(view.id), doors)
	if built_interior(view):
		var half: float = Grid.SIZE * 0.5
		return ActiveArea.inside(Rect2(-half, -half, Grid.SIZE, Grid.SIZE), doors)
	return ActiveArea.outdoor(stand_of(view), doors)

## Whether the room's area is its floor (a built interior), not the disc: a cave, a natural place under rock, a street
## keep the disc (their pillars, stalagmites and props stand round it).
static func built_interior(view: MapRoomView) -> bool:
	return view != null and view.indoor and view.terrain == "INDOORS"

## The stand point (room-local): a hand's player spot, else on the road nearest the middle, else the middle.
static func stand_of(view: MapRoomView) -> Vector3:
	var hand: Dictionary = view.anchors.get("spot:player", {})
	if bool(hand.get("by_hand", false)):
		var at: Vector3 = RoomLayout.point(hand)
		return Vector3(at.x, 0.0, at.z)
	var on_road: Vector3 = road_point(view.ground_facts.road_lines)
	return on_road if on_road.is_finite() else Vector3.ZERO

## The point of a room's roads (MapTerrain.road_record()) nearest its middle, within ActiveArea.RADIUS; Vector3.INF with none.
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

## A point of the world brought inside `view`'s active area, HOLD_MARGIN in from its edge (the figure's spot as it walks in:
## Walker.spot_in_room()); unchanged where it is inside, or with no room built.
static func hold_in(view: MapRoomView, point: Vector3) -> Vector3:
	if view == null or not view.is_inside_tree():
		return point
	var local: Vector3 = view.to_local(point)
	var held: Vector3 = of(view).clamp_in(local, HOLD_MARGIN)
	return point if held.is_equal_approx(local) else view.to_global(Vector3(held.x, local.y, held.z))

## Where a body walking in by a side stops (Walker.spot_in_room()), a point of the room's own frame (x east, z south, as MapWindow.in_room()
## takes it): brought onto the room's plate where the land holds the room (RoomGround.clip_slot()) and off the floor its ways up and down
## take (RoomLayout.clear_of_ways()), as RoomLayout keeps its stand spots. PLAYER_INSET in on a plate smaller than that stood down its
## face (MAPEDIT.738, 5407 A Small Levee: "from the north char lands almost in the air, at the very edge", 3.4 under the plate); on
## a plate held to its middle, in the climb standing there (MAPEDIT.934, 2733). Only where the land at the spot it walked to lies
## off the room's floor (more than OFF_FLOOR): on level land the walk-in stays where the road and the depth put it (roads_smoke:
## held to a small plate and off the ways, the body stood 1.3 off the Hedge-trail's line and behind its crowd).
const OFF_FLOOR: float = 1.5
static func walked_in(layout: MapLayout, places: Dictionary, id: String, local: Vector3) -> Vector3:
	var plate: Dictionary = {}
	if layout != null and layout.ground != null and layout.ground.owns_any() and layout.ground.land_holds(id) and layout.frame_of(id) == MapLayout.WORLD:
		var middle: Vector2 = layout.centre_of(id) * Grid.SIZE
		if absf(layout.ground.at(middle.x + local.x, -middle.y + local.z) - layout.ground.stand_height(id)) > OFF_FLOOR:
			plate = RoomGround.plate_of(layout, id)
	var at := Vector2(local.x, -local.z)
	if not plate.is_empty():
		at = RoomGround.clip_slot(plate, at)
	# Off the ways' floor always (a wide stair model: 16350's marble stair); unchanged where no way is near (a road's walk-in).
	at = RoomLayout.clear_of_ways(at, plate, RoomLayout.ways_kept(places, ["up", "down"]))
	return Vector3(at.x, local.y, -at.y)

## Where each way out of the room leaves it (room-local): the crossing of each side a way leaves by, at the side.
static func doors_of(view: MapRoomView) -> Array[Vector3]:
	var doors: Array[Vector3] = []
	var half: float = Grid.SIZE * 0.5
	if view == null:
		for normal: Vector3 in [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]:
			doors.append(normal * half)
		return doors
	if view.sides_known.size() != 4:
		return doors   # (a room built without its sides' facts: an indoor one, whose area is its floor)
	for side: int in range(4):
		var facts: Dictionary = view.sides_known[side]
		if (facts.get("targets", []) as Array).is_empty():
			continue
		var toward: Vector3 = facts.get("toward", Vector3.ZERO)
		doors.append(view.normals[side] * half + Vector3(toward.x, 0.0, toward.z))
	return doors
