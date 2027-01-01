class_name RoomSpots
extends RefCounted

const SPOTS: Array[String] = ["player", "mobs", "group", "loot"]

const ROLES: Array[String] = ["guildmaster", "shopkeeper", "innkeeper"]

const LANE_KEPT: String = "lane_kept"

## The resolved places' entry for the floor a rock standing in the room takes (RockSite), kept clear like a way's lane.
const ROCK_KEPT: String = "rock"

const KEEPER_NEAREST: float = 2.5

const KEEPER_RADIUS: float = 0.45

static func is_place(key: String) -> bool:
	return key.begins_with("exit:") or key.begins_with("spot:") or key.begins_with("slot:")

static func route_kept(anchor: Dictionary) -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	if anchor.has(LANE_KEPT):
		for kept: Array in TypedRead.arr(anchor, LANE_KEPT):
			boxes.append(WayShape.rect(kept))
		return boxes
	var route: PackedVector3Array = anchor.get("ground_route", PackedVector3Array())
	var half: float = Grid.SIZE * 0.5 + 1.0
	var wide: float = (WayShape.model_widest() if (anchor.get("ground_way", {}) as Dictionary).has("model") else WayShape.width()) * 0.5 + WayShape.way_kept()
	for i: int in range(route.size() - 1):
		var a := Vector2(route[i].x, route[i].z)
		var b := Vector2(route[i + 1].x, route[i + 1].z)
		if maxf(absf(a.x), absf(a.y)) > half and maxf(absf(b.x), absf(b.y)) > half:
			continue
		boxes.append(Rect2(a, Vector2.ZERO).expand(b).grow(wide))
	return boxes

## Keeps the floor `box` (room x, z) under a piece drawn at the way `key` of resolved `places` clear: it joins that way's kept lane,
## and every floor spot and slot inside it moves off, but one in `held`, set by hand.
static func keep_off(places: Dictionary, key: String, box: Rect2, held: Dictionary) -> void:
	var lane: Array = []
	for kept: Rect2 in route_kept(TypedRead.dict(places, key)) + [box]:
		lane.append([kept.position.x, kept.position.y, kept.size.x, kept.size.y])
	places[key] = TypedRead.dict(places, key).merged({LANE_KEPT: lane}, true)
	var taken: Array[Rect2] = [box]
	for place: String in places:
		if held.has(place) or not (place.begins_with("spot:") or place.begins_with("slot:")):
			continue
		var at: Array = TypedRead.arr(TypedRead.dict(places, place), "at")
		if at.size() < 2:
			continue
		var stand := Vector2(float(at[0]), float(at[1]))
		var off: Vector2 = clear_of_ways(stand, {}, taken)
		if off != stand:
			places[place] = TypedRead.dict(places, place).merged({"at": [off.x, off.y] + at.slice(2)}, true)

static func ways_kept(places: Dictionary, vertical_exits: Array[String]) -> Array[Rect2]:
	var kept: Array[Rect2] = []
	for direction: String in vertical_exits:
		var anchor: Dictionary = places.get("exit:" + direction, {})
		if anchor.is_empty():
			continue
		kept.append(WayShape.stairwell_rect(direction, anchor))
		kept.append_array(route_kept(anchor))
	kept.append_array(route_kept(TypedRead.dict(places, ROCK_KEPT)))
	return kept

static func in_way_well(local: Vector3, places: Dictionary) -> bool:
	for direction: String in ["up", "down"]:
		var anchor: Dictionary = places.get("exit:" + direction, {})
		if WayShape.drawn_room_end(anchor) and WayShape.stairwell_rect(direction, anchor).has_point(Vector2(local.x, local.z)):
			return true
	return false

static func clear_of_ways(stand: Vector2, plate: Dictionary, kept: Array[Rect2], stands: Callable = Callable()) -> Vector2:
	if kept.is_empty() or spot_clear(stand, kept):
		return stand
	var centre: Vector2 = Vector2.ZERO if plate.is_empty() else plate["c"]
	var room_reach: float = Grid.SIZE * 0.5 - PlateRim.PROP_RADIUS - PlateRim.RIM_MARGIN
	var best: Vector2 = stand
	var best_distance: float = INF
	for ring: int in range(1, 9):
		for bearing: int in range(16):
			var toward: Vector2 = centre + Vector2.from_angle(TAU * bearing / 16.0) * ring
			var at: Vector2 = toward.clampf(-room_reach, room_reach) if plate.is_empty() else PlateRim.clip_slot(plate, toward)
			if spot_clear(at, kept) and at.distance_to(stand) < best_distance and (not stands.is_valid() or bool(stands.call(at))):
				best = at
				best_distance = at.distance_to(stand)
	if best_distance == INF and stands.is_valid():
		return clear_of_ways(stand, plate, kept)
	return best if best_distance < INF or plate.is_empty() else clear_of_ways(stand, {}, kept)

static func hole_rect(anchor: Dictionary) -> Rect2:
	return WayShape.turned_rect(WayShape.hole(anchor) if anchor.has("way") else WayShape.default_hole(), WayShape.point(anchor), WayShape.exit_turn("down", anchor),
		WayShape.back_of(anchor))

static func phrase_at(words: PackedStringArray, phrase: PackedStringArray) -> int:
	if phrase.is_empty() or phrase.size() > words.size():
		return -1
	for start: int in range(words.size() - phrase.size() + 1):
		var whole: bool = true
		for offset: int in range(phrase.size()):
			if words[start + offset] != phrase[offset]:
				whole = false
				break
		if whole:
			return start
	return -1

static func name_words(name: String) -> PackedStringArray:
	var cleaned: String = ""
	for character: String in name.to_lower():
		if character == "'" or character == "’":
			continue
		var plain: String = str(FOLDED.get(character, character))
		cleaned += plain if plain.to_upper() != plain.to_lower() or plain.is_valid_int() else " "
	var words: PackedStringArray = cleaned.split(" ", false)
	if not words.is_empty() and words[0] in ["a", "an", "the"]:
		words.remove_at(0)
	return words

static func keeper_spot(viewer: Vector3, facing: Vector3, floor_rect: Rect2, anchors: Array = [], lateral: float = 0.0,
		taken: Array[Vector3] = [], seen: Callable = Callable(), stands: Callable = Callable()) -> Vector3:
	var ahead := Vector3(facing.x, 0.0, facing.z)
	ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
	if not seen.is_valid():
		seen = func(point: Vector3, _at_anchor: bool) -> bool: return in_view(viewer, ahead, point)
	for anchor: Variant in anchors:
		if not anchor is Dictionary:
			continue
		var spot: Vector3 = keep_inside(counter_spot(anchor as Dictionary, viewer), floor_rect)
		spot.y = viewer.y
		if seen.call(spot, true) and clear(spot, taken) and (not stands.is_valid() or bool(stands.call(spot))):
			return spot
	var first: Vector3 = far_spot(viewer, ahead, floor_rect, lateral)
	first.y = viewer.y
	for in_view: bool in [true, false]:
		for pull: float in [0.0, 1.5, 3.0, 4.5, 6.0, 7.5, 9.0]:
			for step: float in [0.0, 1.2, -1.2, 2.4, -2.4, 3.6, -3.6]:
				var spot: Vector3 = keep_inside(far_spot(viewer, ahead, floor_rect, lateral + step) - ahead * pull, floor_rect)
				spot.y = viewer.y
				if (not in_view or seen.call(spot, false)) and clear(spot, taken) and (not stands.is_valid() or bool(stands.call(spot))):
					return spot
	return first

static func counter_spot(anchor: Dictionary, floor: Vector3 = Vector3.INF) -> Vector3:
	var at: Vector3 = anchor.get("at", Vector3.ZERO)
	var front: Vector3 = anchor.get("front", Vector3.ZERO)
	front.y = 0.0
	var spot: Vector3 = at + (front.normalized() if front.length() > 0.01 else Vector3.ZERO) * float(anchor.get("reach", 1.0))
	if floor != Vector3.INF:
		spot.y = floor.y
	return spot

static func in_view(viewer: Vector3, ahead: Vector3, point: Vector3) -> bool:
	var towards := Vector3(point.x - viewer.x, 0.0, point.z - viewer.z)
	if towards.length() < KEEPER_NEAREST:
		return false
	return towards.normalized().dot(ahead) >= cos(deg_to_rad(KEEPER_VIEW))

static func far_spot(viewer: Vector3, ahead: Vector3, floor_rect: Rect2, lateral: float = 0.0) -> Vector3:
	var reach: float = 6.0
	if floor_rect.has_area():
		var inner: Rect2 = floor_rect.grow(-KEEPER_MARGIN)
		reach = INF
		if ahead.x > 0.001:
			reach = minf(reach, (inner.end.x - viewer.x) / ahead.x)
		elif ahead.x < -0.001:
			reach = minf(reach, (inner.position.x - viewer.x) / ahead.x)
		if ahead.z > 0.001:
			reach = minf(reach, (inner.end.y - viewer.z) / ahead.z)
		elif ahead.z < -0.001:
			reach = minf(reach, (inner.position.y - viewer.z) / ahead.z)
		if reach == INF:
			reach = 6.0
	reach = clampf(reach, KEEPER_NEAREST + 0.5, 12.0)
	var right := Vector3(-ahead.z, 0.0, ahead.x)
	var spot: Vector3 = keep_inside(viewer + ahead * reach + right * lateral, floor_rect)
	spot.y = viewer.y
	return spot

const FOLDED: Dictionary = {
	"á": "a", "à": "a", "â": "a", "ä": "a", "ã": "a", "å": "a", "é": "e", "è": "e", "ê": "e", "ë": "e",
	"í": "i", "ì": "i", "î": "i", "ï": "i", "ó": "o", "ò": "o", "ô": "o", "ö": "o", "õ": "o", "ø": "o",
	"ú": "u", "ù": "u", "û": "u", "ü": "u", "ý": "y", "ñ": "n", "ç": "c",
}

const KEEPER_MARGIN: float = 1.6

const KEEPER_VIEW: float = 55.0

static func clear(point: Vector3, taken: Array[Vector3]) -> bool:
	for other: Vector3 in taken:
		if Vector2(point.x - other.x, point.z - other.y).length() < RoomSpots.KEEPER_RADIUS + other.z:
			return false
	return true

static func keep_inside(point: Vector3, floor_rect: Rect2) -> Vector3:
	if not floor_rect.has_area():
		return point
	var inner: Rect2 = floor_rect.grow(-KEEPER_MARGIN)
	return Vector3(clampf(point.x, inner.position.x, inner.end.x), point.y, clampf(point.z, inner.position.y, inner.end.y))

static func spot_clear(stand: Vector2, kept: Array[Rect2]) -> bool:
	var at := Vector2(stand.x, -stand.y)
	for rect: Rect2 in kept:
		if rect.grow(SPOT_CLEARANCE).has_point(at):
			return false
	return true

const SPOT_CLEARANCE: float = 0.5

const ALONG_EPSILON: float = 0.0001

static func side_span(rect: Rect2, side: int) -> Vector2:
	return Vector2(rect.position.y, rect.end.y) if side % 2 == 0 else Vector2(rect.position.x, rect.end.x)

static func side_runs(span: Vector2, others: Array) -> Array[Dictionary]:
	var at_rooms: Array[float] = []
	for entry: Array in others:
		var shared: Vector2 = entry[1]
		at_rooms.append(shared.x)
		at_rooms.append(shared.y)
	var cuts: Array[float] = cut_points(at_rooms, span.x, span.y, ALONG_EPSILON)
	var runs: Array[Dictionary] = []
	for k: int in range(cuts.size() - 1):
		var middle: float = (cuts[k] + cuts[k + 1]) * 0.5
		var rooms: Array[String] = []
		for entry: Array in others:
			var shared: Vector2 = entry[1]
			if shared.x <= middle and middle <= shared.y:
				rooms.append(str(entry[0]))
		if not runs.is_empty() and runs.back()["rooms"] == rooms:
			runs.back()["to"] = cuts[k + 1]
		else:
			runs.append({"from": cuts[k], "to": cuts[k + 1], "rooms": rooms})
	return runs

static func cut_points(cuts: Array[float], from: float, to: float, epsilon: float) -> Array[float]:
	var inside: Array[float] = []
	for at: float in cuts:
		if at > from + epsilon and at < to - epsilon:
			inside.append(at)
	inside.sort()
	var points: Array[float] = [from]
	for at: float in inside:
		if at - points.back() > epsilon:
			points.append(at)
	points.append(to)
	return points

static func toward_at(layout: MapLayout, room_id: String, side: int, at: float) -> Vector3:
	var span: Vector2 = side_span(layout.rect_of(room_id), side)
	var along: float = ((at - span.x) / maxf(span.y - span.x, ALONG_EPSILON) - 0.5) * Grid.SIZE
	if is_zero_approx(along):
		return Vector3.ZERO
	return Vector3(0.0, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, 0.0)

const SET_BY_HAND: Array[String] = ["loot"]

const QUADRANT: float = 4.7

const CORNER: float = 6.3

const SLOTS: Dictionary = {
	"quadrant:nw": [-QUADRANT, QUADRANT], "quadrant:ne": [QUADRANT, QUADRANT],
	"quadrant:sw": [-QUADRANT, -QUADRANT], "quadrant:se": [QUADRANT, -QUADRANT],
	"corner:nw": [-CORNER, CORNER], "corner:ne": [CORNER, CORNER],
	"corner:sw": [-CORNER, -CORNER], "corner:se": [CORNER, -CORNER],
	"center": [0.0, 0.0],
}

static func by_hand(key: String, anchor: Dictionary, hand: Dictionary) -> Dictionary:
	var result: Dictionary = anchor.duplicate(true)
	result.merge(hand, true)
	result["by_hand"] = true
	if key == "exit:down":
		result["facing"] = fposmod(snappedf(float(result.get("facing", 180.0)), 90.0), 360.0)
	return result

static func assemble(catalogue: MapCatalogue, overlay: MapOverlay, id: String, vertical_exits: Array[String], ways: Dictionary,
		layout: MapLayout, spiral: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for direction: String in vertical_exits:
		if WayShape.exit_place(direction).is_empty() or not ways.has(direction):
			continue
		result["exit:" + direction] = (ways[direction] as Dictionary).duplicate(true)
	var plate: Dictionary = {}
	var on: MapLayout = layout if layout != null else catalogue.layout
	if on != null and on.ground != null and on.ground.owns_any() and on.ground.land_holds(id):
		plate = PlateRim.plate_of(on, id)
	var rock: Array[Rect2] = RockSite.ground_kept(catalogue, id)
	if not rock.is_empty():
		result[ROCK_KEPT] = {LANE_KEPT: rock.map(func(box: Rect2) -> Array: return [box.position.x, box.position.y, box.size.x, box.size.y])}
	var kept: Array[Rect2] = ways_kept(result, vertical_exits)
	for spot: String in SPOTS:
		if spot in SET_BY_HAND:
			continue
		var stand: Vector2 = Vector2.ZERO if plate.is_empty() else PlateRim.clip_slot(plate, Vector2.ZERO)
		stand = clear_of_ways(stand, plate, kept)
		result["spot:" + spot] = {"at": [stand.x, stand.y], "facing": 0.0}
	for slot: String in SLOTS:
		var spot: Array = (SLOTS[slot] as Array).duplicate()
		if not plate.is_empty():
			var clipped: Vector2 = PlateRim.clip_slot(plate, Vector2(float(spot[0]), float(spot[1])))
			spot = [clipped.x, clipped.y]
		if not rock.is_empty():
			var off: Vector2 = clear_of_ways(Vector2(float(spot[0]), float(spot[1])), plate, rock)
			spot = [off.x, off.y]
		result["slot:" + slot] = {"at": spot, "facing": 0.0}
	var placed: Dictionary = overlay.room_places(catalogue, id)
	for key: String in placed:
		if not is_place(key):
			continue
		if key.begins_with("exit:"):
			continue
		result[key] = by_hand(key, result.get(key, {"at": [0.0, 0.0], "facing": 0.0}), placed[key])
	SpiralShape.lay_spots(spiral, result)
	return result

static func way_along(layout: MapLayout, room_id: String, side: int, targets: Array, partner: String = "",
		lists: Array = []) -> float:
	var span: Vector2 = RoomSpots.side_span(layout.rect_of(room_id), side)
	var next: Array = lists[side] if lists.size() == 4 else layout.beside(room_id, side)
	var through: String = partner if partner in next else ""
	for target: Variant in targets:
		if through.is_empty() and str(target) in next:
			through = str(target)
	if not through.is_empty():
		var at: Vector2 = RectIndex.way_crossing(layout, room_id, through, lists)
		if not is_nan(at.x):
			return clampf(at.y if side % 2 == 0 else at.x, span.x, span.y)
	for target: Variant in targets:
		if RectIndex.stair_across(layout, room_id, str(target), side):
			var shared: Vector2 = RectIndex.overlap(layout, room_id, str(target), side)
			return clampf((shared.x + shared.y) * 0.5, span.x, span.y)
	var cells: Array[Vector3i] = layout.edge_cells(room_id, side)
	if cells.size() > 1:
		var cell: Vector3i = cells[clampi(RectIndex.way_cell(layout, room_id, side, targets), 0, cells.size() - 1)]
		return clampf(float(cell.y if side % 2 == 0 else cell.x), span.x, span.y)
	return (span.x + span.y) * 0.5
