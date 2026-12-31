class_name RoomSpots
extends RefCounted
const LapSpy_room_spots = preload("res://tools/lap_spy.gd")

const SPOTS: Array[String] = ["player", "mobs", "group", "loot"]

const ROLES: Array[String] = ["guildmaster", "shopkeeper", "innkeeper"]

const LANE_KEPT: String = "lane_kept"

const KEEPER_NEAREST: float = 2.5

const KEEPER_RADIUS: float = 0.45

static func is_place(key: String) -> bool:
	LapSpy_room_spots.lap("room_spots:15")
	return key.begins_with("exit:") or key.begins_with("spot:") or key.begins_with("slot:")

static func route_kept(anchor: Dictionary) -> Array[Rect2]:
	LapSpy_room_spots.lap("room_spots:18")
	var boxes: Array[Rect2] = []
	LapSpy_room_spots.lap("room_spots:19")
	if anchor.has(LANE_KEPT):
		LapSpy_room_spots.lap("room_spots:20")
		for kept: Array in TypedRead.arr(anchor, LANE_KEPT):
			LapSpy_room_spots.lap("room_spots:21")
			boxes.append(WayShape.rect(kept))
		LapSpy_room_spots.lap("room_spots:22")
		return boxes
	LapSpy_room_spots.lap("room_spots:23")
	var route: PackedVector3Array = anchor.get("ground_route", PackedVector3Array())
	LapSpy_room_spots.lap("room_spots:24")
	var half: float = Grid.SIZE * 0.5 + 1.0
	LapSpy_room_spots.lap("room_spots:25")
	var wide: float = (WayShape.model_widest() if (anchor.get("ground_way", {}) as Dictionary).has("model") else WayShape.width()) * 0.5 + WayShape.way_kept()
	LapSpy_room_spots.lap("room_spots:26")
	for i: int in range(route.size() - 1):
		LapSpy_room_spots.lap("room_spots:27")
		var a := Vector2(route[i].x, route[i].z)
		LapSpy_room_spots.lap("room_spots:28")
		var b := Vector2(route[i + 1].x, route[i + 1].z)
		LapSpy_room_spots.lap("room_spots:29")
		if maxf(absf(a.x), absf(a.y)) > half and maxf(absf(b.x), absf(b.y)) > half:
			LapSpy_room_spots.lap("room_spots:30")
			continue
		LapSpy_room_spots.lap("room_spots:31")
		boxes.append(Rect2(a, Vector2.ZERO).expand(b).grow(wide))
	LapSpy_room_spots.lap("room_spots:32")
	return boxes

static func ways_kept(places: Dictionary, vertical_exits: Array[String]) -> Array[Rect2]:
	LapSpy_room_spots.lap("room_spots:35")
	var kept: Array[Rect2] = []
	LapSpy_room_spots.lap("room_spots:36")
	for direction: String in vertical_exits:
		LapSpy_room_spots.lap("room_spots:37")
		var anchor: Dictionary = places.get("exit:" + direction, {})
		LapSpy_room_spots.lap("room_spots:38")
		if anchor.is_empty():
			LapSpy_room_spots.lap("room_spots:39")
			continue
		LapSpy_room_spots.lap("room_spots:40")
		kept.append(WayShape.stairwell_rect(direction, anchor))
		LapSpy_room_spots.lap("room_spots:41")
		kept.append_array(route_kept(anchor))
	LapSpy_room_spots.lap("room_spots:42")
	return kept

static func in_way_well(local: Vector3, places: Dictionary) -> bool:
	LapSpy_room_spots.lap("room_spots:45")
	for direction: String in ["up", "down"]:
		LapSpy_room_spots.lap("room_spots:46")
		var anchor: Dictionary = places.get("exit:" + direction, {})
		LapSpy_room_spots.lap("room_spots:47")
		if WayShape.drawn_room_end(anchor) and WayShape.stairwell_rect(direction, anchor).has_point(Vector2(local.x, local.z)):
			LapSpy_room_spots.lap("room_spots:48")
			return true
	LapSpy_room_spots.lap("room_spots:49")
	return false

static func clear_of_ways(stand: Vector2, plate: Dictionary, kept: Array[Rect2], stands: Callable = Callable()) -> Vector2:
	LapSpy_room_spots.lap("room_spots:52")
	if kept.is_empty() or spot_clear(stand, kept):
		LapSpy_room_spots.lap("room_spots:53")
		return stand
	LapSpy_room_spots.lap("room_spots:54")
	var centre: Vector2 = Vector2.ZERO if plate.is_empty() else plate["c"]
	LapSpy_room_spots.lap("room_spots:55")
	var room_reach: float = Grid.SIZE * 0.5 - PlateRim.PROP_RADIUS - PlateRim.RIM_MARGIN
	LapSpy_room_spots.lap("room_spots:56")
	var best: Vector2 = stand
	LapSpy_room_spots.lap("room_spots:57")
	var best_distance: float = INF
	LapSpy_room_spots.lap("room_spots:58")
	for ring: int in range(1, 9):
		LapSpy_room_spots.lap("room_spots:59")
		for bearing: int in range(16):
			LapSpy_room_spots.lap("room_spots:60")
			var toward: Vector2 = centre + Vector2.from_angle(TAU * bearing / 16.0) * ring
			LapSpy_room_spots.lap("room_spots:61")
			var at: Vector2 = toward.clampf(-room_reach, room_reach) if plate.is_empty() else PlateRim.clip_slot(plate, toward)
			LapSpy_room_spots.lap("room_spots:62")
			if spot_clear(at, kept) and at.distance_to(stand) < best_distance and (not stands.is_valid() or bool(stands.call(at))):
				LapSpy_room_spots.lap("room_spots:63")
				best = at
				LapSpy_room_spots.lap("room_spots:64")
				best_distance = at.distance_to(stand)
	LapSpy_room_spots.lap("room_spots:65")
	if best_distance == INF and stands.is_valid():
		LapSpy_room_spots.lap("room_spots:66")
		return clear_of_ways(stand, plate, kept)
	LapSpy_room_spots.lap("room_spots:67")
	return best if best_distance < INF or plate.is_empty() else clear_of_ways(stand, {}, kept)

static func hole_rect(anchor: Dictionary) -> Rect2:
	LapSpy_room_spots.lap("room_spots:70")
	return WayShape.turned_rect(WayShape.hole(anchor) if anchor.has("way") else WayShape.default_hole(), WayShape.point(anchor), WayShape.exit_turn("down", anchor),
		WayShape.back_of(anchor))

static func phrase_at(words: PackedStringArray, phrase: PackedStringArray) -> int:
	LapSpy_room_spots.lap("room_spots:74")
	if phrase.is_empty() or phrase.size() > words.size():
		LapSpy_room_spots.lap("room_spots:75")
		return -1
	LapSpy_room_spots.lap("room_spots:76")
	for start: int in range(words.size() - phrase.size() + 1):
		LapSpy_room_spots.lap("room_spots:77")
		var whole: bool = true
		LapSpy_room_spots.lap("room_spots:78")
		for offset: int in range(phrase.size()):
			LapSpy_room_spots.lap("room_spots:79")
			if words[start + offset] != phrase[offset]:
				LapSpy_room_spots.lap("room_spots:80")
				whole = false
				LapSpy_room_spots.lap("room_spots:81")
				break
		LapSpy_room_spots.lap("room_spots:82")
		if whole:
			LapSpy_room_spots.lap("room_spots:83")
			return start
	LapSpy_room_spots.lap("room_spots:84")
	return -1

static func name_words(name: String) -> PackedStringArray:
	LapSpy_room_spots.lap("room_spots:87")
	var cleaned: String = ""
	LapSpy_room_spots.lap("room_spots:88")
	for character: String in name.to_lower():
		LapSpy_room_spots.lap("room_spots:89")
		if character == "'" or character == "’":
			LapSpy_room_spots.lap("room_spots:90")
			continue
		LapSpy_room_spots.lap("room_spots:91")
		var plain: String = str(FOLDED.get(character, character))
		LapSpy_room_spots.lap("room_spots:92")
		cleaned += plain if plain.to_upper() != plain.to_lower() or plain.is_valid_int() else " "
	LapSpy_room_spots.lap("room_spots:93")
	var words: PackedStringArray = cleaned.split(" ", false)
	LapSpy_room_spots.lap("room_spots:94")
	if not words.is_empty() and words[0] in ["a", "an", "the"]:
		LapSpy_room_spots.lap("room_spots:95")
		words.remove_at(0)
	LapSpy_room_spots.lap("room_spots:96")
	return words

static func keeper_spot(viewer: Vector3, facing: Vector3, floor_rect: Rect2, anchors: Array = [], lateral: float = 0.0,
		taken: Array[Vector3] = [], seen: Callable = Callable(), stands: Callable = Callable()) -> Vector3:
	LapSpy_room_spots.lap("room_spots:100")
	var ahead := Vector3(facing.x, 0.0, facing.z)
	LapSpy_room_spots.lap("room_spots:101")
	ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
	LapSpy_room_spots.lap("room_spots:102")
	if not seen.is_valid():
		LapSpy_room_spots.lap("room_spots:103")
		seen = func(point: Vector3, _at_anchor: bool) -> bool: return in_view(viewer, ahead, point)
	LapSpy_room_spots.lap("room_spots:104")
	for anchor: Variant in anchors:
		LapSpy_room_spots.lap("room_spots:105")
		if not anchor is Dictionary:
			LapSpy_room_spots.lap("room_spots:106")
			continue
		LapSpy_room_spots.lap("room_spots:107")
		var spot: Vector3 = keep_inside(counter_spot(anchor as Dictionary, viewer), floor_rect)
		LapSpy_room_spots.lap("room_spots:108")
		spot.y = viewer.y
		LapSpy_room_spots.lap("room_spots:109")
		if seen.call(spot, true) and clear(spot, taken) and (not stands.is_valid() or bool(stands.call(spot))):
			LapSpy_room_spots.lap("room_spots:110")
			return spot
	LapSpy_room_spots.lap("room_spots:111")
	var first: Vector3 = far_spot(viewer, ahead, floor_rect, lateral)
	LapSpy_room_spots.lap("room_spots:112")
	first.y = viewer.y
	LapSpy_room_spots.lap("room_spots:113")
	for in_view: bool in [true, false]:
		LapSpy_room_spots.lap("room_spots:114")
		for pull: float in [0.0, 1.5, 3.0, 4.5, 6.0, 7.5, 9.0]:
			LapSpy_room_spots.lap("room_spots:115")
			for step: float in [0.0, 1.2, -1.2, 2.4, -2.4, 3.6, -3.6]:
				LapSpy_room_spots.lap("room_spots:116")
				var spot: Vector3 = keep_inside(far_spot(viewer, ahead, floor_rect, lateral + step) - ahead * pull, floor_rect)
				LapSpy_room_spots.lap("room_spots:117")
				spot.y = viewer.y
				LapSpy_room_spots.lap("room_spots:118")
				if (not in_view or seen.call(spot, false)) and clear(spot, taken) and (not stands.is_valid() or bool(stands.call(spot))):
					LapSpy_room_spots.lap("room_spots:119")
					return spot
	LapSpy_room_spots.lap("room_spots:120")
	return first

static func counter_spot(anchor: Dictionary, floor: Vector3 = Vector3.INF) -> Vector3:
	LapSpy_room_spots.lap("room_spots:123")
	var at: Vector3 = anchor.get("at", Vector3.ZERO)
	LapSpy_room_spots.lap("room_spots:124")
	var front: Vector3 = anchor.get("front", Vector3.ZERO)
	LapSpy_room_spots.lap("room_spots:125")
	front.y = 0.0
	LapSpy_room_spots.lap("room_spots:126")
	var spot: Vector3 = at + (front.normalized() if front.length() > 0.01 else Vector3.ZERO) * float(anchor.get("reach", 1.0))
	LapSpy_room_spots.lap("room_spots:127")
	if floor != Vector3.INF:
		LapSpy_room_spots.lap("room_spots:128")
		spot.y = floor.y
	LapSpy_room_spots.lap("room_spots:129")
	return spot

static func in_view(viewer: Vector3, ahead: Vector3, point: Vector3) -> bool:
	LapSpy_room_spots.lap("room_spots:132")
	var towards := Vector3(point.x - viewer.x, 0.0, point.z - viewer.z)
	LapSpy_room_spots.lap("room_spots:133")
	if towards.length() < KEEPER_NEAREST:
		LapSpy_room_spots.lap("room_spots:134")
		return false
	LapSpy_room_spots.lap("room_spots:135")
	return towards.normalized().dot(ahead) >= cos(deg_to_rad(KEEPER_VIEW))

static func far_spot(viewer: Vector3, ahead: Vector3, floor_rect: Rect2, lateral: float = 0.0) -> Vector3:
	LapSpy_room_spots.lap("room_spots:138")
	var reach: float = 6.0
	LapSpy_room_spots.lap("room_spots:139")
	if floor_rect.has_area():
		LapSpy_room_spots.lap("room_spots:140")
		var inner: Rect2 = floor_rect.grow(-KEEPER_MARGIN)
		LapSpy_room_spots.lap("room_spots:141")
		reach = INF
		LapSpy_room_spots.lap("room_spots:142")
		if ahead.x > 0.001:
			LapSpy_room_spots.lap("room_spots:143")
			reach = minf(reach, (inner.end.x - viewer.x) / ahead.x)
		elif ahead.x < -0.001:
			LapSpy_room_spots.lap("room_spots:145")
			reach = minf(reach, (inner.position.x - viewer.x) / ahead.x)
		LapSpy_room_spots.lap("room_spots:146")
		if ahead.z > 0.001:
			LapSpy_room_spots.lap("room_spots:147")
			reach = minf(reach, (inner.end.y - viewer.z) / ahead.z)
		elif ahead.z < -0.001:
			LapSpy_room_spots.lap("room_spots:149")
			reach = minf(reach, (inner.position.y - viewer.z) / ahead.z)
		LapSpy_room_spots.lap("room_spots:150")
		if reach == INF:
			LapSpy_room_spots.lap("room_spots:151")
			reach = 6.0
	LapSpy_room_spots.lap("room_spots:152")
	reach = clampf(reach, KEEPER_NEAREST + 0.5, 12.0)
	LapSpy_room_spots.lap("room_spots:153")
	var right := Vector3(-ahead.z, 0.0, ahead.x)
	LapSpy_room_spots.lap("room_spots:154")
	var spot: Vector3 = keep_inside(viewer + ahead * reach + right * lateral, floor_rect)
	LapSpy_room_spots.lap("room_spots:155")
	spot.y = viewer.y
	LapSpy_room_spots.lap("room_spots:156")
	return spot

const FOLDED: Dictionary = {
	"á": "a", "à": "a", "â": "a", "ä": "a", "ã": "a", "å": "a", "é": "e", "è": "e", "ê": "e", "ë": "e",
	"í": "i", "ì": "i", "î": "i", "ï": "i", "ó": "o", "ò": "o", "ô": "o", "ö": "o", "õ": "o", "ø": "o",
	"ú": "u", "ù": "u", "û": "u", "ü": "u", "ý": "y", "ñ": "n", "ç": "c",
}

const KEEPER_MARGIN: float = 1.6

const KEEPER_VIEW: float = 55.0

static func clear(point: Vector3, taken: Array[Vector3]) -> bool:
	LapSpy_room_spots.lap("room_spots:169")
	for other: Vector3 in taken:
		LapSpy_room_spots.lap("room_spots:170")
		if Vector2(point.x - other.x, point.z - other.y).length() < RoomSpots.KEEPER_RADIUS + other.z:
			LapSpy_room_spots.lap("room_spots:171")
			return false
	LapSpy_room_spots.lap("room_spots:172")
	return true

static func keep_inside(point: Vector3, floor_rect: Rect2) -> Vector3:
	LapSpy_room_spots.lap("room_spots:175")
	if not floor_rect.has_area():
		LapSpy_room_spots.lap("room_spots:176")
		return point
	LapSpy_room_spots.lap("room_spots:177")
	var inner: Rect2 = floor_rect.grow(-KEEPER_MARGIN)
	LapSpy_room_spots.lap("room_spots:178")
	return Vector3(clampf(point.x, inner.position.x, inner.end.x), point.y, clampf(point.z, inner.position.y, inner.end.y))

static func spot_clear(stand: Vector2, kept: Array[Rect2]) -> bool:
	LapSpy_room_spots.lap("room_spots:181")
	var at := Vector2(stand.x, -stand.y)
	LapSpy_room_spots.lap("room_spots:182")
	for rect: Rect2 in kept:
		LapSpy_room_spots.lap("room_spots:183")
		if rect.grow(SPOT_CLEARANCE).has_point(at):
			LapSpy_room_spots.lap("room_spots:184")
			return false
	LapSpy_room_spots.lap("room_spots:185")
	return true

const SPOT_CLEARANCE: float = 0.5

const ALONG_EPSILON: float = 0.0001

static func side_span(rect: Rect2, side: int) -> Vector2:
	LapSpy_room_spots.lap("room_spots:192")
	return Vector2(rect.position.y, rect.end.y) if side % 2 == 0 else Vector2(rect.position.x, rect.end.x)

static func side_runs(span: Vector2, others: Array) -> Array[Dictionary]:
	LapSpy_room_spots.lap("room_spots:195")
	var at_rooms: Array[float] = []
	LapSpy_room_spots.lap("room_spots:196")
	for entry: Array in others:
		LapSpy_room_spots.lap("room_spots:197")
		var shared: Vector2 = entry[1]
		LapSpy_room_spots.lap("room_spots:198")
		at_rooms.append(shared.x)
		LapSpy_room_spots.lap("room_spots:199")
		at_rooms.append(shared.y)
	LapSpy_room_spots.lap("room_spots:200")
	var cuts: Array[float] = cut_points(at_rooms, span.x, span.y, ALONG_EPSILON)
	LapSpy_room_spots.lap("room_spots:201")
	var runs: Array[Dictionary] = []
	LapSpy_room_spots.lap("room_spots:202")
	for k: int in range(cuts.size() - 1):
		LapSpy_room_spots.lap("room_spots:203")
		var middle: float = (cuts[k] + cuts[k + 1]) * 0.5
		LapSpy_room_spots.lap("room_spots:204")
		var rooms: Array[String] = []
		LapSpy_room_spots.lap("room_spots:205")
		for entry: Array in others:
			LapSpy_room_spots.lap("room_spots:206")
			var shared: Vector2 = entry[1]
			LapSpy_room_spots.lap("room_spots:207")
			if shared.x <= middle and middle <= shared.y:
				LapSpy_room_spots.lap("room_spots:208")
				rooms.append(str(entry[0]))
		LapSpy_room_spots.lap("room_spots:209")
		if not runs.is_empty() and runs.back()["rooms"] == rooms:
			LapSpy_room_spots.lap("room_spots:210")
			runs.back()["to"] = cuts[k + 1]
		else:
			LapSpy_room_spots.lap("room_spots:212")
			runs.append({"from": cuts[k], "to": cuts[k + 1], "rooms": rooms})
	LapSpy_room_spots.lap("room_spots:213")
	return runs

static func cut_points(cuts: Array[float], from: float, to: float, epsilon: float) -> Array[float]:
	LapSpy_room_spots.lap("room_spots:216")
	var inside: Array[float] = []
	LapSpy_room_spots.lap("room_spots:217")
	for at: float in cuts:
		LapSpy_room_spots.lap("room_spots:218")
		if at > from + epsilon and at < to - epsilon:
			LapSpy_room_spots.lap("room_spots:219")
			inside.append(at)
	LapSpy_room_spots.lap("room_spots:220")
	inside.sort()
	LapSpy_room_spots.lap("room_spots:221")
	var points: Array[float] = [from]
	LapSpy_room_spots.lap("room_spots:222")
	for at: float in inside:
		LapSpy_room_spots.lap("room_spots:223")
		if at - points.back() > epsilon:
			LapSpy_room_spots.lap("room_spots:224")
			points.append(at)
	LapSpy_room_spots.lap("room_spots:225")
	points.append(to)
	LapSpy_room_spots.lap("room_spots:226")
	return points

static func toward_at(layout: MapLayout, room_id: String, side: int, at: float) -> Vector3:
	LapSpy_room_spots.lap("room_spots:229")
	var span: Vector2 = side_span(layout.rect_of(room_id), side)
	LapSpy_room_spots.lap("room_spots:230")
	var along: float = ((at - span.x) / maxf(span.y - span.x, ALONG_EPSILON) - 0.5) * Grid.SIZE
	LapSpy_room_spots.lap("room_spots:231")
	if is_zero_approx(along):
		LapSpy_room_spots.lap("room_spots:232")
		return Vector3.ZERO
	LapSpy_room_spots.lap("room_spots:233")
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
	LapSpy_room_spots.lap("room_spots:250")
	var result: Dictionary = anchor.duplicate(true)
	LapSpy_room_spots.lap("room_spots:251")
	result.merge(hand, true)
	LapSpy_room_spots.lap("room_spots:252")
	result["by_hand"] = true
	LapSpy_room_spots.lap("room_spots:253")
	if key == "exit:down":
		LapSpy_room_spots.lap("room_spots:254")
		result["facing"] = fposmod(snappedf(float(result.get("facing", 180.0)), 90.0), 360.0)
	LapSpy_room_spots.lap("room_spots:255")
	return result

static func assemble(catalogue: MapCatalogue, overlay: MapOverlay, id: String, vertical_exits: Array[String], ways: Dictionary,
		layout: MapLayout, spiral: Dictionary) -> Dictionary:
	LapSpy_room_spots.lap("room_spots:259")
	var result: Dictionary = {}
	LapSpy_room_spots.lap("room_spots:260")
	for direction: String in vertical_exits:
		LapSpy_room_spots.lap("room_spots:261")
		if WayShape.exit_place(direction).is_empty() or not ways.has(direction):
			LapSpy_room_spots.lap("room_spots:262")
			continue
		LapSpy_room_spots.lap("room_spots:263")
		result["exit:" + direction] = (ways[direction] as Dictionary).duplicate(true)
	LapSpy_room_spots.lap("room_spots:264")
	var plate: Dictionary = {}
	LapSpy_room_spots.lap("room_spots:265")
	var on: MapLayout = layout if layout != null else catalogue.layout
	LapSpy_room_spots.lap("room_spots:266")
	if on != null and on.ground != null and on.ground.owns_any() and on.ground.land_holds(id):
		LapSpy_room_spots.lap("room_spots:267")
		plate = PlateRim.plate_of(on, id)
	LapSpy_room_spots.lap("room_spots:268")
	var kept: Array[Rect2] = ways_kept(result, vertical_exits)
	LapSpy_room_spots.lap("room_spots:269")
	for spot: String in SPOTS:
		LapSpy_room_spots.lap("room_spots:270")
		if spot in SET_BY_HAND:
			LapSpy_room_spots.lap("room_spots:271")
			continue
		LapSpy_room_spots.lap("room_spots:272")
		var stand: Vector2 = Vector2.ZERO if plate.is_empty() else PlateRim.clip_slot(plate, Vector2.ZERO)
		LapSpy_room_spots.lap("room_spots:273")
		stand = clear_of_ways(stand, plate, kept)
		LapSpy_room_spots.lap("room_spots:274")
		result["spot:" + spot] = {"at": [stand.x, stand.y], "facing": 0.0}
	LapSpy_room_spots.lap("room_spots:275")
	for slot: String in SLOTS:
		LapSpy_room_spots.lap("room_spots:276")
		var spot: Array = (SLOTS[slot] as Array).duplicate()
		LapSpy_room_spots.lap("room_spots:277")
		if not plate.is_empty():
			LapSpy_room_spots.lap("room_spots:278")
			var clipped: Vector2 = PlateRim.clip_slot(plate, Vector2(float(spot[0]), float(spot[1])))
			LapSpy_room_spots.lap("room_spots:279")
			spot = [clipped.x, clipped.y]
		LapSpy_room_spots.lap("room_spots:280")
		result["slot:" + slot] = {"at": spot, "facing": 0.0}
	LapSpy_room_spots.lap("room_spots:281")
	var placed: Dictionary = overlay.room_places(catalogue, id)
	LapSpy_room_spots.lap("room_spots:282")
	for key: String in placed:
		LapSpy_room_spots.lap("room_spots:283")
		if not is_place(key):
			LapSpy_room_spots.lap("room_spots:284")
			continue
		LapSpy_room_spots.lap("room_spots:285")
		if key.begins_with("exit:"):
			LapSpy_room_spots.lap("room_spots:286")
			continue
		LapSpy_room_spots.lap("room_spots:287")
		result[key] = by_hand(key, result.get(key, {"at": [0.0, 0.0], "facing": 0.0}), placed[key])
	LapSpy_room_spots.lap("room_spots:288")
	SpiralShape.lay_spots(spiral, result)
	LapSpy_room_spots.lap("room_spots:289")
	return result

static func way_along(layout: MapLayout, room_id: String, side: int, targets: Array, partner: String = "",
		lists: Array = []) -> float:
	LapSpy_room_spots.lap("room_spots:293")
	var span: Vector2 = RoomSpots.side_span(layout.rect_of(room_id), side)
	LapSpy_room_spots.lap("room_spots:294")
	var next: Array = lists[side] if lists.size() == 4 else layout.beside(room_id, side)
	LapSpy_room_spots.lap("room_spots:295")
	var through: String = partner if partner in next else ""
	LapSpy_room_spots.lap("room_spots:296")
	for target: Variant in targets:
		LapSpy_room_spots.lap("room_spots:297")
		if through.is_empty() and str(target) in next:
			LapSpy_room_spots.lap("room_spots:298")
			through = str(target)
	LapSpy_room_spots.lap("room_spots:299")
	if not through.is_empty():
		LapSpy_room_spots.lap("room_spots:300")
		var at: Vector2 = RectIndex.way_crossing(layout, room_id, through, lists)
		LapSpy_room_spots.lap("room_spots:301")
		if not is_nan(at.x):
			LapSpy_room_spots.lap("room_spots:302")
			return clampf(at.y if side % 2 == 0 else at.x, span.x, span.y)
	LapSpy_room_spots.lap("room_spots:303")
	for target: Variant in targets:
		LapSpy_room_spots.lap("room_spots:304")
		if RectIndex.stair_across(layout, room_id, str(target), side):
			LapSpy_room_spots.lap("room_spots:305")
			var shared: Vector2 = RectIndex.overlap(layout, room_id, str(target), side)
			LapSpy_room_spots.lap("room_spots:306")
			return clampf((shared.x + shared.y) * 0.5, span.x, span.y)
	LapSpy_room_spots.lap("room_spots:307")
	var cells: Array[Vector3i] = layout.edge_cells(room_id, side)
	LapSpy_room_spots.lap("room_spots:308")
	if cells.size() > 1:
		LapSpy_room_spots.lap("room_spots:309")
		var cell: Vector3i = cells[clampi(RectIndex.way_cell(layout, room_id, side, targets), 0, cells.size() - 1)]
		LapSpy_room_spots.lap("room_spots:310")
		return clampf(float(cell.y if side % 2 == 0 else cell.x), span.x, span.y)
	LapSpy_room_spots.lap("room_spots:311")
	return (span.x + span.y) * 0.5
