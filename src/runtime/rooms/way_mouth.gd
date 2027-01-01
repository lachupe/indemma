class_name WayMouth
extends RefCounted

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
	return CLEAR + BAND - WayShape.opening_margin() + 0.35

## Stones on the rim: how many, and the gap toward the side one walks in from (radians either side of it).
const STONES_LEAST: int = 5
const STONES_MOST: int = 9
const KERB_GAP: float = 0.45
const GAP: float = 0.62

## What a way's well is lined with (the Mesher's stuff): the room's rock in a cave, earth under open ground, dressed stone where built.
static func lining(view: MapRoomView) -> String:
	match WayShape.finish(view.hewn, view.masonry, view.in_rock(), view.natural_rock()):
		NATURAL:
			return "rock" if view.in_rock() else "earth"
		ROUGH:
			return "rock" if view.masonry == "natural" else "stone"
	return "stone"

## The finish the anchor carries (RoomWaysBuilder.build()); a made-up way with none is built as finished.
static func finish_of(anchor: Dictionary) -> String:
	return str(anchor.get(FINISH, FINISHED))

## Whether the opening is round (the ring and its stones): in natural rooms, and wherever the cave shell cut it (its ring is round).
static func round_opening(anchor: Dictionary) -> bool:
	return finish_of(anchor) == NATURAL

static func lays_piece(kind: String, anchor: Dictionary, hewn: bool) -> bool:
	return not (WayShape.shell_cut(anchor) and kind == "slope" and not hewn)

static func stand_in_lid(anchor: Dictionary) -> bool:
	return not WayShape.shell_cut(anchor)

static func stamped(view: MapRoomView, direction: String, anchor: Dictionary) -> Dictionary:
	var out: Dictionary = anchor.duplicate()
	out[FINISH] = opening_finish(WayShape.finish(view.hewn, view.masonry, view.in_rock(), view.natural_rock()), direction, anchor, planked(view, anchor))
	out[SEED] = seed_of(view.id, direction)
	out[OPEN_AIR] = (view.sky == BakedRooms.OPEN and free_standing(anchor)) or view.built_facts.open_air.get(direction, false)
	out.merge(view.built_facts.way_trees.get(direction, {INTO_TREE: false, TREE_MODEL: "", TREE_PLATFORM: 0.0}), true)
	out[DECK] = view.aloft
	return out

static func opening_finish(finish: String, direction: String, anchor: Dictionary, planks: bool) -> String:
	var winds: bool = WayShape.round_hole(anchor) and not WayShape.shell_cut(anchor)
	return FINISHED if finish == NATURAL and direction == "down" and (planks or winds) else finish

static func planked(view: MapRoomView, anchor: Dictionary) -> bool:
	if not bool(anchor.get("way_door", false)) or WayShape.shell_cut(anchor):
		return false
	var lid: Dictionary = WayLid.lid_of(view, "down")
	return str(lid.get("leaf", "")) in PLANK_LIDS and str(lid.get("found_leaf", "")).is_empty()

static func free_standing(anchor: Dictionary) -> bool:
	if str(anchor.get("branch", "")) == "free":
		return true
	var support: Variant = anchor.get("support", {})
	return support is Dictionary and str((support as Dictionary).get("kind", "")) == "none"

static func open_air(catalogue: MapCatalogue, id: String, direction: String, anchor: Dictionary = {}) -> bool:
	if catalogue == null or BakedRooms.look_sky(catalogue, id) != BakedRooms.OPEN:
		return false
	if free_standing(anchor):
		return true
	var far: String = KnownWays.far_end(catalogue, id, direction, DiscoveryPolicy.of(catalogue))
	if far.is_empty():
		return true
	if BakedRooms.look_sky(catalogue, far) != BakedRooms.OPEN:
		return false
	return not marked_any(catalogue, far, WayShape.overhead_marks())

static func bare_sky(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	if catalogue == null or BakedRooms.look_sky(catalogue, id) != BakedRooms.OPEN:
		return false
	var far: String = KnownWays.far_end(catalogue, id, direction, DiscoveryPolicy.of(catalogue))
	var standing: Array[String] = WayShape.standing_over_marks()
	return not marked_any(catalogue, id, standing) and (far.is_empty() or not marked_any(catalogue, far, standing))

static func marked_any(catalogue: MapCatalogue, id: String, keys: Array[String]) -> bool:
	for key: String in keys:
		var mark: Variant = BakedRooms.value(catalogue, id, key)
		if TypedRead.flag_of(mark) or (typeof(mark) == TYPE_STRING and not TypedRead.text_of(mark).is_empty()):
			return true
	return false

static func into_tree_of(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	if catalogue == null or direction != "up":
		return false
	var far: String = KnownWays.far_end(catalogue, id, direction, DiscoveryPolicy.of(catalogue))
	if far.is_empty():
		return false
	for key: String in TREE_MARKS:
		if BakedRooms.flag(catalogue, far, key):
			return true
	return named_up_a_tree(RoomWords.name_of(catalogue, far))

static func tree_of(catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	var into: bool = into_tree_of(catalogue, id, direction)
	var far: String = KnownWays.far_end(catalogue, id, direction, DiscoveryPolicy.of(catalogue)) if into else ""
	return {INTO_TREE: into, TREE_MODEL: BakedRooms.word(catalogue, far, TREE_MODEL) if into else "",
		TREE_PLATFORM: BakedRooms.number(catalogue, far, TREE_PLATFORM) if into else 0.0}

static func tree_model_of(anchor: Dictionary) -> String:
	return str(anchor.get(TREE_MODEL, "")) if into_tree(anchor) else ""

static func named_up_a_tree(name: String) -> bool:
	var said: String = name.to_lower()
	return WordLists.rx("tree_trunk.ONE_TREE").search(said) != null and WordLists.rx("room_facts.ALOFT_NAME").search(said) != null \
		and WordLists.rx("room_facts.NOT_UP_A_TREE").search(said) == null and WordLists.rx("room_facts.LAND_RISE_NAME").search(said) == null

static func into_tree(anchor: Dictionary) -> bool:
	return bool(anchor.get(INTO_TREE, false))

static func open_air_climb(kind: String, direction: String, anchor: Dictionary) -> bool:
	return direction == "up" and bool(anchor.get(OPEN_AIR, false)) and kind in WayShape.open_air_faced() \
		and str(anchor.get("way_model", "")).is_empty()

static func rock_faced(kind: String, direction: String, anchor: Dictionary) -> bool:
	return open_air_climb(kind, direction, anchor) and not into_tree(anchor)

static func tree_faced(kind: String, direction: String, anchor: Dictionary) -> bool:
	return open_air_climb(kind, direction, anchor) and into_tree(anchor)

static func rim_tree(kind: String, anchor: Dictionary) -> bool:
	return kind == "tree" or (into_tree(anchor) and kind in WayShape.open_air_faced())

static func rim_rock(kind: String, anchor: Dictionary) -> bool:
	return not rim_tree(kind, anchor) and (kind == "climb" or rock_faced(kind, "up", anchor))

static func face_material(material: String) -> String:
	return material if material in ["stone", "rock", "wood", "iron"] else "rock"

static func cover(anchor: Dictionary, direction: String) -> Dictionary:
	var place: Dictionary = WayShape.hatch(anchor, direction)
	if place.is_empty() or direction != "down" or anchor.has("ground_way") or WayShape.shell_cut(anchor) or not round_opening(anchor):
		return place
	var size: Vector2 = place["size"]
	var centre: Vector3 = place["center"]
	var box := Rect2(Vector2(centre.x, centre.z) - size / 2.0, size)
	for p: Vector2 in ring(WayShape.hole(anchor), int(anchor.get(SEED, 0))):
		box = box.expand(p)
	var covered: Dictionary = place.duplicate()
	covered["center"] = Vector3(box.get_center().x, centre.y, box.get_center().y)
	covered["size"] = box.size
	return covered

## The ring variant of room `id`'s way `direction`.
static func seed_of(id: String, direction: String) -> int:
	return absi(hash(id + ":" + direction)) % SEEDS

# --- The ring ---------------------------------------------------------------------------------------------------------------

## Units from the ring at `p`, negative inside: how far `p` is from the cut, less CLEAR and the noise's share of BAND there. `variant`
## shifts the noise, so that ways differ.
static func field(p: Vector2, cut: Rect2, variant: int) -> float:
	var c: Vector2 = cut.get_center()
	var q := Vector2(absf(p.x - c.x) - cut.size.x / 2.0, absf(p.y - c.y) - cut.size.y / 2.0)
	var d: float = Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)
	var shift := Vector2(variant * 7.31, variant * 3.17)
	var wander: float = (1.0 - FINE_SHARE) * ValueHash.noise(Vector2((p.x + shift.x) / GRAIN + 3.1, (p.y + shift.y) / GRAIN + 8.3)) \
		+ FINE_SHARE * ValueHash.noise(Vector2((p.x + shift.x) / FINE_GRAIN + 17.7, (p.y + shift.y) / FINE_GRAIN + 5.9))
	return d - CLEAR - BAND * wander

## The outline of the opening round the floor's cut `cut` (x, z in the way's frame), RING points counter-clockwise from +x, where
## field() crosses 0 along each ray from the cut's middle.
static func ring(cut: Rect2, variant: int) -> PackedVector2Array:
	var c: Vector2 = cut.get_center()
	var out := PackedVector2Array()
	for k: int in range(RING):
		var angle: float = TAU * k / RING
		var dir := Vector2(cos(angle), sin(angle))
		var lo: float = 0.0
		var hi: float = maxf(cut.size.x, cut.size.y) + 2.0
		for _i: int in range(24):
			var mid: float = (lo + hi) / 2.0
			if field(c + dir * mid, cut, variant) < 0.0:
				lo = mid
			else:
				hi = mid
		out.append(c + dir * lo)
	return out

## How far from `cut`'s middle its edge lies along `dir`.
static func to_edge(cut: Rect2, dir: Vector2) -> float:
	var hx: float = cut.size.x / 2.0
	var hy: float = cut.size.y / 2.0
	var tx: float = hx / absf(dir.x) if absf(dir.x) > 0.0001 else INF
	var ty: float = hy / absf(dir.y) if absf(dir.y) > 0.0001 else INF
	return minf(tx, ty)

static func step_off(whole: Vector2, reach: float) -> Vector2:
	var posts: PackedVector3Array = WayShape.grand_well_posts(whole, reach)
	if posts.is_empty():
		return Vector2(-KERB_GAP, KERB_GAP)
	var from: Vector3 = posts[-1]
	var to: Vector3 = posts[0]
	return Vector2(atan2(from.x, -from.z), atan2(to.x, -to.z))

static func skirt_ring(cut: Rect2, outline: PackedVector2Array) -> PackedVector2Array:
	var c: Vector2 = cut.get_center()
	var outer: Rect2 = cut.grow(WayShape.opening_margin() + SKIRT_OVER)
	var out := PackedVector2Array()
	for p: Vector2 in outline:
		var dir: Vector2 = (p - c).normalized()
		var dist: float = maxf(p.distance_to(c), to_edge(outer, dir))
		out.append(c + dir * dist)
	return out

static func circle_ring(cut: Rect2) -> PackedVector2Array:
	var c: Vector2 = cut.get_center()
	var rx: float = cut.size.x * 0.5
	var rz: float = cut.size.y * 0.5
	var out := PackedVector2Array()
	for k: int in range(GroundProducer.ROUND_SIDES):
		var angle: float = TAU * float(k) / float(GroundProducer.ROUND_SIDES)
		out.append(Vector2(c.x + cos(angle) * rx, c.y + sin(angle) * rz))
	return out

static func on_ground(anchor: Dictionary, direction: String, ground: Callable, floor_y: float) -> void:
	var over: Callable = func(local: Vector2) -> float:
		var at: Vector3 = WayShape.in_room(direction, anchor, Vector3(local.x, 0.0, local.y))
		var y: float = float(ground.call(Vector2(at.x, at.z)))
		return 0.0 if is_nan(y) else maxf(snappedf(y - floor_y, 0.05), 0.0)
	if direction == "down" and (round_opening(anchor) or WayShape.round_hole(anchor)):
		var cut: Rect2 = WayShape.hole(anchor)
		var outline: PackedVector2Array = ring(cut, int(anchor.get(SEED, 0))) if round_opening(anchor) else circle_ring(cut)
		var tops := PackedFloat32Array()
		for p: Vector2 in outline:
			tops.append(over.call(p))
		anchor[TOPS] = tops
		var skirt_tops := PackedFloat32Array()
		for p: Vector2 in skirt_ring(cut, outline):
			skirt_tops.append(over.call(p))
		anchor[SKIRT_TOPS] = skirt_tops

static func opening(m: RoomWaysBuilder.Mesher, kind: String, material: String, lining_stuff: String, anchor: Dictionary, floored: bool) -> void:
	if WayShape.shell_cut(anchor):
		return
	var cut: Rect2 = WayShape.hole(anchor)
	if not cut.has_area():
		return
	var arrow_down: bool = WayShape.arrow_only(anchor)
	if arrow_down and bool(anchor.get(DECK, false)):
		m.frame(cut, 0.13, "wood")
		m.edges += 1
		return
	var open_through: bool = anchor.has("column") and (arrow_down or (kind == "winding" and WayShape.grand_stands_free(WayShape.size_of(anchor), m.height)))
	if not round_opening(anchor):
		if WayShape.round_hole(anchor):
			var circle: PackedVector2Array = circle_ring(cut)
			var circle_tops: PackedFloat32Array = anchor.get(TOPS, PackedFloat32Array())
			var circle_skirt_tops: PackedFloat32Array = anchor.get(SKIRT_TOPS, PackedFloat32Array())
			var circle_skirt: PackedVector2Array = skirt_ring(cut, circle) if circle_skirt_tops.size() == circle.size() else PackedVector2Array()
			m.round_lining(cut, circle, lining_stuff, circle_tops, floored, circle_skirt, circle_skirt_tops, open_through)
			m.round_kerb(cut, circle, material, circle_tops, step_off(WayShape.size_of(anchor), m.height))
			return
		m.lining(cut, lining_stuff, kind == "hole", anchor.get("lining_tops", PackedFloat32Array()), floored,
			anchor.get("lining_skirt_tops", PackedFloat32Array()), open_through)
		kerb(m, kind, material, cut, bool(anchor.get(KitStair.BROKEN, false)))
		return
	var outline: PackedVector2Array = ring(cut, int(anchor.get(SEED, 0)))
	var tops: PackedFloat32Array = anchor.get(TOPS, PackedFloat32Array())
	if tops.size() != outline.size():
		tops = PackedFloat32Array()
		tops.resize(outline.size())
	var skirt_tops: PackedFloat32Array = anchor.get(SKIRT_TOPS, PackedFloat32Array())
	var skirt: PackedVector2Array = skirt_ring(cut, outline) if skirt_tops.size() == outline.size() else PackedVector2Array()
	well(m, cut, outline, tops, lining_stuff, floored, skirt, skirt_tops, open_through)
	for corners: Array[Vector3] in stones(outline, tops, cut.get_center(), int(anchor.get(SEED, 0))):
		m.hexa(corners, "rock")
	m.edges += 1

## The kerb of a straight opening (rough and finished rooms): a flight's kerb and rail, a hole cut as steps, a trapdoor's and a
## tree's frame.
static func kerb(m: RoomWaysBuilder.Mesher, kind: String, material: String, cut: Rect2, broken: bool = false) -> void:
	match kind:
		"stairs":
			m.stair_edge(cut, material, broken)
		"slope", "hole":
			if RoomWaysBuilder.hewn(kind, material):
				m.stair_edge(cut, material)
		"trapdoor":
			m.frame(cut, 0.03, "wood")
		"tree":
			m.frame(cut, 0.06, "bark")

static func well(m: RoomWaysBuilder.Mesher, cut: Rect2, outline: PackedVector2Array, tops: PackedFloat32Array, stuff: String, floored: bool,
		skirt: PackedVector2Array = PackedVector2Array(), skirt_tops: PackedFloat32Array = PackedFloat32Array(), open_through: bool = false) -> void:
	var c: Vector2 = cut.get_center()
	var bottom: float = -COLUMN_COLLAR if open_through else (-m.height if floored else -m.height - 0.05)
	m.shaft_stuff = stuff
	var n: int = outline.size()
	var inner := PackedVector2Array()
	for p: Vector2 in outline:
		var dir: Vector2 = (p - c).normalized()
		inner.append(c + dir * to_edge(cut, dir))
	for k: int in range(n):
		var j: int = (k + 1) % n
		var a := Vector3(outline[k].x, tops[k] + LIP_OUT, outline[k].y)
		var b := Vector3(outline[j].x, tops[j] + LIP_OUT, outline[j].y)
		var ia := Vector3(inner[k].x, LIP_IN, inner[k].y)
		var ib := Vector3(inner[j].x, LIP_IN, inner[j].y)
		m.shaft_quad(a, b, ib, ia, Vector3.UP, 0.0, LIP_DEPTH)
		if skirt.size() == n and skirt_tops.size() == n:
			var sa := Vector3(skirt[k].x, skirt_tops[k] - SKIRT_DROP, skirt[k].y)
			var sb := Vector3(skirt[j].x, skirt_tops[j] - SKIRT_DROP, skirt[j].y)
			m.shaft_quad(sa, sb, b, a, Vector3.UP, 0.0, 0.0)
		var toward: Vector3 = Vector3(c.x, 0.0, c.y) - (ia + ib) / 2.0
		toward.y = 0.0
		m.shaft_quad(ia, ib, Vector3(ib.x, bottom, ib.z), Vector3(ia.x, bottom, ia.z), toward, LIP_DEPTH, 1.0)
	if not open_through:
		var y: float = bottom + 0.02 * float(floored)
		m.dark_quad(Vector3(cut.position.x, y, cut.position.y), Vector3(cut.end.x, y, cut.position.y), Vector3(cut.end.x, y, cut.end.y),
			Vector3(cut.position.x, y, cut.end.y))

## The stones on a ring's rim, each eight corners (Mesher.hexa()): STONES_LEAST to STONES_MOST of mixed size, on the ring (REACH),
## none in the gap toward the side one walks in from (-z, the way's mouth, WayShape.mouth()).
static func stones(outline: PackedVector2Array, tops: PackedFloat32Array, centre: Vector2, variant: int) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 + variant
	var count: int = rng.randi_range(STONES_LEAST, STONES_MOST)
	var gap: float = -PI / 2.0
	var span: float = TAU - 2.0 * GAP
	var out: Array[Array] = []
	for k: int in range(count):
		var angle: float = gap + GAP + span * (k + 0.5 + rng.randf_range(-0.3, 0.3)) / count
		var i: int = roundi(fposmod(angle, TAU) / TAU * outline.size()) % outline.size()
		var on: Vector2 = outline[i]
		var lift: float = tops[i] if tops.size() == outline.size() else 0.0
		var big: float = rng.randf_range(0.0, 1.0)
		var size := Vector3(lerpf(0.24, 0.62, big), lerpf(0.13, 0.34, big * rng.randf_range(0.6, 1.0)), lerpf(0.2, 0.46, big))
		var out_dir: Vector2 = (on - centre).normalized()
		# On the rim, a little out over the floor: overhanging the lip, not out past the opening's wobble.
		var middle: Vector2 = on + out_dir * (size.z * 0.15)
		out.append(stone(Vector3(middle.x, lift + size.y * 0.32, middle.y), size, atan2(out_dir.x, out_dir.y) + rng.randf_range(-0.4, 0.4), rng))
	return out

## One stone: a box of `size` turned `turn` about Y round `centre`, its top corners drawn in and shifted so that no two are alike.
static func stone(centre: Vector3, size: Vector3, turn: float, rng: RandomNumberGenerator) -> Array[Vector3]:
	var basis := Basis(Vector3.UP, turn)
	var half: Vector3 = size / 2.0
	var p: Array[Vector3] = []
	var shift := Vector2(rng.randf_range(-0.12, 0.12) * size.x, rng.randf_range(-0.12, 0.12) * size.z)
	for y: float in [-half.y, half.y]:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var draw_in: float = rng.randf_range(0.55, 0.85) if y > 0.0 else rng.randf_range(0.9, 1.05)
			var x: float = corner.x * half.x * draw_in + (shift.x if y > 0.0 else 0.0)
			var z: float = corner.y * half.z * draw_in + (shift.y if y > 0.0 else 0.0)
			p.append(centre + basis * Vector3(x, y + (rng.randf_range(-0.04, 0.04) if y > 0.0 else 0.0), z))
	return p

## The piece of a natural hole or climb (a knotted rope; the user's "rope hanging ... visibly going down"), into `m`: down, from a
## spike behind the opening's back edge over the rim into the dark; up, hanging out of the roof to a coil on the floor. `h` its reach.
static func climbing_rope(m: RoomWaysBuilder.Mesher, anchor: Dictionary, up: bool, h: float) -> void:
	var back: float = WayShape.size_of(anchor).y / 2.0
	if up:
		var z: float = back - 0.6
		m.rope(Vector3(0.0, h - 0.05, z), Vector3(0.0, 0.2, z))
		for i: int in range(3):
			m.slab(Vector3(0.06 * (i - 1), 0.04 + i * 0.05, z - 0.12 + 0.06 * i), Vector3(0.34, 0.05, 0.3), "rope", 0.6 * i)
		return
	var cut: Rect2 = WayShape.hole(anchor)
	var rim: float = cut.end.y
	if round_opening(anchor):
		for p: Vector2 in ring(cut, int(anchor.get(SEED, 0))):
			if absf(p.x - cut.get_center().x) < 0.4:
				rim = maxf(rim, p.y)
	var tops: PackedFloat32Array = anchor.get(TOPS, PackedFloat32Array())
	# The ring's point straight behind the opening (+z: a quarter round from +x).
	var lip: float = tops[BEHIND] if tops.size() == RING else 0.0
	var spike := Vector3(0.22, lip, rim + 0.28)
	m.beam(spike + Vector3(0.0, -0.15, 0.0), spike + Vector3(-0.05, 0.5, -0.04), 0.06, 0.06, "iron")
	var tie: Vector3 = spike + Vector3(-0.04, 0.42, -0.03)
	var over := Vector3(0.0, lip + 0.06, rim - 0.04)
	m.rope(tie, over)
	m.rope(over, Vector3(0.0, -h + 0.4, rim - 0.3))

# --- On the land (GroundWayBuilder.mouth(), WayBuilder.throat()) ---------------------------------------------------------------

## A way down's mouth in the land at `centre`: the ring of a `radius` opening and its stones, as nodes "Stones" and "Dark" (the
## opening's dark, OpeningDark.fan(), lying on the land) under a node "Mouth" in `parent`; `dark` false: the stones only.
static func land_mouth(parent: Node3D, centre: Vector3, radius: float, dark: bool = true) -> Node3D:
	var node := Node3D.new()
	node.name = "Mouth"
	parent.add_child(node)
	var variant: int = absi(int(centre.x * 13.0) ^ int(centre.z * 7.0)) % SEEDS
	var cut := Rect2(-radius * 0.7, -radius * 0.7, radius * 1.4, radius * 1.4)
	var outline: PackedVector2Array = ring(cut, variant)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var no_tops := PackedFloat32Array()
	for corners: Array[Vector3] in stones(outline, no_tops, Vector2.ZERO, variant):
		var at: Array[Vector3] = []
		# Their feet sunk to meet the slope round (a pit's wall rises many units within a stride).
		for k: int in range(corners.size()):
			at.append(centre + corners[k] + Vector3.UP * (-0.06 - (0.5 if k < 4 else 0.0)))
		solid_to(st, at, WayPalette.STONE)
	var parts: Array = [[st, "Stones"]]
	if dark:
		var fan := SurfaceTool.new()
		fan.begin(Mesh.PRIMITIVE_TRIANGLES)
		fan_to(fan, outline, func(p: Vector2) -> Vector3: return centre + Vector3(p.x, 0.12, p.y))
		parts.append([fan, "Dark"])
	for part: Array in parts:
		var builder: SurfaceTool = part[0]
		if part[1] == "Stones":
			builder.generate_normals()
		var view := MeshInstance3D.new()
		view.name = str(part[1])
		view.mesh = GpuReadback.made(builder)
		view.material_override = WayMaterial.plain(Color.WHITE, WayMaterial.STONE) if part[1] == "Stones" else OpeningDark.fan(WayPalette.STONE)
		DrawReach.none(view)
		node.add_child(view)
	return node

## The opening's dark as a fan of `outline` (OpeningDark.fan(): its vertex colour's red 0 in the middle, 1 on the outline), both
## faces, each point laid by `place` (x, z to a point).
static func fan_to(st: SurfaceTool, outline: PackedVector2Array, place: Callable) -> void:
	var middle := Vector2.ZERO
	for p: Vector2 in outline:
		middle += p / outline.size()
	var mid: Vector3 = place.call(middle)
	for k: int in range(outline.size()):
		var a: Vector3 = place.call(outline[k])
		var b: Vector3 = place.call(outline[(k + 1) % outline.size()])
		for tri: Array in [[mid, a, b], [mid, b, a]]:
			for p: Vector3 in tri:
				st.set_normal(Vector3.UP)
				st.set_color(Color.BLACK if p == mid else Color.WHITE)
				st.add_vertex(p)

## A stone of eight corners (stone()) into a SurfaceTool, in `colour`.
static func solid_to(st: SurfaceTool, p: Array[Vector3], colour: Color) -> void:
	var middle := Vector3.ZERO
	for point: Vector3 in p:
		middle += point / 8.0
	for face: Array in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		var a: Vector3 = p[face[0]]
		var b: Vector3 = p[face[1]]
		var c: Vector3 = p[face[2]]
		var d: Vector3 = p[face[3]]
		var out: Vector3 = (a + b + c + d) / 4.0 - middle
		for tri: Array in [[a, b, c], [a, c, d]]:
			var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0])
			if n.length() < 0.000001:
				continue
			var order: Array = tri if n.dot(out) < 0.0 else [tri[0], tri[2], tri[1]]
			for v: Vector3 in order:
				st.set_color(colour)
				st.add_vertex(v)
