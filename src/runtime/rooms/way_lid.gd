class_name WayLid
extends RefCounted
## The leaves that swing and are not a side row's (FIX.794, decision 1): a way end's lid -- the hatch over a way up or down
## (RoomExits.build_vertical_door()) and the door of a way up or down through a side's doorway (WayOpenings.hang_way_door()) -- and the
## leaves a model carries itself (HouseDoor, a gem's ring gate). How a leaf hangs, turns and swings for DoorState, moved here from
## RoomDoors. A side way's leaf and cover are WayObject's alone: nothing here hangs one on a side.


## How far a door leaf stands open, from shut in its opening.
##
## Every door is drawn shut, flush in its opening, until the game says otherwise: MUME closes
## its doors, and a door is what the player expects to find shut. DoorState opens the leaves
## of the room the body stands in from MUME's Room.Info, and this is how far they go. Not flat
## back against the wall, where from the map's height the leaf would vanish into the rock and
## nothing would say door at all.
const DOOR_SWING: float = PI * 80.0 / 180.0

## The name of the left leaf of a pair, beside "DoorLeaf", the right (hang_own_leaf()).
const PAIR_LEAF: String = "DoorLeafPair"
## How much larger than its hole a boulder plugging it is drawn, across and up (hang_clump_leaf()).
const CLUMP_FILL := Vector2(1.35, 1.15)

## What the leaves of a door on a side are called: one, or two for a door of growth that parts.
const LEAF_NAMES: Array[String] = ["DoorLeaf", "DoorLeafB"]

## The barred leaf (WallKitRule.IRON_GATE_LEAF) a door of bars hangs in any doorway, or null where the model is not installed.
static func bars_leaf() -> WallKitRule.Leaf:
	var bars: WallKitRule.Leaf = WallKitRule.leaf_from(WallKitRule.IRON_GATE_LEAF)
	return bars if bars != null and ResourceLoader.exists(bars.path) else null

## The lid of the way `direction` (up or down) of the room being built: the edge's door with its baked lid leaf, {} for none.
static func lid_of(view: MapRoomView, direction: String) -> Dictionary:
	var build: RoomBuild = view.room_build
	if build == null or build.catalogue == null or build.overlay == null:
		return {}
	return EdgeWays.lid_on(build.catalogue, build.overlay, view.id, direction)

## What a shut leaf in the arch `arch` must cover, in the leaf's frame `turn`: the opening the arch's mesh leaves
## (CaveKit.opening(), measured by rays), carried through the arch's own place and stretch, and never less than the
## arch's `clear` (what a leaf must pass to swing: WayOpening's, FIX.922; with none, the piece's own depth). The kit's numbers fell short of the openings -- a timber leaf 2.64
## by 3.35 in an arch 3.0 by 3.54, a dwarven leaf 1.38 by 2.69 in 1.56 by 3.12 -- and showed as gaps round shut doors
## (FIX.261, the user, 2026-10-23: "Door leafs leave open gaps, which are way too big"). Where the opening is arched, a
## leaf to its crown has its top corners in the stone of the arch's round.
static func shut_clear(arch: Node, turn: Transform3D, clear: Vector3) -> Vector3:
	if clear == Vector3.ZERO and arch is MeshInstance3D and (arch as MeshInstance3D).mesh != null:
		clear.z = (arch as MeshInstance3D).mesh.get_aabb().size.z * 0.5      # no record on the piece: the piece's own depth, its opening measured below
	var piece := arch as MeshInstance3D
	if piece == null:
		return clear
	var open: Dictionary = CaveKit.opening(piece.mesh)
	if open.is_empty():
		return clear
	var into: Transform3D = turn.affine_inverse() * piece.transform
	var half: float = absf((into.basis * Vector3(float(open["half"]), 0.0, 0.0)).x) + absf((into.basis * Vector3(float(open["half"]), 0.0, 0.0)).z)
	var top: float = (into * Vector3(0.0, float(open["top"]), 0.0)).y
	return Vector3(maxf(half, clear.x), maxf(top, clear.y), clear.z)

## Hangs a leaf so that it can be swung: `frame` is the side's (or the hatch's) frame, the leaf
## turns about `axis` through `hinge` by up to `open_angle`, and `offset` carries the mesh from the
## hinge to where it lies, in the mesh's own units before `stretch`. It is hung shut.
static func hang_leaf(view: MapRoomView, leaf: MeshInstance3D, frame: Transform3D, axis: Vector3, hinge: Vector3, stretch: Vector3,
		offset: Transform3D, open_angle: float) -> void:
	var door := Door.new()
	door.frame = frame
	door.axis = axis
	door.hinge = hinge
	door.stretch = stretch
	door.offset = offset
	door.open_angle = open_angle
	door.seconds = Door.SWING_SECONDS
	leaf.set_meta(Door.META, door)
	turn_leaf(view, 0.0, leaf)

## Turns a hung leaf to `angle` from shut. What a swing's tween calls on every step.
static func turn_leaf(_view: MapRoomView, angle: float, leaf: MeshInstance3D) -> void:
	# Swung away (set_door_open()), it turns the other way about its edge on the far face of its place shut
	# (Door.transform_at()).
	var door: Door = Door.of(leaf)
	door.angle = angle
	leaf.transform = door.transform_at(angle)

## Where a leaf on a side turns about when it swings away, into the room across (set_door_open()): the hinge's
## jamb, on the other face of all the leaf takes up shut -- its own mesh and what stands on it, a bookcase -- so
## that the leaf turns out of the far face as it turns out of the near one. A timber leaf hinged at its room face
## turns about its far face; a slab of the wall hinged at its far face, so that its thickness goes into the jamb,
## turns about its room face, and its thickness goes into the jamb the other way.
static func away_hinge(_view: MapRoomView, leaf: MeshInstance3D) -> Vector3:
	var door: Door = Door.of(leaf)
	var hinge: Vector3 = door.hinge
	var shut: Transform3D = door.shut_transform()
	var bounds: AABB = shut * leaf_bounds(leaf, Transform3D.IDENTITY)
	return Vector3(hinge.x, hinge.y, bounds.position.z + bounds.end.z - hinge.z)

## The bounds of a leaf and everything standing on it, in the frame `local` carries the leaf's own into.
static func leaf_bounds(node: Node3D, local: Transform3D) -> AABB:
	var bounds := AABB()
	var started: bool = false
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		bounds = local * (node as MeshInstance3D).mesh.get_aabb()
		started = true
	for child: Node in node.get_children():
		if child is Node3D:
			var inner: AABB = leaf_bounds(child as Node3D, local * (child as Node3D).transform)
			if inner.has_volume():
				bounds = inner if not started else bounds.merge(inner)
				started = true
	return bounds

## Where the door of `view` in `direction` is drawn: [view, direction] itself, but for a side whose copy the window freed
## (RoomSides.free_side(), ARCH.15): the copy that stands across it, [that room's view, its direction back], where its window draws one.
## A door's state is a fact of the edge, whichever room built the copy shown.
static func edge_copy(view: MapRoomView, direction: String) -> Array:
	var side: int = Grid.SIDES.find(direction)
	if side < 0 or not view.freed_sides.has(side):
		return [view, direction]
	var window: Node = view.get_parent()
	var views: Variant = window.get("views") if window != null else null
	var catalogue: MapCatalogue = window.get("catalogue") as MapCatalogue if window != null else null
	if not views is Dictionary or catalogue == null or (views as Dictionary).get(view.id) != view:
		return [view, direction]
	var back: int = (side + 2) % 4
	for candidate: String in catalogue.layout.beside(view.id, side):
		var other: MapRoomView = (views as Dictionary).get(candidate) as MapRoomView
		if other != null and not other.freed_sides.has(back):
			return [other, Grid.SIDES[back]]
	return [view, direction]

## The leaves of the door in one direction: the doorway's on a side (and a gem's gate the way passes), the hatch's up or down; [] for none.
static func door_leaves(view: MapRoomView, direction: String) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	var side: int = Grid.SIDES.find(direction)
	var candidates: Array[Node] = []
	if side >= 0:
		# On a side only what a model carries itself: a gem's ring gate (GemStand.hang_gates()) and a house model's own leaves.
		for leaf_name: String in LEAF_NAMES:
			candidates.append(view.get_node_or_null(Door.GEM_GATE + direction + "/" + leaf_name))
		candidates.append_array(HouseDoor.leaves_of(view, direction))
	elif direction in ["up", "down"]:
		candidates.append(view.get_node_or_null("Hatch_%s/DoorLeaf" % direction))
		# The door of a way on a side, up the face to a raised room beside or down it: hung in the doorway the way
		# builds, named WayDoor_<direction>_<side> (WayOpenings.hang_way_door()). A door state for the way opens it.
		for group: Node3D in view.wall_groups:
			for child: Node in group.get_children():
				if str(child.name).begins_with("WayDoor_%s_" % direction):
					candidates.append(child)
	for candidate: Node in candidates:
		if candidate is MeshInstance3D and Door.of(candidate) != null:
			found.append(candidate as MeshInstance3D)
	return found

## Opens or shuts the door in one direction, swinging it over Door.SWING_SECONDS when `animate`,
## or putting it there at once. A swing under way is taken over from where it has got to. False
## when this room has no door there.
##
## Nothing runs while a door stands still: a swing is one tween, which ends with it.
##
## `away`: a door on a side opens into the room across, away from this room, as a door pushed open from here
## (away_hinge()); DoorState asks it of the body's room, so that a door swings away from the character in both
## rooms' copies of it (TODO 3.3). Set as it opens and kept while it shuts. A hanging, which lifts into its own
## room, and a hatch, which lifts, ignore it. A DELAYED door's leaf takes longer (slow_leaves()).
static func set_door_open(view: MapRoomView, direction: String, open: bool, animate: bool = true, away: bool = false) -> bool:
	# A door's state is the edge's: on a side whose copy the window freed (RoomSides.free_side(), ARCH.15) it is drawn on the copy shown,
	# from that room, where swinging away from the body is swinging into it, so `away` turns over.
	var copy: Array = edge_copy(view, direction)
	if copy[0] != view:
		return set_door_open(copy[0], copy[1], open, animate, not away)
	var leaves: Array[MeshInstance3D] = door_leaves(view, direction)
	for leaf: MeshInstance3D in leaves:
		var door: Door = Door.of(leaf)
		var open_angle: float = door.open_angle
		var target: float = open_angle if open else 0.0
		if door.tween != null:
			if door.tween.is_valid():
				door.tween.kill()
			door.tween = null
		door.open = open
		var from: float = door.angle
		# A leaf that turns about an upright hinge: DOWN, UP for the left of a pair, which is mirrored (hang_own_leaf()), and
		# the second half of a door of growth or a rolled boulder (docs/current/room-rendering.md, "Doors").
		if open and absf(door.axis.y) > 0.99 and away != door.away and not door.fixed:
			if away and not door.has_away_hinge:
				door.away_hinge = away_hinge(view, leaf)
				door.has_away_hinge = true
			# Turning the other way from where it stands: through shut, at once, which a swing under way the other
			# way only is when the body has changed rooms.
			door.away = away
			from = 0.0
		if not animate or not view.is_inside_tree() or is_equal_approx(from, target):
			turn_leaf(view, target, leaf)
			continue
		var swing: Tween = view.create_tween()
		swing.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		swing.tween_method(func(angle: float) -> void: turn_leaf(view, angle, leaf), from, target, door.seconds * absf(target - from) / open_angle)
		door.tween = swing
	return not leaves.is_empty()

## Marks every leaf hung directly in these nodes as a DELAYED door's (Door.DELAYED_SWING_SECONDS).
static func slow_leaves(holders: Array) -> void:
	for holder: Variant in holders:
		if not holder is Node3D:
			continue
		for child: Node in (holder as Node3D).get_children():
			if child is MeshInstance3D and Door.of(child) != null:
				Door.of(child).seconds = Door.DELAYED_SWING_SECONDS

## Whether the door in one direction is drawn open, or swinging open.
static func door_open(view: MapRoomView, direction: String) -> bool:
	# The copy shown where this room's was freed (edge_copy()).
	var copy: Array = edge_copy(view, direction)
	if copy[0] != view:
		return door_open(copy[0], copy[1])
	for leaf: MeshInstance3D in door_leaves(view, direction):
		return Door.of(leaf).open
	return false

## The kit's own leaf, in the kit's arch.
##
## The leaf is modelled three units by 3.6, wider and taller than the arch's clear opening of
## 2.7 by 3.41, which is the rebate a shut door rests on; open, it has to have come through
## that opening, so it is cut to it. Thinned to half, as a leaf standing free reads as a slab at
## the kit's thickness.
## A secret door is the same leaf in grey stone: a piece of the wall that turns. Hinged on the
## +X jamb of the side's frame; the leaf reaches from there along -X, as the kit models it.
## In a cave's mouth it hangs in the hole of the rock, cut to what that leaves clear (`clear`, as
## WayOpening gives it: half the width, the leaf's top, and half the depth).
static func hang_kit_leaf(view: MapRoomView, surface: Node3D, turn: Transform3D, secret: bool,
		clear: Vector3, own_colour: bool = false) -> void:
	var mesh: Mesh = CaveKit.door_leaf()
	# Shut, jamb to jamb and up to the crown of the opening (shut_clear()): a rebate's width of gap at every edge showed as
	# a lit slot round the door (FIX.261); an arched opening's round keeps the leaf's top corners in its stone.
	var width: float = 2.0 * clear.x
	var stretch := Vector3(width / CaveKit.LEAF_WIDTH, clear.y / CaveKit.LEAF_HEIGHT, 0.5)
	# Hinged on the jamb at the room's face of the arch, at the corner of the leaf's room face, so
	# that shut it lies in the mouth of the opening and open it turns into the room, its thickness
	# towards the middle of the way.
	var hinge := Vector3(clear.x, 0.0, -clear.z)
	# Warmed a little, so a timber door is not the same grey as the arch round it. Warmed
	# rather than given more of the pack's own colour: seen edge on, what shows of the leaf is
	# its iron banding, which the pack colours lavender.
	var source := mesh.surface_get_material(0) as StandardMaterial3D
	var material: ShaderMaterial = Palette.shade(source, view.kit_tint * Color(1.0, 0.88, 0.74), view.kit_saturation)
	if secret:
		material = Palette.shade(source, (WallKitRule.OWN_COLOUR if own_colour else view.kit_tint) * Color(0.74, 0.80, 0.80), 0.0)
	var leaf := MeshInstance3D.new()
	leaf.name = "DoorLeaf"
	leaf.mesh = mesh
	leaf.material_override = material
	leaf.set_meta("opaque_material", material)
	surface.add_child(leaf)
	# The mesh is centred on its thickness; carried out by half of it, its room face is on the hinge.
	hang_leaf(view, leaf, turn, Vector3.DOWN, hinge, stretch,
		Transform3D(Basis(), Vector3(0.0, 0.0, CaveKit.LEAF_THICKNESS / 2.0)), DOOR_SWING)

## A wall kit's own leaf (WallKitRule.leaf_of(): `own`, its mesh `mesh`, CaveKit.kit_leaf()), filling the opening `clear`
## (shut_clear()), its foot on the floor and its room face at the room's face of the opening, hinged at its outer edge
## there as the shared leaf is (hang_kit_leaf()), so that it swings the same.
## A pair is two: the model as the right leaf ("DoorLeaf"), hinged on the +X jamb, and mirrored as the left
## (PAIR_LEAF), hinged on the -X jamb, turning the other way about its hinge so that both swing into the room; they
## meet in the middle.
##
## Placed by the mesh's own bounds, stretched on each axis to the opening (a single leaf far out of its shape for it hangs
## as a pair). A model whose bounds are not the `size` its entry says is warned of. Its own colours, as the kit's pieces keep theirs (MapRoomView.kit_material()); a secret door is
## the same leaf greyed, as hang_kit_leaf()'s is.
static func hang_own_leaf(view: MapRoomView, surface: Node3D, turn: Transform3D, secret: bool, clear: Vector3,
		own: WallKitRule.Leaf, mesh: Mesh) -> void:
	var bounds: AABB = mesh.get_aabb()
	# Shut, the leaves fill the opening (shut_clear()), jamb to jamb and up to its crown, each axis to its own measure: at
	# its true size a dwarven leaf left a sixth of its doorway open and an orc's nearly half (FIX.261). A single leaf that
	# would be drawn far wider for its height than it was made -- the orcish leaf in its square doorway, three times
	# wide -- hangs as a pair, each half as wide, nearer the shape it was made in.
	var tall: float = clear.y / bounds.size.y
	var pair: bool = own.pair or absf(log(clear.x / bounds.size.x / tall)) < absf(log(2.0 * clear.x / bounds.size.x / tall))
	var leaves: int = 2 if pair else 1
	var across: float = 2.0 * clear.x / (bounds.size.x * leaves)
	var scale := Vector3(across, tall, minf(across, tall))
	var off: Vector3 = (bounds.size - own.size).abs()
	if maxf(off.x, maxf(off.y, off.z)) > 0.01 and not mesh.has_meta("leaf_size_warned"):
		mesh.set_meta("leaf_size_warned", true)
		push_warning("WayLid: the door leaf %s is %s as modelled, its entry says %s" % [own.path, bounds.size, own.size])
	var material: ShaderMaterial = view.kit_material(mesh)
	if secret:
		material = Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, WallKitRule.OWN_COLOUR * Color(0.74, 0.80, 0.80), 0.0)
	# The hinge corner of the model's bounds: its +X edge, at its foot, on its room (-Z) face.
	var corner := Transform3D(Basis(), -Vector3(bounds.end.x, bounds.position.y, bounds.position.z))
	var reach: float = bounds.size.x * across
	for index: int in range(leaves):
		var left: bool = index == 1
		var leaf := MeshInstance3D.new()
		leaf.name = PAIR_LEAF if left else "DoorLeaf"
		leaf.mesh = mesh
		leaf.material_override = material
		leaf.set_meta("opaque_material", material)
		leaf.set_meta("fitted", Vector2(across, tall))
		surface.add_child(leaf)
		# Shut, the leaves fill the middle of the opening: one from -reach/2 to reach/2, a pair from -reach to reach.
		var hinge_x: float = reach * (1.0 if pair else 0.5)
		var hinge := Vector3(-hinge_x if left else hinge_x, 0.0, -clear.z)
		hang_leaf(view, leaf, turn, Vector3.UP if left else Vector3.DOWN, hinge,
			Vector3(-scale.x if left else scale.x, scale.y, scale.z), corner, DOOR_SWING)

## A door made of what its name says (the record's leaf): a clump of the hedge's own plants
## for growth, a boulder of the banks' rocks for rock, `width` across and `height` tall, its room face
## `face` in from the side and `depth` deep from there, filling the gap and hung as a leaf is, so that
## it swings aside when the door opens. The secret door called hedge between the Old East Road and the
## Trail along the Hedge was a wall with a timber door standing on its own in the field: "the secret
## name is hedge, so it's vegetational".
static func hang_clump_leaf(view: MapRoomView, holder: Node3D, turn: Transform3D, made: String, width: float, height: float, face: float,
		depth: float, side: int) -> void:
	var pool: Array[String] = NatureKit.HEDGE_PLANTS if made == "growth" else NatureKit.BANK_ROCKS
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":leaf").hash()
	var piece: String = pool[rng.randi() % pool.size()]
	var mesh: Mesh = NatureKit.mesh(piece)
	if mesh == null:
		return
	# Fitted by the piece's own bounds, which reach under its foot and past its nominal width.
	var bounds: AABB = mesh.get_aabb()
	# A rock's rough outline covers far less than its bounds: drawn larger than the hole (CLUMP_FILL), its edges in the rock
	# of the mouth round it, so that no open gap shows round it (FIX.261: half the hole stood open round some).
	width *= CLUMP_FILL.x
	height *= CLUMP_FILL.y
	var stretch := Vector3(width / maxf(bounds.size.x, 0.01), height / maxf(bounds.size.y, 0.01), depth / maxf(bounds.size.z, 0.01))
	var leaf := MeshInstance3D.new()
	leaf.name = "DoorLeaf"
	leaf.mesh = mesh
	var material: ShaderMaterial = view.shaded_material(mesh, rng.randi() % view.SHADES.size())
	leaf.material_override = material
	leaf.set_meta("opaque_material", material)
	leaf.set_meta("made", made)
	holder.add_child(leaf)
	# The corner of its bounds on the jamb, on the floor and at the room's face is the hinge, as a timber
	# leaf's corner is: shut it fills the gap from jamb to jamb, and open it turns into the room.
	# Pushed aside it turns the whole quarter: a thick clump turned as far as a leaf stayed in the arch.
	hang_leaf(view, leaf, turn, Vector3.DOWN, Vector3(width * 0.5, 0.0, -face), stretch,
		Transform3D(Basis(), -Vector3(bounds.end.x, bounds.position.y, bounds.position.z)), PI / 2.0)

## The transform that turns `bounds` by `turn` and fits it to `size`, the middle of its foot at the origin.
static func fitted(bounds: AABB, turn: Basis, size: Vector3) -> Transform3D:
	var turned: AABB = Transform3D(turn, Vector3.ZERO) * bounds
	var stretch := Vector3(size.x / maxf(turned.size.x, 0.01), size.y / maxf(turned.size.y, 0.01), size.z / maxf(turned.size.z, 0.01))
	var result := Transform3D(Basis.from_scale(stretch) * turn, Vector3.ZERO)
	var placed: AABB = result * bounds
	result.origin = -Vector3(placed.get_center().x, placed.position.y, placed.get_center().z)
	return result

# The lids' dispatch (moved from DoorLeafDispatch with the side leaves gone to WayObject, FIX.794).
## The lids of a way up or down (the bake's lid leaves): the plank lid between rails (hatch over a way up, trapdoor over a way down),
## a carpet, growth, a boulder, a coffin, an altar.
const LIDS: Array[String] = ["hatch", "trapdoor", "carpet", "growth", "boulder", "coffin", "altar"]
## What a found secret's `found_leaf` hangs as (D4): cut branches, a boulder of the bank, the rock's own face, a slab flush with the wall.
const FOUND_AS: Dictionary = {"branches": "branches", "boulder": "boulder", "rock": "rockdoor", "stonedoor": "slab"}
## The materials of a stone leaf (a kit leaf of them is hung in the grey of stone).
const STONY: Array[String] = ["stone", "marble", "granite"]

## The tally key of faces that had no leaf and hung the placeholder; the census reads it (a caller's `tally` dictionary: leaf name or
## UNBAKED -> faces).
const UNBAKED: String = "unbaked"
## Every face the map's rooms have hung, by the leaf it hung as, and UNBAKED for each placeholder (the census and the smokes read it): held on the
## map's edge owner (EdgeWays.hung), so it is the map's own and ends with it. An empty one for a view built outside a map.
static func counts(view: MapRoomView) -> Dictionary:
	var build: RoomBuild = view.room_build
	var ways: EdgeWays = EdgeWays.of(build.catalogue, build.overlay) if build != null else null
	return ways.hung if ways != null else {}

## Counts one face hung as `leaf` (UNBAKED for a placeholder) on the map of `view`.
static func count(view: MapRoomView, leaf: String) -> void:
	var table: Dictionary = counts(view)
	table[leaf] = int(table.get(leaf, 0)) + 1

## The record the game's state asks for: a secret found shows its baked `found_leaf` (and `found_material`) in place of its `leaf`; any
## other is the record itself. Never a new look: both are the bake's.
static func state_look(door: Dictionary, found: bool) -> Dictionary:
	var as_leaf: String = str(FOUND_AS.get(str(door.get("found_leaf", "")), ""))
	if not found or as_leaf.is_empty():
		return door
	var shown: Dictionary = door.duplicate()
	shown["leaf"] = as_leaf
	shown["material"] = str(door.get("found_material", ""))
	return shown

## The leaf a way's lid is in the way's doorway (a DoorArch on `arch`): a clump of growth or a boulder over the shaft, nothing where the
## kit's doorway carries its own doors, else the kit's own leaf (or the dungeon kit's).
static func arch_leaf_of_lid(lid: Dictionary, arch: Node) -> Dictionary:
	var facts: DoorArch = DoorArch.of(arch)
	var shown: Dictionary = lid.duplicate()
	shown["named"] = str(lid.get("called", lid.get("named", "")))
	shown["kit"] = facts.leaf_kit if facts != null else ""
	match str(lid.get("leaf", "")):
		"growth":
			shown["leaf"] = "thicket"
		"boulder":
			shown["leaf"] = "boulder"
		"":
			shown["leaf"] = ""
		_:
			shown["leaf"] = "none" if facts != null and not facts.hangs_leaf else "kit"
	return shown

## Hangs the leaf a way's lid is in the way's doorway `arch` (WayOpenings.hang_way_door()): the arch's leaf as arch_leaf_of_lid() names it --
## a clump of growth or rock over the shaft, the kit's own leaf (or the dungeon kit's, in stone's grey for a stone door), nothing for "none".
static func hang_way_leaf(view: MapRoomView, lid: Dictionary, surface: Node3D, turn: Transform3D, side: int, secret: bool, arch: Node) -> void:
	var shown: Dictionary = arch_leaf_of_lid(lid, arch)
	var facts: DoorArch = DoorArch.of(arch)
	var clear: Vector3 = shut_clear(arch, turn, facts.clear if facts != null else Vector3.ZERO)
	match str(shown.get("leaf", "")):
		"thicket", "boulder":
			if NatureKit.available():
				hang_clump_leaf(view, surface, turn, "growth" if str(shown["leaf"]) == "thicket" else "rock", 2.0 * clear.x, clear.y, clear.z,
					clear.z * 0.9, side)
		"kit":
			var kit: String = str(shown.get("kit", ""))
			var named: String = "" if secret else str(shown.get("named", ""))
			var stony: bool = str(shown.get("material", "")) in STONY
			var own: WallKitRule.Leaf = WallKitRule.leaf_of(kit, named)
			var mesh: Mesh = CaveKit.kit_leaf(kit, named)
			if own != null and mesh != null:
				hang_own_leaf(view, surface, turn, secret, clear, own, mesh)
			elif CaveKit.door_leaf() != null:
				hang_kit_leaf(view, surface, turn, secret or stony, clear, stony)
		"":
			count(view, UNBAKED)
