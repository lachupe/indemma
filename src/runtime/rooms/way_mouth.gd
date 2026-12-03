class_name WayMouth
extends RefCounted

# What the end of a way up or down looks like (fact `way.mouth`, docs/contracts/facts.json; FIX.795's look step, B2 step 1). The user,
# 2026-12-02: "All exits up and down were like that. And the bad things are - square form, unnatural. No connection between up and down.
# Cave probably needs just a dark opening, with some ornament, stones, rope hanging or ladder visibly going down and arrow down pointing
# towards it."
#
# The ONE drawer of a way's end, from its record (RoomWays.hole(), RoomWays.mouth(), the material, the kind) and the room's finish:
#   - natural (a cave, natural ground): an irregular dark opening (the ring generator the cave shell cuts its openings with,
#     bake/cave_shell/ways.py opening_field(), run here on the way's own opening), darker toward the middle (OpeningDark.shaft()), with no
#     straight edge; a broken ring of 5-9 stones of mixed size on its rim, open toward the side one walks in from;
#   - rough (rock cut by hand, the Blue Mountains: the user, "likely hewn, very straight lines") and finished (built): the straight well
#     with its kerb (Mesher.lining(), stair_edge(), frame());
#   - in a cave shell whose rock the bake cut (the record's shell_cut): the shell's own round lining is the well (Caves, Fable's
#     recommendation); the game draws no second well, only the stones on its rim;
#   - the thing one goes down by stands over the rim: a ladder's top, a rope from a spike (a natural hole or climb: a knotted rope,
#     the kind stays "climb"); a way up the same piece coming down out of the roof, never a block;
#   - an arrow on the floor at the record's arrow point (RoomWays.mouth()), pointing at the opening.
# A way down's mouth on the land (GroundWayBuilder.mouth()) and a covered way's opening drawn on the land (WayBuilder.throat()) take
# their outline and stones here too.

## The room's finish, as its walls have it (MasonryRule's masonry and `hewn`, MapOverlay.resolve()): natural rock or ground, rock cut
## by hand, built stone.
const NATURAL: String = "natural"
const ROUGH: String = "rough"
const FINISHED: String = "finished"

## The anchor keys RoomWaysBuilder.build() sets for the Mesher (shape()): the finish, the ring's variant, the lip's height over the
## way's floor at each ring point and the arrow's (a way set into the drawn ground, RoomWaysBuilder.sunk()).
const FINISH: String = "way_finish"
const SEED: String = "mouth_seed"
const TOPS: String = "mouth_tops"
const ARROW_Y: String = "mouth_arrow_y"
## How many ring variants there are (a way's is a hash of its room and direction): meshes are shared among the ways that match.
const SEEDS: int = 8

## The ring generator (bake/cave_shell/ways.py: OPENING_ROUND, OPENING_WOBBLE, its noise's grain): the opening's corners rounded to
## this share of its shorter half side, its edge wandering this far off the rounded box.
const ROUND: float = 0.9
const WOBBLE: float = 0.22
const GRAIN: float = 0.9
## A finer wander over it, so that no stretch of a long side runs straight (the user: no straight lines in nature).
const FINE_WOBBLE: float = 0.16
const FINE_GRAIN: float = 0.25
## The rounding is held to this many times RoomWays.OPENING_MARGIN, so that the rounded box still holds the cut's corners.
const ROUND_MOST: float = 2.4
## Points round a ring.
const RING: int = 64
## The ring's point straight behind the opening (+z, a quarter round from +x).
const BEHIND: int = 16
## How far the ring keeps outside the floor's cut (RoomLayout.hole_rect()) at the least, so the lip covers every straight edge of it.
const CLEAR: float = 0.12
## How far the ring's box stands out past the cut: CLEAR and the most the ring wanders in.
const GROW: float = CLEAR + WOBBLE + FINE_WOBBLE
## How far over the floor the lip lies at its outer edge and at the cut.
const LIP_OUT: float = 0.02
const LIP_IN: float = 0.01
## The shaft's shade at the cut (OpeningDark.shaft()'s UV.y): the lip darkens from the floor's stone to this, the walls on to the dark.
const LIP_DEPTH: float = 0.4
## How far past the record's opening (the cut and RoomWays.OPENING_MARGIN) a way's end reaches at most: the ring's wobble and the
## stones on it (tests/stairs_smoke.gd holds the drawn way to it).
const REACH: float = GROW - RoomWays.OPENING_MARGIN + WOBBLE + FINE_WOBBLE + 0.4
## Stones on the rim: how many, and the gap toward the side one walks in from (radians either side of it).
const STONES_LEAST: int = 5
const STONES_MOST: int = 9
const GAP: float = 0.62
## The arrow on the floor: its length, the width of its head and its shaft, how far over the floor.
const ARROW_LENGTH: float = 0.7
const ARROW_HEAD: float = 0.42
const ARROW_SHAFT: float = 0.13
const ARROW_LIFT: float = 0.025
## What the arrow is drawn in: the pale of the glyph over it (MapRoomView.way_arrow()).
const ARROW_STUFF: String = "arrow"

## The room's finish (NATURAL, ROUGH, FINISHED), from the owner of its walls' masonry (MasonryRule.of(), through the view's `hewn` and
## `masonry`): rock cut by hand is rough; the rock as found natural; worked stone under rock finished; elsewhere natural ground unless
## a city's, a building's or a built space's (MapRoomView.natural_rock()).
static func finish(view: MapRoomView) -> String:
	if view.hewn:
		return ROUGH
	if view.masonry == "natural":
		return NATURAL
	if view.in_rock():
		return FINISHED
	return NATURAL if view.natural_rock() else FINISHED

## What a way's well is lined with (the Mesher's stuff): the room's rock in a cave, earth under open ground, dressed stone where built.
static func lining(view: MapRoomView) -> String:
	match finish(view):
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
	return finish_of(anchor) == NATURAL or RoomLayout.baked(anchor)

## The ring variant of room `id`'s way `direction`.
static func seed_of(id: String, direction: String) -> int:
	return absi(hash(id + ":" + direction)) % SEEDS

# --- The ring ---------------------------------------------------------------------------------------------------------------

## The lattice value at integer point (i, j), 0..1 (bake/noise.py _lattice()).
static func lattice(i: int, j: int) -> float:
	var h: int = (i * 374761393 + j * 668265263) & 0x7FFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
	return float((h ^ (h >> 16)) & 0xFFFF) / 65535.0

## Smooth value noise at (x, y), 0..1 (bake/noise.py value_noise()).
static func value_noise(x: float, y: float) -> float:
	var fx: float = floorf(x)
	var fy: float = floorf(y)
	var tx: float = x - fx
	var ty: float = y - fy
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	var i: int = int(fx)
	var j: int = int(fy)
	var a: float = lattice(i, j)
	var b: float = lattice(i + 1, j)
	var c: float = lattice(i, j + 1)
	var d: float = lattice(i + 1, j + 1)
	var top: float = a + (b - a) * tx
	return top + ((c + (d - c) * tx) - top) * ty

## Units from the opening of `box` at `p`, negative inside: a rounded box, its edge wandering by WOBBLE (bake/cave_shell/ways.py
## opening_field()). `variant` shifts the noise, so that ways differ.
static func field(p: Vector2, box: Rect2, variant: int) -> float:
	var c: Vector2 = box.get_center()
	var hx: float = box.size.x / 2.0
	var hy: float = box.size.y / 2.0
	var corner: float = minf(minf(hx, hy) * ROUND, RoomWays.OPENING_MARGIN * ROUND_MOST)
	var q := Vector2(absf(p.x - c.x) - (hx - corner), absf(p.y - c.y) - (hy - corner))
	var d: float = Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - corner
	var shift := Vector2(variant * 7.31, variant * 3.17)
	return d + (value_noise((p.x + shift.x) / GRAIN + 3.1, (p.y + shift.y) / GRAIN + 8.3) - 0.5) * 2.0 * WOBBLE \
		+ (value_noise((p.x + shift.x) / FINE_GRAIN + 17.7, (p.y + shift.y) / FINE_GRAIN + 5.9) - 0.5) * 2.0 * FINE_WOBBLE

## The outline of the opening round the floor's cut `cut` (x, z in the way's frame), RING points counter-clockwise from +x: the
## ring of the cut grown by GROW, so far that its wander never comes nearer the cut than CLEAR (a ring held to a line where it did
## would run straight along it).
static func ring(cut: Rect2, variant: int) -> PackedVector2Array:
	var box: Rect2 = cut.grow(GROW)
	var c: Vector2 = cut.get_center()
	var out := PackedVector2Array()
	for k: int in range(RING):
		var angle: float = TAU * k / RING
		var dir := Vector2(cos(angle), sin(angle))
		var lo: float = 0.0
		var hi: float = maxf(box.size.x, box.size.y) + 2.0
		for _i: int in range(24):
			var mid: float = (lo + hi) / 2.0
			if field(c + dir * mid, box, variant) < 0.0:
				lo = mid
			else:
				hi = mid
		out.append(c + dir * maxf(lo, to_edge(cut.grow(CLEAR), dir)))
	return out

## How far from `cut`'s middle its edge lies along `dir`.
static func to_edge(cut: Rect2, dir: Vector2) -> float:
	var hx: float = cut.size.x / 2.0
	var hy: float = cut.size.y / 2.0
	var tx: float = hx / absf(dir.x) if absf(dir.x) > 0.0001 else INF
	var ty: float = hy / absf(dir.y) if absf(dir.y) > 0.0001 else INF
	return minf(tx, ty)

## The lip's height over the way's floor at each ring point (TOPS) and the arrow's (ARROW_Y), where the way is set into the drawn
## ground (RoomWaysBuilder.sunk()): `ground` reads the land at (x, z) of the room's frame, `floor_y` the way's floor.
static func on_ground(anchor: Dictionary, direction: String, ground: Callable, floor_y: float) -> void:
	var over: Callable = func(local: Vector2) -> float:
		var at: Vector3 = RoomWays.in_room(direction, anchor, Vector3(local.x, 0.0, local.y))
		var y: float = float(ground.call(Vector2(at.x, at.z)))
		return 0.0 if is_nan(y) else maxf(snappedf(y - floor_y, 0.05), 0.0)
	if direction == "down" and round_opening(anchor):
		var tops := PackedFloat32Array()
		for p: Vector2 in ring(RoomWays.hole(anchor), int(anchor.get(SEED, 0))):
			tops.append(over.call(p))
		anchor[TOPS] = tops
	var mouth: Vector3 = RoomWays.mouth(anchor)
	anchor[ARROW_Y] = over.call(Vector2(mouth.x, mouth.z))

# --- Drawn into the way's Mesher (RoomWaysBuilder.shape()) -----------------------------------------------------------------------

## The opening of a way down and its rim, into `m`: the ring's well and stones (round_opening()), else the straight well and its kerb.
## `floored`: the well has a dark floor of its own (no stair model standing on its bottom).
static func opening(m: RoomWaysBuilder.Mesher, kind: String, material: String, lining_stuff: String, anchor: Dictionary, floored: bool) -> void:
	var cut: Rect2 = RoomWays.hole(anchor)
	if not round_opening(anchor):
		m.lining(cut, lining_stuff, kind == "hole", anchor.get("lining_tops", PackedFloat32Array()), floored)
		kerb(m, kind, material, cut)
		return
	var outline: PackedVector2Array = ring(cut, int(anchor.get(SEED, 0)))
	var tops: PackedFloat32Array = anchor.get(TOPS, PackedFloat32Array())
	if tops.size() != outline.size():
		tops = PackedFloat32Array()
		tops.resize(outline.size())
	# The cave shell cut this opening and lined it round (its record's shell_cut): its lining is the well.
	if not RoomLayout.baked(anchor):
		well(m, cut, outline, tops, lining_stuff, floored)
	for corners: Array[Vector3] in stones(outline, tops, cut.get_center(), int(anchor.get(SEED, 0))):
		m.hexa(corners, "rock")
	m.edges += 1

## The kerb of a straight opening (rough and finished rooms): a flight's kerb and rail, a hole cut as steps, a trapdoor's and a
## tree's frame.
static func kerb(m: RoomWaysBuilder.Mesher, kind: String, material: String, cut: Rect2) -> void:
	match kind:
		"stairs":
			m.stair_edge(cut, material)
		"slope", "hole":
			if RoomWaysBuilder.hewn(kind, material):
				m.stair_edge(cut, material)
		"trapdoor":
			m.frame(cut, 0.03, "wood")
		"tree":
			m.frame(cut, 0.06, "bark")

## The ring's well: a lip lying over the floor from the ring in to the cut, darkening as it goes (OpeningDark.shaft()), then the walls
## down to the dark bottom, one storey down.
static func well(m: RoomWaysBuilder.Mesher, cut: Rect2, outline: PackedVector2Array, tops: PackedFloat32Array, stuff: String, floored: bool) -> void:
	var c: Vector2 = cut.get_center()
	var bottom: float = -m.height if floored else -m.height - 0.05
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
		var toward: Vector3 = Vector3(c.x, 0.0, c.y) - (ia + ib) / 2.0
		toward.y = 0.0
		m.shaft_quad(ia, ib, Vector3(ib.x, bottom, ib.z), Vector3(ia.x, bottom, ia.z), toward, LIP_DEPTH, 1.0)
	var y: float = bottom + 0.02 * float(floored)
	m.dark_quad(Vector3(cut.position.x, y, cut.position.y), Vector3(cut.end.x, y, cut.position.y), Vector3(cut.end.x, y, cut.end.y),
		Vector3(cut.position.x, y, cut.end.y))

## The stones on a ring's rim, each eight corners (Mesher.hexa()): STONES_LEAST to STONES_MOST of mixed size, on the ring (REACH),
## none in the gap toward the side one walks in from (-z, the way's mouth, RoomWays.mouth()).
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
	var back: float = RoomWays.size_of(anchor).y / 2.0
	if up:
		var z: float = back - 0.6
		m.rope(Vector3(0.0, h - 0.05, z), Vector3(0.0, 0.2, z))
		for i: int in range(3):
			m.slab(Vector3(0.06 * (i - 1), 0.04 + i * 0.05, z - 0.12 + 0.06 * i), Vector3(0.34, 0.05, 0.3), "rope", 0.6 * i)
		return
	var cut: Rect2 = RoomWays.hole(anchor)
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

## The arrow on the floor at the record's arrow point (RoomWays.mouth()), pointing at `target` (x, z of the way's frame: the opening,
## or a way up's piece), into `m`.
static func arrow(m: RoomWaysBuilder.Mesher, anchor: Dictionary, target: Vector2) -> void:
	var mouth: Vector3 = RoomWays.mouth(anchor)
	var from := Vector2(mouth.x, mouth.z)
	var dir: Vector2 = (target - from).normalized() if (target - from).length() > 0.01 else Vector2(0.0, 1.0)
	var side := Vector2(-dir.y, dir.x)
	var y: float = float(anchor.get(ARROW_Y, 0.0)) + ARROW_LIFT
	var tail: Vector2 = from - dir * ARROW_LENGTH * 0.5
	var neck: Vector2 = from + dir * (ARROW_LENGTH * 0.5 - ARROW_HEAD * 0.75)
	var tip: Vector2 = from + dir * ARROW_LENGTH * 0.5
	var flat: Callable = func(p: Vector2, lift: float) -> Vector3:
		return Vector3(p.x, y + lift, p.y)
	var shaft: Array[Vector3] = []
	var head: Array[Vector3] = []
	for lift: float in [-0.015, 0.015]:
		for p: Vector2 in [tail - side * ARROW_SHAFT / 2.0, neck - side * ARROW_SHAFT / 2.0, neck + side * ARROW_SHAFT / 2.0, tail + side * ARROW_SHAFT / 2.0]:
			shaft.append(flat.call(p, lift))
		for p: Vector2 in [neck - side * ARROW_HEAD / 2.0, tip - side * 0.01, tip + side * 0.01, neck + side * ARROW_HEAD / 2.0]:
			head.append(flat.call(p, lift))
	m.hexa(shaft, ARROW_STUFF)
	m.hexa(head, ARROW_STUFF)

## Where the arrow of way `direction` points (x, z of the way's frame): a way down's opening, a way up's piece.
static func arrow_target(anchor: Dictionary, direction: String) -> Vector2:
	if direction == "down":
		return RoomWays.hole(anchor).get_center()
	var stand: Vector2 = RoomWays.stand(anchor, direction)
	return stand if stand != Vector2.ZERO else RoomWays.footprint(anchor).get_center()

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
		view.mesh = builder.commit()
		view.material_override = WayMaterial.plain(Color.WHITE, WayMaterial.STONE) if part[1] == "Stones" else OpeningDark.fan(WayPalette.STONE)
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
