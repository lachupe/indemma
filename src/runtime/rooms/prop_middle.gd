class_name PropMiddle
extends RefCounted
const LapSpy_prop_middle = preload("res://tools/lap_spy.gd")
## Where a centre piece stands (place "middle" in data/props/rules.json: a fountain, a well): PropSlots.find_slot()'s first candidates for it,
## then the quadrants as for any landmark.

## A centre piece's lane to each way out, half its width: room to walk past, "not in players' way"; and how far its edge keeps off a side.
const MIDDLE_LANE: float = 1.5
const MIDDLE_WALL: float = 2.0

static func slots(room: MapRoomView, sides: Array[Dictionary], radius: float, place: String,
		rng: RandomNumberGenerator) -> Array[Dictionary]:
	LapSpy_prop_middle.lap("prop_middle:12")
	var out: Array[Dictionary] = []
	LapSpy_prop_middle.lap("prop_middle:13")
	if place == "middle":
		LapSpy_prop_middle.lap("prop_middle:14")
		out = middle(room, sides, radius)
	LapSpy_prop_middle.lap("prop_middle:15")
	out.append_array(PropSlots.quadrant_slots(rng, PropSlots.quadrant_reach(radius), room.anchors if room != null else {}, "quadrant"))
	LapSpy_prop_middle.lap("prop_middle:16")
	return out

static func middle(room: MapRoomView, sides: Array[Dictionary], radius: float) -> Array[Dictionary]:
	LapSpy_prop_middle.lap("prop_middle:19")
	var moved: Variant = PropSlots.moved_slot(room.anchors, "center") if room != null else null
	LapSpy_prop_middle.lap("prop_middle:20")
	if moved != null:
		LapSpy_prop_middle.lap("prop_middle:21")
		return [{"position": moved, "yaw": 0.0, "side": -1, "lane_ok": true}]
	LapSpy_prop_middle.lap("prop_middle:22")
	var step: float = minf(MIDDLE_LANE + radius, Grid.SIZE / 2 - MIDDLE_WALL - radius)
	LapSpy_prop_middle.lap("prop_middle:23")
	if step <= 0.0:
		LapSpy_prop_middle.lap("prop_middle:24")
		return [{"position": Vector3.ZERO, "yaw": 0.0, "side": -1, "lane_ok": true}]
	LapSpy_prop_middle.lap("prop_middle:25")
	var lane: float = step - radius
	LapSpy_prop_middle.lap("prop_middle:26")
	var best: Array[Dictionary] = []
	LapSpy_prop_middle.lap("prop_middle:27")
	var best_key: Vector3 = Vector3(INF, INF, INF)
	LapSpy_prop_middle.lap("prop_middle:28")
	for i: int in [1, 0, -1]:
		LapSpy_prop_middle.lap("prop_middle:29")
		for j: int in [1, 0, -1]:
			LapSpy_prop_middle.lap("prop_middle:30")
			var point := Vector3(i * step, 0.0, j * step)
			LapSpy_prop_middle.lap("prop_middle:31")
			var pull: float = 0.0
			LapSpy_prop_middle.lap("prop_middle:32")
			var blocked: bool = false
			LapSpy_prop_middle.lap("prop_middle:33")
			for side: int in range(4):
				LapSpy_prop_middle.lap("prop_middle:34")
				var normal: Vector3 = side_normal(room, side)
				LapSpy_prop_middle.lap("prop_middle:35")
				var along: float = point.dot(normal)
				LapSpy_prop_middle.lap("prop_middle:36")
				if out_of(sides, room, side):
					LapSpy_prop_middle.lap("prop_middle:37")
					var aside: float = absf(point.dot(Vector3(-normal.z, 0.0, normal.x)))
					LapSpy_prop_middle.lap("prop_middle:38")
					if along + radius > -lane + 0.001 and aside - radius < lane - 0.001:
						LapSpy_prop_middle.lap("prop_middle:39")
						blocked = true
				else:
					LapSpy_prop_middle.lap("prop_middle:41")
					pull += along
			LapSpy_prop_middle.lap("prop_middle:42")
			if blocked:
				LapSpy_prop_middle.lap("prop_middle:43")
				continue
			# nearest the middle, then the most toward the closed sides, then east (i), then south (j)
			LapSpy_prop_middle.lap("prop_middle:45")
			var key := Vector3(snappedf(point.length(), 0.01), -pull, -(i * 3 + j))
			LapSpy_prop_middle.lap("prop_middle:46")
			if key < best_key:
				LapSpy_prop_middle.lap("prop_middle:47")
				best_key = key
				LapSpy_prop_middle.lap("prop_middle:48")
				best = [{"position": point, "yaw": 0.0, "side": -1, "lane_ok": true}]
	LapSpy_prop_middle.lap("prop_middle:49")
	return best

## Whether side `side` of the room is a way out (an opening, or a way up or down through it).
static func out_of(sides: Array[Dictionary], room: MapRoomView, side: int) -> bool:
	LapSpy_prop_middle.lap("prop_middle:53")
	return (side < sides.size() and bool(sides[side].get("opening", false))) or PropSlots.way_through(room, side)

## The outward normal of `side` on the floor: the room's own, else BakedRooms.OFFSETS'.
static func side_normal(room: MapRoomView, side: int) -> Vector3:
	LapSpy_prop_middle.lap("prop_middle:57")
	if room != null and side < room.normals.size():
		LapSpy_prop_middle.lap("prop_middle:58")
		return room.normals[side]
	LapSpy_prop_middle.lap("prop_middle:59")
	var offset: Vector3 = BakedRooms.OFFSETS[side]
	LapSpy_prop_middle.lap("prop_middle:60")
	return Vector3(offset.x, 0.0, -offset.y)
