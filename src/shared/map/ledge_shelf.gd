class_name LedgeShelf
extends RefCounted
const LapSpy_ledge_shelf = preload("res://tools/lap_spy.gd")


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
	LapSpy_ledge_shelf.lap("ledge_shelf:23")
	if lane >= lanes - 1:
		LapSpy_ledge_shelf.lap("ledge_shelf:24")
		return 0.0
	LapSpy_ledge_shelf.lap("ledge_shelf:25")
	var ease_over: float = minf(EASE, (gone + left) / 3.0)
	LapSpy_ledge_shelf.lap("ledge_shelf:26")
	var full: float = (HEAD_ROOM + THIN) / (2.0 * LANE_GRADE)
	LapSpy_ledge_shelf.lap("ledge_shelf:27")
	if lane > 0:
		LapSpy_ledge_shelf.lap("ledge_shelf:28")
		full = minf(full, (gone + left - ease_over) * 0.5)
	LapSpy_ledge_shelf.lap("ledge_shelf:29")
	return STAND_OUT * clampf((full + ease_over - left) / ease_over, 0.0, 1.0)

static func turns(across: PackedFloat64Array) -> PackedInt32Array:
	LapSpy_ledge_shelf.lap("ledge_shelf:32")
	var ends := PackedInt32Array([0])
	LapSpy_ledge_shelf.lap("ledge_shelf:33")
	var going: float = 0.0
	LapSpy_ledge_shelf.lap("ledge_shelf:34")
	for i: int in range(1, across.size()):
		LapSpy_ledge_shelf.lap("ledge_shelf:35")
		var step: float = across[i] - across[i - 1]
		LapSpy_ledge_shelf.lap("ledge_shelf:36")
		if going * step < 0.0:
			LapSpy_ledge_shelf.lap("ledge_shelf:37")
			ends.append(i - 1)
		LapSpy_ledge_shelf.lap("ledge_shelf:38")
		going = step
	LapSpy_ledge_shelf.lap("ledge_shelf:39")
	ends.append(across.size() - 1)
	LapSpy_ledge_shelf.lap("ledge_shelf:40")
	return ends

static func across_of(course: PackedVector3Array) -> PackedFloat64Array:
	LapSpy_ledge_shelf.lap("ledge_shelf:43")
	var out: Vector2 = out_of(course)
	LapSpy_ledge_shelf.lap("ledge_shelf:44")
	var across := PackedFloat64Array()
	LapSpy_ledge_shelf.lap("ledge_shelf:45")
	for i: int in range(1, course.size() - 1):
		LapSpy_ledge_shelf.lap("ledge_shelf:46")
		across.append(course[i].x * out.y - course[i].z * out.x)
	LapSpy_ledge_shelf.lap("ledge_shelf:47")
	return across

static func out_of(course: PackedVector3Array) -> Vector2:
	LapSpy_ledge_shelf.lap("ledge_shelf:50")
	var foot: Vector3 = course[0]
	LapSpy_ledge_shelf.lap("ledge_shelf:51")
	var top: Vector3 = course[course.size() - 1]
	LapSpy_ledge_shelf.lap("ledge_shelf:52")
	var out := Vector2(foot.x - top.x, foot.z - top.z)
	LapSpy_ledge_shelf.lap("ledge_shelf:53")
	return out.normalized() if out.length() > 0.01 else Vector2(0.0, 1.0)

static func outs(course: PackedVector3Array) -> PackedFloat64Array:
	LapSpy_ledge_shelf.lap("ledge_shelf:56")
	var found := PackedFloat64Array()
	LapSpy_ledge_shelf.lap("ledge_shelf:57")
	if course.size() < 4:
		LapSpy_ledge_shelf.lap("ledge_shelf:58")
		return found
	LapSpy_ledge_shelf.lap("ledge_shelf:59")
	var across: PackedFloat64Array = across_of(course)
	LapSpy_ledge_shelf.lap("ledge_shelf:60")
	var ends: PackedInt32Array = turns(across)
	LapSpy_ledge_shelf.lap("ledge_shelf:61")
	var lanes: int = ends.size() - 1
	LapSpy_ledge_shelf.lap("ledge_shelf:62")
	for lane: int in range(lanes):
		LapSpy_ledge_shelf.lap("ledge_shelf:63")
		var first: int = ends[lane]
		LapSpy_ledge_shelf.lap("ledge_shelf:64")
		var last: int = ends[lane + 1]
		LapSpy_ledge_shelf.lap("ledge_shelf:65")
		for i: int in range(first if lane == 0 else first + 1, last + 1):
			LapSpy_ledge_shelf.lap("ledge_shelf:66")
			found.append(stand_out(lane, lanes, absf(across[i] - across[first]), absf(across[last] - across[i])))
	LapSpy_ledge_shelf.lap("ledge_shelf:67")
	return found

static func plane_of(course: PackedVector3Array, points: PackedVector3Array) -> Array[Vector3]:
	LapSpy_ledge_shelf.lap("ledge_shelf:70")
	var out: Vector2 = out_of(course)
	LapSpy_ledge_shelf.lap("ledge_shelf:71")
	var found: Array[Vector3] = []
	LapSpy_ledge_shelf.lap("ledge_shelf:72")
	for p: Vector3 in points:
		LapSpy_ledge_shelf.lap("ledge_shelf:73")
		found.append(Vector3(p.x * out.y - p.z * out.x, p.x * out.x + p.z * out.y, p.y))
	LapSpy_ledge_shelf.lap("ledge_shelf:74")
	return found

static func walked(points: Array[Vector3]) -> Array[Vector3]:
	LapSpy_ledge_shelf.lap("ledge_shelf:77")
	var found: Array[Vector3] = points.slice(0, 1)
	LapSpy_ledge_shelf.lap("ledge_shelf:78")
	for i: int in range(1, points.size()):
		LapSpy_ledge_shelf.lap("ledge_shelf:79")
		var a: Vector3 = points[i - 1]
		LapSpy_ledge_shelf.lap("ledge_shelf:80")
		var b: Vector3 = points[i]
		LapSpy_ledge_shelf.lap("ledge_shelf:81")
		var count: int = maxi(int(ceilf(Vector2(b.x - a.x, b.y - a.y).length() / WALK_STEP - SAME)), 1)
		LapSpy_ledge_shelf.lap("ledge_shelf:82")
		for k: int in range(1, count + 1):
			LapSpy_ledge_shelf.lap("ledge_shelf:83")
			found.append(a + (b - a) * (float(k) / count))
	LapSpy_ledge_shelf.lap("ledge_shelf:84")
	return found

static func met(points: Array[Vector3], stands: PackedFloat64Array, walk: Array[Vector3]) -> Array[Array]:
	LapSpy_ledge_shelf.lap("ledge_shelf:87")
	var found: Array[Array] = []
	LapSpy_ledge_shelf.lap("ledge_shelf:88")
	for k: int in range(points.size() - 1):
		LapSpy_ledge_shelf.lap("ledge_shelf:89")
		var a: Vector3 = points[k]
		LapSpy_ledge_shelf.lap("ledge_shelf:90")
		var b: Vector3 = points[k + 1]
		LapSpy_ledge_shelf.lap("ledge_shelf:91")
		var wide: float = b.x - a.x
		LapSpy_ledge_shelf.lap("ledge_shelf:92")
		var low: float = minf(a.x, b.x) - BODY - SAME
		LapSpy_ledge_shelf.lap("ledge_shelf:93")
		var high: float = maxf(a.x, b.x) + BODY + SAME
		LapSpy_ledge_shelf.lap("ledge_shelf:94")
		var back: float = BACK + maxf(stands[k], stands[k + 1])
		LapSpy_ledge_shelf.lap("ledge_shelf:95")
		for p: Vector3 in walk:
			LapSpy_ledge_shelf.lap("ledge_shelf:96")
			if p.x < low or p.x > high:
				LapSpy_ledge_shelf.lap("ledge_shelf:97")
				continue
			LapSpy_ledge_shelf.lap("ledge_shelf:98")
			var near: float = p.y - maxf(a.y, b.y)
			LapSpy_ledge_shelf.lap("ledge_shelf:99")
			var far: float = p.y - minf(a.y, b.y)
			LapSpy_ledge_shelf.lap("ledge_shelf:100")
			if near - BODY >= WIDE or far + BODY <= -back:
				LapSpy_ledge_shelf.lap("ledge_shelf:101")
				continue
			LapSpy_ledge_shelf.lap("ledge_shelf:102")
			var ends := PackedFloat64Array()
			LapSpy_ledge_shelf.lap("ledge_shelf:103")
			for side: float in [-BODY, BODY]:
				LapSpy_ledge_shelf.lap("ledge_shelf:104")
				var t: float = clampf((p.x + side - a.x) / wide, 0.0, 1.0) if absf(wide) > 0.0001 else 0.5
				LapSpy_ledge_shelf.lap("ledge_shelf:105")
				ends.append(a.z + (b.z - a.z) * t - p.z)
			LapSpy_ledge_shelf.lap("ledge_shelf:106")
			found.append([k, minf(ends[0], ends[1]), maxf(ends[0], ends[1]), near, far, p])
	LapSpy_ledge_shelf.lap("ledge_shelf:107")
	return found

static func room(course: PackedVector3Array, legs: Array = []) -> Array[PackedFloat64Array]:
	LapSpy_ledge_shelf.lap("ledge_shelf:110")
	var found: Array[PackedFloat64Array] = []
	LapSpy_ledge_shelf.lap("ledge_shelf:111")
	if course.size() < 4:
		LapSpy_ledge_shelf.lap("ledge_shelf:112")
		return found
	LapSpy_ledge_shelf.lap("ledge_shelf:113")
	var points: Array[Vector3] = plane_of(course, course.slice(1, -1))
	LapSpy_ledge_shelf.lap("ledge_shelf:114")
	var stands: PackedFloat64Array = outs(course)
	LapSpy_ledge_shelf.lap("ledge_shelf:115")
	var route: Array[Vector3] = points.duplicate()
	LapSpy_ledge_shelf.lap("ledge_shelf:116")
	if legs.size() == 2:
		LapSpy_ledge_shelf.lap("ledge_shelf:117")
		var first: PackedVector3Array = legs[0]
		LapSpy_ledge_shelf.lap("ledge_shelf:118")
		var last: PackedVector3Array = legs[1]
		LapSpy_ledge_shelf.lap("ledge_shelf:119")
		last = last.duplicate()
		LapSpy_ledge_shelf.lap("ledge_shelf:120")
		last.reverse()
		LapSpy_ledge_shelf.lap("ledge_shelf:121")
		route = plane_of(course, first)
		LapSpy_ledge_shelf.lap("ledge_shelf:122")
		route.append_array(points)
		LapSpy_ledge_shelf.lap("ledge_shelf:123")
		route.append_array(plane_of(course, last))
	LapSpy_ledge_shelf.lap("ledge_shelf:124")
	for stand: float in stands:
		LapSpy_ledge_shelf.lap("ledge_shelf:125")
		found.append(PackedFloat64Array([stand, FREE, FREE, FREE, FREE, FREE]))
	LapSpy_ledge_shelf.lap("ledge_shelf:126")
	for meets: Array in met(points, stands, walked(route)):
		LapSpy_ledge_shelf.lap("ledge_shelf:127")
		var low: float = meets[1]
		LapSpy_ledge_shelf.lap("ledge_shelf:128")
		var high: float = meets[2]
		LapSpy_ledge_shelf.lap("ledge_shelf:129")
		var near: float = meets[3]
		LapSpy_ledge_shelf.lap("ledge_shelf:130")
		var far: float = meets[4]
		LapSpy_ledge_shelf.lap("ledge_shelf:131")
		var feet: Vector3 = meets[5]
		LapSpy_ledge_shelf.lap("ledge_shelf:132")
		for i: int in [int(meets[0]), int(meets[0]) + 1]:
			LapSpy_ledge_shelf.lap("ledge_shelf:133")
			var row: PackedFloat64Array = found[i]
			LapSpy_ledge_shelf.lap("ledge_shelf:134")
			var out: float = feet.y - points[i].y
			LapSpy_ledge_shelf.lap("ledge_shelf:135")
			var up: float = feet.z - points[i].z
			LapSpy_ledge_shelf.lap("ledge_shelf:136")
			if high > LIFT:
				LapSpy_ledge_shelf.lap("ledge_shelf:137")
				if low >= HEAD_ROOM + THIN - SAME:
					LapSpy_ledge_shelf.lap("ledge_shelf:138")
					row[2] = minf(row[2], maxf(-up - HEAD_ROOM, THIN))
				else:
					LapSpy_ledge_shelf.lap("ledge_shelf:140")
					row[1] = minf(row[1], maxf(out - BODY, EDGE_LEAST))
					LapSpy_ledge_shelf.lap("ledge_shelf:141")
					if near - BODY < EDGE_LEAST:
						LapSpy_ledge_shelf.lap("ledge_shelf:142")
						if low <= RAMP_MOST and out > SAME:
							LapSpy_ledge_shelf.lap("ledge_shelf:143")
							row[5] = minf(row[5], up + LIFT)
						else:
							LapSpy_ledge_shelf.lap("ledge_shelf:145")
							row[2] = THIN
			else:
				LapSpy_ledge_shelf.lap("ledge_shelf:147")
				if near - BODY < -EDGE_LEAST:
					LapSpy_ledge_shelf.lap("ledge_shelf:148")
					row[3] = minf(row[3], maxf(up - STEP_UP, 0.0))
				LapSpy_ledge_shelf.lap("ledge_shelf:149")
				if far + BODY > EDGE_LEAST:
					LapSpy_ledge_shelf.lap("ledge_shelf:150")
					row[4] = minf(row[4], maxf(up, 0.0))
			LapSpy_ledge_shelf.lap("ledge_shelf:151")
			found[i] = row
	LapSpy_ledge_shelf.lap("ledge_shelf:152")
	return found

static func clear(course: PackedVector3Array, leg: PackedVector3Array, end: Vector3) -> bool:
	LapSpy_ledge_shelf.lap("ledge_shelf:155")
	var steps: PackedVector3Array = leg.duplicate()
	LapSpy_ledge_shelf.lap("ledge_shelf:156")
	steps.append(end)
	LapSpy_ledge_shelf.lap("ledge_shelf:157")
	for meets: Array in met(plane_of(course, course.slice(1, -1)), outs(course), walked(plane_of(course, steps))):
		LapSpy_ledge_shelf.lap("ledge_shelf:158")
		var low: float = meets[1]
		LapSpy_ledge_shelf.lap("ledge_shelf:159")
		var high: float = meets[2]
		LapSpy_ledge_shelf.lap("ledge_shelf:160")
		var near: float = meets[3]
		LapSpy_ledge_shelf.lap("ledge_shelf:161")
		if high <= LIFT or low >= HEAD_ROOM + THIN - SAME or near - BODY >= EDGE_LEAST:
			LapSpy_ledge_shelf.lap("ledge_shelf:162")
			continue
		LapSpy_ledge_shelf.lap("ledge_shelf:163")
		var ramp: float = clampf((near - BODY) / EDGE_LEAST, 0.0, 1.0)
		LapSpy_ledge_shelf.lap("ledge_shelf:164")
		if low > RAMP_MOST or (high - LIFT) * (1.0 - ramp) > RAMP_OVER:
			LapSpy_ledge_shelf.lap("ledge_shelf:165")
			return false
	LapSpy_ledge_shelf.lap("ledge_shelf:166")
	return true
