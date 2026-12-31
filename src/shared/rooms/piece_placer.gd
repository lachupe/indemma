class_name PiecePlacer
extends RefCounted
const LapSpy_piece_placer = preload("res://tools/lap_spy.gd")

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
	LapSpy_piece_placer.lap("piece_placer:28")
	var data: Variant = JsonFile.fixed(KINDS_FILE)
	LapSpy_piece_placer.lap("piece_placer:29")
	return (data as Dictionary).get(name, {}) if data is Dictionary else {}

static func kinds(name: String = "cover") -> Dictionary:
	LapSpy_piece_placer.lap("piece_placer:32")
	return layer(name).get("kinds", {})

static func kind_row(kind: String, name: String = "cover") -> Dictionary:
	LapSpy_piece_placer.lap("piece_placer:35")
	return kinds(name).get(kind, {})

static func class_of(dial: Dictionary, kind: String, pose: Transform3D, feature: bool, counted: Array = [], light: bool = GraphicsWords.light()) -> int:
	LapSpy_piece_placer.lap("piece_placer:38")
	if kind in TerrainPlacing.GROUND_PIECES:
		LapSpy_piece_placer.lap("piece_placer:39")
		return DistanceDial.OFF
	LapSpy_piece_placer.lap("piece_placer:40")
	if feature:
		LapSpy_piece_placer.lap("piece_placer:41")
		return DistanceDial.PIECE
	LapSpy_piece_placer.lap("piece_placer:42")
	if kind in (dial.get("counted_kinds", []) as Array) or pose in counted:
		LapSpy_piece_placer.lap("piece_placer:43")
		return DistanceDial.COUNTED
	LapSpy_piece_placer.lap("piece_placer:44")
	if NatureKit.is_tree(kind, light):
		LapSpy_piece_placer.lap("piece_placer:45")
		return DistanceDial.TREE
	LapSpy_piece_placer.lap("piece_placer:46")
	if NatureKit.is_rock(kind, light):
		LapSpy_piece_placer.lap("piece_placer:47")
		var reach: float = (NatureKit.radius_of(kind, light) if NatureKit.has(kind) else 0.5) * pose.basis.get_scale().x
		LapSpy_piece_placer.lap("piece_placer:48")
		return DistanceDial.STONE if reach <= float(dial.get("stone_most", 0.5)) else DistanceDial.ROCK
	LapSpy_piece_placer.lap("piece_placer:49")
	return DistanceDial.UNDERGROWTH

static func tree_custom(dial: Dictionary, start: float, lift: float = 0.0) -> Color:
	LapSpy_piece_placer.lap("piece_placer:52")
	return DistanceDial.custom(dial, DistanceDial.TREE if DistanceDial.on(dial) else DistanceDial.OFF, start, lift)

static func crown_custom(dial: Dictionary, counted: bool, lift: float, pivot: Vector2) -> Color:
	LapSpy_piece_placer.lap("piece_placer:55")
	if not DistanceDial.on(dial):
		LapSpy_piece_placer.lap("piece_placer:56")
		return DistanceDial.custom(dial, DistanceDial.OFF, 0.0)
	LapSpy_piece_placer.lap("piece_placer:57")
	return DistanceDial.custom(dial, DistanceDial.COUNTED if counted else DistanceDial.TREE, 0.0, lift, pivot)

static func cover_classes(cover: Dictionary, dial: Dictionary) -> Dictionary:
	LapSpy_piece_placer.lap("piece_placer:60")
	if cover.is_empty():
		LapSpy_piece_placer.lap("piece_placer:61")
		return {}
	LapSpy_piece_placer.lap("piece_placer:62")
	var classes: Dictionary = (cover.get("classes", {}) as Dictionary).duplicate()
	LapSpy_piece_placer.lap("piece_placer:63")
	classes[COUNT] = DistanceDial.class_numbers(dial, DistanceDial.COUNTED)
	LapSpy_piece_placer.lap("piece_placer:64")
	return classes

static func own_class(dial: Dictionary, kind: String, pose: Transform3D, fixed: Array, counted: Array, light: bool = GraphicsWords.light()) -> int:
	LapSpy_piece_placer.lap("piece_placer:67")
	return DistanceDial.OFF if pose in fixed else class_of(dial, kind, pose, false, counted, light)

static func row_custom(dial: Dictionary, kind_class: int, start: float) -> Color:
	LapSpy_piece_placer.lap("piece_placer:70")
	return DistanceDial.custom(dial, kind_class, start)

static func footprint(kind: String, scale: float, light: bool = GraphicsWords.light()) -> float:
	LapSpy_piece_placer.lap("piece_placer:73")
	return (NatureKit.radius_of(kind, light) if NatureKit.has(kind) else 0.5) * scale

static func tries(dial: Dictionary) -> int:
	LapSpy_piece_placer.lap("piece_placer:76")
	return int((dial.get("ranks", {}) as Dictionary).get("tries", 6))

static func size_jitter(dial: Dictionary) -> Vector2:
	LapSpy_piece_placer.lap("piece_placer:79")
	var span: Array = (dial.get("ranks", {}) as Dictionary).get("size_jitter", [0.85, 1.1])
	LapSpy_piece_placer.lap("piece_placer:80")
	return Vector2(float(span[0]), float(span[1]))

static func extra_ranks(dial: Dictionary, kind_class: int, own: int, tier: String, crowd: Crowd, dart: Callable, take: Callable) -> int:
	LapSpy_piece_placer.lap("piece_placer:83")
	var want: int = wanted(dial, kind_class, own, tier)
	LapSpy_piece_placer.lap("piece_placer:84")
	var spacing: float = float(DistanceDial.class_numbers(dial, kind_class).get("spacing", 0.7))
	LapSpy_piece_placer.lap("piece_placer:85")
	var span: Vector2 = DistanceDial.starts(dial)
	LapSpy_piece_placer.lap("piece_placer:86")
	var attempts: int = tries(dial)
	LapSpy_piece_placer.lap("piece_placer:87")
	var stood: int = 0
	LapSpy_piece_placer.lap("piece_placer:88")
	for slot: int in range(want):
		LapSpy_piece_placer.lap("piece_placer:89")
		var start: float = lerpf(span.x, span.y, (float(slot) + 0.5) / float(want))
		LapSpy_piece_placer.lap("piece_placer:90")
		for attempt: int in range(attempts):
			LapSpy_piece_placer.lap("piece_placer:91")
			var d: Array = dart.call(slot, attempt, start)
			LapSpy_piece_placer.lap("piece_placer:92")
			if d.is_empty():
				LapSpy_piece_placer.lap("piece_placer:93")
				continue
			LapSpy_piece_placer.lap("piece_placer:94")
			var point: Vector3 = d[1]
			LapSpy_piece_placer.lap("piece_placer:95")
			var foot: float = float(d[2]) * DistanceDial.peak(dial, kind_class, start)
			LapSpy_piece_placer.lap("piece_placer:96")
			if crowd.crowded(point, foot, spacing):
				LapSpy_piece_placer.lap("piece_placer:97")
				continue
			LapSpy_piece_placer.lap("piece_placer:98")
			var said: int = int(take.call(d, start, foot))
			LapSpy_piece_placer.lap("piece_placer:99")
			if said == TAKEN:
				LapSpy_piece_placer.lap("piece_placer:100")
				crowd.add(point, foot)
				LapSpy_piece_placer.lap("piece_placer:101")
				stood += 1
				LapSpy_piece_placer.lap("piece_placer:102")
				break
			LapSpy_piece_placer.lap("piece_placer:103")
			if said == DROP:
				LapSpy_piece_placer.lap("piece_placer:104")
				break
	LapSpy_piece_placer.lap("piece_placer:105")
	return stood

static func wood_ranks(dial: Dictionary, own: int, tier: String, crowd: Crowd, dart: Callable, take: Callable) -> int:
	LapSpy_piece_placer.lap("piece_placer:108")
	return extra_ranks(dial, DistanceDial.TREE, own, tier, crowd, dart, take)

static func multiplies(dial: Dictionary, kind_class: int) -> bool:
	LapSpy_piece_placer.lap("piece_placer:111")
	return DistanceDial.count_far(dial, kind_class) > 1.0

static func wanted(dial: Dictionary, kind_class: int, own: int, tier: String = "") -> int:
	LapSpy_piece_placer.lap("piece_placer:114")
	if own <= 0 or not DistanceDial.on(dial):
		LapSpy_piece_placer.lap("piece_placer:115")
		return 0
	LapSpy_piece_placer.lap("piece_placer:116")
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
	LapSpy_piece_placer.lap("piece_placer:170")
	var c := Clear.new()
	LapSpy_piece_placer.lap("piece_placer:171")
	c.area = area
	LapSpy_piece_placer.lap("piece_placer:172")
	c.middle = middle
	LapSpy_piece_placer.lap("piece_placer:173")
	return c

static func area_of(rect: Rect2, mask: Callable = Callable(), keep: float = 0.5) -> Area:
	LapSpy_piece_placer.lap("piece_placer:176")
	var a := Area.new()
	LapSpy_piece_placer.lap("piece_placer:177")
	a.rect = rect
	LapSpy_piece_placer.lap("piece_placer:178")
	a.mask = mask
	LapSpy_piece_placer.lap("piece_placer:179")
	a.keep = keep
	LapSpy_piece_placer.lap("piece_placer:180")
	return a

static func amount(kind: String, n: int = 0) -> Dictionary:
	LapSpy_piece_placer.lap("piece_placer:183")
	var row: Dictionary = amount_row(kind)
	LapSpy_piece_placer.lap("piece_placer:184")
	return {"class": kind, "n": n, "near": float(row.get("near", 1.0)), "far": float(row.get("far", 1.0))}

static func amount_row(kind: String) -> Dictionary:
	LapSpy_piece_placer.lap("piece_placer:187")
	return (layer("amounts").get("classes", {}) as Dictionary).get(kind, {})

static func of_words(word: String, n: int = 0) -> Dictionary:
	LapSpy_piece_placer.lap("piece_placer:190")
	var kind: String = str((layer("amounts").get("words", {}) as Dictionary).get(word if word != "" else "one", COUNTED))
	LapSpy_piece_placer.lap("piece_placer:191")
	if n >= 2 or not kind in AMOUNTS:
		LapSpy_piece_placer.lap("piece_placer:192")
		kind = COUNTED
	LapSpy_piece_placer.lap("piece_placer:193")
	var how: Dictionary = amount(kind, maxi(n, 1) if kind == COUNTED else 0)
	LapSpy_piece_placer.lap("piece_placer:194")
	how["stated"] = n >= 1 and kind == COUNTED
	LapSpy_piece_placer.lap("piece_placer:195")
	return how

static func of_ground(word: String) -> Array:
	LapSpy_piece_placer.lap("piece_placer:198")
	var kind: String = str((layer("amounts").get("ground_words", {}) as Dictionary).get(word, WHOLE))
	LapSpy_piece_placer.lap("piece_placer:199")
	return amount_row(kind).get("ground", [1.0, 1.0])

static func thinning(amount_: Dictionary, pieces_: int) -> PackedFloat32Array:
	LapSpy_piece_placer.lap("piece_placer:202")
	var ends := PackedFloat32Array()
	LapSpy_piece_placer.lap("piece_placer:203")
	ends.resize(maxi(pieces_, 0))
	LapSpy_piece_placer.lap("piece_placer:204")
	ends.fill(INF)
	LapSpy_piece_placer.lap("piece_placer:205")
	var kind: String = str(amount_.get("class", COUNTED))
	LapSpy_piece_placer.lap("piece_placer:206")
	if kind != MANY and kind != LITTERED or pieces_ <= 1:
		LapSpy_piece_placer.lap("piece_placer:207")
		return ends
	LapSpy_piece_placer.lap("piece_placer:208")
	var far: int = clampi(ceili(float(pieces_) / maxf(float(amount_.get("near", 1.0)), 1.0)), 1, pieces_)
	LapSpy_piece_placer.lap("piece_placer:209")
	var span: Vector2 = DistanceDial.starts(DistanceDial.numbers())
	LapSpy_piece_placer.lap("piece_placer:210")
	for k: int in range(far, pieces_):
		LapSpy_piece_placer.lap("piece_placer:211")
		ends[k] = lerpf(span.y, span.x, (float(k - far) + 0.5) / float(pieces_ - far))
	LapSpy_piece_placer.lap("piece_placer:212")
	return ends

static func pieces(amount_: Dictionary, cap: int, cells: float, seed: int) -> int:
	LapSpy_piece_placer.lap("piece_placer:215")
	var kind: String = str(amount_.get("class", COUNTED))
	LapSpy_piece_placer.lap("piece_placer:216")
	if kind == COUNTED:
		LapSpy_piece_placer.lap("piece_placer:217")
		return maxi(int(amount_.get("n", 1)), 1)
	LapSpy_piece_placer.lap("piece_placer:218")
	var row: Dictionary = amount_row(kind)
	LapSpy_piece_placer.lap("piece_placer:219")
	if cap <= 1 or row.is_empty():
		LapSpy_piece_placer.lap("piece_placer:220")
		return 1
	LapSpy_piece_placer.lap("piece_placer:221")
	var scale: float = clampf(cells, 1.0, float(layer("amounts").get("scale_most", 3.0)))
	LapSpy_piece_placer.lap("piece_placer:222")
	var per_cell: float = float(row.get("per_cell", 0.0))
	LapSpy_piece_placer.lap("piece_placer:223")
	var least: int = int(row.get("least", 1))
	LapSpy_piece_placer.lap("piece_placer:224")
	var count: int = least + roundi((maxf(cells, 1.0) - 1.0) * per_cell) + (absi(seed) % 3) * int(row.get("turn", 0))
	LapSpy_piece_placer.lap("piece_placer:225")
	count = clampi(count, least, roundi(float(row.get("most", least)) * scale))
	LapSpy_piece_placer.lap("piece_placer:226")
	if bool(row.get("capped", true)):
		LapSpy_piece_placer.lap("piece_placer:227")
		count = mini(count, roundi(cap * (scale if per_cell > 0.0 else 1.0)))
	LapSpy_piece_placer.lap("piece_placer:228")
	return maxi(count, 1)

static func h(p: Vector2, salt: int) -> float:
	LapSpy_piece_placer.lap("piece_placer:231")
	return ValueHash.cell(roundi(p.x * 100.0), roundi(p.y * 100.0), salt)

static func place(area: Area, clear: Array, row: Dictionary, amount_: Dictionary, seed: int) -> Array:
	LapSpy_piece_placer.lap("piece_placer:234")
	var kind: String = amount_.get("class", WHOLE)
	LapSpy_piece_placer.lap("piece_placer:235")
	var cls: String = row.get("class", RANK)
	LapSpy_piece_placer.lap("piece_placer:236")
	if kind == COUNTED:
		LapSpy_piece_placer.lap("piece_placer:237")
		return _counted(area, clear, row, int(amount_.get("n", 1)), seed)
	LapSpy_piece_placer.lap("piece_placer:238")
	if kind == FEW and (cls == RANK or cls == FLAT):
		LapSpy_piece_placer.lap("piece_placer:239")
		cls = SIZE
	LapSpy_piece_placer.lap("piece_placer:240")
	var numbers: Dictionary = (row.get("dial", {}) as Dictionary).get(cls, {})
	LapSpy_piece_placer.lap("piece_placer:241")
	var count_far: float = maxf(float(numbers.get("count_far", 1.0)), 1.0)
	LapSpy_piece_placer.lap("piece_placer:242")
	var near: float = 1.0
	LapSpy_piece_placer.lap("piece_placer:243")
	if kind != FEW:
		LapSpy_piece_placer.lap("piece_placer:244")
		count_far *= maxf(float(amount_.get("far", 1.0)), 1.0)
		LapSpy_piece_placer.lap("piece_placer:245")
		near = maxf(float(amount_.get("near", 1.0)), 0.01)
	LapSpy_piece_placer.lap("piece_placer:246")
	var thins: bool = kind == MANY or kind == LITTERED
	LapSpy_piece_placer.lap("piece_placer:247")
	if thins:
		LapSpy_piece_placer.lap("piece_placer:248")
		count_far = 1.0
	LapSpy_piece_placer.lap("piece_placer:249")
	var code: int = int(CODES.get(cls, DistanceDial.UNDERGROWTH))
	LapSpy_piece_placer.lap("piece_placer:250")
	var size_far: float = float(numbers.get("size_far", 1.0))
	LapSpy_piece_placer.lap("piece_placer:251")
	var out: Array = []
	LapSpy_piece_placer.lap("piece_placer:252")
	match area.layout:
		"lines":
			LapSpy_piece_placer.lap("piece_placer:254")
			_lines(area, clear, row, count_far, code, size_far, seed, out)
		"grid":
			LapSpy_piece_placer.lap("piece_placer:256")
			_grid(area, clear, row, count_far, code, size_far, seed, out)
		_:
			LapSpy_piece_placer.lap("piece_placer:258")
			_scatter(area, clear, row, near, count_far, code, size_far, seed, out)
	LapSpy_piece_placer.lap("piece_placer:259")
	if thins:
		LapSpy_piece_placer.lap("piece_placer:260")
		_thin(amount_, seed, out)
	LapSpy_piece_placer.lap("piece_placer:261")
	return out

static func _thin(amount_: Dictionary, seed: int, out: Array) -> void:
	LapSpy_piece_placer.lap("piece_placer:264")
	var order: Array = out.duplicate()
	LapSpy_piece_placer.lap("piece_placer:265")
	order.sort_custom(func(a: Array, b: Array) -> bool: return h(a[0], seed + 17) < h(b[0], seed + 17))
	LapSpy_piece_placer.lap("piece_placer:266")
	var ends: PackedFloat32Array = thinning(amount_, order.size())
	LapSpy_piece_placer.lap("piece_placer:267")
	for k: int in range(order.size()):
		LapSpy_piece_placer.lap("piece_placer:268")
		if not is_inf(ends[k]):
			LapSpy_piece_placer.lap("piece_placer:269")
			order[k][3] = -ends[k]

static func start_of(u: float, count_far: float, starts: Vector2) -> float:
	LapSpy_piece_placer.lap("piece_placer:272")
	var own: float = 1.0 / maxf(count_far, 1.0)
	LapSpy_piece_placer.lap("piece_placer:273")
	if u < own:
		LapSpy_piece_placer.lap("piece_placer:274")
		return 0.0
	LapSpy_piece_placer.lap("piece_placer:275")
	return lerpf(starts.x, starts.y, (u - own) / maxf(1.0 - own, 1e-6))

static func _height(row: Dictionary, u: float) -> float:
	LapSpy_piece_placer.lap("piece_placer:278")
	var range_: Array = row.get("height", [1.0, 1.0])
	LapSpy_piece_placer.lap("piece_placer:279")
	return lerpf(float(range_[0]), float(range_[1]), u)

static func clear_allows(clear: Array, p: Vector2, height: float) -> bool:
	LapSpy_piece_placer.lap("piece_placer:282")
	for c: Clear in clear:
		LapSpy_piece_placer.lap("piece_placer:283")
		if not c.area.allows(Vector3(p.x - c.middle.x, 0.0, p.y - c.middle.y), 0.0, height):
			LapSpy_piece_placer.lap("piece_placer:284")
			return false
	LapSpy_piece_placer.lap("piece_placer:285")
	return true

static func clear_grows(clear: Array, p: Vector2) -> bool:
	LapSpy_piece_placer.lap("piece_placer:288")
	for c: Clear in clear:
		LapSpy_piece_placer.lap("piece_placer:289")
		if not c.area.grows(Vector3(p.x - c.middle.x, 0.0, p.y - c.middle.y)):
			LapSpy_piece_placer.lap("piece_placer:290")
			return false
	LapSpy_piece_placer.lap("piece_placer:291")
	return true

static func _scatter(area: Area, clear: Array, row: Dictionary, near: float, count_far: float, code: int, size_far: float, seed: int,
		out: Array) -> void:
	LapSpy_piece_placer.lap("piece_placer:295")
	var step: float = float(row.get("step", 1.0)) / sqrt(near * count_far)
	LapSpy_piece_placer.lap("piece_placer:296")
	var share: float = float(row.get("share", 1.0))
	LapSpy_piece_placer.lap("piece_placer:297")
	var starts: Vector2 = row.get("starts", Vector2(0.05, 0.85))
	LapSpy_piece_placer.lap("piece_placer:298")
	var box: Rect2 = area.rect
	LapSpy_piece_placer.lap("piece_placer:299")
	for i: int in range(floori(box.position.x / step), ceili(box.end.x / step)):
		LapSpy_piece_placer.lap("piece_placer:300")
		for j: int in range(floori(box.position.y / step), ceili(box.end.y / step)):
			LapSpy_piece_placer.lap("piece_placer:301")
			var p := Vector2((i + ValueHash.cell(i, j, 101 + seed)) * step, (j + ValueHash.cell(j, i, 211 + seed)) * step)
			LapSpy_piece_placer.lap("piece_placer:302")
			if not area.holds(p, h(p, seed + 5)):
				LapSpy_piece_placer.lap("piece_placer:303")
				continue
			LapSpy_piece_placer.lap("piece_placer:304")
			var start: float = start_of(h(p, seed + 1), count_far, starts)
			LapSpy_piece_placer.lap("piece_placer:305")
			if start == 0.0 and h(p, seed + 2) > share:
				LapSpy_piece_placer.lap("piece_placer:306")
				continue
			LapSpy_piece_placer.lap("piece_placer:307")
			var tall: float = _height(row, h(p, seed + 3))
			LapSpy_piece_placer.lap("piece_placer:308")
			if not clear_allows(clear, p, tall):
				LapSpy_piece_placer.lap("piece_placer:309")
				continue
			LapSpy_piece_placer.lap("piece_placer:310")
			out.append([p, h(p, seed + 4) * TAU_F, tall, start, code, size_far])

static func _lines(area: Area, clear: Array, row: Dictionary, count_far: float, code: int, size_far: float, seed: int, out: Array) -> void:
	LapSpy_piece_placer.lap("piece_placer:313")
	var s: int = maxi(roundi(count_far), 1)
	LapSpy_piece_placer.lap("piece_placer:314")
	var step: float = float(row.get("step", 1.0))
	LapSpy_piece_placer.lap("piece_placer:315")
	var fine: float = step / s
	LapSpy_piece_placer.lap("piece_placer:316")
	var jitter: float = float(row.get("jitter", 0.0))
	LapSpy_piece_placer.lap("piece_placer:317")
	var share: float = float(row.get("share", 1.0))
	LapSpy_piece_placer.lap("piece_placer:318")
	var starts: Vector2 = row.get("starts", Vector2(0.05, 0.85))
	LapSpy_piece_placer.lap("piece_placer:319")
	var along_yaw: bool = str(row.get("yaw", "free")) == "along"
	LapSpy_piece_placer.lap("piece_placer:320")
	for n: int in range(area.lines.size()):
		LapSpy_piece_placer.lap("piece_placer:321")
		var line: float = area.lines[n]
		LapSpy_piece_placer.lap("piece_placer:322")
		var k: int = area.keys[n] if n < area.keys.size() else n
		LapSpy_piece_placer.lap("piece_placer:323")
		var shift: float = ValueHash.cell(k, seed, 3) * step
		LapSpy_piece_placer.lap("piece_placer:324")
		for m: int in range(floori((area.span.x - shift) / fine) - s, ceili((area.span.y - shift) / fine) + s):
			LapSpy_piece_placer.lap("piece_placer:325")
			var own: bool = posmod(m, s) == 0
			LapSpy_piece_placer.lap("piece_placer:326")
			var at_along: float = (float(m) / s + 0.5) * step + shift + (ValueHash.cell(k, m, 5 + seed) - 0.5) * fine * jitter
			LapSpy_piece_placer.lap("piece_placer:327")
			var p: Vector2 = area.across * line + area.along * at_along
			LapSpy_piece_placer.lap("piece_placer:328")
			if not area.holds(p, ValueHash.cell(k, m, 8 + seed)):
				LapSpy_piece_placer.lap("piece_placer:329")
				continue
			LapSpy_piece_placer.lap("piece_placer:330")
			var start: float = 0.0
			LapSpy_piece_placer.lap("piece_placer:331")
			if own:
				LapSpy_piece_placer.lap("piece_placer:332")
				if ValueHash.cell(k, floori(float(m) / s), 7 + seed) > share:
					LapSpy_piece_placer.lap("piece_placer:333")
					continue
			else:
				LapSpy_piece_placer.lap("piece_placer:335")
				start = lerpf(starts.x, starts.y, ValueHash.cell(k, m, 6 + seed))
			LapSpy_piece_placer.lap("piece_placer:336")
			var tall: float = _height(row, ValueHash.cell(m, k, 4 + seed))
			LapSpy_piece_placer.lap("piece_placer:337")
			if not clear_allows(clear, p, tall):
				LapSpy_piece_placer.lap("piece_placer:338")
				continue
			LapSpy_piece_placer.lap("piece_placer:339")
			var yaw: float = atan2(-area.along.y, area.along.x) if along_yaw else ValueHash.cell(k, m, 9 + seed) * TAU_F
			LapSpy_piece_placer.lap("piece_placer:340")
			out.append([p, yaw, tall, start, code, size_far])

static func _grid(area: Area, clear: Array, row: Dictionary, count_far: float, code: int, size_far: float, seed: int, out: Array) -> void:
	LapSpy_piece_placer.lap("piece_placer:343")
	var s: int = maxi(roundi(sqrt(count_far)), 1)
	LapSpy_piece_placer.lap("piece_placer:344")
	var step: float = float(row.get("step", 1.0))
	LapSpy_piece_placer.lap("piece_placer:345")
	var jitter: float = float(row.get("jitter", 0.0))
	LapSpy_piece_placer.lap("piece_placer:346")
	var share: float = float(row.get("share", 1.0))
	LapSpy_piece_placer.lap("piece_placer:347")
	var starts: Vector2 = row.get("starts", Vector2(0.05, 0.85))
	LapSpy_piece_placer.lap("piece_placer:348")
	for k: int in range(-area.reach * s, area.reach * s):
		LapSpy_piece_placer.lap("piece_placer:349")
		for m: int in range(-area.reach * s, area.reach * s):
			LapSpy_piece_placer.lap("piece_placer:350")
			var own: bool = posmod(k, s) == 0 and posmod(m, s) == 0
			LapSpy_piece_placer.lap("piece_placer:351")
			var p: Vector2 = area.across * (area.origin.x + (float(k) / s + 0.5) * step) + area.along * (area.origin.y + (float(m) / s + 0.5) * step)
			LapSpy_piece_placer.lap("piece_placer:352")
			var u: float = h(p, seed + 11)
			LapSpy_piece_placer.lap("piece_placer:353")
			p += (area.along * (h(p, seed + 12) - 0.5) + area.across * (h(p, seed + 13) - 0.5)) * step * jitter * 2.0
			LapSpy_piece_placer.lap("piece_placer:354")
			if not area.holds(p, u):
				LapSpy_piece_placer.lap("piece_placer:355")
				continue
			LapSpy_piece_placer.lap("piece_placer:356")
			var start: float = 0.0
			LapSpy_piece_placer.lap("piece_placer:357")
			if own:
				LapSpy_piece_placer.lap("piece_placer:358")
				if u > share:
					LapSpy_piece_placer.lap("piece_placer:359")
					continue
			else:
				LapSpy_piece_placer.lap("piece_placer:361")
				start = lerpf(starts.x, starts.y, h(p, seed + 16))
			LapSpy_piece_placer.lap("piece_placer:362")
			var tall: float = _height(row, h(p, seed + 15))
			LapSpy_piece_placer.lap("piece_placer:363")
			if not clear_allows(clear, p, tall):
				LapSpy_piece_placer.lap("piece_placer:364")
				continue
			LapSpy_piece_placer.lap("piece_placer:365")
			out.append([p, h(p, seed + 14) * TAU_F, tall, start, code, size_far])

static func _counted(area: Area, clear: Array, row: Dictionary, n: int, seed: int) -> Array:
	LapSpy_piece_placer.lap("piece_placer:368")
	var numbers: Dictionary = (row.get("dial", {}) as Dictionary).get(COUNT, {})
	LapSpy_piece_placer.lap("piece_placer:369")
	var spacing: float = float(row.get("spacing", 3.0))
	LapSpy_piece_placer.lap("piece_placer:370")
	var step: float = float(row.get("step", 1.0)) * 0.5
	LapSpy_piece_placer.lap("piece_placer:371")
	var darts: Array = []
	LapSpy_piece_placer.lap("piece_placer:372")
	var box: Rect2 = area.rect
	LapSpy_piece_placer.lap("piece_placer:373")
	for i: int in range(floori(box.position.x / step), ceili(box.end.x / step)):
		LapSpy_piece_placer.lap("piece_placer:374")
		for j: int in range(floori(box.position.y / step), ceili(box.end.y / step)):
			LapSpy_piece_placer.lap("piece_placer:375")
			var p := Vector2((i + ValueHash.cell(i, j, 101 + seed)) * step, (j + ValueHash.cell(j, i, 211 + seed)) * step)
			LapSpy_piece_placer.lap("piece_placer:376")
			if not box.has_point(p):
				LapSpy_piece_placer.lap("piece_placer:377")
				continue
			LapSpy_piece_placer.lap("piece_placer:378")
			var m: float = area.strength(p)
			LapSpy_piece_placer.lap("piece_placer:379")
			if m >= area.keep or not area.mask.is_valid():
				LapSpy_piece_placer.lap("piece_placer:380")
				darts.append([m, h(p, seed + 1), p])
	LapSpy_piece_placer.lap("piece_placer:381")
	darts.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]) or (float(a[0]) == float(b[0]) and float(a[1]) < float(b[1])))
	LapSpy_piece_placer.lap("piece_placer:382")
	var out: Array = []
	LapSpy_piece_placer.lap("piece_placer:383")
	var taken: Array[Vector2] = []
	LapSpy_piece_placer.lap("piece_placer:384")
	for d: Array in darts:
		LapSpy_piece_placer.lap("piece_placer:385")
		if out.size() >= n:
			LapSpy_piece_placer.lap("piece_placer:386")
			break
		LapSpy_piece_placer.lap("piece_placer:387")
		var p: Vector2 = d[2]
		LapSpy_piece_placer.lap("piece_placer:388")
		var near_one: bool = false
		LapSpy_piece_placer.lap("piece_placer:389")
		for q: Vector2 in taken:
			LapSpy_piece_placer.lap("piece_placer:390")
			near_one = near_one or q.distance_to(p) < spacing
		LapSpy_piece_placer.lap("piece_placer:391")
		var tall: float = _height(row, h(p, seed + 3))
		LapSpy_piece_placer.lap("piece_placer:392")
		if near_one or not clear_allows(clear, p, tall):
			LapSpy_piece_placer.lap("piece_placer:393")
			continue
		LapSpy_piece_placer.lap("piece_placer:394")
		taken.append(p)
		LapSpy_piece_placer.lap("piece_placer:395")
		out.append([p, h(p, seed + 4) * TAU_F, tall, 0.0, int(CODES[COUNT]), float(numbers.get("size_far", 1.0))])
	LapSpy_piece_placer.lap("piece_placer:396")
	return out
