class_name WayLid
extends RefCounted
const LapSpy_way_lid = preload("res://tools/lap_spy.gd")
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
	LapSpy_way_lid.lap("way_lid:28")
	var bars: WallKits.Leaf = WallKits.iron_gate_leaf()
	LapSpy_way_lid.lap("way_lid:29")
	return bars if bars != null and ResourceLoader.exists(bars.path) else null

static func lid_of(view: MapRoomView, direction: String) -> Dictionary:
	LapSpy_way_lid.lap("way_lid:32")
	if view == null:
		LapSpy_way_lid.lap("way_lid:33")
		return {}
	LapSpy_way_lid.lap("way_lid:34")
	return view.built_facts.way_lids.get(direction, {})

## What a shut leaf in the arch `arch` must cover, in the leaf's frame `turn`: the opening `clear` the arch's piece cuts (DoorwayOpenings.clear() of
## its file: half its width, its height, half its depth; FIX.922), carried through the arch's own place and stretch. WayOpening is the ONE
## measurer (FIX.922 F5, slice 5): nothing is measured here at run time (CaveKit.opening() stays the tests' check of the table, and the larger
## of two measures sized a climbing way's door by another route than WayObject's). Vector3.ZERO for no opening (nothing to fill).
static func shut_clear(arch: Node, turn: Transform3D, clear: Vector3) -> Vector3:
	LapSpy_way_lid.lap("way_lid:41")
	var piece := arch as Node3D
	LapSpy_way_lid.lap("way_lid:42")
	if piece == null or clear == Vector3.ZERO:
		LapSpy_way_lid.lap("way_lid:43")
		return clear
	LapSpy_way_lid.lap("way_lid:44")
	var into: Transform3D = turn.affine_inverse() * piece.transform
	LapSpy_way_lid.lap("way_lid:45")
	var half: float = absf((into.basis * Vector3(clear.x, 0.0, 0.0)).x) + absf((into.basis * Vector3(clear.x, 0.0, 0.0)).z)
	LapSpy_way_lid.lap("way_lid:46")
	var top: float = (into * Vector3(0.0, clear.y, 0.0)).y
	LapSpy_way_lid.lap("way_lid:47")
	return Vector3(half, top, clear.z)

## Hangs a leaf so that it can be swung: `frame` is the side's (or the hatch's) frame, the leaf
## turns about `axis` through `hinge` by up to `open_angle`, and `offset` carries the mesh from the
## hinge to where it lies, in the mesh's own units before `stretch`. It is hung shut.
static func hang_leaf(view: MapRoomView, leaf: MeshInstance3D, frame: Transform3D, axis: Vector3, hinge: Vector3, stretch: Vector3,
		offset: Transform3D, open_angle: float) -> void:
	LapSpy_way_lid.lap("way_lid:54")
	var door := Door.new()
	LapSpy_way_lid.lap("way_lid:55")
	door.frame = frame
	LapSpy_way_lid.lap("way_lid:56")
	door.axis = axis
	LapSpy_way_lid.lap("way_lid:57")
	door.hinge = hinge
	LapSpy_way_lid.lap("way_lid:58")
	door.stretch = stretch
	LapSpy_way_lid.lap("way_lid:59")
	door.offset = offset
	LapSpy_way_lid.lap("way_lid:60")
	door.open_angle = open_angle
	LapSpy_way_lid.lap("way_lid:61")
	door.seconds = Door.SWING_SECONDS
	LapSpy_way_lid.lap("way_lid:62")
	leaf.set_meta(Door.META, door)
	LapSpy_way_lid.lap("way_lid:63")
	turn_leaf(view, 0.0, leaf)

static func aside_hinge(gap_half: float, near: float, far: float) -> Vector3:
	LapSpy_way_lid.lap("way_lid:66")
	return Vector3(gap_half + (far - near) * 0.5, 0.0, (near + far) * 0.5)

## Turns a hung leaf to `angle` from shut. What a swing's tween calls on every step.
static func turn_leaf(_view: MapRoomView, angle: float, leaf: MeshInstance3D) -> void:
	# Swung away (set_door_open()), it turns the other way about its edge on the far face of its place shut
	# (Door.transform_at()).
	LapSpy_way_lid.lap("way_lid:72")
	var door: Door = Door.of(leaf)
	LapSpy_way_lid.lap("way_lid:73")
	door.angle = angle
	LapSpy_way_lid.lap("way_lid:74")
	leaf.transform = door.transform_at(angle)
	LapSpy_way_lid.lap("way_lid:75")
	if door.lift_holder != null:
		LapSpy_way_lid.lap("way_lid:76")
		door.lift_holder.visible = not is_equal_approx(angle, door.open_angle)
	LapSpy_way_lid.lap("way_lid:77")
	if door.laid != null:
		LapSpy_way_lid.lap("way_lid:78")
		door.laid.visible = not is_zero_approx(angle)
		LapSpy_way_lid.lap("way_lid:79")
		leaf.visible = not is_equal_approx(angle, door.open_angle)
		LapSpy_way_lid.lap("way_lid:80")
		InsideOnly.look_again(leaf)

## Where a leaf on a side turns about when it swings away, into the room across (set_door_open()): the hinge's
## jamb, on the other face of all the leaf takes up shut -- its own mesh and what stands on it, a bookcase -- so
## that the leaf turns out of the far face as it turns out of the near one. A timber leaf hinged at its room face
## turns about its far face; a slab of the wall hinged at its far face, so that its thickness goes into the jamb,
## turns about its room face, and its thickness goes into the jamb the other way.
static func away_hinge(_view: MapRoomView, leaf: MeshInstance3D) -> Vector3:
	LapSpy_way_lid.lap("way_lid:88")
	var door: Door = Door.of(leaf)
	LapSpy_way_lid.lap("way_lid:89")
	var hinge: Vector3 = door.hinge
	LapSpy_way_lid.lap("way_lid:90")
	var shut: Transform3D = door.shut_transform()
	LapSpy_way_lid.lap("way_lid:91")
	var bounds: AABB = shut * leaf_bounds(leaf, Transform3D.IDENTITY)
	LapSpy_way_lid.lap("way_lid:92")
	return Vector3(hinge.x, hinge.y, bounds.position.z + bounds.end.z - hinge.z)

const OUTSIDE_BOUNDS: StringName = &"outside_leaf_bounds"

## The bounds of a leaf and everything standing on it, in the frame `local` carries the leaf's own into.
static func leaf_bounds(node: Node3D, local: Transform3D) -> AABB:
	LapSpy_way_lid.lap("way_lid:98")
	var bounds := AABB()
	LapSpy_way_lid.lap("way_lid:99")
	var started: bool = false
	LapSpy_way_lid.lap("way_lid:100")
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		LapSpy_way_lid.lap("way_lid:101")
		bounds = local * (node as MeshInstance3D).mesh.get_aabb()
		LapSpy_way_lid.lap("way_lid:102")
		started = true
	LapSpy_way_lid.lap("way_lid:103")
	for child: Node in node.get_children():
		LapSpy_way_lid.lap("way_lid:104")
		if child is Node3D and not child.has_meta(OUTSIDE_BOUNDS):
			LapSpy_way_lid.lap("way_lid:105")
			var inner: AABB = leaf_bounds(child as Node3D, local * (child as Node3D).transform)
			LapSpy_way_lid.lap("way_lid:106")
			if inner.has_volume():
				LapSpy_way_lid.lap("way_lid:107")
				bounds = inner if not started else bounds.merge(inner)
				LapSpy_way_lid.lap("way_lid:108")
				started = true
	LapSpy_way_lid.lap("way_lid:109")
	return bounds

## Where the door of `view` in `direction` is drawn: [view, direction] itself, but for a side whose copy the window freed
## (RoomSides.free_side(), ARCH.15): the copy that stands across it, [that room's view, its direction back], where its window draws one.
## A door's state is a fact of the edge, whichever room built the copy shown.
static func edge_copy(view: MapRoomView, direction: String) -> Array:
	LapSpy_way_lid.lap("way_lid:115")
	var side: int = Grid.SIDES.find(direction)
	LapSpy_way_lid.lap("way_lid:116")
	if side < 0 or not view.freed_sides.has(side):
		LapSpy_way_lid.lap("way_lid:117")
		return [view, direction]
	LapSpy_way_lid.lap("way_lid:118")
	var back: int = (side + 2) % 4
	LapSpy_way_lid.lap("way_lid:119")
	for other: MapRoomView in views_across(view, side):
		LapSpy_way_lid.lap("way_lid:120")
		if not other.freed_sides.has(back):
			LapSpy_way_lid.lap("way_lid:121")
			return [other, Grid.SIDES[back]]
	LapSpy_way_lid.lap("way_lid:122")
	return [view, direction]

static func views_across(view: MapRoomView, side: int) -> Array[MapRoomView]:
	LapSpy_way_lid.lap("way_lid:125")
	var found: Array[MapRoomView] = []
	LapSpy_way_lid.lap("way_lid:126")
	var window: Node = view.get_parent()
	LapSpy_way_lid.lap("way_lid:127")
	var views: Variant = window.get("views") if window != null else null
	LapSpy_way_lid.lap("way_lid:128")
	var catalogue: MapCatalogue = window.get("catalogue") as MapCatalogue if window != null else null
	LapSpy_way_lid.lap("way_lid:129")
	if not views is Dictionary or catalogue == null or (views as Dictionary).get(view.id) != view:
		LapSpy_way_lid.lap("way_lid:130")
		return found
	LapSpy_way_lid.lap("way_lid:131")
	for candidate: String in catalogue.layout.beside(view.id, side):
		LapSpy_way_lid.lap("way_lid:132")
		var other: MapRoomView = (views as Dictionary).get(candidate) as MapRoomView
		LapSpy_way_lid.lap("way_lid:133")
		if other != null:
			LapSpy_way_lid.lap("way_lid:134")
			found.append(other)
	LapSpy_way_lid.lap("way_lid:135")
	return found

static func edge_key(view: MapRoomView, side: int) -> String:
	LapSpy_way_lid.lap("way_lid:138")
	var window: Node = view.get_parent()
	LapSpy_way_lid.lap("way_lid:139")
	var catalogue: MapCatalogue = window.get("catalogue") as MapCatalogue if window != null else null
	LapSpy_way_lid.lap("way_lid:140")
	var ways: BakedEdges = BakedEdges.of(catalogue) if catalogue != null else null
	LapSpy_way_lid.lap("way_lid:141")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy_way_lid.lap("way_lid:142")
	return pieces.key_of(ways, view.id, side) if pieces != null else ""

static func fronts_beyond(view: MapRoomView, direction: String) -> Array[MapRoomView]:
	LapSpy_way_lid.lap("way_lid:145")
	var found: Array[MapRoomView] = []
	LapSpy_way_lid.lap("way_lid:146")
	var window: Node = view.get_parent()
	LapSpy_way_lid.lap("way_lid:147")
	var holder: Node = window.get("house_fronts") as Node if window != null else null
	LapSpy_way_lid.lap("way_lid:148")
	var catalogue: MapCatalogue = window.get("catalogue") as MapCatalogue if window != null else null
	LapSpy_way_lid.lap("way_lid:149")
	if holder == null or catalogue == null:
		LapSpy_way_lid.lap("way_lid:150")
		return found
	LapSpy_way_lid.lap("way_lid:151")
	var fronts: Dictionary = holder.get("fronts")
	LapSpy_way_lid.lap("way_lid:152")
	for target: String in catalogue.room_table.leads(view.id, direction):
		LapSpy_way_lid.lap("way_lid:153")
		if fronts.has(target):
			LapSpy_way_lid.lap("way_lid:154")
			found.append(fronts[target] as MapRoomView)
	LapSpy_way_lid.lap("way_lid:155")
	return found

static func door_parts(view: MapRoomView, direction: String) -> Array[MeshInstance3D]:
	LapSpy_way_lid.lap("way_lid:158")
	var faces: Array = [[view, direction]]
	LapSpy_way_lid.lap("way_lid:159")
	var side: int = Grid.SIDES.find(direction)
	LapSpy_way_lid.lap("way_lid:160")
	var edge: String = edge_key(view, side) if side >= 0 else ""
	LapSpy_way_lid.lap("way_lid:161")
	if not edge.is_empty():
		LapSpy_way_lid.lap("way_lid:162")
		var back: int = (side + 2) % 4
		LapSpy_way_lid.lap("way_lid:163")
		for other: MapRoomView in views_across(view, side):
			LapSpy_way_lid.lap("way_lid:164")
			if edge_key(other, back) == edge:
				LapSpy_way_lid.lap("way_lid:165")
				faces.append([other, Grid.SIDES[back]])
	LapSpy_way_lid.lap("way_lid:166")
	if side >= 0:
		LapSpy_way_lid.lap("way_lid:167")
		for front: MapRoomView in fronts_beyond(view, direction):
			LapSpy_way_lid.lap("way_lid:168")
			faces.append([front, Grid.SIDES[(side + 2) % 4]])
	LapSpy_way_lid.lap("way_lid:169")
	var parts: Array[MeshInstance3D] = []
	LapSpy_way_lid.lap("way_lid:170")
	for face: Array in faces:
		LapSpy_way_lid.lap("way_lid:171")
		var at: MapRoomView = face[0]
		LapSpy_way_lid.lap("way_lid:172")
		var named: String = face[1]
		LapSpy_way_lid.lap("way_lid:173")
		parts.append_array(shown_leaves(at, named))
		LapSpy_way_lid.lap("way_lid:174")
		for mesh: MeshInstance3D in WayObject.meshes_at(at, named):
			LapSpy_way_lid.lap("way_lid:175")
			if mesh.is_visible_in_tree() and not parts.has(mesh):
				LapSpy_way_lid.lap("way_lid:176")
				parts.append(mesh)
	LapSpy_way_lid.lap("way_lid:177")
	if direction in MapLayout.VERTICAL:
		LapSpy_way_lid.lap("way_lid:178")
		parts.append_array(path_parts(view, direction))
	LapSpy_way_lid.lap("way_lid:179")
	return parts

static func path_parts(view: MapRoomView, direction: String) -> Array[MeshInstance3D]:
	LapSpy_way_lid.lap("way_lid:182")
	var parts: Array[MeshInstance3D] = []
	LapSpy_way_lid.lap("way_lid:183")
	var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
	LapSpy_way_lid.lap("way_lid:184")
	if not anchor.has("ground_way") or str(lid_of(view, direction).get("leaf", "")) != "none":
		LapSpy_way_lid.lap("way_lid:185")
		return parts
	LapSpy_way_lid.lap("way_lid:186")
	var planned: Dictionary = anchor["ground_way"]
	LapSpy_way_lid.lap("way_lid:187")
	var far: String = str(planned["hi"]) if str(planned["lo"]) == view.id else str(planned["lo"])
	LapSpy_way_lid.lap("way_lid:188")
	var faces: Array = [[view, direction]]
	LapSpy_way_lid.lap("way_lid:189")
	var window: Node = view.get_parent()
	LapSpy_way_lid.lap("way_lid:190")
	var views: Variant = window.get("views") if window != null else null
	LapSpy_way_lid.lap("way_lid:191")
	if views is Dictionary and (views as Dictionary).get(far) is MapRoomView:
		LapSpy_way_lid.lap("way_lid:192")
		faces.append([(views as Dictionary)[far], "down" if direction == "up" else "up"])
	LapSpy_way_lid.lap("way_lid:193")
	for face: Array in faces:
		LapSpy_way_lid.lap("way_lid:194")
		for drawn: Node in (face[0] as MapRoomView).find_children("*", "Node3D", true, false):
			LapSpy_way_lid.lap("way_lid:195")
			if str(drawn.get_meta(&"way_path", "")) != str(face[1]):
				LapSpy_way_lid.lap("way_lid:196")
				continue
			LapSpy_way_lid.lap("way_lid:197")
			for mesh: MeshInstance3D in drawn.find_children("*", "MeshInstance3D", true, false):
				LapSpy_way_lid.lap("way_lid:198")
				if mesh.is_visible_in_tree():
					LapSpy_way_lid.lap("way_lid:199")
					parts.append(mesh)
	LapSpy_way_lid.lap("way_lid:200")
	return parts

static func shown_leaves(view: MapRoomView, direction: String) -> Array[MeshInstance3D]:
	LapSpy_way_lid.lap("way_lid:203")
	return door_leaves(view, direction).filter(func(leaf: MeshInstance3D) -> bool: return leaf.is_visible_in_tree())

## The leaves of the door in one direction: the doorway's on a side (and a gem's gate the way passes), the hatch's up or down; [] for none.
static func door_leaves(view: MapRoomView, direction: String) -> Array[MeshInstance3D]:
	LapSpy_way_lid.lap("way_lid:207")
	var found: Array[MeshInstance3D] = []
	LapSpy_way_lid.lap("way_lid:208")
	var side: int = Grid.SIDES.find(direction)
	LapSpy_way_lid.lap("way_lid:209")
	var candidates: Array[Node] = []
	LapSpy_way_lid.lap("way_lid:210")
	if side >= 0:
		# On a side only what a model carries itself: a gem's ring gate (GemStand.hang_gates()) and a house model's own leaves.
		LapSpy_way_lid.lap("way_lid:212")
		for leaf_name: String in LEAF_NAMES:
			LapSpy_way_lid.lap("way_lid:213")
			candidates.append(view.get_node_or_null(Door.GEM_GATE + direction + "/" + leaf_name))
		LapSpy_way_lid.lap("way_lid:214")
		candidates.append_array(HouseDoor.leaves_of(view, direction))
	elif direction in ["up", "down"]:
		LapSpy_way_lid.lap("way_lid:216")
		candidates.append(view.get_node_or_null("Hatch_%s/DoorLeaf" % direction))
		# The door of a way on a side, up the face to a raised room beside or down it: hung in the doorway the way
		# builds, named WayDoor_<direction>_<side> (WayOpenings.hang_way_door()). A door state for the way opens it.
		LapSpy_way_lid.lap("way_lid:219")
		for group: Node3D in view.wall_groups:
			LapSpy_way_lid.lap("way_lid:220")
			for child: Node in group.get_children():
				LapSpy_way_lid.lap("way_lid:221")
				if str(child.name).begins_with("WayDoor_%s_" % direction):
					LapSpy_way_lid.lap("way_lid:222")
					candidates.append(child)
	LapSpy_way_lid.lap("way_lid:223")
	for candidate: Node in candidates:
		LapSpy_way_lid.lap("way_lid:224")
		if candidate is MeshInstance3D and Door.of(candidate) != null:
			LapSpy_way_lid.lap("way_lid:225")
			found.append(candidate as MeshInstance3D)
	LapSpy_way_lid.lap("way_lid:226")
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
	LapSpy_way_lid.lap("way_lid:241")
	var copy: Array = edge_copy(view, direction)
	LapSpy_way_lid.lap("way_lid:242")
	if copy[0] != view:
		LapSpy_way_lid.lap("way_lid:243")
		return set_door_open(copy[0], copy[1], open, animate, not away)
	LapSpy_way_lid.lap("way_lid:244")
	var leaves: Array[MeshInstance3D] = door_leaves(view, direction)
	LapSpy_way_lid.lap("way_lid:245")
	swing_leaves(view, leaves, open, animate, away)
	LapSpy_way_lid.lap("way_lid:246")
	return not leaves.is_empty()

static func swing_leaves(view: MapRoomView, leaves: Array[MeshInstance3D], open: bool, animate: bool = true, away: bool = false) -> void:
	LapSpy_way_lid.lap("way_lid:249")
	for leaf: MeshInstance3D in leaves:
		LapSpy_way_lid.lap("way_lid:250")
		var door: Door = Door.of(leaf)
		LapSpy_way_lid.lap("way_lid:251")
		var open_angle: float = door.open_angle
		LapSpy_way_lid.lap("way_lid:252")
		var target: float = open_angle if open else 0.0
		LapSpy_way_lid.lap("way_lid:253")
		if door.tween != null:
			LapSpy_way_lid.lap("way_lid:254")
			if door.tween.is_valid():
				LapSpy_way_lid.lap("way_lid:255")
				door.tween.kill()
			LapSpy_way_lid.lap("way_lid:256")
			door.tween = null
		LapSpy_way_lid.lap("way_lid:257")
		door.open = open
		LapSpy_way_lid.lap("way_lid:258")
		var from: float = door.angle
		LapSpy_way_lid.lap("way_lid:259")
		if open and absf(door.axis.y) > 0.99 and away != door.away and not door.fixed:
			LapSpy_way_lid.lap("way_lid:260")
			if away and not door.has_away_hinge:
				LapSpy_way_lid.lap("way_lid:261")
				door.away_hinge = away_hinge(view, leaf)
				LapSpy_way_lid.lap("way_lid:262")
				door.has_away_hinge = true
			LapSpy_way_lid.lap("way_lid:263")
			door.away = away
			LapSpy_way_lid.lap("way_lid:264")
			from = 0.0
		LapSpy_way_lid.lap("way_lid:265")
		if not animate or not view.is_inside_tree() or is_equal_approx(from, target):
			LapSpy_way_lid.lap("way_lid:266")
			turn_leaf(view, target, leaf)
			LapSpy_way_lid.lap("way_lid:267")
			continue
		LapSpy_way_lid.lap("way_lid:268")
		var swing: Tween = view.create_tween()
		LapSpy_way_lid.lap("way_lid:269")
		swing.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		LapSpy_way_lid.lap("way_lid:270")
		swing.tween_method(func(angle: float) -> void: turn_leaf(view, angle, leaf), from, target, door.seconds * absf(target - from) / open_angle)
		LapSpy_way_lid.lap("way_lid:271")
		door.tween = swing

## Marks every leaf hung directly in these nodes as a DELAYED door's (Door.DELAYED_SWING_SECONDS).
static func slow_leaves(holders: Array) -> void:
	LapSpy_way_lid.lap("way_lid:275")
	for holder: Variant in holders:
		LapSpy_way_lid.lap("way_lid:276")
		if not holder is Node3D:
			LapSpy_way_lid.lap("way_lid:277")
			continue
		LapSpy_way_lid.lap("way_lid:278")
		for child: Node in (holder as Node3D).get_children():
			LapSpy_way_lid.lap("way_lid:279")
			if child is MeshInstance3D and Door.of(child) != null:
				LapSpy_way_lid.lap("way_lid:280")
				Door.of(child).seconds = Door.DELAYED_SWING_SECONDS

## Whether the door in one direction is drawn open, or swinging open.
static func door_open(view: MapRoomView, direction: String) -> bool:
	# The copy shown where this room's was freed (edge_copy()).
	LapSpy_way_lid.lap("way_lid:285")
	var copy: Array = edge_copy(view, direction)
	LapSpy_way_lid.lap("way_lid:286")
	if copy[0] != view:
		LapSpy_way_lid.lap("way_lid:287")
		return door_open(copy[0], copy[1])
	LapSpy_way_lid.lap("way_lid:288")
	for leaf: MeshInstance3D in door_leaves(view, direction):
		LapSpy_way_lid.lap("way_lid:289")
		return Door.of(leaf).open
	LapSpy_way_lid.lap("way_lid:290")
	return false

static func hang_kit_leaf(view: MapRoomView, surface: Node3D, turn: Transform3D, stony: bool, clear: Vector3) -> void:
	LapSpy_way_lid.lap("way_lid:293")
	var mesh: Mesh = CaveKit.door_leaf(stony)
	LapSpy_way_lid.lap("way_lid:294")
	if mesh != null:
		LapSpy_way_lid.lap("way_lid:295")
		hang_own_leaf(view, surface, turn, false, clear, WallKits.plain_leaf(stony), mesh)

static func hang_own_leaf(view: MapRoomView, surface: Node3D, turn: Transform3D, secret: bool, clear: Vector3,
		own: WallKits.Leaf, mesh: Mesh, finish: Array = []) -> void:
	LapSpy_way_lid.lap("way_lid:299")
	var bounds: AABB = mesh.get_aabb()
	LapSpy_way_lid.lap("way_lid:300")
	var tall: float = clear.y / bounds.size.y
	LapSpy_way_lid.lap("way_lid:301")
	var leaves: int = own.count_in(Vector2(2.0 * clear.x, clear.y))
	LapSpy_way_lid.lap("way_lid:302")
	var pair: bool = leaves == 2
	LapSpy_way_lid.lap("way_lid:303")
	var across: float = 2.0 * clear.x / (bounds.size.x * leaves)
	LapSpy_way_lid.lap("way_lid:304")
	var scale := Vector3(across, tall, minf(across, tall))
	LapSpy_way_lid.lap("way_lid:305")
	var off: Vector3 = (bounds.size - own.size).abs()
	LapSpy_way_lid.lap("way_lid:306")
	if maxf(off.x, maxf(off.y, off.z)) > 0.01 and not mesh.has_meta("leaf_size_warned"):
		LapSpy_way_lid.lap("way_lid:307")
		mesh.set_meta("leaf_size_warned", true)
		LapSpy_way_lid.lap("way_lid:308")
		push_warning("WayLid: the door leaf %s is %s as modelled, its entry says %s" % [own.path, bounds.size, own.size])
	LapSpy_way_lid.lap("way_lid:309")
	var material: ShaderMaterial = view.kit_material(mesh)
	LapSpy_way_lid.lap("way_lid:310")
	if finish.size() == 3:
		LapSpy_way_lid.lap("way_lid:311")
		material = finished(mesh, finish)
	elif secret:
		LapSpy_way_lid.lap("way_lid:313")
		material = Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, WallKits.OWN_COLOUR * Color(0.74, 0.80, 0.80), 0.0)
	LapSpy_way_lid.lap("way_lid:314")
	var corner := Transform3D(Basis(), -Vector3(bounds.end.x, bounds.position.y, bounds.position.z))
	LapSpy_way_lid.lap("way_lid:315")
	var reach: float = bounds.size.x * across
	LapSpy_way_lid.lap("way_lid:316")
	for index: int in range(leaves):
		LapSpy_way_lid.lap("way_lid:317")
		var left: bool = index == 1
		LapSpy_way_lid.lap("way_lid:318")
		var leaf := MeshInstance3D.new()
		LapSpy_way_lid.lap("way_lid:319")
		leaf.name = PAIR_LEAF if left else "DoorLeaf"
		LapSpy_way_lid.lap("way_lid:320")
		leaf.mesh = mesh
		LapSpy_way_lid.lap("way_lid:321")
		leaf.material_override = material
		LapSpy_way_lid.lap("way_lid:322")
		leaf.set_meta("opaque_material", material)
		LapSpy_way_lid.lap("way_lid:323")
		leaf.set_meta("fitted", Vector2(across, tall))
		LapSpy_way_lid.lap("way_lid:324")
		surface.add_child(leaf)
		LapSpy_way_lid.lap("way_lid:325")
		var hinge_x: float = reach * (1.0 if pair else 0.5)
		LapSpy_way_lid.lap("way_lid:326")
		var hinge := Vector3(-hinge_x if left else hinge_x, 0.0, -clear.z)
		LapSpy_way_lid.lap("way_lid:327")
		hang_leaf(view, leaf, turn, Vector3.UP if left else Vector3.DOWN, hinge,
			Vector3(-scale.x if left else scale.x, scale.y, scale.z), corner, DOOR_SWING)

static func finished(mesh: Mesh, finish: Array) -> ShaderMaterial:
	LapSpy_way_lid.lap("way_lid:331")
	return Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, Color(finish[0], finish[1], finish[2]), 0.0)

## A door made of what its name says (the record's leaf): a clump of the hedge's own plants
## for growth, a boulder of the banks' rocks for rock, `width` across and `height` tall, its room face
## `face` in from the side and `depth` deep from there, filling the gap and hung as a leaf is, so that
## it swings aside when the door opens. The secret door called hedge between the Old East Road and the
## Trail along the Hedge was a wall with a timber door standing on its own in the field: "the secret
## name is hedge, so it's vegetational".
static func hang_clump_leaf(view: MapRoomView, holder: Node3D, turn: Transform3D, made: String, width: float, height: float, face: float,
		depth: float, side: int) -> void:
	LapSpy_way_lid.lap("way_lid:341")
	var pool: Array[String] = NatureKit.HEDGE_PLANTS if made == "growth" else NatureKit.BANK_ROCKS
	LapSpy_way_lid.lap("way_lid:342")
	var rng := RandomNumberGenerator.new()
	LapSpy_way_lid.lap("way_lid:343")
	rng.seed = (WayLookSide.of(view, holder, side).edge + ":leaf").hash()
	LapSpy_way_lid.lap("way_lid:344")
	var piece: String = pool[rng.randi() % pool.size()]
	LapSpy_way_lid.lap("way_lid:345")
	var mesh: Mesh = NatureMeshes.mesh(piece)
	LapSpy_way_lid.lap("way_lid:346")
	if mesh == null:
		LapSpy_way_lid.lap("way_lid:347")
		return
	# Fitted by the piece's own bounds, which reach under its foot and past its nominal width.
	LapSpy_way_lid.lap("way_lid:349")
	var bounds: AABB = mesh.get_aabb()
	# A rock's rough outline covers far less than its bounds: drawn larger than the hole (CLUMP_FILL), its edges in the rock
	# of the mouth round it, so that no open gap shows round it (FIX.261: half the hole stood open round some).
	LapSpy_way_lid.lap("way_lid:352")
	var hinge: Vector3 = aside_hinge(width * 0.5, -face, depth - face)
	LapSpy_way_lid.lap("way_lid:353")
	width *= CLUMP_FILL.x
	LapSpy_way_lid.lap("way_lid:354")
	height *= CLUMP_FILL.y
	LapSpy_way_lid.lap("way_lid:355")
	var stretch := Vector3(width / maxf(bounds.size.x, 0.01), height / maxf(bounds.size.y, 0.01), depth / maxf(bounds.size.z, 0.01))
	LapSpy_way_lid.lap("way_lid:356")
	var leaf := MeshInstance3D.new()
	LapSpy_way_lid.lap("way_lid:357")
	leaf.name = "DoorLeaf"
	LapSpy_way_lid.lap("way_lid:358")
	leaf.mesh = mesh
	LapSpy_way_lid.lap("way_lid:359")
	var material: ShaderMaterial = view.shaded_material(mesh, rng.randi() % view.SHADES.size())
	LapSpy_way_lid.lap("way_lid:360")
	leaf.material_override = material
	LapSpy_way_lid.lap("way_lid:361")
	leaf.set_meta("opaque_material", material)
	LapSpy_way_lid.lap("way_lid:362")
	leaf.set_meta("made", made)
	LapSpy_way_lid.lap("way_lid:363")
	holder.add_child(leaf)
	LapSpy_way_lid.lap("way_lid:364")
	var foot: Vector3 = Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	LapSpy_way_lid.lap("way_lid:365")
	hang_leaf(view, leaf, turn, Vector3.DOWN, hinge, stretch, Transform3D(Basis(), Vector3(-hinge.x / stretch.x, 0.0, 0.0) - foot), ASIDE)

## The transform that turns `bounds` by `turn` and fits it to `size`, the middle of its foot at the origin.
static func fitted(bounds: AABB, turn: Basis, size: Vector3) -> Transform3D:
	LapSpy_way_lid.lap("way_lid:369")
	var turned: AABB = Transform3D(turn, Vector3.ZERO) * bounds
	LapSpy_way_lid.lap("way_lid:370")
	var stretch := Vector3(size.x / maxf(turned.size.x, 0.01), size.y / maxf(turned.size.y, 0.01), size.z / maxf(turned.size.z, 0.01))
	LapSpy_way_lid.lap("way_lid:371")
	var result := Transform3D(Basis.from_scale(stretch) * turn, Vector3.ZERO)
	LapSpy_way_lid.lap("way_lid:372")
	var placed: AABB = result * bounds
	LapSpy_way_lid.lap("way_lid:373")
	result.origin = -Vector3(placed.get_center().x, placed.position.y, placed.get_center().z)
	LapSpy_way_lid.lap("way_lid:374")
	return result

# The lids' dispatch (moved from DoorLeafDispatch with the side leaves gone to WayObject, FIX.794).
## The lids of a way up or down (the bake's lid leaves): the plank lid between rails (hatch over a way up, trapdoor over a way down),
## a carpet, growth, a boulder, a coffin, an altar.
const LIDS: Array[String] = ["hatch", "trapdoor", "carpet", "growth", "boulder", "coffin", "altar"]
## What a found secret's `found_leaf` hangs as (D4): cut branches, a boulder of the bank, the rock's own face, a slab flush with the wall, a wooden board.
const FOUND_AS: Dictionary = {"branches": "branches", "boulder": "boulder", "rock": "rockdoor", "stonedoor": "slab", "board": "plank"}
## The materials of a stone leaf (a kit leaf of them is hung in the grey of stone).
const STONY: Array[String] = ["stone", "rock", "marble", "granite"]

## The tally key of faces that had no leaf and hung the placeholder; the census reads it (a caller's `tally` dictionary: leaf name or
## UNBAKED -> faces).
const UNBAKED: String = "unbaked"
## Every face the map's rooms have hung, by the leaf it hung as, and UNBAKED for each placeholder (the census and the smokes read it): held on the
## map's baked edges (BakedEdges.hung), so it is the map's own and ends with it. An empty one for a view built outside a map.
static func counts(view: MapRoomView) -> Dictionary:
	LapSpy_way_lid.lap("way_lid:391")
	var build: RoomBuild = view.room_build
	LapSpy_way_lid.lap("way_lid:392")
	var ways: BakedEdges = BakedEdges.of(build.catalogue) if build != null else null
	LapSpy_way_lid.lap("way_lid:393")
	return ways.hung if ways != null else {}

## Counts one face hung as `leaf` (UNBAKED for a placeholder) on the map of `view`.
static func count(view: MapRoomView, leaf: String) -> void:
	LapSpy_way_lid.lap("way_lid:397")
	var table: Dictionary = counts(view)
	LapSpy_way_lid.lap("way_lid:398")
	table[leaf] = int(table.get(leaf, 0)) + 1

## The record the game's state asks for: a secret found shows its baked `found_leaf` (and `found_material`) in place of its `leaf`; any
## other is the record itself. Never a new look: both are the bake's.
static func state_look(door: Dictionary, found: bool) -> Dictionary:
	LapSpy_way_lid.lap("way_lid:403")
	var as_leaf: String = str(FOUND_AS.get(str(door.get("found_leaf", "")), ""))
	LapSpy_way_lid.lap("way_lid:404")
	if not found or as_leaf.is_empty():
		LapSpy_way_lid.lap("way_lid:405")
		return door
	LapSpy_way_lid.lap("way_lid:406")
	var shown: Dictionary = door.duplicate()
	LapSpy_way_lid.lap("way_lid:407")
	shown["leaf"] = as_leaf
	LapSpy_way_lid.lap("way_lid:408")
	shown["material"] = str(door.get("found_material", ""))
	LapSpy_way_lid.lap("way_lid:409")
	return shown

## The leaf a way's lid is in the way's doorway (a DoorArch on `arch`): a clump of growth or a boulder over the shaft, nothing where the
## kit's doorway carries its own doors, else the kit's own leaf (or the dungeon kit's).
static func arch_leaf_of_lid(lid: Dictionary, arch: Node) -> Dictionary:
	LapSpy_way_lid.lap("way_lid:414")
	var facts: DoorArch = DoorArch.of(arch)
	LapSpy_way_lid.lap("way_lid:415")
	var shown: Dictionary = lid.duplicate()
	LapSpy_way_lid.lap("way_lid:416")
	shown["named"] = str(lid.get("called", lid.get("named", "")))
	LapSpy_way_lid.lap("way_lid:417")
	shown["kit"] = facts.leaf_kit if facts != null else ""
	LapSpy_way_lid.lap("way_lid:418")
	match str(lid.get("leaf", "")):
		"growth":
			LapSpy_way_lid.lap("way_lid:420")
			shown["leaf"] = "thicket"
		"boulder":
			LapSpy_way_lid.lap("way_lid:422")
			shown["leaf"] = "boulder"
		"":
			LapSpy_way_lid.lap("way_lid:424")
			shown["leaf"] = ""
		_:
			LapSpy_way_lid.lap("way_lid:426")
			shown["leaf"] = "none" if facts != null and not facts.hangs_leaf else "kit"
	LapSpy_way_lid.lap("way_lid:427")
	return shown

## Hangs the leaf a way's lid is in the way's doorway `arch` (WayOpenings.hang_way_door()): the arch's leaf as arch_leaf_of_lid() names it --
## a clump of growth or rock over the shaft, the kit's own leaf (or the dungeon kit's, in stone's grey for a stone door), nothing for "none".
static func hang_way_leaf(view: MapRoomView, lid: Dictionary, surface: Node3D, turn: Transform3D, side: int, secret: bool, arch: Node) -> void:
	LapSpy_way_lid.lap("way_lid:432")
	var shown: Dictionary = arch_leaf_of_lid(lid, arch)
	LapSpy_way_lid.lap("way_lid:433")
	var facts: DoorArch = DoorArch.of(arch)
	LapSpy_way_lid.lap("way_lid:434")
	var clear: Vector3 = shut_clear(arch, turn, facts.clear if facts != null else Vector3.ZERO)
	LapSpy_way_lid.lap("way_lid:435")
	match str(shown.get("leaf", "")):
		"thicket", "boulder":
			LapSpy_way_lid.lap("way_lid:437")
			if NatureKit.available():
				LapSpy_way_lid.lap("way_lid:438")
				hang_clump_leaf(view, surface, turn, "growth" if str(shown["leaf"]) == "thicket" else "rock", 2.0 * clear.x, clear.y, clear.z,
					clear.z * 0.9, side)
		"kit":
			LapSpy_way_lid.lap("way_lid:441")
			var kit: String = str(shown.get("kit", ""))
			LapSpy_way_lid.lap("way_lid:442")
			var named: String = "" if secret else str(shown.get("named", ""))
			LapSpy_way_lid.lap("way_lid:443")
			var stony: bool = str(shown.get("material", "")) in STONY
			LapSpy_way_lid.lap("way_lid:444")
			var own: WallKits.Leaf = WallKits.leaf_of(kit, named)
			LapSpy_way_lid.lap("way_lid:445")
			var mesh: Mesh = CaveKit.kit_leaf(kit, named)
			LapSpy_way_lid.lap("way_lid:446")
			if own != null and mesh != null:
				LapSpy_way_lid.lap("way_lid:447")
				hang_own_leaf(view, surface, turn, secret, clear, own, mesh)
			elif CaveKit.door_leaf() != null:
				LapSpy_way_lid.lap("way_lid:449")
				hang_kit_leaf(view, surface, turn, secret or stony, clear)
		"":
			LapSpy_way_lid.lap("way_lid:451")
			count(view, UNBAKED)
