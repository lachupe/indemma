class_name RoadOffsets
extends RefCounted
const LapSpy_road_offsets = preload("res://tools/lap_spy.gd")


const OFFSET_STEP: float = 16.0
const OFFSET_ZERO: int = 128
const ALONG_EPSILON: float = 0.0001
const SIDES: Array[String] = ["west", "north", "east", "south"]
const BACK_LEADS: int = 1
const BACK_SECRET: int = 2

static func zero() -> PackedByteArray:
	LapSpy_road_offsets.lap("road_offsets:13")
	return PackedByteArray([OFFSET_ZERO, OFFSET_ZERO, OFFSET_ZERO, OFFSET_ZERO])

static func offsets(facts: Dictionary, enabled: bool = false, secrets: Dictionary = {}) -> PackedByteArray:
	LapSpy_road_offsets.lap("road_offsets:16")
	var values := PackedByteArray([OFFSET_ZERO, OFFSET_ZERO, OFFSET_ZERO, OFFSET_ZERO])
	LapSpy_road_offsets.lap("road_offsets:17")
	var id: String = facts["id"]
	LapSpy_road_offsets.lap("road_offsets:18")
	var rect: Rect2 = facts["rect"]
	LapSpy_road_offsets.lap("road_offsets:19")
	var dims: Vector2 = facts["dims"]
	LapSpy_road_offsets.lap("road_offsets:20")
	var sides: Array = facts["sides"]
	LapSpy_road_offsets.lap("road_offsets:21")
	for side: int in range(4):
		LapSpy_road_offsets.lap("road_offsets:22")
		var here: Dictionary = sides[side]
		LapSpy_road_offsets.lap("road_offsets:23")
		var across: int = partner(here, id, side, enabled, secrets)
		LapSpy_road_offsets.lap("road_offsets:24")
		var span: Vector2 = side_span(rect, side)
		LapSpy_road_offsets.lap("road_offsets:25")
		var along: float = (span.x + span.y) * 0.5
		LapSpy_road_offsets.lap("road_offsets:26")
		if across >= 0:
			LapSpy_road_offsets.lap("road_offsets:27")
			var at: Variant = here["crossing"][across]
			LapSpy_road_offsets.lap("road_offsets:28")
			if at is Vector2 and not is_nan((at as Vector2).x):
				LapSpy_road_offsets.lap("road_offsets:29")
				along = clampf((at as Vector2).y if (side & 1) == 0 else (at as Vector2).x, span.x, span.y)
		LapSpy_road_offsets.lap("road_offsets:30")
		var toward: Vector3 = toward_at(rect, side, along)
		LapSpy_road_offsets.lap("road_offsets:31")
		var offset: float = toward.z * dims.y if (side & 1) == 0 else toward.x * dims.x
		LapSpy_road_offsets.lap("road_offsets:32")
		values[side] = clampi(roundi(offset * OFFSET_STEP) + OFFSET_ZERO, 0, 255)
	LapSpy_road_offsets.lap("road_offsets:33")
	return values

static func partner(here: Dictionary, id: String, side: int, enabled: bool, secrets: Dictionary) -> int:
	LapSpy_road_offsets.lap("road_offsets:36")
	var next: PackedStringArray = here["next"]
	LapSpy_road_offsets.lap("road_offsets:37")
	var back: PackedByteArray = here["back"]
	LapSpy_road_offsets.lap("road_offsets:38")
	if not unknown(enabled, secrets, id, SIDES[side], bool(here["secret"])):
		LapSpy_road_offsets.lap("road_offsets:39")
		for target: String in here["targets"] as PackedStringArray:
			LapSpy_road_offsets.lap("road_offsets:40")
			var k: int = next.find(target)
			LapSpy_road_offsets.lap("road_offsets:41")
			if k >= 0:
				LapSpy_road_offsets.lap("road_offsets:42")
				return k
	LapSpy_road_offsets.lap("road_offsets:43")
	var back_way: String = SIDES[(side + 2) & 3]
	LapSpy_road_offsets.lap("road_offsets:44")
	for k: int in range(next.size()):
		LapSpy_road_offsets.lap("road_offsets:45")
		if back[k] & BACK_LEADS and not unknown(enabled, secrets, next[k], back_way, bool(back[k] & BACK_SECRET)):
			LapSpy_road_offsets.lap("road_offsets:46")
			return k
	LapSpy_road_offsets.lap("road_offsets:47")
	return -1

static func unknown(enabled: bool, secrets: Dictionary, id: String, direction: String, secret: bool) -> bool:
	LapSpy_road_offsets.lap("road_offsets:50")
	return enabled and secret and not (secrets.get(id, {}) as Dictionary).has(direction)

static func side_span(rect: Rect2, side: int) -> Vector2:
	LapSpy_road_offsets.lap("road_offsets:53")
	return Vector2(rect.position.y, rect.end.y) if (side & 1) == 0 else Vector2(rect.position.x, rect.end.x)

static func toward_at(rect: Rect2, side: int, at: float) -> Vector3:
	LapSpy_road_offsets.lap("road_offsets:56")
	var span: Vector2 = side_span(rect, side)
	LapSpy_road_offsets.lap("road_offsets:57")
	var along: float = ((at - span.x) / maxf(span.y - span.x, ALONG_EPSILON) - 0.5) * Grid.SIZE
	LapSpy_road_offsets.lap("road_offsets:58")
	if is_zero_approx(along):
		LapSpy_road_offsets.lap("road_offsets:59")
		return Vector3.ZERO
	LapSpy_road_offsets.lap("road_offsets:60")
	return Vector3(0.0, 0.0, -along) if (side & 1) == 0 else Vector3(along, 0.0, 0.0)
