class_name TreeStand
extends RefCounted
const LapSpy_tree_stand = preload("res://tools/lap_spy.gd")

const TRUNK: StringName = &"trunk"
const FOOT: StringName = &"tree_foot"
const PAIR: String = "tree_pair"
const PAIR_REACH: Array[float] = [3.0, 2.6, 2.2, 3.6]
const PAIR_TURNS: Array[float] = [0.0, PI / 6, -PI / 6, PI / 3, -PI / 3, PI / 2]
const GUEST_REACH: Array[float] = [4.7, 5.2, 4.2]
const TRUNK_SHARE: float = 0.1
const STOREYS_OVER: int = 3

var room: MapRoomView
var catalogue: MapCatalogue
var overlay: MapOverlay
var read: Callable
var sides: Array[Dictionary] = []
var trees: Array[Vector3] = []
var pair: Array[Vector3] = []
var site: DressingSite = null
var failed: Dictionary[Array, bool] = {}

func _init(view: MapRoomView, map: MapCatalogue, layers: MapOverlay) -> void:
	LapSpy_tree_stand.lap("tree_stand:24")
	room = view
	LapSpy_tree_stand.lap("tree_stand:25")
	catalogue = map
	LapSpy_tree_stand.lap("tree_stand:26")
	overlay = layers
	LapSpy_tree_stand.lap("tree_stand:27")
	read = TreeWords.reader(map, view.id)

func grounds() -> DressingSite:
	LapSpy_tree_stand.lap("tree_stand:30")
	if site == null:
		LapSpy_tree_stand.lap("tree_stand:31")
		site = DressingSite.laid_of(catalogue, room.id, overlay.resolve(catalogue, room.id), GraphicsSettings.room_build()["trees"] == "light")
	LapSpy_tree_stand.lap("tree_stand:32")
	return site

func wooded() -> bool:
	LapSpy_tree_stand.lap("tree_stand:35")
	return grounds().deep or grounds().canopy_tier != Canopy.NONE or grounds().has_stand()

func opens_from_above() -> bool:
	LapSpy_tree_stand.lap("tree_stand:38")
	return grounds().deep or grounds().canopy_tier != Canopy.NONE

func spec_of(base: Dictionary, item: Dictionary) -> Dictionary:
	LapSpy_tree_stand.lap("tree_stand:41")
	if not TreeWords.is_one(item):
		LapSpy_tree_stand.lap("tree_stand:42")
		return base
	LapSpy_tree_stand.lap("tree_stand:43")
	var spec := NamedTrees.spec_of(base, read.call(item), sides, NamedTrees.grown_by(catalogue.layout, room.id), NamedTrees.on_open_ground(catalogue, room.id))
	LapSpy_tree_stand.lap("tree_stand:44")
	if spec.has(TRUNK) and spec[NamedTrees.STATE] != TreeWords.STUMP:
		LapSpy_tree_stand.lap("tree_stand:45")
		var shelves := shelves_over(catalogue, room.id)
		LapSpy_tree_stand.lap("tree_stand:46")
		if not shelves.is_empty():
			LapSpy_tree_stand.lap("tree_stand:47")
			spec[PropSlots.TREE_SHELVES] = shelves
	LapSpy_tree_stand.lap("tree_stand:48")
	return spec

static func shelves_over(map: MapCatalogue, id: String) -> Array[Rect2]:
	LapSpy_tree_stand.lap("tree_stand:51")
	var shelves: Array[Rect2] = []
	LapSpy_tree_stand.lap("tree_stand:52")
	var layout := map.layout
	LapSpy_tree_stand.lap("tree_stand:53")
	for upper: String in DressingKeepOuts.roads_above(map, id):
		LapSpy_tree_stand.lap("tree_stand:54")
		var scale := RectIndex.shape_back_of(layout, id).get_scale()
		LapSpy_tree_stand.lap("tree_stand:55")
		var metres := Vector2(scale.x, scale.z) * Grid.SIZE
		LapSpy_tree_stand.lap("tree_stand:56")
		var rect := layout.rect_of(upper)
		LapSpy_tree_stand.lap("tree_stand:57")
		var offset := rect.get_center() - layout.centre_of(id)
		LapSpy_tree_stand.lap("tree_stand:58")
		shelves.append(Rect2((Vector2(offset.x, -offset.y) - rect.size * 0.5) * metres, rect.size * metres))
	LapSpy_tree_stand.lap("tree_stand:59")
	return shelves

func around(taken: Array[Vector3], spec: Dictionary) -> Array[Vector3]:
	LapSpy_tree_stand.lap("tree_stand:62")
	if trees.is_empty() or not spec.has(TRUNK):
		LapSpy_tree_stand.lap("tree_stand:63")
		return taken
	LapSpy_tree_stand.lap("tree_stand:64")
	var kept: Array[Vector3] = taken.duplicate()
	LapSpy_tree_stand.lap("tree_stand:65")
	var reach: float = float(NamedTrees.size_row(str(spec["size"]))["apart"]) - float(spec["footprint"])
	LapSpy_tree_stand.lap("tree_stand:66")
	if reach > 0.0:
		LapSpy_tree_stand.lap("tree_stand:67")
		for tree: Vector3 in trees:
			LapSpy_tree_stand.lap("tree_stand:68")
			kept.append(Vector3(tree.x, tree.y, reach))
	LapSpy_tree_stand.lap("tree_stand:69")
	return kept

func awaited(items: Array[Dictionary], guest: Dictionary) -> Dictionary:
	LapSpy_tree_stand.lap("tree_stand:72")
	if not pair.is_empty() or guest.has("at") or guest.has("amount_copy"):
		LapSpy_tree_stand.lap("tree_stand:73")
		return {}
	LapSpy_tree_stand.lap("tree_stand:74")
	for item: Dictionary in items:
		LapSpy_tree_stand.lap("tree_stand:75")
		if item.has("flank") and item["between"] == guest["prop"] and str((read.call(item) as Dictionary)["state"]) != TreeWords.LYING:
			LapSpy_tree_stand.lap("tree_stand:76")
			return item
	LapSpy_tree_stand.lap("tree_stand:77")
	return {}

func between(slot: Dictionary, spec: Dictionary, toward: String, tree: Dictionary, taken: Array[Vector3], firm: Array[Vector3]) -> Dictionary:
	LapSpy_tree_stand.lap("tree_stand:80")
	var flank: Dictionary = NamedTrees.standing_at(spec_of(PropNames.kind_row(TreeWords.KIND), tree), PAIR)
	LapSpy_tree_stand.lap("tree_stand:81")
	var tried: Array[Dictionary] = []
	LapSpy_tree_stand.lap("tree_stand:82")
	if not slot.is_empty():
		LapSpy_tree_stand.lap("tree_stand:83")
		tried.append(slot)
	LapSpy_tree_stand.lap("tree_stand:84")
	for reach: float in GUEST_REACH:
		LapSpy_tree_stand.lap("tree_stand:85")
		for turn: int in range(4):
			LapSpy_tree_stand.lap("tree_stand:86")
			var point: Vector3 = Vector3(reach, 0.0, reach).rotated(Vector3.UP, PI / 2 * turn)
			LapSpy_tree_stand.lap("tree_stand:87")
			tried.append({"position": point, "yaw": atan2(-point.x, -point.z), "side": -1})
	LapSpy_tree_stand.lap("tree_stand:88")
	for index: int in range(tried.size()):
		LapSpy_tree_stand.lap("tree_stand:89")
		if not PropSlots.on_named_side(tried[index], toward) or not PropSlots.usable(room, tried[index], spec, taken) and (index > 0 or slot.is_empty()):
			LapSpy_tree_stand.lap("tree_stand:90")
			continue
		LapSpy_tree_stand.lap("tree_stand:91")
		var held: Array[Vector3] = firm.duplicate()
		LapSpy_tree_stand.lap("tree_stand:92")
		held.append_array(PropSlots.footprints(spec, tried[index]))
		LapSpy_tree_stand.lap("tree_stand:93")
		pair = pair_round(flank, tried[index]["position"], held)
		LapSpy_tree_stand.lap("tree_stand:94")
		if not pair.is_empty():
			LapSpy_tree_stand.lap("tree_stand:95")
			for tree_at: Vector3 in pair:
				LapSpy_tree_stand.lap("tree_stand:96")
				var kept := Vector3(tree_at.x, tree_at.z, float(flank["footprint"]))
				LapSpy_tree_stand.lap("tree_stand:97")
				taken.append(kept)
				LapSpy_tree_stand.lap("tree_stand:98")
				firm.append(kept)
			LapSpy_tree_stand.lap("tree_stand:99")
			return tried[index]
	LapSpy_tree_stand.lap("tree_stand:100")
	return slot

func beside(which: int) -> Dictionary:
	LapSpy_tree_stand.lap("tree_stand:103")
	return NamedTrees.slot_at(pair[which]) if which < pair.size() else {}

func pair_round(spec: Dictionary, guest: Vector3, firm: Array[Vector3]) -> Array[Vector3]:
	LapSpy_tree_stand.lap("tree_stand:106")
	var across: Vector3 = guest.cross(Vector3.UP).normalized() if guest.length() > 0.5 else Vector3(1.0, 0.0, 1.0).normalized()
	LapSpy_tree_stand.lap("tree_stand:107")
	for reach: float in PAIR_REACH:
		LapSpy_tree_stand.lap("tree_stand:108")
		for turn: float in PAIR_TURNS:
			LapSpy_tree_stand.lap("tree_stand:109")
			var out: Vector3 = across.rotated(Vector3.UP, turn) * reach
			LapSpy_tree_stand.lap("tree_stand:110")
			var both: Array[Vector3] = [guest + out, guest - out]
			LapSpy_tree_stand.lap("tree_stand:111")
			if both.all(stands_free.bind(spec, firm)):
				LapSpy_tree_stand.lap("tree_stand:112")
				return both
	LapSpy_tree_stand.lap("tree_stand:113")
	return []

func stands_free(point: Vector3, spec: Dictionary, firm: Array[Vector3]) -> bool:
	LapSpy_tree_stand.lap("tree_stand:116")
	return NamedTrees.stands_clear(RoomArea.dressing_of(room), sides, point, float(spec["footprint"])) \
		and PropSlots.usable(room, NamedTrees.slot_at(point), spec, firm)

func otherwise(spec: Dictionary, firm: Array[Vector3], seeded_with: int, toward: String) -> Dictionary:
	LapSpy_tree_stand.lap("tree_stand:120")
	if spec[NamedTrees.STATE] == TreeWords.LYING:
		LapSpy_tree_stand.lap("tree_stand:121")
		for share: float in (TreeWords.table()["lying"] as Dictionary)["shares"]:
			LapSpy_tree_stand.lap("tree_stand:122")
			var shorter: Dictionary = NamedTrees.shorter(spec, share)
			LapSpy_tree_stand.lap("tree_stand:123")
			var lies: Dictionary = searched(shorter, firm, seeded(seeded_with), toward)
			LapSpy_tree_stand.lap("tree_stand:124")
			if not lies.is_empty():
				LapSpy_tree_stand.lap("tree_stand:125")
				return {"slot": lies, "spec": shorter}
		LapSpy_tree_stand.lap("tree_stand:126")
		return {}
	LapSpy_tree_stand.lap("tree_stand:127")
	var places: Array[String] = [str(spec["place"])]
	LapSpy_tree_stand.lap("tree_stand:128")
	for place: String in [NamedTrees.BESIDE_WALLS, "corner", NamedTrees.ROWS, NamedTrees.FRONT, NamedTrees.MIDDLE]:
		LapSpy_tree_stand.lap("tree_stand:129")
		places.append(place)
	LapSpy_tree_stand.lap("tree_stand:130")
	for index: int in range(places.size()):
		LapSpy_tree_stand.lap("tree_stand:131")
		var tried: Dictionary = spec if index == 0 else NamedTrees.standing_at(spec, places[index])
		LapSpy_tree_stand.lap("tree_stand:132")
		var slot: Dictionary = searched(tried, firm, seeded(seeded_with), toward)
		LapSpy_tree_stand.lap("tree_stand:133")
		if not slot.is_empty():
			LapSpy_tree_stand.lap("tree_stand:134")
			return {"slot": slot, "spec": tried}
	LapSpy_tree_stand.lap("tree_stand:135")
	return {}

static func seeded(with: int) -> RandomNumberGenerator:
	LapSpy_tree_stand.lap("tree_stand:138")
	var rng := RandomNumberGenerator.new()
	LapSpy_tree_stand.lap("tree_stand:139")
	rng.seed = with
	LapSpy_tree_stand.lap("tree_stand:140")
	return rng

func searched(spec: Dictionary, firm: Array[Vector3], rng: RandomNumberGenerator, toward: String) -> Dictionary:
	LapSpy_tree_stand.lap("tree_stand:143")
	var search: Array = [spec["place"], spec["size"], spec["footprint"], spec.get("length", 0.0), toward]
	LapSpy_tree_stand.lap("tree_stand:144")
	if failed.has(search):
		LapSpy_tree_stand.lap("tree_stand:145")
		return {}
	LapSpy_tree_stand.lap("tree_stand:146")
	var slot: Dictionary = PropSlots.find_slot(room, sides, spec, around(firm, spec), rng, -1, toward)
	LapSpy_tree_stand.lap("tree_stand:147")
	if slot.is_empty():
		LapSpy_tree_stand.lap("tree_stand:148")
		failed[search] = true
	LapSpy_tree_stand.lap("tree_stand:149")
	return slot

func moved_from(asked: Dictionary, given: Dictionary, slot: Dictionary, toward: String, flanks: bool) -> String:
	LapSpy_tree_stand.lap("tree_stand:152")
	if flanks and (str(given["place"]) != PAIR or not pair.has(slot["position"])):
		LapSpy_tree_stand.lap("tree_stand:153")
		return "no two free places beside what stands between the trees"
	LapSpy_tree_stand.lap("tree_stand:154")
	if not PropSlots.on_named_side(slot, toward):
		LapSpy_tree_stand.lap("tree_stand:155")
		return "no free place on the %s side" % toward
	LapSpy_tree_stand.lap("tree_stand:156")
	var place: String = str(asked["place"])
	LapSpy_tree_stand.lap("tree_stand:157")
	if place in NamedTrees.PLACES and str(given["place"]) != place and str(given["place"]) != PAIR:
		LapSpy_tree_stand.lap("tree_stand:158")
		return "no free place where its words put it (%s), it stands at %s" % [place, given["place"]]
	LapSpy_tree_stand.lap("tree_stand:159")
	if float(given.get("length", 0.0)) < float(asked.get("length", 0.0)):
		LapSpy_tree_stand.lap("tree_stand:160")
		return "no free place for its whole length, it lies %.1f long and not %.1f" % [given["length"], asked["length"]]
	LapSpy_tree_stand.lap("tree_stand:161")
	return ""

static func verge_points(lane: Vector4, bend: Vector2, units: Vector2, side: int, radius: float) -> Array[Vector3]:
	LapSpy_tree_stand.lap("tree_stand:164")
	var points: Array[Vector3] = []
	LapSpy_tree_stand.lap("tree_stand:165")
	if lane.y <= 0.0 or side < 0 or side % 2 != int(lane.w):
		LapSpy_tree_stand.lap("tree_stand:166")
		return points
	LapSpy_tree_stand.lap("tree_stand:167")
	var across := RectIndex.side_normal(side)
	LapSpy_tree_stand.lap("tree_stand:168")
	var along := RectIndex.side_normal(3 - side % 2)
	LapSpy_tree_stand.lap("tree_stand:169")
	var inset := StreetDressing.HALF - radius - 0.04
	LapSpy_tree_stand.lap("tree_stand:170")
	var clearance := radius * units[side % 2] + 0.08
	LapSpy_tree_stand.lap("tree_stand:171")
	for offset: float in [-4.6, 4.6, -5.4, 5.4, -3.8, 3.8]:
		LapSpy_tree_stand.lap("tree_stand:172")
		var point := across * inset + along * offset
		LapSpy_tree_stand.lap("tree_stand:173")
		if PropSlots.fits_floor(point, radius) and not StreetDressing.in_lane(lane, bend, point, clearance, units):
			LapSpy_tree_stand.lap("tree_stand:174")
			points.append(point)
	LapSpy_tree_stand.lap("tree_stand:175")
	return points

func paved_tree(spec: Dictionary, slot: Dictionary, taken: Array[Vector3]) -> bool:
	LapSpy_tree_stand.lap("tree_stand:178")
	if room.terrain != "CITY" or spec[NamedTrees.STATE] != TreeWords.LIVING:
		LapSpy_tree_stand.lap("tree_stand:179")
		return false
	LapSpy_tree_stand.lap("tree_stand:180")
	var paving := TypedRead.dict(TreeWords.table(), "paved")
	LapSpy_tree_stand.lap("tree_stand:181")
	var verge := TypedRead.text(paving, OverlayKeys.stable_key(catalogue, room.id))
	LapSpy_tree_stand.lap("tree_stand:182")
	if verge.is_empty():
		LapSpy_tree_stand.lap("tree_stand:183")
		return false
	LapSpy_tree_stand.lap("tree_stand:184")
	var side := Grid.SIDES.find(verge)
	LapSpy_tree_stand.lap("tree_stand:185")
	if side >= 0:
		LapSpy_tree_stand.lap("tree_stand:186")
		var lane := HouseKitCrown.street_widths(room.id)
		LapSpy_tree_stand.lap("tree_stand:187")
		var bend := StreetDressing.lane_bend(catalogue, room.id)
		LapSpy_tree_stand.lap("tree_stand:188")
		var units := StreetDressing.breadth(catalogue, room.id)
		LapSpy_tree_stand.lap("tree_stand:189")
		var held := around(taken, spec)
		LapSpy_tree_stand.lap("tree_stand:190")
		for point: Vector3 in verge_points(lane, bend, units, side, TypedRead.num(spec, "footprint")):
			LapSpy_tree_stand.lap("tree_stand:191")
			if stands_free(point, spec, held):
				LapSpy_tree_stand.lap("tree_stand:192")
				slot.merge(NamedTrees.slot_at(point), true)
				LapSpy_tree_stand.lap("tree_stand:193")
				break
	LapSpy_tree_stand.lap("tree_stand:194")
	return true

func fitted(spec: Dictionary, slot: Dictionary, size: float, turns: bool, taken: Array[Vector3] = []) -> Dictionary:
	LapSpy_tree_stand.lap("tree_stand:197")
	var result: Dictionary = spec.duplicate(true)
	LapSpy_tree_stand.lap("tree_stand:198")
	var piece: Dictionary = result["pieces"][0]
	LapSpy_tree_stand.lap("tree_stand:199")
	if piece.get("any") is Array:
		LapSpy_tree_stand.lap("tree_stand:200")
		piece["piece"] = PropLooks.any_piece(piece["any"], "%s|%s|0" % [room.id, str(slot["position"])], room.banned_styles)
		LapSpy_tree_stand.lap("tree_stand:201")
		piece.erase("any")
	LapSpy_tree_stand.lap("tree_stand:202")
	if spec[NamedTrees.STATE] == TreeWords.LYING:
		LapSpy_tree_stand.lap("tree_stand:203")
		return result
	LapSpy_tree_stand.lap("tree_stand:204")
	var planted := turns and paved_tree(spec, slot, taken)
	LapSpy_tree_stand.lap("tree_stand:205")
	piece["crown"] = "above" if opens_from_above() else "sight"
	LapSpy_tree_stand.lap("tree_stand:206")
	var name: String = str(piece["piece"])
	LapSpy_tree_stand.lap("tree_stand:207")
	var native: float = NatureKit.height_of(name)
	LapSpy_tree_stand.lap("tree_stand:208")
	var tall: float = minf(float(piece["height"]), NatureKit.height_of(name, false) * float(TreeWords.table()["true_height"]))
	LapSpy_tree_stand.lap("tree_stand:209")
	var widest: float = float(piece["widest"])
	LapSpy_tree_stand.lap("tree_stand:210")
	var drawn: float = minf(tall / native, widest / NatureMeshes.drawn_width_of(name)) * size
	LapSpy_tree_stand.lap("tree_stand:211")
	var ordinary: float = float(NamedTrees.size_row(TreeWords.NORMAL)["height"])
	LapSpy_tree_stand.lap("tree_stand:212")
	if tall > ordinary:
		LapSpy_tree_stand.lap("tree_stand:213")
		var most: float = maxf(headroom(slot["position"], NatureMeshes.drawn_width_of(name) * 0.5 * drawn), ordinary)
		LapSpy_tree_stand.lap("tree_stand:214")
		drawn *= minf(1.0, most / tall)
		LapSpy_tree_stand.lap("tree_stand:215")
		tall = minf(tall, most)
	LapSpy_tree_stand.lap("tree_stand:216")
	var crown := Vector2(NatureMeshes.drawn_width_of(name), NatureMeshes.drawn_depth_of(name)) * 0.5 * drawn
	LapSpy_tree_stand.lap("tree_stand:217")
	var limits: Array[Vector3] = walls_from(slot["position"])
	LapSpy_tree_stand.lap("tree_stand:218")
	var best: float = -1.0
	LapSpy_tree_stand.lap("tree_stand:219")
	for yaw: float in ([float(slot["yaw"]), 0.0, PI / 2] if turns and not limits.is_empty() else [float(slot["yaw"])]):
		LapSpy_tree_stand.lap("tree_stand:220")
		var share: float = share_within(limits, crown, yaw)
		LapSpy_tree_stand.lap("tree_stand:221")
		if share > best:
			LapSpy_tree_stand.lap("tree_stand:222")
			best = share
			LapSpy_tree_stand.lap("tree_stand:223")
			slot["yaw"] = yaw
	LapSpy_tree_stand.lap("tree_stand:224")
	piece["height"] = tall * best
	LapSpy_tree_stand.lap("tree_stand:225")
	piece["widest"] = widest * best
	LapSpy_tree_stand.lap("tree_stand:226")
	if planted and size > 0.0:
		LapSpy_tree_stand.lap("tree_stand:227")
		piece["dy"] = TypedRead.num(piece, "dy") - minf(0.7, native * drawn * best * 0.075) / size
	LapSpy_tree_stand.lap("tree_stand:228")
	return result

static func held_by_tree(map: MapCatalogue, id: String) -> bool:
	LapSpy_tree_stand.lap("tree_stand:231")
	if BakedRooms.flag(map, id, "aloft"):
		LapSpy_tree_stand.lap("tree_stand:232")
		return true
	LapSpy_tree_stand.lap("tree_stand:233")
	var look: Dictionary = BakedRooms.record(map, id, "look")
	LapSpy_tree_stand.lap("tree_stand:234")
	if not TypedRead.flag(look, "up_a_tree"):
		LapSpy_tree_stand.lap("tree_stand:235")
		return false
	LapSpy_tree_stand.lap("tree_stand:236")
	if not BakedRooms.flag(map, id, "bridge"):
		LapSpy_tree_stand.lap("tree_stand:237")
		return true
	LapSpy_tree_stand.lap("tree_stand:238")
	return only_crossings(look) and TreeWords.found(str(TreeWords.table()["junction"]), str(look.get("note", ""))) == null

static func only_crossings(look: Dictionary) -> bool:
	LapSpy_tree_stand.lap("tree_stand:241")
	var added: Array = TypedRead.arr(look, "add")
	LapSpy_tree_stand.lap("tree_stand:242")
	return not added.is_empty() and added.all(func(name: Variant) -> bool: return PropNames.kind_of(str(name)) == "bridge_cross")

func headroom(point: Vector3, reach: float) -> float:
	LapSpy_tree_stand.lap("tree_stand:245")
	var layout: MapLayout = catalogue.layout
	LapSpy_tree_stand.lap("tree_stand:246")
	var frame: StringName = layout.frame_of(room.id)
	LapSpy_tree_stand.lap("tree_stand:247")
	var drawn: Vector3 = RectIndex.shape_back_of(layout, room.id).get_scale().inverse()
	LapSpy_tree_stand.lap("tree_stand:248")
	var at: Vector2 = layout.centre_of(room.id) + Vector2(point.x * drawn.x, -point.z * drawn.z) / Grid.SIZE
	LapSpy_tree_stand.lap("tree_stand:249")
	var wide: float = reach / Grid.SIZE
	LapSpy_tree_stand.lap("tree_stand:250")
	var floor_here: float = layout.ground.stand_height(room.id)
	LapSpy_tree_stand.lap("tree_stand:251")
	var storey: int = layout.cell_of(room.id).z
	LapSpy_tree_stand.lap("tree_stand:252")
	var least: float = INF
	LapSpy_tree_stand.lap("tree_stand:253")
	for x: int in range(roundi(at.x - wide), roundi(at.x + wide) + 1):
		LapSpy_tree_stand.lap("tree_stand:254")
		for y: int in range(roundi(at.y - wide), roundi(at.y + wide) + 1):
			LapSpy_tree_stand.lap("tree_stand:255")
			for up: int in range(1, STOREYS_OVER + 1):
				LapSpy_tree_stand.lap("tree_stand:256")
				for other: Variant in layout.rooms_at(frame, Vector3i(x, y, storey + up)):
					LapSpy_tree_stand.lap("tree_stand:257")
					var over: Rect2 = layout.rect_of(str(other))
					LapSpy_tree_stand.lap("tree_stand:258")
					if at.distance_to(at.clamp(over.position, over.end)) < wide and not held_by_tree(catalogue, str(other)):
						LapSpy_tree_stand.lap("tree_stand:259")
						var gap: float = layout.ground.stand_height(str(other)) - floor_here
						LapSpy_tree_stand.lap("tree_stand:260")
						if gap > 0.0:
							LapSpy_tree_stand.lap("tree_stand:261")
							least = minf(least, gap - float(TreeWords.table()["under"]))
	LapSpy_tree_stand.lap("tree_stand:262")
	return least

static func share_within(limits: Array[Vector3], crown: Vector2, yaw: float) -> float:
	LapSpy_tree_stand.lap("tree_stand:265")
	var share: float = 1.0
	LapSpy_tree_stand.lap("tree_stand:266")
	var turned := Basis(Vector3.UP, yaw)
	LapSpy_tree_stand.lap("tree_stand:267")
	for limit: Vector3 in limits:
		LapSpy_tree_stand.lap("tree_stand:268")
		var reach: float = limit.length()
		LapSpy_tree_stand.lap("tree_stand:269")
		var toward: Vector3 = limit / reach
		LapSpy_tree_stand.lap("tree_stand:270")
		share = minf(share, reach / Vector2(crown.x * toward.dot(turned.x), crown.y * toward.dot(turned.z)).length())
	LapSpy_tree_stand.lap("tree_stand:271")
	return clampf(share, float(TreeWords.table()["least"]), 1.0)

func walls_from(point: Vector3) -> Array[Vector3]:
	LapSpy_tree_stand.lap("tree_stand:274")
	var limits: Array[Vector3] = []
	LapSpy_tree_stand.lap("tree_stand:275")
	var over: float = float(TreeWords.table()["overreach"])
	LapSpy_tree_stand.lap("tree_stand:276")
	var drawn: Vector3 = RectIndex.shape_back_of(catalogue.layout, room.id).get_scale().inverse()
	LapSpy_tree_stand.lap("tree_stand:277")
	for side: int in range(mini(room.normals.size(), room.open_sides.size())):
		LapSpy_tree_stand.lap("tree_stand:278")
		if RoomSides.walled(room, side, room.open_sides[side], room.doors.has(Grid.SIDES[side])):
			LapSpy_tree_stand.lap("tree_stand:279")
			var normal: Vector3 = room.normals[side]
			LapSpy_tree_stand.lap("tree_stand:280")
			limits.append(normal * ((Grid.SIZE * 0.5 - point.dot(normal)) * absf(normal.dot(drawn)) + over))
	LapSpy_tree_stand.lap("tree_stand:281")
	var at := Vector2(point.x, point.z)
	LapSpy_tree_stand.lap("tree_stand:282")
	for plot: Rect2 in RoomTown.alley_plots(room):
		LapSpy_tree_stand.lap("tree_stand:283")
		var off: Vector2 = at.clamp(plot.position, plot.end) - at
		LapSpy_tree_stand.lap("tree_stand:284")
		var gap := Vector3(off.x * drawn.x, 0.0, off.y * drawn.z)
		LapSpy_tree_stand.lap("tree_stand:285")
		if gap.length() > 0.01:
			LapSpy_tree_stand.lap("tree_stand:286")
			limits.append(gap.normalized() * (gap.length() + over))
	LapSpy_tree_stand.lap("tree_stand:287")
	return limits

func stood(holder: Node3D, spec: Dictionary, slot: Dictionary) -> void:
	LapSpy_tree_stand.lap("tree_stand:290")
	var circles: Array[Vector3] = []
	LapSpy_tree_stand.lap("tree_stand:291")
	if spec.has(TRUNK):
		LapSpy_tree_stand.lap("tree_stand:292")
		holder.set_meta(TRUNK, float(spec[TRUNK]) * holder.scale.x)
		LapSpy_tree_stand.lap("tree_stand:293")
		circles.append(Vector3(holder.position.x, holder.position.z, float(holder.get_meta(TRUNK))))
		LapSpy_tree_stand.lap("tree_stand:294")
		trees.append(Vector3(holder.position.x, holder.position.z, float(spec[TRUNK])))
	else:
		LapSpy_tree_stand.lap("tree_stand:296")
		circles = PropSlots.footprints(spec, slot)
	LapSpy_tree_stand.lap("tree_stand:297")
	holder.set_meta(FOOT, circles)

static func crown_material(own: ShaderMaterial, kind: String, mesh: Mesh, surface: int) -> Material:
	LapSpy_tree_stand.lap("tree_stand:300")
	return Palette.crowned(Palette.canopy(own) if kind == "above" else Palette.foliage(own), mesh, surface)

static func solid_of(shape: GeometryInstance3D, box: AABB) -> AABB:
	LapSpy_tree_stand.lap("tree_stand:303")
	var holder := shape.get_parent() as Node3D
	LapSpy_tree_stand.lap("tree_stand:304")
	if holder == null or not holder.has_meta(TRUNK):
		LapSpy_tree_stand.lap("tree_stand:305")
		return box
	LapSpy_tree_stand.lap("tree_stand:306")
	var reach: float = minf(box.size.y * TRUNK_SHARE, float(holder.get_meta(TRUNK)))
	LapSpy_tree_stand.lap("tree_stand:307")
	var foot: float = maxf(box.position.y, holder.global_position.y)
	LapSpy_tree_stand.lap("tree_stand:308")
	return AABB(Vector3(holder.global_position.x - reach, foot, holder.global_position.z - reach), Vector3(reach * 2.0, box.end.y - foot, reach * 2.0))
