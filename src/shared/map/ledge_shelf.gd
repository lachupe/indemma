class_name LedgeShelf
extends RefCounted


const LANE_GRADE: float = 0.5
const HEAD_ROOM: float = 2.0
const STAND_OUT: float = 1.15
const THIN: float = 0.3
const EASE: float = 1.2
const BODY: float = 0.4
const EDGE_LEAST: float = 0.5
const STEP_UP: float = 0.05
const FREE: float = 9.0
const LIFT: float = 0.22
const RAMP_MOST: float = 1.03
const RAMP_OVER: float = 0.3
const WIDE: float = 1.65
const BACK: float = 2.1
const WALK_STEP: float = 0.2
const SAME: float = 0.007

static func stand_out(lane: int, lanes: int, gone: float, left: float) -> float:
	if lane >= lanes - 1:
		return 0.0
	var ease_over: float = minf(EASE, (gone + left) / 3.0)
	var full: float = (HEAD_ROOM + THIN) / (2.0 * LANE_GRADE)
	if lane > 0:
		full = minf(full, (gone + left - ease_over) * 0.5)
	return STAND_OUT * clampf((full + ease_over - left) / ease_over, 0.0, 1.0)

static func turns(across: PackedFloat64Array) -> PackedInt32Array:
	var ends := PackedInt32Array([0])
	var going: float = 0.0
	for i: int in range(1, across.size()):
		var step: float = across[i] - across[i - 1]
		if going * step < 0.0:
			ends.append(i - 1)
		going = step
	ends.append(across.size() - 1)
	return ends

static func across_of(course: PackedVector3Array) -> PackedFloat64Array:
	var out: Vector2 = out_of(course)
	var across := PackedFloat64Array()
	for i: int in range(1, course.size() - 1):
		across.append(course[i].x * out.y - course[i].z * out.x)
	return across

static func out_of(course: PackedVector3Array) -> Vector2:
	var foot: Vector3 = course[0]
	var top: Vector3 = course[course.size() - 1]
	var out := Vector2(foot.x - top.x, foot.z - top.z)
	return out.normalized() if out.length() > 0.01 else Vector2(0.0, 1.0)

static func outs(course: PackedVector3Array) -> PackedFloat64Array:
	var found := PackedFloat64Array()
	if course.size() < 4:
		return found
	var across: PackedFloat64Array = across_of(course)
	var ends: PackedInt32Array = turns(across)
	var lanes: int = ends.size() - 1
	for lane: int in range(lanes):
		var first: int = ends[lane]
		var last: int = ends[lane + 1]
		for i: int in range(first if lane == 0 else first + 1, last + 1):
			found.append(stand_out(lane, lanes, absf(across[i] - across[first]), absf(across[last] - across[i])))
	return found

static func plane_of(course: PackedVector3Array, points: PackedVector3Array) -> Array[Vector3]:
	var out: Vector2 = out_of(course)
	var found: Array[Vector3] = []
	for p: Vector3 in points:
		found.append(Vector3(p.x * out.y - p.z * out.x, p.x * out.x + p.z * out.y, p.y))
	return found

static func walked(points: Array[Vector3]) -> Array[Vector3]:
	var found: Array[Vector3] = points.slice(0, 1)
	for i: int in range(1, points.size()):
		var a: Vector3 = points[i - 1]
		var b: Vector3 = points[i]
		var count: int = maxi(int(ceilf(Vector2(b.x - a.x, b.y - a.y).length() / WALK_STEP - SAME)), 1)
		for k: int in range(1, count + 1):
			found.append(a + (b - a) * (float(k) / count))
	return found

static func met(points: Array[Vector3], stands: PackedFloat64Array, walk: Array[Vector3]) -> Array[Array]:
	var found: Array[Array] = []
	for k: int in range(points.size() - 1):
		var a: Vector3 = points[k]
		var b: Vector3 = points[k + 1]
		var wide: float = b.x - a.x
		var low: float = minf(a.x, b.x) - BODY - SAME
		var high: float = maxf(a.x, b.x) + BODY + SAME
		var back: float = BACK + maxf(stands[k], stands[k + 1])
		for p: Vector3 in walk:
			if p.x < low or p.x > high:
				continue
			var near: float = p.y - maxf(a.y, b.y)
			var far: float = p.y - minf(a.y, b.y)
			if near - BODY >= WIDE or far + BODY <= -back:
				continue
			var ends := PackedFloat64Array()
			for side: float in [-BODY, BODY]:
				var t: float = clampf((p.x + side - a.x) / wide, 0.0, 1.0) if absf(wide) > 0.0001 else 0.5
				ends.append(a.z + (b.z - a.z) * t - p.z)
			found.append([k, minf(ends[0], ends[1]), maxf(ends[0], ends[1]), near, far, p])
	return found

static func room(course: PackedVector3Array, legs: Array = []) -> Array[PackedFloat64Array]:
	var found: Array[PackedFloat64Array] = []
	if course.size() < 4:
		return found
	var points: Array[Vector3] = plane_of(course, course.slice(1, -1))
	var stands: PackedFloat64Array = outs(course)
	var route: Array[Vector3] = points.duplicate()
	if legs.size() == 2:
		var first: PackedVector3Array = legs[0]
		var last: PackedVector3Array = legs[1]
		last = last.duplicate()
		last.reverse()
		route = plane_of(course, first)
		route.append_array(points)
		route.append_array(plane_of(course, last))
	for stand: float in stands:
		found.append(PackedFloat64Array([stand, FREE, FREE, FREE, FREE, FREE]))
	for meets: Array in met(points, stands, walked(route)):
		var low: float = meets[1]
		var high: float = meets[2]
		var near: float = meets[3]
		var far: float = meets[4]
		var feet: Vector3 = meets[5]
		for i: int in [int(meets[0]), int(meets[0]) + 1]:
			var row: PackedFloat64Array = found[i]
			var out: float = feet.y - points[i].y
			var up: float = feet.z - points[i].z
			if high > LIFT:
				if low >= HEAD_ROOM + THIN - SAME:
					row[2] = minf(row[2], maxf(-up - HEAD_ROOM, THIN))
				else:
					row[1] = minf(row[1], maxf(out - BODY, EDGE_LEAST))
					if near - BODY < EDGE_LEAST:
						if low <= RAMP_MOST and out > SAME:
							row[5] = minf(row[5], up + LIFT)
						else:
							row[2] = THIN
			else:
				if near - BODY < -EDGE_LEAST:
					row[3] = minf(row[3], maxf(up - STEP_UP, 0.0))
				if far + BODY > EDGE_LEAST:
					row[4] = minf(row[4], maxf(up, 0.0))
			found[i] = row
	return found

static func clear(course: PackedVector3Array, leg: PackedVector3Array, end: Vector3) -> bool:
	var steps: PackedVector3Array = leg.duplicate()
	steps.append(end)
	for meets: Array in met(plane_of(course, course.slice(1, -1)), outs(course), walked(plane_of(course, steps))):
		var low: float = meets[1]
		var high: float = meets[2]
		var near: float = meets[3]
		if high <= LIFT or low >= HEAD_ROOM + THIN - SAME or near - BODY >= EDGE_LEAST:
			continue
		var ramp: float = clampf((near - BODY) / EDGE_LEAST, 0.0, 1.0)
		if low > RAMP_MOST or (high - LIFT) * (1.0 - ramp) > RAMP_OVER:
			return false
	return true
