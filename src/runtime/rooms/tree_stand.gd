class_name TreeStand
extends RefCounted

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
	room = view
	catalogue = map
	overlay = layers
	read = TreeWords.reader(map, view.id)

func grounds() -> DressingSite:
	if site == null:
		site = DressingSite.laid_of(catalogue, room.id, overlay.resolve(catalogue, room.id), GraphicsSettings.room_build()["trees"] == "light")
	return site

func wooded() -> bool:
	return grounds().deep or grounds().canopy_tier != Canopy.NONE or grounds().has_stand()

func opens_from_above() -> bool:
	return grounds().deep or grounds().canopy_tier != Canopy.NONE

func spec_of(base: Dictionary, item: Dictionary) -> Dictionary:
	if not TreeWords.is_one(item):
		return base
	return NamedTrees.spec_of(base, read.call(item), sides, NamedTrees.grown_by(catalogue.layout, room.id), NamedTrees.on_open_ground(catalogue, room.id))

func around(taken: Array[Vector3], spec: Dictionary) -> Array[Vector3]:
	if trees.is_empty() or not spec.has(TRUNK):
		return taken
	var kept: Array[Vector3] = taken.duplicate()
	var reach: float = float(NamedTrees.size_row(str(spec["size"]))["apart"]) - float(spec["footprint"])
	if reach > 0.0:
		for tree: Vector3 in trees:
			kept.append(Vector3(tree.x, tree.y, reach))
	return kept

func awaited(items: Array[Dictionary], guest: Dictionary) -> Dictionary:
	if not pair.is_empty() or guest.has("at") or guest.has("amount_copy"):
		return {}
	for item: Dictionary in items:
		if item.has("flank") and item["between"] == guest["prop"] and str((read.call(item) as Dictionary)["state"]) != TreeWords.LYING:
			return item
	return {}

func between(slot: Dictionary, spec: Dictionary, toward: String, tree: Dictionary, taken: Array[Vector3], firm: Array[Vector3]) -> Dictionary:
	var flank: Dictionary = NamedTrees.standing_at(spec_of(PropNames.kind_row(TreeWords.KIND), tree), PAIR)
	var tried: Array[Dictionary] = []
	if not slot.is_empty():
		tried.append(slot)
	for reach: float in GUEST_REACH:
		for turn: int in range(4):
			var point: Vector3 = Vector3(reach, 0.0, reach).rotated(Vector3.UP, PI / 2 * turn)
			tried.append({"position": point, "yaw": atan2(-point.x, -point.z), "side": -1})
	for index: int in range(tried.size()):
		if not PropSlots.on_named_side(tried[index], toward) or not PropSlots.usable(room, tried[index], spec, taken) and (index > 0 or slot.is_empty()):
			continue
		var held: Array[Vector3] = firm.duplicate()
		held.append_array(PropSlots.footprints(spec, tried[index]))
		pair = pair_round(flank, tried[index]["position"], held)
		if not pair.is_empty():
			for tree_at: Vector3 in pair:
				var kept := Vector3(tree_at.x, tree_at.z, float(flank["footprint"]))
				taken.append(kept)
				firm.append(kept)
			return tried[index]
	return slot

func beside(which: int) -> Dictionary:
	return NamedTrees.slot_at(pair[which]) if which < pair.size() else {}

func pair_round(spec: Dictionary, guest: Vector3, firm: Array[Vector3]) -> Array[Vector3]:
	var across: Vector3 = guest.cross(Vector3.UP).normalized() if guest.length() > 0.5 else Vector3(1.0, 0.0, 1.0).normalized()
	for reach: float in PAIR_REACH:
		for turn: float in PAIR_TURNS:
			var out: Vector3 = across.rotated(Vector3.UP, turn) * reach
			var both: Array[Vector3] = [guest + out, guest - out]
			if both.all(stands_free.bind(spec, firm)):
				return both
	return []

func stands_free(point: Vector3, spec: Dictionary, firm: Array[Vector3]) -> bool:
	return NamedTrees.stands_clear(RoomArea.dressing_of(room), sides, point, float(spec["footprint"])) \
		and PropSlots.usable(room, NamedTrees.slot_at(point), spec, firm)

func otherwise(spec: Dictionary, firm: Array[Vector3], seeded_with: int, toward: String) -> Dictionary:
	if spec[NamedTrees.STATE] == TreeWords.LYING:
		for share: float in (TreeWords.table()["lying"] as Dictionary)["shares"]:
			var shorter: Dictionary = NamedTrees.shorter(spec, share)
			var lies: Dictionary = searched(shorter, firm, seeded(seeded_with), toward)
			if not lies.is_empty():
				return {"slot": lies, "spec": shorter}
		return {}
	var places: Array[String] = [str(spec["place"])]
	for place: String in [NamedTrees.BESIDE_WALLS, "corner", NamedTrees.ROWS, NamedTrees.FRONT, NamedTrees.MIDDLE]:
		places.append(place)
	for index: int in range(places.size()):
		var tried: Dictionary = spec if index == 0 else NamedTrees.standing_at(spec, places[index])
		var slot: Dictionary = searched(tried, firm, seeded(seeded_with), toward)
		if not slot.is_empty():
			return {"slot": slot, "spec": tried}
	return {}

static func seeded(with: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = with
	return rng

func searched(spec: Dictionary, firm: Array[Vector3], rng: RandomNumberGenerator, toward: String) -> Dictionary:
	var search: Array = [spec["place"], spec["size"], spec["footprint"], spec.get("length", 0.0), toward]
	if failed.has(search):
		return {}
	var slot: Dictionary = PropSlots.find_slot(room, sides, spec, around(firm, spec), rng, -1, toward)
	if slot.is_empty():
		failed[search] = true
	return slot

func moved_from(asked: Dictionary, given: Dictionary, slot: Dictionary, toward: String, flanks: bool) -> String:
	if flanks and (str(given["place"]) != PAIR or not pair.has(slot["position"])):
		return "no two free places beside what stands between the trees"
	if not PropSlots.on_named_side(slot, toward):
		return "no free place on the %s side" % toward
	var place: String = str(asked["place"])
	if place in NamedTrees.PLACES and str(given["place"]) != place and str(given["place"]) != PAIR:
		return "no free place where its words put it (%s), it stands at %s" % [place, given["place"]]
	if float(given.get("length", 0.0)) < float(asked.get("length", 0.0)):
		return "no free place for its whole length, it lies %.1f long and not %.1f" % [given["length"], asked["length"]]
	return ""

func piece_named(piece: Dictionary, slot: Dictionary) -> String:
	if piece.get("any") is Array:
		return PropLooks.any_piece(piece["any"], "%s|%s|0" % [room.id, str(slot["position"])], room.banned_styles)
	return str(piece["piece"])

static func drawn_of(piece: Dictionary, name: String, size: float) -> Dictionary:
	var tall: float = minf(float(piece["height"]), NatureKit.height_of(name, false) * float(TreeWords.table()["true_height"]))
	return {"tall": tall, "drawn": minf(tall / NatureKit.height_of(name), float(piece["widest"]) / NatureKit.width_of(name)) * size}

func standing_height(spec: Dictionary, slot: Dictionary, size: float) -> float:
	var piece: Dictionary = spec["pieces"][0]
	var name: String = piece_named(piece, slot)
	var held: Dictionary = drawn_of(piece, name, size)
	var ordinary: float = float(NamedTrees.size_row(TreeWords.NORMAL)["height"])
	return minf(float(held["tall"]), maxf(headroom(slot["position"], NatureKit.width_of(name) * 0.5 * float(held["drawn"])), ordinary))

func roomier(spec: Dictionary, slot: Dictionary, taken: Array[Vector3], size: float) -> Dictionary:
	if spec[NamedTrees.STATE] == TreeWords.LYING or not str(spec["size"]) in TreeWords.TALL or str(spec["place"]) != "corner" or slot.is_empty():
		return slot
	var wanted: float = float(NamedTrees.size_row(str(spec["size"]))["height"])
	var best: Dictionary = slot
	var most: float = standing_height(spec, slot, size)
	var kept: Array[Vector3] = around(taken, spec)
	for candidate: Dictionary in PropSlots.floor_order("corner", spec, float(spec["footprint"]), sides, room.anchors, seeded(hash(room.id))):
		if most >= wanted:
			break
		var height: float = standing_height(spec, candidate, size)
		if height > most and PropSlots.usable(room, candidate, spec, kept):
			best = candidate.duplicate()
			most = height
	return best

func fitted(spec: Dictionary, slot: Dictionary, size: float, turns: bool) -> Dictionary:
	var result: Dictionary = spec.duplicate(true)
	var piece: Dictionary = result["pieces"][0]
	piece["piece"] = piece_named(piece, slot)
	piece.erase("any")
	if spec[NamedTrees.STATE] == TreeWords.LYING:
		return result
	piece["crown"] = "above" if opens_from_above() else "sight"
	var name: String = str(piece["piece"])
	var held: Dictionary = drawn_of(piece, name, size)
	var tall: float = float(held["tall"])
	var widest: float = float(piece["widest"])
	var drawn: float = float(held["drawn"])
	var ordinary: float = float(NamedTrees.size_row(TreeWords.NORMAL)["height"])
	if tall > ordinary:
		var most: float = maxf(headroom(slot["position"], NatureKit.width_of(name) * 0.5 * drawn), ordinary)
		drawn *= minf(1.0, most / tall)
		tall = minf(tall, most)
	var crown := Vector2(NatureKit.width_of(name), NatureKit.depth_of(name)) * 0.5 * drawn
	var limits: Array[Vector3] = walls_from(slot["position"])
	var best: float = -1.0
	for yaw: float in ([float(slot["yaw"]), 0.0, PI / 2] if turns and not limits.is_empty() else [float(slot["yaw"])]):
		var share: float = share_within(limits, crown, yaw)
		if share > best:
			best = share
			slot["yaw"] = yaw
	piece["height"] = tall * best
	piece["widest"] = widest * best
	return result

static func held_by_tree(map: MapCatalogue, id: String) -> bool:
	if BakedRooms.flag(map, id, "aloft"):
		return true
	var look: Dictionary = BakedRooms.record(map, id, "look")
	if not TypedRead.flag(look, "up_a_tree"):
		return false
	if not BakedRooms.flag(map, id, "bridge"):
		return true
	return only_crossings(look) and TreeWords.found(str(TreeWords.table()["junction"]), str(look.get("note", ""))) == null

static func only_crossings(look: Dictionary) -> bool:
	var added: Array = TypedRead.arr(look, "add")
	return not added.is_empty() and added.all(func(name: Variant) -> bool: return PropNames.kind_of(str(name)) == "bridge_cross")

func headroom(point: Vector3, reach: float) -> float:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(room.id)
	var drawn: Vector3 = RectIndex.shape_back_of(layout, room.id).get_scale().inverse()
	var at: Vector2 = layout.centre_of(room.id) + Vector2(point.x * drawn.x, -point.z * drawn.z) / Grid.SIZE
	var wide: float = reach / Grid.SIZE
	var floor_here: float = layout.ground.stand_height(room.id)
	var storey: int = layout.cell_of(room.id).z
	var least: float = INF
	for x: int in range(roundi(at.x - wide), roundi(at.x + wide) + 1):
		for y: int in range(roundi(at.y - wide), roundi(at.y + wide) + 1):
			for up: int in range(1, STOREYS_OVER + 1):
				for other: Variant in layout.rooms_at(frame, Vector3i(x, y, storey + up)):
					var over: Rect2 = layout.rect_of(str(other))
					if at.distance_to(at.clamp(over.position, over.end)) < wide and not held_by_tree(catalogue, str(other)):
						var gap: float = layout.ground.stand_height(str(other)) - floor_here
						if gap > 0.0:
							least = minf(least, gap - float(TreeWords.table()["under"]))
	return least

static func share_within(limits: Array[Vector3], crown: Vector2, yaw: float) -> float:
	var share: float = 1.0
	var turned := Basis(Vector3.UP, yaw)
	for limit: Vector3 in limits:
		var reach: float = limit.length()
		var toward: Vector3 = limit / reach
		share = minf(share, reach / Vector2(crown.x * toward.dot(turned.x), crown.y * toward.dot(turned.z)).length())
	return clampf(share, float(TreeWords.table()["least"]), 1.0)

func walls_from(point: Vector3) -> Array[Vector3]:
	var limits: Array[Vector3] = []
	var over: float = float(TreeWords.table()["overreach"])
	var drawn: Vector3 = RectIndex.shape_back_of(catalogue.layout, room.id).get_scale().inverse()
	for side: int in range(mini(room.normals.size(), room.open_sides.size())):
		if RoomSides.walled(room, side, room.open_sides[side], room.doors.has(Grid.SIDES[side])):
			var normal: Vector3 = room.normals[side]
			limits.append(normal * ((Grid.SIZE * 0.5 - point.dot(normal)) * absf(normal.dot(drawn)) + over))
	var at := Vector2(point.x, point.z)
	for plot: Rect2 in RoomTown.alley_plots(room):
		var off: Vector2 = at.clamp(plot.position, plot.end) - at
		var gap := Vector3(off.x * drawn.x, 0.0, off.y * drawn.z)
		if gap.length() > 0.01:
			limits.append(gap.normalized() * (gap.length() + over))
	return limits

func stood(holder: Node3D, spec: Dictionary, slot: Dictionary) -> void:
	var circles: Array[Vector3] = []
	if spec.has(TRUNK):
		holder.set_meta(TRUNK, float(spec[TRUNK]) * holder.scale.x)
		circles.append(Vector3(holder.position.x, holder.position.z, float(holder.get_meta(TRUNK))))
		trees.append(Vector3(holder.position.x, holder.position.z, float(spec[TRUNK])))
	else:
		circles = PropSlots.footprints(spec, slot)
	holder.set_meta(FOOT, circles)

static func crown_material(own: ShaderMaterial, kind: String, mesh: Mesh, surface: int) -> Material:
	return Palette.crowned(Palette.canopy(own) if kind == "above" else Palette.foliage(own), mesh, surface)

static func solid_of(shape: GeometryInstance3D, box: AABB) -> AABB:
	var holder := shape.get_parent() as Node3D
	if holder == null or not holder.has_meta(TRUNK):
		return box
	var reach: float = box.size.y * TRUNK_SHARE
	return AABB(Vector3(holder.global_position.x - reach, box.position.y, holder.global_position.z - reach), Vector3(reach * 2.0, box.size.y, reach * 2.0))
