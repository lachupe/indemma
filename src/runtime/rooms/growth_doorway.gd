class_name GrowthDoorway
extends RefCounted
## A door of growth on a side of open country (the record's leaf "thicket" or "branches": bushes, a hedge, a thicket, brush,
## branches), built by RoomDoors.build_doorway() where no wall stands (FIX.247; the user, 2026-10-21: "what is up with
## the vegetation exits and doors, they are like small bushie in the middle and even nothing on the sides. This does
## not look like a door, really").
##
## It was two halves of the hedgerow's low scrub, under a unit tall in a gap of 2.6, and the band either side thinned
## and lowered to a third towards the way (RoomBands.band_open(), over BAND_THIN): a small bush alone in a dip of the
## hedge. Now:
## - the flanks: the growth stands thick and tall either side of the gap, from its edge out over the stretch where the
##   band thins (FLANK_REACH), two masses a side, the inner one the tallest (a gatepost of growth), across the edge into
##   both rooms; they stay when the door opens;
## - the leaf closing the gap, as the name says (the record's `growth`): more of the same growth, two tall
##   masses that part like branches pushed aside (RoomDoors.hang_growth_leaves()), or for a door named branches, twigs
##   or sticks, cut branches laid across the gap in two heaps that part the same way;
## - as tall as the rooms' words make the growth there (twice as tall as a man, 105399; thinner here, 104185), thorny
##   pieces where they speak of thorns, a wood's darker pieces where either room is forest.
## What it was read from is kept on the DoorFrame (meta "growth_look") and shown in the room's dossier.
## Everything is seeded by the edge and laid out from the same end of the side, so both rooms build the same doorway.

## How tall the flanks stand (the inner, the outer a little lower), times the words' `tall`.
const FLANK_HEIGHT := Vector2(3.3, 2.7)
## How far along the side from the gap's middle the flanks reach: the band's thinned stretch past the door's gap
## (RoomBands.BAND_DOOR_GAP + BAND_THIN) and a little over.
const FLANK_REACH: float = 5.4
## How deep across the edge a flank's mass stands, into both rooms.
const FLANK_DEPTH := Vector2(2.3, 3.0)
## How far into the ground a mass is set, so that no edge of its foot shows over a slope.
const FLANK_SINK: float = 0.2
## How tall the leaf stands, times the words' `tall` (never under 1.9): over a man's head, but well under the gateposts
## either side, so that the gap reads between them; at the flanks' height a shut leaf ran on as one hedge (the first
## captures of 2026-10-21).
const LEAF_HEIGHT: float = 2.0
## The gap: as the old clump's (RoomDoors.build_doorway()), 2.6 across, the leaf's room face and depth.
const GAP: float = 2.6
const LEAF_FACE: float = 0.65
const LEAF_DEPTH: float = 1.3
## The pieces: a hedge's, a wood's, a thorny one's (NatureKit.HEDGE_MASSES), the gateposts' taller ones; the leaf a
## tangle of the low hedge's masses, of another form than the gateposts either side.
const THORN_PIECES: Array[String] = ["hedge_bramble", "hedge_mixed", "hedge_bramble"]
const LEAF_PIECES: Array[String] = ["hedge_young", "hedge_round", "hedge_mixed"]
## Cut branches' bark, a little greyer than a fallen tree's (RoomDoors.LOG_BARK): wood that has lain out a while.
const BRANCH_BARK := Color(0.27, 0.23, 0.18)
## The branch screen's dome (hang_branch_leaves()): the share of its height its top stands at the jambs, the sticks more than
## the eight of its stack (past the jamb, the last over the top), and how far its sticks wander across the gap's depth.
const BRANCH_DOME: float = 0.7
## A secret exit's flanks, as a share of a door's (no gateposts: as tall as the barrier's core), its screen's height (times the
## words' `tall`, never under the core's least; the flanks never under it either), and its stems' girth against the barrier's (the one hint).
const SECRET_FLANK: float = 0.8
const SCREEN_HEIGHT: float = 2.6
const SCREEN_GIRTH: float = 0.75
const BRANCH_OVER: int = 3
const BRANCH_DEPTH: float = 0.6

## Builds the doorway in `frame` (the leaves, with the label) and `surface` (the flanks, in the side's wall group, fading
## with the band): returns how high over the side the label goes.
## `baked_frame`: SideDraw draws the side, its growth stands either side of the gap (FEAT.67 P2.2 S2): no flanks, the leaf alone.
## `gap`: the width of the opening the bake laid (its entrance, or the leaf size it fitted), NAN for none: the leaf spans
## leaf_width() of it, so it shuts the whole doorway (FIX.392).
static func build(view: MapRoomView, frame: Node3D, surface: Node3D, turn: Transform3D, side: int, baked_frame: bool = false,
		gap: float = NAN) -> float:
	var look: Dictionary = look_of(view, side)
	frame.set_meta("growth_look", look)
	var tall: float = float(look["tall"])
	# A secret exit (MapPresentation.secret_door()) reads as the barrier round it until it opens (WORK-PACKAGES row 18; the user,
	# 2026-10-25: "secret exit is very visible"): flanks no taller than the barrier's core, the gap closed by a screen of the
	# barrier's own growth (hang_screen_leaves()), which parts like any leaf when the door opens.
	var secret: bool = side < view.door_entries.size() and MapPresentation.secret_door(view.door_entries[side])
	var top: float = maxf(LEAF_HEIGHT * tall, 1.9) if baked_frame else build_flanks(view, surface, turn, side, look, SECRET_FLANK if secret else 1.0)
	var width: float = leaf_width(gap)
	if secret:
		hang_screen_leaves(view, frame, turn, side, tall, bool(look["thorny"]), width)
	elif str(look["style"]) == "branches":
		hang_branch_leaves(view, frame, turn, side, tall, width)
	else:
		var pool: Array[String] = THORN_PIECES if bool(look["thorny"]) else LEAF_PIECES
		var height: float = maxf(LEAF_HEIGHT * tall, 1.9)
		# In a shade away from the band's, so the leaf does not run on as the hedge either side.
		var shade: int = band_shades(view, side)[0]
		# Up to 3.4 times its width's height: the rustic bushes' masses (NatureKit.HEDGE_MASSES) are lower for their length than
		# the Kenney crowns were, and a leaf stands its full height (at least 1.9) all the same.
		RoomDoors.hang_growth_leaves(view, frame, turn, width, height, LEAF_FACE, LEAF_DEPTH, side, height, pool, 3.4,
			0 if shade >= 2 else NatureKit.HEDGE_SHADES.size() - 2)
	return top + 0.2

## The width between the jambs a leaf of growth hangs on, for an opening `gap` wide (NAN: none known): the opening, never under
## GAP; each half reaches 0.2 past the middle, so the two overlap there and the leaf stands into the growth at both jambs.
static func leaf_width(gap: float) -> float:
	return GAP if is_nan(gap) else maxf(GAP, gap)

## What the door's name and the rooms' words say of it (the record's `growth`), as the edge's door holds it
## (EdgeWays.door_on(), FEAT.141 package 2: read once, from face a, for both rooms); asked afresh only where no edge holds
## the door.
static func look_of(view: MapRoomView, side: int) -> Dictionary:
	var door: Dictionary = RoomDoors.door_of(view, side)
	if door.has("growth"):
		return door["growth"]
	return {"style": "thicket", "tall": 1.0, "thorny": false}

## Which way, +1 or -1, a world-fixed direction along the edge (east along a north or south side, south along a west or
## east one) runs in `turn`'s x, and which way out of the room (north or east of the edge) its z: the doorway is laid out
## by those, so that both rooms' copies, whose frames are turned half round, stand the same.
static func runs(turn: Transform3D) -> Vector2:
	var along: Vector3 = turn.basis.x
	var out: Vector3 = turn.basis.z
	return Vector2(1.0 if along.x + along.z >= 0.0 else -1.0, 1.0 if out.x - out.z >= 0.0 else -1.0)

## The flanks: on each side of the gap an inner mass from the gap's edge, the tallest, and an outer one out to
## FLANK_REACH, each one mesh of the hedgerow's (NatureKit.hedge_mesh()) in the band's shades, across the edge, on the
## ground under it. Returns the tallest top over the side's foot.
static func build_flanks(view: MapRoomView, surface: Node3D, turn: Transform3D, side: int, look: Dictionary, rise: float = 1.0) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":growth-door").hash()
	var run: Vector2 = runs(turn)
	var wooded: bool = false
	if view._catalogue != null:
		var lands: Array[String] = [view.terrain]
		for other: Variant in view._catalogue.layout.beside(view.id, side):
			lands.append(str(view._catalogue.field(str(other), "terrain", "")))
		wooded = "FOREST" in lands
	var thorny: bool = bool(look["thorny"])
	var tall: float = float(look["tall"])
	var shades: Array[int] = band_shades(view, side)
	var top: float = 0.0
	var holder := Node3D.new()
	holder.name = "GrowthDoorFlanks"
	surface.add_child(holder)
	for flank: int in range(2):
		# Counted from the same world end in both rooms (runs()): flank 0 is east or south of the gap.
		var way: float = (1.0 if flank == 0 else -1.0) * run.x
		var edge: float = GAP * 0.5 - 0.15
		for step: int in range(2):
			var inner: bool = step == 0
			var pool: Array[String] = THORN_PIECES if thorny else NatureKit.HEDGE_TALL if inner \
				else NatureKit.HEDGE_WOOD if wooded else NatureKit.HEDGE_BODY
			var piece: String = pool[rng.randi() % pool.size()]
			var mesh: Mesh = NatureKit.hedge_mesh(piece)
			var long: float = rng.randf_range(2.1, 2.5) if inner else maxf(FLANK_REACH - edge + 0.3, 1.6)
			var high: float = (FLANK_HEIGHT.x if inner else FLANK_HEIGHT.y) * rng.randf_range(0.92, 1.08) * tall
			# a secret exit's: no gatepost over the barrier, but no lower than its core
			if rise < 1.0:
				high = maxf(high * rise, GrowthBarrier.CORE_MIN_HEIGHT * minf(tall, 1.0))
			var deep: float = rng.randf_range(FLANK_DEPTH.x, FLANK_DEPTH.y) * (0.85 if tall < 1.0 else 1.0)
			var middle: float = edge + long * 0.5
			var shift: float = rng.randf_range(-0.25, 0.25) * run.y
			# Turned in the world's frame, not the side's, which the room across turns half round.
			var yaw: float = (PI if rng.randf() < 0.5 else 0.0) + rng.randf_range(-0.08, 0.08) + (0.0 if run.x > 0.0 else PI)
			edge += long - 0.5
			if mesh == null:
				continue
			var bounds: AABB = mesh.get_aabb()
			var scale := Vector3(long / maxf(bounds.size.x, 0.01), high / maxf(bounds.size.y, 0.01), deep / maxf(bounds.size.z, 0.01))
			var x: float = middle * way
			# Its foot on the lowest ground under it, along the side and across it, sunk a little, and as much taller as the
			# ground under it rises over that, so that on a slope it stands its height over the ground's middle and no edge
			# of its foot floats on the low side.
			var lowest: float = INF
			var mean: float = 0.0
			for at: Vector3 in [Vector3(x, 0.0, shift), Vector3(x - long * 0.4, 0.0, shift), Vector3(x + long * 0.4, 0.0, shift),
					Vector3(x, 0.0, shift - deep * 0.4), Vector3(x, 0.0, shift + deep * 0.4)]:
				var under: float = RoomDoors.ground_at(view, surface, turn, at)
				lowest = minf(lowest, under)
				mean += under / 5.0
			var ground: float = lowest
			scale.y *= (high + mean - lowest) / high
			high += mean - lowest
			var foot := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
			var node := MeshInstance3D.new()
			node.name = "GrowthDoorFlank"
			node.mesh = mesh
			node.transform = turn * Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(scale), Vector3(x, ground - FLANK_SINK, shift)) \
				* Transform3D(Basis(), -foot)
			var material: ShaderMaterial = RoomHedges.hedge_material(view, mesh, shades[(flank + step) % shades.size()])
			node.material_override = material
			node.set_meta("opaque_material", material)
			node.set_meta("made", "growth_flank")
			holder.add_child(node)
			top = maxf(top, ground - FLANK_SINK + high)
	return top

## A secret exit's screen (build()): in each half of the gap, from its jamb toward the middle, two masses of the barrier's core
## (GrowthBarrier.CORE_POOL, the band's shade, SCREEN_HEIGHT) and stems leaning across them as the barrier's do (a pair crossing,
## a single leaning back toward the jamb into the growth beside), a little thinner than the barrier's (SCREEN_GIRTH: the one
## hint); each half one mesh, hung as the growth's halves are ("DoorLeaf" on the +X jamb, "DoorLeafB" on the -X one,
## RoomDoors.hang_leaf()), so DoorState parts them when the door opens and closes them again.
static func hang_screen_leaves(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, tall: float, thorny: bool,
		gap: float = GAP) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":screen").hash()
	var wooded: bool = view.terrain == "FOREST"
	var pool: Array = GrowthBarrier.CORE_POOL["thicket" if thorny or not wooded else "forest"]
	var shade: int = band_shades(view, side)[0]
	var stem: Mesh = GrowthStems.mesh("stem", rng.randi() % GrowthStems.VARIANTS)
	var stem_material: ShaderMaterial = view.shaded_material(stem, RoomBorders.WHITE_SHADE)
	var reach: float = gap * 0.5 + 0.35
	var high: float = maxf(SCREEN_HEIGHT * tall, GrowthBarrier.CORE_MIN_HEIGHT)
	for i: int in range(2):
		var inward: float = -1.0 if i == 0 else 1.0
		var heap := ArrayMesh.new()
		for k: int in range(2):
			var mesh: Mesh = NatureKit.hedge_mesh(str(pool[rng.randi() % pool.size()]))
			var wide: float = reach * rng.randf_range(0.7, 0.85)
			var tall_here: float = high * rng.randf_range(0.95, 1.12)
			var at := Vector3(inward * reach * (0.3 if k == 0 else 0.72) + rng.randf_range(-0.1, 0.1), -0.15, rng.randf_range(-0.15, 0.15))
			var yaw: float = rng.randf_range(-0.4, 0.4) + (PI if rng.randf() < 0.5 else 0.0)
			if mesh == null:
				continue
			var box: AABB = mesh.get_aabb()
			var stretch := Vector3(wide / maxf(box.size.x, 0.01), tall_here / maxf(box.size.y, 0.01), 1.1 / maxf(box.size.z, 0.01))
			RoomDoors.append_mesh(heap, mesh, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(stretch), at)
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
			RoomDoors.append_mesh(heap, stem, Transform3D(Basis(Quaternion(Vector3.UP, dir)) * Basis(Vector3.UP, rng.randf_range(0.0, TAU))
				* Basis.from_scale(Vector3(SCREEN_GIRTH, 1.0, SCREEN_GIRTH) * length), Vector3(float(each[0]), -0.1, float(each[2]))), stem_material)
		var leaf := MeshInstance3D.new()
		leaf.name = "DoorLeaf" if i == 0 else "DoorLeafB"
		leaf.mesh = heap
		leaf.set_meta("made", "growth")
		holder.add_child(leaf)
		var jamb: float = gap * 0.5 if i == 0 else -gap * 0.5
		var ground: float = RoomDoors.ground_at(view, holder, turn, Vector3(jamb * 0.5, 0.0, 0.0))
		RoomDoors.hang_leaf(view, leaf, turn, Vector3.DOWN if i == 0 else Vector3.UP, Vector3(jamb, ground, 0.0), Vector3.ONE,
			Transform3D.IDENTITY, RoomDoors.GROWTH_PART)

## The band's two shades on this edge (RoomBands.build_band()): the doorway is of the same growth.
static func band_shades(view: MapRoomView, side: int) -> Array[int]:
	var looks := RandomNumberGenerator.new()
	looks.seed = (view.edge_key(side) + ":hedge:band:looks").hash()
	var cell: Vector3i = view.piece_cell()
	var normal: Vector3 = view.normals[side]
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
	rng.seed = (view.edge_key(side) + ":branches").hash()
	var bark: ShaderMaterial = Palette.shade(null, BRANCH_BARK, 1.0, 0.0, Palette.DETAIL_NONE)
	var high: float = maxf(2.3 * tall, 1.9)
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
			RoomDoors.append_mesh(heap, stick, Transform3D(Basis(Quaternion(Vector3.UP, aim)), from + aim * stick.height * 0.5), bark)
			# A twig off it.
			var twig := ShapeLibrary.make_cylinder(0.025, 0.01, rng.randf_range(0.5, 0.9), 4, 1)
			var off: Vector3 = (aim + Vector3(0.0, rng.randf_range(0.6, 1.2), rng.randf_range(-0.6, 0.6))).normalized()
			var on: Vector3 = from + aim * stick.height * rng.randf_range(0.4, 0.8)
			RoomDoors.append_mesh(heap, twig, Transform3D(Basis(Quaternion(Vector3.UP, off)), on + off * twig.height * 0.5), bark)
		# Two leaning up the gap, holding the heap.
		for k: int in range(2):
			var stake := ShapeLibrary.make_cylinder(rng.randf_range(0.06, 0.09), 0.03, high * rng.randf_range(1.0, 1.15), 5, 1)
			var lean := Vector3(-inward * rng.randf_range(0.15, 0.35), 1.0, rng.randf_range(-0.15, 0.15)).normalized()
			var foot := Vector3(inward * reach * rng.randf_range(0.45, 0.8), -0.1, (0.25 if k == 0 else -0.25))
			RoomDoors.append_mesh(heap, stake, Transform3D(Basis(Quaternion(Vector3.UP, lean)), foot + lean * stake.height * 0.5), bark)
		# Leafy sprigs still on the cut wood, in the hedge's darker shades.
		for k: int in range(2):
			var sprig: Mesh = NatureKit.hedge_mesh(NatureKit.HEDGE_SCRUB[rng.randi() % NatureKit.HEDGE_SCRUB.size()])
			if sprig == null:
				continue
			var box: AABB = sprig.get_aabb()
			var wide: float = rng.randf_range(0.9, 1.3)
			var s: float = wide / maxf(maxf(box.size.x, box.size.z), 0.01)
			var at := Vector3(inward * reach * rng.randf_range(0.3, 0.8), high * rng.randf_range(0.25, 0.7), rng.randf_range(-0.3, 0.3))
			RoomDoors.append_mesh(heap, sprig, Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * 1.4, s)), at)
				* Transform3D(Basis(), -box.get_center()), RoomHedges.hedge_material(view, sprig, NatureKit.HEDGE_SHADES.size() - 1 - k))
		var leaf := MeshInstance3D.new()
		leaf.name = "DoorLeaf" if i == 0 else "DoorLeafB"
		leaf.mesh = heap
		leaf.set_meta("made", "growth")
		holder.add_child(leaf)
		var jamb: float = gap * 0.5 if i == 0 else -gap * 0.5
		var ground: float = RoomDoors.ground_at(view, holder, turn, Vector3(jamb * 0.5, 0.0, 0.0))
		RoomDoors.hang_leaf(view, leaf, turn, Vector3.DOWN if i == 0 else Vector3.UP, Vector3(jamb, ground, 0.0), Vector3.ONE,
			Transform3D.IDENTITY, RoomDoors.GROWTH_PART)
