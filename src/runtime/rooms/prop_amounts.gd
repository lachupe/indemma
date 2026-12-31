class_name PropAmounts
extends RefCounted

const DIAL_END: String = "dial_end"
const KEEPS_WAYS: String = "keeps_ways"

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
	var places: StrewnPlaces = strewn_places(room, spec, item, key, memo, false)
	places.run(FrameBudget.AT_ONCE)
	var under: Array[Vector3] = under_crowns(taken)
	while places.left():
		var slot: Dictionary = places.next()
		if PropSlots.usable(room, slot, spec, under):
			return slot
	return {}

static func strewn_places(room: MapRoomView, spec: Dictionary, item: Dictionary, key: String, memo: Dictionary, to_wall: bool) -> StrewnPlaces:
	var base: String = str(item["id"]).get_slice("~", 0)
	var memo_key: String = "strewn:" + base
	if not memo.has(memo_key):
		memo[memo_key] = StrewnPlaces.nowhere() if to_wall and not walled_sides(room).has(true) \
			else StrewnPlaces.over(CaveRoomField.of(room), RoomArea.dressing_of(room), float(spec.get("footprint", 0.5)), seed_of(key, {"id": base}))
	return memo[memo_key]

static func walled_sides(room: MapRoomView) -> Array[bool]:
	var walled: Array[bool] = []
	for side: int in range(room.normals.size()):
		walled.append(MapProps.walled_slot(room, {"side": side}))
	return walled

static func under_crowns(taken: Array[Vector3]) -> Array[Vector3]:
	var under: Array[Vector3] = []
	for circle: Vector3 in taken:
		under.append(Vector3(circle.x, circle.y, circle.z * TerrainPlacing.TRUNK_SHARE) if circle.z > PropSlots.CROWN else circle)
	return under

static func strewn_if_full(room: MapRoomView, spec: Dictionary, item: Dictionary) -> bool:
	var cave_floor: bool = CaveRoomField.of(room) != null and strews(spec)
	return (item.has("counted") or bool(of(item)["stated"]) or cave_floor) and str(spec.get("place", "edge")) != "water"

static func strewn_room(room: MapRoomView, sides: Array[Dictionary], spec: Dictionary, firm: Array[Vector3], item: Dictionary,
		key: String, memo: Dictionary) -> Dictionary:
	if PropSlots.hangs(spec) and not bool(spec.get("holds", false)):
		return strewn_to_wall(room, sides, spec, firm, item, key, memo, CaveRoomField.WALL_KEEP, float(spec.get("footprint", 0.5)))
	return strewn_on_holds(room, sides, spec, firm, item, key, memo)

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
	var places: StrewnPlaces = strewn_places(room, spec, item, key, memo, true)
	places.run(FrameBudget.AT_ONCE)
	var on_sides: Array[bool] = walled_sides(room)
	var under: Array[Vector3] = under_crowns(taken)
	while places.left():
		var slot: Dictionary = places.next()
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
