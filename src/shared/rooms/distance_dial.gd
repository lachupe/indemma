class_name DistanceDial
extends RefCounted
const LapSpy_distance_dial = preload("res://tools/lap_spy.gd")

const FILE: String = "res://data/render/distance_dial.json"
const TABLE: StringName = &"distance_dial"
const RICHEST: String = "far"
const OFF: int = 0
const TREE: int = 1
const UNDERGROWTH: int = 2
const STONE: int = 3
const ROCK: int = 4
const PIECE: int = 5
const LINE: int = 6
const LINE_THIN: int = 7
const COUNTED: int = 8
const LANDMARK: int = 9
const STRUCTURE: int = 10
const NAMES: Dictionary[int, String] = {TREE: "tree", UNDERGROWTH: "undergrowth", STONE: "stone", ROCK: "rock", PIECE: "piece",
	LINE: "line", LINE_THIN: "line_thin", COUNTED: "counted", LANDMARK: "landmark", STRUCTURE: "structure"}

static func numbers(catalogue: MapCatalogue = null) -> Dictionary:
	LapSpy_distance_dial.lap("distance_dial:22")
	if catalogue != null:
		LapSpy_distance_dial.lap("distance_dial:23")
		var kept: Variant = catalogue.derived_get(TABLE, 0)
		LapSpy_distance_dial.lap("distance_dial:24")
		if kept is Dictionary:
			LapSpy_distance_dial.lap("distance_dial:25")
			return kept
	LapSpy_distance_dial.lap("distance_dial:26")
	var shipped: Variant = JsonFile.fixed(FILE)
	LapSpy_distance_dial.lap("distance_dial:27")
	return shipped if shipped is Dictionary else {"on": false}

static func use(catalogue: MapCatalogue, dial: Dictionary) -> void:
	LapSpy_distance_dial.lap("distance_dial:30")
	catalogue.derived_set(TABLE, 0, dial)

static func with(key: String, value: Variant) -> Dictionary:
	LapSpy_distance_dial.lap("distance_dial:33")
	var changed: Dictionary = numbers().duplicate(true)
	LapSpy_distance_dial.lap("distance_dial:34")
	changed[key] = value
	LapSpy_distance_dial.lap("distance_dial:35")
	return changed

static func on(dial: Dictionary) -> bool:
	LapSpy_distance_dial.lap("distance_dial:38")
	return bool(dial.get("on", false))

static func saving(dial: Dictionary) -> bool:
	LapSpy_distance_dial.lap("distance_dial:41")
	return bool(dial.get("saving", true))

static func reach(dial: Dictionary) -> Vector2:
	LapSpy_distance_dial.lap("distance_dial:44")
	var ends: Array = dial.get("distance", [16.0, 96.0])
	LapSpy_distance_dial.lap("distance_dial:45")
	return Vector2(float(ends[0]), float(ends[1]))

static func grow(dial: Dictionary) -> float:
	LapSpy_distance_dial.lap("distance_dial:48")
	return float(dial.get("grow", 0.15))

static func starts(dial: Dictionary) -> Vector2:
	LapSpy_distance_dial.lap("distance_dial:51")
	var ends: Array = dial.get("starts", [0.05, 0.85])
	LapSpy_distance_dial.lap("distance_dial:52")
	return Vector2(float(ends[0]), float(ends[1]))

static func class_numbers(dial: Dictionary, kind: int) -> Dictionary:
	LapSpy_distance_dial.lap("distance_dial:55")
	return (dial.get("classes", {}) as Dictionary).get(NAMES.get(kind, ""), {})

static func size_far(dial: Dictionary, kind: int) -> float:
	LapSpy_distance_dial.lap("distance_dial:58")
	var numbers: Dictionary = class_numbers(dial, kind)
	LapSpy_distance_dial.lap("distance_dial:59")
	var follows: String = str(numbers.get("follows", ""))
	LapSpy_distance_dial.lap("distance_dial:60")
	if not follows.is_empty():
		LapSpy_distance_dial.lap("distance_dial:61")
		numbers = (dial.get("classes", {}) as Dictionary).get(follows, {})
	LapSpy_distance_dial.lap("distance_dial:62")
	return float(numbers.get("size_far", 1.0))

static func tier_of(dial: Dictionary) -> String:
	LapSpy_distance_dial.lap("distance_dial:65")
	return str(dial.get("tier", GraphicsWords.live_detail()))

static func budget(dial: Dictionary, tier: String = "") -> Dictionary:
	LapSpy_distance_dial.lap("distance_dial:68")
	return (dial.get("budget", {}) as Dictionary).get(tier_of(dial) if tier.is_empty() else tier, {})

static func _capped(dial: Dictionary, kind: int, key: String, tier: String) -> Variant:
	LapSpy_distance_dial.lap("distance_dial:71")
	return (budget(dial, tier).get(NAMES.get(kind, ""), {}) as Dictionary).get(key)

static func count_far(dial: Dictionary, kind: int, tier: String = "") -> float:
	LapSpy_distance_dial.lap("distance_dial:74")
	var own: float = maxf(float(class_numbers(dial, kind).get("count_far", 1.0)), 1.0)
	LapSpy_distance_dial.lap("distance_dial:75")
	var cap: Variant = _capped(dial, kind, "count_far", tier)
	LapSpy_distance_dial.lap("distance_dial:76")
	return own if cap == null else clampf(float(cap), 1.0, own)

static func most_extra(dial: Dictionary, kind: int, tier: String = "") -> int:
	LapSpy_distance_dial.lap("distance_dial:79")
	var own: int = int(class_numbers(dial, kind).get("most_extra", 60))
	LapSpy_distance_dial.lap("distance_dial:80")
	var cap: Variant = _capped(dial, kind, "most_extra", tier)
	LapSpy_distance_dial.lap("distance_dial:81")
	return own if cap == null else mini(int(cap), own)

static func filler_extra(dial: Dictionary, tier: String = "") -> int:
	LapSpy_distance_dial.lap("distance_dial:84")
	return int(budget(dial, tier).get("filler_extra", -1))

static func label_reach(dial: Dictionary, kind: StringName, size: float, tier: String = "") -> float:
	LapSpy_distance_dial.lap("distance_dial:87")
	var labels: Dictionary = dial.get("labels", {})
	LapSpy_distance_dial.lap("distance_dial:88")
	var base: float = float((labels.get("base", {}) as Dictionary).get(kind, INF))
	LapSpy_distance_dial.lap("distance_dial:89")
	var zoom: Dictionary = labels.get("zoom", {})
	LapSpy_distance_dial.lap("distance_dial:90")
	var factor: float = clampf(size / maxf(float(zoom.get("ref", 36.0)), 0.001), float(zoom.get("least", 0.25)), float(zoom.get("most", 12.0)))
	LapSpy_distance_dial.lap("distance_dial:91")
	var by_tier: float = float((labels.get("tier", {}) as Dictionary).get(tier_of(dial) if tier.is_empty() else tier, 1.0))
	LapSpy_distance_dial.lap("distance_dial:92")
	return base * by_tier * factor

static func label_fade(dial: Dictionary) -> float:
	LapSpy_distance_dial.lap("distance_dial:95")
	return clampf(float((dial.get("labels", {}) as Dictionary).get("fade", 0.25)), 0.0, 1.0)

static func hold_pixels(dial: Dictionary) -> float:
	LapSpy_distance_dial.lap("distance_dial:98")
	return float((dial.get("hold", {}) as Dictionary).get("pixels", 0.0))

static func held(dial: Dictionary, t: float, pixels: float) -> float:
	LapSpy_distance_dial.lap("distance_dial:101")
	var hold: Dictionary = dial.get("hold", {})
	LapSpy_distance_dial.lap("distance_dial:102")
	if not on(dial) or hold.is_empty() or t <= 0.0:
		LapSpy_distance_dial.lap("distance_dial:103")
		return 1.0
	LapSpy_distance_dial.lap("distance_dial:104")
	var most: float = maxf(float(hold.get("most", 12.0)), 1.0)
	LapSpy_distance_dial.lap("distance_dial:105")
	var wanted: float = clampf(hold_pixels(dial) / maxf(pixels, 0.001), 1.0, most)
	LapSpy_distance_dial.lap("distance_dial:106")
	var ramp: float = maxf(float(hold.get("ramp", 0.15)), 0.0001)
	LapSpy_distance_dial.lap("distance_dial:107")
	return lerpf(1.0, wanted, smoothstep(0.0, ramp, t))

static func landmark_at(dial: Dictionary, t: float, pixels: float) -> float:
	LapSpy_distance_dial.lap("distance_dial:110")
	if not on(dial) or t <= 0.0:
		LapSpy_distance_dial.lap("distance_dial:111")
		return 1.0
	LapSpy_distance_dial.lap("distance_dial:112")
	var numbers: Dictionary = class_numbers(dial, LANDMARK)
	LapSpy_distance_dial.lap("distance_dial:113")
	var wanted: float = minf(float(numbers.get("pixels", 0.0)) / maxf(pixels, 0.001), maxf(float(numbers.get("most", 1.0)), 1.0))
	LapSpy_distance_dial.lap("distance_dial:114")
	var ramp: float = maxf(float(numbers.get("ramp", 1.0)), 0.0001)
	LapSpy_distance_dial.lap("distance_dial:115")
	return maxf(lerpf(1.0, size_far(dial, LANDMARK), t), lerpf(1.0, wanted, smoothstep(0.0, ramp, t)))

static func structure_at(dial: Dictionary, t: float) -> float:
	LapSpy_distance_dial.lap("distance_dial:118")
	if not on(dial) or t <= 0.0:
		LapSpy_distance_dial.lap("distance_dial:119")
		return 1.0
	LapSpy_distance_dial.lap("distance_dial:120")
	var far: float = clampf(size_far(dial, STRUCTURE), 0.0, 1.0)
	LapSpy_distance_dial.lap("distance_dial:121")
	return clampf(lerpf(1.0, far, clampf(t, 0.0, 1.0)), far, 1.0)

static func zoom_of(dial: Dictionary, size: float, first_person: bool) -> float:
	LapSpy_distance_dial.lap("distance_dial:124")
	if first_person:
		LapSpy_distance_dial.lap("distance_dial:125")
		return 0.0
	LapSpy_distance_dial.lap("distance_dial:126")
	var ends: Array = dial.get("zoom", [40.0, 300.0])
	LapSpy_distance_dial.lap("distance_dial:127")
	return clampf(log(maxf(size, 0.001) / float(ends[0])) / log(float(ends[1]) / float(ends[0])), 0.0, 1.0)

static func t_of(dial: Dictionary, away: float) -> float:
	LapSpy_distance_dial.lap("distance_dial:130")
	var ends: Vector2 = reach(dial)
	LapSpy_distance_dial.lap("distance_dial:131")
	return clampf((away - ends.x) / maxf(ends.y - ends.x, 0.001), 0.0, 1.0)

static func t_at(dial: Dictionary, point: Vector3, focus: Vector3, zoom: float) -> float:
	LapSpy_distance_dial.lap("distance_dial:134")
	return maxf(t_of(dial, Vector2(point.x - focus.x, point.z - focus.z).length()), zoom)

static func size_at(dial: Dictionary, t: float, custom_data: Color) -> float:
	LapSpy_distance_dial.lap("distance_dial:137")
	if custom_data.g < 0.5:
		LapSpy_distance_dial.lap("distance_dial:138")
		return 1.0
	LapSpy_distance_dial.lap("distance_dial:139")
	var size: float = lerpf(1.0, custom_data.b, t)
	LapSpy_distance_dial.lap("distance_dial:140")
	if custom_data.r > 0.0 and not upright(custom_data):
		LapSpy_distance_dial.lap("distance_dial:141")
		size *= smoothstep(custom_data.r, custom_data.r + grow(dial), t)
	elif thinned(custom_data):
		LapSpy_distance_dial.lap("distance_dial:143")
		size *= faded_at(dial, t, -custom_data.r)
	LapSpy_distance_dial.lap("distance_dial:144")
	return size

static func thinned(custom_data: Color) -> bool:
	LapSpy_distance_dial.lap("distance_dial:147")
	return custom_data.r < 0.0 and custom_data.a == 0.0 and not upright(custom_data)

static func faded_at(dial: Dictionary, t: float, end: float) -> float:
	LapSpy_distance_dial.lap("distance_dial:150")
	if not on(dial) or is_inf(end):
		LapSpy_distance_dial.lap("distance_dial:151")
		return 1.0
	LapSpy_distance_dial.lap("distance_dial:152")
	return 1.0 - smoothstep(end, end + grow(dial), t)

static func size_now(dial: Dictionary, point: Vector3, kind: int, start: float, focus: Vector3, zoom: float) -> float:
	LapSpy_distance_dial.lap("distance_dial:155")
	return size_at(dial, t_at(dial, point, focus, zoom), custom(dial, kind, start))

static func peak(dial: Dictionary, kind: int, start: float) -> float:
	LapSpy_distance_dial.lap("distance_dial:158")
	return lerpf(1.0, size_far(dial, kind), start)

static func drop_at(dial: Dictionary, t: float, custom_data: Color) -> float:
	LapSpy_distance_dial.lap("distance_dial:161")
	return maxf(custom_data.a, 0.0) * (1.0 - size_at(dial, t, custom_data))

const PIVOT_STEP: float = 64.0
const PIVOT_SPAN: int = 2048

static func pivot_of(custom_data: Color) -> Vector3:
	LapSpy_distance_dial.lap("distance_dial:167")
	if custom_data.a <= 0.0 or upright(custom_data):
		LapSpy_distance_dial.lap("distance_dial:168")
		return Vector3.ZERO
	LapSpy_distance_dial.lap("distance_dial:169")
	var across := Vector2.ZERO
	LapSpy_distance_dial.lap("distance_dial:170")
	if custom_data.r < 0.0:
		LapSpy_distance_dial.lap("distance_dial:171")
		var v: float = -custom_data.r - 1.0
		LapSpy_distance_dial.lap("distance_dial:172")
		var qz: float = floorf(v / float(PIVOT_SPAN))
		LapSpy_distance_dial.lap("distance_dial:173")
		across = (Vector2(v - qz * PIVOT_SPAN, qz) - Vector2.ONE * (PIVOT_SPAN * 0.5)) / PIVOT_STEP
	LapSpy_distance_dial.lap("distance_dial:174")
	return Vector3(across.x, -custom_data.a, across.y)

static func drawn_at(dial: Dictionary, t: float, custom_data: Color, vertex: Vector3) -> Vector3:
	LapSpy_distance_dial.lap("distance_dial:177")
	var pivot: Vector3 = pivot_of(custom_data)
	LapSpy_distance_dial.lap("distance_dial:178")
	return pivot + (vertex - pivot) * size_at(dial, t, custom_data)

static func upright(custom_data: Color) -> bool:
	LapSpy_distance_dial.lap("distance_dial:181")
	return absf(custom_data.g - LINE) < 0.5 or absf(custom_data.g - LINE_THIN) < 0.5

static func spread_at(dial: Dictionary, t: float, custom_data: Color) -> float:
	LapSpy_distance_dial.lap("distance_dial:184")
	return 1.0 if upright(custom_data) else size_at(dial, t, custom_data)

static func lowered_at(dial: Dictionary, t: float, custom_data: Color, y: float) -> float:
	LapSpy_distance_dial.lap("distance_dial:187")
	return y - maxf(y + custom_data.a, 0.0) * (1.0 - size_at(dial, t, custom_data))

static func thinned_at(dial: Dictionary, t: float, custom_data: Color, xz: Vector2) -> Vector2:
	LapSpy_distance_dial.lap("distance_dial:190")
	if absf(custom_data.g - LINE_THIN) >= 0.5:
		LapSpy_distance_dial.lap("distance_dial:191")
		return xz
	LapSpy_distance_dial.lap("distance_dial:192")
	var across := Vector2(cos(custom_data.r), sin(custom_data.r))
	LapSpy_distance_dial.lap("distance_dial:193")
	return xz - across * xz.dot(across) * (1.0 - size_at(dial, t, custom_data))

const BEYOND: float = -1.0

static func hidden_by_window(window: Rect2, point: Vector3, custom_data: Color) -> bool:
	LapSpy_distance_dial.lap("distance_dial:198")
	return custom_data.g >= 0.5 and custom_data.a < 0.0 and not upright(custom_data) and point.x > window.position.x and point.x < window.end.x \
		and point.z > window.position.y and point.z < window.end.y

static func custom(dial: Dictionary, kind: int, start: float, lift: float = 0.0, pivot: Vector2 = Vector2.ZERO) -> Color:
	LapSpy_distance_dial.lap("distance_dial:202")
	if kind == OFF:
		LapSpy_distance_dial.lap("distance_dial:203")
		return Color(start, 0.0, 1.0, 0.0)
	LapSpy_distance_dial.lap("distance_dial:204")
	var r: float = start
	LapSpy_distance_dial.lap("distance_dial:205")
	var half: int = PIVOT_SPAN >> 1
	LapSpy_distance_dial.lap("distance_dial:206")
	var q := Vector2i(clampi(roundi(pivot.x * PIVOT_STEP) + half, 0, PIVOT_SPAN - 1), clampi(roundi(pivot.y * PIVOT_STEP) + half, 0, PIVOT_SPAN - 1))
	LapSpy_distance_dial.lap("distance_dial:207")
	if lift > 0.0 and q != Vector2i(half, half):
		LapSpy_distance_dial.lap("distance_dial:208")
		r = -float(1 + q.x + PIVOT_SPAN * q.y)
	LapSpy_distance_dial.lap("distance_dial:209")
	return Color(r, float(kind), size_far(dial, kind), lift)
