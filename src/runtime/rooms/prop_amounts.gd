class_name PropAmounts
extends RefCounted

## How many pieces a prop of the props layer stands for, by the amount the reading's words give it (an item's `amount` and
## stated count `n`, tools/props_bake.py from the rr-7 amount reread; FEAT.126), on the one amount scale the ground cover uses
## too (FEAT.306 step 2b: PiecePlacer.of_words() and pieces(), the numbers in data/render/piece_kinds.json's `amounts`; no table
## here). "the floor is littered with bones and corpses" is loads of bones and corpses, not one of each; "two troughs" is two.
## - counted (no amount word, or a stated number): exactly n pieces, never capped by the kind's `scatter_max`. A copy of a counted
##   item is no spare: it finds room as the item does (MapProps.build()'s crowded-out search) and, where it finds none, is reported
##   unplaced, a placement error (unplaced()), never left out silently. A stated count (a boat, two lamps) is drawn as far as its
##   room (stood(): PropDetail.keep()), not thinned out with the small clutter.
## - few, many: a few and a scatter, capped by the kind's `scatter_max` (a room of more cells raises the scatter and the cap).
## - littered (the words: littered, covered with, heaps, piles ...; the bake's data/props/amount_words.json): loads, not capped by
##   `scatter_max`, strewn over the whole floor outside the room's clear places and under the trees' crowns (strewn_slot():
##   PiecePlacer.place() over the room), each copy smaller (the littered row's `size`); a kind that does not strew (on a wall, on
##   water, a long thing) stands a many scatter instead.
## The pieces of few, many and littered are spares: a copy that finds no place is left out. The count goes by a hash of the room's
## key and the item, so the same room stands the same pieces every time.

## The key on a spare copy of a scattered or littered item (expand()): the dial's t at which it has thinned out
## (PiecePlacer.thinning(); DialRanks.thin() keeps it on its room, DialFollow draws it).
const DIAL_END: String = "dial_end"
const HASH_STEPS: float = 16777215.0
const HASH_INDEX_BITS: int = 24
const HASH_INDEX_MASK: int = (1 << HASH_INDEX_BITS) - 1

## How a littered copy may stand: kinds placed on these (the floor's), not on a wall, on water or along a length.
const STREWN_PLACES: Array[String] = ["edge", "corner", "quadrant", "middle", "approach"]

## The hash a room's item counts by.
static func seed_of(key: String, item: Dictionary) -> int:
	return ("%s:amount:%s" % [key, item["id"]]).hash()

## The amount of `item` on the shared scale (PiecePlacer.of_words()).
static func of(item: Dictionary) -> Dictionary:
	return PiecePlacer.of_words(str(item.get("amount", "one")), int(item.get("n", 0)))

## Whether a kind of `spec` strews its littered copies over the floor (STREWN_PLACES, no length).
static func strews(spec: Dictionary) -> bool:
	return str(spec.get("place", "edge")) in STREWN_PLACES and not spec.has("length")

## Whether `item` is a spare copy (of a few, many or littered item), which may be left out where it finds no place.
static func spare(item: Dictionary) -> bool:
	return item.has("amount_copy") and not bool(item.get("counted", false))

## The room's items with the copies their amounts ask for (pieces() of the item's amount, of()), each after its item: a copy has
## `amount_copy` (its number from 1), its own `place_key` (so its place is drawn apart, MapProps.slot_seed()) and its own id; a
## counted one `counted`, a littered one of a kind that strews `strewn` (its size against the item's, also in its `scale`). A seeded accent, an item a hand placed (`at`) and a kind
## set out by its words (`arranged`: columns, which MapProps.arrange() counts) get no copies.
static func expand(items: Array[Dictionary], key: String, cells: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Dictionary in items:
		result.append(item)
		if item["origin"] == "seeded" or item.has("at"):
			continue
		var spec: Dictionary = PropNames.kinds().get(PropNames.kind_of(str(item["prop"])), {})
		if spec.has("arranged") and (spec["arranged"] is Dictionary or bool(spec["arranged"])):
			continue
		var how: Dictionary = of(item)
		var strewn: bool = how["class"] == PiecePlacer.LITTERED and strews(spec)
		if how["class"] == PiecePlacer.LITTERED and not strewn:
			how = PiecePlacer.amount(PiecePlacer.MANY)
		var pieces: int = PiecePlacer.pieces(how, int(spec.get("scatter_max", 1)), cells, seed_of(key, item))
		# on the dial: a scattered or littered item's spares thin out as the camera draws back (PiecePlacer.thinning(), FIX.754)
		var ends: PackedFloat32Array = PiecePlacer.thinning(how, pieces)
		for copy: int in range(1, pieces):
			var twin: Dictionary = item.duplicate()
			twin["amount_copy"] = copy
			if ends[copy] < INF:
				twin[DIAL_END] = ends[copy]
			twin["id"] = "%s~%d" % [item["id"], copy]
			twin["place_key"] = "%s~%d" % [item.get("place_key", item["id"]), copy]
			if how["class"] == PiecePlacer.COUNTED:
				twin["counted"] = true
			if strewn:
				var span: Array = PiecePlacer.amount_row(PiecePlacer.LITTERED).get("size", [1.0, 1.0])
				twin["strewn"] = lerpf(float(span[0]), float(span[1]), PiecePlacer.h(Vector2(copy, 0.0), seed_of(key, item)))
				twin["scale"] = float(item.get("scale", 1.0)) * float(twin["strewn"])
			result.append(twin)
	return result

## A free place for a littered copy (`strewn`) of a kind of `spec` in `room`: the next of its item's darts over the whole floor that
## the room's clear places (its active area and ways, PiecePlacer.Clear) and what stands already (`taken`, PropSlots.usable(); of a
## crown wider than PropSlots.CROWN only its trunk, TerrainDressing.TRUNK_SHARE: litter lies under the crowns) leave free for the copy's footprint at its size
## (`spec` is the copy's, scaled by MapProps.build()); {} when they are spent. The darts are laid once per item (`memo`, the room's build) by PiecePlacer.place() at the
## littered amount, `spread` times the kind's footprint apart before its `near`, taken in the order of their hash so they fall all
## over the room.
static func strewn_slot(room: MapRoomView, spec: Dictionary, taken: Array[Vector3], item: Dictionary, key: String, memo: Dictionary) -> Dictionary:
	var base: String = str(item["id"]).get_slice("~", 0)
	var memo_key: String = "strewn:" + base
	if not memo.has(memo_key):
		var foot: float = float(spec.get("footprint", 0.5))
		var half: float = Grid.SIZE / 2 - foot
		var seed: int = seed_of(key, {"id": base})
		var row: Dictionary = {"step": 2.0 * foot * float(PiecePlacer.amount_row(PiecePlacer.LITTERED).get("spread", 1.2)), "height": [1.0, 1.0]}
		var poses: Array = PiecePlacer.place(PiecePlacer.area_of(Rect2(-half, -half, half * 2.0, half * 2.0)),
			[PiecePlacer.clear_of(RoomArea.dressing_of(room), Vector2.ZERO)], row, PiecePlacer.amount(PiecePlacer.LITTERED), seed)
		memo[memo_key] = [hash_order(poses, seed + 9), 0]
	var held: Array = memo[memo_key]
	var poses: Array = held[0]
	var under: Array[Vector3] = []
	for circle: Vector3 in taken:
		under.append(Vector3(circle.x, circle.y, circle.z * TerrainDressing.TRUNK_SHARE) if circle.z > PropSlots.CROWN else circle)
	while int(held[1]) < poses.size():
		var pose: Array = poses[int(held[1])]
		held[1] = int(held[1]) + 1
		var p: Vector2 = pose[0]
		var slot: Dictionary = {"position": Vector3(p.x, 0.0, p.y), "yaw": float(pose[1]), "side": -1}
		if PropSlots.usable(room, slot, spec, under):
			return slot
	return {}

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

## Room for `item` where its kind's own places (PropSlots.find_slot() over `firm`, what stands but the terrain's scatter) have none:
## a counted item whose words state its count, or a counted copy, then stands anywhere on the floor outside the clear places
## (strewn_slot()): its number is exact (FEAT.306 step 2b), never cut by a full wall. {} where the floor is full too.
static func room_for(room: MapRoomView, sides: Array[Dictionary], spec: Dictionary, firm: Array[Vector3], rng: RandomNumberGenerator,
		side: int, toward: String, item: Dictionary, key: String, memo: Dictionary) -> Dictionary:
	var slot: Dictionary = PropSlots.find_slot(room, sides, spec, firm, rng, side, toward)
	if slot.is_empty() and (item.has("counted") or bool(of(item)["stated"])) and str(spec.get("place", "edge")) != "water":
		slot = strewn_slot(room, spec, firm, item, key, memo)
		# A strewn copy of a kind that hangs (shackles, a lamp) hangs at the wall nearest its spot, never in the air over the floor (the
		# posts of 108617 and 109559: chains hung from nothing). The next spot where that wall is a way's gap or taken; {} when none is left.
		while PropSlots.hangs(spec) and not slot.is_empty():
			var walled: Dictionary = on_nearest_wall(room, slot)
			if not walled.is_empty() and PropSlots.clear_of_opening(room, sides, walled, float(spec.get("footprint", 0.5))) \
					and PropSlots.usable(room, walled, spec, firm):
				return walled
			slot = strewn_slot(room, spec, firm, item, key, memo)
	return slot

## `slot` carried to the side of the room nearest it, facing in: at the wall props' line of a built room (PropSlots.WALL_INSET; a cave's
## ROUGH_INSET), on the rock of a cave shell's room (PropSlots.wall_slot()); {} where the shell's rock fills that wall's line.
static func on_nearest_wall(room: MapRoomView, slot: Dictionary) -> Dictionary:
	var at: Vector3 = slot["position"]
	var side: int = 0
	for i: int in range(room.normals.size()):
		side = i if at.dot(room.normals[i]) > at.dot(room.normals[side]) else side
	var normal: Vector3 = room.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var inset: float = PropSlots.ROUGH_INSET if room.cave else PropSlots.WALL_INSET
	return PropSlots.wall_slot(room, normal, at.dot(tangent), inset, {"side": side})   # {} where a shell's rock fills that wall's line

## An item that found no place (`why`): named among the room's `unplaced` unless a spare copy, its fate kept. A counted copy that
## finds none is a placement error (FEAT.306 step 2b: a counted number is exact), said so in its fate.
static func unplaced(item: Dictionary, name: String, names: Array[String], fates: Dictionary, why: String) -> void:
	if not spare(item):
		names.append(name)
	if not fates.has(str(item["id"])):
		fates[str(item["id"])] = ("a counted piece found no place (a placement error): " if item.has("counted") else "") + why

## A prop as it stood ([holder, item], MapProps.build()): a small one whose words state its count (a boat, two skulls; of()'s
## `stated`) is drawn as far as its room (PropDetail.keep()), never thinned out with the small clutter. The small pieces of a
## larger prop (the books on a shelf) are its details and still thin out.
static func stood(holder: Node3D, item: Dictionary) -> Array:
	if bool(of(item)["stated"]) and PropDetail.small_prop(MapProps.extent_of(holder)):
		PropDetail.keep(holder)
	return [holder, item]

## How many cells room `id` is drawn over (its layout's dims), at least one.
static func cells_of(room: MapRoomView, catalogue: MapCatalogue) -> float:
	var dims: Vector2 = catalogue.layout.dims_of(room.id) if catalogue.layout != null else Vector2.ONE
	return maxf(dims.x * dims.y, 1.0)

## For a kind set out by its words (MapProps.arrange(), `arranged`: columns) with no count: as many as the first amount
## of its items gives ("rows of columns": many; littered as many), capped by the kind's `scatter_max` or else its set's `most`;
## 0 for counted. A set along the walls (`set_of`: shelves, benches, torches) already stands as many as its walls take, up to its
## `most`: an amount only raises that, never lowers it (a few shelves capped at three stood fewer than the walls' set), so it
## counts there only above the set's `most`.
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
