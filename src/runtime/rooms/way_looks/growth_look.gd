class_name WayGrowthLook
extends RefCounted
## WayObject's looks of a leaf of growth (the row's leaf "thicket", "branches"; a burrow's brush): the old GrowthDoorway and
## RoomDoors.hang_growth_leaves(), brought back inside the one drawer (FIX.794 slice 2d, Caves: "no look is lost"). Only WayObject's
## looks (WayLooks) call it. FIX.247 (the user, 2026-10-21): a door of growth reads as a door, not "a small bushie in the middle".
## Everything is seeded by the edge, so both rooms build the same.

## How tall a door of growth stands at least (hang_growth_leaves()).
const HEIGHT_LEAST: float = 2.6
## How far each half of a door of growth bends aside opening: square, clearing the way (FIX.392).
const PART: float = PI / 2.0
## The gap: as the old clump's (RoomDoors.build_doorway()), 2.6 across, the leaf's room face and depth.
const GAP: float = 2.6
const LEAF_FACE: float = 0.65
const LEAF_DEPTH: float = 1.3
## The pieces: a hedge's, a wood's, a thorny one's (NatureKit.HEDGE_MASSES), the gateposts' taller ones; the leaf a
## tangle of the low hedge's masses, of another form than the gateposts either side.
const THORN_PIECES: Array[String] = ["hedge_bramble", "hedge_mixed", "hedge_bramble"]
const LEAF_PIECES: Array[String] = ["hedge_young", "hedge_round", "hedge_mixed"]
## Cut branches' bark, a little greyer than a fallen tree's (RoomDoors.LOG_BARK): wood that has lain out a while.
## A heap of cut branches' height for a `tall` of one (hang_branch_leaves()).
const BRANCH_HEIGHT: float = 2.3
const BRANCH_BARK := Color(0.27, 0.23, 0.18)
## The branch screen's dome (hang_branch_leaves()): the share of its height its top stands at the jambs, the sticks more than
## the eight of its stack (past the jamb, the last over the top), and how far its sticks wander across the gap's depth.
const BRANCH_DOME: float = 0.7
const SCREEN_HEIGHT: float = 2.6
const SCREEN_GIRTH: float = 0.75
const BRANCH_OVER: int = 3
const BRANCH_DEPTH: float = 0.6

## The leaf of growth in the window (WayObject's look of a leaf "thicket"; FIX.794 slice 2d): the side's own growth stands either
## side of it (the bake draws the side), so the leaf alone, `gap` wide and `height` tall (the row's leaf.size). A secret (`secret`) is
## the barrier's screen (hang_screen_leaves()); else two masses of the hedge's growth, or for a door the words call branches the cut
## branches (hang_branch_leaves()).
static func build(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, gap: float, height: float, secret: bool,
		look: Dictionary = {}) -> void:
	if look.is_empty():
		look = look_of({})
	holder.set_meta("growth_look", look)
	var width: float = leaf_width(gap)
	if secret:
		hang_screen_leaves(view, holder, turn, side, height / SCREEN_HEIGHT, bool(look["thorny"]), width)
	elif str(look["style"]) == "branches":
		hang_branch_leaves(view, holder, turn, side, height / BRANCH_HEIGHT, width)
	else:
		var pool: Array[String] = THORN_PIECES if bool(look["thorny"]) else LEAF_PIECES
		var high: float = maxf(height, 1.9)
		# In a shade away from the band's, so the leaf does not run on as the hedge either side.
		var shade: int = band_shades(WayLookSide.of(view, holder, side))[0]
		# Up to 3.4 times its width's height: the rustic bushes' masses (NatureKit.HEDGE_MASSES) are lower for their length than
		# the Kenney crowns were, and a leaf stands its full height (at least 1.9) all the same.
		hang_growth_leaves(view, holder, turn, width, high, LEAF_FACE, LEAF_DEPTH, side, high, pool, 3.4,
			0 if shade >= 2 else NatureKit.HEDGE_SHADES.size() - 2)

## The width between the jambs a leaf of growth hangs on, for an opening `gap` wide (the row's leaf.size; NAN: none known): each half
## reaches 0.2 past the middle, so the two overlap there and the leaf stands into the growth at both jambs.
static func leaf_width(gap: float) -> float:
	return GAP if is_nan(gap) else gap

## What the door's name and the rooms' words say of it, as the row carries it (the leaf's `growth`: style, tall, thorny; WaySides.leaf_details());
## a thicket where the row names none.
static func look_of(leaf: Dictionary) -> Dictionary:
	if leaf.get("growth") is Dictionary:
		var growth: Dictionary = leaf["growth"]
		return {"style": str(growth.get("style", "thicket")), "tall": float(growth.get("tall", 1.0)), "thorny": bool(growth.get("thorny", false))}
	return {"style": "thicket", "tall": 1.0, "thorny": false}

## A secret exit's screen (build()): in each half of the gap, from its jamb toward the middle, two masses of the barrier's core
## (GrowthBarrier.CORE_POOL, the band's shade, SCREEN_HEIGHT) and stems leaning across them as the barrier's do (a pair crossing,
## a single leaning back toward the jamb into the growth beside), a little thinner than the barrier's (SCREEN_GIRTH: the one
## hint); each half one mesh, hung as the growth's halves are ("DoorLeaf" on the +X jamb, "DoorLeafB" on the -X one,
## WayLid.hang_leaf()), so DoorState parts them when the door opens and closes them again.
static func hang_screen_leaves(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, tall: float, thorny: bool,
		gap: float = GAP) -> void:
	var rng := RandomNumberGenerator.new()
	var seen: WayLookSide = WayLookSide.of(view, holder, side)
	rng.seed = (seen.edge + ":screen").hash()
	var wooded: bool = seen.terrain == "FOREST"
	var pool: Array = GrowthBarrier.CORE_POOL["thicket" if thorny or not wooded else "forest"]
	var shade: int = band_shades(seen)[0]
	var stem: Mesh = GrowthStems.mesh("stem", rng.randi() % GrowthStems.VARIANTS)
	var stem_material: ShaderMaterial = view.shaded_material(stem, RoomBorders.WHITE_SHADE)
	var reach: float = gap * 0.5 + 0.35
	var high: float = maxf(SCREEN_HEIGHT * tall, GrowthBarrier.CORE_MIN_HEIGHT)
	for i: int in range(2):
		var inward: float = -1.0 if i == 0 else 1.0
		var heap := ArrayMesh.new()
		for k: int in range(2):
			var mesh: Mesh = NatureMeshes.hedge_mesh(str(pool[rng.randi() % pool.size()]))
			var wide: float = reach * rng.randf_range(0.7, 0.85)
			var tall_here: float = high * rng.randf_range(0.95, 1.12)
			var at := Vector3(inward * reach * (0.3 if k == 0 else 0.72) + rng.randf_range(-0.1, 0.1), -0.15, rng.randf_range(-0.15, 0.15))
			var yaw: float = rng.randf_range(-0.4, 0.4) + (PI if rng.randf() < 0.5 else 0.0)
			if mesh == null:
				continue
			var box: AABB = mesh.get_aabb()
			var stretch := Vector3(wide / maxf(box.size.x, 0.01), tall_here / maxf(box.size.y, 0.01), 1.1 / maxf(box.size.z, 0.01))
			WayLooks.append_mesh(heap, mesh, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(stretch), at)
				* Transform3D(Basis(), -Vector3(box.get_center().x, box.position.y, box.get_center().z)), RoomHedges.hedge_material(view, mesh, shade))
		# Stems as the barrier's: a pair crossing at about half their height over the half, a single leaning back into the growth.
		var lean_a: float = rng.randf_range(GrowthBarrier.STEM_LEAN.x + 0.1, GrowthBarrier.STEM_LEAN.y)
		var lean_b: float = rng.randf_range(GrowthBarrier.STEM_LEAN.x + 0.1, GrowthBarrier.STEM_LEAN.y)
		var length: float = high * rng.randf_range(1.1, 1.3)
		var cross: float = rng.randf_range(GrowthBarrier.CROSS.x, GrowthBarrier.CROSS.y) * length * 0.9
		var middle: float = inward * reach * rng.randf_range(0.4, 0.6)
		var apart: float = cross * (tan(lean_a) + tan(lean_b))
		var stems: Array[Array] = [[middle - apart * 0.5, lean_a, 0.35], [middle + apart * 0.5, -lean_b, -0.35],
			[inward * reach * 0.9, -inward * rng.randf_range(GrowthBarrier.STEM_LEAN.x, GrowthBarrier.STEM_LEAN.y), 0.1]]
		for each: Array in stems:
			var dir: Vector3 = GrowthBarrier.lean_dir(float(each[1]), rng.randf_range(-0.12, 0.12))
			WayLooks.append_mesh(heap, stem, Transform3D(Basis(Quaternion(Vector3.UP, dir)) * Basis(Vector3.UP, rng.randf_range(0.0, TAU))
				* Basis.from_scale(Vector3(SCREEN_GIRTH, 1.0, SCREEN_GIRTH) * length), Vector3(float(each[0]), -0.1, float(each[2]))), stem_material)
		var leaf := MeshInstance3D.new()
		leaf.name = WayLooks.PIECE if i == 0 else WayLooks.PIECE_B
		leaf.mesh = heap
		leaf.set_meta("made", "growth")
		holder.add_child(leaf)
		var jamb: float = gap * 0.5 if i == 0 else -gap * 0.5
		var ground: float = RoomDoors.ground_at(view, holder, turn, Vector3(jamb * 0.5, 0.0, 0.0))
		WayLid.hang_leaf(view, leaf, turn, Vector3.DOWN if i == 0 else Vector3.UP, Vector3(jamb, ground, 0.0), Vector3.ONE,
			Transform3D.IDENTITY, WayGrowthLook.PART)

## The band's two shades on this edge: the doorway is of the same growth.
static func band_shades(seen: WayLookSide) -> Array[int]:
	var looks := RandomNumberGenerator.new()
	looks.seed = (seen.edge + ":hedge:band:looks").hash()
	var cell: Vector3i = seen.cell
	var normal: Vector3 = seen.normal
	var spot := Vector2(cell.x * Grid.SIZE, -cell.y * Grid.SIZE) + Vector2(normal.x, normal.z) * Grid.SIZE * 0.5
	var shade: int = RoomHedges.hedge_shade(spot, looks)
	return [shade, clampi(shade + (1 if looks.randf() < 0.5 else -1), 0, NatureKit.HEDGE_SHADES.size() - 1)]

## A door of cut branches (the record's `growth` style "branches"): two heaps of them laid across the gap from either
## jamb, crossing and leaning over each other up to a man's height and more, a few leafy sprigs still on them, each heap
## hung as the growth's halves are ("DoorLeaf" on the +X jamb, "DoorLeafB" on the -X one), so they part when the door
## opens.
## `gap` is the opening's width: GAP in open country, an arch's in a wall (RoomDoors.hang_arch_leaf(), MAPEDIT.133).
static func hang_branch_leaves(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, tall: float, gap: float = GAP) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (WayLookSide.of(view, holder, side).edge + ":branches").hash()
	var bark: ShaderMaterial = Palette.shade(null, BRANCH_BARK, 1.0, 0.0, Palette.DETAIL_NONE)
	var high: float = maxf(BRANCH_HEIGHT * tall, 1.9)
	var reach: float = gap * 0.5 + 0.35
	for i: int in range(2):
		var inward: float = -1.0 if i == 0 else 1.0
		var heap := ArrayMesh.new()
		# Laid across: from the jamb towards and past the middle, rising and falling, stacked up the gap under a dome (the user,
		# 2026-10-23, on the screen: "looks great. May be just a bit less square"): the higher a stick lies, the nearer the middle it
		# starts (BRANCH_DOME), so the heap's shoulder falls to the jamb; a few start outside the jamb (BRANCH_OVER) and one lies
		# over the top, the depth wandering BRANCH_DEPTH either way.
		for k: int in range(8 + BRANCH_OVER):
			var over: bool = k >= 8
			var stick := ShapeLibrary.make_cylinder(rng.randf_range(0.05, 0.1), 0.025, rng.randf_range(reach * 1.0, reach * 1.35), 5, 1)
			var climb: float = rng.randf_range(-0.45, 0.45)
			var aim := Vector3(inward * cos(climb), sin(climb), rng.randf_range(-0.35, 0.35)).normalized()
			var up: float = (float(k) + rng.randf_range(0.1, 0.9)) / 8.0
			var start: float = rng.randf_range(-0.2, 0.15)
			var outside: float = rng.randf_range(0.3, 0.8)
			if over:
				# past the jamb low down, or (the last) over the dome's top near the middle
				up = rng.randf_range(1.0, 1.1) if k == 8 + BRANCH_OVER - 1 else up * 0.3
				start = reach * 0.55 if k == 8 + BRANCH_OVER - 1 else -outside
			elif up > BRANCH_DOME:
				# the dome: a top line falling from the middle to BRANCH_DOME of the height at the jamb
				var room: float = sqrt(maxf(0.0, 1.0 - (up - BRANCH_DOME) / (1.0 - BRANCH_DOME)))
				start = maxf(start, reach * (1.0 - room))
			var from := Vector3(inward * start, high * up, rng.randf_range(-BRANCH_DEPTH, BRANCH_DEPTH))
			WayLooks.append_mesh(heap, stick, Transform3D(Basis(Quaternion(Vector3.UP, aim)), from + aim * stick.height * 0.5), bark)
			# A twig off it.
			var twig := ShapeLibrary.make_cylinder(0.025, 0.01, rng.randf_range(0.5, 0.9), 4, 1)
			var off: Vector3 = (aim + Vector3(0.0, rng.randf_range(0.6, 1.2), rng.randf_range(-0.6, 0.6))).normalized()
			var on: Vector3 = from + aim * stick.height * rng.randf_range(0.4, 0.8)
			WayLooks.append_mesh(heap, twig, Transform3D(Basis(Quaternion(Vector3.UP, off)), on + off * twig.height * 0.5), bark)
		# Two leaning up the gap, holding the heap.
		for k: int in range(2):
			var stake := ShapeLibrary.make_cylinder(rng.randf_range(0.06, 0.09), 0.03, high * rng.randf_range(1.0, 1.15), 5, 1)
			var lean := Vector3(-inward * rng.randf_range(0.15, 0.35), 1.0, rng.randf_range(-0.15, 0.15)).normalized()
			var foot := Vector3(inward * reach * rng.randf_range(0.45, 0.8), -0.1, (0.25 if k == 0 else -0.25))
			WayLooks.append_mesh(heap, stake, Transform3D(Basis(Quaternion(Vector3.UP, lean)), foot + lean * stake.height * 0.5), bark)
		# Leafy sprigs still on the cut wood, in the hedge's darker shades.
		for k: int in range(2):
			var sprig: Mesh = NatureMeshes.hedge_mesh(NatureKit.HEDGE_SCRUB[rng.randi() % NatureKit.HEDGE_SCRUB.size()])
			if sprig == null:
				continue
			var box: AABB = sprig.get_aabb()
			var wide: float = rng.randf_range(0.9, 1.3)
			var s: float = wide / maxf(maxf(box.size.x, box.size.z), 0.01)
			var at := Vector3(inward * reach * rng.randf_range(0.3, 0.8), high * rng.randf_range(0.25, 0.7), rng.randf_range(-0.3, 0.3))
			WayLooks.append_mesh(heap, sprig, Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * 1.4, s)), at)
				* Transform3D(Basis(), -box.get_center()), RoomHedges.hedge_material(view, sprig, NatureKit.HEDGE_SHADES.size() - 1 - k))
		var leaf := MeshInstance3D.new()
		leaf.name = WayLooks.PIECE if i == 0 else WayLooks.PIECE_B
		leaf.mesh = heap
		leaf.set_meta("made", "growth")
		holder.add_child(leaf)
		var jamb: float = gap * 0.5 if i == 0 else -gap * 0.5
		var ground: float = RoomDoors.ground_at(view, holder, turn, Vector3(jamb * 0.5, 0.0, 0.0))
		WayLid.hang_leaf(view, leaf, turn, Vector3.DOWN if i == 0 else Vector3.UP, Vector3(jamb, ground, 0.0), Vector3.ONE,
			Transform3D.IDENTITY, WayGrowthLook.PART)

## A door of growth (the record's leaf for "growth"): two halves of a hedgerow's scrub, each
## as tall as the gap and about half as wide, kept near their own proportions (a single bush stretched across the whole
## gap read as a door-shaped bush), meeting and overlapping a little in the middle. Each turns aside about its own jamb,
## the first ("DoorLeaf") on the +X one, the second ("DoorLeafB") on the -X one the other way, so that opened they part
## like branches pushed apart, into the room or, swung away, into the room across. Seeded by the edge, so both rooms
## building the side hang the same plants.
static func hang_growth_leaves(view: MapRoomView, holder: Node3D, turn: Transform3D, width: float, height: float, face: float,
		depth: float, side: int, least: float = HEIGHT_LEAST, pool: Array[String] = NatureKit.HEDGE_SCRUB, most: float = 1.6,
		shade: int = -1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (WayLookSide.of(view, holder, side).edge + ":leaf").hash()
	var half: float = width * 0.5 + 0.2
	# Taller than a man, as the band round it is; the brush over a burrow's mouth lower (BurrowDoor.build()).
	height = maxf(height, least)
	for i: int in range(2):
		var piece: String = pool[rng.randi() % pool.size()]
		var mesh: Mesh = NatureMeshes.hedge_mesh(piece)
		if mesh == null:
			return
		var bounds: AABB = mesh.get_aabb()
		var wide: float = half / maxf(bounds.size.x, 0.01)
		# As wide as the half, and as near its own shape as reaches up the gap: its height no more than `most` times (1.6
		# for the scrub), nor less than two thirds of, what its width's scale gives it, and its depth the same. The pack's
		# bushes are about twice as wide as they are tall: scrub three times, so at 1.6 a half stood under a unit tall in
		# a gap of 2.6, "a small bushie in the middle" (FIX.247; GrowthDoorway hangs taller masses).
		var stretch := Vector3(wide, clampf(height / maxf(bounds.size.y, 0.01), wide * 0.67, wide * most),
			clampf(depth / maxf(bounds.size.z, 0.01), wide * 0.67, wide * 1.5))
		var leaf := MeshInstance3D.new()
		leaf.name = WayLooks.PIECE if i == 0 else WayLooks.PIECE_B
		leaf.mesh = mesh
		# The shade asked for (GrowthDoorway: away from the band's), else one drawn; drawn all the same, so the draws after it stay.
		var drawn: int = rng.randi_range(0, NatureKit.HEDGE_SHADES.size() - 1)
		var material: ShaderMaterial = RoomHedges.hedge_material(view, mesh, shade if shade >= 0 else drawn)
		leaf.material_override = material
		leaf.set_meta("opaque_material", material)
		leaf.set_meta("made", "growth")
		holder.add_child(leaf)
		# Hinged upright on its jamb in the middle of the gap's depth: opened, it turns aside into the room as a pair of
		# leaves would, its depth then standing half in the gap either side, which leaves the middle clear. Hinged at the
		# room's face, as a timber leaf is, a clump this thick swept its depth across the gap it opened; bent about the
		# foot of the jamb, it rose off the ground.
		var jamb: float = width * 0.5 if i == 0 else -width * 0.5
		var corner := Vector3(bounds.end.x if i == 0 else bounds.position.x, bounds.position.y, bounds.get_center().z)
		# on the ground under the half's middle (ground_at()): it stood at the side's height whatever the land did there
		var foot: float = RoomDoors.ground_at(view, holder, turn, Vector3(jamb * 0.5, 0.0, depth * 0.5 - face))
		WayLid.hang_leaf(view, leaf, turn, Vector3.DOWN if i == 0 else Vector3.UP, Vector3(jamb, foot, depth * 0.5 - face), stretch,
			Transform3D(Basis(), -corner), PART)
