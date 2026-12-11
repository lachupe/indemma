class_name DistanceDial
extends RefCounted

const FILE: String = "res://data/render/distance_dial.json"
const TABLE: StringName = &"distance_dial"
const RICHEST: String = "far"
const DETAIL_KEY: String = "prop_detail"
const DETAILS: Array[String] = ["near", "normal", "far"]
const DETAIL_DEFAULT: String = "normal"

static func detail_word(value: Variant) -> String:
	var word: String = str(value)
	return word if word in DETAILS else DETAIL_DEFAULT

static func live_detail() -> String:
	return detail_word(ProjectSettings.get_setting("indemma/" + DETAIL_KEY, DETAIL_DEFAULT))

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
	if catalogue != null:
		var kept: Variant = catalogue.derived_get(TABLE, 0)
		if kept is Dictionary:
			return kept
	var shipped: Variant = JsonFile.fixed(FILE)
	return shipped if shipped is Dictionary else {"on": false}

static func use(catalogue: MapCatalogue, dial: Dictionary) -> void:
	catalogue.derived_set(TABLE, 0, dial)

static func with(key: String, value: Variant) -> Dictionary:
	var changed: Dictionary = numbers().duplicate(true)
	changed[key] = value
	return changed

static func on(dial: Dictionary) -> bool:
	return bool(dial.get("on", false))

static func saving(dial: Dictionary) -> bool:
	return bool(dial.get("saving", true))

static func reach(dial: Dictionary) -> Vector2:
	var ends: Array = dial.get("distance", [16.0, 96.0])
	return Vector2(float(ends[0]), float(ends[1]))

static func grow(dial: Dictionary) -> float:
	return float(dial.get("grow", 0.15))

static func starts(dial: Dictionary) -> Vector2:
	var ends: Array = dial.get("starts", [0.05, 0.85])
	return Vector2(float(ends[0]), float(ends[1]))

static func class_numbers(dial: Dictionary, kind: int) -> Dictionary:
	return (dial.get("classes", {}) as Dictionary).get(NAMES.get(kind, ""), {})

static func size_far(dial: Dictionary, kind: int) -> float:
	var numbers: Dictionary = class_numbers(dial, kind)
	var follows: String = str(numbers.get("follows", ""))
	if not follows.is_empty():
		numbers = (dial.get("classes", {}) as Dictionary).get(follows, {})
	return float(numbers.get("size_far", 1.0))

static func tier_of(dial: Dictionary) -> String:
	return str(dial.get("tier", live_detail()))

static func budget(dial: Dictionary, tier: String = "") -> Dictionary:
	return (dial.get("budget", {}) as Dictionary).get(tier_of(dial) if tier.is_empty() else tier, {})

static func _capped(dial: Dictionary, kind: int, key: String, tier: String) -> Variant:
	return (budget(dial, tier).get(NAMES.get(kind, ""), {}) as Dictionary).get(key)

static func count_far(dial: Dictionary, kind: int, tier: String = "") -> float:
	var own: float = maxf(float(class_numbers(dial, kind).get("count_far", 1.0)), 1.0)
	var cap: Variant = _capped(dial, kind, "count_far", tier)
	return own if cap == null else clampf(float(cap), 1.0, own)

static func most_extra(dial: Dictionary, kind: int, tier: String = "") -> int:
	var own: int = int(class_numbers(dial, kind).get("most_extra", 60))
	var cap: Variant = _capped(dial, kind, "most_extra", tier)
	return own if cap == null else mini(int(cap), own)

static func filler_extra(dial: Dictionary, tier: String = "") -> int:
	return int(budget(dial, tier).get("filler_extra", -1))

static func label_reach(dial: Dictionary, kind: StringName, size: float, tier: String = "") -> float:
	var labels: Dictionary = dial.get("labels", {})
	var base: float = float((labels.get("base", {}) as Dictionary).get(kind, INF))
	var zoom: Dictionary = labels.get("zoom", {})
	var factor: float = clampf(size / maxf(float(zoom.get("ref", 36.0)), 0.001), float(zoom.get("least", 0.25)), float(zoom.get("most", 12.0)))
	var by_tier: float = float((labels.get("tier", {}) as Dictionary).get(tier_of(dial) if tier.is_empty() else tier, 1.0))
	return base * by_tier * factor

static func label_fade(dial: Dictionary) -> float:
	return clampf(float((dial.get("labels", {}) as Dictionary).get("fade", 0.25)), 0.0, 1.0)

static func hold_pixels(dial: Dictionary) -> float:
	return float((dial.get("hold", {}) as Dictionary).get("pixels", 0.0))

static func held(dial: Dictionary, t: float, pixels: float) -> float:
	var hold: Dictionary = dial.get("hold", {})
	if not on(dial) or hold.is_empty() or t <= 0.0:
		return 1.0
	var most: float = maxf(float(hold.get("most", 12.0)), 1.0)
	var wanted: float = clampf(hold_pixels(dial) / maxf(pixels, 0.001), 1.0, most)
	var ramp: float = maxf(float(hold.get("ramp", 0.15)), 0.0001)
	return lerpf(1.0, wanted, smoothstep(0.0, ramp, t))

static func landmark_at(dial: Dictionary, t: float, pixels: float) -> float:
	if not on(dial) or t <= 0.0:
		return 1.0
	var numbers: Dictionary = class_numbers(dial, LANDMARK)
	var wanted: float = minf(float(numbers.get("pixels", 0.0)) / maxf(pixels, 0.001), maxf(float(numbers.get("most", 1.0)), 1.0))
	var ramp: float = maxf(float(numbers.get("ramp", 1.0)), 0.0001)
	return maxf(lerpf(1.0, size_far(dial, LANDMARK), t), lerpf(1.0, wanted, smoothstep(0.0, ramp, t)))

static func structure_at(dial: Dictionary, t: float) -> float:
	if not on(dial) or t <= 0.0:
		return 1.0
	var far: float = clampf(size_far(dial, STRUCTURE), 0.0, 1.0)
	return clampf(lerpf(1.0, far, clampf(t, 0.0, 1.0)), far, 1.0)

static func zoom_of(dial: Dictionary, size: float, first_person: bool) -> float:
	if first_person:
		return 0.0
	var ends: Array = dial.get("zoom", [40.0, 300.0])
	return clampf(log(maxf(size, 0.001) / float(ends[0])) / log(float(ends[1]) / float(ends[0])), 0.0, 1.0)

static func t_of(dial: Dictionary, away: float) -> float:
	var ends: Vector2 = reach(dial)
	return clampf((away - ends.x) / maxf(ends.y - ends.x, 0.001), 0.0, 1.0)

static func t_at(dial: Dictionary, point: Vector3, focus: Vector3, zoom: float) -> float:
	return maxf(t_of(dial, Vector2(point.x - focus.x, point.z - focus.z).length()), zoom)

static func size_at(dial: Dictionary, t: float, custom_data: Color) -> float:
	if custom_data.g < 0.5:
		return 1.0
	var size: float = lerpf(1.0, custom_data.b, t)
	if custom_data.r > 0.0 and not upright(custom_data):
		size *= smoothstep(custom_data.r, custom_data.r + grow(dial), t)
	return size

static func faded_at(dial: Dictionary, t: float, end: float) -> float:
	if not on(dial) or is_inf(end):
		return 1.0
	return 1.0 - smoothstep(end, end + grow(dial), t)

static func size_now(dial: Dictionary, point: Vector3, kind: int, start: float, focus: Vector3, zoom: float) -> float:
	return size_at(dial, t_at(dial, point, focus, zoom), custom(dial, kind, start))

static func peak(dial: Dictionary, kind: int, start: float) -> float:
	return lerpf(1.0, size_far(dial, kind), start)

static func drop_at(dial: Dictionary, t: float, custom_data: Color) -> float:
	return maxf(custom_data.a, 0.0) * (1.0 - size_at(dial, t, custom_data))

const PIVOT_STEP: float = 64.0
const PIVOT_SPAN: int = 2048

static func pivot_of(custom_data: Color) -> Vector3:
	if custom_data.a <= 0.0 or upright(custom_data):
		return Vector3.ZERO
	var across := Vector2.ZERO
	if custom_data.r < 0.0:
		var v: float = -custom_data.r - 1.0
		var qz: float = floorf(v / float(PIVOT_SPAN))
		across = (Vector2(v - qz * PIVOT_SPAN, qz) - Vector2.ONE * (PIVOT_SPAN * 0.5)) / PIVOT_STEP
	return Vector3(across.x, -custom_data.a, across.y)

static func drawn_at(dial: Dictionary, t: float, custom_data: Color, vertex: Vector3) -> Vector3:
	var pivot: Vector3 = pivot_of(custom_data)
	return pivot + (vertex - pivot) * size_at(dial, t, custom_data)

static func upright(custom_data: Color) -> bool:
	return absf(custom_data.g - LINE) < 0.5 or absf(custom_data.g - LINE_THIN) < 0.5

static func spread_at(dial: Dictionary, t: float, custom_data: Color) -> float:
	return 1.0 if upright(custom_data) else size_at(dial, t, custom_data)

static func lowered_at(dial: Dictionary, t: float, custom_data: Color, y: float) -> float:
	return y - maxf(y + custom_data.a, 0.0) * (1.0 - size_at(dial, t, custom_data))

static func thinned_at(dial: Dictionary, t: float, custom_data: Color, xz: Vector2) -> Vector2:
	if absf(custom_data.g - LINE_THIN) >= 0.5:
		return xz
	var across := Vector2(cos(custom_data.r), sin(custom_data.r))
	return xz - across * xz.dot(across) * (1.0 - size_at(dial, t, custom_data))

const BEYOND: float = -1.0

static func hidden_by_window(window: Rect2, point: Vector3, custom_data: Color) -> bool:
	return custom_data.g >= 0.5 and custom_data.a < 0.0 and not upright(custom_data) and point.x > window.position.x and point.x < window.end.x \
		and point.z > window.position.y and point.z < window.end.y

static func custom(dial: Dictionary, kind: int, start: float, lift: float = 0.0, pivot: Vector2 = Vector2.ZERO) -> Color:
	if kind == OFF:
		return Color(start, 0.0, 1.0, 0.0)
	var r: float = start
	var half: int = PIVOT_SPAN >> 1
	var q := Vector2i(clampi(roundi(pivot.x * PIVOT_STEP) + half, 0, PIVOT_SPAN - 1), clampi(roundi(pivot.y * PIVOT_STEP) + half, 0, PIVOT_SPAN - 1))
	if lift > 0.0 and q != Vector2i(half, half):
		r = -float(1 + q.x + PIVOT_SPAN * q.y)
	return Color(r, float(kind), size_far(dial, kind), lift)
