class_name PropMiddle
extends RefCounted
## Where a centre piece stands (place "middle" in data/props/rules.json: a fountain, a well): PropSlots.find_slot()'s first candidates for it,
## then the quadrants as for any landmark.

## A centre piece's lane to each way out, half its width: room to walk past, "not in players' way"; and how far its edge keeps off a side.
const MIDDLE_LANE: float = 1.5
const MIDDLE_WALL: float = 2.0

static func slots(room: MapRoomView, sides: Array[Dictionary], radius: float, place: String,
		rng: RandomNumberGenerator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if place == "middle":
		out = middle(room, sides, radius)
	out.append_array(PropSlots.quadrant_slots(rng, PropSlots.quadrant_reach(radius), room.anchors if room != null else {}, "quadrant"))
	return out

static func middle(room: MapRoomView, sides: Array[Dictionary], radius: float) -> Array[Dictionary]:
	var moved: Variant = PropSlots.moved_slot(room.anchors, "center") if room != null else null
	if moved != null:
		return [{"position": moved, "yaw": 0.0, "side": -1, "lane_ok": true}]
	var step: float = minf(MIDDLE_LANE + radius, Grid.SIZE / 2 - MIDDLE_WALL - radius)
	if step <= 0.0:
		return [{"position": Vector3.ZERO, "yaw": 0.0, "side": -1, "lane_ok": true}]
	var lane: float = step - radius
	var best: Array[Dictionary] = []
	var best_key: Vector3 = Vector3(INF, INF, INF)
	for i: int in [1, 0, -1]:
		for j: int in [1, 0, -1]:
			var point := Vector3(i * step, 0.0, j * step)
			var pull: float = 0.0
			var blocked: bool = false
			for side: int in range(4):
				var normal: Vector3 = side_normal(room, side)
				var along: float = point.dot(normal)
				if out_of(sides, room, side):
					var aside: float = absf(point.dot(Vector3(-normal.z, 0.0, normal.x)))
					if along + radius > -lane + 0.001 and aside - radius < lane - 0.001:
						blocked = true
				else:
					pull += along
			if blocked:
				continue
			# nearest the middle, then the most toward the closed sides, then east (i), then south (j)
			var key := Vector3(snappedf(point.length(), 0.01), -pull, -(i * 3 + j))
			if key < best_key:
				best_key = key
				best = [{"position": point, "yaw": 0.0, "side": -1, "lane_ok": true}]
	return best

## Whether side `side` of the room is a way out (an opening, or a way up or down through it).
static func out_of(sides: Array[Dictionary], room: MapRoomView, side: int) -> bool:
	return (side < sides.size() and bool(sides[side].get("opening", false))) or PropSlots.way_through(room, side)

## The outward normal of `side` on the floor: the room's own, else BakedRooms.OFFSETS'.
static func side_normal(room: MapRoomView, side: int) -> Vector3:
	if room != null and side < room.normals.size():
		return room.normals[side]
	var offset: Vector3 = BakedRooms.OFFSETS[side]
	return Vector3(offset.x, 0.0, -offset.y)
