class_name WayMouth
extends RefCounted
const LapSpy_way_mouth = preload("res://tools/lap_spy.gd")

# What the end of a way up or down looks like (fact `way.mouth`, docs/contracts/facts.json; FIX.795's look step, B2 step 1). The user,
# 2026-12-02: "All exits up and down were like that. And the bad things are - square form, unnatural. No connection between up and down.
# Cave probably needs just a dark opening, with some ornament, stones, rope hanging or ladder visibly going down and arrow down pointing
# towards it."
#
# The ONE drawer of a way's end, from its record (WayShape.hole(), WayShape.mouth(), the material, the kind) and the room's finish:
#   - natural (a cave, natural ground): an irregular dark opening round the floor's cut (ring(): the land's value noise (ValueHash.noise(),
#     bake/shared/noise.py's in the bake), wandering its edge as the shell's openings wander), darker toward the middle (OpeningDark.shaft()), with no
#     straight edge; a broken ring of 5-9 stones of mixed size on its rim, open toward the side one walks in from;
#   - rough (rock cut by hand, the Blue Mountains: the user, "likely hewn, very straight lines") and finished (built): the straight well
#     with its kerb (Mesher.lining(), stair_edge(), frame());
#   - the thing one goes down by stands over the rim: a ladder's top, a rope from a spike (a natural hole or climb: a knotted rope,
#     the kind stays "climb"); a way up the same piece coming down out of the roof, never a block;
#   - an arrow on the floor at the record's arrow point (WayShape.mouth()), pointing at the opening.
# A way down's mouth on the land (GroundWayBuilder.mouth()) and a covered way's opening drawn on the land (WayBuilder.throat()) take
# their outline and stones here too.

## The room's finish, as its walls have it (MasonryRule's masonry and `hewn`, MapOverlay.resolve()): natural rock or ground, rock cut
## by hand, built stone.
const NATURAL: String = WayShape.FINISH_NATURAL
const ROUGH: String = WayShape.FINISH_ROUGH
const FINISHED: String = WayShape.FINISHED

const PLANK_LIDS: Array[String] = ["trapdoor", "hatch"]
const FINISH: String = "way_finish"
const SEED: String = "mouth_seed"
const TOPS: String = "mouth_tops"
const SKIRT_TOPS: String = "mouth_skirt_tops"
const OPEN_AIR: String = "open_air"
const INTO_TREE: String = "into_tree"
const BARE_SKY: String = "bare_sky"
const TREE_MODEL: String = "tree_model"
const TREE_PLATFORM: String = "tree_platform"
const TREE_MARKS: Array[String] = ["aloft", "one_tree"]
const DECK: String = "way_deck"
const COLUMN_COLLAR: float = 0.35
const SEEDS: int = 8
const SKIRT_OVER: float = 0.12
const SKIRT_DROP: float = 0.04

## The ring: its edge stands CLEAR to CLEAR + BAND out from the floor's cut, by the value noise (ValueHash.noise()) the cave shell
## wobbles its openings with in the bake (bake/shared/noise.py, bake/cave_shell/ways.py opening_field()): a coarse wander of grain GRAIN and a fine one of FINE_GRAIN, FINE_SHARE of
## it. Never nearer the cut than CLEAR (the lip covers every straight edge of the cut), never further than the record's opening and a
## little (the ring of a way by the room's side stays in the room), and never along a line (no straight lines in nature).
const CLEAR: float = 0.12
const BAND: float = 0.3
const GRAIN: float = 0.6
const FINE_GRAIN: float = 0.18
const FINE_SHARE: float = 0.6
## Points round a ring.
const RING: int = 64
## The ring's point straight behind the opening (+z, a quarter round from +x).
const BEHIND: int = 16
## How far over the floor the lip lies at its outer edge and at the cut.
const LIP_OUT: float = 0.02
const LIP_IN: float = 0.01
## The shaft's shade at the cut (OpeningDark.shaft()'s UV.y): the lip darkens from the floor's stone to this, the walls on to the dark.
const LIP_DEPTH: float = 0.08

static func reach() -> float:
	LapSpy_way_mouth.lap("way_mouth:64")
	return CLEAR + BAND - WayShape.opening_margin() + 0.35

## Stones on the rim: how many, and the gap toward the side one walks in from (radians either side of it).
const STONES_LEAST: int = 5
const STONES_MOST: int = 9
const GAP: float = 0.62

## What a way's well is lined with (the Mesher's stuff): the room's rock in a cave, earth under open ground, dressed stone where built.
static func lining(view: MapRoomView) -> String:
	LapSpy_way_mouth.lap("way_mouth:73")
	match WayShape.finish(view.hewn, view.masonry, view.in_rock(), view.natural_rock()):
		NATURAL:
			LapSpy_way_mouth.lap("way_mouth:75")
			return "rock" if view.in_rock() else "earth"
		ROUGH:
			LapSpy_way_mouth.lap("way_mouth:77")
			return "rock" if view.masonry == "natural" else "stone"
	LapSpy_way_mouth.lap("way_mouth:78")
	return "stone"

## The finish the anchor carries (RoomWaysBuilder.build()); a made-up way with none is built as finished.
static func finish_of(anchor: Dictionary) -> String:
	LapSpy_way_mouth.lap("way_mouth:82")
	return str(anchor.get(FINISH, FINISHED))

## Whether the opening is round (the ring and its stones): in natural rooms, and wherever the cave shell cut it (its ring is round).
static func round_opening(anchor: Dictionary) -> bool:
	LapSpy_way_mouth.lap("way_mouth:86")
	return finish_of(anchor) == NATURAL

static func lays_piece(kind: String, anchor: Dictionary, hewn: bool) -> bool:
	LapSpy_way_mouth.lap("way_mouth:89")
	return not (WayShape.shell_cut(anchor) and kind == "slope" and not hewn)

static func stand_in_lid(anchor: Dictionary) -> bool:
	LapSpy_way_mouth.lap("way_mouth:92")
	return not WayShape.shell_cut(anchor)

static func stamped(view: MapRoomView, direction: String, anchor: Dictionary) -> Dictionary:
	LapSpy_way_mouth.lap("way_mouth:95")
	var out: Dictionary = anchor.duplicate()
	LapSpy_way_mouth.lap("way_mouth:96")
	out[FINISH] = opening_finish(WayShape.finish(view.hewn, view.masonry, view.in_rock(), view.natural_rock()), direction, anchor, planked(view, anchor))
	LapSpy_way_mouth.lap("way_mouth:97")
	out[SEED] = seed_of(view.id, direction)
	LapSpy_way_mouth.lap("way_mouth:98")
	out[OPEN_AIR] = (view.sky == BakedRooms.OPEN and free_standing(anchor)) or view.built_facts.open_air.get(direction, false)
	LapSpy_way_mouth.lap("way_mouth:99")
	out.merge(view.built_facts.way_trees.get(direction, {INTO_TREE: false, TREE_MODEL: "", TREE_PLATFORM: 0.0}), true)
	LapSpy_way_mouth.lap("way_mouth:100")
	out[DECK] = view.aloft
	LapSpy_way_mouth.lap("way_mouth:101")
	return out

static func opening_finish(finish: String, direction: String, anchor: Dictionary, planks: bool) -> String:
	LapSpy_way_mouth.lap("way_mouth:104")
	var winds: bool = WayShape.round_hole(anchor) and not WayShape.shell_cut(anchor)
	LapSpy_way_mouth.lap("way_mouth:105")
	return FINISHED if finish == NATURAL and direction == "down" and (planks or winds) else finish

static func planked(view: MapRoomView, anchor: Dictionary) -> bool:
	LapSpy_way_mouth.lap("way_mouth:108")
	if not bool(anchor.get("way_door", false)) or WayShape.shell_cut(anchor):
		LapSpy_way_mouth.lap("way_mouth:109")
		return false
	LapSpy_way_mouth.lap("way_mouth:110")
	var lid: Dictionary = WayLid.lid_of(view, "down")
	LapSpy_way_mouth.lap("way_mouth:111")
	return str(lid.get("leaf", "")) in PLANK_LIDS and str(lid.get("found_leaf", "")).is_empty()

static func free_standing(anchor: Dictionary) -> bool:
	LapSpy_way_mouth.lap("way_mouth:114")
	if str(anchor.get("branch", "")) == "free":
		LapSpy_way_mouth.lap("way_mouth:115")
		return true
	LapSpy_way_mouth.lap("way_mouth:116")
	var support: Variant = anchor.get("support", {})
	LapSpy_way_mouth.lap("way_mouth:117")
	return support is Dictionary and str((support as Dictionary).get("kind", "")) == "none"

static func open_air(catalogue: MapCatalogue, id: String, direction: String, anchor: Dictionary = {}) -> bool:
	LapSpy_way_mouth.lap("way_mouth:120")
	if catalogue == null or BakedRooms.look_sky(catalogue, id) != BakedRooms.OPEN:
		LapSpy_way_mouth.lap("way_mouth:121")
		return false
	LapSpy_way_mouth.lap("way_mouth:122")
	if free_standing(anchor):
		LapSpy_way_mouth.lap("way_mouth:123")
		return true
	LapSpy_way_mouth.lap("way_mouth:124")
	var far: String = KnownWays.far_end(catalogue, id, direction, DiscoveryPolicy.of(catalogue))
	LapSpy_way_mouth.lap("way_mouth:125")
	if far.is_empty():
		LapSpy_way_mouth.lap("way_mouth:126")
		return true
	LapSpy_way_mouth.lap("way_mouth:127")
	if BakedRooms.look_sky(catalogue, far) != BakedRooms.OPEN:
		LapSpy_way_mouth.lap("way_mouth:128")
		return false
	LapSpy_way_mouth.lap("way_mouth:129")
	return not marked_any(catalogue, far, WayShape.overhead_marks())

static func bare_sky(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_way_mouth.lap("way_mouth:132")
	if catalogue == null or BakedRooms.look_sky(catalogue, id) != BakedRooms.OPEN:
		LapSpy_way_mouth.lap("way_mouth:133")
		return false
	LapSpy_way_mouth.lap("way_mouth:134")
	var far: String = KnownWays.far_end(catalogue, id, direction, DiscoveryPolicy.of(catalogue))
	LapSpy_way_mouth.lap("way_mouth:135")
	var standing: Array[String] = WayShape.standing_over_marks()
	LapSpy_way_mouth.lap("way_mouth:136")
	return not marked_any(catalogue, id, standing) and (far.is_empty() or not marked_any(catalogue, far, standing))

static func marked_any(catalogue: MapCatalogue, id: String, keys: Array[String]) -> bool:
	LapSpy_way_mouth.lap("way_mouth:139")
	for key: String in keys:
		LapSpy_way_mouth.lap("way_mouth:140")
		var mark: Variant = BakedRooms.value(catalogue, id, key)
		LapSpy_way_mouth.lap("way_mouth:141")
		if TypedRead.flag_of(mark) or (typeof(mark) == TYPE_STRING and not TypedRead.text_of(mark).is_empty()):
			LapSpy_way_mouth.lap("way_mouth:142")
			return true
	LapSpy_way_mouth.lap("way_mouth:143")
	return false

static func into_tree_of(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_way_mouth.lap("way_mouth:146")
	if catalogue == null or direction != "up":
		LapSpy_way_mouth.lap("way_mouth:147")
		return false
	LapSpy_way_mouth.lap("way_mouth:148")
	var far: String = KnownWays.far_end(catalogue, id, direction, DiscoveryPolicy.of(catalogue))
	LapSpy_way_mouth.lap("way_mouth:149")
	if far.is_empty():
		LapSpy_way_mouth.lap("way_mouth:150")
		return false
	LapSpy_way_mouth.lap("way_mouth:151")
	for key: String in TREE_MARKS:
		LapSpy_way_mouth.lap("way_mouth:152")
		if BakedRooms.flag(catalogue, far, key):
			LapSpy_way_mouth.lap("way_mouth:153")
			return true
	LapSpy_way_mouth.lap("way_mouth:154")
	return named_up_a_tree(RoomWords.name_of(catalogue, far))

static func tree_of(catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	LapSpy_way_mouth.lap("way_mouth:157")
	var into: bool = into_tree_of(catalogue, id, direction)
	LapSpy_way_mouth.lap("way_mouth:158")
	var far: String = KnownWays.far_end(catalogue, id, direction, DiscoveryPolicy.of(catalogue)) if into else ""
	LapSpy_way_mouth.lap("way_mouth:159")
	return {INTO_TREE: into, TREE_MODEL: BakedRooms.word(catalogue, far, TREE_MODEL) if into else "",
		TREE_PLATFORM: BakedRooms.number(catalogue, far, TREE_PLATFORM) if into else 0.0}

static func tree_model_of(anchor: Dictionary) -> String:
	LapSpy_way_mouth.lap("way_mouth:163")
	return str(anchor.get(TREE_MODEL, "")) if into_tree(anchor) else ""

static func named_up_a_tree(name: String) -> bool:
	LapSpy_way_mouth.lap("way_mouth:166")
	var said: String = name.to_lower()
	LapSpy_way_mouth.lap("way_mouth:167")
	return WordLists.rx("tree_trunk.ONE_TREE").search(said) != null and WordLists.rx("room_facts.ALOFT_NAME").search(said) != null \
		and WordLists.rx("room_facts.NOT_UP_A_TREE").search(said) == null and WordLists.rx("room_facts.LAND_RISE_NAME").search(said) == null

static func into_tree(anchor: Dictionary) -> bool:
	LapSpy_way_mouth.lap("way_mouth:171")
	return bool(anchor.get(INTO_TREE, false))

static func open_air_climb(kind: String, direction: String, anchor: Dictionary) -> bool:
	LapSpy_way_mouth.lap("way_mouth:174")
	return direction == "up" and bool(anchor.get(OPEN_AIR, false)) and kind in WayShape.open_air_faced() \
		and str(anchor.get("way_model", "")).is_empty()

static func rock_faced(kind: String, direction: String, anchor: Dictionary) -> bool:
	LapSpy_way_mouth.lap("way_mouth:178")
	return open_air_climb(kind, direction, anchor) and not into_tree(anchor)

static func tree_faced(kind: String, direction: String, anchor: Dictionary) -> bool:
	LapSpy_way_mouth.lap("way_mouth:181")
	return open_air_climb(kind, direction, anchor) and into_tree(anchor)

static func rim_tree(kind: String, anchor: Dictionary) -> bool:
	LapSpy_way_mouth.lap("way_mouth:184")
	return kind == "tree" or (into_tree(anchor) and kind in WayShape.open_air_faced())

static func rim_rock(kind: String, anchor: Dictionary) -> bool:
	LapSpy_way_mouth.lap("way_mouth:187")
	return not rim_tree(kind, anchor) and (kind == "climb" or rock_faced(kind, "up", anchor))

static func face_material(material: String) -> String:
	LapSpy_way_mouth.lap("way_mouth:190")
	return material if material in ["stone", "rock", "wood", "iron"] else "rock"

static func cover(anchor: Dictionary, direction: String) -> Dictionary:
	LapSpy_way_mouth.lap("way_mouth:193")
	var place: Dictionary = WayShape.hatch(anchor, direction)
	LapSpy_way_mouth.lap("way_mouth:194")
	if place.is_empty() or direction != "down" or anchor.has("ground_way") or WayShape.shell_cut(anchor) or not round_opening(anchor):
		LapSpy_way_mouth.lap("way_mouth:195")
		return place
	LapSpy_way_mouth.lap("way_mouth:196")
	var size: Vector2 = place["size"]
	LapSpy_way_mouth.lap("way_mouth:197")
	var centre: Vector3 = place["center"]
	LapSpy_way_mouth.lap("way_mouth:198")
	var box := Rect2(Vector2(centre.x, centre.z) - size / 2.0, size)
	LapSpy_way_mouth.lap("way_mouth:199")
	for p: Vector2 in ring(WayShape.hole(anchor), int(anchor.get(SEED, 0))):
		LapSpy_way_mouth.lap("way_mouth:200")
		box = box.expand(p)
	LapSpy_way_mouth.lap("way_mouth:201")
	var covered: Dictionary = place.duplicate()
	LapSpy_way_mouth.lap("way_mouth:202")
	covered["center"] = Vector3(box.get_center().x, centre.y, box.get_center().y)
	LapSpy_way_mouth.lap("way_mouth:203")
	covered["size"] = box.size
	LapSpy_way_mouth.lap("way_mouth:204")
	return covered

## The ring variant of room `id`'s way `direction`.
static func seed_of(id: String, direction: String) -> int:
	LapSpy_way_mouth.lap("way_mouth:208")
	return absi(hash(id + ":" + direction)) % SEEDS

# --- The ring ---------------------------------------------------------------------------------------------------------------

## Units from the ring at `p`, negative inside: how far `p` is from the cut, less CLEAR and the noise's share of BAND there. `variant`
## shifts the noise, so that ways differ.
static func field(p: Vector2, cut: Rect2, variant: int) -> float:
	LapSpy_way_mouth.lap("way_mouth:215")
	var c: Vector2 = cut.get_center()
	LapSpy_way_mouth.lap("way_mouth:216")
	var q := Vector2(absf(p.x - c.x) - cut.size.x / 2.0, absf(p.y - c.y) - cut.size.y / 2.0)
	LapSpy_way_mouth.lap("way_mouth:217")
	var d: float = Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)
	LapSpy_way_mouth.lap("way_mouth:218")
	var shift := Vector2(variant * 7.31, variant * 3.17)
	LapSpy_way_mouth.lap("way_mouth:219")
	var wander: float = (1.0 - FINE_SHARE) * ValueHash.noise(Vector2((p.x + shift.x) / GRAIN + 3.1, (p.y + shift.y) / GRAIN + 8.3)) \
		+ FINE_SHARE * ValueHash.noise(Vector2((p.x + shift.x) / FINE_GRAIN + 17.7, (p.y + shift.y) / FINE_GRAIN + 5.9))
	LapSpy_way_mouth.lap("way_mouth:221")
	return d - CLEAR - BAND * wander

## The outline of the opening round the floor's cut `cut` (x, z in the way's frame), RING points counter-clockwise from +x, where
## field() crosses 0 along each ray from the cut's middle.
static func ring(cut: Rect2, variant: int) -> PackedVector2Array:
	LapSpy_way_mouth.lap("way_mouth:226")
	var c: Vector2 = cut.get_center()
	LapSpy_way_mouth.lap("way_mouth:227")
	var out := PackedVector2Array()
	LapSpy_way_mouth.lap("way_mouth:228")
	for k: int in range(RING):
		LapSpy_way_mouth.lap("way_mouth:229")
		var angle: float = TAU * k / RING
		LapSpy_way_mouth.lap("way_mouth:230")
		var dir := Vector2(cos(angle), sin(angle))
		LapSpy_way_mouth.lap("way_mouth:231")
		var lo: float = 0.0
		LapSpy_way_mouth.lap("way_mouth:232")
		var hi: float = maxf(cut.size.x, cut.size.y) + 2.0
		LapSpy_way_mouth.lap("way_mouth:233")
		for _i: int in range(24):
			LapSpy_way_mouth.lap("way_mouth:234")
			var mid: float = (lo + hi) / 2.0
			LapSpy_way_mouth.lap("way_mouth:235")
			if field(c + dir * mid, cut, variant) < 0.0:
				LapSpy_way_mouth.lap("way_mouth:236")
				lo = mid
			else:
				LapSpy_way_mouth.lap("way_mouth:238")
				hi = mid
		LapSpy_way_mouth.lap("way_mouth:239")
		out.append(c + dir * lo)
	LapSpy_way_mouth.lap("way_mouth:240")
	return out

## How far from `cut`'s middle its edge lies along `dir`.
static func to_edge(cut: Rect2, dir: Vector2) -> float:
	LapSpy_way_mouth.lap("way_mouth:244")
	var hx: float = cut.size.x / 2.0
	LapSpy_way_mouth.lap("way_mouth:245")
	var hy: float = cut.size.y / 2.0
	LapSpy_way_mouth.lap("way_mouth:246")
	var tx: float = hx / absf(dir.x) if absf(dir.x) > 0.0001 else INF
	LapSpy_way_mouth.lap("way_mouth:247")
	var ty: float = hy / absf(dir.y) if absf(dir.y) > 0.0001 else INF
	LapSpy_way_mouth.lap("way_mouth:248")
	return minf(tx, ty)

static func skirt_ring(cut: Rect2, outline: PackedVector2Array) -> PackedVector2Array:
	LapSpy_way_mouth.lap("way_mouth:251")
	var c: Vector2 = cut.get_center()
	LapSpy_way_mouth.lap("way_mouth:252")
	var outer: Rect2 = cut.grow(WayShape.opening_margin() + SKIRT_OVER)
	LapSpy_way_mouth.lap("way_mouth:253")
	var out := PackedVector2Array()
	LapSpy_way_mouth.lap("way_mouth:254")
	for p: Vector2 in outline:
		LapSpy_way_mouth.lap("way_mouth:255")
		var dir: Vector2 = (p - c).normalized()
		LapSpy_way_mouth.lap("way_mouth:256")
		var dist: float = maxf(p.distance_to(c), to_edge(outer, dir))
		LapSpy_way_mouth.lap("way_mouth:257")
		out.append(c + dir * dist)
	LapSpy_way_mouth.lap("way_mouth:258")
	return out

static func circle_ring(cut: Rect2) -> PackedVector2Array:
	LapSpy_way_mouth.lap("way_mouth:261")
	var c: Vector2 = cut.get_center()
	LapSpy_way_mouth.lap("way_mouth:262")
	var rx: float = cut.size.x * 0.5
	LapSpy_way_mouth.lap("way_mouth:263")
	var rz: float = cut.size.y * 0.5
	LapSpy_way_mouth.lap("way_mouth:264")
	var out := PackedVector2Array()
	LapSpy_way_mouth.lap("way_mouth:265")
	for k: int in range(GroundProducer.ROUND_SIDES):
		LapSpy_way_mouth.lap("way_mouth:266")
		var angle: float = TAU * float(k) / float(GroundProducer.ROUND_SIDES)
		LapSpy_way_mouth.lap("way_mouth:267")
		out.append(Vector2(c.x + cos(angle) * rx, c.y + sin(angle) * rz))
	LapSpy_way_mouth.lap("way_mouth:268")
	return out

static func on_ground(anchor: Dictionary, direction: String, ground: Callable, floor_y: float) -> void:
	LapSpy_way_mouth.lap("way_mouth:271")
	var over: Callable = func(local: Vector2) -> float:
		LapSpy_way_mouth.lap("way_mouth:272")
		var at: Vector3 = WayShape.in_room(direction, anchor, Vector3(local.x, 0.0, local.y))
		LapSpy_way_mouth.lap("way_mouth:273")
		var y: float = float(ground.call(Vector2(at.x, at.z)))
		LapSpy_way_mouth.lap("way_mouth:274")
		return 0.0 if is_nan(y) else maxf(snappedf(y - floor_y, 0.05), 0.0)
	LapSpy_way_mouth.lap("way_mouth:275")
	if direction == "down" and (round_opening(anchor) or WayShape.round_hole(anchor)):
		LapSpy_way_mouth.lap("way_mouth:276")
		var cut: Rect2 = WayShape.hole(anchor)
		LapSpy_way_mouth.lap("way_mouth:277")
		var outline: PackedVector2Array = ring(cut, int(anchor.get(SEED, 0))) if round_opening(anchor) else circle_ring(cut)
		LapSpy_way_mouth.lap("way_mouth:278")
		var tops := PackedFloat32Array()
		LapSpy_way_mouth.lap("way_mouth:279")
		for p: Vector2 in outline:
			LapSpy_way_mouth.lap("way_mouth:280")
			tops.append(over.call(p))
		LapSpy_way_mouth.lap("way_mouth:281")
		anchor[TOPS] = tops
		LapSpy_way_mouth.lap("way_mouth:282")
		var skirt_tops := PackedFloat32Array()
		LapSpy_way_mouth.lap("way_mouth:283")
		for p: Vector2 in skirt_ring(cut, outline):
			LapSpy_way_mouth.lap("way_mouth:284")
			skirt_tops.append(over.call(p))
		LapSpy_way_mouth.lap("way_mouth:285")
		anchor[SKIRT_TOPS] = skirt_tops

static func opening(m: RoomWaysBuilder.Mesher, kind: String, material: String, lining_stuff: String, anchor: Dictionary, floored: bool) -> void:
	LapSpy_way_mouth.lap("way_mouth:288")
	if WayShape.shell_cut(anchor):
		LapSpy_way_mouth.lap("way_mouth:289")
		return
	LapSpy_way_mouth.lap("way_mouth:290")
	var cut: Rect2 = WayShape.hole(anchor)
	LapSpy_way_mouth.lap("way_mouth:291")
	if not cut.has_area():
		LapSpy_way_mouth.lap("way_mouth:292")
		return
	LapSpy_way_mouth.lap("way_mouth:293")
	var arrow_down: bool = WayShape.arrow_only(anchor)
	LapSpy_way_mouth.lap("way_mouth:294")
	if arrow_down and bool(anchor.get(DECK, false)):
		LapSpy_way_mouth.lap("way_mouth:295")
		m.frame(cut, 0.13, "wood")
		LapSpy_way_mouth.lap("way_mouth:296")
		m.edges += 1
		LapSpy_way_mouth.lap("way_mouth:297")
		return
	LapSpy_way_mouth.lap("way_mouth:298")
	var open_through: bool = arrow_down and anchor.has("column")
	LapSpy_way_mouth.lap("way_mouth:299")
	if not round_opening(anchor):
		LapSpy_way_mouth.lap("way_mouth:300")
		if WayShape.round_hole(anchor):
			LapSpy_way_mouth.lap("way_mouth:301")
			var circle: PackedVector2Array = circle_ring(cut)
			LapSpy_way_mouth.lap("way_mouth:302")
			var circle_tops: PackedFloat32Array = anchor.get(TOPS, PackedFloat32Array())
			LapSpy_way_mouth.lap("way_mouth:303")
			var circle_skirt_tops: PackedFloat32Array = anchor.get(SKIRT_TOPS, PackedFloat32Array())
			LapSpy_way_mouth.lap("way_mouth:304")
			var circle_skirt: PackedVector2Array = skirt_ring(cut, circle) if circle_skirt_tops.size() == circle.size() else PackedVector2Array()
			LapSpy_way_mouth.lap("way_mouth:305")
			m.round_lining(cut, circle, lining_stuff, circle_tops, floored, circle_skirt, circle_skirt_tops, open_through)
			LapSpy_way_mouth.lap("way_mouth:306")
			m.round_kerb(cut, circle, material, circle_tops)
			LapSpy_way_mouth.lap("way_mouth:307")
			return
		LapSpy_way_mouth.lap("way_mouth:308")
		m.lining(cut, lining_stuff, kind == "hole", anchor.get("lining_tops", PackedFloat32Array()), floored,
			anchor.get("lining_skirt_tops", PackedFloat32Array()), open_through)
		LapSpy_way_mouth.lap("way_mouth:310")
		kerb(m, kind, material, cut, bool(anchor.get(KitStair.BROKEN, false)))
		LapSpy_way_mouth.lap("way_mouth:311")
		return
	LapSpy_way_mouth.lap("way_mouth:312")
	var outline: PackedVector2Array = ring(cut, int(anchor.get(SEED, 0)))
	LapSpy_way_mouth.lap("way_mouth:313")
	var tops: PackedFloat32Array = anchor.get(TOPS, PackedFloat32Array())
	LapSpy_way_mouth.lap("way_mouth:314")
	if tops.size() != outline.size():
		LapSpy_way_mouth.lap("way_mouth:315")
		tops = PackedFloat32Array()
		LapSpy_way_mouth.lap("way_mouth:316")
		tops.resize(outline.size())
	LapSpy_way_mouth.lap("way_mouth:317")
	var skirt_tops: PackedFloat32Array = anchor.get(SKIRT_TOPS, PackedFloat32Array())
	LapSpy_way_mouth.lap("way_mouth:318")
	var skirt: PackedVector2Array = skirt_ring(cut, outline) if skirt_tops.size() == outline.size() else PackedVector2Array()
	LapSpy_way_mouth.lap("way_mouth:319")
	well(m, cut, outline, tops, lining_stuff, floored, skirt, skirt_tops, open_through)
	LapSpy_way_mouth.lap("way_mouth:320")
	for corners: Array[Vector3] in stones(outline, tops, cut.get_center(), int(anchor.get(SEED, 0))):
		LapSpy_way_mouth.lap("way_mouth:321")
		m.hexa(corners, "rock")
	LapSpy_way_mouth.lap("way_mouth:322")
	m.edges += 1

## The kerb of a straight opening (rough and finished rooms): a flight's kerb and rail, a hole cut as steps, a trapdoor's and a
## tree's frame.
static func kerb(m: RoomWaysBuilder.Mesher, kind: String, material: String, cut: Rect2, broken: bool = false) -> void:
	LapSpy_way_mouth.lap("way_mouth:327")
	match kind:
		"stairs":
			LapSpy_way_mouth.lap("way_mouth:329")
			m.stair_edge(cut, material, broken)
		"slope", "hole":
			LapSpy_way_mouth.lap("way_mouth:331")
			if RoomWaysBuilder.hewn(kind, material):
				LapSpy_way_mouth.lap("way_mouth:332")
				m.stair_edge(cut, material)
		"trapdoor":
			LapSpy_way_mouth.lap("way_mouth:334")
			m.frame(cut, 0.03, "wood")
		"tree":
			LapSpy_way_mouth.lap("way_mouth:336")
			m.frame(cut, 0.06, "bark")

static func well(m: RoomWaysBuilder.Mesher, cut: Rect2, outline: PackedVector2Array, tops: PackedFloat32Array, stuff: String, floored: bool,
		skirt: PackedVector2Array = PackedVector2Array(), skirt_tops: PackedFloat32Array = PackedFloat32Array(), open_through: bool = false) -> void:
	LapSpy_way_mouth.lap("way_mouth:340")
	var c: Vector2 = cut.get_center()
	LapSpy_way_mouth.lap("way_mouth:341")
	var bottom: float = -COLUMN_COLLAR if open_through else (-m.height if floored else -m.height - 0.05)
	LapSpy_way_mouth.lap("way_mouth:342")
	m.shaft_stuff = stuff
	LapSpy_way_mouth.lap("way_mouth:343")
	var n: int = outline.size()
	LapSpy_way_mouth.lap("way_mouth:344")
	var inner := PackedVector2Array()
	LapSpy_way_mouth.lap("way_mouth:345")
	for p: Vector2 in outline:
		LapSpy_way_mouth.lap("way_mouth:346")
		var dir: Vector2 = (p - c).normalized()
		LapSpy_way_mouth.lap("way_mouth:347")
		inner.append(c + dir * to_edge(cut, dir))
	LapSpy_way_mouth.lap("way_mouth:348")
	for k: int in range(n):
		LapSpy_way_mouth.lap("way_mouth:349")
		var j: int = (k + 1) % n
		LapSpy_way_mouth.lap("way_mouth:350")
		var a := Vector3(outline[k].x, tops[k] + LIP_OUT, outline[k].y)
		LapSpy_way_mouth.lap("way_mouth:351")
		var b := Vector3(outline[j].x, tops[j] + LIP_OUT, outline[j].y)
		LapSpy_way_mouth.lap("way_mouth:352")
		var ia := Vector3(inner[k].x, LIP_IN, inner[k].y)
		LapSpy_way_mouth.lap("way_mouth:353")
		var ib := Vector3(inner[j].x, LIP_IN, inner[j].y)
		LapSpy_way_mouth.lap("way_mouth:354")
		m.shaft_quad(a, b, ib, ia, Vector3.UP, 0.0, LIP_DEPTH)
		LapSpy_way_mouth.lap("way_mouth:355")
		if skirt.size() == n and skirt_tops.size() == n:
			LapSpy_way_mouth.lap("way_mouth:356")
			var sa := Vector3(skirt[k].x, skirt_tops[k] - SKIRT_DROP, skirt[k].y)
			LapSpy_way_mouth.lap("way_mouth:357")
			var sb := Vector3(skirt[j].x, skirt_tops[j] - SKIRT_DROP, skirt[j].y)
			LapSpy_way_mouth.lap("way_mouth:358")
			m.shaft_quad(sa, sb, b, a, Vector3.UP, 0.0, 0.0)
		LapSpy_way_mouth.lap("way_mouth:359")
		var toward: Vector3 = Vector3(c.x, 0.0, c.y) - (ia + ib) / 2.0
		LapSpy_way_mouth.lap("way_mouth:360")
		toward.y = 0.0
		LapSpy_way_mouth.lap("way_mouth:361")
		m.shaft_quad(ia, ib, Vector3(ib.x, bottom, ib.z), Vector3(ia.x, bottom, ia.z), toward, LIP_DEPTH, 1.0)
	LapSpy_way_mouth.lap("way_mouth:362")
	if not open_through:
		LapSpy_way_mouth.lap("way_mouth:363")
		var y: float = bottom + 0.02 * float(floored)
		LapSpy_way_mouth.lap("way_mouth:364")
		m.dark_quad(Vector3(cut.position.x, y, cut.position.y), Vector3(cut.end.x, y, cut.position.y), Vector3(cut.end.x, y, cut.end.y),
			Vector3(cut.position.x, y, cut.end.y))

## The stones on a ring's rim, each eight corners (Mesher.hexa()): STONES_LEAST to STONES_MOST of mixed size, on the ring (REACH),
## none in the gap toward the side one walks in from (-z, the way's mouth, WayShape.mouth()).
static func stones(outline: PackedVector2Array, tops: PackedFloat32Array, centre: Vector2, variant: int) -> Array[Array]:
	LapSpy_way_mouth.lap("way_mouth:370")
	var rng := RandomNumberGenerator.new()
	LapSpy_way_mouth.lap("way_mouth:371")
	rng.seed = 7919 + variant
	LapSpy_way_mouth.lap("way_mouth:372")
	var count: int = rng.randi_range(STONES_LEAST, STONES_MOST)
	LapSpy_way_mouth.lap("way_mouth:373")
	var gap: float = -PI / 2.0
	LapSpy_way_mouth.lap("way_mouth:374")
	var span: float = TAU - 2.0 * GAP
	LapSpy_way_mouth.lap("way_mouth:375")
	var out: Array[Array] = []
	LapSpy_way_mouth.lap("way_mouth:376")
	for k: int in range(count):
		LapSpy_way_mouth.lap("way_mouth:377")
		var angle: float = gap + GAP + span * (k + 0.5 + rng.randf_range(-0.3, 0.3)) / count
		LapSpy_way_mouth.lap("way_mouth:378")
		var i: int = roundi(fposmod(angle, TAU) / TAU * outline.size()) % outline.size()
		LapSpy_way_mouth.lap("way_mouth:379")
		var on: Vector2 = outline[i]
		LapSpy_way_mouth.lap("way_mouth:380")
		var lift: float = tops[i] if tops.size() == outline.size() else 0.0
		LapSpy_way_mouth.lap("way_mouth:381")
		var big: float = rng.randf_range(0.0, 1.0)
		LapSpy_way_mouth.lap("way_mouth:382")
		var size := Vector3(lerpf(0.24, 0.62, big), lerpf(0.13, 0.34, big * rng.randf_range(0.6, 1.0)), lerpf(0.2, 0.46, big))
		LapSpy_way_mouth.lap("way_mouth:383")
		var out_dir: Vector2 = (on - centre).normalized()
		# On the rim, a little out over the floor: overhanging the lip, not out past the opening's wobble.
		LapSpy_way_mouth.lap("way_mouth:385")
		var middle: Vector2 = on + out_dir * (size.z * 0.15)
		LapSpy_way_mouth.lap("way_mouth:386")
		out.append(stone(Vector3(middle.x, lift + size.y * 0.32, middle.y), size, atan2(out_dir.x, out_dir.y) + rng.randf_range(-0.4, 0.4), rng))
	LapSpy_way_mouth.lap("way_mouth:387")
	return out

## One stone: a box of `size` turned `turn` about Y round `centre`, its top corners drawn in and shifted so that no two are alike.
static func stone(centre: Vector3, size: Vector3, turn: float, rng: RandomNumberGenerator) -> Array[Vector3]:
	LapSpy_way_mouth.lap("way_mouth:391")
	var basis := Basis(Vector3.UP, turn)
	LapSpy_way_mouth.lap("way_mouth:392")
	var half: Vector3 = size / 2.0
	LapSpy_way_mouth.lap("way_mouth:393")
	var p: Array[Vector3] = []
	LapSpy_way_mouth.lap("way_mouth:394")
	var shift := Vector2(rng.randf_range(-0.12, 0.12) * size.x, rng.randf_range(-0.12, 0.12) * size.z)
	LapSpy_way_mouth.lap("way_mouth:395")
	for y: float in [-half.y, half.y]:
		LapSpy_way_mouth.lap("way_mouth:396")
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			LapSpy_way_mouth.lap("way_mouth:397")
			var draw_in: float = rng.randf_range(0.55, 0.85) if y > 0.0 else rng.randf_range(0.9, 1.05)
			LapSpy_way_mouth.lap("way_mouth:398")
			var x: float = corner.x * half.x * draw_in + (shift.x if y > 0.0 else 0.0)
			LapSpy_way_mouth.lap("way_mouth:399")
			var z: float = corner.y * half.z * draw_in + (shift.y if y > 0.0 else 0.0)
			LapSpy_way_mouth.lap("way_mouth:400")
			p.append(centre + basis * Vector3(x, y + (rng.randf_range(-0.04, 0.04) if y > 0.0 else 0.0), z))
	LapSpy_way_mouth.lap("way_mouth:401")
	return p

## The piece of a natural hole or climb (a knotted rope; the user's "rope hanging ... visibly going down"), into `m`: down, from a
## spike behind the opening's back edge over the rim into the dark; up, hanging out of the roof to a coil on the floor. `h` its reach.
static func climbing_rope(m: RoomWaysBuilder.Mesher, anchor: Dictionary, up: bool, h: float) -> void:
	LapSpy_way_mouth.lap("way_mouth:406")
	var back: float = WayShape.size_of(anchor).y / 2.0
	LapSpy_way_mouth.lap("way_mouth:407")
	if up:
		LapSpy_way_mouth.lap("way_mouth:408")
		var z: float = back - 0.6
		LapSpy_way_mouth.lap("way_mouth:409")
		m.rope(Vector3(0.0, h - 0.05, z), Vector3(0.0, 0.2, z))
		LapSpy_way_mouth.lap("way_mouth:410")
		for i: int in range(3):
			LapSpy_way_mouth.lap("way_mouth:411")
			m.slab(Vector3(0.06 * (i - 1), 0.04 + i * 0.05, z - 0.12 + 0.06 * i), Vector3(0.34, 0.05, 0.3), "rope", 0.6 * i)
		LapSpy_way_mouth.lap("way_mouth:412")
		return
	LapSpy_way_mouth.lap("way_mouth:413")
	var cut: Rect2 = WayShape.hole(anchor)
	LapSpy_way_mouth.lap("way_mouth:414")
	var rim: float = cut.end.y
	LapSpy_way_mouth.lap("way_mouth:415")
	if round_opening(anchor):
		LapSpy_way_mouth.lap("way_mouth:416")
		for p: Vector2 in ring(cut, int(anchor.get(SEED, 0))):
			LapSpy_way_mouth.lap("way_mouth:417")
			if absf(p.x - cut.get_center().x) < 0.4:
				LapSpy_way_mouth.lap("way_mouth:418")
				rim = maxf(rim, p.y)
	LapSpy_way_mouth.lap("way_mouth:419")
	var tops: PackedFloat32Array = anchor.get(TOPS, PackedFloat32Array())
	# The ring's point straight behind the opening (+z: a quarter round from +x).
	LapSpy_way_mouth.lap("way_mouth:421")
	var lip: float = tops[BEHIND] if tops.size() == RING else 0.0
	LapSpy_way_mouth.lap("way_mouth:422")
	var spike := Vector3(0.22, lip, rim + 0.28)
	LapSpy_way_mouth.lap("way_mouth:423")
	m.beam(spike + Vector3(0.0, -0.15, 0.0), spike + Vector3(-0.05, 0.5, -0.04), 0.06, 0.06, "iron")
	LapSpy_way_mouth.lap("way_mouth:424")
	var tie: Vector3 = spike + Vector3(-0.04, 0.42, -0.03)
	LapSpy_way_mouth.lap("way_mouth:425")
	var over := Vector3(0.0, lip + 0.06, rim - 0.04)
	LapSpy_way_mouth.lap("way_mouth:426")
	m.rope(tie, over)
	LapSpy_way_mouth.lap("way_mouth:427")
	m.rope(over, Vector3(0.0, -h + 0.4, rim - 0.3))

# --- On the land (GroundWayBuilder.mouth(), WayBuilder.throat()) ---------------------------------------------------------------

## A way down's mouth in the land at `centre`: the ring of a `radius` opening and its stones, as nodes "Stones" and "Dark" (the
## opening's dark, OpeningDark.fan(), lying on the land) under a node "Mouth" in `parent`; `dark` false: the stones only.
static func land_mouth(parent: Node3D, centre: Vector3, radius: float, dark: bool = true) -> Node3D:
	LapSpy_way_mouth.lap("way_mouth:434")
	var node := Node3D.new()
	LapSpy_way_mouth.lap("way_mouth:435")
	node.name = "Mouth"
	LapSpy_way_mouth.lap("way_mouth:436")
	parent.add_child(node)
	LapSpy_way_mouth.lap("way_mouth:437")
	var variant: int = absi(int(centre.x * 13.0) ^ int(centre.z * 7.0)) % SEEDS
	LapSpy_way_mouth.lap("way_mouth:438")
	var cut := Rect2(-radius * 0.7, -radius * 0.7, radius * 1.4, radius * 1.4)
	LapSpy_way_mouth.lap("way_mouth:439")
	var outline: PackedVector2Array = ring(cut, variant)
	LapSpy_way_mouth.lap("way_mouth:440")
	var st := SurfaceTool.new()
	LapSpy_way_mouth.lap("way_mouth:441")
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_way_mouth.lap("way_mouth:442")
	var no_tops := PackedFloat32Array()
	LapSpy_way_mouth.lap("way_mouth:443")
	for corners: Array[Vector3] in stones(outline, no_tops, Vector2.ZERO, variant):
		LapSpy_way_mouth.lap("way_mouth:444")
		var at: Array[Vector3] = []
		# Their feet sunk to meet the slope round (a pit's wall rises many units within a stride).
		LapSpy_way_mouth.lap("way_mouth:446")
		for k: int in range(corners.size()):
			LapSpy_way_mouth.lap("way_mouth:447")
			at.append(centre + corners[k] + Vector3.UP * (-0.06 - (0.5 if k < 4 else 0.0)))
		LapSpy_way_mouth.lap("way_mouth:448")
		solid_to(st, at, WayPalette.STONE)
	LapSpy_way_mouth.lap("way_mouth:449")
	var parts: Array = [[st, "Stones"]]
	LapSpy_way_mouth.lap("way_mouth:450")
	if dark:
		LapSpy_way_mouth.lap("way_mouth:451")
		var fan := SurfaceTool.new()
		LapSpy_way_mouth.lap("way_mouth:452")
		fan.begin(Mesh.PRIMITIVE_TRIANGLES)
		LapSpy_way_mouth.lap("way_mouth:453")
		fan_to(fan, outline, func(p: Vector2) -> Vector3: return centre + Vector3(p.x, 0.12, p.y))
		LapSpy_way_mouth.lap("way_mouth:454")
		parts.append([fan, "Dark"])
	LapSpy_way_mouth.lap("way_mouth:455")
	for part: Array in parts:
		LapSpy_way_mouth.lap("way_mouth:456")
		var builder: SurfaceTool = part[0]
		LapSpy_way_mouth.lap("way_mouth:457")
		if part[1] == "Stones":
			LapSpy_way_mouth.lap("way_mouth:458")
			builder.generate_normals()
		LapSpy_way_mouth.lap("way_mouth:459")
		var view := MeshInstance3D.new()
		LapSpy_way_mouth.lap("way_mouth:460")
		view.name = str(part[1])
		LapSpy_way_mouth.lap("way_mouth:461")
		view.mesh = GpuReadback.made(builder)
		LapSpy_way_mouth.lap("way_mouth:462")
		view.material_override = WayMaterial.plain(Color.WHITE, WayMaterial.STONE) if part[1] == "Stones" else OpeningDark.fan(WayPalette.STONE)
		LapSpy_way_mouth.lap("way_mouth:463")
		DrawReach.none(view)
		LapSpy_way_mouth.lap("way_mouth:464")
		node.add_child(view)
	LapSpy_way_mouth.lap("way_mouth:465")
	return node

## The opening's dark as a fan of `outline` (OpeningDark.fan(): its vertex colour's red 0 in the middle, 1 on the outline), both
## faces, each point laid by `place` (x, z to a point).
static func fan_to(st: SurfaceTool, outline: PackedVector2Array, place: Callable) -> void:
	LapSpy_way_mouth.lap("way_mouth:470")
	var middle := Vector2.ZERO
	LapSpy_way_mouth.lap("way_mouth:471")
	for p: Vector2 in outline:
		LapSpy_way_mouth.lap("way_mouth:472")
		middle += p / outline.size()
	LapSpy_way_mouth.lap("way_mouth:473")
	var mid: Vector3 = place.call(middle)
	LapSpy_way_mouth.lap("way_mouth:474")
	for k: int in range(outline.size()):
		LapSpy_way_mouth.lap("way_mouth:475")
		var a: Vector3 = place.call(outline[k])
		LapSpy_way_mouth.lap("way_mouth:476")
		var b: Vector3 = place.call(outline[(k + 1) % outline.size()])
		LapSpy_way_mouth.lap("way_mouth:477")
		for tri: Array in [[mid, a, b], [mid, b, a]]:
			LapSpy_way_mouth.lap("way_mouth:478")
			for p: Vector3 in tri:
				LapSpy_way_mouth.lap("way_mouth:479")
				st.set_normal(Vector3.UP)
				LapSpy_way_mouth.lap("way_mouth:480")
				st.set_color(Color.BLACK if p == mid else Color.WHITE)
				LapSpy_way_mouth.lap("way_mouth:481")
				st.add_vertex(p)

## A stone of eight corners (stone()) into a SurfaceTool, in `colour`.
static func solid_to(st: SurfaceTool, p: Array[Vector3], colour: Color) -> void:
	LapSpy_way_mouth.lap("way_mouth:485")
	var middle := Vector3.ZERO
	LapSpy_way_mouth.lap("way_mouth:486")
	for point: Vector3 in p:
		LapSpy_way_mouth.lap("way_mouth:487")
		middle += point / 8.0
	LapSpy_way_mouth.lap("way_mouth:488")
	for face: Array in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		LapSpy_way_mouth.lap("way_mouth:489")
		var a: Vector3 = p[face[0]]
		LapSpy_way_mouth.lap("way_mouth:490")
		var b: Vector3 = p[face[1]]
		LapSpy_way_mouth.lap("way_mouth:491")
		var c: Vector3 = p[face[2]]
		LapSpy_way_mouth.lap("way_mouth:492")
		var d: Vector3 = p[face[3]]
		LapSpy_way_mouth.lap("way_mouth:493")
		var out: Vector3 = (a + b + c + d) / 4.0 - middle
		LapSpy_way_mouth.lap("way_mouth:494")
		for tri: Array in [[a, b, c], [a, c, d]]:
			LapSpy_way_mouth.lap("way_mouth:495")
			var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0])
			LapSpy_way_mouth.lap("way_mouth:496")
			if n.length() < 0.000001:
				LapSpy_way_mouth.lap("way_mouth:497")
				continue
			LapSpy_way_mouth.lap("way_mouth:498")
			var order: Array = tri if n.dot(out) < 0.0 else [tri[0], tri[2], tri[1]]
			LapSpy_way_mouth.lap("way_mouth:499")
			for v: Vector3 in order:
				LapSpy_way_mouth.lap("way_mouth:500")
				st.set_color(colour)
				LapSpy_way_mouth.lap("way_mouth:501")
				st.add_vertex(v)
