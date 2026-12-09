class_name RoadOffsets
extends RefCounted


const OFFSET_STEP: float = 16.0
const OFFSET_ZERO: int = 128
const ALONG_EPSILON: float = 0.0001
const SIDES: Array[String] = ["west", "north", "east", "south"]
const BACK_LEADS: int = 1
const BACK_SECRET: int = 2

static func zero() -> PackedByteArray:
	return PackedByteArray([OFFSET_ZERO, OFFSET_ZERO, OFFSET_ZERO, OFFSET_ZERO])

static func offsets(facts: Dictionary, enabled: bool = false, secrets: Dictionary = {}) -> PackedByteArray:
	var values := PackedByteArray([OFFSET_ZERO, OFFSET_ZERO, OFFSET_ZERO, OFFSET_ZERO])
	var id: String = facts["id"]
	var rect: Rect2 = facts["rect"]
	var dims: Vector2 = facts["dims"]
	var sides: Array = facts["sides"]
	for side: int in range(4):
		var here: Dictionary = sides[side]
		var across: int = partner(here, id, side, enabled, secrets)
		var span: Vector2 = side_span(rect, side)
		var along: float = (span.x + span.y) * 0.5
		if across >= 0:
			var at: Variant = here["crossing"][across]
			if at is Vector2 and not is_nan((at as Vector2).x):
				along = clampf((at as Vector2).y if (side & 1) == 0 else (at as Vector2).x, span.x, span.y)
		var toward: Vector3 = toward_at(rect, side, along)
		var offset: float = toward.z * dims.y if (side & 1) == 0 else toward.x * dims.x
		values[side] = clampi(roundi(offset * OFFSET_STEP) + OFFSET_ZERO, 0, 255)
	return values

static func partner(here: Dictionary, id: String, side: int, enabled: bool, secrets: Dictionary) -> int:
	var next: PackedStringArray = here["next"]
	var back: PackedByteArray = here["back"]
	if not unknown(enabled, secrets, id, SIDES[side], bool(here["secret"])):
		for target: String in here["targets"] as PackedStringArray:
			var k: int = next.find(target)
			if k >= 0:
				return k
	var back_way: String = SIDES[(side + 2) & 3]
	for k: int in range(next.size()):
		if back[k] & BACK_LEADS and not unknown(enabled, secrets, next[k], back_way, bool(back[k] & BACK_SECRET)):
			return k
	return -1

static func unknown(enabled: bool, secrets: Dictionary, id: String, direction: String, secret: bool) -> bool:
	return enabled and secret and not (secrets.get(id, {}) as Dictionary).has(direction)

static func side_span(rect: Rect2, side: int) -> Vector2:
	return Vector2(rect.position.y, rect.end.y) if (side & 1) == 0 else Vector2(rect.position.x, rect.end.x)

static func toward_at(rect: Rect2, side: int, at: float) -> Vector3:
	var span: Vector2 = side_span(rect, side)
	var along: float = ((at - span.x) / maxf(span.y - span.x, ALONG_EPSILON) - 0.5) * Grid.SIZE
	if is_zero_approx(along):
		return Vector3.ZERO
	return Vector3(0.0, 0.0, -along) if (side & 1) == 0 else Vector3(along, 0.0, 0.0)
