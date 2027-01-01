class_name GroundWays
extends RefCounted


const FACE_GRADE: float = 1.6
const FACE_LEAST: float = 1.2
const FLAT: float = 0.3
const SAMPLE: float = 0.5
const REACH_CELLS: float = 2.5

const MODEL_GRADE: float = 0.6
const MODEL_INSET: float = 0.5

const HAND_PIECES: Dictionary = {"stairs": "steps", "winding": "steps", "slope": "path", "climb": "ladder", "ladder": "ladder",
	"rope": "rope", "rope_ladder": "rope", "trapdoor": "ladder", "ledge": "ledge"}
const KIND_OF: Dictionary = {"path": "slope", "steps": "stairs", "ladder": "ladder", "rope": "rope_ladder", "arrow": "slope",
	"model": "stairs", "ledge": "slope"}

static func applies(layout: MapLayout, id: String, far: String, laid: bool = false, deck: String = "") -> bool:
	if layout == null or far.is_empty() or far == id or not layout.room_table.has(far) or not layout.room_table.has(id):
		return false
	if layout.frame_of(id) != layout.frame_of(far):
		return false
	if not laid and (layout.realised(id) or layout.realised(far)) \
			and not (layout.realised(id) and layout.realised(far) and layout.space_of(id) == layout.space_of(far)):
		return false
	var a: Rect2 = layout.rect_of(id)
	var b: Rect2 = layout.rect_of(far)
	if a.intersects(b) and not (a.end.x <= b.position.x + 0.001 or b.end.x <= a.position.x + 0.001
			or a.end.y <= b.position.y + 0.001 or b.end.y <= a.position.y + 0.001):
		return layout.ground.is_fixed(id) or layout.ground.is_fixed(far) or (not deck.is_empty() and deck in [id, far])
	var apart: Vector2 = b.get_center() - a.get_center()
	return maxf(absf(apart.x), absf(apart.y)) <= REACH_CELLS and not crosses_room(layout, id, far)

static func crosses_room(layout: MapLayout, id: String, far: String) -> bool:
	var frame: StringName = layout.frame_of(id)
	var from: Vector2 = layout.rect_of(id).get_center()
	var to: Vector2 = layout.rect_of(far).get_center()
	var leaves: float = span_in(layout.rect_of(id), from, to).y
	var enters: float = span_in(layout.rect_of(far), from, to).x
	var least: float = WayRules.PIECE_CROSS / Grid.SIZE
	var run: float = from.distance_to(to)
	var reach: Rect2 = Rect2(from, Vector2.ZERO).expand(to).grow(least)
	var lo: int = mini(layout.storey_of(id), layout.storey_of(far))
	var hi: int = maxi(layout.storey_of(id), layout.storey_of(far))
	for storey: int in range(lo, hi + 1):
		for other: String in layout.taken_by(reach, frame, storey, [id, far]):
			var inside: Vector2 = span_in(layout.rect_in(other, frame), from, to)
			if (minf(inside.y, enters) - maxf(inside.x, leaves)) * run > least:
				return true
	return false

static func span_in(rect: Rect2, from: Vector2, to: Vector2) -> Vector2:
	var first: float = 0.0
	var last: float = 1.0
	for axis: int in range(2):
		var step: float = to[axis] - from[axis]
		var low: float = rect.position[axis] - from[axis]
		var high: float = rect.end[axis] - from[axis]
		if is_zero_approx(step):
			if low > 0.0 or high < 0.0:
				return Vector2(1.0, 0.0)
			continue
		first = maxf(first, minf(low / step, high / step))
		last = minf(last, maxf(low / step, high / step))
	return Vector2(first, last)

static func side_toward(layout: MapLayout, id: String, far: String) -> int:
	var apart: Vector2 = layout.rect_of(far).get_center() - layout.rect_of(id).get_center()
	if absf(apart.x) >= absf(apart.y):
		return 2 if apart.x > 0.0 else 0
	return 1 if apart.y > 0.0 else 3

static func on_land(layout: MapLayout, a: String, b: String) -> bool:
	var ground: GroundHeight = layout.ground
	return ground.has_land() and layout.frame_of(a) == MapLayout.WORLD and ground.land_holds(a) and ground.land_holds(b)

static func aloft_climb(ground: GroundHeight, lo: String, hi: String, a: Vector3, b: Vector3) -> String:
	return "ladder" if (ground.is_aloft(lo) or ground.is_aloft(hi)) and absf(b.y - a.y) >= FACE_LEAST else ""

static func plan(layout: MapLayout, id: String, far: String, hand: String = "", model: String = "", beside: int = -1,
		words: String = "", text: String = "", fall_aside: float = 0.0, deck: String = "", deck_edge: float = 0.0, deck_room: String = "") -> Dictionary:
	if not applies(layout, id, far, not model.is_empty(), deck_room):
		return {}
	var lo: String = id if id < far else far
	var hi: String = far if lo == id else id
	var ground: GroundHeight = layout.ground
	var a: Vector3 = end_of(layout, lo, hi)
	var b: Vector3 = end_of(layout, hi, lo)
	if not model.is_empty():
		var laid: Array = model_ends(layout, lo, hi, a, b)
		var way: Dictionary = between(layout, laid[0], laid[1], on_land(layout, lo, hi), hand, false, true)
		way["model"] = model
		way["lo"] = lo
		way["hi"] = hi
		var lower: bool = (laid[0] as Vector3).y <= (laid[1] as Vector3).y
		way["builder"] = drawer(layout, lo if lower else hi, hi if lower else lo)
		return way
	var ladder: Dictionary = {}
	if layout.rect_of(lo).intersects(layout.rect_of(hi)) and (ground.is_fixed(lo) or ground.is_fixed(hi) or not deck_room.is_empty()):
		var deck_id: String = deck_room if not deck_room.is_empty() else (lo if ground.is_fixed(lo) else hi)
		var under: String = hi if deck_id == lo else lo
		var edge: Vector3 = way_end(layout, deck_id, under)
		var foot := Vector3(edge.x, ground.at(edge.x, edge.z) if ground.land_holds(under) else ground.stand_height(under), edge.z)
		if beside >= 0 and deck == "ladder":
			ladder = deck_ladder(layout, deck_id, under, beside, deck_edge)
			if ladder.is_empty():
				return {}
			edge = ladder["head"]
			foot = ladder["foot"]
		elif beside >= 0:
			var flights: Array = beside_ends(layout, deck_id, under, beside)
			edge = flights[0]
			foot = flights[1]
			hand = "stairs"
		a = edge if deck_id == lo else foot
		b = foot if deck_id == lo else edge
	else:
		var aside: Vector3 = aside_of(layout, lo, hi, fall_aside)
		if aside != Vector3.ZERO:
			a = shifted_end(layout, lo, a, aside)
			b = shifted_end(layout, hi, b, aside)
		var spanned: Array[Vector3] = over_the_water(layout, lo, hi, a, b)
		a = spanned[0]
		b = spanned[1]
	var pair: Array = [lo, hi]
	pair.sort()
	var climb: String = aloft_climb(ground, lo, hi, a, b) if hand.is_empty() else ""
	var result: Dictionary = between(layout, a, b, on_land(layout, lo, hi), climb if hand.is_empty() else hand, not ladder.is_empty() or
		(beside < 0 and (not is_nan(WayRules.deck_drop(layout, lo, hi, "up")) or not is_nan(WayRules.deck_drop(layout, lo, hi, "down")))),
		false, ground.has_land() and ground.land_holds(lo), ground.has_land() and ground.land_holds(hi), words, wide_enough(layout, lo, hi))
	if not climb.is_empty():
		result["chosen_by"] = "aloft"
	if beside >= 0:
		result["beside"] = beside
	if not ladder.is_empty():
		result["deck_ladder"] = ladder
	elif beside >= 0 and deck != "ladder":
		result["deck_flight"] = true
	if not bool(result["land"]) and hand.is_empty() and str(result["piece"]) == "arrow" and float(result["run"]) >= SAMPLE:
		return {}
	if hand.is_empty() and ground.reach_of(lo) > 0 and ground.reach_of(lo) == ground.reach_of(hi):
		as_piece(result, "arrow", "water")
	SideWays.mark(result, layout, lo, hi, hand); result["lo"] = lo
	result["hi"] = hi
	look_of(result, hand, text, "|".join(PackedStringArray(pair)))
	result["builder"] = drawer(layout, lo if a.y <= b.y else hi, hi if a.y <= b.y else lo)
	if result.has("stages"):
		result["stages"] = land_stages(layout, result, maxf(ground.stand_height(lo), ground.stand_height(hi)))
	return result

const PASSAGE_GRADE: float = MODEL_GRADE

static func passage(layout: MapLayout, way: Dictionary, kind: String, text: String) -> Dictionary:
	if str(way.get("piece", "arrow")) in ["arrow", "model", "rope"]:
		return {}
	var lo: String = str(way["lo"])
	var hi: String = str(way["hi"])
	var a: Vector3 = way["a"]
	var b: Vector3 = way["b"]
	var low_id: String = lo if a.y <= b.y else hi
	var low: Vector3 = a if low_id == lo else b
	var high: Vector3 = b if low_id == lo else a
	var flat := Vector2(low.x - high.x, low.z - high.z)
	var run: float = flat.length()
	var wanted: float = absf(high.y - low.y) / PASSAGE_GRADE
	if run > 0.001 and wanted > run:
		var away: Vector2 = flat / run
		var rect: Rect2 = layout.rect_of(low_id)
		var west: float = rect.position.x * Grid.SIZE + MODEL_INSET
		var east: float = rect.end.x * Grid.SIZE - MODEL_INSET
		var north: float = -rect.end.y * Grid.SIZE + MODEL_INSET
		var south: float = -rect.position.y * Grid.SIZE - MODEL_INSET
		var reach: float = wanted
		for axis: int in range(2):
			var step: float = away[axis]
			var from: float = high.x if axis == 0 else high.z
			var lo_edge: float = west if axis == 0 else north
			var hi_edge: float = east if axis == 0 else south
			if step > 0.0001:
				reach = minf(reach, (hi_edge - from) / step)
			elif step < -0.0001:
				reach = minf(reach, (lo_edge - from) / step)
		reach = maxf(reach, run)
		low = Vector3(high.x + away.x * reach, low.y, high.z + away.y * reach)
	var result: Dictionary = between(layout, low if low_id == lo else high, high if low_id == lo else low, false, "", false, true)
	if kind == "water":
		as_piece(result, "arrow", "water")
	else:
		as_piece(result, "path" if kind == "slope" else "steps", "side passage")
	result["branch"] = "side passage"
	result["lo"] = lo
	result["hi"] = hi
	var pair: Array = [lo, hi]
	pair.sort()
	look_of(result, "", text, "|".join(PackedStringArray(pair)))
	result["builder"] = drawer(layout, low_id, hi if low_id == lo else lo)
	return result

const PASSAGE_KEEP: float = 4.0

static func passage_open(layout: MapLayout, id: String, far: String, from: Vector3, to: Vector3) -> float:
	const SAMPLES: int = 64
	var storey: int = layout.storey_of(id)
	var frame: StringName = layout.frame_of(id)
	var cells: Array[Rect2] = []
	for other: Variant in layout.room_table.ids():
		var key: String = str(other)
		if key == id or key == far or layout.storey_of(key) != storey or layout.frame_of(key) != frame:
			continue
		var rect: Rect2 = layout.rect_of(key)
		var cell := Rect2(rect.get_center() - Vector2(0.5, 0.5), Vector2.ONE).merge(rect)
		cells.append(Rect2(cell.position * Grid.SIZE, cell.size * Grid.SIZE).grow(PASSAGE_KEEP))
	if cells.is_empty():
		return 1.0
	for i: int in range(SAMPLES + 1):
		var p: Vector3 = from.lerp(to, float(i) / SAMPLES)
		var plan := Vector2(p.x, -p.z)
		for cell: Rect2 in cells:
			if cell.has_point(plan):
				return float(maxi(i - 1, 0)) / SAMPLES
	return 1.0

static func passage_ends(layout: MapLayout, id: String, way: Dictionary, from: float = 0.0) -> Array:
	var a: Vector3 = way["a"]
	var b: Vector3 = way["b"]
	var foot: Vector3 = a if a.y <= b.y else b
	var head: Vector3 = b if a.y <= b.y else a
	var ends: PackedVector3Array = WayShape.local_points(layout, id, PackedVector3Array([foot.lerp(head, from), head]))
	var out: Array = []
	for p: Vector3 in ends:
		out.append_array([snappedf(p.x, 0.01), snappedf(-p.z, 0.01), snappedf(p.y, 0.01)])
	return out

static func aside_of(layout: MapLayout, lo: String, hi: String, fall_aside: float = 0.0) -> Vector3:
	if fall_aside == 0.0:
		return aside_of_mouth(layout, lo, hi)
	var side: int = side_toward(layout, lo, hi)
	return (Vector3(FALL_ASIDE, 0.0, 0.0) if side == 1 or side == 3 else Vector3(0.0, 0.0, -FALL_ASIDE)) * fall_aside

const FALL_ASIDE: float = Grid.SIZE

const MOUTH_ASIDE: float = 5.0

static func aside_of_mouth(layout: MapLayout, lo: String, hi: String) -> Vector3:
	for pair: Array in [[lo, hi], [hi, lo]]:
		var side: int = side_toward(layout, str(pair[0]), str(pair[1]))
		for portal: Dictionary in layout.portals_from(str(pair[0])):
			if str(portal.get("look", "")) == "model" and str(portal.get("dir", "")) == Grid.SIDES[side]:
				return Vector3(MOUTH_ASIDE, 0.0, 0.0) if side == 1 or side == 3 else Vector3(0.0, 0.0, -MOUTH_ASIDE)
	return Vector3.ZERO

static func shifted_end(layout: MapLayout, id: String, end: Vector3, aside: Vector3) -> Vector3:
	var rect: Rect2 = layout.rect_of(id)
	var moved: Vector3 = end + aside
	moved.x = clampf(moved.x, rect.position.x * Grid.SIZE + EDGE_KEEP, maxf(rect.end.x * Grid.SIZE - EDGE_KEEP, rect.position.x * Grid.SIZE + EDGE_KEEP))
	moved.z = clampf(moved.z, -rect.end.y * Grid.SIZE + EDGE_KEEP, maxf(-rect.position.y * Grid.SIZE - EDGE_KEEP, -rect.end.y * Grid.SIZE + EDGE_KEEP))
	var ground: GroundHeight = layout.ground
	if ground.has_land() and ground.land_holds(id):
		moved.y = ground.at(moved.x, moved.z)
		moved = meet_floor(layout, id, moved)
	return moved

static func within(layout: MapLayout, rid: String, point: Vector3) -> bool:
	var rect: Rect2 = layout.rect_of(rid)
	return point.x >= rect.position.x * Grid.SIZE and point.x <= rect.end.x * Grid.SIZE and point.z >= -rect.end.y * Grid.SIZE and point.z <= -rect.position.y * Grid.SIZE

static func over_the_water(layout: MapLayout, lo: String, hi: String, a: Vector3, b: Vector3) -> Array[Vector3]:
	var ground: GroundHeight = layout.ground
	var same: Array[Vector3] = [a, b]
	if not (ground.reach_of(lo) > 0 and ground.reach_of(hi) > 0 and ground.reach_of(lo) != ground.reach_of(hi)):
		return same
	var lo_stand: float = ground.stand_height(lo)
	var hi_stand: float = ground.stand_height(hi)
	if absf(lo_stand - hi_stand) < FACE_LEAST:
		return same
	var rising: bool = lo_stand < hi_stand
	var low: Vector3 = a if rising else b
	var high: Vector3 = b if rising else a
	var bottom: float = minf(lo_stand, hi_stand)
	var top: float = maxf(lo_stand, hi_stand)
	var run: float = Vector2(high.x - low.x, high.z - low.z).length()
	var count: int = int(floorf(run / SAMPLE))
	if count < 2:
		return same
	var points := PackedVector3Array()
	var heights := PackedFloat32Array()
	for i: int in range(count + 1):
		var p: Vector3 = low.lerp(high, i * SAMPLE / run)
		points.append(p)
		heights.append(ground.at(p.x, p.z))
	var first: int = 0
	while first < count and heights[first + 1] <= bottom + FLAT:
		first += 1
	var last: int = count
	while last > first + 1 and heights[last - 1] >= top - FLAT:
		last -= 1
	var below: String = lo if rising else hi
	var above: String = hi if rising else lo
	while first > 0 and not within(layout, below, points[first]):
		first -= 1
	while last < count and not within(layout, above, points[last]):
		last += 1
	var foot := Vector3(points[first].x, maxf(heights[first], bottom), points[first].z)
	var head := Vector3(points[last].x, maxf(heights[last], top), points[last].z)
	var spanned: Array[Vector3] = [foot, head]
	if not rising:
		spanned.reverse()
	return spanned

static func wide_enough(layout: MapLayout, lo: String, hi: String) -> bool:
	var apart: Vector2 = layout.rect_of(hi).get_center() - layout.rect_of(lo).get_center()
	var across := Vector2(absf(apart.y), absf(apart.x)).normalized() if apart.length() > 0.001 else Vector2(1.0, 0.0)
	for id: String in [lo, hi]:
		var size: Vector2 = layout.rect_of(id).size
		if absf(size.x * across.x) + absf(size.y * across.y) < LEDGE_ROOM - 0.001:
			return false
	return true

static func drawer(layout: MapLayout, low: String, high: String) -> String:
	if leads(layout, low, high) or not leads(layout, high, low):
		return low
	return high

static func leads(layout: MapLayout, from: String, to: String) -> bool:
	for direction: String in MapLayout.VERTICAL:
		if to in layout.room_table.leads(from, direction):
			return true
	return false

const BESIDE_IN: float = 1.6
const BESIDE_GRADE: float = 0.9

static func outer_edge(deck: String, along: Vector3, out: Vector3, u: float) -> float:
	var half: float = WayShape.deck_width() * 0.5
	var yaw: float = 0.0
	var rooms: Dictionary = TypedRead.dict_of(TypedRead.dict_of(JsonFile.cached(BridgeCatalogue.PATH)).get("rooms", {}))
	for raw: Variant in rooms.values():
		var room: Dictionary = TypedRead.dict_of(raw)
		if str(int(TypedRead.num(room, "map_id", -1))) != deck or TypedRead.text(room, "role") != "span":
			continue
		var walk: Dictionary = BridgeCatalogue.walk_of(TypedRead.text(room, "model"))
		if walk.is_empty():
			break
		half = TypedRead.num(walk, "outer") * TypedRead.num(room, BridgeCatalogue.FIT_SCALE, 1.0) * 0.5
		yaw = deg_to_rad(TypedRead.num(room, BridgeCatalogue.FIT_YAW, 0.0))
		break
	var turned: Vector3 = along.rotated(Vector3.UP, yaw)
	return (u * turned.dot(out) + half) / cos(yaw)

static func beside_ends(layout: MapLayout, deck: String, under: String, side: int) -> Array:
	var ground: GroundHeight = layout.ground
	var middle: Vector2 = layout.rect_of(deck).get_center()
	var centre := Vector3(middle.x * Grid.SIZE, 0.0, -middle.y * Grid.SIZE)
	var along := Vector3(Grid.OFFSETS[side].x, 0.0, -Grid.OFFSETS[side].y)
	var across := Vector3(-along.z, 0.0, along.x)
	var u: float = Grid.SIZE * 0.5 - BESIDE_IN
	var out: float = maxf(outer_edge(deck, along, across, u), outer_edge(deck, along, across, 0.0)) + WayShape.width() * 0.5
	var head: Vector3 = centre + along * u + across * out
	head.y = ground.stand_height(deck)
	var low: float = ground.at(head.x, head.z) if ground.land_holds(under) else ground.stand_height(under)
	var run: float = clampf(absf(head.y - low) / BESIDE_GRADE, WayShape.width(), Grid.SIZE * 0.5 - BESIDE_IN)
	var foot: Vector3 = head - along * run
	foot.y = ground.at(foot.x, foot.z) if ground.land_holds(under) else ground.stand_height(under)
	return [head, foot]

const LADDER_LEAST: float = 1.0
const LADDER_OUT: float = 0.3
const LADDER_HALF: float = 0.35
const LADDER_FOOT_OUT: float = 0.2
const LADDER_FOOT_IN: float = 0.15
const BANK_ABOVE: float = 1.5
const BANK_SLOPE_MOST: float = 1.2

static func ladder_frame(layout: MapLayout, deck: String, side: int) -> Array[Vector3]:
	var middle: Vector2 = layout.rect_of(deck).get_center()
	return [Vector3(middle.x * Grid.SIZE, 0.0, -middle.y * Grid.SIZE), Vector3(Grid.OFFSETS[side].x, 0.0, -Grid.OFFSETS[side].y)]

static func ladder_low(layout: MapLayout, under: String, point: Vector3) -> float:
	var ground: GroundHeight = layout.ground
	return ground.at(point.x, point.z) if ground.land_holds(under) else ground.stand_height(under)

static func ladder_hung(layout: MapLayout, under: String, water: float, head: Vector3, out: Vector3, across: Vector3) -> Dictionary:
	var high: float = -INF
	var low: float = INF
	for reach_out: float in [-LADDER_FOOT_IN, 0.0, LADDER_FOOT_OUT]:
		for shift: float in [-LADDER_HALF, 0.0, LADDER_HALF]:
			var height: float = ladder_low(layout, under, head + out * reach_out + across * shift)
			high = maxf(high, height)
			low = minf(low, height)
	var bank: bool = is_nan(water) or high >= water - 0.05
	return {"foot": Vector3(head.x, high if bank else water, head.z), "bank": bank, "bed": high, "spread": high - low}

static func ladder_found(deck: String, head: Vector3, out: Vector3, hung: Dictionary) -> Dictionary:
	var foot: Vector3 = hung["foot"]
	var bank: bool = bool(hung["bank"])
	var drop: float = head.y - foot.y
	if drop <= 0.0 or (bank and drop < LADDER_LEAST):
		return {}
	var found: Dictionary = {"head": head, "foot": foot, "pier": not bank, "out": out, "deck": deck}
	if drop < LADDER_LEAST:
		found["base"] = Vector3(foot.x, maxf(float(hung["bed"]), head.y - LADDER_LEAST), foot.z)
	return found

static func ladder_water(layout: MapLayout, under: String) -> float:
	return layout.ground.reach_level(under) if layout.water(under) else NAN

static func deck_ladder(layout: MapLayout, deck: String, under: String, side: int, aside: float = 0.0) -> Dictionary:
	if not WayRules.spans(layout, deck, under):
		return end_ladder(layout, deck, under, side)
	var ground: GroundHeight = layout.ground
	var frame: Array[Vector3] = ladder_frame(layout, deck, side)
	var centre: Vector3 = frame[0]
	var along: Vector3 = frame[1]
	var top: float = ground.stand_height(deck)
	var water: float = ladder_water(layout, under)
	var under_floor: float = water if not is_nan(water) else ground.stand_height(under)
	var on_pier: Dictionary = {}
	var high_bank: Dictionary = {}
	var span: float = Grid.SIZE - 2.0 * BESIDE_IN
	for sign: float in ([aside] if aside != 0.0 else [1.0, -1.0]):
		var out := Vector3(-along.z, 0.0, along.x) * sign
		var t: float = 0.0
		while t <= span:
			var u: float = Grid.SIZE * 0.5 - BESIDE_IN - t
			var head: Vector3 = centre + along * u + out * (outer_edge(deck, along, out, u) + LADDER_OUT)
			head.y = top
			var hung: Dictionary = ladder_hung(layout, under, water, head, out, along)
			var found: Dictionary = ladder_found(deck, head, out, hung)
			if not found.is_empty():
				var foot: Vector3 = found["foot"]
				var bank: bool = bool(hung["bank"])
				if bank and foot.y <= under_floor + BANK_ABOVE and float(hung["spread"]) <= BANK_SLOPE_MOST:
					return found
				if not bank and on_pier.is_empty():
					on_pier = found
				if bank and (high_bank.is_empty() or foot.y < ((high_bank["foot"]) as Vector3).y):
					high_bank = found
			t += SAMPLE
	return on_pier if not on_pier.is_empty() else high_bank

static func end_ladder(layout: MapLayout, deck: String, under: String, side: int) -> Dictionary:
	if side < 0:
		return {}
	var frame: Array[Vector3] = ladder_frame(layout, deck, side)
	var out: Vector3 = frame[1]
	var rect: Rect2 = layout.rect_of(deck)
	var reach: float = (rect.size.x if Grid.OFFSETS[side].x != 0 else rect.size.y) * Grid.SIZE * 0.5
	var head: Vector3 = frame[0] + out * (reach + LADDER_OUT)
	head.y = layout.ground.stand_height(deck)
	var hung: Dictionary = ladder_hung(layout, under, ladder_water(layout, under), head, out, Vector3(-out.z, 0.0, out.x))
	return ladder_found(deck, head, out, hung)

static func way_end(layout: MapLayout, id: String, far: String) -> Vector3:
	var ground: GroundHeight = layout.ground
	var side: int = side_toward(layout, id, far)
	if not layout.room_table.has(far):
		return ground.edge_point(id, side)
	var rect: Rect2 = layout.rect_of(id)
	var middle: Vector2 = rect.get_center()
	var toward: Vector2 = layout.rect_of(far).get_center() - middle
	if toward.length() < 0.0001:
		var offset := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y) if side >= 0 and side < 4 else Vector2.ZERO
		toward = offset if offset != Vector2.ZERO else Vector2.RIGHT
	var heading: Vector2 = toward.normalized()
	var reach: float = INF
	if absf(heading.x) > 0.0001:
		reach = minf(reach, rect.size.x * 0.5 / absf(heading.x))
	if absf(heading.y) > 0.0001:
		reach = minf(reach, rect.size.y * 0.5 / absf(heading.y))
	reach *= Grid.SIZE
	var on_land: bool = ground.land_holds(id)
	var from: Vector2 = middle * Grid.SIZE
	var plate: Dictionary = ground.plate_rim(id) if on_land else {}
	if not plate.is_empty():
		reach = rim_reach_along(plate["radii"], plate["centre"], from, heading, reach)
	else:
		reach -= GroundHeight.EDGE_INSET
	var point: Vector2 = from + heading * maxf(reach, 0.0)
	return Vector3(point.x, ground.at(point.x, -point.y) if on_land else ground.stand_height(id), -point.y)

static func rim_reach_along(radii: PackedFloat32Array, plate_centre: Vector2, from: Vector2, heading: Vector2, limit: float) -> float:
	var inside := func(distance: float) -> bool:
		var offset: Vector2 = from + heading * distance - plate_centre
		return offset.length() <= PlateRim.radius_toward(radii, offset.angle()) - GroundHeight.RIM_INSET
	var wanted: float = maxf(limit - GroundHeight.RIM_INSET, 0.0)
	if not inside.call(0.0):
		return 0.0
	if inside.call(wanted):
		return wanted
	var low: float = 0.0
	var high: float = wanted
	for step: int in range(24):
		var mid: float = (low + high) * 0.5
		if inside.call(mid):
			low = mid
		else:
			high = mid
	return low

const EDGE_KEEP: float = 1.6

static func end_of(layout: MapLayout, id: String, far: String) -> Vector3:
	var ground: GroundHeight = layout.ground
	var end: Vector3 = meet_floor(layout, id, way_end(layout, id, far))
	var rect: Rect2 = layout.rect_of(id)
	var west: float = rect.position.x * Grid.SIZE + EDGE_KEEP
	var east: float = rect.end.x * Grid.SIZE - EDGE_KEEP
	var north: float = -rect.end.y * Grid.SIZE + EDGE_KEEP
	var south: float = -rect.position.y * Grid.SIZE - EDGE_KEEP
	if west < east and north < south:
		var kept := Vector3(clampf(end.x, west, east), end.y, clampf(end.z, north, south))
		if kept.distance_to(end) > 0.001:
			end = kept
			if ground.has_land() and ground.land_holds(id):
				end.y = ground.at(end.x, end.z)
	return end

static func meet_floor(layout: MapLayout, id: String, end: Vector3) -> Vector3:
	var ground: GroundHeight = layout.ground
	if not ground.has_land() or not ground.land_holds(id):
		return end
	var stand: float = ground.stand_height(id)
	if absf(end.y - stand) <= FLAT:
		return end
	var middle: Vector2 = layout.rect_of(id).get_center()
	var centre := Vector3(middle.x * Grid.SIZE, stand, -middle.y * Grid.SIZE)
	var flat := Vector2(centre.x - end.x, centre.z - end.z)
	var run: float = flat.length()
	var steps: int = int(floorf(run / SAMPLE))
	for i: int in range(1, steps + 1):
		var p: Vector3 = end.lerp(centre, i * SAMPLE / run)
		p.y = ground.at(p.x, p.z)
		if absf(p.y - stand) <= FLAT:
			return p
	centre.y = ground.at(centre.x, centre.z)
	return centre

static func model_ends(layout: MapLayout, lo: String, hi: String, a: Vector3, b: Vector3) -> Array:
	var ground: GroundHeight = layout.ground
	var low_id: String = lo if a.y <= b.y else hi
	var low: Vector3 = a if low_id == lo else b
	var high: Vector3 = b if low_id == lo else a
	var high_id: String = hi if low_id == lo else lo
	high = plate_head(layout, high_id, low_id, high)
	var away: Vector2 = model_axis(layout, high_id, low_id)
	var wanted: float = maxf(absf(high.y - low.y) / MODEL_GRADE, maxf(Vector2(low.x - high.x, low.z - high.z).dot(away), 0.0))
	var rect: Rect2 = layout.rect_of(low_id)
	var west: float = rect.position.x * Grid.SIZE + MODEL_INSET
	var east: float = rect.end.x * Grid.SIZE - MODEL_INSET
	var north: float = -rect.end.y * Grid.SIZE + MODEL_INSET
	var south: float = -rect.position.y * Grid.SIZE - MODEL_INSET
	var reach: float = wanted
	for axis: int in range(2):
		var step: float = away[axis]
		var from: float = high.x if axis == 0 else high.z
		var lo_edge: float = west if axis == 0 else north
		var hi_edge: float = east if axis == 0 else south
		if step > 0.0001:
			reach = minf(reach, (hi_edge - from) / step)
		elif step < -0.0001:
			reach = minf(reach, (lo_edge - from) / step)
	reach = maxf(reach, 0.0)
	var foot := Vector3(high.x + away.x * reach, 0.0, high.z + away.y * reach)
	foot.y = ground.at(foot.x, foot.z) if ground.has_land() and layout.frame_of(low_id) == MapLayout.WORLD and ground.land_holds(low_id) \
		else ground.stand_height(low_id)
	return [foot, high] if low_id == lo else [high, foot]

static func model_axis(layout: MapLayout, high_id: String, low_id: String) -> Vector2:
	match side_toward(layout, high_id, low_id):
		0:
			return Vector2(-1.0, 0.0)
		1:
			return Vector2(0.0, -1.0)
		2:
			return Vector2(1.0, 0.0)
	return Vector2(0.0, 1.0)

static func plate_head(layout: MapLayout, high_id: String, low_id: String, head: Vector3) -> Vector3:
	if not GroundHeight.built_floor(layout, high_id) or layout.ground.land_holds(high_id):
		return head
	var side: int = side_toward(layout, high_id, low_id)
	var plate: Rect2 = layout.rect_of(high_id)
	var other: Rect2 = layout.rect_of(low_id)
	const MEET: float = 0.001
	var line: float
	match side:
		0:
			if absf(plate.position.x - other.end.x) > MEET:
				return head
			line = plate.position.x * Grid.SIZE
		2:
			if absf(plate.end.x - other.position.x) > MEET:
				return head
			line = plate.end.x * Grid.SIZE
		1:
			if absf(plate.end.y - other.position.y) > MEET:
				return head
			line = -plate.end.y * Grid.SIZE
		_:
			if absf(plate.position.y - other.end.y) > MEET:
				return head
			line = -plate.position.y * Grid.SIZE
	var at := head
	if side == 0 or side == 2:
		at.x = line
	else:
		at.z = line
	at.y = layout.ground.stand_height(high_id)
	return at

static func as_piece(way: Dictionary, piece: String, by: String) -> void:
	way["piece"] = piece
	way["chosen_by"] = by
	if piece != "ledge":
		way.erase("course")
		way.erase("legs")

static func between(layout: MapLayout, a: Vector3, b: Vector3, land: bool, hand: String = "", decked: bool = false,
		laid: bool = false, land_a: bool = false, land_b: bool = false, words: String = "", wide: bool = true) -> Dictionary:
	var ground: GroundHeight = layout.ground
	var run: float = Vector2(b.x - a.x, b.z - a.z).length()
	var count: int = maxi(int(ceilf(run / SAMPLE)), 1)
	var section := PackedVector3Array()
	for i: int in range(count + 1):
		var t: float = float(i) / count
		var p: Vector3 = a.lerp(b, t)
		if laid:
			pass
		elif land and i > 0 and i < count:
			p.y = ground.at(p.x, p.z)
		elif not land:
			var held: bool = land_a if t < 0.5 else land_b
			p.y = ground.at(p.x, p.z) if held and i > 0 and i < count else (a.y if t < 0.5 else b.y)
		section.append(p)
	var result: Dictionary = {"a": a, "b": b, "profile": section, "rise": b.y - a.y, "run": run, "face": [], "land": land}
	result["piece"] = "model" if laid else "rope" if decked else choose(result, hand, words, wide)
	if str(result["piece"]) == "ledge":
		result["faces"] = [result["face"]]
		var ledge: Dictionary = GroundLedges.planned(ground.at, result)
		if not ledge.is_empty():
			result.merge(ledge)
		else:
			as_piece(result, "ladder", "no course")
	if str(result["piece"]) == "ladder" and land:
		result["stages"] = land_stages(layout, result)
	return result

static func land_stages(layout: MapLayout, way: Dictionary, upper: float = NAN) -> Array:
	var ground: GroundHeight = layout.ground
	var section: PackedVector3Array = way["profile"]
	var stages: Array = []
	for face: Array in way.get("faces", []):
		var first: int = clampi(int(face[0]), 0, section.size() - 1)
		var last: int = clampi(int(face[1]), first, section.size() - 1)
		if last <= first:
			continue
		var low: Vector3 = section[first] if section[first].y <= section[last].y else section[last]
		var high: Vector3 = section[last] if low == section[first] else section[first]
		var span := Vector2(high.x - low.x, high.z - low.z)
		var run: float = span.length()
		var dir: Vector2 = span / run if run > 0.01 else Vector2(0.0, 1.0)
		var half: float = (low.y + high.y) * 0.5
		var face_t: float = run * 0.5
		var t: float = 0.0
		while t <= run:
			if ground.at(low.x + dir.x * t, low.z + dir.y * t) >= half:
				face_t = t
				break
			t += STAGE_STEP
		var rim_t: float = run
		t = face_t
		while t <= run:
			if ground.at(low.x + dir.x * t, low.z + dir.y * t) >= (high.y if is_nan(upper) else maxf(upper, high.y)) - FLAT * 0.5:
				rim_t = minf(t + STAGE_STEP, run)
				break
			t += STAGE_STEP
		var rise: float = high.y - low.y
		var lean: float = clampf(rise * 0.1, STAGE_CLEAR, STAGE_LEAN)
		var foot_t: float = maxf(face_t - lean, 0.0)
		var foot := Vector3(low.x + dir.x * foot_t, 0.0, low.z + dir.y * foot_t)
		foot.y = ground.at(foot.x, foot.z)
		var top := Vector3(low.x + dir.x * rim_t, 0.0, low.z + dir.y * rim_t)
		top.y = ground.at(top.x, top.z)
		var against_t: float = maxf(face_t - STAGE_CLEAR, 0.0)
		var count: int = maxi(int(ceilf((top.y - foot.y) / STAGE_MOST)), 1)
		var from: Vector3 = foot
		for k: int in range(1, count):
			var joint := Vector3(low.x + dir.x * against_t, lerpf(foot.y, top.y, float(k) / count), low.z + dir.y * against_t)
			stages.append([from, joint])
			from = joint
		stages.append([from, top])
	return stages

const STAGE_STEP: float = 0.1
const STAGE_CLEAR: float = 0.12
const STAGE_LEAN: float = 0.6
const STAGE_MOST: float = 6.0

const SHEER_GRADE: float = 2.4
const LEDGE_ROOM: float = 0.75

static func choose(way: Dictionary, hand: String, words: String = "", wide: bool = true) -> String:
	var rise: float = float(way["rise"])
	var run: float = float(way["run"])
	way["chosen_by"] = "profile"
	if hand == "ledge":
		var faced: Array = face_of(way["profile"], false) if bool(way["land"]) and run >= SAMPLE else []
		if not faced.is_empty():
			way["chosen_by"] = "hand"
			way["face"] = faced
			var all_faces: Array = faces_of(way["profile"])
			way["faces"] = all_faces if not all_faces.is_empty() else [faced]
			return "ledge"
		hand = ""
	if HAND_PIECES.has(hand):
		way["chosen_by"] = "hand"
		var chosen: String = HAND_PIECES[hand]
		if chosen == "ladder":
			way["face"] = face_of(way["profile"], true)
			var faces: Array = faces_of(way["profile"])
			way["faces"] = faces if not faces.is_empty() else [way["face"]]
		return chosen
	if run < SAMPLE:
		return "arrow" if absf(rise) > FLAT else "path"
	var section: PackedVector3Array = way["profile"]
	var ladder_said: bool = not words.is_empty() and WordLists.rx("ground_ways.LADDER_WORDS").search(words) != null
	var ledge_said: bool = not ladder_said and not words.is_empty() and WordLists.rx("ground_ways.LEDGE_WORDS").search(words) != null
	if not bool(way["land"]):
		if absf(rise) <= FLAT:
			return "path"
		var step: Array = face_of(section, false)
		if ladder_said and absf(rise) >= FACE_LEAST and not step.is_empty():
			way["chosen_by"] = "words"
			way["face"] = step
			way["faces"] = [way["face"]]
			return "ladder"
		if absf(rise) <= WayShape.stair_most():
			return "steps"
		return "arrow"
	var face: Array = face_of(section, false)
	if not face.is_empty():
		way["face"] = face
		var faces: Array = faces_of(section)
		way["faces"] = faces if not faces.is_empty() else [face]
		if ladder_said:
			way["chosen_by"] = "words"
			return "ladder"
		if ledge_said:
			way["chosen_by"] = "words"
			return "ledge"
		var tallest: float = 0.0
		for one: Array in way["faces"]:
			tallest = maxf(tallest, absf(section[int(one[1])].y - section[int(one[0])].y))
		if wide and tallest > WayShape.ladder_most():
			return "ledge"
		var sheer: bool = false
		for one: Array in way["faces"]:
			var first: int = int(one[0])
			var last: int = int(one[1])
			for i: int in range(first, last):
				sheer = sheer or absf(section[i + 1].y - section[i].y) / SAMPLE > SHEER_GRADE * 1.5
			var grade: float = absf(section[last].y - section[first].y) / maxf((last - first) * SAMPLE, SAMPLE)
			sheer = sheer or grade > SHEER_GRADE
		return "ladder" if sheer or not wide else "ledge"
	var steepest: float = absf(rise) / maxf(run, 0.001)
	var window: int = maxi(int(roundf(2.0 / SAMPLE)), 1)
	for i: int in range(section.size() - window):
		steepest = maxf(steepest, absf(section[i + window].y - section[i].y) / (window * SAMPLE))
	return "path" if steepest <= WayShape.path_grade() else "steps"

const LOOK_SCRAMBLE_RISE: float = 3.5
const LOOK_SCRAMBLE_SHARE: float = 0.5
const LOOK_ROPE_SHARE: float = 0.4
const LOOK_CRACK_SHARE: float = 0.5
const LOOK_BOULDER_SHARE: float = 0.45

static func look_of(way: Dictionary, hand: String, text: String, key: String) -> String:
	var piece: String = str(way.get("piece", ""))
	var look: String = ""
	var by: String = "piece"
	match piece:
		"ladder":
			if HAND_PIECES.has(hand):
				look = "holds" if hand == "climb" else ("rope" if hand in ["rope", "rope_ladder"] else "ladder")
				by = "hand"
			elif _said(WordLists.rx("ground_ways.LOOK_LADDER_WORDS"), text):
				look = "ladder"
				by = "words"
			elif _said(WordLists.rx("ground_ways.LOOK_IRON_WORDS"), text):
				look = "iron"
				by = "words"
			elif _said(WordLists.rx("ground_ways.LOOK_ROPE_WORDS"), text):
				look = "rope"
				by = "words"
			elif _said(WordLists.rx("ground_ways.LOOK_CRACK_WORDS"), text):
				look = "crack"
				by = "words"
			elif _said(WordLists.rx("ground_ways.LOOK_SCRAMBLE_WORDS"), text) and climb_measure(way).x <= LOOK_SCRAMBLE_RISE:
				look = "scramble"
				by = "words"
			else:
				var measure: Vector2 = climb_measure(way)
				look = "holds"
				by = "wild"
				if measure.x <= LOOK_SCRAMBLE_RISE and seeded(key, 2) < LOOK_SCRAMBLE_SHARE:
					look = "scramble"
					by = "seed"
				elif measure.y > SHEER_GRADE and seeded(key, 3) < LOOK_ROPE_SHARE:
					look = "rope"
					by = "seed"
				elif seeded(key, 4) < LOOK_CRACK_SHARE:
					look = "crack"
					by = "seed"
		"steps":
			if HAND_PIECES.has(hand):
				look = "cut"
				by = "hand"
			elif _said(WordLists.rx("ground_ways.LOOK_CUT_WORDS"), text):
				look = "cut"
				by = "words"
			elif _said(WordLists.rx("ground_ways.LOOK_BOULDER_WORDS"), text):
				look = "boulders"
				by = "words"
			else:
				look = "boulders" if seeded(key, 1) < LOOK_BOULDER_SHARE else "cut"
				by = "seed"
		"path":
			look = "stones"
		"ledge":
			look = "ledge"
		_:
			look = piece
	way["look"] = look
	way["look_by"] = by
	return look

static func climb_measure(way: Dictionary) -> Vector2:
	var section: PackedVector3Array = way.get("profile", PackedVector3Array())
	var faces: Array = way.get("faces", [])
	if faces.is_empty() and (way.get("face", []) as Array).size() == 2:
		faces = [way["face"]]
	var highest: float = 0.0
	var steepest: float = 0.0
	for face: Array in faces:
		var first: int = clampi(int(face[0]), 0, maxi(section.size() - 1, 0))
		var last: int = clampi(int(face[1]), first, maxi(section.size() - 1, 0))
		if last <= first:
			continue
		var rise: float = absf(section[last].y - section[first].y)
		highest = maxf(highest, rise)
		steepest = maxf(steepest, rise / maxf((last - first) * SAMPLE, SAMPLE))
	if highest == 0.0:
		highest = absf(float(way.get("rise", 0.0)))
	return Vector2(highest, steepest)

static func _said(pattern: RegEx, text: String) -> bool:
	return not text.is_empty() and pattern.search(text) != null

static func seeded(key: String, salt: int) -> float:
	var h: float = sin(float(absi(key.hash()) % 1000003) * 12.9898 + float(salt) * 78.233) * 43758.5453
	return h - floorf(h)

const FACE_GAP: int = 3

static func faces_of(section: PackedVector3Array) -> Array:
	var result: Array = []
	var start: int = -1
	var gentle: int = 0
	var count: int = section.size()
	for i: int in range(count):
		var steep: bool = i < count - 1 and absf(section[i + 1].y - section[i].y) / SAMPLE > FACE_GRADE
		if steep:
			if start < 0:
				start = i
			gentle = 0
			continue
		if start < 0:
			continue
		var ahead: bool = false
		for k: int in range(i, mini(i + FACE_GAP, count - 1)):
			ahead = ahead or absf(section[k + 1].y - section[k].y) / SAMPLE > FACE_GRADE
		if ahead and i < count - 1:
			gentle += 1
			continue
		var last: int = i - gentle
		if absf(section[last].y - section[start].y) >= FACE_LEAST:
			result.append([start, last])
		start = -1
		gentle = 0
	return result

static func face_of(section: PackedVector3Array, any: bool) -> Array:
	var best: Array = []
	var best_rise: float = 0.0
	var start: int = -1
	var gentle: int = 0
	for i: int in range(section.size()):
		var steep: bool = i < section.size() - 1 and absf(section[i + 1].y - section[i].y) / SAMPLE > FACE_GRADE
		if not steep and start >= 0 and i < section.size() - 1:
			var ahead: bool = false
			for k: int in range(i + 1, mini(i + FACE_GAP + 1, section.size() - 1)):
				ahead = ahead or absf(section[k + 1].y - section[k].y) / SAMPLE > FACE_GRADE
			if ahead:
				gentle += 1
				continue
		if steep:
			gentle = 0
		if steep and start < 0:
			start = i
		elif not steep and start >= 0:
			var rise: float = absf(section[i].y - section[start].y)
			if rise > best_rise:
				best_rise = rise
				best = [start, i]
			start = -1
	if best_rise >= FACE_LEAST or (any and not best.is_empty()):
		return best
	if any and section.size() >= 2:
		return [0, section.size() - 1]
	return []

static func anchor_for(layout: MapLayout, id: String, way: Dictionary) -> Dictionary:
	var here: Vector3 = way["a"] if str(way["lo"]) == id else way["b"]
	var there: Vector3 = way["b"] if str(way["lo"]) == id else way["a"]
	var middle: Vector2 = layout.rect_of(id).get_center()
	var dims: Vector2 = layout.dims_of(id)
	var east: float = (here.x - middle.x * Grid.SIZE) / dims.x
	var north: float = (-here.z - middle.y * Grid.SIZE) / dims.y
	var bearing: float = fposmod(rad_to_deg(atan2(there.x - here.x, -(there.z - here.z))), 360.0)
	if way.has("deck_ladder"):
		var out: Vector3 = (way["deck_ladder"] as Dictionary)["out"]
		bearing = fposmod(rad_to_deg(atan2(-out.x, out.z)), 360.0)
	var piece: String = str(way["piece"])
	return {"at": [snappedf(east, 0.01), snappedf(north, 0.01), snappedf(here.y - layout.ground.stand_height(id), 0.01)],
		"facing": snappedf(bearing, 0.1), "size": [WayShape.width(), 2.0], "way": KIND_OF[piece], "ground_way": way, "to": str(way["hi"] if str(way["lo"]) == id else way["lo"]),
		"drawn_here": str(way["builder"]) == id and piece != "arrow", "facing_way": "arrow" if piece == "arrow" or str(way["builder"]) != id else "ground",
		"reach": snappedf(maxf(absf(float(way["rise"])), 0.3), 0.01), "ground_route": WayShape.ground_route(layout, id, way)}
