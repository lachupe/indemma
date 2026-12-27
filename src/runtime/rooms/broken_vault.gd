extends RefCounted

const HALF: String = "half"
const HOLED: String = "holed"

const SPACING: float = 1.55
const JITTER: float = 0.55
const MERGED: float = 0.2
const REACH: float = 5.0
const BOW: float = 3.2
const WANDER: float = 0.7
const HOLE_RAGGED: float = 0.5
const STUMP := Vector2(1.1, 1.7)
const PULLED: float = 0.15
const CORNER: float = 6.3

static var _cut: Dictionary[String, Array] = {}

static func stones(roof: String, variant: int, holes: Array[Vector3]) -> Array[Dictionary]:
	var key: String = "%s|%d" % [roof, variant]
	if not _cut.has(key):
		var cut: Array[Dictionary] = cells(variant * 3571 + 17)
		if roof == HALF:
			break_half(cut, variant)
		else:
			break_holes(cut, holes, variant)
		drop_loose(cut)
		_cut[key] = cut
	var held: Array[Dictionary] = []
	held.assign(_cut[key])
	return held

static func cells(seed: int) -> Array[Dictionary]:
	var half: float = Grid.SIZE / 2.0
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var across: int = ceili(Grid.SIZE / SPACING)
	var step: float = Grid.SIZE / across
	var seeds: PackedVector2Array = []
	for i: int in range(across):
		for j: int in range(across):
			var at := Vector2(-half + step * (i + 0.5), -half + step * (j + 0.5))
			at += Vector2(rng.randf_range(-JITTER, JITTER), rng.randf_range(-JITTER, JITTER))
			if rng.randf() >= MERGED:
				seeds.append(at)
	var result: Array[Dictionary] = []
	for i: int in range(seeds.size()):
		var shape: PackedVector2Array = [Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]
		var next: PackedInt32Array = [-1, -1, -1, -1]
		for j: int in range(seeds.size()):
			if i == j or seeds[i].distance_to(seeds[j]) > REACH:
				continue
			var normal: Vector2 = (seeds[j] - seeds[i]).normalized()
			var cut: Array = clipped(shape, next, normal, normal.dot((seeds[i] + seeds[j]) / 2.0), j)
			shape = cut[0]
			next = cut[1]
		result.append({"at": seeds[i], "shape": shape, "next": next, "gone": false})
	return result

static func clipped(shape: PackedVector2Array, next: PackedInt32Array, normal: Vector2, reach: float, label: int) -> Array:
	var kept: PackedVector2Array = []
	var labels: PackedInt32Array = []
	for k: int in range(shape.size()):
		var a: Vector2 = shape[k]
		var b: Vector2 = shape[(k + 1) % shape.size()]
		var over_a: float = normal.dot(a) - reach
		var over_b: float = normal.dot(b) - reach
		if over_a <= 0.0:
			kept.append(a)
			labels.append(next[k])
			if over_b > 0.0:
				kept.append(a.lerp(b, over_a / (over_a - over_b)))
				labels.append(label)
		elif over_b <= 0.0:
			kept.append(a.lerp(b, over_a / (over_a - over_b)))
			labels.append(next[k])
	return [kept, labels]

static func break_half(cut: Array[Dictionary], variant: int) -> void:
	for stone: Dictionary in cut:
		var at: Vector2 = stone["at"]
		var line: float = BOW / 2.0 - BOW * cos(PI * at.y / Grid.SIZE) + WANDER * sin(at.y * 1.3 + variant * 2.0)
		stone["gone"] = (at.x if variant == 0 else -at.x) > line

static func break_holes(cut: Array[Dictionary], holes: Array[Vector3], variant: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = variant * 911 + 5
	for hole: Vector3 in holes:
		var centre := Vector2(hole.x, hole.y)
		var nearest: int = nearest_of(cut, centre)
		for i: int in range(cut.size()):
			if i == nearest or (cut[i]["at"] as Vector2).distance_to(centre) < hole.z + rng.randf_range(-HOLE_RAGGED, HOLE_RAGGED):
				cut[i]["gone"] = true

static func drop_loose(cut: Array[Dictionary]) -> void:
	var held: Array[int] = []
	for i: int in range(cut.size()):
		if not bool(cut[i]["gone"]) and (cut[i]["next"] as PackedInt32Array).has(-1):
			held.append(i)
	var reached: int = 0
	while reached < held.size():
		for j: int in cut[held[reached]]["next"]:
			if j >= 0 and not bool(cut[j]["gone"]) and not held.has(j):
				held.append(j)
		reached += 1
	for i: int in range(cut.size()):
		if not held.has(i):
			cut[i]["gone"] = true

static func nearest_of(cut: Array[Dictionary], point: Vector2) -> int:
	var best: int = 0
	for i: int in range(1, cut.size()):
		if point.distance_squared_to(cut[i]["at"]) < point.distance_squared_to(cut[best]["at"]):
			best = i
	return best

static func standing(cut: Array[Dictionary], point: Vector2) -> bool:
	return not bool(cut[nearest_of(cut, point)]["gone"])

static func gone_reach(cut: Array[Dictionary], from: Vector2, to: Vector2) -> Vector2:
	var length: float = from.distance_to(to)
	var along: Vector2 = (to - from) / length
	var line: PackedVector2Array = [from, to]
	var reach := Vector2(length, length)
	for stone: Dictionary in cut:
		if not bool(stone["gone"]) or absf(along.orthogonal().dot(stone["at"] - from)) > REACH:
			continue
		for part: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(line, stone["shape"]):
			for point: Vector2 in part:
				var at: float = along.dot(point - from)
				reach = Vector2(minf(reach.x, at), minf(reach.y, length - at))
	return reach

static func held_runs(cut: Array[Dictionary], from: Vector2, to: Vector2, beside: Vector2) -> Array[Vector2]:
	var length: float = from.distance_to(to)
	var left: Vector2 = gone_reach(cut, from - beside, to - beside)
	var right: Vector2 = gone_reach(cut, from + beside, to + beside)
	var ends := Vector2(minf(left.x, right.x), minf(left.y, right.y))
	if ends[0] >= length:
		return [Vector2(0.0, length)]
	var runs: Array[Vector2] = []
	for end: int in range(2):
		var stump: float = lerpf(STUMP.x, STUMP.y, fposmod(from.x * 0.37 + from.y * 0.61 + end * 0.53, 1.0))
		var reach: float = maxf(ends[end] - PULLED, stump)
		runs.append(Vector2(0.0, reach) if end == 0 else Vector2(length - reach, length))
	return runs

static func pieces(shape: PackedVector2Array, hole: Rect2, xs: PackedFloat32Array, zs: PackedFloat32Array) -> Array[PackedVector2Array]:
	var whole: Array[PackedVector2Array] = []
	var bounds := Rect2(shape[0], Vector2.ZERO)
	for point: Vector2 in shape:
		bounds = bounds.expand(point)
	for i: int in range(xs.size() - 1):
		if xs[i + 1] <= bounds.position.x or xs[i] >= bounds.end.x:
			continue
		var column: PackedVector2Array = between(shape, Vector2.RIGHT, xs[i], xs[i + 1])
		for j: int in range(zs.size() - 1):
			if zs[j + 1] <= bounds.position.y or zs[j] >= bounds.end.y:
				continue
			var piece: PackedVector2Array = between(column, Vector2.DOWN, zs[j], zs[j + 1])
			if piece.size() < 3:
				continue
			if not hole.has_area():
				whole.append(piece)
				continue
			for part: PackedVector2Array in [between(piece, Vector2.RIGHT, -Grid.SIZE, hole.position.x),
					between(piece, Vector2.RIGHT, hole.end.x, Grid.SIZE),
					between(between(piece, Vector2.RIGHT, hole.position.x, hole.end.x), Vector2.DOWN, -Grid.SIZE, hole.position.y),
					between(between(piece, Vector2.RIGHT, hole.position.x, hole.end.x), Vector2.DOWN, hole.end.y, Grid.SIZE)]:
				if part.size() >= 3:
					whole.append(part)
	return whole

static func between(shape: PackedVector2Array, axis: Vector2, low: float, high: float) -> PackedVector2Array:
	if shape.is_empty() or low >= high:
		return PackedVector2Array()
	var labels: PackedInt32Array = []
	labels.resize(shape.size())
	var cut: Array = clipped(shape, labels, -axis, -low, 0)
	if (cut[0] as PackedVector2Array).is_empty():
		return PackedVector2Array()
	return clipped(cut[0], cut[1], axis, high, 0)[0]

static func fallen_spots(cut: Array[Dictionary], hole: Rect2) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for corner: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)]:
		var at: Vector2 = corner * CORNER
		if spots.size() < 2 and not standing(cut, at - corner) and not (hole.has_area() and hole.grow(1.0).has_point(at)):
			spots.append(at)
	return spots
