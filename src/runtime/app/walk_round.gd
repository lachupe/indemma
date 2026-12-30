class_name WalkRound
extends RefCounted

const TOUCH: float = StandClear.BODY - 0.01
const CLEAR: float = StandClear.BODY * 2.0
const LOOK: float = 0.25
const HALF: float = Grid.SIZE * 0.5 + 0.02
const GATE_DEPTH: float = 0.3
const GATE_WIDTH: float = 0.5

class Area extends RefCounted:
	var rooms: Array[Transform3D] = []
	var gates: Array[Gate] = []

	func holds(at: Vector2) -> bool:
		var inside: bool = false
		for room: Transform3D in rooms:
			var local: Vector3 = room * Vector3(at.x, 0.0, at.y)
			if absf(local.x) <= HALF and absf(local.z) <= HALF:
				inside = true
		for gate: Gate in gates:
			if inside and gate.stops(at):
				return false
		return inside

class Gate extends RefCounted:
	var middle: Vector2
	var out: Vector2

	func stops(at: Vector2) -> bool:
		var away: Vector2 = at - middle
		return absf(away.dot(out)) < GATE_DEPTH and absf(away.dot(out.orthogonal())) > GATE_WIDTH

static func between(window: MapWindow, from: String, to: String, start: Vector3, goal: Vector3) -> PackedVector3Array:
	var turns := PackedVector3Array()
	if window == null or window.catalogue == null:
		return turns
	var boxes: Array[Rect2] = boxes_of(window, [from, to])
	var a := Vector2(start.x, start.z)
	var b := Vector2(goal.x, goal.z)
	if boxes.is_empty() or not blocked(a, b, boxes):
		return turns
	var area: Area = area_of(window, from, to, a, b)
	if area == null:
		return turns
	for at: Vector2 in bends(a, b, boxes, area.holds):
		turns.append(Vector3(at.x, lerpf(start.y, goal.y, a.distance_to(at) / maxf(a.distance_to(at) + at.distance_to(b), 0.001)), at.y))
	return turns

static func boxes_of(window: MapWindow, rooms: Array[String]) -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	for id: String in rooms:
		for part: AABB in StandClear.models(window.view_of(id)):
			var box := Rect2(part.position.x, part.position.z, part.size.x, part.size.z)
			if not boxes.any(func(other: Rect2) -> bool: return other.is_equal_approx(box)):
				boxes.append(box)
	return boxes

static func area_of(window: MapWindow, from: String, to: String, start: Vector2, goal: Vector2) -> Area:
	var layout: MapLayout = window.catalogue.layout
	var chain: Array[String] = [from]
	if to != from:
		chain.append(to)
	var area := Area.new()
	for id: String in chain:
		area.rooms.append(window.placement(id).affine_inverse())
	if not area.holds(start):
		var cell := Vector2(start.x / Grid.SIZE + window.origin.x, window.origin.y - start.y / Grid.SIZE)
		var behind: String = RectIndex.pick_room(layout, cell, layout.frame_of(from), layout.storey_of(from))
		if behind.is_empty():
			return null
		chain.push_front(behind)
		area.rooms.append(window.placement(behind).affine_inverse())
	for k: int in range(1, chain.size()):
		var side: int = RectIndex.side_toward(layout, chain[k - 1], chain[k])
		if side < 0:
			return null
		if walled(window.view_of(chain[k - 1]), side) or walled(window.view_of(chain[k]), (side + 2) % 4):
			area.gates.append(gate_of(window.placement(chain[k - 1]), side, start, goal))
	return area

static func walled(view: MapRoomView, side: int) -> bool:
	return view == null or side >= view.open_sides.size() or RoomSides.walled(view, side, view.open_sides[side], view.doors.has(Grid.SIDES[side]))

static func gate_of(room: Transform3D, side: int, start: Vector2, goal: Vector2) -> Gate:
	var normal: Vector3 = RectIndex.side_normal(side)
	var edge: Vector3 = room * (normal * Grid.SIZE * 0.5)
	var out: Vector3 = RectIndex.flat(room.basis * normal)
	var gate := Gate.new()
	gate.out = Vector2(out.x, out.z)
	var run: float = (goal - start).dot(gate.out)
	var share: float = clampf((Vector2(edge.x, edge.z) - start).dot(gate.out) / run, 0.0, 1.0) if absf(run) > 0.001 else 0.0
	var met: Vector2 = start.lerp(goal, share)
	gate.middle = met + gate.out * (Vector2(edge.x, edge.z) - met).dot(gate.out)
	return gate

static func bends(from: Vector2, to: Vector2, boxes: Array[Rect2], open: Callable) -> PackedVector2Array:
	var straight := PackedVector2Array()
	if not blocked(from, to, boxes) or (held(from, boxes) and held(to, boxes)):
		return straight
	var corners := PackedVector2Array()
	for box: Rect2 in boxes:
		var wide: Rect2 = box.grow(CLEAR)
		for corner: Vector2 in [wide.position, Vector2(wide.end.x, wide.position.y), wide.end, Vector2(wide.position.x, wide.end.y)]:
			if not held(corner, boxes) and open.call(corner):
				corners.append(corner)
	var leaves: Vector2 = way_out(from, boxes, corners, open)
	var arrives: Vector2 = way_out(to, boxes, corners, open)
	if not leaves.is_finite() or not arrives.is_finite():
		return straight
	var route: PackedVector2Array = shortest(leaves, arrives, corners, boxes, open)
	if not route.is_empty() and leaves == from:
		route.remove_at(0)
	if not route.is_empty() and arrives == to:
		route.remove_at(route.size() - 1)
	return route

static func way_out(at: Vector2, boxes: Array[Rect2], corners: PackedVector2Array, open: Callable) -> Vector2:
	if not held(at, boxes):
		return at
	var spots := PackedVector2Array(corners)
	for box: Rect2 in boxes:
		var wide: Rect2 = box.grow(CLEAR)
		var near: Vector2 = at.clamp(wide.position, wide.end)
		spots.append_array([Vector2(wide.position.x, near.y), Vector2(wide.end.x, near.y), Vector2(near.x, wide.position.y), Vector2(near.x, wide.end.y)])
	var best := Vector2.INF
	for spot: Vector2 in spots:
		if at.distance_squared_to(spot) < at.distance_squared_to(best) and not held(spot, boxes) and stays_open(at, spot, open):
			best = spot
	return best

static func shortest(from: Vector2, to: Vector2, corners: PackedVector2Array, boxes: Array[Rect2], open: Callable) -> PackedVector2Array:
	var nodes := PackedVector2Array([from])
	nodes.append_array(corners)
	nodes.append(to)
	var last: int = nodes.size() - 1
	var cost: Array[float] = []
	var before: Array[int] = []
	var done: Array[bool] = []
	for k: int in range(nodes.size()):
		cost.append(0.0 if k == 0 else INF)
		before.append(-1)
		done.append(false)
	while not done[last]:
		var at: int = -1
		for k: int in range(nodes.size()):
			if not done[k] and is_finite(cost[k]) and (at < 0 or cost[k] < cost[at]):
				at = k
		if at < 0:
			return PackedVector2Array()
		done[at] = true
		for k: int in range(nodes.size()):
			var reach: float = cost[at] + nodes[at].distance_to(nodes[k])
			if not done[k] and reach < cost[k] and not blocked(nodes[at], nodes[k], boxes) and stays_open(nodes[at], nodes[k], open):
				cost[k] = reach
				before[k] = at
	var route := PackedVector2Array()
	var step: int = last
	while step >= 0:
		route.append(nodes[step])
		step = before[step]
	route.reverse()
	return route

static func stays_open(from: Vector2, to: Vector2, open: Callable) -> bool:
	var looks: int = maxi(1, ceili(from.distance_to(to) / LOOK))
	for k: int in range(looks + 1):
		if not open.call(from.lerp(to, float(k) / looks)):
			return false
	return true

static func held(at: Vector2, boxes: Array[Rect2]) -> bool:
	for box: Rect2 in boxes:
		if box.grow(TOUCH).has_point(at):
			return true
	return false

static func blocked(from: Vector2, to: Vector2, boxes: Array[Rect2]) -> bool:
	for box: Rect2 in boxes:
		if cuts(from, to, box.grow(TOUCH)):
			return true
	return false

static func cuts(from: Vector2, to: Vector2, box: Rect2) -> bool:
	var low: float = 0.0
	var high: float = 1.0
	for axis: int in range(2):
		var run: float = to[axis] - from[axis]
		if is_zero_approx(run):
			if from[axis] <= box.position[axis] or from[axis] >= box.end[axis]:
				return false
			continue
		var enter: float = (box.position[axis] - from[axis]) / run
		var leave: float = (box.end[axis] - from[axis]) / run
		low = maxf(low, minf(enter, leave))
		high = minf(high, maxf(enter, leave))
	return high - low > 0.0001

static func bend_path(window: MapWindow, walk: Dictionary, from: String, to: String, start: Vector3, step: float) -> void:
	var boxes: Array[Rect2] = boxes_of(window, [from, to])
	if boxes.is_empty():
		return
	var points: PackedVector3Array = walk["points"]
	var rooms: Array[String] = walk["rooms"]
	var entry: int = walk["entry"]
	var line := PackedVector3Array([start])
	line.append_array(points)
	var home: Transform3D = window.placement(from).affine_inverse()
	var k: int = 0
	while k < line.size() - 1:
		var at := Vector2(line[k].x, line[k].z)
		if not blocked(at, Vector2(line[k + 1].x, line[k + 1].z), boxes):
			k += 1
			continue
		var after: int = k + 1
		while after < line.size() - 1 and held(Vector2(line[after].x, line[after].z), boxes):
			after += 1
		var turns: PackedVector3Array = between(window, from, to, line[k], line[after])
		if turns.is_empty():
			k = after
			continue
		var round_points := PackedVector3Array()
		var round_rooms: Array[String] = []
		var own: int = 0
		var previous: Vector3 = line[k]
		turns.append(line[after])
		for turn: Vector3 in turns:
			var steps: int = maxi(1, ceili(previous.distance_to(turn) / step))
			for n: int in range(1, steps + 1):
				var point: Vector3 = previous.lerp(turn, float(n) / steps)
				var local: Vector3 = home * point
				var at_home: bool = absf(local.x) <= HALF and absf(local.z) <= HALF
				round_points.append(point)
				round_rooms.append(from if at_home else to)
				own += 1 if at_home else 0
			previous = turn
		round_points.remove_at(round_points.size() - 1)
		round_rooms.pop_back()
		if entry >= after - 1:
			entry += round_points.size() - (after - 1 - k)
		elif entry >= k:
			entry = k + maxi(own - 1, 0)
		var joined: PackedVector3Array = line.slice(0, k + 1)
		joined.append_array(round_points)
		joined.append_array(line.slice(after))
		var joined_rooms: Array[String] = rooms.slice(0, k)
		joined_rooms.append_array(round_rooms)
		joined_rooms.append_array(rooms.slice(after - 1))
		line = joined
		rooms = joined_rooms
		k += round_points.size() + 1
	walk["points"] = line.slice(1)
	walk["rooms"] = rooms
	walk["entry"] = entry
