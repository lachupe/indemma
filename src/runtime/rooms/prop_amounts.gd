class_name PropAmounts
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")

const DIAL_END: String = "dial_end"
const KEEPS_WAYS: String = "keeps_ways"
const HASH_STEPS: float = 16777215.0
const HASH_INDEX_BITS: int = 24
const HASH_INDEX_MASK: int = (1 << HASH_INDEX_BITS) - 1

const STREWN_PLACES: Array[String] = ["edge", "corner", "quadrant", "middle", "approach"]

static func seed_of(key: String, item: Dictionary) -> int:
	LapSpy.lap("prop_amounts:13")
	return ("%s:amount:%s" % [key, item["id"]]).hash()

static func of(item: Dictionary) -> Dictionary:
	LapSpy.lap("prop_amounts:16")
	return PiecePlacer.of_words(str(item.get("amount", "one")), int(item.get("n", 0)))

static func strews(spec: Dictionary) -> bool:
	LapSpy.lap("prop_amounts:19")
	return str(spec.get("place", "edge")) in STREWN_PLACES and not spec.has("length")

static func spare(item: Dictionary) -> bool:
	LapSpy.lap("prop_amounts:22")
	return item.has("amount_copy") and not bool(item.get("counted", false))

static func arranged(spec: Dictionary) -> bool:
	LapSpy.lap("prop_amounts:25")
	return spec.has("arranged") and (spec["arranged"] is Dictionary or bool(spec["arranged"]))

static func further(item: Dictionary) -> bool:
	LapSpy.lap("prop_amounts:28")
	return item.has("amount_copy") and bool(item.get("counted", false)) and arranged(PropNames.kind_row(PropNames.kind_of(str(item["prop"]))))

static func expand(items: Array[Dictionary], key: String, cells: float) -> Array[Dictionary]:
	LapSpy.lap("prop_amounts:31")
	var result: Array[Dictionary] = []
	LapSpy.lap("prop_amounts:32")
	for item: Dictionary in items:
		LapSpy.lap("prop_amounts:33")
		result.append(item)
		LapSpy.lap("prop_amounts:34")
		if item["origin"] == "seeded" or item.has("at"):
			LapSpy.lap("prop_amounts:35")
			continue
		LapSpy.lap("prop_amounts:36")
		var spec: Dictionary = PropNames.kind_row(PropNames.kind_of(str(item["prop"])))
		LapSpy.lap("prop_amounts:37")
		var how: Dictionary = of(item)
		LapSpy.lap("prop_amounts:38")
		if how["class"] != PiecePlacer.COUNTED and arranged(spec):
			LapSpy.lap("prop_amounts:39")
			continue
		LapSpy.lap("prop_amounts:40")
		var strewn: bool = how["class"] == PiecePlacer.LITTERED and strews(spec)
		LapSpy.lap("prop_amounts:41")
		if how["class"] == PiecePlacer.LITTERED and not strewn:
			LapSpy.lap("prop_amounts:42")
			how = PiecePlacer.amount(PiecePlacer.MANY)
		LapSpy.lap("prop_amounts:43")
		if item.has("stand"):
			LapSpy.lap("prop_amounts:44")
			how = PiecePlacer.amount(PiecePlacer.FEW)
		LapSpy.lap("prop_amounts:45")
		var pieces: int = int(item["stand"]) if item.has("stand") else PiecePlacer.pieces(how, int(spec.get("scatter_max", 1)), cells, seed_of(key, item))
		LapSpy.lap("prop_amounts:46")
		if how["class"] == PiecePlacer.COUNTED and arranged(spec):
			LapSpy.lap("prop_amounts:47")
			pieces = mini(pieces, PropArrangement.MOST)
		LapSpy.lap("prop_amounts:48")
		var ends: PackedFloat32Array = PiecePlacer.thinning(how, pieces)
		LapSpy.lap("prop_amounts:49")
		var voiced: bool = pieces > 1 and TreeWords.is_one(item)
		LapSpy.lap("prop_amounts:50")
		for copy: int in range(1, pieces):
			LapSpy.lap("prop_amounts:51")
			var twin: Dictionary = item.duplicate()
			LapSpy.lap("prop_amounts:52")
			twin["amount_copy"] = copy
			LapSpy.lap("prop_amounts:53")
			if ends[copy] < INF:
				LapSpy.lap("prop_amounts:54")
				twin[DIAL_END] = ends[copy]
			LapSpy.lap("prop_amounts:55")
			if voiced:
				LapSpy.lap("prop_amounts:56")
				twin.merge(NamedTrees.voice(item, copy, pieces), true)
			LapSpy.lap("prop_amounts:57")
			twin["id"] = "%s~%d" % [item["id"], copy]
			LapSpy.lap("prop_amounts:58")
			twin["place_key"] = "%s~%d" % [item.get("place_key", item["id"]), copy]
			LapSpy.lap("prop_amounts:59")
			if how["class"] == PiecePlacer.COUNTED:
				LapSpy.lap("prop_amounts:60")
				twin["counted"] = true
			LapSpy.lap("prop_amounts:61")
			if strewn:
				LapSpy.lap("prop_amounts:62")
				var span: Array = PiecePlacer.amount_row(PiecePlacer.LITTERED).get("size", [1.0, 1.0])
				LapSpy.lap("prop_amounts:63")
				twin["strewn"] = lerpf(float(span[0]), float(span[1]), PiecePlacer.h(Vector2(copy, 0.0), seed_of(key, item)))
				LapSpy.lap("prop_amounts:64")
				twin["scale"] = float(item.get("scale", 1.0)) * float(twin["strewn"])
			LapSpy.lap("prop_amounts:65")
			result.append(twin)
		LapSpy.lap("prop_amounts:66")
		if voiced:
			LapSpy.lap("prop_amounts:67")
			result[result.size() - pieces] = item.merged(NamedTrees.voice(item, 0, pieces), true)
	LapSpy.lap("prop_amounts:68")
	return result

static func strewn_slot(room: MapRoomView, spec: Dictionary, taken: Array[Vector3], item: Dictionary, key: String, memo: Dictionary,
		on_sides: Array[bool] = []) -> Dictionary:
	LapSpy.lap("prop_amounts:72")
	var base: String = str(item["id"]).get_slice("~", 0)
	LapSpy.lap("prop_amounts:73")
	var memo_key: String = "strewn:" + base
	LapSpy.lap("prop_amounts:74")
	if not memo.has(memo_key) and not on_sides.is_empty() and not on_sides.has(true):
		LapSpy.lap("prop_amounts:75")
		memo[memo_key] = [[], 0]
	LapSpy.lap("prop_amounts:76")
	if not memo.has(memo_key):
		LapSpy.lap("prop_amounts:77")
		var foot: float = float(spec.get("footprint", 0.5))
		LapSpy.lap("prop_amounts:78")
		var half: float = Grid.SIZE / 2 - foot
		LapSpy.lap("prop_amounts:79")
		var seed: int = seed_of(key, {"id": base})
		LapSpy.lap("prop_amounts:80")
		var row: Dictionary = {"step": 2.0 * foot * float(PiecePlacer.amount_row(PiecePlacer.LITTERED).get("spread", 1.2)), "height": [1.0, 1.0]}
		LapSpy.lap("prop_amounts:81")
		var field: CaveRoomField = CaveRoomField.of(room)
		LapSpy.lap("prop_amounts:82")
		var area: ActiveArea = RoomArea.dressing_of(room)
		LapSpy.lap("prop_amounts:83")
		var surface: PiecePlacer.Area = PiecePlacer.area_of(Rect2(-half, -half, half * 2.0, half * 2.0),
			(func(p: Vector2) -> float: return 1.0 if field.depth_at(p.x, p.y) >= foot else 0.0) if field != null else Callable())
		LapSpy.lap("prop_amounts:85")
		var clear: Array = [] if field != null or area.indoor else [PiecePlacer.clear_of(area, Vector2.ZERO)]
		LapSpy.lap("prop_amounts:86")
		var poses: Array = PiecePlacer.place(surface, clear, row, PiecePlacer.amount(PiecePlacer.LITTERED), seed)
		LapSpy.lap("prop_amounts:87")
		memo[memo_key] = [hash_order(poses, seed + 9), 0]
	LapSpy.lap("prop_amounts:88")
	var held: Array = memo[memo_key]
	LapSpy.lap("prop_amounts:89")
	var poses: Array = held[0]
	LapSpy.lap("prop_amounts:90")
	var under: Array[Vector3] = []
	LapSpy.lap("prop_amounts:91")
	for circle: Vector3 in taken:
		LapSpy.lap("prop_amounts:92")
		under.append(Vector3(circle.x, circle.y, circle.z * TerrainPlacing.TRUNK_SHARE) if circle.z > PropSlots.CROWN else circle)
	LapSpy.lap("prop_amounts:93")
	while int(held[1]) < poses.size():
		LapSpy.lap("prop_amounts:94")
		var pose: Array = poses[int(held[1])]
		LapSpy.lap("prop_amounts:95")
		held[1] = int(held[1]) + 1
		LapSpy.lap("prop_amounts:96")
		var p: Vector2 = pose[0]
		LapSpy.lap("prop_amounts:97")
		if not on_sides.is_empty() and not on_sides[PropSlots.nearest_side(room, Vector3(p.x, 0.0, p.y))]:
			LapSpy.lap("prop_amounts:98")
			continue
		LapSpy.lap("prop_amounts:99")
		var slot: Dictionary = {"position": Vector3(p.x, 0.0, p.y), "yaw": float(pose[1]), "side": -1}
		LapSpy.lap("prop_amounts:100")
		if PropSlots.usable(room, slot, spec, under):
			LapSpy.lap("prop_amounts:101")
			return slot
	LapSpy.lap("prop_amounts:102")
	return {}

static func hash_order(poses: Array, salt: int) -> Array:
	LapSpy.lap("prop_amounts:105")
	var ranks := PackedInt64Array()
	LapSpy.lap("prop_amounts:106")
	ranks.resize(poses.size())
	LapSpy.lap("prop_amounts:107")
	for index: int in range(poses.size()):
		LapSpy.lap("prop_amounts:108")
		ranks[index] = (roundi(PiecePlacer.h((poses[index] as Array)[0], salt) * HASH_STEPS) << HASH_INDEX_BITS) | index
	LapSpy.lap("prop_amounts:109")
	ranks.sort()
	LapSpy.lap("prop_amounts:110")
	var ordered: Array = []
	LapSpy.lap("prop_amounts:111")
	ordered.resize(poses.size())
	LapSpy.lap("prop_amounts:112")
	for place: int in range(ranks.size()):
		LapSpy.lap("prop_amounts:113")
		ordered[place] = poses[ranks[place] & HASH_INDEX_MASK]
	LapSpy.lap("prop_amounts:114")
	return ordered

static func room_for(room: MapRoomView, sides: Array[Dictionary], spec: Dictionary, firm: Array[Vector3], rng: RandomNumberGenerator,
		side: int, toward: String, item: Dictionary, key: String, memo: Dictionary) -> Dictionary:
	LapSpy.lap("prop_amounts:118")
	var slot: Dictionary = PropSlots.find_slot(room, sides, spec, firm, rng, side, toward)
	LapSpy.lap("prop_amounts:119")
	var cave_floor: bool = CaveRoomField.of(room) != null and strews(spec)
	LapSpy.lap("prop_amounts:120")
	if slot.is_empty() and (item.has("counted") or bool(of(item)["stated"]) or cave_floor) and str(spec.get("place", "edge")) != "water":
		LapSpy.lap("prop_amounts:121")
		if PropSlots.hangs(spec) and not bool(spec.get("holds", false)):
			LapSpy.lap("prop_amounts:122")
			slot = strewn_to_wall(room, sides, spec, firm, item, key, memo, CaveRoomField.WALL_KEEP, float(spec.get("footprint", 0.5)))
		else:
			LapSpy.lap("prop_amounts:124")
			slot = strewn_on_holds(room, sides, spec, firm, item, key, memo)
	LapSpy.lap("prop_amounts:125")
	return slot

static func strewn_on_holds(room: MapRoomView, sides: Array[Dictionary], spec: Dictionary, taken: Array[Vector3], item: Dictionary,
		key: String, memo: Dictionary, ceiling: Array = []) -> Dictionary:
	LapSpy.lap("prop_amounts:129")
	if not bool(spec.get("holds", false)):
		LapSpy.lap("prop_amounts:130")
		return strewn_slot(room, spec, taken, item, key, memo)
	LapSpy.lap("prop_amounts:131")
	var walled: Dictionary = strewn_to_wall(room, sides, spec, taken, item, key, memo, float(spec.get("footprint", 0.5)) + 0.05, MapProps.HELD_ENDS)
	LapSpy.lap("prop_amounts:132")
	if not walled.is_empty() and not ceiling.is_empty() and PropSlots.held_top(room, ceiling[0], ceiling[1], walled) - PropSlots.HEAD_HEIGHT >= PropSlots.HUNG_LEAST:
		LapSpy.lap("prop_amounts:133")
		walled["hang_clear"] = PropSlots.HEAD_HEIGHT
	LapSpy.lap("prop_amounts:134")
	return walled

static func strewn_to_wall(room: MapRoomView, sides: Array[Dictionary], spec: Dictionary, taken: Array[Vector3], item: Dictionary,
		key: String, memo: Dictionary, keep: float, clearance: float) -> Dictionary:
	LapSpy.lap("prop_amounts:138")
	var on_sides: Array[bool] = []
	LapSpy.lap("prop_amounts:139")
	for side: int in range(room.normals.size()):
		LapSpy.lap("prop_amounts:140")
		on_sides.append(MapProps.walled_slot(room, {"side": side}))
	LapSpy.lap("prop_amounts:141")
	var slot: Dictionary = strewn_slot(room, spec, taken, item, key, memo, on_sides)
	LapSpy.lap("prop_amounts:142")
	while not slot.is_empty():
		LapSpy.lap("prop_amounts:143")
		var walled: Dictionary = on_nearest_wall(room, slot, keep)
		LapSpy.lap("prop_amounts:144")
		if not walled.is_empty() and MapProps.walled_slot(room, walled) and PropSlots.clear_of_opening(room, sides, walled, clearance) \
				and PropSlots.usable(room, walled, spec, taken):
			LapSpy.lap("prop_amounts:146")
			return walled
		LapSpy.lap("prop_amounts:147")
		slot = strewn_slot(room, spec, taken, item, key, memo, on_sides)
	LapSpy.lap("prop_amounts:148")
	return slot

static func on_nearest_wall(room: MapRoomView, slot: Dictionary, keep: float = CaveRoomField.WALL_KEEP) -> Dictionary:
	LapSpy.lap("prop_amounts:151")
	var at: Vector3 = slot["position"]
	LapSpy.lap("prop_amounts:152")
	var side: int = PropSlots.nearest_side(room, at)
	LapSpy.lap("prop_amounts:153")
	var normal: Vector3 = room.normals[side]
	LapSpy.lap("prop_amounts:154")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy.lap("prop_amounts:155")
	var inset: float = PropSlots.ROUGH_INSET if room.cave else PropSlots.WALL_INSET
	LapSpy.lap("prop_amounts:156")
	return PropSlots.wall_slot(room, normal, at.dot(tangent), inset, {"side": side}, keep)

static func unplaced(item: Dictionary, name: String, names: Array[String], fates: Dictionary, why: String) -> void:
	LapSpy.lap("prop_amounts:159")
	if not spare(item):
		LapSpy.lap("prop_amounts:160")
		names.append(name)
	LapSpy.lap("prop_amounts:161")
	if not fates.has(str(item["id"])):
		LapSpy.lap("prop_amounts:162")
		fates[str(item["id"])] = ("a counted piece found no place (a placement error): " if item.has("counted") else "") + why

static func stood(holder: Node3D, item: Dictionary) -> Array:
	LapSpy.lap("prop_amounts:165")
	if bool(of(item)["stated"]) and PropDetail.small_prop(MapProps.extent_of(holder)):
		LapSpy.lap("prop_amounts:166")
		PropDetail.keep(holder)
	LapSpy.lap("prop_amounts:167")
	return [holder, item]

static func cells_of(room: MapRoomView, catalogue: MapCatalogue) -> float:
	LapSpy.lap("prop_amounts:170")
	var dims: Vector2 = catalogue.layout.dims_of(room.id) if catalogue.layout != null else Vector2.ONE
	LapSpy.lap("prop_amounts:171")
	return maxf(dims.x * dims.y, 1.0)

static func arranged_count(items: Array[Dictionary], kind: String, spec: Dictionary, set_of: Dictionary, room: MapRoomView,
		catalogue: MapCatalogue, item: Dictionary) -> int:
	LapSpy.lap("prop_amounts:175")
	var how: Dictionary = PiecePlacer.amount(PiecePlacer.COUNTED, 1)
	LapSpy.lap("prop_amounts:176")
	for other: Dictionary in items:
		LapSpy.lap("prop_amounts:177")
		if other["origin"] != "seeded" and PropNames.kind_of(str(other["prop"])) == kind and how["class"] == PiecePlacer.COUNTED:
			LapSpy.lap("prop_amounts:178")
			how = of({"amount": other.get("amount", "one")})
	LapSpy.lap("prop_amounts:179")
	if how["class"] == PiecePlacer.COUNTED:
		LapSpy.lap("prop_amounts:180")
		return 0
	LapSpy.lap("prop_amounts:181")
	if how["class"] == PiecePlacer.LITTERED:
		LapSpy.lap("prop_amounts:182")
		how = PiecePlacer.amount(PiecePlacer.MANY)
	LapSpy.lap("prop_amounts:183")
	var pieces: int = PiecePlacer.pieces(how, int(spec.get("scatter_max", set_of.get("most", 1))), cells_of(room, catalogue),
		seed_of(OverlayKeys.stable_key(catalogue, room.id), item))
	LapSpy.lap("prop_amounts:185")
	if not set_of.is_empty() and pieces <= int(set_of.get("most", 1)):
		LapSpy.lap("prop_amounts:186")
		return 0
	LapSpy.lap("prop_amounts:187")
	return pieces if pieces > 1 else 0
