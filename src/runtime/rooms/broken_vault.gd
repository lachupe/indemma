extends RefCounted

const HALF: String = "half"
const HOLED: String = "holed"

const COURSES: int = 24
const STONE := Vector2(0.45, 0.75)
const BOW: float = 3.2
const WANDER: float = 0.7
const TEETH: Array[int] = [-1, -1, 0, 1, 1]
const SPRINGING: int = 3
const STEP_MOST: float = 1.5
const RISE: float = 0.7
const RAGGED: float = 0.35
const BACK_MOST: float = 2.5
const STUMP := Vector2(1.1, 1.7)
const PULLED: float = 0.15
const HEAP_OUT: float = 3.8
const HEAPS: Array[Vector2] = [Vector2(5.0, 2.8), Vector2(2.8, 5.2), Vector2(5.0, -2.8), Vector2(2.8, -5.2),
	Vector2(-5.0, 2.8), Vector2(-2.8, 5.2), Vector2(-5.0, -2.8), Vector2(-2.8, -5.2)]

static var _joints: Dictionary[int, Array] = {}

static func joints(variant: int) -> Array[PackedFloat32Array]:
	if not _joints.has(variant):
		var rng := RandomNumberGenerator.new()
		rng.seed = variant * 3571 + 17
		var half: float = Grid.SIZE / 2.0
		var courses: Array[PackedFloat32Array] = []
		for course: int in range(COURSES):
			var line: PackedFloat32Array = [-half]
			var x: float = -half + rng.randf_range(0.0, STONE.x)
			while x < half - STONE.x:
				if x - line[line.size() - 1] > 0.2:
					line.append(x)
				x += rng.randf_range(STONE.x, STONE.y)
			line.append(half)
			courses.append(line)
		_joints[variant] = courses
	var held: Array[PackedFloat32Array] = []
	held.assign(_joints[variant])
	return held

static func nearest_joint(line: PackedFloat32Array, x: float) -> int:
	var at: int = line.bsearch(x)
	if at >= line.size():
		return line.size() - 1
	return at - 1 if at > 0 and x - line[at - 1] < line[at] - x else at

static func course_from(course: int) -> float:
	return -Grid.SIZE / 2.0 + Grid.SIZE * course / COURSES

static func gaps(roof: String, variant: int, holes: Array[Vector3]) -> Array[Rect2]:
	var rng := RandomNumberGenerator.new()
	rng.seed = variant * 911 + 5
	var courses: Array[PackedFloat32Array] = joints(variant)
	var half: float = Grid.SIZE / 2.0
	var width: float = Grid.SIZE / COURSES
	var result: Array[Rect2] = []
	var last: float = 0.0
	for course: int in range(COURSES):
		var line: PackedFloat32Array = courses[course]
		var z: float = course_from(course) + width / 2.0
		var gone: Array[Vector2i] = []
		if roof == HALF:
			var at: float = BOW / 2.0 - BOW * cos(PI * z / Grid.SIZE) + WANDER * sin(z * 1.3 + variant * 2.0)
			at += RISE * maxi(0, SPRINGING - mini(course, COURSES - 1 - course))
			var tooth: int = TEETH[rng.randi_range(0, TEETH.size() - 1)]
			var joint: int = clampi(nearest_joint(line, at if variant == 0 else -at) + tooth, 0, line.size() - 1)
			if course > 0:
				joint = nearest_joint(line, clampf(line[joint], last - STEP_MOST, last + STEP_MOST))
			last = line[joint]
			var end: int = line.size() - 1
			gone.append(Vector2i(joint, end) if variant == 0 else Vector2i(0, joint))
		else:
			for hole: Vector3 in holes:
				var off: float = absf(z - hole.y)
				if off >= hole.z and off > width / 2.0:
					continue
				var reach: float = sqrt(maxf(hole.z * hole.z - off * off, 0.0))
				var from: int = nearest_joint(line, hole.x - reach + rng.randf_range(-RAGGED, RAGGED))
				var to: int = nearest_joint(line, hole.x + reach + rng.randf_range(-RAGGED, RAGGED))
				gone.append(Vector2i(mini(from, line.size() - 2), maxi(to, mini(from, line.size() - 2) + 1)))
		gone.sort()
		var merged: Array[Vector2i] = []
		for run: Vector2i in gone:
			if not merged.is_empty() and run.x <= merged[-1].y:
				merged[-1].y = maxi(merged[-1].y, run.y)
			elif run.y > run.x:
				merged.append(run)
		for run: Vector2i in merged:
			var left: float = maxf(line[run.x], -half)
			result.append(Rect2(left, course_from(course), minf(line[run.y], half) - left, width))
	return result

static func by_course(gone: Array[Rect2]) -> Array[Array]:
	var courses: Array[Array] = []
	for course: int in range(COURSES):
		courses.append([])
	for gap: Rect2 in gone:
		var course: int = roundi((gap.position.y + Grid.SIZE / 2.0) * COURSES / Grid.SIZE)
		courses[course].append(Vector2(gap.position.x, gap.end.x))
	return courses

static func band(variant: int, gone: Array[Rect2]) -> Array[Rect2]:
	var courses: Array[PackedFloat32Array] = joints(variant)
	var runs: Array[Array] = by_course(gone)
	var half: float = Grid.SIZE / 2.0
	var width: float = Grid.SIZE / COURSES
	var stones: Array[Rect2] = []
	var taken: Dictionary[Vector2i, bool] = {}
	for course: int in range(COURSES):
		var line: PackedFloat32Array = courses[course]
		for run: Vector2 in runs[course]:
			for side: int in range(2):
				var edge: float = run[side]
				if absf(edge) > half - 0.01:
					continue
				var away: float = -1.0 if side == 0 else 1.0
				var back: float = edge + away * 0.01
				for other: int in [course - 1, course + 1]:
					if other < 0 or other >= COURSES:
						continue
					for theirs: Vector2 in runs[other]:
						var behind: float = (theirs[side] - edge) * away
						if behind > 0.0 and behind <= BACK_MOST and (theirs[side] - back) * away > 0.0:
							back = theirs[side]
				var first: int = nearest_joint(line, edge)
				var last: int = nearest_joint(line, back)
				last = clampi(last + int(away) * (1 + (course * 7 + side) % 2), 0, line.size() - 1)
				for i: int in range(mini(first, last), maxi(first, last)):
					var mid: float = (line[i] + line[i + 1]) / 2.0
					if taken.has(Vector2i(course, i)) or runs[course].any(func(own: Vector2) -> bool: return mid > own.x and mid < own.y):
						continue
					taken[Vector2i(course, i)] = true
					stones.append(Rect2(line[i], course_from(course), line[i + 1] - line[i], width))
	return stones

static func standing(gone: Array[Rect2], point: Vector2) -> bool:
	return not gone.any(func(gap: Rect2) -> bool: return gap.has_point(point))

static func held_runs(gone: Array[Rect2], from: Vector2, to: Vector2, beside: Vector2) -> Array[Vector2]:
	var axis: int = 0 if is_equal_approx(from.y, to.y) else 1
	var length: float = from.distance_to(to)
	var swept: Rect2 = Rect2(from - beside, to - from + beside * 2.0).abs().grow(0.001)
	var ends := Vector2(length, length)
	for gap: Rect2 in gone:
		if swept.intersects(gap):
			ends.x = minf(ends.x, maxf(gap.position[axis] - from[axis], 0.0))
			ends.y = minf(ends.y, maxf(to[axis] - gap.end[axis], 0.0))
	if ends.x >= length:
		return [Vector2(0.0, length)]
	var runs: Array[Vector2] = []
	for end: int in range(2):
		var stump: float = lerpf(STUMP.x, STUMP.y, fposmod(from.x * 0.37 + from.y * 0.61 + end * 0.53, 1.0))
		var reach: float = maxf(ends[end] - PULLED, stump)
		runs.append(Vector2(0.0, reach) if end == 0 else Vector2(length - reach, length))
	return runs

static func fallen_spots(roof: String, gone: Array[Rect2], holes: Array[Vector3], way_up: Rect2) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	if roof == HOLED:
		for hole: Vector3 in holes:
			var at := Vector2(hole.x, hole.y)
			if maxf(absf(at.x), absf(at.y)) < HEAP_OUT:
				at *= HEAP_OUT / maxf(maxf(absf(at.x), absf(at.y)), 0.1)
			spots.append(at)
	else:
		for at: Vector2 in HEAPS:
			if spots.size() < 4 and not standing(gone, at):
				spots.append(at)
	return spots.filter(func(at: Vector2) -> bool: return not (way_up.has_area() and way_up.grow(1.5).has_point(at)))
