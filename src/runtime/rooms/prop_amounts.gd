class_name PropAmounts
extends RefCounted

const DIAL_END: String = "dial_end"
const KEEPS_WAYS: String = "keeps_ways"
const HASH_STEPS: float = 16777215.0
const HASH_INDEX_BITS: int = 24
const HASH_INDEX_MASK: int = (1 << HASH_INDEX_BITS) - 1

const STREWN_PLACES: Array[String] = ["edge", "corner", "quadrant", "middle", "approach"]

static func seed_of(key: String, item: Dictionary) -> int:
	return ("%s:amount:%s" % [key, item["id"]]).hash()

static func of(item: Dictionary) -> Dictionary:
	return PiecePlacer.of_words(str(item.get("amount", "one")), int(item.get("n", 0)))

static func strews(spec: Dictionary) -> bool:
	return str(spec.get("place", "edge")) in STREWN_PLACES and not spec.has("length")

static func spare(item: Dictionary) -> bool:
	return item.has("amount_copy") and not bool(item.get("counted", false))

static func arranged(spec: Dictionary) -> bool:
	return spec.has("arranged") and (spec["arranged"] is Dictionary or bool(spec["arranged"]))

static func further(item: Dictionary) -> bool:
	return item.has("amount_copy") and bool(item.get("counted", false)) and arranged(PropNames.kind_row(PropNames.kind_of(str(item["prop"]))))

static func expand(items: Array[Dictionary], key: String, cells: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Dictionary in items:
		result.append(item)
		if item["origin"] == "seeded" or item.has("at"):
			continue
		var spec: Dictionary = PropNames.kind_row(PropNames.kind_of(str(item["prop"])))
		var how: Dictionary = of(item)
		if how["class"] != PiecePlacer.COUNTED and arranged(spec):
			continue
		var strewn: bool = how["class"] == PiecePlacer.LITTERED and strews(spec)
		if how["class"] == PiecePlacer.LITTERED and not strewn:
			how = PiecePlacer.amount(PiecePlacer.MANY)
		if item.has("stand"):
			how = PiecePlacer.amount(PiecePlacer.FEW)
		var pieces: int = int(item["stand"]) if item.has("stand") else PiecePlacer.pieces(how, int(spec.get("scatter_max", 1)), cells, seed_of(key, item))
		if how["class"] == PiecePlacer.COUNTED and arranged(spec):
			pieces = mini(pieces, PropArrangement.MOST)
		var ends: PackedFloat32Array = PiecePlacer.thinning(how, pieces)
		var voiced: bool = pieces > 1 and TreeWords.is_one(item)
		for copy: int in range(1, pieces):
			var twin: Dictionary = item.duplicate()
			twin["amount_copy"] = copy
			if ends[copy] < INF:
				twin[DIAL_END] = ends[copy]
			if voiced:
				twin.merge(NamedTrees.voice(item, copy, pieces), true)
			twin["id"] = "%s~%d" % [item["id"], copy]
			twin["place_key"] = "%s~%d" % [item.get("place_key", item["id"]), copy]
			if how["class"] == PiecePlacer.COUNTED:
				twin["counted"] = true
			if strewn:
				var span: Array = PiecePlacer.amount_row(PiecePlacer.LITTERED).get("size", [1.0, 1.0])
				twin["strewn"] = lerpf(float(span[0]), float(span[1]), PiecePlacer.h(Vector2(copy, 0.0), seed_of(key, item)))
				twin["scale"] = float(item.get("scale", 1.0)) * float(twin["strewn"])
			result.append(twin)
		if voiced:
			result[result.size() - pieces] = item.merged(NamedTrees.voice(item, 0, pieces), true)
	return result

static func strewn_slot(room: MapRoomView, spec: Dictionary, taken: Array[Vector3], item: Dictionary, key: String, memo: Dictionary) -> Dictionary:
	var held: Array = strewn_poses(room, spec, item, key, memo)
	var under: Array[Vector3] = under_crowns(taken)
	while int(held[1]) < (held[0] as Array).size():
		var slot: Dictionary = next_strewn(held)
		if PropSlots.usable(room, slot, spec, under):
			return slot
	return {}

static func strewn_poses(room: MapRoomView, spec: Dictionary, item: Dictionary, key: String, memo: Dictionary) -> Array:
	var memo_key: String = strewn_key(item)
	if not memo.has(memo_key):
		var foot: float = float(spec.get("footprint", 0.5))
		var half: float = Grid.SIZE / 2 - foot
		var seed: int = seed_of(key, {"id": str(item["id"]).get_slice("~", 0)})
		var row: Dictionary = {"step": 2.0 * foot * float(PiecePlacer.amount_row(PiecePlacer.LITTERED).get("spread", 1.2)), "height": [1.0, 1.0]}
		var field: CaveRoomField = CaveRoomField.of(room)
		var area: ActiveArea = RoomArea.dressing_of(room)
		var surface: PiecePlacer.Area = PiecePlacer.area_of(Rect2(-half, -half, half * 2.0, half * 2.0),
			(func(p: Vector2) -> float: return 1.0 if field.depth_at(p.x, p.y) >= foot else 0.0) if field != null else Callable())
		var clear: Array = [] if field != null or area.indoor else [PiecePlacer.clear_of(area, Vector2.ZERO)]
		var evenly: Dictionary = {"class": PiecePlacer.WHOLE, "near": PiecePlacer.amount(PiecePlacer.LITTERED)["near"], "far": 1.0}
		var poses: Array = PiecePlacer.place(surface, clear, row, evenly, seed)
		memo[memo_key] = [hash_order(poses, seed + 9), 0]
	return memo[memo_key]

static func strewn_key(item: Dictionary) -> String:
	return "strewn:" + str(item["id"]).get_slice("~", 0)

static func next_strewn(held: Array) -> Dictionary:
	var pose: Array = (held[0] as Array)[int(held[1])]
	held[1] = int(held[1]) + 1
	var p: Vector2 = pose[0]
	return {"position": Vector3(p.x, 0.0, p.y), "yaw": float(pose[1]), "side": -1}

static func under_crowns(taken: Array[Vector3]) -> Array[Vector3]:
	var under: Array[Vector3] = []
	for circle: Vector3 in taken:
		under.append(Vector3(circle.x, circle.y, circle.z * TerrainPlacing.TRUNK_SHARE) if circle.z > PropSlots.CROWN else circle)
	return under

static func hash_order(poses: Array, salt: int) -> Array:
	var ranks := PackedInt64Array()
	ranks.resize(poses.size())
	for index: int in range(poses.size()):
		ranks[index] = (roundi(PiecePlacer.h((poses[index] as Array)[0], salt) * HASH_STEPS) << HASH_INDEX_BITS) | index
	ranks.sort()
	var ordered: Array = []
	ordered.resize(poses.size())
	for place: int in range(ranks.size()):
		ordered[place] = poses[ranks[place] & HASH_INDEX_MASK]
	return ordered

static func room_for(room: MapRoomView, sides: Array[Dictionary], spec: Dictionary, firm: Array[Vector3], rng: RandomNumberGenerator,
		side: int, toward: String, item: Dictionary, key: String, memo: Dictionary) -> Dictionary:
	var slot: Dictionary = PropSlots.find_slot(room, sides, spec, firm, rng, side, toward)
	var cave_floor: bool = CaveRoomField.of(room) != null and strews(spec)
	if slot.is_empty() and (item.has("counted") or bool(of(item)["stated"]) or cave_floor) and str(spec.get("place", "edge")) != "water":
		if PropSlots.hangs(spec) and not bool(spec.get("holds", false)):
			slot = strewn_to_wall(room, sides, spec, firm, item, key, memo, CaveRoomField.WALL_KEEP, float(spec.get("footprint", 0.5)))
		else:
			slot = strewn_on_holds(room, sides, spec, firm, item, key, memo)
	return slot

static func strewn_on_holds(room: MapRoomView, sides: Array[Dictionary], spec: Dictionary, taken: Array[Vector3], item: Dictionary,
		key: String, memo: Dictionary, ceiling: Array = []) -> Dictionary:
	if not bool(spec.get("holds", false)):
		return strewn_slot(room, spec, taken, item, key, memo)
	var walled: Dictionary = strewn_to_wall(room, sides, spec, taken, item, key, memo, float(spec.get("footprint", 0.5)) + 0.05, MapProps.HELD_ENDS)
	if not walled.is_empty() and not ceiling.is_empty() and PropSlots.held_top(room, ceiling[0], ceiling[1], walled) - PropSlots.HEAD_HEIGHT >= PropSlots.HUNG_LEAST:
		walled["hang_clear"] = PropSlots.HEAD_HEIGHT
	return walled

static func strewn_to_wall(room: MapRoomView, sides: Array[Dictionary], spec: Dictionary, taken: Array[Vector3], item: Dictionary,
		key: String, memo: Dictionary, keep: float, clearance: float) -> Dictionary:
	var on_sides: Array[bool] = []
	for side: int in range(room.normals.size()):
		on_sides.append(MapProps.walled_slot(room, {"side": side}))
	if not on_sides.has(true):
		memo[strewn_key(item)] = [[], 0]
		return {}
	var held: Array = strewn_poses(room, spec, item, key, memo)
	var under: Array[Vector3] = under_crowns(taken)
	while int(held[1]) < (held[0] as Array).size():
		var slot: Dictionary = next_strewn(held)
		if not on_sides[PropSlots.nearest_side(room, slot["position"])]:
			continue
		var walled: Dictionary = on_nearest_wall(room, slot, keep)
		if not walled.is_empty() and PropSlots.clear_of_opening(room, sides, walled, clearance) \
				and PropSlots.usable(room, walled, spec, taken) and PropSlots.usable(room, slot, spec, under):
			return walled
	return {}

static func on_nearest_wall(room: MapRoomView, slot: Dictionary, keep: float = CaveRoomField.WALL_KEEP) -> Dictionary:
	var at: Vector3 = slot["position"]
	var side: int = PropSlots.nearest_side(room, at)
	var normal: Vector3 = room.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var inset: float = PropSlots.ROUGH_INSET if room.cave else PropSlots.WALL_INSET
	return PropSlots.wall_slot(room, normal, at.dot(tangent), inset, {"side": side}, keep)

static func unplaced(item: Dictionary, name: String, names: Array[String], fates: Dictionary, why: String) -> void:
	if not spare(item):
		names.append(name)
	if not fates.has(str(item["id"])):
		fates[str(item["id"])] = ("a counted piece found no place (a placement error): " if item.has("counted") else "") + why

static func stood(holder: Node3D, item: Dictionary) -> Array:
	if bool(of(item)["stated"]) and PropDetail.small_prop(MapProps.extent_of(holder)):
		PropDetail.keep(holder)
	return [holder, item]

static func cells_of(room: MapRoomView, catalogue: MapCatalogue) -> float:
	var dims: Vector2 = catalogue.layout.dims_of(room.id) if catalogue.layout != null else Vector2.ONE
	return maxf(dims.x * dims.y, 1.0)

static func arranged_count(items: Array[Dictionary], kind: String, spec: Dictionary, set_of: Dictionary, room: MapRoomView,
		catalogue: MapCatalogue, item: Dictionary) -> int:
	var how: Dictionary = PiecePlacer.amount(PiecePlacer.COUNTED, 1)
	for other: Dictionary in items:
		if other["origin"] != "seeded" and PropNames.kind_of(str(other["prop"])) == kind and how["class"] == PiecePlacer.COUNTED:
			how = of({"amount": other.get("amount", "one")})
	if how["class"] == PiecePlacer.COUNTED:
		return 0
	if how["class"] == PiecePlacer.LITTERED:
		how = PiecePlacer.amount(PiecePlacer.MANY)
	var pieces: int = PiecePlacer.pieces(how, int(spec.get("scatter_max", set_of.get("most", 1))), cells_of(room, catalogue),
		seed_of(OverlayKeys.stable_key(catalogue, room.id), item))
	if not set_of.is_empty() and pieces <= int(set_of.get("most", 1)):
		return 0
	return pieces if pieces > 1 else 0
