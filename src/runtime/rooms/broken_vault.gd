extends RefCounted
const LapSpy_broken_vault = preload("res://tools/lap_spy.gd")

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
const PULLED: float = 0.15
const HEAP_OUT: float = 3.8
const HEAPS: Array[Vector2] = [Vector2(5.0, 2.8), Vector2(2.8, 5.2), Vector2(5.0, -2.8), Vector2(2.8, -5.2),
	Vector2(-5.0, 2.8), Vector2(-2.8, 5.2), Vector2(-5.0, -2.8), Vector2(-2.8, -5.2)]

static func marks(variant: int) -> PackedFloat32Array:
	LapSpy_broken_vault.lap("broken_vault:23")
	var rng := RandomNumberGenerator.new()
	LapSpy_broken_vault.lap("broken_vault:24")
	rng.seed = variant * 3571 + 17
	LapSpy_broken_vault.lap("broken_vault:25")
	var width: float = Grid.SIZE / COURSES
	LapSpy_broken_vault.lap("broken_vault:26")
	var result := PackedFloat32Array()
	LapSpy_broken_vault.lap("broken_vault:27")
	for course: int in range(COURSES):
		LapSpy_broken_vault.lap("broken_vault:28")
		var from: float = -Grid.SIZE / 2.0 + width * course
		LapSpy_broken_vault.lap("broken_vault:29")
		result.append(from)
		LapSpy_broken_vault.lap("broken_vault:30")
		result.append(from + width * rng.randf_range(0.38, 0.62))
	LapSpy_broken_vault.lap("broken_vault:31")
	result.append(Grid.SIZE / 2.0)
	LapSpy_broken_vault.lap("broken_vault:32")
	return result

static func piece(z0: float, z1: float, left: Vector2, right: Vector2) -> PackedVector2Array:
	LapSpy_broken_vault.lap("broken_vault:35")
	return [Vector2(left.x, z0), Vector2(right.x, z0), Vector2(right.y, z1), Vector2(left.y, z1)]

static func left_of(shape: PackedVector2Array) -> Vector2:
	LapSpy_broken_vault.lap("broken_vault:38")
	return Vector2(shape[0].x, shape[3].x)

static func right_of(shape: PackedVector2Array) -> Vector2:
	LapSpy_broken_vault.lap("broken_vault:41")
	return Vector2(shape[1].x, shape[2].x)

static func bounds(shape: PackedVector2Array) -> Rect2:
	LapSpy_broken_vault.lap("broken_vault:44")
	var from: float = minf(shape[0].x, shape[3].x)
	LapSpy_broken_vault.lap("broken_vault:45")
	return Rect2(from, shape[0].y, maxf(shape[1].x, shape[2].x) - from, shape[3].y - shape[0].y)

static func gaps(roof: String, variant: int, holes: Array[Vector3]) -> Array[PackedVector2Array]:
	LapSpy_broken_vault.lap("broken_vault:48")
	var rng := RandomNumberGenerator.new()
	LapSpy_broken_vault.lap("broken_vault:49")
	rng.seed = variant * 911 + 5
	LapSpy_broken_vault.lap("broken_vault:50")
	return half_gone(variant, rng) if roof == HALF else holed(variant, holes, rng)

static func half_gone(variant: int, rng: RandomNumberGenerator) -> Array[PackedVector2Array]:
	LapSpy_broken_vault.lap("broken_vault:53")
	var at: PackedFloat32Array = marks(variant)
	LapSpy_broken_vault.lap("broken_vault:54")
	var half: float = Grid.SIZE / 2.0
	LapSpy_broken_vault.lap("broken_vault:55")
	var width: float = Grid.SIZE / COURSES
	LapSpy_broken_vault.lap("broken_vault:56")
	var line := PackedFloat32Array()
	LapSpy_broken_vault.lap("broken_vault:57")
	for z: float in at:
		LapSpy_broken_vault.lap("broken_vault:58")
		var springing: float = maxf(SPRINGING - minf(z + half, half - z) / width, 0.0)
		LapSpy_broken_vault.lap("broken_vault:59")
		line.append(BOW / 2.0 - BOW * cos(PI * z / Grid.SIZE) + WANDER * sin(z * 1.3 + variant * 2.0) + RISE * springing +
			rng.randf_range(-RAGGED, RAGGED))
	LapSpy_broken_vault.lap("broken_vault:61")
	var result: Array[PackedVector2Array] = []
	LapSpy_broken_vault.lap("broken_vault:62")
	var toothed: bool = false
	LapSpy_broken_vault.lap("broken_vault:63")
	for row: int in range(ROWS):
		LapSpy_broken_vault.lap("broken_vault:64")
		var tooth: float = 0.0 if toothed else tooth_of(rng)
		LapSpy_broken_vault.lap("broken_vault:65")
		toothed = tooth != 0.0
		LapSpy_broken_vault.lap("broken_vault:66")
		var edge := Vector2(clampf(line[row] + tooth, -half, half), clampf(line[row + 1] + tooth, -half, half))
		LapSpy_broken_vault.lap("broken_vault:67")
		var whole := Vector2(half, half)
		LapSpy_broken_vault.lap("broken_vault:68")
		var gone: PackedVector2Array = piece(at[row], at[row + 1], edge, whole) if variant == 0 \
				else piece(at[row], at[row + 1], -whole, -edge)
		LapSpy_broken_vault.lap("broken_vault:70")
		if bounds(gone).size.x > 0.01:
			LapSpy_broken_vault.lap("broken_vault:71")
			result.append(gone)
	LapSpy_broken_vault.lap("broken_vault:72")
	return result

static func tooth_of(rng: RandomNumberGenerator) -> float:
	LapSpy_broken_vault.lap("broken_vault:75")
	if rng.randf() >= TOOTH_SHARE:
		LapSpy_broken_vault.lap("broken_vault:76")
		return 0.0
	LapSpy_broken_vault.lap("broken_vault:77")
	return rng.randf_range(TOOTH.x, TOOTH.y) * (-1.0 if rng.randf() < 0.5 else 1.0)

static func holed(variant: int, holes: Array[Vector3], rng: RandomNumberGenerator) -> Array[PackedVector2Array]:
	LapSpy_broken_vault.lap("broken_vault:80")
	var at: PackedFloat32Array = marks(variant)
	LapSpy_broken_vault.lap("broken_vault:81")
	var half: float = Grid.SIZE / 2.0
	LapSpy_broken_vault.lap("broken_vault:82")
	var rows: Array[Array] = []
	LapSpy_broken_vault.lap("broken_vault:83")
	for row: int in range(ROWS):
		LapSpy_broken_vault.lap("broken_vault:84")
		rows.append([])
	LapSpy_broken_vault.lap("broken_vault:85")
	for hole: Vector3 in holes:
		LapSpy_broken_vault.lap("broken_vault:86")
		var lefts := PackedFloat32Array()
		LapSpy_broken_vault.lap("broken_vault:87")
		var rights := PackedFloat32Array()
		LapSpy_broken_vault.lap("broken_vault:88")
		for z: float in at:
			LapSpy_broken_vault.lap("broken_vault:89")
			var reach: float = sqrt(maxf(hole.z * hole.z - (z - hole.y) * (z - hole.y), 0.0))
			LapSpy_broken_vault.lap("broken_vault:90")
			var left: float = hole.x - reach + rng.randf_range(-RAGGED, RAGGED)
			LapSpy_broken_vault.lap("broken_vault:91")
			lefts.append(left)
			LapSpy_broken_vault.lap("broken_vault:92")
			rights.append(maxf(hole.x + reach + rng.randf_range(-RAGGED, RAGGED), left + 0.1))
		LapSpy_broken_vault.lap("broken_vault:93")
		for row: int in range(ROWS):
			LapSpy_broken_vault.lap("broken_vault:94")
			if absf((at[row] + at[row + 1]) / 2.0 - hole.y) >= hole.z:
				LapSpy_broken_vault.lap("broken_vault:95")
				continue
			LapSpy_broken_vault.lap("broken_vault:96")
			var out: float = maxf(tooth_of(rng), 0.0)
			LapSpy_broken_vault.lap("broken_vault:97")
			var back: float = maxf(tooth_of(rng), 0.0)
			LapSpy_broken_vault.lap("broken_vault:98")
			rows[row].append(piece(at[row], at[row + 1],
				Vector2(clampf(lefts[row] - out, -half, half), clampf(lefts[row + 1] - out, -half, half)),
				Vector2(clampf(rights[row] + back, -half, half), clampf(rights[row + 1] + back, -half, half))))
	LapSpy_broken_vault.lap("broken_vault:101")
	var result: Array[PackedVector2Array] = []
	LapSpy_broken_vault.lap("broken_vault:102")
	for row: int in range(ROWS):
		LapSpy_broken_vault.lap("broken_vault:103")
		var last: int = -1
		LapSpy_broken_vault.lap("broken_vault:104")
		for gone: PackedVector2Array in from_left(rows[row]):
			LapSpy_broken_vault.lap("broken_vault:105")
			if last >= 0 and (gone[0].x <= result[last][1].x or gone[3].x <= result[last][2].x):
				LapSpy_broken_vault.lap("broken_vault:106")
				result[last] = piece(gone[0].y, gone[3].y, left_of(result[last]).min(left_of(gone)),
					right_of(result[last]).max(right_of(gone)))
			else:
				LapSpy_broken_vault.lap("broken_vault:109")
				result.append(gone)
				LapSpy_broken_vault.lap("broken_vault:110")
				last = result.size() - 1
	LapSpy_broken_vault.lap("broken_vault:111")
	return result

static func from_left(shapes: Array) -> Array:
	LapSpy_broken_vault.lap("broken_vault:114")
	var sorted: Array = shapes.duplicate()
	LapSpy_broken_vault.lap("broken_vault:115")
	sorted.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool: return a[0].x + a[3].x < b[0].x + b[3].x)
	LapSpy_broken_vault.lap("broken_vault:116")
	return sorted

static func by_row(variant: int, shapes: Array[PackedVector2Array]) -> Array[Array]:
	LapSpy_broken_vault.lap("broken_vault:119")
	var at: PackedFloat32Array = marks(variant)
	LapSpy_broken_vault.lap("broken_vault:120")
	var rows: Array[Array] = []
	LapSpy_broken_vault.lap("broken_vault:121")
	for row: int in range(ROWS):
		LapSpy_broken_vault.lap("broken_vault:122")
		rows.append([])
	LapSpy_broken_vault.lap("broken_vault:123")
	for shape: PackedVector2Array in shapes:
		LapSpy_broken_vault.lap("broken_vault:124")
		rows[clampi(at.bsearch((shape[0].y + shape[3].y) / 2.0) - 1, 0, ROWS - 1)].append(shape)
	LapSpy_broken_vault.lap("broken_vault:125")
	for row: int in range(ROWS):
		LapSpy_broken_vault.lap("broken_vault:126")
		rows[row] = from_left(rows[row])
	LapSpy_broken_vault.lap("broken_vault:127")
	return rows

static func band(variant: int, gone: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	LapSpy_broken_vault.lap("broken_vault:130")
	var rng := RandomNumberGenerator.new()
	LapSpy_broken_vault.lap("broken_vault:131")
	rng.seed = variant * 1297 + 3
	LapSpy_broken_vault.lap("broken_vault:132")
	var half: float = Grid.SIZE / 2.0
	LapSpy_broken_vault.lap("broken_vault:133")
	var stones: Array[PackedVector2Array] = []
	LapSpy_broken_vault.lap("broken_vault:134")
	for row: Array in by_row(variant, gone):
		LapSpy_broken_vault.lap("broken_vault:135")
		var taken := Vector2(-half, -half)
		LapSpy_broken_vault.lap("broken_vault:136")
		for i: int in range(row.size()):
			LapSpy_broken_vault.lap("broken_vault:137")
			var gap: PackedVector2Array = row[i]
			LapSpy_broken_vault.lap("broken_vault:138")
			for side: int in range(2):
				LapSpy_broken_vault.lap("broken_vault:139")
				var from: Vector2 = left_of(gap) if side == 0 else right_of(gap)
				LapSpy_broken_vault.lap("broken_vault:140")
				var away: float = -1.0 if side == 0 else 1.0
				LapSpy_broken_vault.lap("broken_vault:141")
				var lowest: Vector2 = taken if side == 0 else right_of(gap)
				LapSpy_broken_vault.lap("broken_vault:142")
				var highest := Vector2(half, half)
				LapSpy_broken_vault.lap("broken_vault:143")
				if side == 0:
					LapSpy_broken_vault.lap("broken_vault:144")
					highest = from
				elif i + 1 < row.size():
					LapSpy_broken_vault.lap("broken_vault:146")
					highest = left_of(row[i + 1])
				LapSpy_broken_vault.lap("broken_vault:147")
				for stone: int in range(2 if rng.randf() < TWO_DEEP else 1):
					LapSpy_broken_vault.lap("broken_vault:148")
					var to: Vector2 = from + Vector2.ONE * away * rng.randf_range(STONE.x, STONE.y)
					LapSpy_broken_vault.lap("broken_vault:149")
					to = to.max(lowest).min(highest)
					LapSpy_broken_vault.lap("broken_vault:150")
					var shape: PackedVector2Array = piece(gap[0].y, gap[3].y, from.min(to), from.max(to))
					LapSpy_broken_vault.lap("broken_vault:151")
					if absf(to.x - from.x) + absf(to.y - from.y) > 0.1:
						LapSpy_broken_vault.lap("broken_vault:152")
						stones.append(shape)
						LapSpy_broken_vault.lap("broken_vault:153")
						if side == 1:
							LapSpy_broken_vault.lap("broken_vault:154")
							taken = to
					LapSpy_broken_vault.lap("broken_vault:155")
					from = to
			LapSpy_broken_vault.lap("broken_vault:156")
			taken = taken.max(right_of(gap))
	LapSpy_broken_vault.lap("broken_vault:157")
	return stones

static func standing(gone: Array[PackedVector2Array], point: Vector2, margin: float = 0.0) -> bool:
	LapSpy_broken_vault.lap("broken_vault:160")
	for gap: PackedVector2Array in gone:
		LapSpy_broken_vault.lap("broken_vault:161")
		if point.y < gap[0].y - margin or point.y > gap[3].y + margin:
			LapSpy_broken_vault.lap("broken_vault:162")
			continue
		LapSpy_broken_vault.lap("broken_vault:163")
		var share: float = clampf((point.y - gap[0].y) / (gap[3].y - gap[0].y), 0.0, 1.0)
		LapSpy_broken_vault.lap("broken_vault:164")
		if point.x >= lerpf(gap[0].x, gap[3].x, share) - margin and point.x <= lerpf(gap[1].x, gap[2].x, share) + margin:
			LapSpy_broken_vault.lap("broken_vault:165")
			return false
	LapSpy_broken_vault.lap("broken_vault:166")
	return true

static func held_runs(gone: Array[PackedVector2Array], from: Vector2, to: Vector2, beside: Vector2) -> Array[Vector2]:
	LapSpy_broken_vault.lap("broken_vault:169")
	var axis: int = 0 if is_equal_approx(from.y, to.y) else 1
	LapSpy_broken_vault.lap("broken_vault:170")
	var length: float = from.distance_to(to)
	LapSpy_broken_vault.lap("broken_vault:171")
	var swept: Rect2 = Rect2(from - beside, to - from + beside * 2.0).abs().grow(0.001)
	LapSpy_broken_vault.lap("broken_vault:172")
	var ends := Vector2(length, length)
	LapSpy_broken_vault.lap("broken_vault:173")
	for shape: PackedVector2Array in gone:
		LapSpy_broken_vault.lap("broken_vault:174")
		var gap: Rect2 = bounds(shape)
		LapSpy_broken_vault.lap("broken_vault:175")
		if swept.intersects(gap):
			LapSpy_broken_vault.lap("broken_vault:176")
			ends.x = minf(ends.x, maxf(gap.position[axis] - from[axis], 0.0))
			LapSpy_broken_vault.lap("broken_vault:177")
			ends.y = minf(ends.y, maxf(to[axis] - gap.end[axis], 0.0))
	LapSpy_broken_vault.lap("broken_vault:178")
	if ends.x >= length:
		LapSpy_broken_vault.lap("broken_vault:179")
		return [Vector2(0.0, length)]
	LapSpy_broken_vault.lap("broken_vault:180")
	var runs: Array[Vector2] = []
	LapSpy_broken_vault.lap("broken_vault:181")
	for end: int in range(2):
		LapSpy_broken_vault.lap("broken_vault:182")
		var reach: float = ends[end] - PULLED
		LapSpy_broken_vault.lap("broken_vault:183")
		if reach > 0.0:
			LapSpy_broken_vault.lap("broken_vault:184")
			runs.append(Vector2(0.0, reach) if end == 0 else Vector2(length - reach, length))
	LapSpy_broken_vault.lap("broken_vault:185")
	return runs

static func fallen_spots(roof: String, gone: Array[PackedVector2Array], holes: Array[Vector3], way_up: Rect2) -> Array[Vector2]:
	LapSpy_broken_vault.lap("broken_vault:188")
	var spots: Array[Vector2] = []
	LapSpy_broken_vault.lap("broken_vault:189")
	if roof == HOLED:
		LapSpy_broken_vault.lap("broken_vault:190")
		for hole: Vector3 in holes:
			LapSpy_broken_vault.lap("broken_vault:191")
			var at := Vector2(hole.x, hole.y)
			LapSpy_broken_vault.lap("broken_vault:192")
			if maxf(absf(at.x), absf(at.y)) < HEAP_OUT:
				LapSpy_broken_vault.lap("broken_vault:193")
				at *= HEAP_OUT / maxf(maxf(absf(at.x), absf(at.y)), 0.1)
			LapSpy_broken_vault.lap("broken_vault:194")
			spots.append(at)
	else:
		LapSpy_broken_vault.lap("broken_vault:196")
		for at: Vector2 in HEAPS:
			LapSpy_broken_vault.lap("broken_vault:197")
			if spots.size() < 4 and not standing(gone, at):
				LapSpy_broken_vault.lap("broken_vault:198")
				spots.append(at)
	LapSpy_broken_vault.lap("broken_vault:199")
	return spots.filter(func(at: Vector2) -> bool: return not (way_up.has_area() and way_up.grow(1.5).has_point(at)))
