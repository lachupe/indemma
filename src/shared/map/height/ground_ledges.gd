class_name GroundLedges
extends RefCounted

# A ledge's planner, split from GroundWays (the size allowlist only goes down): the zigzag lanes up a face, their courses, bands and
# the stretch rule. Static and pure; GroundWays.between() asks ledge_course() for a ledge way's course.

## A ledge's lanes (the zigzag rocky ledge of R.3, deleted with the ledges in 163de5b9c and back as a piece of this one system): each
## LEDGE_LANE_GRADE up across the face, turning back at its end, as many as the face's rise asks of lanes no longer than
## LEDGE_LANE_LONG; each lane a shelf LEDGE_OFF out from the face at its own height (the land's at() read across the face where the
## land holds it), within LEDGE_FACE_OFF of it.
const LEDGE_LANE_GRADE: float = 0.5
const LEDGE_LANE_LONG: float = 8.0
const LEDGE_OFF: float = 0.75
const LEDGE_FACE_OFF: float = 2.3
const LEDGE_STEP: float = 0.4
## How far over the land under it a lane's tread stands, and how far into the face its inner edge is set (GroundWayBuilder.ledge()).
const LEDGE_OVER: float = 0.12
const LEDGE_INTO: float = 1.2

## The course a figure walks up a ledge way's face, world units, from the face's lower end to its upper ("course" of the way, for
## between()): out along the foot to the first lane's start, the lanes zigzagging up, along the top back to the way's line. The
## lanes run across the way's line, to one side and back, turned by the pair's seed. [] where the way has no face.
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
	# Off the face, level: from the top toward the foot, as the builder reads it.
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
		# On the land the lanes run where the face is (zigzag()): the old search seated each tread on the land at a point a fixed width
		# aside, off the face where it turned (12 of the trial's 45 courses jumped units in one stretch) and down its slope where it
		# did not (18 more): 15 of 45 whole (FEAT.103, the user: "Zigzag was supposed to be walkable").
		return zigzag(func(x: float, z: float) -> float: return ground.at(x, z), foot, top, up_line, aside)
	var span: float = level.length()
	# Where along the way's line, at `across` aside of it, the face stands at height `h`: the first point up the line where the ground
	# reaches it (the profile on the line itself off the land), less LEDGE_OFF toward the foot.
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
		# On the land: LEDGE_OVER over it, and never higher than the land LEDGE_INTO into the face, where the shelf's inner edge is
		# set (GroundWayBuilder.ledge_sections()), so that it never stands off the face (a ridge falling away to the side).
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

## The steepest a stretch between two lane points may rise, a unit: the one place the rule is decided. A course with a steeper stretch
## is no zigzag (the planner found no face there), so it is neither notched nor shipped and the face is a ladder's. The bake does
## not know the number: bake/steps/ledge_input.gd writes ledge_whole() for each course and the bake reads that (tests/test_bake_rules.py).
const LEDGE_STRETCH_MOST: float = 0.8

## Whether a ledge's course (the foot, the lane points, the top) is a whole zigzag: four points at least, and every stretch between two
## lane points rises no more than LEDGE_STRETCH_MOST a unit (a run under 0.05 counts as 0.05).
static func ledge_whole(course: PackedVector3Array) -> bool:
	for k: int in range(1, course.size() - 2):
		var a: Vector3 = course[k]
		var b: Vector3 = course[k + 1]
		if absf(b.y - a.y) > LEDGE_STRETCH_MOST * maxf(sqrt((b.x - a.x) * (b.x - a.x) + (b.z - a.z) * (b.z - a.z)), 0.05):
			return false
	return course.size() >= 4

## Whether a shipped course seated on the land (seated()) is a whole zigzag the figure climbs: ledge_whole(), and its two end stretches
## too -- the foot to the first lane point, the last lane point to the top -- rise no more than LEDGE_STRETCH_MOST a unit. On land whose
## face a later pass of the bake laid sheer before the lanes, every lane seats on the top, level, and the whole climb is the foot's one
## stretch (MAPEDIT.796, 15242: 4.3 up over 1.8, then 24 flat treads on the cliff's top read as stepping stones): no zigzag, a ladder's.
static func seated_whole(course: PackedVector3Array) -> bool:
	if not ledge_whole(course):
		return false
	for k: int in [0, course.size() - 2]:
		var a: Vector3 = course[k]
		var b: Vector3 = course[k + 1]
		if absf(b.y - a.y) > LEDGE_STRETCH_MOST * maxf(Vector2(b.x - a.x, b.z - a.z).length(), 0.05):
			return false
	return true

## A shipped course seated on the land `height_at` (Callable(x, z) -> height; GroundWays.between()): each lane point LEDGE_OVER over
## the land at its own point, the two ends on it. Pure. Drawn only where ledge_whole() holds for what this returns.
static func seated(course: PackedVector3Array, height_at: Callable) -> PackedVector3Array:
	var out: PackedVector3Array = course.duplicate()
	for i: int in range(out.size()):
		out[i].y = float(height_at.call(out[i].x, out[i].z)) + (0.0 if i == 0 or i == out.size() - 1 else LEDGE_OVER)
	return out

## The band a ledge's lanes may run in either side of the way's line, at most, and the step it is read at; the least half width a face
## must give the lanes; the most lanes up one face.
const LEDGE_BAND_MOST: float = 6.0
const LEDGE_BAND_STEP: float = 0.5
const LEDGE_BAND_LEAST: float = 1.0
const LEDGE_BAND_MARGIN: float = 0.3
const LEDGE_LANES_MOST: int = 8
## How far into the face past where the land reaches a tread's height the tread's line stands (solid ground for the bake's notch,
## surface_blades.notch_ledges(), which only cuts), and how far under a tread the land may lie at its point (never a tread in the air).
const LEDGE_SHELF_IN: float = 0.5
const LEDGE_HOLD: float = 0.15
## How far inside the face's two ends its land is read (zigzag(), ledge_band()): before the foot the land lies about at its height, and
## the rim about at the top's.
const LEDGE_END_IN: float = 0.3
## How far before the foot, along the way's line, the face is looked for at an offset across it: a cut face (the planes stage's, its
## line wandering off the cell line) stands that much nearer at one offset than at another.
const LEDGE_BACK: float = 6.0

## A ledge's course up the face between `foot` and `top` on the land `height_at` (Callable(x, z) -> height; world units, x east, z
## south), the way's line rising along `up_line` (level, unit) and the lanes turning first toward `aside`: where along the line at
## each offset across it the land reaches each tread's height (shelf_along()). The lanes run only within the band either side of the
## line where the face stands whole (ledge_band(): the land below the foot in front, over the top behind), as wide as it allows
## (LEDGE_LANE_LONG at most), as many as the rise asks at LEDGE_LANE_GRADE; each tread at its planned height on rising ground just
## inside the face, so every lane rises evenly and the bake's notch cuts it level. [] where no band holds a lane (a narrow face, more
## than LEDGE_LANES_MOST lanes, a tread over air): the face is a ladder's. Pure.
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

## The tread of a ledge at height `h`, `across` aside of the way's line: its line LEDGE_SHELF_IN into the face past where the land
## reaches `h` (shelf_along()), and on until the land there stands within LEDGE_HOLD of it; at `h`. NAN in y where the face has none.
static func tread(height_at: Callable, foot: Vector3, top: Vector3, up_line: Vector2, aside: Vector2, span: float, across: float, h: float) -> Vector3:
	# The face is read a little inside its two ends: the land before the foot lies about at its height, the rim about at the top's.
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

## Where along the way's line, `across` aside of it, the land first reaches `h`, read from LEDGE_BACK before the foot to as far past the
## top (a cut face wanders off the way's line by a few units), rising through it from under it: NAN where it never does (higher ground
## beside the way all along, not the face, or no face).
static func shelf_along(height_at: Callable, foot: Vector3, up_line: Vector2, aside: Vector2, span: float, across: float, h: float) -> float:
	var from := Vector2(foot.x, foot.z) + aside * across
	var u: float = -LEDGE_BACK
	var start: Vector2 = from + up_line * u
	var below: float = float(height_at.call(start.x, start.y))
	# The face is where the land rises through `h` from under it: a bump over `h` before the foot (the way's foot in a dip) is passed.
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

## The band either side of the way's line (offsets across it, in `aside`'s direction: [least, most]) where the face stands whole: at
## each offset the land reaches the foot's height a little up and the top's a little down, and halfway between (shelf_along()). Grown
## from the line by LEDGE_BAND_STEP each way while it holds, LEDGE_BAND_MOST at most; [0, 0] where the line itself has no face.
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
