class_name GroundLedges
extends RefCounted


const LEDGE_LANE_GRADE: float = 0.5
const LEDGE_LANE_LONG: float = 8.0
const LEDGE_OFF: float = 0.75
const LEDGE_FACE_OFF: float = 2.3
const LEDGE_STEP: float = 0.4
const LEDGE_OVER: float = 0.12
const LEDGE_INTO: float = 1.2

static func ledge_course(layout: MapLayout, way: Dictionary) -> PackedVector3Array:
	var section: PackedVector3Array = way["profile"]
	var faces: Array = way.get("faces", [])
	var course := PackedVector3Array()
	if faces.is_empty() or section.size() < 2:
		return course
	var face: Array = way["face"]
	var first: int = int(face[0])
	var last: int = int(face[1])
	var foot: Vector3 = section[first] if section[first].y <= section[last].y else section[last]
	var top: Vector3 = section[last] if foot == section[first] else section[first]
	var level := Vector2(top.x - foot.x, top.z - foot.z)
	if level.length() < 0.01:
		level = Vector2(section[section.size() - 1].x - section[0].x, section[section.size() - 1].z - section[0].z)
	var up_line: Vector2 = level.normalized() if level.length() > 0.001 else Vector2(1.0, 0.0)
	var aside := Vector2(-up_line.y, up_line.x)
	var out: Vector2 = -up_line
	if absi(("%s|%s" % [section[0], section[section.size() - 1]]).hash()) % 2 == 1:
		aside = -aside
	var rise: float = top.y - foot.y
	var lanes: int = clampi(int(ceilf(rise / (LEDGE_LANE_LONG * LEDGE_LANE_GRADE))), 1, 8)
	var lane_rise: float = rise / lanes
	var half: float = lane_rise / LEDGE_LANE_GRADE * 0.5
	var ground: GroundHeight = layout.ground if layout != null else null
	var land: bool = bool(way.get("land", false)) and ground != null and ground.has_land()
	if land:
		return zigzag(func(x: float, z: float) -> float: return ground.at(x, z), foot, top, up_line, aside)
	var span: float = level.length()
	var shelf := func(h: float, across: float) -> Vector3:
		var from := Vector2(foot.x, foot.z) + aside * across
		var along: float = span
		var steps: int = maxi(int(ceilf(span / 0.25)), 1)
		var below: float = foot.y
		for k: int in range(steps + 1):
			var u: float = span * k / steps
			var p: Vector2 = from + up_line * u
			var height: float = ground.at(p.x, p.y) if land else lerpf(foot.y, top.y, clampf(u / maxf(span, 0.01), 0.0, 1.0))
			if height >= h:
				var t: float = 0.0 if k == 0 or height - below < 0.001 else clampf((h - below) / (height - below), 0.0, 1.0)
				along = span * (k - 1 + t) / steps if k > 0 else 0.0
				break
			below = height
		along = clampf(along - LEDGE_OFF, -LEDGE_FACE_OFF, span)
		var at: Vector2 = from + up_line * along
		if not land:
			return Vector3(at.x, h, at.y)
		var inner: Vector2 = at - out * LEDGE_INTO
		var y: float = minf(ground.at(at.x, at.y) + LEDGE_OVER, ground.at(inner.x, inner.y) + 0.03)
		return Vector3(at.x, y, at.y)
	course.append(foot)
	var side: float = 1.0
	course.append(shelf.call(foot.y, half * side))
	for lane: int in range(lanes):
		var low: float = foot.y + lane_rise * lane
		var pieces: int = maxi(int(ceilf(half * 2.0 / LEDGE_STEP)), 2)
		for k: int in range(1, pieces + 1):
			var t: float = float(k) / pieces
			course.append(shelf.call(low + lane_rise * t, lerpf(half * side, -half * side, t)))
		side = -side
	course.append(top)
	return course

const LEDGE_STRETCH_MOST: float = 0.8

static func ledge_whole(course: PackedVector3Array) -> bool:
	for k: int in range(1, course.size() - 2):
		var a: Vector3 = course[k]
		var b: Vector3 = course[k + 1]
		if absf(b.y - a.y) > LEDGE_STRETCH_MOST * maxf(sqrt((b.x - a.x) * (b.x - a.x) + (b.z - a.z) * (b.z - a.z)), 0.05):
			return false
	return course.size() >= 4

static func seated_whole(course: PackedVector3Array) -> bool:
	if not ledge_whole(course):
		return false
	for k: int in [0, course.size() - 2]:
		var a: Vector3 = course[k]
		var b: Vector3 = course[k + 1]
		if absf(b.y - a.y) > LEDGE_STRETCH_MOST * maxf(Vector2(b.x - a.x, b.z - a.z).length(), 0.05):
			return false
	return true

static func seated(course: PackedVector3Array, height_at: Callable) -> PackedVector3Array:
	var out: PackedVector3Array = course.duplicate()
	for i: int in range(out.size()):
		out[i].y = float(height_at.call(out[i].x, out[i].z)) + (0.0 if i == 0 or i == out.size() - 1 else LEDGE_OVER)
	return out

const LEDGE_BAND_MOST: float = 6.0
const LEDGE_BAND_STEP: float = 0.5
const LEDGE_BAND_LEAST: float = 1.0
const LEDGE_BAND_MARGIN: float = 0.3
const LEDGE_LANES_MOST: int = 8
const LEDGE_SHELF_IN: float = 0.5
const LEDGE_HOLD: float = 0.15
const LEDGE_END_IN: float = 0.3
const LEDGE_BACK: float = 6.0

static func zigzag(height_at: Callable, foot: Vector3, top: Vector3, up_line: Vector2, aside: Vector2) -> PackedVector3Array:
	var course := PackedVector3Array()
	var rise: float = top.y - foot.y
	var span: float = Vector2(top.x - foot.x, top.z - foot.z).length()
	if rise <= 0.0 or span < 0.01:
		return course
	var band: Vector2 = ledge_band(height_at, foot, top, up_line, aside, span)
	var half: float = (band.y - band.x) * 0.5 - LEDGE_BAND_MARGIN
	if half < LEDGE_BAND_LEAST:
		return course
	var centre: float = (band.x + band.y) * 0.5
	var lane_long: float = minf(half * 2.0, LEDGE_LANE_LONG)
	var lanes: int = int(ceilf(rise / (lane_long * LEDGE_LANE_GRADE) - 0.0001))
	if lanes > LEDGE_LANES_MOST:
		return course
	lanes = maxi(lanes, 1)
	var lane_rise: float = rise / lanes
	var half_lane: float = lane_rise / LEDGE_LANE_GRADE * 0.5
	var pieces: int = maxi(int(ceilf(half_lane * 2.0 / LEDGE_STEP)), 2)
	course.append(foot)
	var side: float = 1.0
	var first: Vector3 = tread(height_at, foot, top, up_line, aside, span, centre + half_lane, foot.y)
	if is_nan(first.y):
		return PackedVector3Array()
	course.append(first)
	for lane: int in range(lanes):
		var low: float = foot.y + lane_rise * lane
		for k: int in range(1, pieces + 1):
			var t: float = float(k) / pieces
			var p: Vector3 = tread(height_at, foot, top, up_line, aside, span, centre + lerpf(half_lane * side, -half_lane * side, t), low + lane_rise * t)
			if is_nan(p.y):
				return PackedVector3Array()
			course.append(p)
		side = -side
	course.append(top)
	return course

static func tread(height_at: Callable, foot: Vector3, top: Vector3, up_line: Vector2, aside: Vector2, span: float, across: float, h: float) -> Vector3:
	var found: float = clampf(h, foot.y + LEDGE_END_IN, top.y - LEDGE_END_IN)
	var along: float = shelf_along(height_at, foot, up_line, aside, span, across, found)
	if is_nan(along):
		return Vector3(0.0, NAN, 0.0)
	var from := Vector2(foot.x, foot.z) + aside * across
	var u: float = along + LEDGE_SHELF_IN
	while u <= along + LEDGE_FACE_OFF:
		var at: Vector2 = from + up_line * u
		if float(height_at.call(at.x, at.y)) >= found - LEDGE_HOLD:
			return Vector3(at.x, h, at.y)
		u += 0.25
	return Vector3(0.0, NAN, 0.0)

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

static func ledge_band(height_at: Callable, foot: Vector3, top: Vector3, up_line: Vector2, aside: Vector2, span: float) -> Vector2:
	var heights: Array[float] = [foot.y + LEDGE_END_IN, (foot.y + top.y) * 0.5, top.y - LEDGE_END_IN]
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
