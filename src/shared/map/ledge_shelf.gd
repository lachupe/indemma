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
const SAME: float = 0.01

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

static func room(course: PackedVector3Array) -> Array[PackedFloat64Array]:
	var rows: Array[PackedFloat64Array] = []
	if course.size() < 4:
		return rows
	var across: PackedFloat64Array = across_of(course)
	var stands: PackedFloat64Array = outs(course)
	var way: Vector2 = out_of(course)
	var off := PackedFloat64Array()
	for i: int in range(1, course.size() - 1):
		off.append(course[i].x * way.x + course[i].z * way.y)
	var first_turn: int = turns(across)[1]
	var count: int = across.size()
	var found: Array[PackedFloat64Array] = []
	for i: int in range(count):
		var height: float = course[i + 1].y
		var edge: float = FREE
		var under: float = FREE
		var over: float = FREE
		if i > first_turn and height - course[1].y >= HEAD_ROOM + THIN:
			under = height - course[1].y - HEAD_ROOM
		for k: int in range(count - 1):
			var a: float = across[k]
			var b: float = across[k + 1]
			if absf(b - a) < 0.0001 or across[i] < minf(a, b) - SAME or across[i] > maxf(a, b) + SAME:
				continue
			var t: float = clampf((across[i] - a) / (b - a), 0.0, 1.0)
			var out: float = off[k] + (off[k + 1] - off[k]) * t - off[i]
			var up: float = height - (course[k + 1].y + (course[k + 2].y - course[k + 1].y) * t)
			if absf(k + 0.5 - i) < 1.0:
				continue
			if up < 0.0:
				over = minf(over, maxf(-up - STEP_UP, 0.0))
			elif up < HEAD_ROOM + THIN:
				edge = minf(edge, maxf(out - BODY, EDGE_LEAST))
				if out - BODY < EDGE_LEAST:
					under = THIN
			else:
				under = minf(under, up - HEAD_ROOM)
		found.append(PackedFloat64Array([edge, under, over]))
	for i: int in range(count):
		var row := PackedFloat64Array([stands[i], FREE, FREE, FREE])
		for near: int in range(maxi(i - 1, 0), mini(i + 2, count)):
			for k: int in range(3):
				row[k + 1] = minf(row[k + 1], found[near][k])
		rows.append(row)
	return rows
