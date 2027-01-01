class_name GroundLedges
extends RefCounted


const LEDGE_LANE_LONG: float = 8.0
const LEDGE_OFF: float = 0.75
const LEDGE_STEP: float = 0.4
const LEDGE_LANES_MORE: int = 2
const LEDGE_SHELF_OUT: float = 1.25
const LEDGE_BESIDE: float = 1.25
const LEDGE_ON_LAND: float = 0.01
const LEDGE_NEAR: float = 0.0001
const LEDGE_FACE_STEP: float = 0.25
const LEDGE_LEVEL_ROUNDS: int = 4

static func frame_of(way: Dictionary) -> Dictionary:
	var section: PackedVector3Array = way["profile"]
	var first: int = int(way["face"][0])
	var last: int = int(way["face"][1])
	var foot: Vector3 = section[first] if section[first].y <= section[last].y else section[last]
	var top: Vector3 = section[last] if foot == section[first] else section[first]
	var level := Vector2(top.x - foot.x, top.z - foot.z)
	if level.length() < 0.01:
		level = Vector2(section[section.size() - 1].x - section[0].x, section[section.size() - 1].z - section[0].z)
	var up_line: Vector2 = level.normalized() if level.length() > 0.001 else Vector2(1.0, 0.0)
	var aside := Vector2(-up_line.y, up_line.x)
	if absi(("%s|%s" % [section[0], section[section.size() - 1]]).hash()) % 2 == 1:
		aside = -aside
	var before: PackedVector3Array = section.slice(0, first + 1)
	var after: PackedVector3Array = section.slice(last)
	after.reverse()
	var rising: bool = foot == section[first]
	return {"foot": foot, "top": top, "up_line": up_line, "aside": aside, "below": before if rising else after, "above": after if rising else before}

static func planned(height_at: Callable, way: Dictionary) -> Dictionary:
	if (way.get("faces", []) as Array).is_empty() or (way["profile"] as PackedVector3Array).size() < 2:
		return {}
	var frame: Dictionary = frame_of(way)
	var up_line: Vector2 = frame["up_line"]
	var foot: Vector3 = frame["foot"]
	var top: Vector3 = frame["top"]
	var tall: bool = top.y - foot.y > WayShape.ladder_most()
	for tilted: bool in ([false, true] if tall else [false]):
		for start: Array in starts(height_at, foot, top, up_line, frame["aside"], tilted):
			var course: PackedVector3Array = lanes_up(height_at, foot, top, up_line, start[0], start[1], start[2], tilted)
			if not ledge_whole(course) or not even(course) or not against_face(height_at, course):
				continue
			var foot_leg: PackedVector3Array = leg_of(height_at, course, frame["below"], up_line, -1.0)
			var top_leg: PackedVector3Array = leg_of(height_at, course, frame["above"], up_line, 1.0)
			if not foot_leg.is_empty() and not top_leg.is_empty():
				return {"course": course, "legs": [foot_leg, top_leg]}
	return {}

const LEDGE_STRETCH_MOST: float = 0.8

static func ledge_whole(course: PackedVector3Array) -> bool:
	for k: int in range(1, course.size() - 2):
		var a: Vector3 = course[k]
		var b: Vector3 = course[k + 1]
		if absf(b.y - a.y) > LEDGE_STRETCH_MOST * maxf(apart(a, b), 0.05):
			return false
	return course.size() >= 4

const LEDGE_JUT_MOST: float = 3.0

static func even(course: PackedVector3Array) -> bool:
	for k: int in range(1, course.size() - 2):
		if apart(course[k], course[k + 1]) > LEDGE_JUT_MOST:
			return false
	return true

const LEDGE_BEHIND: Array[float] = [0.75, 1.2, 1.55, 1.9]
const LEDGE_BURIED_MOST: float = 0.45
const LEDGE_HANGING_MOST: float = 0.35
const LEDGE_BACK_TOP: float = 0.9

static func walked_shelf(course: PackedVector3Array) -> Array:
	var outs: PackedFloat64Array = LedgeShelf.outs(course)
	if outs.is_empty():
		return []
	var points: Array = [[course[1], outs[0]]]
	for i: int in range(2, course.size() - 1):
		var count: int = maxi(int(ceilf(apart(course[i - 1], course[i]) / GroundWays.SAMPLE - LEDGE_NEAR)), 1)
		for k: int in range(1, count):
			points.append([course[i - 1].lerp(course[i], float(k) / count), lerpf(outs[i - 2], outs[i - 1], float(k) / count)])
		points.append([course[i], outs[i - 1]])
	return points

static func contact(height_at: Callable, course: PackedVector3Array) -> Vector2:
	var foot: Vector3 = course[0]
	var top: Vector3 = course[course.size() - 1]
	var up_line: Vector2 = Vector2(top.x - foot.x, top.z - foot.z).normalized()
	var buried: float = -INF
	var hanging: float = -INF
	for walked: Array in walked_shelf(course):
		var p: Vector3 = walked[0]
		buried = maxf(buried, float(height_at.call(p.x, p.z)) - p.y)
		var held: float = -INF
		var last: float = -INF
		for u: float in LEDGE_BEHIND:
			var at: Vector2 = Vector2(p.x, p.z) + up_line * (u + float(walked[1]))
			last = float(height_at.call(at.x, at.y))
			held = maxf(held, last)
		hanging = maxf(hanging, maxf(p.y - held, p.y - LEDGE_BACK_TOP - last))
	return Vector2(buried, hanging)

static func against_face(height_at: Callable, course: PackedVector3Array) -> bool:
	var found: Vector2 = contact(height_at, course)
	return found.x <= LEDGE_BURIED_MOST and found.y <= LEDGE_HANGING_MOST

const LEDGE_BAND_MOST: float = 6.0
const LEDGE_BAND_STEP: float = 0.5
const LEDGE_BAND_LEAST: float = 1.0
const LEDGE_BAND_MARGIN: float = 0.3
const LEDGE_LANES_MOST: int = 8
const LEDGE_END_IN: float = 0.3
const LEDGE_BACK: float = 6.0

static func starts(height_at: Callable, foot: Vector3, top: Vector3, up_line: Vector2, aside: Vector2, tilted: bool = false) -> Array:
	var found: Array = []
	var rise: float = top.y - foot.y
	var span: float = Vector2(top.x - foot.x, top.z - foot.z).length()
	if rise <= 0.0 or span < 0.01:
		return found
	var band: Vector2 = ledge_band(height_at, foot, top, up_line, aside, span, tilted)
	var half: float = (band.y - band.x) * 0.5 - LEDGE_BAND_MARGIN
	if half < LEDGE_BAND_LEAST:
		return found
	var middle: float = (band.x + band.y) * 0.5
	var least: int = maxi(int(ceilf(rise / (minf(half * 2.0, LEDGE_LANE_LONG) * LedgeShelf.LANE_GRADE) - 0.0001)), 1)
	for lanes: int in range(least, mini(least + LEDGE_LANES_MORE, LEDGE_LANES_MOST) + 1):
		var slack: float = half - rise / lanes / LedgeShelf.LANE_GRADE * 0.5
		for k: int in range(int(floorf(maxf(slack, 0.0) / LEDGE_BAND_STEP + 0.0001)) + 1):
			for moved: float in ([0.0] if k == 0 else [k * LEDGE_BAND_STEP, -k * LEDGE_BAND_STEP]):
				found.append([aside, middle + moved, lanes])
				found.append([-aside, -(middle + moved), lanes])
	return found

static func zigzag(height_at: Callable, foot: Vector3, top: Vector3, up_line: Vector2, aside: Vector2) -> PackedVector3Array:
	var found: Array = starts(height_at, foot, top, up_line, aside)
	if found.is_empty():
		return PackedVector3Array()
	return lanes_up(height_at, foot, top, up_line, found[0][0], found[0][1], found[0][2])

static func face_ends(height_at: Callable, foot: Vector3, top: Vector3, up_line: Vector2, aside: Vector2, span: float, across: float) -> PackedFloat64Array:
	var middle: float = shelf_along(height_at, foot, up_line, aside, span, across, (foot.y + top.y) * 0.5)
	var ends := PackedFloat64Array()
	if is_nan(middle):
		return ends
	var start: Vector2 = Vector2(foot.x, foot.z) + aside * across
	for way: float in [-LEDGE_FACE_STEP, LEDGE_FACE_STEP]:
		var u: float = middle + way
		var at: Vector2 = start + up_line * u
		var height: float = float(height_at.call(at.x, at.y))
		while u >= -LEDGE_BACK and u <= span + LEDGE_BACK:
			u += way
			at = start + up_line * u
			var beyond: float = float(height_at.call(at.x, at.y))
			if (beyond - height) / way <= GroundWays.FACE_GRADE:
				break
			height = beyond
		ends.append(height)
	return ends

static func lane_levels(height_at: Callable, foot: Vector3, top: Vector3, up_line: Vector2, aside: Vector2, span: float, centre: float, lanes: int) -> PackedFloat64Array:
	var low: float = foot.y
	var high: float = top.y
	var last: float = -1.0 if lanes % 2 == 1 else 1.0
	for _round: int in range(LEDGE_LEVEL_ROUNDS):
		var half_lane: float = (high - low) / lanes / LedgeShelf.LANE_GRADE * 0.5
		var first_ends: PackedFloat64Array = face_ends(height_at, foot, top, up_line, aside, span, centre + half_lane)
		var last_ends: PackedFloat64Array = face_ends(height_at, foot, top, up_line, aside, span, centre + half_lane * last)
		if first_ends.is_empty() or last_ends.is_empty() or last_ends[1] - first_ends[0] <= 0.0:
			return PackedFloat64Array()
		low = first_ends[0]
		high = last_ends[1]
	return PackedFloat64Array([low, high])

static func lanes_up(height_at: Callable, foot: Vector3, top: Vector3, up_line: Vector2, aside: Vector2, centre: float, lanes: int, tilted: bool = false) -> PackedVector3Array:
	var course := PackedVector3Array()
	var span: float = Vector2(top.x - foot.x, top.z - foot.z).length()
	var levels := PackedFloat64Array([foot.y, top.y])
	if tilted:
		levels = lane_levels(height_at, foot, top, up_line, aside, span, centre, lanes)
	if levels.is_empty():
		return course
	var lane_rise: float = (levels[1] - levels[0]) / lanes
	var half_lane: float = lane_rise / LedgeShelf.LANE_GRADE * 0.5
	var pieces: int = maxi(int(ceilf(half_lane * 2.0 / LEDGE_STEP)), 2)
	course.append(foot)
	var side: float = 1.0
	var first: Vector3 = tread(height_at, foot, top, up_line, aside, span, centre + half_lane, levels[0],
		LedgeShelf.stand_out(0, lanes, 0.0, half_lane * 2.0), tilted)
	if is_nan(first.y):
		return PackedVector3Array()
	course.append(first)
	for lane: int in range(lanes):
		var low: float = levels[0] + lane_rise * lane
		for k: int in range(1, pieces + 1):
			var t: float = float(k) / pieces
			var p: Vector3 = tread(height_at, foot, top, up_line, aside, span, centre + lerpf(half_lane * side, -half_lane * side, t), low + lane_rise * t,
				LedgeShelf.stand_out(lane, lanes, half_lane * 2.0 * t, half_lane * 2.0 * (1.0 - t)), tilted)
			if is_nan(p.y):
				return PackedVector3Array()
			course.append(p)
		side = -side
	course.append(top)
	return course

static func tread(height_at: Callable, foot: Vector3, top: Vector3, up_line: Vector2, aside: Vector2, span: float, across: float, h: float, out: float = 0.0,
		tilted: bool = false) -> Vector3:
	var ends: PackedFloat64Array = face_ends(height_at, foot, top, up_line, aside, span, across) if tilted else PackedFloat64Array([foot.y, top.y])
	if ends.is_empty():
		return Vector3(0.0, NAN, 0.0)
	var found: float = clampf(h, ends[0] + LEDGE_END_IN, ends[1] - LEDGE_END_IN)
	var along: float = shelf_along(height_at, foot, up_line, aside, span, across, found)
	if is_nan(along):
		return Vector3(0.0, NAN, 0.0)
	var at: Vector2 = Vector2(foot.x, foot.z) + aside * across + up_line * (along - LEDGE_OFF - out)
	return Vector3(at.x, h, at.y)

static func shelf_along(height_at: Callable, foot: Vector3, up_line: Vector2, aside: Vector2, span: float, across: float, h: float) -> float:
	var from := Vector2(foot.x, foot.z) + aside * across
	var u: float = -LEDGE_BACK
	var start: Vector2 = from + up_line * u
	var below: float = float(height_at.call(start.x, start.y))
	var under: bool = below < h
	while u < span + LEDGE_BACK:
		var next: float = u + 0.25
		var at: Vector2 = from + up_line * next
		var height: float = float(height_at.call(at.x, at.y))
		if under and height >= h:
			return u + 0.25 * clampf((h - below) / maxf(height - below, 0.001), 0.0, 1.0)
		under = under or height < h
		below = height
		u = next
	return NAN

static func ledge_band(height_at: Callable, foot: Vector3, top: Vector3, up_line: Vector2, aside: Vector2, span: float,
		tilted: bool = false) -> Vector2:
	var middle: float = (foot.y + top.y) * 0.5
	var heights: Array[float] = [foot.y + LEDGE_END_IN, middle, top.y - LEDGE_END_IN]
	if tilted:
		heights = [middle]
	var whole := func(across: float) -> bool:
		for h: float in heights:
			if is_nan(shelf_along(height_at, foot, up_line, aside, span, across, h)):
				return false
		return true
	if not bool(whole.call(0.0)):
		return Vector2.ZERO
	var band := Vector2.ZERO
	for way: float in [-1.0, 1.0]:
		var at: float = LEDGE_BAND_STEP
		while at <= LEDGE_BAND_MOST and bool(whole.call(at * way)):
			at += LEDGE_BAND_STEP
		if way < 0.0:
			band.x = -(at - LEDGE_BAND_STEP)
		else:
			band.y = at - LEDGE_BAND_STEP
	return band

static func apart(a: Vector3, b: Vector3) -> float:
	return Vector2(b.x - a.x, b.z - a.z).length()

static func line(a: Vector3, b: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	var count: int = int(ceilf(apart(a, b) / GroundWays.SAMPLE - LEDGE_NEAR))
	for k: int in range(1, count + 1):
		points.append(Vector3(a.x + (b.x - a.x) * k / count, 0.0, a.z + (b.z - a.z) * k / count))
	return points

static func leg_of(height_at: Callable, course: PackedVector3Array, side: PackedVector3Array, up_line: Vector2, out: float) -> PackedVector3Array:
	var end: Vector3 = course[1] if out < 0.0 else course[course.size() - 2]
	var inner: Vector3 = course[2] if out < 0.0 else course[course.size() - 3]
	var lane := Vector2(-up_line.y, up_line.x)
	if (end.x - inner.x) * lane.x + (end.z - inner.z) * lane.y <= 0.0:
		lane = -lane
	for k: int in range(side.size() - 1, -1, -1):
		var left: Vector3 = side[k]
		var clear: float = Vector2(left.x - end.x, left.z - end.z).dot(up_line) * out
		if clear < LEDGE_SHELF_OUT and k > 0:
			continue
		clear = maxf(clear, 0.0) * out
		for aside: float in [0.0, LEDGE_BESIDE]:
			var by := Vector3(end.x + lane.x * aside, 0.0, end.z + lane.y * aside)
			var turn := Vector3(by.x + up_line.x * clear, 0.0, by.z + up_line.y * clear)
			var beside: PackedVector3Array = line(left, turn)
			beside.append_array(line(turn, by))
			beside.append_array(line(by, end))
			var leg: PackedVector3Array = side.slice(0, k + 1)
			for p: Vector3 in beside:
				if apart(p, end) >= LEDGE_OFF - LEDGE_NEAR:
					leg.append(Vector3(p.x, float(height_at.call(p.x, p.z)), p.z))
			if leg_walks(height_at, course, leg, end):
				return leg
	return PackedVector3Array()

static func leg_walks(height_at: Callable, course: PackedVector3Array, leg: PackedVector3Array, end: Vector3) -> bool:
	if leg.is_empty():
		return false
	for i: int in range(1, leg.size()):
		var level: float = apart(leg[i - 1], leg[i])
		if level > GroundWays.SAMPLE + LEDGE_ON_LAND or absf(leg[i].y - leg[i - 1].y) > GroundWays.FACE_GRADE * maxf(level, 0.05):
			return false
		if absf(float(height_at.call(leg[i].x, leg[i].z)) - leg[i].y) > LEDGE_ON_LAND:
			return false
	var last: Vector3 = leg[leg.size() - 1]
	var step: float = apart(last, end)
	if step > LEDGE_OFF + GroundWays.SAMPLE + LEDGE_ON_LAND or absf(end.y - last.y) > LEDGE_STRETCH_MOST * maxf(step, 0.05):
		return false
	for t: float in [0.25, 0.5, 0.75]:
		var p: Vector3 = last.lerp(end, t)
		if float(height_at.call(p.x, p.z)) - p.y > LEDGE_BURIED_MOST:
			return false
	return LedgeShelf.clear(course, leg, end)
