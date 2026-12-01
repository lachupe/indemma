class_name RoomDoors
extends RefCounted
## The doors and the leaves of a built room, moved out of MapRoomView (the architecture plan's phase 3, map_room_view
## split 2): the frames and openings cut in a side, the doorway built in it, every kind of leaf hung in it (a kit's
## door, a clump of growth, a slab, a piece of furniture, a cloth or a web), how a leaf turns and swings, and the
## constants and helpers that only they use. Each function takes the room it builds in as `view` and reads what
## MapRoomView holds while its sides are built; MapRoomView keeps the state (`doors`, `door_entries`, `doors_away`).

## A building's room of a miniature (MapLayout.realise()) whose way out on a side leads, with no door, into rooms
## of the frame round the miniature -- the farmhouse's hall (929) into the fields at its north and west -- is closed
## on that stretch as a side with no way out, the way through it an opening in the wall (`boundary` is changed in
## place: its kind becomes MapPresentation.closed_kind()). By the map alone such a side is open floor, as between
## two rooms of one place; before R3 the room across was of another frame and the side was the miniature's edge
## (MapPresentation.edge_of_space()), a clean wall with the way in its middle, and that is what it is again.
## "Every side of a building's room that has no way out is closed" (docs/current/testing-and-tools.md, "Visual checks", I1). A side a hand set
## keeps what it was given; a room under the sky (a village's street into the fields) stays open.
static func close_to_frame(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, side: int, neighbours: Array, boundary: Dictionary) -> void:
	var layout: MapLayout = catalogue.layout
	if str(boundary["kind"]) != "none" or neighbours.is_empty() or not layout.realised(view.id) or not view.indoor:
		return
	var own: StringName = layout.space_of(view.id)
	for other: Variant in neighbours:
		if layout.space_of(str(other)) == own:
			return
	if MapPresentation.stated_boundary(catalogue, overlay, view.id, side):
		return
	boundary["kind"] = MapPresentation.closed_kind(catalogue, overlay, view.id)

## A stretch of a side with nobody across it that faces the part of a miniature's footprint no room of it covers
## (`cell`, the cell across, is one a miniature's footprint takes: SpaceNesting.footprints()) is open: the land runs on
## over that part (WorldTerrain) and a hedge or a bank stood along nothing there, the edge of a map that goes on
## ("the anchor's side facing it is open, not a hedge along nothing", docs/current/testing-and-tools.md, "Visual checks", I1). A side with a way
## out or a door keeps it, and so does a building's room; a side a hand set keeps what it was given (`boundary` is
## changed in place).
##
## So does a town's room (MapPresentation.built_room(): a CITY street under the sky too): a side of a town with no way
## out is never open, and opening it here left the street standing open onto bare paving or land wherever a house's
## miniature stood beside it with no room of it across (TODO FIX.57: 25 such sides in 11 towns on adra.xml, every
## open no-exit side of a town that the built window left).
static func open_to_footprint(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, side: int, cell: Vector3i, boundary: Dictionary) -> void:
	if view.indoor or str(boundary["kind"]) == "none" or bool(boundary["opening"]) or bool(boundary["door"]):
		return
	if MapPresentation.built_room(catalogue, overlay, view.id, catalogue.layout):
		return
	var layout: MapLayout = catalogue.layout
	var claim: Variant = SpaceNesting.footprints(layout, layout.frame_of(view.id)).get(cell)
	# Not a room of the miniature itself, whose own sides close it (close_to_frame()).
	if claim == null or not layout.miniature_space(StringName(str(claim))) or layout.space_of(view.id) == StringName(str(claim)):
		return
	if MapPresentation.stated_boundary(catalogue, overlay, view.id, side):
		return
	# With Discovery mode on, a miniature not drawn yet has no walls of its own there to close the side: it keeps its
	# own closed side, a city street's wall, not a gap onto the land past the rooms (FIX.38, Guild Street in Fornost
	# against the footprint of a house not found yet).
	if not catalogue.discovery.building_drawn(catalogue, layout.frame_of(view.id), cell):
		return
	boundary["kind"] = "none"

## Where along a side a door on open ground stands (build_boundary()): the middle, or four and a half
## units to either side where a way up or down stands in the middle there -- two slots besides the
## middle, so a door and a stair are not built into each other.
static func door_slot(view: MapRoomView, side: int) -> float:
	var normal: Vector3 = view.normals[side]
	var along: Vector3 = Vector3(0, 0, 1) if side % 2 == 0 else Vector3(1, 0, 0)
	for slot: float in [0.0, 4.5, -4.5]:
		var point: Vector3 = normal * (Grid.SIZE * 0.5 - 1.0) + along * slot
		if not RoomExits.in_stairwell(view, point, 1.4):
			return slot
	return 0.0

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

## A doorway's frame, leaf and label.
##
## Where the wall is kit stone the arch is already standing in it (CaveKit.segments) and only
## the leaf is hung here. Elsewhere -- the plain walls of a checkout without the packs, or a
## hedge or bank an editor chose for a side with a door -- a frame of boxes stands in the gap
## and the leaf is sized to that frame.
##
## Every leaf is sized to the clear opening it hangs in, so that it could have swung through
## it, and hinged on the inside of a jamb at the room's face. It is hung shut, filling the
## opening; opened (set_door_open) it swings into the room, in front of the arch rather than
## through its post. Both are laid out in the side's own frame, with +Z pointing out
## of the room as the kit pieces are turned, so one layout serves all four sides.
##
## The kit leaf goes in the wall group, with the arch, so it fades with the wall when the wall
## stands between the camera and the character. `DoorFrame` stays in the shell, holding the
## box frame where there is one and the label.
##
## `wall` is what the side's wall is built of: the kit family of rock or dressed stone, "box" for a wall of
## boxes, "" for a bank, a hedge or nothing. In a wall, a door named for a piece of it, for furniture or for
## cloth (leaf_family()) is that, in a plain gap with no frame (hang_slab_leaf(), hang_furniture_leaf(),
## hang_cloth_leaf()).
## `baked_frame` (FEAT.67 P2.2 S2): SideDraw draws the side's course and frame; only the leaf and label here, a box or gate `gap` wide (NAN: own size).
static func build_doorway(view: MapRoomView, shell: Node3D, surface: Node3D, side: int, plane: Vector3, arched: bool, rustic: bool = false,
		wall: String = "", baked_frame: bool = false, gap: float = NAN) -> void:
	var frame := Node3D.new()
	frame.name = "DoorFrame"
	shell.add_child(frame)
	var entry: Dictionary = view.door_entries[side]
	var door: Dictionary = door_of(view, side)
	var secret: bool = bool(door.get("secret", false))
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[side])), plane)
	# The bake decided the look (FEAT.217; edges.json.gz doors[face]); the game decides the state: a hidden door not found shows its baked
	# `cover` (a screen of the barrier's rocks across the gap, or the growth's curtain, parting when the door opens); found, its
	# `found_leaf`; else the record's `leaf`. A secret its words describe openly (`described`, ADR 0145) is drawn as found from the start.
	var found: bool = secret and (bool(door.get("described", false)) or view._catalogue != null and view._catalogue.discovery != null \
		and view._catalogue.discovery.secret_found(view.id, MapPresentation.SIDES[side]))
	var cover: String = str(door.get("cover", ""))
	var context: Dictionary = {"baked": baked_frame, "gap": gap, "rustic": rustic, "arch": surface.get_node_or_null("DoorArch") if arched else null,
		"wall": wall}
	var leaf_name: String = FaceCover.hang_or_wall(view, frame, surface, turn, side, wall, gap, context, door)
	if leaf_name.is_empty() and not cover.is_empty() and bool(door.get("hidden", false)) and not bool(door.get("walled", false)) and not found and not FaceCover.rock_hides(view) and NatureKit.available():
		if cover == "curtain" and not baked_frame:
			context["top"] = GrowthDoorway.build_flanks(view, surface, turn, side, GrowthDoorway.look_of(view, side), GrowthDoorway.SECRET_FLANK)
		BarrierOpening.hang_rock_screen(view, frame, turn, side, cover)
		leaf_name = "cover"
		context["top"] = maxf(float(context.get("top", 2.5)), BarrierOpening.SCREEN_TALL.y + maxf(0.0, ground_at(view, frame, turn, Vector3.ZERO)))
	elif leaf_name.is_empty():
		var hang: Dictionary = DoorLeafDispatch.state_look(door, found)
		leaf_name = DoorLeafDispatch.hang(view, hang, frame, surface, turn, side, secret, "" if wall == "box" else wall, DoorLeafDispatch.counts(view), context)
	var top: float = float(context.get("top", 2.5))
	if MapPresentation.delayed_door(entry):
		slow_leaves([frame, surface])
	# A secret from one side has no words over it: they would stand over the wall it is hidden in as well.
	# Nor has an inlaid face (InlayDoor): the door in it is hidden, and its name would give it away.
	var text: String = MapPresentation.door_label(entry) if int(entry.get("shown_face", 0)) == 0 and not leaf_name in ["inlay", "rockdoor", FaceCover.NODE] else ""
	if not text.is_empty():
		RoomExits.marker_label(view, text, plane + Vector3.UP * (top + 0.45), Color("aad6d5") if secret else Color("d0c9ae"), frame)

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

## The edge's door on a side of the room being built (EdgeWays.door_on(), through the build's RoomBuild), {} for none or
## once the room is built.
static func door_of(view: MapRoomView, side: int) -> Dictionary:
	var build: RoomBuild = view.room_build
	if build == null or build.catalogue == null or build.overlay == null:
		return {}
	return EdgeWays.door_on(build.catalogue, build.overlay, view.id, side)

## What a shut leaf in the arch `arch` must cover, in the leaf's frame `turn`: the opening the arch's mesh leaves
## (CaveKit.opening(), measured by rays), carried through the arch's own place and stretch, and never less than the
## arch's `clear` (what a leaf must pass to swing). The kit's numbers fell short of the openings -- a timber leaf 2.64
## by 3.35 in an arch 3.0 by 3.54, a dwarven leaf 1.38 by 2.69 in 1.56 by 3.12 -- and showed as gaps round shut doors
## (FIX.261, the user, 2026-10-23: "Door leafs leave open gaps, which are way too big"). Where the opening is arched, a
## leaf to its crown has its top corners in the stone of the arch's round.
static func shut_clear(arch: Node, turn: Transform3D, clear: Vector3) -> Vector3:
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
static func turn_leaf(view: MapRoomView, angle: float, leaf: MeshInstance3D) -> void:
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
static func away_hinge(view: MapRoomView, leaf: MeshInstance3D) -> Vector3:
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

## The middle of the doorway the room built on side `side`, in the room's own frame: its first leaf hangs in the doorway's frame,
## whose origin is that middle (MapRoomView.hang_leaf()). Vector3.INF where the room built no leaf there. What the window and the
## walker read of a side's door once the room stands (ARCH.15), rather than its leaves.
static func door_middle(view: MapRoomView, side: int) -> Vector3:
	# A side the window does not show, freed with what it said kept (RoomSides.free_side()).
	if view.freed_sides.has(side):
		return view.freed_sides[side]["door"]
	for leaf: MeshInstance3D in door_leaves(view, Grid.SIDES[side]):
		var at: Transform3D = Door.of(leaf).frame
		var node: Node = leaf.get_parent()
		# Up through the side's shell and, on a long side, the piece's, to the view: the room's frame.
		while node != null and node != view:
			if node is Node3D:
				at = (node as Node3D).transform * at
			node = node.get_parent()
		return at.origin if node == view else Vector3.INF
	return Vector3.INF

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
	if side >= 0 and side < view.wall_groups.size():
		# A door of growth parts in two (hang_growth_leaves()): its second half is DoorLeafB. The left of a wall kit's pair
		# of leaves (hang_own_leaf()) is PAIR_LEAF.
		for leaf_name: String in LEAF_NAMES:
			candidates.append(view.wall_groups[side].get_node_or_null(leaf_name))
			candidates.append(view.wall_shells[side].get_node_or_null("DoorFrame/" + leaf_name))
			candidates.append(view.get_node_or_null(Door.GEM_GATE + direction + "/" + leaf_name))   # a gem's gate (GemStand.hang_gates())
			# In the piece of a long side the door is built in (build_segments()).
			for piece: Array in view.long_sides[side]:
				candidates.append((piece[1] as Node3D).get_node_or_null(leaf_name))
				candidates.append((piece[0] as Node3D).get_node_or_null("DoorFrame/" + leaf_name))
		candidates.append(view.wall_groups[side].get_node_or_null(PAIR_LEAF)); candidates.append_array(HouseDoor.leaves_of(view, direction))
		for piece: Array in view.long_sides[side]:
			candidates.append((piece[1] as Node3D).get_node_or_null(PAIR_LEAF))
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

## What the leaves of a door on a side are called: one, or two for a door of growth that parts.
const LEAF_NAMES: Array[String] = ["DoorLeaf", "DoorLeafB"]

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
	# A doorway that carries its own doors and has no leaf (a wall kit's, WallKitRule.hangs_leaf()): the doorway
	# standing open while the door is open, the one with its doors while it is shut.
	var arch: MeshInstance3D = door_arch(view, direction)
	if arch != null:
		var facts: DoorArch = DoorArch.of(arch)
		var shown_mesh: Mesh = facts.open_mesh if open else facts.shut_mesh
		var shown_material: Material = facts.open_material if open else facts.shut_material
		arch.mesh = shown_mesh
		# Its own material with it, unless the wall is faded just now (the fade keeps its own until the wall is solid).
		if arch.material_override == Chamber.opaque_of(arch):
			arch.material_override = shown_material
		arch.set_meta("opaque_material", shown_material)
		facts.open = open
	return not leaves.is_empty() or arch != null

## The doorway in one direction that shows its door's state itself, by which of its two pieces stands (the kit's
## doorway with its doors, or the same standing open; MapRoomView.build_cave_boundary()), or null: every other door's
## state is its leaf's.
static func door_arch(view: MapRoomView, direction: String) -> MeshInstance3D:
	var side: int = Grid.SIDES.find(direction)
	if side < 0 or side >= view.wall_groups.size():
		return null
	var holders: Array[Node] = [view.wall_groups[side]]
	for piece: Array in view.long_sides[side]:
		holders.append(piece[1] as Node)
	for holder: Node in holders:
		var arch: MeshInstance3D = holder.get_node_or_null("DoorArch") as MeshInstance3D if holder != null else null
		if arch != null and DoorArch.of(arch) != null and DoorArch.of(arch).swaps():
			return arch
	return null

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
	var arch: MeshInstance3D = door_arch(view, direction)
	return arch != null and DoorArch.of(arch).open

## The kit's own leaf, in the kit's arch.
##
## The leaf is modelled three units by 3.6, wider and taller than the arch's clear opening of
## 2.7 by 3.41, which is the rebate a shut door rests on; open, it has to have come through
## that opening, so it is cut to it. Thinned to half, as a leaf standing free reads as a slab at
## the kit's thickness.
## A secret door is the same leaf in grey stone: a piece of the wall that turns. Hinged on the
## +X jamb of the side's frame; the leaf reaches from there along -X, as the kit models it.
## In a cave's mouth it hangs in the hole of the rock, cut to what that leaves clear (`clear`, as
## CaveKit.clear_of() gives it: half the width, the leaf's top, and half the depth).
static func hang_kit_leaf(view: MapRoomView, surface: Node3D, turn: Transform3D, secret: bool,
		clear: Vector3 = Vector3(CaveKit.GATE_CLEAR_HALF, CaveKit.GATE_CLEAR_TOP, CaveKit.GATE_HALF_DEPTH), own_colour: bool = false) -> void:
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
		push_warning("RoomDoors: the door leaf %s is %s as modelled, its entry says %s" % [own.path, bounds.size, own.size])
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
	if made == "growth":
		hang_growth_leaves(view, holder, turn, width, height, face, depth, side)
		return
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

## A door of growth (the record's leaf for "growth"): two halves of a hedgerow's scrub, each
## as tall as the gap and about half as wide, kept near their own proportions (a single bush stretched across the whole
## gap read as a door-shaped bush), meeting and overlapping a little in the middle. Each turns aside about its own jamb,
## the first ("DoorLeaf") on the +X one, the second ("DoorLeafB") on the -X one the other way, so that opened they part
## like branches pushed apart, into the room or, swung away, into the room across. Seeded by the edge, so both rooms
## building the side hang the same plants.
static func hang_growth_leaves(view: MapRoomView, holder: Node3D, turn: Transform3D, width: float, height: float, face: float,
		depth: float, side: int, least: float = GROWTH_HEIGHT, pool: Array[String] = NatureKit.HEDGE_SCRUB, most: float = 1.6,
		shade: int = -1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":leaf").hash()
	var half: float = width * 0.5 + 0.2
	# Taller than a man, as the band round it is; the brush over a burrow's mouth lower (BurrowDoor.build()).
	height = maxf(height, least)
	for i: int in range(2):
		var piece: String = pool[rng.randi() % pool.size()]
		var mesh: Mesh = NatureKit.hedge_mesh(piece)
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
		leaf.name = "DoorLeaf" if i == 0 else "DoorLeafB"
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
		var foot: float = ground_at(view, holder, turn, Vector3(jamb * 0.5, 0.0, depth * 0.5 - face))
		hang_leaf(view, leaf, turn, Vector3.DOWN if i == 0 else Vector3.UP, Vector3(jamb, foot, depth * 0.5 - face), stretch,
			Transform3D(Basis(), -corner), GROWTH_PART)

## The fallen tree a door of a log is (hang_log_leaf()): the trunks of the woods' floor, those present; how long and how thick it lies
## across the way, a plain fallen tree's and an old or huge one's by the words (LOG_BIG_WORDS; the user, 2026-10-18 of 105930: "the tree
## is quite little though"), long enough to run past the gap into the growth either side; how far it swings aside opening; how far it
## sinks; its root plate's reach over the trunk's; the scrub and branches of its crown.
const DOOR_LOGS: Array[String] = ["forest_log_fallen_mossy", "log"]
const LOG_LENGTH := Vector2(9.0, 11.5)
const LOG_THICK := Vector2(1.0, 1.35)
const LOG_SWING: float = PI * 0.42
const LOG_SINK: float = 0.15
const LOG_ROOT_PLATE: float = 1.7
const LOG_CROWN_HIGH: float = 2.8
const LOG_BARK := Color(0.24, 0.19, 0.14)

## A door of a fallen tree ("log"; review 2026-10-18 E20, 105930 The Entrance to Mirkwood, "an old tree has fallen
## recently and blocks the path with its entangled crown"): one leaf, the whole tree as one mesh (trunk, root plate, crown), lying
## across the gap along the side and on past it into the growth either side: a trunk of the woods' floor LOG_LENGTH long and LOG_THICK
## through (the record's `log`: an old or huge one's is larger), its root plate of earth and roots standing up at the -X end, a tangle of
## scrub and bare branches at the +X end. On the ground (ground_at(), the land through Placement's ground) at both its ends, pitched
## between them and set in a little. Hung about an upright axis at the root, so that opened it swings aside into the room, or swung away
## into the room across. False where no trunk is in the kit.
static func hang_log_leaf(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, size: Vector2 = Vector2(LOG_LENGTH.x, LOG_THICK.x)) -> bool:
	var pool: Array[String] = NatureKit.present(DOOR_LOGS)
	if pool.is_empty():
		return false
	var trunk_mesh: Mesh = NatureKit.mesh(pool[0])
	if trunk_mesh == null:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":log").hash()
	var length: float = size.x
	var thick: float = size.y
	var tree := ArrayMesh.new()
	# The trunk, its long side on x from the root (x 0) to the tip (x length), its foot on y 0, round through.
	var bounds: AABB = trunk_mesh.get_aabb()
	var long_z: bool = bounds.size.z > bounds.size.x
	var lie := Basis(Vector3.UP, PI * 0.5) if long_z else Basis()
	var extent: float = bounds.size.z if long_z else bounds.size.x
	var across: float = bounds.size.x if long_z else bounds.size.z
	var root_end: float = bounds.position.z if long_z else bounds.position.x
	var middle: float = -bounds.get_center().x if long_z else bounds.get_center().z
	var stretch := Basis.from_scale(Vector3(length / maxf(extent, 0.01), thick / maxf(bounds.size.y, 0.01), thick / maxf(across, 0.01)))
	append_mesh(tree, trunk_mesh, Transform3D(stretch, Vector3.ZERO) * Transform3D(lie, Vector3(-root_end, -bounds.position.y, -middle)),
		view.shaded_material(trunk_mesh, rng.randi() % view.SHADES.size()))
	# Its root plate: a disc of earth and roots torn up with it, standing on its edge across the trunk's root end.
	var plate := ShapeLibrary.make_cylinder(thick * LOG_ROOT_PLATE, thick * LOG_ROOT_PLATE * 0.85, thick * 0.55, 9, 1)
	var plate_at := Transform3D(Basis(Vector3.BACK, PI * 0.5).rotated(Vector3.RIGHT, rng.randf_range(0.0, TAU)),
		Vector3(-thick * 0.15, thick * LOG_ROOT_PLATE * 0.7, 0.0))
	append_mesh(tree, plate, plate_at, Palette.shade(null, BurrowDoor.BURROW_EARTH, 1.0, 0.0, Palette.DETAIL_ROCK))
	var bark: ShaderMaterial = Palette.shade(null, LOG_BARK, 1.0, 0.0, Palette.DETAIL_NONE)
	for i: int in range(5):
		var root := CylinderMesh.new()
		root.top_radius = 0.04
		root.bottom_radius = thick * 0.16
		root.height = thick * LOG_ROOT_PLATE * rng.randf_range(0.9, 1.3)
		root.radial_segments = 5
		root.rings = 1
		var spoke: float = TAU * float(i) / 5.0 + rng.randf_range(-0.3, 0.3)
		var out := Vector3(0.0, cos(spoke), sin(spoke))
		append_mesh(tree, root, Transform3D(Basis(Quaternion(Vector3.UP, (out + Vector3(-0.35, 0.0, 0.0)).normalized())),
			Vector3(-thick * 0.3, thick * LOG_ROOT_PLATE * 0.7, 0.0) + out * root.height * 0.45), bark)
	# Its crown, entangled: bare branches out of the tip and a tangle of scrub among them, as tall as a man and more.
	for i: int in range(6):
		var branch := CylinderMesh.new()
		branch.top_radius = 0.03
		branch.bottom_radius = thick * rng.randf_range(0.1, 0.18)
		branch.height = rng.randf_range(2.0, 3.6)
		branch.radial_segments = 5
		branch.rings = 1
		var aim := Vector3(rng.randf_range(0.4, 1.0), rng.randf_range(0.2, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		var from := Vector3(length * rng.randf_range(0.7, 0.92), thick * 0.6, rng.randf_range(-0.2, 0.2))
		append_mesh(tree, branch, Transform3D(Basis(Quaternion(Vector3.UP, aim)), from + aim * branch.height * 0.5), bark)
	for i: int in range(4):
		var bush: Mesh = NatureKit.hedge_mesh(NatureKit.HEDGE_SCRUB[rng.randi() % NatureKit.HEDGE_SCRUB.size()])
		if bush == null:
			continue
		var bush_bounds: AABB = bush.get_aabb()
		var wide: float = rng.randf_range(2.2, 3.4)
		var s: float = wide / maxf(maxf(bush_bounds.size.x, bush_bounds.size.z), 0.01)
		var high: float = maxf(s, rng.randf_range(0.7, 1.0) * LOG_CROWN_HIGH / maxf(bush_bounds.size.y, 0.01))
		var foot := Vector3(bush_bounds.get_center().x, bush_bounds.position.y, bush_bounds.get_center().z)
		var at := Vector3(length * rng.randf_range(0.62, 1.02), -thick * 0.2, rng.randf_range(-1.2, 1.2))
		append_mesh(tree, bush, Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, high, s)), at)
			* Transform3D(Basis(), -foot), RoomHedges.hedge_material(view, bush, rng.randi_range(0, NatureKit.HEDGE_SHADES.size() - 1)))
	var leaf := MeshInstance3D.new()
	leaf.name = "DoorLeaf"
	leaf.mesh = tree
	leaf.set_meta("made", "log")
	holder.add_child(leaf)
	# On the land at both ends, pitched between them, set in a little.
	var root_ground: float = ground_at(view, holder, turn, Vector3(-length * 0.5, 0.0, 0.0))
	var tip_ground: float = ground_at(view, holder, turn, Vector3(length * 0.5, 0.0, 0.0))
	var pitch: float = atan2(tip_ground - root_ground, length)
	var hinge := Vector3(-length * 0.5, root_ground - thick * LOG_SINK, 0.0)
	hang_leaf(view, leaf, turn, Vector3.DOWN, hinge, Vector3.ONE, Transform3D(Basis(Vector3.BACK, pitch), Vector3.ZERO), LOG_SWING)
	return true

## Adds every surface of `source`, carried by `transform`, to `target` with `material` (one tree from many meshes).
static func append_mesh(target: ArrayMesh, source: Mesh, transform: Transform3D, material: Material) -> void:
	for surface: int in range(source.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(source, surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in range(points.size()):
			points[i] = transform * points[i]
		arrays[Mesh.ARRAY_VERTEX] = points
		if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var turn: Basis = transform.basis.inverse().transposed()
			for i: int in range(normals.size()):
				normals[i] = (turn * normals[i]).normalized()
			arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TANGENT] = null
		target.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		target.surface_set_material(target.get_surface_count() - 1, material)

## The height of the ground under `at`, a point in the side's frame `turn` inside `holder`, given in the side's frame:
## what a boulder, a mound, a log, a clump or a fence post stands on, so that none floats over the land's relief or sinks under it.
## The one ground (Placement.view_ground(): the land itself where it holds the room, else the room's drawn floor).
## The holder is a side's shell or wall group, or a piece of a long side (build_segments()), carried to the room.
static func ground_at(view: MapRoomView, holder: Node3D, turn: Transform3D, at: Vector3) -> float:
	var to_view := Transform3D.IDENTITY
	var node: Node = holder
	while node != null and node != view:
		if node is Node3D:
			to_view = (node as Node3D).transform * to_view
		node = node.get_parent()
	var whole: Transform3D = to_view * turn
	var foot: Vector3 = whole * Vector3(at.x, 0.0, at.z)
	var rise: float = (whole.basis * Vector3.UP).y
	if absf(rise) < 0.001:
		return 0.0
	return (float(Placement.view_ground(view).call(foot)) - foot.y) / rise

## The rocks a door of rock is (hang_boulder_leaf()): the bank's broad boulders, those of them present.
const DOOR_BOULDERS: Array[String] = ["boulder", "boulder_round_a", "boulder_round_b", "grey_boulder"]
## How far a boulder rolls aside (hang_boulder_leaf()): a third of a quarter turn about a pivot in the bank.
const BOULDER_ROLL: float = PI / 6.0
## How far beyond the jamb the pivot a boulder rolls about stands, in the boulder's widths.
const BOULDER_PIVOT: float = 1.0
## How much of a boulder stands in the ground, of its height.
const BOULDER_SINK: float = 0.14
## How wide a door's boulder is (the gap and a little of the bank either side), and how tall and deep: the footprint a door's
## leaf in a natural side stands on (RoomSides.door_seat() reads the ground over all of it).
const BOULDER_WIDTH: float = 3.0
const BOULDER_DEPTH: float = 2.2

## A door of rock (the record's leaf for "rock"): one of the bank's boulders at the bank's own
## scale, kept near its own shape and filling the gap, set into the ground where it stands. Opened it rolls aside: it
## turns about an upright axis BOULDER_PIVOT of its widths beyond the +X jamb, in the bank, so that a turn of
## BOULDER_ROLL carries it out of the gap in an arc, into the room, or swung away into the room across. A stone stretched
## to the gap and turned a quarter on its corner, as a timber leaf is, read as a door-shaped rock. Seeded by the edge.
##
## `heap` (the record's leaf "heap"): the door is several loose rocks, a rockfall across the way ("looserocks" between The Redhorn
## Pass 15257 and Mountain Trail 15279; the user, 2026-10-05, wanted "a heap of loose fallen rocks closing the trail",
## where one boulder stood): HEAP_STONES smaller stones of the bank lie against the boulder's two faces and on its
## flanks, parts of the leaf, so that they roll aside with it and leave the way clear.
static func hang_boulder_leaf(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, heap: bool = false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":leaf").hash()
	var pool: Array[String] = NatureKit.present(DOOR_BOULDERS)
	if pool.is_empty():
		pool = NatureKit.present(NatureKit.BANK_ROCKS)
	if pool.is_empty():
		return
	var piece: String = pool[rng.randi() % pool.size()]
	var mesh: Mesh = NatureKit.mesh(piece)
	if mesh == null:
		return
	var bounds: AABB = mesh.get_aabb()
	var wide: float = BOULDER_WIDTH / maxf(bounds.size.x, 0.01)
	# As tall as a man or more, as the bank's big stones stand, and about as deep as it is tall, near its own shape.
	var stretch := Vector3(wide, clampf(BOULDER_DEPTH / maxf(bounds.size.y, 0.01), wide * 0.8, wide * 1.15),
		clampf(BOULDER_DEPTH / maxf(bounds.size.z, 0.01), wide * 0.75, wide * 1.1))
	var tall: float = bounds.size.y * stretch.y
	var leaf := MeshInstance3D.new()
	leaf.name = "DoorLeaf"
	leaf.mesh = mesh
	var material: ShaderMaterial = view.shaded_material(mesh, rng.randi() % view.SHADES.size())
	leaf.material_override = material
	leaf.set_meta("opaque_material", material)
	leaf.set_meta("made", "rock")
	holder.add_child(leaf)
	# Set into the ground by BOULDER_SINK where it lies level, and never over the frame's foot: in a natural side that is the
	# lowest ground drawn under its whole footprint (RoomSides.door_seat()), so on a slope its low side stands on the land and its
	# high side is in it. It stood on the ground under its middle alone, sunk, and hung 0.35 over the low side of 15257's way north
	# (FIX.255), whatever the seat.
	var ground: float = minf(ground_at(view, holder, turn, Vector3.ZERO) - tall * BOULDER_SINK, 0.0)
	var pivot := Vector3(1.3 + BOULDER_PIVOT * BOULDER_WIDTH, 0.0, 0.0)
	var foot := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	# From the pivot to the boulder's foot in the middle of the gap, in the mesh's own units.
	var offset := Transform3D(Basis(), Vector3(-pivot.x / stretch.x, ground / stretch.y, 0.0) - foot)
	hang_leaf(view, leaf, turn, Vector3.DOWN, pivot, stretch, offset, BOULDER_ROLL)
	if heap:
		heap_stones(view, leaf, bounds, stretch, rng)
	# Its shoulders: a lower stone of the bank either side of the gap, a little beyond the way, so that the boulder lies
	# in a bank of rocks even where the band leaves the side bare (a slope steeper than it grows on): Blind Gulch's
	# rock (7945 east) stood alone in the open. Beyond the way, so that the boulder rolls clear of them into the room.
	var stones: Array[String] = NatureKit.present(NatureKit.BANK_ROCKS)
	for sign_value: float in [-1.0, 1.0]:
		var stone_piece: String = stones[rng.randi() % stones.size()]
		var stone_mesh: Mesh = NatureKit.mesh(stone_piece)
		if stone_mesh == null:
			continue
		var stone_bounds: AABB = stone_mesh.get_aabb()
		var size: float = rng.randf_range(1.5, 2.0)
		var scale: float = size / maxf(maxf(stone_bounds.size.x, stone_bounds.size.z), 0.01)
		var high: float = minf(stone_bounds.size.y * scale, rng.randf_range(1.1, 1.6))
		var at := Vector3(sign_value * (1.3 + size * 0.45), 0.0, rng.randf_range(0.35, 0.6))
		var shoulder := MeshInstance3D.new()
		shoulder.name = "DoorShoulder"
		shoulder.mesh = stone_mesh
		var stone_material: ShaderMaterial = view.shaded_material(stone_mesh, rng.randi() % view.SHADES.size())
		shoulder.material_override = stone_material
		shoulder.set_meta("opaque_material", stone_material)
		var stone_stretch := Vector3(scale, high / maxf(stone_bounds.size.y, 0.01), scale)
		var stone_foot := Vector3(stone_bounds.get_center().x, stone_bounds.position.y, stone_bounds.get_center().z)
		var sunk: float = ground_at(view, holder, turn, at) - high * BOULDER_SINK
		shoulder.transform = turn * Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(stone_stretch),
			Vector3(at.x, sunk, at.z)) * Transform3D(Basis(), -stone_foot)
		holder.add_child(shoulder, true)

## The round stones a vast place's boulder door is (hang_plug_boulder()): the MegaKit's medium rocks, rounded all over.
const PLUG_BOULDERS: Array[String] = ["boulder_round_a", "boulder_round_c", "boulder_round_b"]
## How far a plug overlaps the rock either side of the hole, how far over the leaf's top it stands, and how much deeper
## than the hole it is, so that it bulges a little out of both faces; its height at most so many times what its width's
## scale gives it, so that it stays a round stone.
const PLUG_LIP: float = 0.72
const PLUG_OVER: float = 0.1
const PLUG_DEEPER: float = 0.5
const PLUG_TALLEST: float = 1.5
## How far a plug sinks into the floor.
const PLUG_SINK: float = 0.12

## A vast place's boulder door (TODO FEAT.29, the user's second look at Mithnaur's Vast Cavern, 2026-10-16: "the way to
## the stash does not look like a boulder closing it"): one big round stone of the MegaKit (PLUG_BOULDERS) in the rock's
## hole, `clear` (CaveKit.clear_of(): half its width, the leaf's top, half its depth): PLUG_LIP over the rock either
## side, up to the hole's rounded top, a little deeper than the wall so that it bulges out of both faces, its middle in
## the middle of the wall. Opened it rolls aside about a pivot in the rock beyond the +X jamb, as a bank's boulder
## (hang_boulder_leaf()). Seeded by the edge, so both rooms hang the same stone. False where no such stone is present.
static func hang_plug_boulder(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, clear: Vector3) -> bool:
	var pool: Array[String] = NatureKit.present(PLUG_BOULDERS)
	if pool.is_empty():
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":plug").hash()
	var piece: String = pool[rng.randi() % pool.size()]
	var mesh: Mesh = NatureKit.mesh(piece)
	if mesh == null:
		return false
	var bounds: AABB = mesh.get_aabb()
	var across: float = 2.0 * clear.x + 2.0 * PLUG_LIP
	var wide: float = across / maxf(bounds.size.x, 0.01)
	var stretch := Vector3(wide, clampf((clear.y + PLUG_OVER + PLUG_SINK) / maxf(bounds.size.y, 0.01), wide, wide * PLUG_TALLEST),
		clampf((2.0 * clear.z + PLUG_DEEPER) / maxf(bounds.size.z, 0.01), wide * 0.8, wide * 1.2))
	var leaf := MeshInstance3D.new()
	leaf.name = "DoorLeaf"
	leaf.mesh = mesh
	var material: ShaderMaterial = view.shaded_material(mesh, rng.randi() % view.SHADES.size())
	leaf.material_override = material
	leaf.set_meta("opaque_material", material)
	leaf.set_meta("made", "rock")
	leaf.set_meta("plug", piece)
	holder.add_child(leaf)
	var ground: float = ground_at(view, holder, turn, Vector3.ZERO) - PLUG_SINK
	var pivot := Vector3(clear.x + BOULDER_PIVOT * across, 0.0, 0.0)
	var foot := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	# Turned about its upright by the seed, so that the two copies of the side and no two plugs show the same face.
	var offset := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)), Vector3(-pivot.x / stretch.x, ground / stretch.y, 0.0)) \
		* Transform3D(Basis(), -foot)
	hang_leaf(view, leaf, turn, Vector3.DOWN, pivot, stretch, offset, BOULDER_ROLL)
	return true

## How many smaller stones lie against a heap's boulder, and how big they are across.
const HEAP_STONES: int = 6
const HEAP_SIZE := Vector2(1.0, 1.8)

## The smaller stones of a heap (hang_boulder_leaf()): children of the boulder `leaf`, placed in its own units (its
## `bounds`, its `stretch`), half on each face, spread along its width and a little past its flanks, their feet at the
## boulder's own foot and a little under it, each turned and sized by `rng` (the edge's seed: both rooms build the same).
static func heap_stones(view: MapRoomView, leaf: MeshInstance3D, bounds: AABB, stretch: Vector3, rng: RandomNumberGenerator) -> void:
	var stones: Array[String] = NatureKit.present(NatureKit.BANK_ROCKS)
	if stones.is_empty():
		return
	var foot := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	var wide: float = bounds.size.x * stretch.x
	var deep: float = bounds.size.z * stretch.z
	for index: int in range(HEAP_STONES):
		var mesh: Mesh = NatureKit.mesh(stones[rng.randi() % stones.size()])
		if mesh == null:
			continue
		var own: AABB = mesh.get_aabb()
		var size: float = rng.randf_range(HEAP_SIZE.x, HEAP_SIZE.y)
		var scale: float = size / maxf(maxf(own.size.x, own.size.z), 0.01)
		var face: float = -1.0 if index % 2 == 0 else 1.0
		# In units of the room, from the boulder's foot: along its width, out from a face, sunk a little.
		var at := Vector3(lerpf(-0.6, 0.6, (index / 2 + rng.randf_range(0.1, 0.9)) / (HEAP_STONES / 2.0)) * wide,
			-size * rng.randf_range(0.05, 0.18), face * (deep * 0.38 + size * rng.randf_range(0.15, 0.4)))
		var stone := MeshInstance3D.new()
		stone.name = "DoorHeap"
		stone.mesh = mesh
		var material: ShaderMaterial = view.shaded_material(mesh, rng.randi() % view.SHADES.size())
		stone.material_override = material
		stone.set_meta("opaque_material", material)
		# The leaf is stretched: the stone's own size and place are taken back out of that stretch.
		var unstretch := Basis.from_scale(Vector3(1.0 / stretch.x, 1.0 / stretch.y, 1.0 / stretch.z))
		stone.transform = Transform3D(unstretch * Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3.ONE * scale),
			foot + unstretch * at) * Transform3D(Basis(), -Vector3(own.get_center().x, own.position.y, own.get_center().z))
		leaf.add_child(stone, true)

## The colour of a gate's and a fence's timber, authored in sRGB.
const GATE_TIMBER := Color(0.36, 0.27, 0.17)
## How tall a fence stands, and its gate (FenceDoors.build_fence_doorway()); a palisade's stakes.
const FENCE_HEIGHT: float = 1.3
const PALISADE_HEIGHT: float = 2.3
## Half the gap a gate fills, between the inner faces of its posts.
const GATE_HALF: float = 1.3
## How far apart a fence's posts stand, at most; a palisade's stakes.
const FENCE_BAY: float = 2.3
const PALISADE_STAKE: float = 0.34

## How tall a door of growth stands at least (hang_growth_leaves()).
const GROWTH_HEIGHT: float = 2.6
## How far each half of a door of growth bends aside opening (hang_growth_leaves()): square, clearing the way (FIX.392).
const GROWTH_PART: float = PI / 2.0

## A door that is a piece of the wall (the record's leaf "wall"): a slab of the wall's own stuff
## filling the gap flush with both faces, with no frame, no arch and no trim, so that shut the wall reads unbroken;
## it turns into the room on a jamb (hang_slab()). What the secret kit leaf is (hang_kit_leaf()), for the
## whole of the wall: in rock or dressed stone (`kit_family`) the kit's own wall piece, both faces of it, over the
## four units the gap leaves (CaveKit.segments() without an arch); in a wall of boxes a box of the wall's stone
## under its lintel. The doors called wall, panel, board or plank -- 48 of them across the sides of adra.xml --
## were a timber door in a pale frame.
##
## Returns the leaf, with its room face's depth from the side (`near`) and its far face's (`far`) as fields,
## which a bookcase on it stands against (hang_furniture_leaf()).
static func hang_slab_leaf(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, kit_family: String) -> DoorSlab:
	var leaf := DoorSlab.new()
	leaf.name = "DoorLeaf"
	var rest := Transform3D.IDENTITY
	var half: float
	var near: float
	var far: float
	var material: Material
	# The wall kit's own wall where the side wears one (MapRoomView.side_kits: the dwarven halls' courses), as the walls either
	# side of the gap: the family's plain wall stood as a flat brown panel in a dwarven wall (119183 west, 2026-10-29).
	var wall_kit: String = view.side_kits[side] if side < view.side_kits.size() and not kit_family.is_empty() else ""
	var kit_wall: Mesh = CaveKit.mesh("wall", kit_family, wall_kit) if not kit_family.is_empty() else null
	if kit_wall != null:
		half = CaveKit.SEGMENT * 0.5 - 0.03
		leaf.mesh = slab_mesh(kit_family, 2.0 * half, wall_kit)
		var bounds: AABB = leaf.mesh.get_aabb()
		near = -bounds.position.z
		far = bounds.end.z
		# One of the shades the wall round it is drawn in (vary_wall()), chosen by the edge, so both rooms agree.
		var rng := RandomNumberGenerator.new()
		rng.seed = (view.edge_key(side) + ":slab").hash()
		material = view.shaded_material(kit_wall, rng.randi() % view.SHADES.size() if kit_family == "natural" else 1 + rng.randi() % 3)
	else:
		half = 1.2 - 0.03
		var height: float = 2.4 - 0.03
		var shape := ShapeLibrary.make_box(Vector3(2.0 * half, height, 0.2))
		leaf.mesh = shape
		rest = Transform3D(Basis(), Vector3(0.0, height * 0.5, 0.0))
		near = 0.2 * 0.5
		far = near
		material = view.stone[0]
	leaf.material_override = material
	leaf.set_meta("opaque_material", material)
	leaf.set_meta("made", "wall")
	leaf.near = near
	leaf.far = far
	leaf.rest = rest
	holder.add_child(leaf)
	leaf.half = half
	hang_slab(view, leaf, turn, far)
	return leaf

## How far a slab of the wall turns: a quarter, standing out of the jamb square to the wall.
const SLAB_SWING: float = PI / 2.0

## Hangs a slab of the wall (hang_slab_leaf()) on the +X jamb at its far edge, `far` out of the side, so that it
## turns a quarter into the room with its thickness going into the jamb: the gap is left clear from jamb to jamb,
## and the slab stands out of the jamb square to the wall, a wall's thickness short of the room's middle. A timber
## leaf is hinged at the room's face and its thickness turns into the opening, which is nothing for a plank and
## half the gap for a slab two units thick.
static func hang_slab(view: MapRoomView, leaf: DoorSlab, turn: Transform3D, far: float) -> void:
	var hinge := Vector3(leaf.half, 0.0, far)
	hang_leaf(view, leaf, turn, Vector3.DOWN, hinge, Vector3.ONE, Transform3D(Basis(), -hinge) * leaf.rest, SLAB_SWING)

## Both faces of the kit's wall piece in `family`, `width` across, as one mesh: a slab of the wall as thick as the
## wall. One mesh, so that it is one leaf and fades with the wall as one piece (Chamber.wall_meshes()).
static var _slabs: Dictionary[String, Mesh] = {}

static func slab_mesh(family: String, width: float, kit: String = "") -> Mesh:
	var key: String = "%s:%s:%.3f" % [family, kit, width]
	if _slabs.has(key):
		return _slabs[key]
	var wall: Mesh = CaveKit.mesh("wall", family, kit)
	if wall == null:
		return null
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stretch := Basis.from_scale(Vector3(width / CaveKit.SEGMENT, 1.0, CaveKit.FACE_DEPTH))
	# The face towards the room and the one towards the room across, back to back as build_cave_boundary() sets them.
	for yaw: float in [0.0, PI]:
		tool.append_from(wall, 0, Transform3D(Basis(Vector3.UP, yaw) * stretch, Vector3.ZERO))
	var mesh: ArrayMesh = tool.commit()
	mesh.surface_set_material(0, wall.surface_get_material(0))
	_slabs[key] = mesh
	return mesh

## The piece a door of furniture is, by the word of its name (MapPresentation.FURNITURE_DOOR): a bookcase is the
## procedural shelf the rooms' own bookshelves are (RoomObjectView), the rest pieces of the committed packs
## (NatureKit), each a box of timber where its pack is missing. `width` is its share of the gap's width, `height`
## and `depth` in units (a height of 0 is as tall as it is wide); `lie` 1 turns a cask onto its side, its end to the
## room, and 2 stands a coffin on its end. No deeper than 0.4, so that the thing stands behind the exit's mark and
## its words, 1.5 in from the side (build_exit_marker()): a bookcase 0.55 deep hid the "ONE WAY" of the Small
## Library (4663).
const FURNITURE_PIECES: Array[Dictionary] = [
	{"words": "bookcase|bookshel|shel|cabinet|cupboard|wardrobe|closet|dresser|racks?$", "piece": "shelf", "width": 0.9, "height": 3.2, "depth": 0.4, "lie": 0},
	{"words": "barrel|cask|firkin|keg", "piece": "barrel_wood", "width": 0.8, "height": 0.0, "depth": 0.4, "lie": 1},
	{"words": "coffin|sarcophag|tomb", "piece": "coffin", "width": 0.42, "height": 2.3, "depth": 0.4, "lie": 2},
	{"words": "altar", "piece": "altar_stone", "width": 0.75, "height": 1.1, "depth": 0.4, "lie": 0},
	{"words": "desk|table", "piece": "table", "width": 0.8, "height": 0.95, "depth": 0.4, "lie": 0},
	# A statue or a pillar that moves aside (docs/current/room-rendering.md, "Doors"): the Small Alcove's
	# statuary (38018) was a timber door in an arch.
	{"words": "statu|sculpt|idol|effigy", "piece": "statue", "width": 0.6, "height": 2.6, "depth": 0.5, "lie": 0},
	{"words": "pillar|column", "piece": "column", "width": 0.6, "height": 3.2, "depth": 0.5, "lie": 0},
	{"words": "fireplace|hearth", "piece": "hearth", "width": 0.9, "height": 1.6, "depth": 0.5, "lie": 0},
	{"words": "", "piece": "crate", "width": 0.45, "height": 1.3, "depth": 0.4, "lie": 0},
]

## The piece a baked door of furniture is (the bake: `piece` and `piece_size`): {"piece", "width", "height", "depth", "lie"}; a crate
## where the record names none.
static func baked_piece(door: Dictionary) -> Dictionary:
	var size: Dictionary = door.get("piece_size", {})
	return {"piece": str(door.get("piece", "crate")), "width": float(size.get("width", 0.45)), "height": float(size.get("height", 1.3)),
		"depth": float(size.get("depth", 0.4)), "lie": int(size.get("lie", 0))}

## A door of furniture (the record's leaf "furniture"): a piece of the wall that turns
## (hang_slab_leaf()) with the thing standing against it, on the face or faces of the wall whose room speaks of it
## (door_faces), so that the two swing as one: the bookcase that opens on a passage, the barrel with a way behind
## it. The thing is the leaf's child, standing on the floor inside the gap's width; it is scenery, as a room's props
## are, and does not fade with the wall. The five doors called shelf, the two sarcophagi and the two coffins across
## sides of adra.xml were a timber door in a pale frame.
static func hang_furniture_leaf(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, kit_family: String, door: Dictionary = {}) -> DoorSlab:
	var leaf: DoorSlab = hang_slab_leaf(view, holder, turn, side, kit_family)
	leaf.set_meta("made", "furniture")
	var spec: Dictionary = baked_piece(door)
	var gap: float = CaveKit.SEGMENT if not kit_family.is_empty() else 2.0 * 1.2
	var tall: float = leaf.mesh.get_aabb().size.y - 0.1
	var width: float = gap * float(spec["width"])
	var height: float = minf(float(spec["height"]) if float(spec["height"]) > 0.0 else width, tall)
	if float(spec["height"]) <= 0.0:
		width = height
	var depth: float = float(spec["depth"]) * (1.0 if not kit_family.is_empty() else 0.7)
	var faces: int = view.door_faces[side] if side < view.door_faces.size() else 3
	var rest: Transform3D = leaf.rest
	for face: int in [1, 2]:
		if faces & face == 0:
			continue
		var piece: Node3D = furniture_node(view, str(spec["piece"]), int(spec["lie"]), Vector3(width, height, depth))
		piece.name = "Furniture%d" % face
		# Its front towards the room of its face: the pieces are modelled looking along +Z, and this room is -Z.
		var at: Transform3D = Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, -leaf.near - depth * 0.5)) \
			if face == 1 else Transform3D(Basis(), Vector3(0.0, 0.0, leaf.far + depth * 0.5))
		piece.transform = rest.affine_inverse() * at * piece.transform
		piece.set_meta("face", face)
		leaf.add_child(piece)
	leaf.set_meta("piece", str(spec["piece"]))
	# Hinged at the far edge of all of it, so that the thing on the far face turns into the jamb too.
	if faces & 2:
		hang_slab(view, leaf, turn, leaf.far + depth)
	return leaf

## The statue's model where a door's furniture is a statue (furniture_node()).
const STATUE_MODEL: String = "made_statue_figure"

## A piece of furniture `size` across, tall and deep, standing with the middle of its foot at the origin and its
## front along +Z: a pack piece fitted by its bounds, the procedural shelf, or a box of timber.
static func furniture_node(view: MapRoomView, piece: String, lie: int, size: Vector3) -> Node3D:
	# A statue is the statue kind's own model, the hooded figure of no people in particular (data/props/rules.json): the
	# user, 2026-10-10, "We generated enough statue to fix this silly prop". The built figure only without the model.
	if piece == "statue" and NatureKit.mesh(STATUE_MODEL) != null:
		piece = STATUE_MODEL
	# A shelf, a statue and a hearth are the room's own objects (RoomObjectView), fitted to the gap.
	if piece in ["shelf", "statue", "hearth"]:
		var shelf := RoomObjectView.new()
		shelf.build(piece)
		var bounds := AABB()
		for child: Node in shelf.get_children():
			var part := child as MeshInstance3D
			if part != null:
				bounds = part.transform * part.mesh.get_aabb() if bounds.size == Vector3.ZERO else bounds.merge(part.transform * part.mesh.get_aabb())
		shelf.transform = fitted(bounds, Basis(), size)
		var holder := Node3D.new()
		holder.add_child(shelf)
		return holder
	var mesh: Mesh = NatureKit.mesh(piece) if NatureKit.available() else null
	var node := MeshInstance3D.new()
	if mesh == null:
		var shape := ShapeLibrary.make_box(size)
		node.mesh = shape
		node.material_override = Palette.shade(null, Color(0.32, 0.23, 0.14), 1.0, 0.0, Palette.DETAIL_NONE)
		node.position = Vector3(0.0, size.y * 0.5, 0.0)
		return node
	node.mesh = mesh
	for surface: int in range(mesh.get_surface_count()):
		node.set_surface_override_material(surface, view.kit_surface_material(mesh, surface))
	# A cask onto its side, its end to the room; a coffin onto its foot, its lid to the room and its head up (the
	# pack models the head at -Z).
	var laid := Basis(Vector3.RIGHT, PI / 2.0) if lie > 0 else Basis()
	node.transform = fitted(mesh.get_aabb(), laid, size)
	return node

## The transform that turns `bounds` by `turn` and fits it to `size`, the middle of its foot at the origin.
static func fitted(bounds: AABB, turn: Basis, size: Vector3) -> Transform3D:
	var turned: AABB = Transform3D(turn, Vector3.ZERO) * bounds
	var stretch := Vector3(size.x / maxf(turned.size.x, 0.01), size.y / maxf(turned.size.y, 0.01), size.z / maxf(turned.size.z, 0.01))
	var result := Transform3D(Basis.from_scale(stretch) * turn, Vector3.ZERO)
	var placed: AABB = result * bounds
	result.origin = -Vector3(placed.get_center().x, placed.position.y, placed.get_center().z)
	return result

## The colours a hanging is woven in, muted: a red, an ochre, a green and a blue for a tapestry or a curtain, grey
## for a web and brown for a hide.
const CLOTH_COLOURS: Array[Color] = [Color(0.28, 0.15, 0.12), Color(0.34, 0.27, 0.15), Color(0.19, 0.24, 0.17), Color(0.17, 0.20, 0.26)]

const WEB_COLOUR := Color(0.62, 0.62, 0.60)

const HIDE_COLOUR := Color(0.30, 0.22, 0.15)

# The names of hangings that hang nearly flat -- a tapestry, a banner, a picture, a web, a carpet -- rather than
# in the deep folds of a curtain, a drape or a hide.
# (the list: data/vocab/room_words.json, "room_doors.CLOTH_FLAT")
static var _cloths: Dictionary[String, Mesh] = {}

## A hanging `width` by `height`, centred on itself as a box is, in vertical folds as deep as its name says
## (CLOTH_FLAT): a plain box read as a painted board. One sheet drawn from both sides, one mesh and one material, so
## that it is one leaf and fades with the wall as one piece. Made once per size and kind.
static func hanging_sheet(width: float, height: float, make: String) -> Mesh:
	var flat: bool = make in ["web", "woven"]
	var key: String = "%.2f:%.2f:%s" % [width, height, flat]
	if _cloths.has(key):
		return _cloths[key]
	# Peak to peak, and how many folds across.
	var depth: float = 0.035 if flat else 0.12
	var folds: int = maxi(2, roundi(width / (1.1 if flat else 0.42)))
	var steps: int = folds * 4
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each face its own smooth group, so the two faces of the one sheet are shaded apart.
	for face: int in range(2):
		tool.set_smooth_group(face)
		for i: int in range(steps):
			var corners: Array[Vector3] = []
			for step: int in [i, i + 1]:
				var x: float = -width * 0.5 + width * float(step) / float(steps)
				var z: float = depth * 0.5 * sin(TAU * float(folds * step) / float(steps))
				corners.append(Vector3(x, -height * 0.5, z))
				corners.append(Vector3(x, height * 0.5, z))
			# a b at the foot, c d at the top; one winding for one face, the other for the other.
			var order: Array[int] = [0, 1, 3, 0, 3, 2]
			if face == 1:
				order.assign([0, 3, 1, 0, 2, 3])
			for index: int in order:
				var corner: Vector3 = corners[index]
				tool.set_uv(Vector2(corner.x / width + 0.5, 0.5 - corner.y / height))
				tool.add_vertex(corner)
	tool.generate_normals()
	var mesh: ArrayMesh = tool.commit()
	_cloths[key] = mesh
	return mesh

## What a hanging of the baked make `make` (the bake: web, woven, hide, folded) is drawn in, chosen by `key` among the cloths. Woven is
## woven (woven_source()); folded or hide is plain; a web is a grey veil the gap shows through (web_material()).
static func hanging_dress(make: String, key: String) -> Material:
	if make == "web":
		return web_material()
	var colour: Color = HIDE_COLOUR if make == "hide" else CLOTH_COLOURS[absi(key.hash()) % CLOTH_COLOURS.size()]
	var woven: bool = make == "woven"
	return Palette.shade(woven_source() if woven else null, colour, 1.0, 0.0, Palette.DETAIL_NONE)

static var _woven: StandardMaterial3D
static var _web: StandardMaterial3D

## A web across a way: a grey veil, mostly see-through, drawn from both sides. Opaque it stood in a cave as a pale
## board. Made once.
static func web_material() -> StandardMaterial3D:
	if _web == null:
		_web = StandardMaterial3D.new()
		_web.albedo_color = web_colour()
		_web.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_web.cull_mode = BaseMaterial3D.CULL_DISABLED
		_web.roughness = 1.0
	return _web

## The veil's colour: the web's grey, or a plain mist while spiders are drawn as ladybirds (SpiderComfort).
static func web_colour() -> Color:
	return SpiderComfort.MIST_COLOUR if SpiderComfort.ladybirds else Color(WEB_COLOUR, 0.3)

## The weave a tapestry or a carpet is drawn with, in grey for its colour to tint: a darker border, two bands and
## a lozenge in the middle, so that a hanging reads as woven rather than as a painted board. Made once.
static func woven_source() -> StandardMaterial3D:
	if _woven != null:
		return _woven
	var size := Vector2i(16, 12)
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	for y: int in range(size.y):
		for x: int in range(size.x):
			var grey: float = 0.85
			var lozenge: float = absf(x - 7.5) / 8.0 + absf(y - 5.5) / 6.0
			if x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1:
				grey = 0.5
			elif y == 2 or y == size.y - 3:
				grey = 0.68
			elif lozenge < 0.3:
				grey = 1.0
			elif lozenge < 0.42:
				grey = 0.66
			image.set_pixel(x, y, Color(grey, grey, grey))
	_woven = StandardMaterial3D.new()
	_woven.albedo_texture = ImageTexture.create_from_image(image)
	return _woven

## A door of cloth (the record's leaf "cloth"): a tapestry, a curtain or a web hung from the top of the
## gap over the face of the wall, with no frame, and lifted about its top edge into the room when the way opens,
## showing the gap behind it. On the face or faces whose room speaks of it (door_faces): the one towards this room in
## the wall group, fading with the wall, and the one towards the room across in `frame`, each lifting into its own
## room. In rock or dressed stone the wall is closed over the hanging by a lintel of the wall's own stone.
static func hang_cloth_leaf(view: MapRoomView, holder: Node3D, frame: Node3D, turn: Transform3D, side: int, kit_family: String, make: String = "folded") -> void:
	var kit_wall: Mesh = CaveKit.mesh("wall", kit_family) if not kit_family.is_empty() else null
	var width: float
	var top: float
	var near: float
	if kit_wall != null:
		var bounds: AABB = kit_wall.get_aabb()
		width = CaveKit.SEGMENT + 0.1
		top = 3.3
		near = -bounds.position.z * CaveKit.FACE_DEPTH
		# The wall over the hanging: both faces of a piece of it, pressed down to the height it closes.
		var lintel := MeshInstance3D.new()
		lintel.name = "Lintel"
		lintel.mesh = slab_mesh(kit_family, CaveKit.SEGMENT)
		var material: ShaderMaterial = view.shaded_material(kit_wall, 1 if kit_family != "natural" else 2)
		lintel.material_override = material
		lintel.set_meta("opaque_material", material)
		var high: float = bounds.end.y
		lintel.transform = turn * Transform3D(Basis.from_scale(Vector3(1.0, (high - (top - 0.1)) / high, 1.0)), Vector3(0.0, top - 0.1, 0.0))
		holder.add_child(lintel)
	else:
		width = 2.0 * 1.2 + 0.2
		top = 2.4 + 0.1
		near = 0.2 * 0.5
	var height: float = top - 0.05
	var faces: int = view.door_faces[side] if side < view.door_faces.size() else 3
	# One web across the gap, not one on each face: two veils one behind the other stood as a pale board.
	if make == "web" and faces == 3:
		faces = 1
	for face: int in [1, 2]:
		if faces & face == 0:
			continue
		var leaf := MeshInstance3D.new()
		leaf.name = "DoorLeaf"
		leaf.mesh = hanging_sheet(width, height, make)
		var depth: float = leaf.mesh.get_aabb().size.z
		var material: Material = hanging_dress(make, view.edge_key(side))
		leaf.material_override = material
		leaf.set_meta("opaque_material", material)
		leaf.set_meta("made", "cloth")
		leaf.set_meta("face", face)
		# This room is -Z and the one across +Z: the hinge runs along the top edge at the face, and the hanging
		# lifts towards its own room.
		var out: float = -1.0 if face == 1 else 1.0
		var hinge := Vector3(0.0, top, out * (near + 0.03))
		var rest := Transform3D(Basis(), Vector3(0.0, top - height * 0.5, out * (near + 0.03 + depth * 0.5)))
		(holder if face == 1 else frame).add_child(leaf)
		hang_leaf(view, leaf, turn, Vector3.RIGHT if face == 1 else Vector3.LEFT, hinge, Vector3.ONE,
			Transform3D(Basis(), -hinge) * rest, 1.1)

## Two posts and a lintel standing in the gap, and a plank leaf the size of what they leave.
##
## `rustic`: the door stands in a bank of boulders or a thicket, not in a wall (build_side()), and its frame is
## dark timber, a shade darker than its leaf, rather than the dressed stone's pale trim.
static func build_box_doorway(view: MapRoomView, frame: Node3D, turn: Transform3D, secret: bool, rustic: bool = false, gap: float = NAN, tall: float = NAN) -> void:
	# Rustic timber is drawn through the palette like the stones round it, so it darkens with them at night: in
	# the plain material the door out of Emyn-nu-Fuin stood out bright against the dark rocks.
	var frame_material: Material = view.make_material(Color("91b1b0")) if secret \
		else Palette.shade(null, Color(0.24, 0.18, 0.12), 1.0, 0.0, Palette.DETAIL_NONE) if rustic else view.trim
	if is_nan(gap):   # `gap`: the bake's posts stand round a gap that wide (FEAT.67 P2.2 S2), the leaf alone fills it
		for sign_value: float in [-1.0, 1.0]:
			var post: MeshInstance3D = view.box(frame, Vector3.ZERO, Vector3(0.32, 2.4, 0.24), frame_material)
			post.transform = turn * Transform3D(Basis(), Vector3(sign_value * 1.25, 2.4 / 2.0, 0.0))
		var lintel: MeshInstance3D = view.box(frame, Vector3.ZERO, Vector3(2.0 * 1.25 + 0.32, 0.2, 0.24), frame_material)
		lintel.transform = turn * Transform3D(Basis(), Vector3(0.0, 2.4, 0.0))
	# The clear opening: inside the posts, under the lintel.
	var half: float = gap * 0.5 - 0.03 if not is_nan(gap) else 1.25 - 0.32 / 2.0 - 0.03
	var height: float = 2.4 - 0.1 - 0.03 if is_nan(tall) else tall   # `tall`: a baked leaf_size (DoorLeafDispatch)
	var thickness: float = 0.12
	var leaf: MeshInstance3D = view.box(frame, Vector3.ZERO, Vector3(2.0 * half, height, thickness),
		Palette.shade(null, Color(0.32, 0.23, 0.14), 1.0, 0.0, Palette.DETAIL_NONE) if rustic and not secret
		else view.make_material(Color("48545a") if secret else Color(0.32, 0.23, 0.14)))
	leaf.name = "DoorLeaf"
	# A box is centred on itself, so it is carried out from the hinge by half its size. Hinged at
	# the corner of its room face on the jamb, like the kit's leaf.
	hang_leaf(view, leaf, turn, Vector3.DOWN, Vector3(half, 0.0, -0.24 / 2.0), Vector3.ONE,
		Transform3D(Basis(), Vector3(-half, height / 2.0, thickness / 2.0)), DOOR_SWING)

## A door of the wall whose record has a model (`model`): the model over the slab (hang_slab_leaf()), fitted to it and
## turning with it, its carved face to the room the door is hidden from and its plain back to the room it is a door
## from (carved_face()). The statuary door of A Great Hall (34276 south): a dwarf in a niche from the hall, the
## Small Alcove's "moveable slab" from behind (its name reads as furniture, a statue: build_doorway() hangs the slab
## for it). Returns false where there is no model, or it is not installed.
static func dress_model(leaf: MeshInstance3D, name: String, path: String, entry: Dictionary) -> bool:
	if path.is_empty():
		return false
	var mesh: Mesh = CaveKit.loaded("door_model/" + name.to_lower(), path)
	if mesh == null:
		return false
	var slab: AABB = leaf.mesh.get_aabb()
	var own: AABB = mesh.get_aabb()
	# The model's carved face looks along +z; this room's face of the slab is its -z (dress_one_sided()).
	var hidden: int = carved_face(entry)
	var turn := Basis(Vector3.UP, PI) if hidden == 1 else Basis()
	# A little deeper than the slab, which it hides.
	var scale := Vector3(slab.size.x / own.size.x, slab.size.y / own.size.y, (slab.size.z + 0.02) / own.size.z)
	var model := MeshInstance3D.new()
	model.name = "DoorModel"
	model.mesh = mesh
	model.transform = Transform3D(turn, slab.get_center()) * Transform3D(Basis.from_scale(scale), -own.get_center() * scale)
	model.set_meta("door_model", name.to_lower())
	model.set_meta("carved_face", hidden)
	leaf.add_child(model)
	return true

## The face of a door's leaf (1 this room's, 2 the room across's) its model's carving is on (dress_model()): the face of
## the room the door is hidden from. A secret from one side (`shown_face`, MapPresentation.one_sided_face()) is hidden
## from the room whose face is not shown; else the side flagged HIDDEN: this room's own exit (A Great Hall's south,
## 34276), or only the way back (the Small Alcove's north, 38018), whose face is then the hall's. Anything else is
## carved on this room's face.
static func carved_face(entry: Dictionary) -> int:
	var shown: int = int(entry.get("shown_face", 0))
	if shown != 0:
		return 3 - shown
	if "HIDDEN" in entry.get("door_flags", []):
		return 1
	if "HIDDEN" in entry.get("flags_both", []):
		return 2
	return 1

## A secret from one side only (MapPresentation.one_sided_face()): the slab of the wall (hang_slab_leaf()), seamless
## from the room it is hidden from, and on the face towards the room it is an ordinary door from (`face`, 1 this
## room's, 2 the room across's) a timber leaf in a frame of the wall's trim, laid on the slab and turning with it:
## from one side a wall, from the other a door.
static func dress_one_sided(view: MapRoomView, leaf: DoorSlab, face: int) -> void:
	var out: float = -1.0 if face == 1 else 1.0
	var skin: float = leaf.near if face == 1 else leaf.far
	var back: Transform3D = leaf.rest.affine_inverse()
	var post: float = minf(1.25, leaf.half - 0.32 * 0.5)
	var lintel: float = minf(2.4, leaf.mesh.get_aabb().size.y - 0.15)
	var depth: float = 0.06
	var z: float = out * (skin + depth * 0.5)
	var timber: StandardMaterial3D = view.make_material(Color(0.32, 0.23, 0.14))
	# The leaf between the posts, the two posts, and the lintel over them.
	var pieces: Array[Array] = [
		[Vector3(0.0, (lintel - 0.1) * 0.5, z), Vector3(2.0 * post - 0.32, lintel - 0.1, depth), timber],
		[Vector3(-post, lintel * 0.5, z), Vector3(0.32, lintel, depth * 1.6), view.trim],
		[Vector3(post, lintel * 0.5, z), Vector3(0.32, lintel, depth * 1.6), view.trim],
		[Vector3(0.0, lintel, z), Vector3(2.0 * post + 0.32, 0.2, depth * 1.6), view.trim]]
	for piece: Array in pieces:
		var node: MeshInstance3D = view.box(leaf, Vector3.ZERO, piece[1], piece[2])
		node.transform = back * Transform3D(Basis(), piece[0])
		node.set_meta("one_sided", face)

