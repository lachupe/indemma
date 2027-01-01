class_name FloorRoute
extends RefCounted

const ON_EDGE: float = 0.002
const BY_CORNER: float = ON_EDGE * 3.0
const SAME: float = 0.01
const AT_SIDE: float = 0.05
const HALF_ROOM: float = Grid.SIZE * 0.5
const SETTLES: int = 6

class Crossing extends RefCounted:
	var stops := PackedVector2Array()
	var gate: int = 0
	var entry: int = 0

class Floor extends RefCounted:
	var zone := PackedVector2Array()
	var gates: Array[PackedVector2Array] = []

static func holds(zone: PackedVector2Array, at: Vector2) -> bool:
	return inside(zone, at) or edge_point(zone, at).distance_to(at) <= ON_EDGE

static func inside(zone: PackedVector2Array, at: Vector2) -> bool:
	var odd: bool = false
	for k: int in zone.size():
		var a: Vector2 = zone[k - 1] - at
		var b: Vector2 = zone[k] - at
		if (a.y > 0.0) != (b.y > 0.0) and (a.x * b.y - b.x * a.y) / (b.y - a.y) > 0.0:
			odd = not odd
	return odd

static func edge_point(zone: PackedVector2Array, at: Vector2) -> Vector2:
	var best := Vector2.INF
	for k: int in zone.size():
		var on: Vector2 = Geometry2D.get_closest_point_to_segment(at, zone[k - 1], zone[k])
		if not best.is_finite() or on.distance_squared_to(at) < best.distance_squared_to(at):
			best = on
	return best

static func nearest(zone: PackedVector2Array, at: Vector2, margin: float = 0.0) -> Vector2:
	if holds(zone, at):
		return at
	var edge: Vector2 = edge_point(zone, at)
	var inward: Vector2 = (edge - at).normalized()
	for share: float in [1.0, 0.5, 0.25]:
		var inner: Vector2 = edge + inward * margin * share
		if margin > 0.0 and clear(zone, edge, inner):
			return inner
	return edge

static func clear(zone: PackedVector2Array, a: Vector2, b: Vector2) -> bool:
	var length: float = a.distance_to(b)
	if length < ON_EDGE:
		return holds(zone, a)
	var way: Vector2 = (b - a) / length
	var cuts: Array[float] = [0.0, length]
	for k: int in zone.size():
		var from: Vector2 = zone[k - 1] - a
		var to: Vector2 = zone[k] - a
		var off_from: float = way.cross(from)
		var off_to: float = way.cross(to)
		if absf(off_to) <= BY_CORNER:
			cuts.append(clampf(way.dot(to), 0.0, length))
		if off_from * off_to < 0.0:
			cuts.append(clampf(way.dot(from.lerp(to, off_from / (off_from - off_to))), 0.0, length))
	cuts.sort()
	for k: int in range(1, cuts.size()):
		if cuts[k] - cuts[k - 1] > ON_EDGE and not holds(zone, a + way * (cuts[k] + cuts[k - 1]) * 0.5):
			return false
	return true

static func corners(zone: PackedVector2Array) -> PackedVector2Array:
	var twice: float = 0.0
	for k: int in zone.size():
		twice += (zone[k - 1] - zone[0]).cross(zone[k] - zone[0])
	var found := PackedVector2Array()
	for k: int in zone.size():
		var at: Vector2 = zone[k]
		if (at - zone[k - 1]).cross(zone[(k + 1) % zone.size()] - at) * twice < 0.0:
			found.append(at)
	return found

static func between(zone: PackedVector2Array, a: Vector2, b: Vector2) -> PackedVector2Array:
	var found := PackedVector2Array()
	if clear(zone, a, b):
		return found
	var places := PackedVector2Array([b, a])
	places.append_array(corners(zone))
	var reach: Array[float] = []
	var came: Array[int] = []
	var left: Array[int] = []
	for k: int in places.size():
		reach.append(0.0 if k == 1 else INF)
		came.append(-1)
		left.append(k)
	while not left.is_empty():
		var at: int = left[0]
		for k: int in left:
			if reach[k] < reach[at]:
				at = k
		if at == 0 or reach[at] == INF:
			break
		left.erase(at)
		for k: int in left:
			var length: float = reach[at] + places[at].distance_to(places[k])
			if length < reach[k] and clear(zone, places[at], places[k]):
				reach[k] = length
				came[k] = at
	var back: int = came[0]
	while back > 1:
		found.append(places[back])
		back = came[back]
	found.reverse()
	return found

static func stops(zone: PackedVector2Array, from: Vector2, to: Vector2) -> PackedVector2Array:
	var found := PackedVector2Array()
	if zone.is_empty():
		return found
	var a: Vector2 = nearest(zone, from)
	var b: Vector2 = nearest(zone, to)
	var line := PackedVector2Array([a])
	line.append_array(between(zone, a, b))
	line.append(b)
	var last: Vector2 = from
	for point: Vector2 in line:
		if point.distance_to(last) > ON_EDGE and point.distance_to(to) > ON_EDGE:
			found.append(point)
			last = point
	return found

static func gates(zone: PackedVector2Array, side: int) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	var out := Vector2(ActiveArea.SIDE_NORMALS[side].x, ActiveArea.SIDE_NORMALS[side].z)
	for k: int in zone.size():
		var a: Vector2 = zone[k - 1]
		var b: Vector2 = zone[k]
		if minf(a.dot(out), b.dot(out)) >= HALF_ROOM - AT_SIDE and a.distance_to(b) > SAME:
			found.append(PackedVector2Array([a, b]))
	if found.is_empty():
		var middle: Vector2 = out * HALF_ROOM
		var along: Vector2 = out.orthogonal() * HALF_ROOM
		found.append(PackedVector2Array([middle - along, middle + along]))
	return found

static func cross(leaving: Floor, entering: Floor, start: Vector2, goal: Vector2, aim: Vector2 = Vector2.INF) -> Crossing:
	var widest: PackedVector2Array = leaving.gates[0]
	for gate: PackedVector2Array in leaving.gates:
		if gate[0].distance_to(gate[1]) > widest[0].distance_to(widest[1]):
			widest = gate
	var base: Vector2 = widest[0]
	var way: Vector2 = (widest[1] - base).normalized()
	var spans: Array[Vector2] = []
	var apart := Vector2.INF
	for first: PackedVector2Array in leaving.gates:
		for second: PackedVector2Array in entering.gates:
			var a: Vector2 = span(first, base, way)
			var b: Vector2 = span(second, base, way)
			var shared := Vector2(maxf(a.x, b.x), minf(a.y, b.y))
			if shared.x <= shared.y:
				spans.append(shared)
			elif not apart.is_finite() or shared.x - shared.y < absf(apart.x - apart.y):
				apart = Vector2(shared.y, shared.x) if a.y < b.x else shared
	if spans.is_empty():
		return joined(leaving, entering, start, goal, base + way * apart.x, base + way * apart.y)
	var best: Crossing = null
	var least: float = INF
	for shared: Vector2 in spans:
		var found: Crossing = through(leaving, entering, start, goal, base, way, shared, aim)
		var length: float = aim.distance_to(found.stops[found.gate]) if aim.is_finite() else walked(start, found.stops, goal)
		if length < least:
			least = length
			best = found
	return best

static func span(gate: PackedVector2Array, base: Vector2, way: Vector2) -> Vector2:
	var a: float = (gate[0] - base).dot(way)
	var b: float = (gate[1] - base).dot(way)
	return Vector2(minf(a, b), maxf(a, b))

static func through(leaving: Floor, entering: Floor, start: Vector2, goal: Vector2, base: Vector2, way: Vector2,
		shared: Vector2, aim: Vector2) -> Crossing:
	var along: float = clampf((aim - base).dot(way) if aim.is_finite() else meets(start, goal, base, way), shared.x, shared.y)
	var found: Crossing = null
	for _settle: int in SETTLES:
		var at: Vector2 = base + way * along
		found = joined(leaving, entering, start, goal, at, at)
		if aim.is_finite():
			break
		var before: Vector2 = found.stops[found.gate - 1] if found.gate > 0 else start
		var after: Vector2 = found.stops[found.gate + 1] if found.gate + 1 < found.stops.size() else goal
		var settled: float = clampf(meets(before, after, base, way), shared.x, shared.y)
		if absf(settled - along) <= SAME:
			break
		along = settled
	return found

static func meets(from: Vector2, to: Vector2, base: Vector2, way: Vector2) -> float:
	var off_from: float = way.cross(from - base)
	var off_to: float = way.cross(to - base)
	var share: float = off_from / (off_from - off_to) if off_from * off_to < 0.0 else 0.0 if absf(off_from) < absf(off_to) else 1.0
	return (from.lerp(to, share) - base).dot(way)

static func joined(leaving: Floor, entering: Floor, start: Vector2, goal: Vector2, out: Vector2, into: Vector2) -> Crossing:
	var found := Crossing.new()
	found.stops = stops(leaving.zone, start, out)
	found.gate = found.stops.size()
	found.stops.append(out)
	if into.distance_to(out) > SAME:
		found.stops.append(into)
	found.entry = found.stops.size() - 1
	found.stops.append_array(stops(entering.zone, into, goal))
	return found

static func walked(start: Vector2, points: PackedVector2Array, goal: Vector2) -> float:
	var length: float = 0.0
	var last: Vector2 = start
	for point: Vector2 in points:
		length += last.distance_to(point)
		last = point
	return length + last.distance_to(goal)
