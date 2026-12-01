class_name DoorLeafDispatch
extends RefCounted
## Hangs the leaf the bake recorded for a door (FEAT.217; the user, 2026-11-09: the bake decides a door's look, the game only its
## state). `door` is the baked record (edges.json.gz `doors[face]`, EdgeWays.door_on()): `leaf` names the look, `leaf_size` [w, h] the
## size the bake fitted to the opening (absent: the leaf's native size), `kit`, `named`, `model`, `log` what the leaf is picked or sized
## by. This is a plain match onto the hangers that exist (RoomDoors, GrowthDoorway, BurrowDoor, FenceDoors, InlayDoor); it reads no room
## words and decides nothing. The game's state picks between two baked looks of a secret: its `cover` until found (RoomDoors.build_doorway()),
## its `found_leaf` once found (state_look()).
##
## A face with no leaf (no record, or a record without one or with one the dispatch does not know) is a bake error (FIX.448, the user,
## 2026-11-11: no grey or generic fallback leaf): it hangs nothing, is counted "unbaked" and reported with push_error(); tools/edge_ways_census.gd
## reads `counts`, and the bake's check (tools/door_shapes_check.py) holds the table to zero.
##
## A way's lid (a record whose `leaf` is one of LIDS) is hung by RoomExits.hang_lid(); in a way's doorway (WayOpenings.hang_way_door())
## it is the arch's leaf by arch_leaf_of_lid().

## The leaves a record may name (plan section 2(a)); "none" hangs nothing.
const LEAVES: Array[String] = ["none", "plank", "pair", "field_gate", "palisade_gate", "timber_gate", "iron_gate", "portcullis", "kit",
	"slab", "furniture", "cloth", "thicket", "branches", "log", "boulder", "heap", "plug", "burrow", "inlay", "rockdoor"]
## The lids of a way up or down (the bake's lid leaves): the plank lid between rails (hatch over a way up, trapdoor over a way down),
## a carpet, growth, a boulder, a coffin, an altar.
const LIDS: Array[String] = ["hatch", "trapdoor", "carpet", "growth", "boulder", "coffin", "altar"]
## What a found secret's `found_leaf` hangs as (D4): cut branches, a boulder of the bank, the rock's own face, a slab flush with the wall.
const FOUND_AS: Dictionary = {"branches": "branches", "boulder": "boulder", "rock": "rockdoor", "stonedoor": "slab"}
## The materials of a stone leaf (a kit leaf of them is hung in the grey of stone).
const STONY: Array[String] = ["stone", "marble", "granite"]
## How much wider than its leaf the gap a hanger is given stands: a box door's leaf is its gap less 0.06, a fence gate's less 0.12.
const BOX_REBATE: float = 0.06
const FENCE_REBATE: float = 0.12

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

## The record's size as a Vector2 (width, height), or (0, 0) for none.
static func size_of(door: Dictionary) -> Vector2:
	var size: Variant = door.get("leaf_size", null)
	if size is Array and (size as Array).size() >= 2 and float((size as Array)[0]) > 0.0 and float((size as Array)[1]) > 0.0:
		return Vector2(float((size as Array)[0]), float((size as Array)[1]))
	return Vector2.ZERO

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

## Hangs `door`'s leaf on `side` in `holder` (the frame node; `surface` is the side's wall group), in the side's frame `turn`.
## `kit_family` is the wall kit's family where the side is built of one (the slab, furniture and cloth leaves take the wall's own
## stone). Returns the leaf name hung: the record's, UNBAKED for a face with no baked leaf or whose model is not installed (nothing is hung), "none" for a baked no-leaf face. `tally` (optional) counts each face hung by the name
## it hung as, and UNBAKED for each placeholder.
##
## `context` (optional) what the caller's frame gives: "arch" (the DoorArch node the leaf shuts: its clear opening, kit and whether it
## hangs a leaf), "baked" (SideDraw drew the side: the leaf alone, "gap" wide), "gap", "rustic". It gets "top" back: how high over the
## side the label goes.
static func hang(view: MapRoomView, door: Dictionary, holder: Node3D, surface: Node3D, turn: Transform3D, side: int,
		secret: bool = false, kit_family: String = "", tally: Dictionary = {}, context: Dictionary = {}) -> String:
	var leaf: String = str(door.get("leaf", ""))
	if view.room_build != null and not view.room_build.shell_door(view.id, side).is_empty():
		leaf = view.room_build.shell_door(view.id, side)   # FEAT.212 POC: the door is the cave's own rock
	var size: Vector2 = size_of(door)
	# The size the bake fitted to the opening (the sides' header row, patched by a door re-bake) wins over the door record's.
	var baked: Dictionary = view.room_build.entrance_look(view.id, side) if view.room_build != null else {}
	var fitted: Vector2 = size_of(baked)
	if fitted != Vector2.ZERO:
		size = fitted
	# A gate the bake hangs in a hedge's or a fence's line with no frame (bake/side_frame.py leaf_of(), HEDGE_GATE_OF) is the land's plain wooden
	# gate, not the door record's planked one: decision 8 (batch D4b, MAPEDIT.1128, decided by Fable 2026-11-26), Beorn's hidden gate 9697 west.
	if str(baked.get("frame", "")) == "none" and str(baked.get("leaf", "")) in DoorLook.COURSE_GATE_LEAVES and leaf == "timber_gate":
		leaf = str(baked["leaf"])
	var arch: Node = context.get("arch", null) as Node
	var hung_as: String = leaf
	var done: bool = true
	var ground: float = maxf(0.0, RoomDoors.ground_at(view, holder, turn, Vector3.ZERO)) if leaf in ["field_gate", "palisade_gate", "boulder", "heap", "log", "burrow"] else 0.0
	context["top"] = 2.5
	match leaf:
		"none":
			context["top"] = 4.4 if arch != null else 2.5
		"plank":
			done = hang_plank(view, holder, turn, secret, size, context)
		"pair", "kit", "timber_gate", "iron_gate", "portcullis":
			done = hang_model(view, door, surface, turn, secret, size, leaf, arch)
			context["top"] = 4.4 if arch != null else 2.5
		"field_gate", "palisade_gate":
			var ring: int = int(door.get("palisade", 0)) if leaf == "palisade_gate" else 0
			var name: String = "palisade" if leaf == "palisade_gate" else str(door.get("named", ""))
			var gate_gap: float = size.x + FENCE_REBATE if size.x > 0.0 else float(context.get("gap", NAN))
			# A palisaded settlement's gate (3) stands in the ring's own palisade, which the side builds (RoomSides.build_side()).
			FenceDoors.build_fence_doorway(view, surface, turn, side, secret and ring < 2, name, ring == Settlements.PALISADE_RING_GATE,
				bool(context.get("baked", true)), gate_gap, size.y if size.y > 0.0 else NAN)
			if ring >= 2:
				FenceDoors.build_gate_towers(view, surface, turn)
			context["top"] = 1.9 + ground
		"slab":
			var slab: DoorSlab = RoomDoors.hang_slab_leaf(view, surface, turn, side, kit_family)
			var entry: Dictionary = view.door_entries[side] if side < view.door_entries.size() else {}
			# The statuary door and the like: the baked model over the slab; else a secret from one side shows its door on the one face.
			if RoomDoors.dress_model(slab, str(door.get("named", "")), str(door.get("model", "")), entry):
				pass
			elif int(entry.get("shown_face", 0)) != 0:
				RoomDoors.dress_one_sided(view, slab, int(entry["shown_face"]))
			context["top"] = 4.4 if not kit_family.is_empty() else 3.2
		"furniture":
			var model: String = str(door.get("model", ""))
			var named: String = str(door.get("named", ""))
			if not model.is_empty() and ResourceLoader.exists(model):
				var slab: DoorSlab = RoomDoors.hang_slab_leaf(view, surface, turn, side, kit_family)
				slab.set_meta("made", "furniture")
				RoomDoors.dress_model(slab, named, model, view.door_entries[side] if side < view.door_entries.size() else {})
			else:
				RoomDoors.hang_furniture_leaf(view, surface, turn, side, kit_family, door)
			context["top"] = 4.4 if not kit_family.is_empty() else 3.2
		"cloth":
			RoomDoors.hang_cloth_leaf(view, surface, holder, turn, side, kit_family, str(door.get("cloth", "folded")))
			context["top"] = 4.4 if not kit_family.is_empty() else 3.2
		"thicket":
			if not NatureKit.available():
				done = false
			elif arch != null:
				var clear: Vector3 = arch_clear(arch, turn)
				RoomDoors.hang_clump_leaf(view, surface, turn, "growth", 2.0 * clear.x, clear.y, clear.z, clear.z * 0.9, side)
				context["top"] = 4.4
			else:
				# The opening the bake laid: the leaf size it fitted, else its entrance's width (RoomSides: `gap`).
				var laid: float = size.x if size.x > 0.0 else float(context.get("gap", NAN))
				context["top"] = GrowthDoorway.build(view, holder, surface, turn, side, bool(context.get("baked", false)), laid)
		"branches":
			if not NatureKit.available():
				done = false
			elif arch != null:
				var clear: Vector3 = arch_clear(arch, turn)
				GrowthDoorway.hang_branch_leaves(view, surface, turn, side, clear.y * 0.85 / 2.3, 2.0 * clear.x)
				context["top"] = 4.4
			else:
				var gap: float = size.x if size.x > 0.0 else GrowthDoorway.GAP
				holder.set_meta("growth_look", GrowthDoorway.look_of(view, side))
				GrowthDoorway.hang_branch_leaves(view, holder, turn, side, (size.y if size.y > 0.0 else 2.3) / 2.3, gap)
		"log":
			var lying: Dictionary = door.get("log", {}) as Dictionary
			done = NatureKit.available() and RoomDoors.hang_log_leaf(view, holder, turn, side,
				Vector2(float(lying.get("length", RoomDoors.LOG_LENGTH.x)), float(lying.get("thick", RoomDoors.LOG_THICK.x))))
			context["top"] = 2.4 + ground
		"boulder", "heap":
			if not NatureKit.available():
				done = false
			elif arch != null:
				var clear: Vector3 = arch_clear(arch, turn)
				RoomDoors.hang_clump_leaf(view, surface, turn, "rock", 2.0 * clear.x, clear.y, clear.z, clear.z * 0.9, side)
				context["top"] = 4.4
			else:
				RoomDoors.hang_boulder_leaf(view, holder, turn, side, leaf == "heap")
				context["top"] = 3.0 + ground
		"plug":
			var clear: Vector3 = arch_clear(arch, turn) if arch != null else clear_for(size, str(door.get("kit", "")))
			if view.room_build != null and not view.room_build.shell_door(view.id, side).is_empty():   # the arch the shell's rock leaves, filled with rubble
				done = NatureKit.available() and CaveRubble.hang(view, surface, turn, side, view.room_build.shell_door_clear(view.id, side), Color.html(CaveShellFile.of(view.room_build.catalogue).rock_of[view.id]), CaveSecretFaces.face_of(view, side))
			else:
				done = NatureKit.available() and RoomDoors.hang_plug_boulder(view, surface, turn, side, clear)
			context["top"] = 4.4
		"burrow":
			BurrowDoor.build(view, holder, turn, side)
			context["top"] = 1.9 + ground
		"inlay", "rockdoor":
			context["top"] = InlayDoor.build(view, holder, turn, side, leaf == InlayDoor.LOOK and InlayDoor.pictured_at(view, side))
		_:
			push_error("DoorLeafDispatch: the door on side %d of room %s has no baked leaf (\"%s\"): a bake error, nothing is hung" % [side, view.id, leaf])
			tally[UNBAKED] = int(tally.get(UNBAKED, 0)) + 1
			return UNBAKED
	if not done:
		# the kit or model the leaf needs is not installed here: nothing is hung (no stand-in slab); a warning and an UNBAKED face (ratchet 0)
		push_warning("DoorLeafDispatch: the baked leaf \"%s\" on side %d of room %s has no model installed here: nothing is hung" % [leaf, side, view.id])
		tally[UNBAKED] = int(tally.get(UNBAKED, 0)) + 1
		return UNBAKED
	tally[hung_as] = int(tally.get(hung_as, 0)) + 1
	return hung_as

## The opening a shut leaf in `arch` covers (RoomDoors.shut_clear() of the arch's own clear).
static func arch_clear(arch: Node, turn: Transform3D) -> Vector3:
	var facts: DoorArch = DoorArch.of(arch)
	return RoomDoors.shut_clear(arch, turn, facts.clear if facts != null else CaveKit.clear_of("gate"))

## The clear opening (half width, top, half depth) a leaf of `size` fills: the kit's own where no size is baked.
static func clear_for(size: Vector2, kit: String) -> Vector3:
	var native: Vector3 = CaveKit.clear_of("gate", kit)
	if size == Vector2.ZERO:
		return native
	return Vector3(size.x * 0.5, size.y, native.z)

## The plain plank door: build_box_doorway(), a leaf of the baked size between the bake's posts, else (the bake drew the side:
## `context` "baked") a leaf its `gap` wide, else its own posts and size.
static func hang_plank(view: MapRoomView, holder: Node3D, turn: Transform3D, secret: bool, size: Vector2, context: Dictionary = {}) -> bool:
	var rustic: bool = bool(context.get("rustic", false))
	if size != Vector2.ZERO:
		RoomDoors.build_box_doorway(view, holder, turn, secret, rustic, size.x + BOX_REBATE, size.y)
	elif bool(context.get("baked", false)):
		var gap: float = float(context.get("gap", NAN))
		RoomDoors.build_box_doorway(view, holder, turn, secret, rustic, gap if not is_nan(gap) else 2.0 * (1.25 - 0.32 / 2.0))
	else:
		RoomDoors.build_box_doorway(view, holder, turn, secret, rustic)
	return true

## A model leaf: the kit's own (record `kit`, by `named`), the timber look's gate pair, the iron bars, else the shared dungeon leaf.
## In a doorway piece (`arch`) it shuts the opening that piece leaves. False where the model is not installed.
static func hang_model(view: MapRoomView, door: Dictionary, surface: Node3D, turn: Transform3D, secret: bool, size: Vector2, leaf: String,
		arch: Node = null) -> bool:
	var kit: String = str(door.get("kit", ""))
	var clear: Vector3 = arch_clear(arch, turn) if arch != null else clear_for(size, kit)
	var named: String = "" if secret else str(door.get("named", ""))
	var stony: bool = str(door.get("material", "")) in STONY
	var own: WallKitRule.Leaf = null
	var mesh: Mesh = null
	match leaf:
		"iron_gate", "portcullis":
			own = RoomDoors.bars_leaf()
			if own != null:
				mesh = CaveKit.loaded("look/leaf/%s" % own.path.get_file(), own.path)
		"timber_gate":
			own = WallKitRule.leaf_from(WallKitRule.TIMBER_GATE_LEAF)
			if own != null and ResourceLoader.exists(own.path):
				mesh = CaveKit.loaded("look/leaf/%s" % own.path.get_file(), own.path)
		_:
			own = WallKitRule.leaf_of(kit, named)
			mesh = CaveKit.kit_leaf(kit, named)
	if own != null and mesh != null:
		RoomDoors.hang_own_leaf(view, surface, turn, secret, clear, own, mesh)
		return true
	if leaf == "kit" and CaveKit.door_leaf() != null:
		# the dungeon kit's plain leaf, in the grey of stone for a stone door
		RoomDoors.hang_kit_leaf(view, surface, turn, secret or stony, clear, stony)
		return true
	return false
