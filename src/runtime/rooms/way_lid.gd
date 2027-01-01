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
const ASIDE: float = PI / 2.0

## What the leaves of a door on a side are called: one, or two for a door of growth that parts.
const LEAF_NAMES: Array[String] = ["DoorLeaf", "DoorLeafB"]

static func bars_leaf() -> WallKits.Leaf:
	var bars: WallKits.Leaf = WallKits.iron_gate_leaf()
	return bars if bars != null and ResourceLoader.exists(bars.path) else null

static func lid_of(view: MapRoomView, direction: String) -> Dictionary:
	if view == null:
		return {}
	return view.built_facts.way_lids.get(direction, {})

## What a shut leaf in the arch `arch` must cover, in the leaf's frame `turn`: the opening `clear` the arch's piece cuts (DoorwayOpenings.clear() of
## its file: half its width, its height, half its depth; FIX.922), carried through the arch's own place and stretch. WayOpening is the ONE
## measurer (FIX.922 F5, slice 5): nothing is measured here at run time (CaveKit.opening() stays the tests' check of the table, and the larger
## of two measures sized a climbing way's door by another route than WayObject's). Vector3.ZERO for no opening (nothing to fill).
static func shut_clear(arch: Node, turn: Transform3D, clear: Vector3) -> Vector3:
	var piece := arch as Node3D
	if piece == null or clear == Vector3.ZERO:
		return clear
	var into: Transform3D = turn.affine_inverse() * piece.transform
	var half: float = absf((into.basis * Vector3(clear.x, 0.0, 0.0)).x) + absf((into.basis * Vector3(clear.x, 0.0, 0.0)).z)
	var top: float = (into * Vector3(0.0, clear.y, 0.0)).y
	return Vector3(half, top, clear.z)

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

static func aside_hinge(gap_half: float, near: float, far: float) -> Vector3:
	return Vector3(gap_half + (far - near) * 0.5, 0.0, (near + far) * 0.5)

## Turns a hung leaf to `angle` from shut. What a swing's tween calls on every step.
static func turn_leaf(_view: MapRoomView, angle: float, leaf: MeshInstance3D) -> void:
	# Swung away (set_door_open()), it turns the other way about its edge on the far face of its place shut
	# (Door.transform_at()).
	var door: Door = Door.of(leaf)
	door.angle = angle
	leaf.transform = door.transform_at(angle)
	if door.lift_holder != null:
		door.lift_holder.visible = not is_equal_approx(angle, door.open_angle)
	if door.laid != null:
		door.laid.visible = not is_zero_approx(angle)
		leaf.visible = not is_equal_approx(angle, door.open_angle)
		InsideOnly.look_again(leaf)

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

const OUTSIDE_BOUNDS: StringName = &"outside_leaf_bounds"

## The bounds of a leaf and everything standing on it, in the frame `local` carries the leaf's own into.
static func leaf_bounds(node: Node3D, local: Transform3D) -> AABB:
	var bounds := AABB()
	var started: bool = false
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		bounds = local * (node as MeshInstance3D).mesh.get_aabb()
		started = true
	for child: Node in node.get_children():
		if child is Node3D and not child.has_meta(OUTSIDE_BOUNDS):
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
	var back: int = (side + 2) % 4
	for other: MapRoomView in views_across(view, side):
		if not other.freed_sides.has(back):
			return [other, Grid.SIDES[back]]
	return [view, direction]

static func views_across(view: MapRoomView, side: int) -> Array[MapRoomView]:
	var found: Array[MapRoomView] = []
	var window: Node = view.get_parent()
	var views: Variant = window.get("views") if window != null else null
	var catalogue: MapCatalogue = window.get("catalogue") as MapCatalogue if window != null else null
	if not views is Dictionary or catalogue == null or (views as Dictionary).get(view.id) != view:
		return found
	for candidate: String in catalogue.layout.beside(view.id, side):
		var other: MapRoomView = (views as Dictionary).get(candidate) as MapRoomView
		if other != null:
			found.append(other)
	return found

static func edge_key(view: MapRoomView, side: int) -> String:
	var window: Node = view.get_parent()
	var catalogue: MapCatalogue = window.get("catalogue") as MapCatalogue if window != null else null
	var ways: BakedEdges = BakedEdges.of(catalogue) if catalogue != null else null
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	return pieces.key_of(ways, view.id, side) if pieces != null else ""

static func fronts_beyond(view: MapRoomView, direction: String) -> Array[MapRoomView]:
	var found: Array[MapRoomView] = []
	var window: Node = view.get_parent()
	var holder: Node = window.get("house_fronts") as Node if window != null else null
	var catalogue: MapCatalogue = window.get("catalogue") as MapCatalogue if window != null else null
	if holder == null or catalogue == null:
		return found
	var fronts: Dictionary = holder.get("fronts")
	for target: String in catalogue.room_table.leads(view.id, direction):
		if fronts.has(target):
			found.append(fronts[target] as MapRoomView)
	return found

static func door_parts(view: MapRoomView, direction: String) -> Array[MeshInstance3D]:
	var faces: Array = [[view, direction]]
	var side: int = Grid.SIDES.find(direction)
	var edge: String = edge_key(view, side) if side >= 0 else ""
	if not edge.is_empty():
		var back: int = (side + 2) % 4
		for other: MapRoomView in views_across(view, side):
			if edge_key(other, back) == edge:
				faces.append([other, Grid.SIDES[back]])
	if side >= 0:
		for front: MapRoomView in fronts_beyond(view, direction):
			faces.append([front, Grid.SIDES[(side + 2) % 4]])
	var parts: Array[MeshInstance3D] = []
	for face: Array in faces:
		var at: MapRoomView = face[0]
		var named: String = face[1]
		parts.append_array(shown_leaves(at, named))
		for mesh: MeshInstance3D in WayObject.meshes_at(at, named):
			if mesh.is_visible_in_tree() and not parts.has(mesh):
				parts.append(mesh)
	if direction in MapLayout.VERTICAL:
		parts.append_array(path_parts(view, direction))
	return parts

static func path_parts(view: MapRoomView, direction: String) -> Array[MeshInstance3D]:
	var parts: Array[MeshInstance3D] = []
	var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
	if not anchor.has("ground_way") or str(lid_of(view, direction).get("leaf", "")) != "none":
		return parts
	var planned: Dictionary = anchor["ground_way"]
	var far: String = str(planned["hi"]) if str(planned["lo"]) == view.id else str(planned["lo"])
	var faces: Array = [[view, direction]]
	var window: Node = view.get_parent()
	var views: Variant = window.get("views") if window != null else null
	if views is Dictionary and (views as Dictionary).get(far) is MapRoomView:
		faces.append([(views as Dictionary)[far], "down" if direction == "up" else "up"])
	for face: Array in faces:
		for drawn: Node in (face[0] as MapRoomView).find_children("*", "Node3D", true, false):
			if str(drawn.get_meta(&"way_path", "")) != str(face[1]):
				continue
			for mesh: MeshInstance3D in drawn.find_children("*", "MeshInstance3D", true, false):
				if mesh.is_visible_in_tree():
					parts.append(mesh)
	return parts

static func shown_leaves(view: MapRoomView, direction: String) -> Array[MeshInstance3D]:
	return door_leaves(view, direction).filter(func(leaf: MeshInstance3D) -> bool: return leaf.is_visible_in_tree())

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
	swing_leaves(view, leaves, open, animate, away)
	return not leaves.is_empty()

static func swing_leaves(view: MapRoomView, leaves: Array[MeshInstance3D], open: bool, animate: bool = true, away: bool = false) -> void:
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
		if open and absf(door.axis.y) > 0.99 and away != door.away and not door.fixed:
			if away and not door.has_away_hinge:
				door.away_hinge = away_hinge(view, leaf)
				door.has_away_hinge = true
			door.away = away
			from = 0.0
		if not animate or not view.is_inside_tree() or is_equal_approx(from, target):
			turn_leaf(view, target, leaf)
			continue
		var swing: Tween = view.create_tween()
		swing.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		swing.tween_method(func(angle: float) -> void: turn_leaf(view, angle, leaf), from, target, door.seconds * absf(target - from) / open_angle)
		door.tween = swing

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

static func hang_kit_leaf(view: MapRoomView, surface: Node3D, turn: Transform3D, stony: bool, clear: Vector3) -> void:
	var mesh: Mesh = CaveKit.door_leaf(stony)
	if mesh != null:
		hang_own_leaf(view, surface, turn, false, clear, WallKits.plain_leaf(stony), mesh)

static func hang_own_leaf(view: MapRoomView, surface: Node3D, turn: Transform3D, secret: bool, clear: Vector3,
		own: WallKits.Leaf, mesh: Mesh, finish: Array = []) -> void:
	var bounds: AABB = mesh.get_aabb()
	var tall: float = clear.y / bounds.size.y
	var leaves: int = own.count_in(Vector2(2.0 * clear.x, clear.y))
	var pair: bool = leaves == 2
	var across: float = 2.0 * clear.x / (bounds.size.x * leaves)
	var scale := Vector3(across, tall, minf(across, tall))
	var off: Vector3 = (bounds.size - own.size).abs()
	if maxf(off.x, maxf(off.y, off.z)) > 0.01 and not mesh.has_meta("leaf_size_warned"):
		mesh.set_meta("leaf_size_warned", true)
		push_warning("WayLid: the door leaf %s is %s as modelled, its entry says %s" % [own.path, bounds.size, own.size])
	var material: ShaderMaterial = view.kit_material(mesh)
	if finish.size() == 3:
		material = finished(mesh, finish)
	elif secret:
		material = Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, WallKits.OWN_COLOUR * Color(0.74, 0.80, 0.80), 0.0)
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
		var hinge_x: float = reach * (1.0 if pair else 0.5)
		var hinge := Vector3(-hinge_x if left else hinge_x, 0.0, -clear.z)
		hang_leaf(view, leaf, turn, Vector3.UP if left else Vector3.DOWN, hinge,
			Vector3(-scale.x if left else scale.x, scale.y, scale.z), corner, DOOR_SWING)
		hang_ring(leaf, HouseKitCrown.leaf_ring(own.path), scale)

const RING_MESH: StringName = &"leaf_ring"
static func hang_ring(leaf: MeshInstance3D, ring: Dictionary, scale: Vector3) -> void:
	if ring.is_empty():
		return
	if not leaf.mesh.has_meta(RING_MESH):
		leaf.mesh.set_meta(RING_MESH, HouseKitCrown.ring_mesh(ring))
	var at: Array = TypedRead.arr(ring, "at")
	var even: float = minf(scale.x, scale.y)
	var held: MeshInstance3D = HouseKitCrown.add_shared(leaf, "Ring", leaf.mesh.get_meta(RING_MESH), MaterialLibrary.standard(Color("211f20"), 0.54, 0, 0.55))
	held.transform = Transform3D(Basis.from_scale(Vector3(even / scale.x, even / scale.y, 1.0)), Vector3(float(at[0]), float(at[1]), 0.0))
	held.set_meta(OUTSIDE_BOUNDS, true)

static func finished(mesh: Mesh, finish: Array) -> ShaderMaterial:
	return Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, Color(finish[0], finish[1], finish[2]), 0.0)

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
	rng.seed = (WayLookSide.of(view, holder, side).edge + ":leaf").hash()
	var piece: String = pool[rng.randi() % pool.size()]
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if mesh == null:
		return
	# Fitted by the piece's own bounds, which reach under its foot and past its nominal width.
	var bounds: AABB = mesh.get_aabb()
	# A rock's rough outline covers far less than its bounds: drawn larger than the hole (CLUMP_FILL), its edges in the rock
	# of the mouth round it, so that no open gap shows round it (FIX.261: half the hole stood open round some).
	var hinge: Vector3 = aside_hinge(width * 0.5, -face, depth - face)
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
	var foot: Vector3 = Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	hang_leaf(view, leaf, turn, Vector3.DOWN, hinge, stretch, Transform3D(Basis(), Vector3(-hinge.x / stretch.x, 0.0, 0.0) - foot), ASIDE)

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
const FOUND_AS: Dictionary = {"branches": "branches", "boulder": "boulder", "rock": "rockdoor", "stonedoor": "slab", "board": "plank", "kit": "kit"}
## The materials of a stone leaf (a kit leaf of them is hung in the grey of stone).
const STONY: Array[String] = ["stone", "rock", "marble", "granite"]

## The tally key of faces that had no leaf and hung the placeholder; the census reads it (a caller's `tally` dictionary: leaf name or
## UNBAKED -> faces).
const UNBAKED: String = "unbaked"
## Every face the map's rooms have hung, by the leaf it hung as, and UNBAKED for each placeholder (the census and the smokes read it): held on the
## map's baked edges (BakedEdges.hung), so it is the map's own and ends with it. An empty one for a view built outside a map.
static func counts(view: MapRoomView) -> Dictionary:
	var build: RoomBuild = view.room_build
	var ways: BakedEdges = BakedEdges.of(build.catalogue) if build != null else null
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
			var own: WallKits.Leaf = WallKits.leaf_of(kit, named)
			var mesh: Mesh = CaveKit.kit_leaf(kit, named)
			if own != null and mesh != null:
				hang_own_leaf(view, surface, turn, secret, clear, own, mesh)
			elif CaveKit.door_leaf() != null:
				hang_kit_leaf(view, surface, turn, secret or stony, clear)
		"":
			count(view, UNBAKED)
