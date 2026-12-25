class_name PiecePlacer
extends RefCounted

const COUNTED: String = "counted"
const FEW: String = "few"
const PATCHES: String = "patches"
const WHOLE: String = "whole"
const MANY: String = "many"
const LITTERED: String = "littered"
const AMOUNTS: Array[String] = [COUNTED, FEW, PATCHES, WHOLE, MANY, LITTERED]

const RANK: String = "cover_rank"
const FLAT: String = "cover_flat"
const HEIGHT: String = "cover_height"
const SIZE: String = "cover_size"
const COUNT: String = "cover_counted"
const GRASS: String = "cover_grass"
const CODES: Dictionary = {RANK: DistanceDial.UNDERGROWTH, FLAT: DistanceDial.UNDERGROWTH, GRASS: DistanceDial.UNDERGROWTH, HEIGHT: DistanceDial.LINE, SIZE: DistanceDial.PIECE,
	COUNT: DistanceDial.COUNTED}
const TAU_F: float = 6.2831853
const KINDS_FILE: String = "res://data/render/piece_kinds.json"

const TAKEN: int = 0
const AGAIN: int = 1
const DROP: int = 2

static func layer(name: String = "cover") -> Dictionary:
	var data: Variant = JsonFile.fixed(KINDS_FILE)
	return (data as Dictionary).get(name, {}) if data is Dictionary else {}

static func kinds(name: String = "cover") -> Dictionary:
	return layer(name).get("kinds", {})

static func kind_row(kind: String, name: String = "cover") -> Dictionary:
	return kinds(name).get(kind, {})

static func class_of(dial: Dictionary, kind: String, pose: Transform3D, feature: bool, counted: Array = [], light: bool = GraphicsWords.light()) -> int:
	if kind in TerrainPlacing.GROUND_PIECES:
		return DistanceDial.OFF
	if feature:
		return DistanceDial.PIECE
	if kind in (dial.get("counted_kinds", []) as Array) or pose in counted:
		return DistanceDial.COUNTED
	if NatureKit.is_tree(kind, light):
		return DistanceDial.TREE
	if NatureKit.is_rock(kind, light):
		var reach: float = (NatureKit.radius_of(kind, light) if NatureKit.has(kind) else 0.5) * pose.basis.get_scale().x
		return DistanceDial.STONE if reach <= float(dial.get("stone_most", 0.5)) else DistanceDial.ROCK
	return DistanceDial.UNDERGROWTH

static func tree_custom(dial: Dictionary, start: float, lift: float = 0.0) -> Color:
	return DistanceDial.custom(dial, DistanceDial.TREE if DistanceDial.on(dial) else DistanceDial.OFF, start, lift)

static func crown_custom(dial: Dictionary, counted: bool, lift: float, pivot: Vector2) -> Color:
	if not DistanceDial.on(dial):
		return DistanceDial.custom(dial, DistanceDial.OFF, 0.0)
	return DistanceDial.custom(dial, DistanceDial.COUNTED if counted else DistanceDial.TREE, 0.0, lift, pivot)

static func cover_classes(cover: Dictionary, dial: Dictionary) -> Dictionary:
	if cover.is_empty():
		return {}
	var classes: Dictionary = (cover.get("classes", {}) as Dictionary).duplicate()
	classes[COUNT] = DistanceDial.class_numbers(dial, DistanceDial.COUNTED)
	return classes

static func own_class(dial: Dictionary, kind: String, pose: Transform3D, fixed: Array, counted: Array, light: bool = GraphicsWords.light()) -> int:
	return DistanceDial.OFF if pose in fixed else class_of(dial, kind, pose, false, counted, light)

static func row_custom(dial: Dictionary, kind_class: int, start: float) -> Color:
	return DistanceDial.custom(dial, kind_class, start)

static func footprint(kind: String, scale: float, light: bool = GraphicsWords.light()) -> float:
	return (NatureKit.radius_of(kind, light) if NatureKit.has(kind) else 0.5) * scale

static func tries(dial: Dictionary) -> int:
	return int((dial.get("ranks", {}) as Dictionary).get("tries", 6))

static func size_jitter(dial: Dictionary) -> Vector2:
	var span: Array = (dial.get("ranks", {}) as Dictionary).get("size_jitter", [0.85, 1.1])
	return Vector2(float(span[0]), float(span[1]))

static func extra_ranks(dial: Dictionary, kind_class: int, own: int, tier: String, crowd: Crowd, dart: Callable, take: Callable) -> int:
	var want: int = wanted(dial, kind_class, own, tier)
	var spacing: float = float(DistanceDial.class_numbers(dial, kind_class).get("spacing", 0.7))
	var span: Vector2 = DistanceDial.starts(dial)
	var attempts: int = tries(dial)
	var stood: int = 0
	for slot: int in range(want):
		var start: float = lerpf(span.x, span.y, (float(slot) + 0.5) / float(want))
		for attempt: int in range(attempts):
			var d: Array = dart.call(slot, attempt, start)
			if d.is_empty():
				continue
			var point: Vector3 = d[1]
			var foot: float = float(d[2]) * DistanceDial.peak(dial, kind_class, start)
			if crowd.crowded(point, foot, spacing):
				continue
			var said: int = int(take.call(d, start, foot))
			if said == TAKEN:
				crowd.add(point, foot)
				stood += 1
				break
			if said == DROP:
				break
	return stood

static func wood_ranks(dial: Dictionary, own: int, tier: String, crowd: Crowd, dart: Callable, take: Callable) -> int:
	return extra_ranks(dial, DistanceDial.TREE, own, tier, crowd, dart, take)

static func multiplies(dial: Dictionary, kind_class: int) -> bool:
	return DistanceDial.count_far(dial, kind_class) > 1.0

static func wanted(dial: Dictionary, kind_class: int, own: int, tier: String = "") -> int:
	if own <= 0 or not DistanceDial.on(dial):
		return 0
	return maxi(mini(roundi(own * (DistanceDial.count_far(dial, kind_class, tier) - 1.0)), DistanceDial.most_extra(dial, kind_class, tier)), 0)

class Crowd:
	const CELL: float = 2.0
	var cells: Dictionary[Vector2i, Array] = {}

	func add(point: Vector3, foot: float) -> void:
		var cell := Vector2i(floori(point.x / CELL), floori(point.z / CELL))
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(Vector3(point.x, point.z, foot))

	func crowded(point: Vector3, foot: float, spacing: float) -> bool:
		var cell := Vector2i(floori(point.x / CELL), floori(point.z / CELL))
		var span: int = ceili((foot + TerrainPlacing.MAX_FOOTPRINT) * spacing / CELL)
		for dx: int in range(-span, span + 1):
			for dz: int in range(-span, span + 1):
				for other: Vector3 in cells.get(cell + Vector2i(dx, dz), []):
					if Vector2(point.x - other.x, point.z - other.y).length() < (foot + other.z) * spacing:
						return true
		return false

class Area:
	extends RefCounted
	var rect: Rect2
	var mask: Callable = Callable()
	var keep: float = 0.5
	var by_share: bool = false
	var layout: String = "scatter"
	var along: Vector2 = Vector2.RIGHT
	var across: Vector2 = Vector2(0.0, 1.0)
	var lines: PackedFloat32Array = PackedFloat32Array()
	var keys: PackedInt32Array = PackedInt32Array()
	var span: Vector2 = Vector2.ZERO
	var origin: Vector2 = Vector2.ZERO
	var reach: int = 0

	func holds(p: Vector2, h: float) -> bool:
		if not rect.has_point(p):
			return false
		if not mask.is_valid():
			return true
		var m: float = float(mask.call(p))
		return m > h if by_share else m >= keep

	func strength(p: Vector2) -> float:
		return float(mask.call(p)) if mask.is_valid() else 1.0

class Clear:
	extends RefCounted
	var area: ActiveArea
	var middle: Vector2

static func clear_of(area: ActiveArea, middle: Vector2) -> Clear:
	var c := Clear.new()
	c.area = area
	c.middle = middle
	return c

static func area_of(rect: Rect2, mask: Callable = Callable(), keep: float = 0.5) -> Area:
	var a := Area.new()
	a.rect = rect
	a.mask = mask
	a.keep = keep
	return a

static func amount(kind: String, n: int = 0) -> Dictionary:
	var row: Dictionary = amount_row(kind)
	return {"class": kind, "n": n, "near": float(row.get("near", 1.0)), "far": float(row.get("far", 1.0))}

static func amount_row(kind: String) -> Dictionary:
	return (layer("amounts").get("classes", {}) as Dictionary).get(kind, {})

static func of_words(word: String, n: int = 0) -> Dictionary:
	var kind: String = str((layer("amounts").get("words", {}) as Dictionary).get(word if word != "" else "one", COUNTED))
	if n >= 2 or not kind in AMOUNTS:
		kind = COUNTED
	var how: Dictionary = amount(kind, maxi(n, 1) if kind == COUNTED else 0)
	how["stated"] = n >= 1 and kind == COUNTED
	return how

static func of_ground(word: String) -> Array:
	var kind: String = str((layer("amounts").get("ground_words", {}) as Dictionary).get(word, WHOLE))
	return amount_row(kind).get("ground", [1.0, 1.0])

static func thinning(amount_: Dictionary, pieces_: int) -> PackedFloat32Array:
	var ends := PackedFloat32Array()
	ends.resize(maxi(pieces_, 0))
	ends.fill(INF)
	var kind: String = str(amount_.get("class", COUNTED))
	if kind != MANY and kind != LITTERED or pieces_ <= 1:
		return ends
	var far: int = clampi(ceili(float(pieces_) / maxf(float(amount_.get("near", 1.0)), 1.0)), 1, pieces_)
	var span: Vector2 = DistanceDial.starts(DistanceDial.numbers())
	for k: int in range(far, pieces_):
		ends[k] = lerpf(span.y, span.x, (float(k - far) + 0.5) / float(pieces_ - far))
	return ends

static func pieces(amount_: Dictionary, cap: int, cells: float, seed: int) -> int:
	var kind: String = str(amount_.get("class", COUNTED))
	if kind == COUNTED:
		return maxi(int(amount_.get("n", 1)), 1)
	var row: Dictionary = amount_row(kind)
	if cap <= 1 or row.is_empty():
		return 1
	var scale: float = clampf(cells, 1.0, float(layer("amounts").get("scale_most", 3.0)))
	var per_cell: float = float(row.get("per_cell", 0.0))
	var least: int = int(row.get("least", 1))
	var count: int = least + roundi((maxf(cells, 1.0) - 1.0) * per_cell) + (absi(seed) % 3) * int(row.get("turn", 0))
	count = clampi(count, least, roundi(float(row.get("most", least)) * scale))
	if bool(row.get("capped", true)):
		count = mini(count, roundi(cap * (scale if per_cell > 0.0 else 1.0)))
	return maxi(count, 1)

static func h(p: Vector2, salt: int) -> float:
	return ValueHash.cell(roundi(p.x * 100.0), roundi(p.y * 100.0), salt)

static func place(area: Area, clear: Array, row: Dictionary, amount_: Dictionary, seed: int) -> Array:
	var kind: String = amount_.get("class", WHOLE)
	var cls: String = row.get("class", RANK)
	if kind == COUNTED:
		return _counted(area, clear, row, int(amount_.get("n", 1)), seed)
	if kind == FEW and (cls == RANK or cls == FLAT):
		cls = SIZE
	var numbers: Dictionary = (row.get("dial", {}) as Dictionary).get(cls, {})
	var count_far: float = maxf(float(numbers.get("count_far", 1.0)), 1.0)
	var near: float = 1.0
	if kind != FEW:
		count_far *= maxf(float(amount_.get("far", 1.0)), 1.0)
		near = maxf(float(amount_.get("near", 1.0)), 0.01)
	var thins: bool = kind == MANY or kind == LITTERED
	if thins:
		count_far = 1.0
	var code: int = int(CODES.get(cls, DistanceDial.UNDERGROWTH))
	var size_far: float = float(numbers.get("size_far", 1.0))
	var out: Array = []
	match area.layout:
		"lines":
			_lines(area, clear, row, count_far, code, size_far, seed, out)
		"grid":
			_grid(area, clear, row, count_far, code, size_far, seed, out)
		_:
			_scatter(area, clear, row, near, count_far, code, size_far, seed, out)
	if thins:
		_thin(amount_, seed, out)
	return out

static func _thin(amount_: Dictionary, seed: int, out: Array) -> void:
	var order: Array = out.duplicate()
	order.sort_custom(func(a: Array, b: Array) -> bool: return h(a[0], seed + 17) < h(b[0], seed + 17))
	var ends: PackedFloat32Array = thinning(amount_, order.size())
	for k: int in range(order.size()):
		if not is_inf(ends[k]):
			order[k][3] = -ends[k]

static func start_of(u: float, count_far: float, starts: Vector2) -> float:
	var own: float = 1.0 / maxf(count_far, 1.0)
	if u < own:
		return 0.0
	return lerpf(starts.x, starts.y, (u - own) / maxf(1.0 - own, 1e-6))

static func _height(row: Dictionary, u: float) -> float:
	var range_: Array = row.get("height", [1.0, 1.0])
	return lerpf(float(range_[0]), float(range_[1]), u)

static func clear_allows(clear: Array, p: Vector2, height: float) -> bool:
	for c: Clear in clear:
		if not c.area.allows(Vector3(p.x - c.middle.x, 0.0, p.y - c.middle.y), 0.0, height):
			return false
	return true

static func clear_grows(clear: Array, p: Vector2) -> bool:
	for c: Clear in clear:
		if not c.area.grows(Vector3(p.x - c.middle.x, 0.0, p.y - c.middle.y)):
			return false
	return true

static func _scatter(area: Area, clear: Array, row: Dictionary, near: float, count_far: float, code: int, size_far: float, seed: int,
		out: Array) -> void:
	var step: float = float(row.get("step", 1.0)) / sqrt(near * count_far)
	var share: float = float(row.get("share", 1.0))
	var starts: Vector2 = row.get("starts", Vector2(0.05, 0.85))
	var box: Rect2 = area.rect
	for i: int in range(floori(box.position.x / step), ceili(box.end.x / step)):
		for j: int in range(floori(box.position.y / step), ceili(box.end.y / step)):
			var p := Vector2((i + ValueHash.cell(i, j, 101 + seed)) * step, (j + ValueHash.cell(j, i, 211 + seed)) * step)
			if not area.holds(p, h(p, seed + 5)):
				continue
			var start: float = start_of(h(p, seed + 1), count_far, starts)
			if start == 0.0 and h(p, seed + 2) > share:
				continue
			var tall: float = _height(row, h(p, seed + 3))
			if not clear_allows(clear, p, tall):
				continue
			out.append([p, h(p, seed + 4) * TAU_F, tall, start, code, size_far])

static func _lines(area: Area, clear: Array, row: Dictionary, count_far: float, code: int, size_far: float, seed: int, out: Array) -> void:
	var s: int = maxi(roundi(count_far), 1)
	var step: float = float(row.get("step", 1.0))
	var fine: float = step / s
	var jitter: float = float(row.get("jitter", 0.0))
	var share: float = float(row.get("share", 1.0))
	var starts: Vector2 = row.get("starts", Vector2(0.05, 0.85))
	var along_yaw: bool = str(row.get("yaw", "free")) == "along"
	for n: int in range(area.lines.size()):
		var line: float = area.lines[n]
		var k: int = area.keys[n] if n < area.keys.size() else n
		var shift: float = ValueHash.cell(k, seed, 3) * step
		for m: int in range(floori((area.span.x - shift) / fine) - s, ceili((area.span.y - shift) / fine) + s):
			var own: bool = posmod(m, s) == 0
			var at_along: float = (float(m) / s + 0.5) * step + shift + (ValueHash.cell(k, m, 5 + seed) - 0.5) * fine * jitter
			var p: Vector2 = area.across * line + area.along * at_along
			if not area.holds(p, ValueHash.cell(k, m, 8 + seed)):
				continue
			var start: float = 0.0
			if own:
				if ValueHash.cell(k, floori(float(m) / s), 7 + seed) > share:
					continue
			else:
				start = lerpf(starts.x, starts.y, ValueHash.cell(k, m, 6 + seed))
			var tall: float = _height(row, ValueHash.cell(m, k, 4 + seed))
			if not clear_allows(clear, p, tall):
				continue
			var yaw: float = atan2(-area.along.y, area.along.x) if along_yaw else ValueHash.cell(k, m, 9 + seed) * TAU_F
			out.append([p, yaw, tall, start, code, size_far])

static func _grid(area: Area, clear: Array, row: Dictionary, count_far: float, code: int, size_far: float, seed: int, out: Array) -> void:
	var s: int = maxi(roundi(sqrt(count_far)), 1)
	var step: float = float(row.get("step", 1.0))
	var jitter: float = float(row.get("jitter", 0.0))
	var share: float = float(row.get("share", 1.0))
	var starts: Vector2 = row.get("starts", Vector2(0.05, 0.85))
	for k: int in range(-area.reach * s, area.reach * s):
		for m: int in range(-area.reach * s, area.reach * s):
			var own: bool = posmod(k, s) == 0 and posmod(m, s) == 0
			var p: Vector2 = area.across * (area.origin.x + (float(k) / s + 0.5) * step) + area.along * (area.origin.y + (float(m) / s + 0.5) * step)
			var u: float = h(p, seed + 11)
			p += (area.along * (h(p, seed + 12) - 0.5) + area.across * (h(p, seed + 13) - 0.5)) * step * jitter * 2.0
			if not area.holds(p, u):
				continue
			var start: float = 0.0
			if own:
				if u > share:
					continue
			else:
				start = lerpf(starts.x, starts.y, h(p, seed + 16))
			var tall: float = _height(row, h(p, seed + 15))
			if not clear_allows(clear, p, tall):
				continue
			out.append([p, h(p, seed + 14) * TAU_F, tall, start, code, size_far])

static func _counted(area: Area, clear: Array, row: Dictionary, n: int, seed: int) -> Array:
	var numbers: Dictionary = (row.get("dial", {}) as Dictionary).get(COUNT, {})
	var spacing: float = float(row.get("spacing", 3.0))
	var step: float = float(row.get("step", 1.0)) * 0.5
	var darts: Array = []
	var box: Rect2 = area.rect
	for i: int in range(floori(box.position.x / step), ceili(box.end.x / step)):
		for j: int in range(floori(box.position.y / step), ceili(box.end.y / step)):
			var p := Vector2((i + ValueHash.cell(i, j, 101 + seed)) * step, (j + ValueHash.cell(j, i, 211 + seed)) * step)
			if not box.has_point(p):
				continue
			var m: float = area.strength(p)
			if m >= area.keep or not area.mask.is_valid():
				darts.append([m, h(p, seed + 1), p])
	darts.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]) or (float(a[0]) == float(b[0]) and float(a[1]) < float(b[1])))
	var out: Array = []
	var taken: Array[Vector2] = []
	for d: Array in darts:
		if out.size() >= n:
			break
		var p: Vector2 = d[2]
		var near_one: bool = false
		for q: Vector2 in taken:
			near_one = near_one or q.distance_to(p) < spacing
		var tall: float = _height(row, h(p, seed + 3))
		if near_one or not clear_allows(clear, p, tall):
			continue
		taken.append(p)
		out.append([p, h(p, seed + 4) * TAU_F, tall, 0.0, int(CODES[COUNT]), float(numbers.get("size_far", 1.0))])
	return out
