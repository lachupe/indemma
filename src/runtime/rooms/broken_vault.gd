extends RefCounted

const HALF: String = "half"
const HOLED: String = "holed"

const COURSES: int = 24
const ROWS: int = COURSES * 2
const STONE := Vector2(0.4, 0.7)
const BOW: float = 3.2
const WANDER: float = 0.7
const SPRINGING: int = 3
const RISE: float = 0.7
const RAGGED: float = 0.22
const TOOTH := Vector2(0.4, 0.65)
const TOOTH_SHARE: float = 0.35
const TWO_DEEP: float = 0.45
const STUMP := Vector2(1.1, 1.7)
const PULLED: float = 0.15
const HEAP_OUT: float = 3.8
const HEAPS: Array[Vector2] = [Vector2(5.0, 2.8), Vector2(2.8, 5.2), Vector2(5.0, -2.8), Vector2(2.8, -5.2),
	Vector2(-5.0, 2.8), Vector2(-2.8, 5.2), Vector2(-5.0, -2.8), Vector2(-2.8, -5.2)]

static func marks(variant: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = variant * 3571 + 17
	var width: float = Grid.SIZE / COURSES
	var result := PackedFloat32Array()
	for course: int in range(COURSES):
		var from: float = -Grid.SIZE / 2.0 + width * course
		result.append(from)
		result.append(from + width * rng.randf_range(0.38, 0.62))
	result.append(Grid.SIZE / 2.0)
	return result

static func piece(z0: float, z1: float, left: Vector2, right: Vector2) -> PackedVector2Array:
	return [Vector2(left.x, z0), Vector2(right.x, z0), Vector2(right.y, z1), Vector2(left.y, z1)]

static func left_of(shape: PackedVector2Array) -> Vector2:
	return Vector2(shape[0].x, shape[3].x)

static func right_of(shape: PackedVector2Array) -> Vector2:
	return Vector2(shape[1].x, shape[2].x)

static func bounds(shape: PackedVector2Array) -> Rect2:
	var from: float = minf(shape[0].x, shape[3].x)
	return Rect2(from, shape[0].y, maxf(shape[1].x, shape[2].x) - from, shape[3].y - shape[0].y)

static func gaps(roof: String, variant: int, holes: Array[Vector3]) -> Array[PackedVector2Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = variant * 911 + 5
	return half_gone(variant, rng) if roof == HALF else holed(variant, holes, rng)

static func half_gone(variant: int, rng: RandomNumberGenerator) -> Array[PackedVector2Array]:
	var at: PackedFloat32Array = marks(variant)
	var half: float = Grid.SIZE / 2.0
	var width: float = Grid.SIZE / COURSES
	var line := PackedFloat32Array()
	for z: float in at:
		var springing: float = maxf(SPRINGING - minf(z + half, half - z) / width, 0.0)
		line.append(BOW / 2.0 - BOW * cos(PI * z / Grid.SIZE) + WANDER * sin(z * 1.3 + variant * 2.0) + RISE * springing +
			rng.randf_range(-RAGGED, RAGGED))
	var result: Array[PackedVector2Array] = []
	var toothed: bool = false
	for row: int in range(ROWS):
		var tooth: float = 0.0 if toothed else tooth_of(rng)
		toothed = tooth != 0.0
		var edge := Vector2(clampf(line[row] + tooth, -half, half), clampf(line[row + 1] + tooth, -half, half))
		var whole := Vector2(half, half)
		var gone: PackedVector2Array = piece(at[row], at[row + 1], edge, whole) if variant == 0 \
				else piece(at[row], at[row + 1], -whole, -edge)
		if bounds(gone).size.x > 0.01:
			result.append(gone)
	return result

static func tooth_of(rng: RandomNumberGenerator) -> float:
	if rng.randf() >= TOOTH_SHARE:
		return 0.0
	return rng.randf_range(TOOTH.x, TOOTH.y) * (-1.0 if rng.randf() < 0.5 else 1.0)

static func holed(variant: int, holes: Array[Vector3], rng: RandomNumberGenerator) -> Array[PackedVector2Array]:
	var at: PackedFloat32Array = marks(variant)
	var half: float = Grid.SIZE / 2.0
	var rows: Array[Array] = []
	for row: int in range(ROWS):
		rows.append([])
	for hole: Vector3 in holes:
		var lefts := PackedFloat32Array()
		var rights := PackedFloat32Array()
		for z: float in at:
			var reach: float = sqrt(maxf(hole.z * hole.z - (z - hole.y) * (z - hole.y), 0.0))
			var left: float = hole.x - reach + rng.randf_range(-RAGGED, RAGGED)
			lefts.append(left)
			rights.append(maxf(hole.x + reach + rng.randf_range(-RAGGED, RAGGED), left + 0.1))
		for row: int in range(ROWS):
			if absf((at[row] + at[row + 1]) / 2.0 - hole.y) >= hole.z:
				continue
			var out: float = maxf(tooth_of(rng), 0.0)
			var back: float = maxf(tooth_of(rng), 0.0)
			rows[row].append(piece(at[row], at[row + 1],
				Vector2(clampf(lefts[row] - out, -half, half), clampf(lefts[row + 1] - out, -half, half)),
				Vector2(clampf(rights[row] + back, -half, half), clampf(rights[row + 1] + back, -half, half))))
	var result: Array[PackedVector2Array] = []
	for row: int in range(ROWS):
		var last: int = -1
		for gone: PackedVector2Array in from_left(rows[row]):
			if last >= 0 and (gone[0].x <= result[last][1].x or gone[3].x <= result[last][2].x):
				result[last] = piece(gone[0].y, gone[3].y, left_of(result[last]).min(left_of(gone)),
					right_of(result[last]).max(right_of(gone)))
			else:
				result.append(gone)
				last = result.size() - 1
	return result

static func from_left(shapes: Array) -> Array:
	var sorted: Array = shapes.duplicate()
	sorted.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool: return a[0].x + a[3].x < b[0].x + b[3].x)
	return sorted

static func by_row(variant: int, shapes: Array[PackedVector2Array]) -> Array[Array]:
	var at: PackedFloat32Array = marks(variant)
	var rows: Array[Array] = []
	for row: int in range(ROWS):
		rows.append([])
	for shape: PackedVector2Array in shapes:
		rows[clampi(at.bsearch((shape[0].y + shape[3].y) / 2.0) - 1, 0, ROWS - 1)].append(shape)
	for row: int in range(ROWS):
		rows[row] = from_left(rows[row])
	return rows

static func band(variant: int, gone: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = variant * 1297 + 3
	var half: float = Grid.SIZE / 2.0
	var stones: Array[PackedVector2Array] = []
	for row: Array in by_row(variant, gone):
		var taken := Vector2(-half, -half)
		for i: int in range(row.size()):
			var gap: PackedVector2Array = row[i]
			for side: int in range(2):
				var from: Vector2 = left_of(gap) if side == 0 else right_of(gap)
				var away: float = -1.0 if side == 0 else 1.0
				var lowest: Vector2 = taken if side == 0 else right_of(gap)
				var highest := Vector2(half, half)
				if side == 0:
					highest = from
				elif i + 1 < row.size():
					highest = left_of(row[i + 1])
				for stone: int in range(2 if rng.randf() < TWO_DEEP else 1):
					var to: Vector2 = from + Vector2.ONE * away * rng.randf_range(STONE.x, STONE.y)
					to = to.max(lowest).min(highest)
					var shape: PackedVector2Array = piece(gap[0].y, gap[3].y, from.min(to), from.max(to))
					if absf(to.x - from.x) + absf(to.y - from.y) > 0.1:
						stones.append(shape)
						if side == 1:
							taken = to
					from = to
			taken = taken.max(right_of(gap))
	return stones

static func standing(gone: Array[PackedVector2Array], point: Vector2, margin: float = 0.0) -> bool:
	for gap: PackedVector2Array in gone:
		if point.y < gap[0].y - margin or point.y > gap[3].y + margin:
			continue
		var share: float = clampf((point.y - gap[0].y) / (gap[3].y - gap[0].y), 0.0, 1.0)
		if point.x >= lerpf(gap[0].x, gap[3].x, share) - margin and point.x <= lerpf(gap[1].x, gap[2].x, share) + margin:
			return false
	return true

static func held_runs(gone: Array[PackedVector2Array], from: Vector2, to: Vector2, beside: Vector2) -> Array[Vector2]:
	var axis: int = 0 if is_equal_approx(from.y, to.y) else 1
	var length: float = from.distance_to(to)
	var swept: Rect2 = Rect2(from - beside, to - from + beside * 2.0).abs().grow(0.001)
	var ends := Vector2(length, length)
	for shape: PackedVector2Array in gone:
		var gap: Rect2 = bounds(shape)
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

static func fallen_spots(roof: String, gone: Array[PackedVector2Array], holes: Array[Vector3], way_up: Rect2) -> Array[Vector2]:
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
