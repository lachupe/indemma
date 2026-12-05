class_name RoadFacts
extends RefCounted


const OFFSET_STEP: float = 16.0
const OFFSET_ZERO: int = 128
const ALONG_EPSILON: float = 0.0001
const SIDES: Array[String] = ["west", "north", "east", "south"]
const BACK_LEADS: int = 1
const BACK_SECRET: int = 2

static func centred_cell(layout: MapLayout, id: String) -> Variant:
	var rect: Rect2 = layout.rect_of(id)
	if not rect.size.is_equal_approx(Vector2.ONE) \
			or not is_equal_approx(clampf(layout.scale_of(id) / ReliefScale.of(layout, id), 0.01, 1.0), 1.0):
		return null
	var centre: Vector2 = rect.get_center()
	var cell := Vector2i(roundi(centre.x), roundi(centre.y))
	return cell if centre.is_equal_approx(Vector2(cell)) else null

static func snapshot(catalogue: MapCatalogue, layout: MapLayout, id: String) -> Dictionary:
	var exits: Dictionary = catalogue.rooms[id]["exits"]
	var lists: Array = []
	for side: int in range(4):
		lists.append(layout.beside(id, side))
	var near: PackedStringArray = []
	if has_secret(catalogue, id):
		near.append(id)
	for side: int in range(4):
		for other: Variant in lists[side]:
			var room: String = str(other)
			if not near.has(room) and catalogue.rooms.has(room) and has_secret(catalogue, room):
				near.append(room)
	var sides: Array[Dictionary] = []
	for side: int in range(4):
		if layout.edge_cells(id, side).size() > 1:
			return {}
		var entry: Dictionary = exits.get(SIDES[side], {})
		var targets: PackedStringArray = []
		for target: Variant in entry.get("outgoing", []):
			targets.append(str(target))
		var next: PackedStringArray = []
		var back := PackedByteArray()
		var back_way: String = SIDES[(side + 2) & 3]
		for other: Variant in lists[side]:
			var room: String = str(other)
			next.append(room)
			var bits: int = 0
			if catalogue.rooms.has(room):
				var way: Dictionary = (catalogue.rooms[room]["exits"] as Dictionary).get(back_way, {})
				if id in (way.get("outgoing", []) as Array):
					bits |= BACK_LEADS
				if MapPresentation.secret_door(way):
					bits |= BACK_SECRET
			back.append(bits)
		var here: Dictionary = {"next": next, "targets": targets, "secret": MapPresentation.secret_door(entry), "back": back}
		var crossing := PackedVector2Array()
		var every: bool = not near.is_empty()
		var only: int = -1 if every else partner(here, id, side, false, {})
		for k: int in range(next.size()):
			crossing.append(RectIndex.way_crossing(layout, id, next[k], lists) if every or k == only else MapLayout.NO_CROSSING)
		here["crossing"] = crossing
		sides.append(here)
	return {"id": id, "rect": layout.rect_of(id), "dims": layout.dims_of(id), "sides": sides, "near": near}

static func has_secret(catalogue: MapCatalogue, id: String) -> bool:
	var exits: Dictionary = catalogue.rooms[id]["exits"]
	for direction: String in exits:
		if MapPresentation.secret_door(exits[direction]):
			return true
	return false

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
			var at: Vector2 = (here["crossing"] as PackedVector2Array)[across]
			if not is_nan(at.x):
				along = clampf(at.y if (side & 1) == 0 else at.x, span.x, span.y)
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
