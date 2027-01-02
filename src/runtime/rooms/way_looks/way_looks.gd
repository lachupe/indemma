class_name WayLooks
extends RefCounted
## WayObject's leaf-look library (FIX.794 slice 2d; Caves, 2026-12-02: "ONE drawer may have many looks ... no look is lost"). The old
## drawers' look builders (RoomDoors' leaves, DoorLeafDispatch's model leaves, BarrierOpening's rock screen; GrowthDoorway, BurrowDoor and
## InlayDoor in WayGrowthLook, WayBurrowLook, WayInlayLook beside this file) brought back inside the one drawer: only way_object.gd calls
## this folder (facts.json way.side_drawn forbids any other caller). It decides nothing: the look is picked by the row's leaf.kind (the
## door record's own word, DoorLook) and material, sized by the row's leaf.size; the state (cover, leaf, nothing) is WayObject's.
## The looks read ONLY the row (FIX.794 slice 2f): its leaf carries what each needs (WaySides.leaf_details(): `model` a kit leaf's file,
## size and pair; `furniture` the piece; `slab` the wall's kit and family; `cloth` the make; `growth` the style; `pictured` an inlay's
## picture), never a door record (the room build reads those; facts.json way.side_drawn forbids a drawer the read).
##
## Every look is laid out in the side's frame `turn` inside `holder` (the WayObject's leaf or cover node): origin on the side's line at the
## window's middle, on the floor, +Z out of the room, +X across (WayObject.window_transform()), as the old drawers laid them out. Seeded
## by the edge (MapRoomView.edge_key()), so both rooms' copies are the same.

## The names of a look's moving pieces (one leaf, or a pair's second half).
const PIECE: String = "LeafPiece"
const PIECE_B: String = "LeafPieceB"
## How much wider than its leaf the gap a plank leaf is given stands (it was a box door's gap less 0.06).
const BOX_REBATE: float = 0.06
const PLANKS: Dictionary[String, String] = {"material": "oak", "colour": "a37048"}
## The leaves of a secret that are a piece of the wall itself: a cover over them would hide nothing (the old FaceCover.WALL_LEAVES).
const WALL_LEAVES: Array[String] = ["slab", "furniture", "cloth", "inlay", "rockdoor"]
## The leaves WayObject draws itself (a field's and a palisade's gate): no look here.
const OWN_LEAVES: Array[String] = ["field_gate", "palisade_gate"]
## The metals of a plated leaf (door_look.metal_of() of the bake): its colour, roughness and metallic.
const METAL_TONES: Dictionary = {"iron": [Color("3b3a3a"), 0.6, 0.45], "bronze": [Color("5e4324"), 0.5, 0.5], "silver": [Color("74797e"), 0.42, 0.55]}
const PLUG_DEPTH: float = 0.8
const PLANNED_WALL_HALF: float = 0.5
const HUNG_BY_THE_JAMB: Array[String] = ["plank", "kit", "timber_gate", "iron_gate", "portcullis"]

## A leaf that is a slab of the wall (hang_slab_leaf()): the depths of its two faces from the side and the rest transform and half width
## it hangs by (the old DoorSlab).
class Slab extends MeshInstance3D:
	## Its room face's depth from the side, and its far face's (what a bookcase on it stands against).
	var near: float = 0.0
	var far: float = 0.0
	## The slab's mesh-to-leaf offset when it lies shut.
	var rest: Transform3D = Transform3D.IDENTITY
	## Half its width: where the hinge stands.
	var half: float = 0.0

static func build(view: MapRoomView, holder: Node3D, side: int, leaf: Dictionary, kind: String, material: String, size: Vector2,
		family: String, secret: bool, catalogue: MapCatalogue = null, found: bool = false) -> bool:
	var turn := Transform3D.IDENTITY
	var seen: WayLookSide = WayLookSide.of(view, holder, side)
	var entry: Dictionary = seen.entry
	var carved: Dictionary = leaf.get("carved", {}) as Dictionary if leaf.get("carved") is Dictionary else {}
	match kind:
		"plank":
			build_box_doorway(view, holder, turn, family.is_empty() and material != "stone", size.x + BOX_REBATE, size.y, seat_depth(leaf),
				(not secret or found) and not material in STONY and (not material in ["iron", "metal"] or not str(leaf.get("carving", "")).is_empty()),
				str(leaf.get("carving", "")), material, HouseKitCrown.room_fittings(seen.room))
		"kit", "timber_gate", "iron_gate", "portcullis":
			return hang_model(view, leaf.get("model", {}) as Dictionary if leaf.get("model") is Dictionary else {}, holder, turn, secret, size,
				kind, material, seat_depth(leaf))
		"slab" when not TypedRead.dict(leaf, "finish").is_empty():
			hang_finished_slab(view, holder, turn, TypedRead.dict(leaf, "finish"), size)
		"slab":
			# The wall it is cut from: the row's leaf.slab (its face's kit and family), else the side's own.
			var wall: Dictionary = leaf.get("slab", {}) as Dictionary if leaf.get("slab") is Dictionary else {}
			var slab: Slab = hang_slab_leaf(view, holder, turn, side, str(wall.get("family", family)), size, str(wall.get("kit", "")))
			# The statuary door and the like: the baked model over the slab; else a secret from one side shows its door on the one face.
			if not dress_model(slab, str(carved.get("named", "")), str(carved.get("file", "")), entry) and int(entry.get("shown_face", 0)) != 0:
				dress_one_sided(view, slab, int(entry["shown_face"]), str(leaf.get("carving", "")), str(leaf.get("found_material", "")))
		"furniture":
			var model: String = str(carved.get("file", ""))
			if not model.is_empty() and ResourceLoader.exists(model):
				var carried: Slab = hang_slab_leaf(view, holder, turn, side, family, size)
				carried.set_meta("made", "furniture")
				dress_model(carried, str(carved.get("named", "")), model, entry)
			else:
				hang_furniture_leaf(view, holder, turn, side, family, size, leaf.get("furniture", {}) as Dictionary if leaf.get("furniture") is Dictionary else {})
		"cloth":
			var opening_depth: float = float((leaf.get("opening", {}) as Dictionary).get("depth", 0.0)) if leaf.get("opening") is Dictionary else 0.0
			hang_cloth_leaf(view, holder, holder, turn, side, family, size, str(leaf.get("cloth", "folded")), carved, opening_depth, catalogue)
		"thicket":
			if not NatureKit.available():
				return false
			WayGrowthLook.build(view, holder, turn, side, size.x, size.y, secret, WayGrowthLook.look_of(leaf))
		"branches":
			if not NatureKit.available():
				return false
			WayGrowthLook.hang_branch_leaves(view, holder, turn, side, size.y / WayGrowthLook.BRANCH_HEIGHT, size.x)
		"plug", "boulder", "heap":
			if not NatureKit.available():
				return false
			var shell: TileStore = TileStore.of(catalogue)
			var arch: Vector3 = Vector3.ZERO
			if not shell.door_leaf(seen.room, Grid.SIDES[seen.side]).is_empty():
				arch = shell.door_clear(seen.room, Grid.SIDES[seen.side])
			if arch.x > 0.0:
				var toned: Material = RockMass.arch_face(catalogue, seen.room, Grid.SIDES[seen.side])
				return WayRubbleLook.hang(view, holder, turn, side, arch, toned if toned != null else Color.html(shell.rock_of[seen.room]),
					CaveSecretFaces.face_of(catalogue if catalogue != null else view.room_build.catalogue, seen.room, seen.side), catalogue,
					kind == "boulder")
			if kind == "plug":
				WayLid.hang_clump_leaf(view, holder, turn, "rock", size.x, size.y, PLUG_DEPTH, PLUG_DEPTH * 0.9, side)
			elif kind == "boulder" and not secret:
				hang_worked_door(view, holder, turn, side, size, TypedRead.text(TypedRead.dict(leaf, "opening"), "shape") != DoorwayOpenings.ARCH)
			else:
				hang_boulder_leaf(view, holder, turn, side, size, kind == "heap", TypedRead.arr(leaf, "covering"), catalogue)
		"burrow":
			if not NatureKit.available():
				return false
			WayBurrowLook.build(view, holder, turn, side, size)
		"inlay", "rockdoor":
			WayInlayLook.build(view, catalogue, holder, turn, side, size, float(leaf.get("scale", 1.0)), kind == WayInlayLook.LOOK and bool(leaf.get("pictured", false)),
				bool(leaf.get("turned", false)))
		_:
			return false
	return holder.get_child_count() > 0

static func seat_depth(leaf: Dictionary) -> float:
	if leaf.has("near"):
		return 2.0 * TypedRead.num(leaf, "near")
	return TypedRead.num(TypedRead.dict(leaf, "opening"), "depth")

## The cover of a secret's leaf while it is not found, by the row's leaf.cover word: a screen of the barrier's rocks ("rocks"), hung
## with lichen ("curtain") (hang_rock_screen()). False for any other word: the caller draws the leaf as a secret's (build(), `secret`).
static func cover(view: MapRoomView, holder: Node3D, side: int, word: String) -> bool:
	if not word in ["rocks", "curtain"] or not NatureKit.available():
		return false
	hang_rock_screen(view, holder, Transform3D.IDENTITY, side, word)
	return holder.get_child_count() > 0

## The materials of a stone leaf (a kit leaf of them is hung in the grey of stone).
const STONY: Array[String] = ["stone", "rock", "marble", "granite"]

static func hang_model(view: MapRoomView, model: Dictionary, holder: Node3D, turn: Transform3D, secret: bool, size: Vector2, leaf: String,
		material: String, depth: float) -> bool:
	if leaf == "portcullis" and model.has("lift_frame"):
		var gate := MeshInstance3D.new()
		gate.name = "LeafPiece"
		gate.mesh = HouseKitCrown.ironwork(Vector3(size.x, size.y, 0.09), maxi(2, int(model.get("bars", 7))))
		holder.add_child(gate)
		var plane := turn.translated_local(Vector3.BACK * TypedRead.num(model, "at"))
		WayLid.hang_leaf(view, gate, plane, Vector3.UP, Vector3.ZERO, Vector3.ONE, Transform3D.IDENTITY, 1.0)
		var door := Door.of(gate)
		door.slide = Vector3.UP * (size.y + 0.05)
		door.lift_holder = holder
		door.fixed = true
		return true
	var kit: String = str(model.get("kit", ""))
	var clear := Vector3(size.x * 0.5, size.y, depth * 0.5)
	var stony: bool = material in STONY
	var own: WallKits.Leaf = null
	var mesh: Mesh = null
	match leaf:
		"iron_gate", "portcullis":
			own = WayLid.bars_leaf()
			var bars := int(model.get("bars", 0))
			if own != null and bars >= 2:
				mesh = HouseKitCrown.ironwork(own.size, bars)
			elif own != null:
				mesh = CaveKit.loaded("look/leaf/%s" % own.path.get_file(), own.path)
		"timber_gate":
			own = WallKits.timber_gate_leaf()
			if own != null and ResourceLoader.exists(own.path):
				mesh = CaveKit.loaded("look/leaf/%s" % own.path.get_file(), own.path)
		_:
			own = WallKits.leaf_of(kit, "", TypedRead.text(model, "gate")) if secret and not kit.is_empty() else leaf_of_row(model)
			if own != null:
				var cache_key: String = "%s/leaf/%s" % [kit, own.path.get_file()] if not kit.is_empty() else "leaf/%s" % own.path.trim_prefix("res://assets/")
				mesh = CaveKit.loaded(cache_key, own.path)
	if own != null and mesh != null:
		if TypedRead.flag(model, WaySeat.UNFRAMED):
			mesh = WaySeat.unframed(own.path, mesh)
			own.size = mesh.get_aabb().size
		WayLid.hang_own_leaf(view, holder, turn, secret, clear, own, mesh, TypedRead.arr(model, "finish"))
		return true
	if leaf == "kit" and CaveKit.door_leaf() != null:
		WayLid.hang_kit_leaf(view, holder, turn, secret or stony, clear)
		return true
	return false

## The leaf a row's leaf.model names ({kit, file, size [w, h, d], pair}), null for none.
static func leaf_of_row(model: Dictionary) -> WallKits.Leaf:
	var size: Variant = model.get("size")
	if str(model.get("file", "")).is_empty() or not size is Array or (size as Array).size() != 3:
		return null
	var own := WallKits.Leaf.new()
	own.path = str(model["file"])
	own.size = Vector3(float((size as Array)[0]), float((size as Array)[1]), float((size as Array)[2]))
	own.pair = bool(model.get("pair", false))
	return own if own.size.x > 0.0 and own.size.y > 0.0 and own.size.z > 0.0 else null

## The rocks a door of rock is (hang_boulder_leaf()): the bank's broad boulders, those of them present.
const DOOR_BOULDERS: Array[String] = ["boulder", "boulder_round_a", "boulder_round_b", "grey_boulder"]
const BOULDER_SINK: float = 0.14
const STEEP_QUARTERS: Dictionary[String, int] = {"rock": 0, "boulder_round_b": 3, "rock_f": 2, "outcrop_b": 2, "rock_tall": 1, "outcrop": 1, "head_stone_b": 2}
const MOSS_TONE := Color(0.66, 0.8, 0.5)
const IVY_CLUMPS: Array[String] = ["temple_ivy_hanging_a", "temple_ivy_hanging_b"]
const IVY_LEVELS: Array[float] = [0.05, 0.1, 0.15, 0.2, 0.25, 0.3]
const IVY_PLACES: int = 13
const IVY_FACING: float = 0.3
const IVY_LEAN: float = 0.8
const IVY_BEARING: float = 0.6
const IVY_PROUD: float = 0.04

static func hang_boulder_leaf(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, size: Vector2, heap: bool = false, covering: Array = [],
		catalogue: MapCatalogue = null) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (WayLookSide.of(view, holder, side).edge + ":leaf").hash()
	var pool: Array[String] = NatureKit.present(DOOR_BOULDERS)
	if pool.is_empty():
		pool = NatureKit.present(NatureKit.BANK_ROCKS)
	if pool.is_empty():
		return
	var piece: String = pool[rng.randi() % pool.size()]
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if mesh == null:
		return
	var bounds: AABB = mesh.get_aabb()
	var across: float = DoorwayOpenings.boulder_across(size.x)
	var need_tall: float = size.y / (1.0 - BOULDER_SINK)
	var wide: float = across / maxf(bounds.size.x, 0.01)
	var tall_scale: float = need_tall / maxf(bounds.size.y, 0.01)
	var deep: float = clampf(DoorwayOpenings.BOULDER_DEPTH / maxf(bounds.size.z, 0.01), minf(wide, tall_scale) * 0.65, maxf(wide, tall_scale) * 1.1)
	var stretch := Vector3(wide, tall_scale, deep)
	var tall: float = bounds.size.y * stretch.y
	var leaf := MeshInstance3D.new()
	leaf.name = PIECE
	leaf.mesh = mesh
	var material: ShaderMaterial = view.shaded_material(mesh, rng.randi() % view.SHADES.size(), MOSS_TONE if "moss" in covering else Color.WHITE)
	leaf.material_override = material
	leaf.set_meta("opaque_material", material)
	leaf.set_meta("made", "rock")
	holder.add_child(leaf)
	var ground: float = minf(RoomDoors.ground_at(view, holder, turn, Vector3.ZERO), 0.0) - tall * BOULDER_SINK
	square_leaf(view, leaf, bounds, stretch, rng)
	if heap:
		heap_stones(view, leaf, bounds, stretch, rng)
	var foot: Vector3 = Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	var whole: AABB = WayLid.leaf_bounds(leaf, Transform3D(Basis.from_scale(stretch), -foot * stretch))
	var pivot: Vector3 = WayLid.aside_hinge(size.x * 0.5, whole.position.z, whole.end.z)
	var offset: Transform3D = Transform3D(Basis(), Vector3(-pivot.x / stretch.x, ground / stretch.y, -pivot.z / stretch.z) - foot)
	WayLid.hang_leaf(view, leaf, turn, Vector3.DOWN, pivot, stretch, offset, WayLid.ASIDE)
	if "vines" in covering:
		hang_vines(view, leaf, side, bounds, stretch)
	if heap:
		WayRubbleLook.lay(view, holder, turn, leaf, side, size.x * 0.5, tall + HEAP_SIZE.y, null, catalogue)
	stand_shoulders(view, holder, turn, size, rng)

const WORKED_DEPTH: float = 0.4
const WORKED_MARGIN: float = 0.16
const WORKED_PROUD: float = 0.06
const HEWN_JAMB := Vector3(0.6, 0.0, 1.5)
const HEWN_LINTEL: float = 0.45
const HEWN_BROW: float = 1.3

static func hang_worked_door(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, size: Vector2, hewn: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (WayLookSide.of(view, holder, side).edge + ":leaf").hash()
	var ground: float = minf(RoomDoors.ground_at(view, holder, turn, Vector3.ZERO), 0.0) - WORKED_MARGIN
	var tall: float = size.y - ground
	var slab: MeshInstance3D = view.box(holder, Vector3.ZERO, Vector3(size.x, tall, WORKED_DEPTH), HouseScans.shared_for("cut_stone"))
	slab.name = PIECE
	slab.set_meta("made", "rock")
	var dressed: Material = HouseScans.shared_for("ashlar_small")
	var skin: float = WORKED_DEPTH + 2.0 * WORKED_PROUD
	for sign_value: float in [-1.0, 1.0]:
		view.box(slab, Vector3(sign_value * (size.x - WORKED_MARGIN) * 0.5, 0.0, 0.0), Vector3(WORKED_MARGIN, tall, skin), dressed)
	for height: float in [WORKED_MARGIN * 1.5, tall * 0.5, tall - WORKED_MARGIN * 0.5]:
		view.box(slab, Vector3(0.0, height - tall * 0.5, 0.0), Vector3(size.x - 2.0 * WORKED_MARGIN, WORKED_MARGIN, skin), dressed)
	var pivot: Vector3 = WayLid.aside_hinge(size.x * 0.5, -skin * 0.5, skin * 0.5)
	WayLid.hang_leaf(view, slab, turn, Vector3.DOWN, pivot, Vector3.ONE, Transform3D(Basis(), Vector3(0.0, ground + tall * 0.5, 0.0) - pivot), WayLid.ASIDE)
	if hewn:
		hew_frame(view, holder, turn, size, ground, rng)
	stand_shoulders(view, holder, turn, size, rng, HEWN_JAMB.x * 0.5 if hewn else 0.0)

static func hew_frame(view: MapRoomView, holder: Node3D, turn: Transform3D, size: Vector2, ground: float, rng: RandomNumberGenerator) -> void:
	var stuff: Material = HouseScans.shared_for("ashlar")
	var tall: float = size.y - ground
	for sign_value: float in [-1.0, 1.0]:
		var jamb: MeshInstance3D = view.box(holder, Vector3.ZERO, Vector3(HEWN_JAMB.x, tall, HEWN_JAMB.z), stuff)
		jamb.name = "DoorShoulderJamb"
		jamb.transform = turn * Transform3D(Basis(), Vector3(sign_value * (size.x + HEWN_JAMB.x) * 0.5, ground + tall * 0.5, 0.0))
	var wide: float = size.x + 2.0 * HEWN_JAMB.x
	var lintel: MeshInstance3D = view.box(holder, Vector3.ZERO, Vector3(wide + 0.3, HEWN_LINTEL, HEWN_JAMB.z + 0.16), stuff)
	lintel.name = "DoorLintel"
	lintel.transform = turn * Transform3D(Basis(), Vector3(0.0, size.y + HEWN_LINTEL * 0.5, 0.0))
	var brow: MeshInstance3D = steep_rock(view, 1.0, Vector3(wide + 1.2, HEWN_BROW, HEWN_JAMB.z + 0.3), rng)
	if brow == null:
		return
	brow.name = "DoorBrow"
	brow.transform = turn * Transform3D(Basis(), Vector3(0.0, size.y + HEWN_LINTEL * 0.6, 0.0)) * brow.transform
	holder.add_child(brow)

static func stand_shoulders(view: MapRoomView, holder: Node3D, turn: Transform3D, size: Vector2, rng: RandomNumberGenerator,
		beside: float = 0.0) -> void:
	for sign_value: float in [-1.0, 1.0]:
		var full := Vector3(rng.randf_range(1.9, 2.5), size.y * rng.randf_range(1.3, 1.5) / (1.0 - BOULDER_SINK), rng.randf_range(1.9, 2.4))
		var shoulder: MeshInstance3D = steep_rock(view, sign_value, full, rng)
		if shoulder == null:
			return
		var at := Vector3(sign_value * ((size.x + full.x) * 0.5 + beside), 0.0, rng.randf_range(0.0, 0.3))
		at.y = minf(RoomDoors.ground_at(view, holder, turn, at), 0.0) - full.y * BOULDER_SINK
		shoulder.name = "DoorShoulder"
		shoulder.transform = turn * Transform3D(Basis(), at) * shoulder.transform
		holder.add_child(shoulder, true)

static func square_leaf(view: MapRoomView, leaf: MeshInstance3D, bounds: AABB, stretch: Vector3, rng: RandomNumberGenerator) -> void:
	var whole: Vector3 = bounds.size * stretch
	var foot := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	for sign_value: float in [-1.0, 1.0]:
		var full := Vector3(whole.x * rng.randf_range(0.48, 0.56), whole.y * rng.randf_range(1.1, 1.18), whole.z * rng.randf_range(0.6, 0.75))
		var corner: MeshInstance3D = steep_rock(view, -sign_value, full, rng)
		if corner == null:
			return
		corner.name = "DoorCorner"
		corner.transform = Transform3D(Basis.from_scale(Vector3.ONE / stretch), foot + Vector3(sign_value * (whole.x - full.x) * 0.5, 0.0, 0.0) / stretch) * corner.transform
		leaf.add_child(corner, true)

static func steep_rock(view: MapRoomView, sign_value: float, full: Vector3, rng: RandomNumberGenerator) -> MeshInstance3D:
	var named: Array[String] = []
	named.assign(STEEP_QUARTERS.keys())
	named = NatureKit.present(named)
	if named.is_empty():
		return null
	var piece: String = named[rng.randi() % named.size()]
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if mesh == null:
		return null
	var facing := Basis(Vector3.UP, (STEEP_QUARTERS[piece] + (0 if sign_value > 0.0 else 2)) * PI * 0.5)
	var turned: AABB = Transform3D(facing) * mesh.get_aabb()
	var stretch: Vector3 = full / turned.size.max(Vector3.ONE * 0.01)
	var foot := Vector3(turned.get_center().x, turned.position.y, turned.get_center().z)
	var rock := MeshInstance3D.new()
	rock.mesh = mesh
	var material: ShaderMaterial = view.shaded_material(mesh, rng.randi() % view.SHADES.size())
	rock.material_override = material
	rock.set_meta("opaque_material", material)
	rock.transform = Transform3D(Basis.from_scale(stretch), -foot * stretch) * Transform3D(facing)
	return rock

static func hang_vines(view: MapRoomView, leaf: MeshInstance3D, side: int, bounds: AABB, stretch: Vector3) -> void:
	var clumps: Array[String] = NatureKit.present(IVY_CLUMPS)
	if clumps.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = (WayLookSide.of(view, leaf.get_parent(), side).edge + ":vines").hash()
	var shape: TriangleMesh = GpuReadback.triangles(leaf.mesh)
	var unstretch := Basis.from_scale(Vector3(1.0 / stretch.x, 1.0 / stretch.y, 1.0 / stretch.z))
	for face: float in [-1.0, 1.0]:
		var walls: Array[Dictionary] = brow_hits(shape, bounds, face)
		var count: int = mini(rng.randi_range(2, 3), walls.size())
		for n: int in range(count):
			var mesh: Mesh = NatureMeshes.mesh(clumps[rng.randi() % clumps.size()])
			if mesh == null:
				continue
			var wall: Dictionary = walls[int((n + rng.randf_range(0.2, 0.8)) / count * walls.size())]
			var own: AABB = mesh.get_aabb()
			var scale: float = bounds.size.y * stretch.y * rng.randf_range(0.5, 0.75) / maxf(own.size.y, 0.01)
			var facing: Vector3 = wall["normal"]
			var normal: Vector3 = (facing if facing.z * face > 0.0 else -facing) * unstretch
			var proud: Vector3 = (facing if facing.z * face > 0.0 else -facing) * bounds.size.z * IVY_PROUD
			var yaw: float = atan2(normal.x, normal.z) + rng.randf_range(-0.2, 0.2)
			var lean: float = slope_below(shape, bounds, wall["position"], face, own.size.y * scale * IVY_BEARING, stretch)
			var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -lean) * Basis.from_scale(Vector3.ONE * scale)
			var top := Vector3(own.get_center().x, own.end.y, own.get_center().z)
			var clump := MeshInstance3D.new()
			clump.name = "DoorVines"
			clump.mesh = mesh
			var source := mesh.surface_get_material(0) as StandardMaterial3D
			var look: Array = Palette.own_look(source)
			var material: ShaderMaterial = Palette.shade(source, look[0] as Color, float(look[1]))
			clump.material_override = material
			clump.set_meta("opaque_material", material)
			clump.set_meta(WayLid.OUTSIDE_BOUNDS, true)
			clump.transform = Transform3D(unstretch * turn, (wall["position"] as Vector3) + proud - unstretch * (turn * top))
			leaf.add_child(clump, true)

static func slope_below(shape: TriangleMesh, bounds: AABB, top: Vector3, face: float, length: float, stretch: Vector3) -> float:
	var level: float = maxf(top.y - length / stretch.y, bounds.position.y + bounds.size.y * 0.1)
	var foot: Dictionary = shape.intersect_ray(Vector3(top.x, level, bounds.get_center().z + face * (bounds.size.z + 1.0)), Vector3(0.0, 0.0, -face))
	if foot.is_empty():
		return 0.0
	var out: float = ((foot["position"] as Vector3).z - top.z) * face * stretch.z
	return clampf(atan2(out, (top.y - level) * stretch.y), 0.0, IVY_LEAN)

static func brow_hits(shape: TriangleMesh, bounds: AABB, face: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if shape == null:
		return found
	var centre: Vector3 = bounds.get_center()
	for place: int in range(IVY_PLACES):
		var x: float = centre.x + lerpf(-0.32, 0.32, place / float(IVY_PLACES - 1)) * bounds.size.x
		var crest: Dictionary = shape.intersect_ray(Vector3(x, bounds.end.y + 1.0, centre.z), Vector3.DOWN)
		if crest.is_empty():
			continue
		for down: float in IVY_LEVELS:
			var level: float = (crest["position"] as Vector3).y - bounds.size.y * down
			var wall: Dictionary = shape.intersect_ray(Vector3(x, level, centre.z + face * (bounds.size.z + 1.0)), Vector3(0.0, 0.0, -face))
			if not wall.is_empty() and absf((wall["normal"] as Vector3).z) >= IVY_FACING:
				found.append(wall)
				break
	return found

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
		var mesh: Mesh = NatureMeshes.mesh(stones[rng.randi() % stones.size()])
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
static func hang_slab_leaf(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, kit_family: String, size: Vector2,
		kit: String = "") -> Slab:
	var leaf := Slab.new()
	leaf.name = PIECE
	var rest := Transform3D.IDENTITY
	var half: float
	var near: float
	var far: float
	var material: Material
	# The wall kit's own wall where the side wears one (MapRoomView.side_kits: the dwarven halls' courses), as the walls either
	# side of the gap: the family's plain wall stood as a flat brown panel in a dwarven wall (119183 west, 2026-10-29).
	var seen: WayLookSide = WayLookSide.of(view, holder, side)
	var wall_kit: String = kit if not kit.is_empty() else seen.kit if not kit_family.is_empty() else ""
	var kit_wall: Mesh = CaveKit.mesh("wall", kit_family, wall_kit) if not kit_family.is_empty() else null
	if kit_wall != null:
		half = size.x * 0.5 - 0.03
		leaf.mesh = slab_mesh(kit_family, 2.0 * half, wall_kit, size.y)
		var bounds: AABB = leaf.mesh.get_aabb()
		near = -bounds.position.z
		far = bounds.end.z
		# One of the shades the wall round it is drawn in (vary_wall()), chosen by the edge, so both rooms agree.
		var rng := RandomNumberGenerator.new()
		rng.seed = (seen.edge + ":slab").hash()
		material = view.shaded_material(kit_wall, rng.randi() % view.SHADES.size() if kit_family == "natural" else 1 + rng.randi() % 3)
	else:
		half = size.x * 0.5 - 0.03
		var height: float = size.y - 0.03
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

static func hang_finished_slab(view: MapRoomView, holder: Node3D, turn: Transform3D, finish: Dictionary, size: Vector2) -> Slab:
	var leaf := Slab.new()
	leaf.name = PIECE
	var made := HouseKitParts.point(finish, "size")
	var tall: float = size.y - 0.03
	leaf.half = size.x * 0.5 - 0.03
	leaf.near = made.z * 0.5
	leaf.far = leaf.near
	leaf.rest = Transform3D(Basis.from_scale(Vector3(2.0 * leaf.half / made.x, tall / made.y, 1.0)), Vector3(0.0, tall * 0.5, 0.0))
	leaf.set_meta("made", "door")
	for part: Array in HouseKitCrown.slab_parts(finish):
		var mesh := part[0] as Mesh
		var kind := str(part[1])
		var colour := str(part[2])
		var material := HouseScans.shared_for(kind, colour)
		if kind == TypedRead.text(finish, "material") and colour == TypedRead.text(finish, "colour"):
			wear(leaf, mesh, material)
			continue
		var front := MeshInstance3D.new()
		wear(front, mesh, material)
		leaf.add_child(front)
		var back := MeshInstance3D.new()
		wear(back, ModelMeshes.mirrored(mesh), material)
		back.rotation.y = PI
		leaf.add_child(back)
	holder.add_child(leaf)
	hang_slab(view, leaf, turn, leaf.far)
	return leaf

static func wear(piece: MeshInstance3D, mesh: Mesh, material: Material) -> void:
	piece.mesh = mesh
	piece.material_override = material
	piece.set_meta("opaque_material", material)

## How far a slab of the wall turns: a quarter, standing out of the jamb square to the wall.
const SLAB_SWING: float = PI / 2.0

## Hangs a slab of the wall (hang_slab_leaf()) on the +X jamb at its far edge, `far` out of the side, so that it
## turns a quarter into the room with its thickness going into the jamb: the gap is left clear from jamb to jamb,
## and the slab stands out of the jamb square to the wall, a wall's thickness short of the room's middle. A timber
## leaf is hinged at the room's face and its thickness turns into the opening, which is nothing for a plank and
## half the gap for a slab two units thick.
static func hang_slab(view: MapRoomView, leaf: Slab, turn: Transform3D, far: float) -> void:
	var hinge := Vector3(leaf.half, 0.0, far)
	WayLid.hang_leaf(view, leaf, turn, Vector3.DOWN, hinge, Vector3.ONE, Transform3D(Basis(), -hinge) * leaf.rest, SLAB_SWING)

static var _slabs: Dictionary[String, Mesh] = {}

static func slab_mesh(family: String, width: float, kit: String = "", height: float = NAN) -> Mesh:
	var key: String = "%s:%s:%.3f:%.3f" % [family, kit, width, height]
	if _slabs.has(key):
		return _slabs[key]
	var wall: Mesh = CaveKit.mesh("wall", family, kit)
	if wall == null:
		return null
	var make: Callable = func() -> Mesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tall: float = 1.0 if is_nan(height) else height / maxf(wall.get_aabb().end.y, 0.01)
		var stretch := Basis.from_scale(Vector3(width / CaveKit.SEGMENT, tall, CaveKit.FACE_DEPTH))
		for yaw: float in [0.0, PI]:
			GpuReadback.append(tool, wall, 0, Transform3D(Basis(Vector3.UP, yaw) * stretch, Vector3.ZERO))
		var mesh: ArrayMesh = GpuReadback.made(tool)
		mesh.surface_set_material(0, wall.surface_get_material(0))
		return mesh
	var slab: Mesh = ModelMeshes.derived(wall, make)
	if not ModelMeshes.is_stand_in(wall):
		_slabs[key] = slab
	return slab

## The piece a door of furniture is (the row's leaf.furniture): {"piece", "width", "height", "depth", "lie"}; a crate where the row
## names none.
static func baked_piece(furniture: Dictionary) -> Dictionary:
	return {"piece": str(furniture.get("piece", "crate")), "width": float(furniture.get("width", 0.45)), "height": float(furniture.get("height", 1.3)),
		"depth": float(furniture.get("depth", 0.4)), "lie": int(furniture.get("lie", 0))}

## A door of furniture (the record's leaf "furniture"): a piece of the wall that turns
## (hang_slab_leaf()) with the thing standing against it, on the face or faces of the wall whose room speaks of it
## (door_faces), so that the two swing as one: the bookcase that opens on a passage, the barrel with a way behind
## it. The thing is the leaf's child, standing on the floor inside the gap's width; it is scenery, as a room's props
## are, and does not fade with the wall. The five doors called shelf, the two sarcophagi and the two coffins across
## sides of adra.xml were a timber door in a pale frame.
static func hang_furniture_leaf(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, kit_family: String, size: Vector2,
		furniture: Dictionary = {}) -> Slab:
	var leaf: Slab = hang_slab_leaf(view, holder, turn, side, kit_family, size)
	leaf.set_meta("made", "furniture")
	var spec: Dictionary = baked_piece(furniture)
	var gap: float = 2.0 * leaf.half
	var tall: float = leaf.mesh.get_aabb().size.y - 0.1
	var width: float = gap * float(spec["width"])
	var height: float = minf(float(spec["height"]) if float(spec["height"]) > 0.0 else width, tall)
	if float(spec["height"]) <= 0.0:
		width = height
	var depth: float = float(spec["depth"]) * (1.0 if not kit_family.is_empty() else 0.7)
	var faces: int = WayLookSide.of(view, holder, side).faces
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
	if piece == "statue" and NatureMeshes.mesh(STATUE_MODEL) != null:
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
	var mesh: Mesh = NatureMeshes.mesh(piece) if NatureKit.available() else null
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

static func cloth_wall_faces(seen: WayLookSide, kit_family: String, opening_depth: float = 0.0, catalogue: MapCatalogue = null) -> Vector2:
	if catalogue != null and seen.normal != Vector3.ZERO:
		var ways: BakedEdges = BakedEdges.of(catalogue)
		var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
		if pieces != null:
			var rooms := Array(pieces.key_of(ways, seen.room, seen.side).split("|", false)).map(func(end: String) -> String: return end.get_slice(":", 0))
			if WayObject.in_planned_wall(catalogue, rooms):
				return Vector2(PLANNED_WALL_HALF, PLANNED_WALL_HALF)
			var baked: Vector2 = pieces.wall_face_depths(ways, seen.room, seen.side, seen.normal)
			if baked.x >= 0.0:
				return baked
	if not kit_family.is_empty():
		var kit_wall: Mesh = CaveKit.mesh("wall", kit_family, seen.kit)
		if kit_wall != null:
			var face: float = -kit_wall.get_aabb().position.z * CaveKit.FACE_DEPTH
			return Vector2(face, face)
	if opening_depth > 0.0:
		return Vector2(opening_depth * 0.5, opening_depth * 0.5)
	return Vector2(0.1, 0.1)

const WEB_PIXELS := 512
const WEB_SPOKES := 13
const WEB_RINGS := 8

static func web_strands() -> ImageTexture:
	var image: Image = web_strands_image()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

static func web_strands_image() -> Image:
	var image := Image.create(WEB_PIXELS, WEB_PIXELS, false, Image.FORMAT_RGBA8)
	image.fill(Color(1.0, 1.0, 1.0, 0.0))
	var hub := Vector2(WEB_PIXELS, WEB_PIXELS) * Vector2(0.46, 0.42)
	var ends: Array[Vector2] = []
	for i: int in range(WEB_SPOKES):
		var way := Vector2.from_angle(TAU * i / WEB_SPOKES + 0.17 * sin(i * 1.7))
		var across: float = ((WEB_PIXELS - 1 if way.x > 0.0 else 0) - hub.x) / way.x if way.x != 0.0 else INF
		var down: float = ((WEB_PIXELS - 1 if way.y > 0.0 else 0) - hub.y) / way.y if way.y != 0.0 else INF
		ends.append(hub + way * minf(across, down))
		spin_thread(image, hub, ends[i], 1.8)
	for ring: int in range(1, WEB_RINGS + 1):
		var reach: float = float(ring) / (WEB_RINGS + 0.5)
		for i: int in range(WEB_SPOKES):
			var from: Vector2 = hub.lerp(ends[i], reach + 0.02 * sin(i * 2.3 + ring))
			var next: int = (i + 1) % WEB_SPOKES
			var to: Vector2 = hub.lerp(ends[next], reach + 0.02 * sin(next * 2.3 + ring))
			var sag: Vector2 = (from + to) * 0.5
			sag = sag.lerp(hub, 0.08)
			spin_thread(image, from, sag, 1.3)
			spin_thread(image, sag, to, 1.3)
	return image

static func spin_thread(image: Image, from: Vector2, to: Vector2, radius: float) -> void:
	var steps: int = maxi(ceili(from.distance_to(to)), 1)
	var reach: int = ceili(radius)
	for step: int in range(steps + 1):
		var at: Vector2 = from.lerp(to, float(step) / steps)
		for y: int in range(floori(at.y) - reach, ceili(at.y) + reach + 1):
			for x: int in range(floori(at.x) - reach, ceili(at.x) + reach + 1):
				if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
					continue
				var cover: float = clampf(radius + 0.5 - at.distance_to(Vector2(x, y)), 0.0, 1.0)
				if cover > image.get_pixel(x, y).a:
					image.set_pixel(x, y, Color(1.0, 1.0, 1.0, cover))

static func hang_cloth_leaf(view: MapRoomView, holder: Node3D, frame: Node3D, turn: Transform3D, side: int, kit_family: String, size: Vector2,
		make: String = "folded", carved: Dictionary = {}, opening_depth: float = 0.0, catalogue: MapCatalogue = null) -> void:
	var seen: WayLookSide = WayLookSide.of(view, holder, side)
	var near_faces: Vector2 = cloth_wall_faces(seen, kit_family, opening_depth, catalogue)
	var width: float = size.x + (0.1 if not kit_family.is_empty() else 0.2)
	var top: float = size.y + 0.1
	var height: float = top - 0.05
	var named: String = str(carved.get("named", "")).to_lower()
	var file: String = str(carved.get("file", ""))
	var model: Mesh = CaveKit.loaded("door_model/" + named, file) if not file.is_empty() else null
	var faces: int = seen.faces
	if make == "web" and faces == 3:
		faces = 1
	for face: int in [1, 2]:
		if faces & face == 0:
			continue
		var leaf := MeshInstance3D.new()
		leaf.name = PIECE
		var fit := Transform3D.IDENTITY
		if model != null:
			var own: AABB = model.get_aabb()
			leaf.mesh = model
			leaf.set_meta("door_model", named)
			fit = Transform3D(Basis.from_scale(Vector3(width / maxf(own.size.x, 0.01), height / maxf(own.size.y, 0.01), 1.0)), Vector3.ZERO) \
					* Transform3D(Basis(), -own.get_center())
		else:
			leaf.mesh = WayObject.hanging_sheet(width, height, make)
			var material: Material = WayObject.hanging_dress(make, seen.edge)
			leaf.material_override = material
			leaf.set_meta("opaque_material", material)
		var depth: float = leaf.mesh.get_aabb().size.z
		leaf.set_meta("made", "cloth")
		leaf.set_meta("face", face)
		var near: float = near_faces.x if face == 1 else near_faces.y
		var out: float = -1.0 if face == 1 else 1.0
		var hinge := Vector3(0.0, top, out * (near + 0.03))
		var rest := Transform3D(Basis(), Vector3(0.0, top - height * 0.5, out * (near + 0.03 + depth * 0.5))) * fit
		(holder if face == 1 else frame).add_child(leaf)
		WayLid.hang_leaf(view, leaf, turn, Vector3.RIGHT if face == 1 else Vector3.LEFT, hinge, Vector3.ONE,
			Transform3D(Basis(), -hinge) * rest, 1.1)

# Both faces belong to the moving leaf. Keep the hardware within the
# original swing envelope so the hinge and the collider stay identical.
static func plank_detail(leaf: MeshInstance3D, width: float, height: float, left: bool) -> void:
	var boards: Array[AABB] = []
	var hardware: Array[AABB] = []
	var pins: Array[AABB] = []
	var count := maxi(3, roundi(width / 0.21))
	var pitch := width / count
	var hinge := -1.0 if left else 1.0
	for i: int in count:
		boards.append(AABB(Vector3(-width * 0.5 + pitch * i + 0.007, -height * 0.5, -0.042), Vector3(pitch - 0.014, height, 0.084)))
	var scale := minf(1.0, minf(width / 0.85, height / 1.8))
	for face: float in [-1, 1]:
		for y: float in [-0.32, 0.32]:
			# Stepped forged strap with a broad heel and a flared end.
			for band: Vector3 in [Vector3(0.44, 0.12, 0.24), Vector3(0.23, 0.30, 0.15),
					Vector3(-0.06, 0.28, 0.11), Vector3(-0.24, 0.08, 0.18), Vector3(-0.32, 0.08, 0.08)]:
				var size := Vector3(width * band.y, scale * band.z, 0.012)
				var at := Vector3(hinge * width * band.x, y * height, face * 0.047)
				hardware.append(AABB(at - size * 0.5, size))
			for x: float in [0.44, 0.23, -0.06, -0.24]:
				var stud := Vector3(0.045 * scale, 0.045 * scale, 0.007)
				var pin := Vector3(hinge * width * x, height * y, face * 0.056)
				pins.append(AABB(pin - stud * 0.5, stud))
		var latch := Vector3(-hinge * width * 0.34, -height * 0.07, face * 0.047)
		var plate := Vector3(0.18 * scale, 0.34 * scale, 0.012)
		hardware.append(AABB(latch - plate * 0.5, plate))
		for y: float in [-0.085, 0.085]:
			var bar := Vector3(0.12 * scale, 0.034 * scale, 0.007)
			pins.append(AABB(latch + Vector3(0, y * scale, face * 0.009) - bar * 0.5, bar))
		var grip := Vector3(0.038 * scale, 0.14 * scale, 0.007)
		pins.append(AABB(latch + Vector3(hinge * 0.041 * scale, 0, face * 0.009) - grip * 0.5, grip))
	leaf.mesh = MaterialLibrary.shapes().box(Vector3(width, height, 0.066))
	leaf.material_override = HouseScans.material_for("oak", "382a22")
	HouseKitCrown.add_course(leaf, "Planks", boards, HouseScans.material_for(PLANKS["material"], PLANKS["colour"]))
	HouseKitCrown.add_course(leaf, "Straps", hardware, MaterialLibrary.standard(Color("211f20"), 0.54, 0, 0.55))
	HouseKitCrown.add_course(leaf, "Rivets", pins, MaterialLibrary.standard(Color("c6a575"), 0.39, 0, 0.48))

static func finish_leaf(leaf: MeshInstance3D, width: float, height: float, left: bool, carving: String, material: String = "") -> void:
	if carved_detail(leaf, width, height, left, carving, material):
		return
	if METAL_TONES.has(material):
		leaf.material_override = leaf_stuff(material)
	else:
		plank_detail(leaf, width, height, left)

static func leaf_stuff(material: String) -> Material:
	if not METAL_TONES.has(material):
		return HouseScans.material_for("oak", "a37048")
	var tone: Array = METAL_TONES[material]
	return MaterialLibrary.standard(tone[0], tone[1], 0, tone[2])

static func carved_detail(leaf: MeshInstance3D, width: float, height: float, left: bool, path: String, material: String = "") -> bool:
	var mesh: Mesh = CaveKit.loaded("door_model/carving/" + path.get_file(), path)
	if mesh == null:
		return false
	var own: AABB = mesh.get_aabb()
	var scale := Vector3(width / own.size.x, height / own.size.y, 1.0)
	var stuff: Material = leaf_stuff(material)
	var iron: Material = MaterialLibrary.standard(Color("211f20"), 0.54, 0, 0.55)
	var model := MeshInstance3D.new()
	model.name = "Carving"
	model.mesh = mesh
	model.transform = Transform3D(Basis(Vector3.UP, PI) if left else Basis(), Vector3.ZERO) \
		* Transform3D(Basis.from_scale(scale), -own.get_center() * scale)
	for surface: int in range(mesh.get_surface_count()):
		var made: Material = mesh.surface_get_material(surface)
		model.set_surface_override_material(surface, iron if made != null and made.resource_name == "iron" else stuff)
	leaf.mesh = MaterialLibrary.shapes().box(Vector3(width * 0.96, height * 0.96, 0.02))
	leaf.material_override = stuff
	leaf.add_child(model)
	return true

static func build_box_doorway(view: MapRoomView, frame: Node3D, turn: Transform3D, rustic: bool, gap: float, tall: float,
		depth: float = 0.0, detailed := false, carving: String = "", stuff: String = "", fittings: Array = []) -> void:
	var half: float = gap * 0.5 - 0.03
	var height: float = tall
	var thickness: float = 0.12
	var material: Material = Palette.shade(null, Color(0.32, 0.23, 0.14), 1.0, 0.0, Palette.DETAIL_NONE) if rustic \
		else view.make_material(Color(0.32, 0.23, 0.14))
	var leaves: int = DoorwayOpenings.leaves("plank", 2.0 * half)
	var width: float = 2.0 * half / float(leaves)
	var face: float = depth * 0.5 if depth != 0.0 else 0.12
	for index: int in range(leaves):
		var left: bool = index == 1
		var leaf: MeshInstance3D = view.box(frame, Vector3.ZERO, Vector3(width, height, thickness), material)
		leaf.name = PIECE_B if left else PIECE
		if detailed and width >= 0.45 and height >= 1.0:
			finish_leaf(leaf, width, height, left, carving, stuff)
		elif detailed and METAL_TONES.has(stuff):
			leaf.material_override = leaf_stuff(stuff)
		HouseKitCrown.hang_fittings(leaf, fittings, PLANKS, width, left)
		WayLid.hang_leaf(view, leaf, turn, Vector3.UP if left else Vector3.DOWN, Vector3(-half if left else half, 0.0, -face), Vector3.ONE,
			Transform3D(Basis(), Vector3(width / 2.0 if left else -width / 2.0, height / 2.0, thickness / 2.0)), PI * 0.5)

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
## room's, 2 the room across's) a plank leaf in a frame of oak, laid on the slab and turning with it:
## from one side a wall, from the other a door.
static func dress_one_sided(view: MapRoomView, leaf: Slab, face: int, carving: String = "", stuff: String = "") -> void:
	var out: float = -1.0 if face == 1 else 1.0
	var skin: float = leaf.near if face == 1 else leaf.far
	var back: Transform3D = leaf.rest.affine_inverse()
	var post: float = minf(1.25, leaf.half - 0.32 * 0.5)
	var lintel: float = minf(2.4, leaf.mesh.get_aabb().size.y - 0.15)
	var depth: float = 0.06
	var z: float = out * (skin + depth * 0.5)
	var frame: Material = HouseScans.material_for("oak", "382a22")
	var clear: float = 2.0 * post - 0.32
	var tall: float = lintel - 0.1
	var leaves: int = DoorwayOpenings.leaves("plank", clear)
	var width: float = clear / float(leaves)
	for index: int in range(leaves):
		var board: MeshInstance3D = view.box(leaf, Vector3.ZERO, Vector3(width, tall, depth), frame)
		if width >= 0.45 and tall >= 1.0:
			finish_leaf(board, width, tall, index == 1, carving, stuff)
		board.transform = back * Transform3D(Basis(), Vector3((clear - width) * (0.5 - float(index)), tall * 0.5, z))
		board.set_meta("one_sided", face)
	# The two posts, and the lintel over them.
	var pieces: Array[Array] = [
		[Vector3(-post, lintel * 0.5, z), Vector3(0.32, lintel, depth * 1.6)],
		[Vector3(post, lintel * 0.5, z), Vector3(0.32, lintel, depth * 1.6)],
		[Vector3(0.0, lintel, z), Vector3(2.0 * post + 0.32, 0.2, depth * 1.6)]]
	for piece: Array in pieces:
		var node: MeshInstance3D = view.box(leaf, Vector3.ZERO, piece[1], frame)
		node.transform = back * Transform3D(Basis(), piece[0])
		node.set_meta("one_sided", face)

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
		GpuReadback.add_held(target, Mesh.PRIMITIVE_TRIANGLES, arrays)
		target.surface_set_material(target.get_surface_count() - 1, material)

## A hidden door of rock or a lichen curtain (RoomDoors.build_doorway(), the record's `cover` "rocks" or "curtain") reads as its barrier until it
## opens (the user, 2026-10-25, on package 18's first round: no dark patch, no rocks lying about), as package 4's growth screen does
## (GrowthDoorway.hang_screen_leaves()): in each half of the gap, from its jamb toward the middle and a little past it, three rocks of the
## barrier's own (RoomBorders.ACCENTS "rocks"), as tall as its tallest, overlapping, leaning on each other; for a curtain lichen strands
## hang over their faces from their tops. Each half one mesh, hung as a leaf ("DoorLeaf" on the +X jamb, "DoorLeafB" on the -X one,
## WayLid.hang_leaf()), so DoorState parts them when the door opens and closes them again. Seeded by the edge: both rooms alike.
const LICHEN := Color(0.46, 0.52, 0.34)
## Half the gap the screen closes (the clear way's widest and its flanks: the run's rocks close in beyond it), how tall its rocks
## stand, how wide and deep (FIX.492, the user at 15257 The Redhorn Pass, 2026-11-13: "You can see the room behind the rocks! Make
## boulders higher and bigger ... more massive and the entrance like a small crevice between them"): over a man's head by far, as
## massive as the bank's biggest, where knee-to-hip rocks of 1.5 to 2.5 let the room behind show over them.
const SCREEN_HALF: float = 2.6
const SCREEN_TALL := Vector2(3.4, 4.2)
const SCREEN_WIDE := Vector2(1.8, 2.4)
const SCREEN_DEPTH := Vector2(1.8, 2.4)
## The crevice between the two halves, shut: half its width at the foot; the inner rocks lean toward it (CREVICE_LEAN), so their tops
## close over a dark slit instead of a gap one sees through.
const CREVICE_HALF: float = 0.18
const CREVICE_LEAN: float = 0.12
## The rocks of a half: the outer one by the jamb, the middle one, the inner one at the crevice (the tallest), and one behind them
## beyond the side (out of the room), which closes the view between their shoulders.
const SCREEN_ROCKS: int = 4
## Each of those rocks' height, of the screen's tall.
const SCREEN_SHARE: Array[float] = [0.85, 0.95, 1.0, 0.9]
## The rocks a screen is never made of: a flat slab reads as a grey block, not a rockfall (the user's "flat grey block" at 15257).
const SCREEN_NOT: Array[String] = ["rock_flat", "rock_slice", "rock_ledge", "cobble_b"]
static func hang_rock_screen(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, cover: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":rock-screen").hash()
	var pieces: Array[String] = []
	for piece: String in RoomBorders.ACCENTS["rocks"]["pieces"]:
		if not piece in SCREEN_NOT:
			pieces.append(piece)
	var pool: Array[String] = NatureKit.present(pieces)
	if pool.is_empty():
		return
	var lichen: StandardMaterial3D = MaterialLibrary.standard(LICHEN)
	var strand := ShapeLibrary.make_cylinder(0.03, 0.09, 1.0, 5, 1)
	var key: String = view.edge_key(side) + ":rock-screen"
	for i: int in range(2):
		var toward: float = -1.0 if i == 0 else 1.0
		var jamb: float = -toward * SCREEN_HALF
		# the half on the lowest ground under it, so no rock hangs where the ground falls along the side
		var foot: float = INF
		for t: float in [0.0, 0.5, 1.0]:
			foot = minf(foot, RoomDoors.ground_at(view, holder, turn, Vector3(jamb + toward * SCREEN_HALF * 1.1 * t, 0.0, 0.0)))
		var heap := ArrayMesh.new()
		var tops: Array[Vector2] = []
		for k: int in range(SCREEN_ROCKS):
			var name: String = pool[rng.randi() % pool.size()]
			var mesh: Mesh = NatureMeshes.mesh(name)
			if mesh == null:
				continue
			var box: AABB = mesh.get_aabb()
			var tall: float = rng.randf_range(SCREEN_TALL.x, SCREEN_TALL.y) * SCREEN_SHARE[k]
			var wide: float = rng.randf_range(SCREEN_WIDE.x, SCREEN_WIDE.y)
			var deep: float = rng.randf_range(SCREEN_DEPTH.x, SCREEN_DEPTH.y)
			var stretch := Vector3(wide / maxf(box.size.x, 0.01), tall / maxf(box.size.y, 0.01), deep / maxf(box.size.z, 0.01))
			# From the jamb toward the crevice: the outer rock's middle half its width in from the jamb, the inner rock's edge at the
			# crevice, the middle one between them overlapping both; the one behind them over the middle, out beyond the side.
			var middle: float = -toward * (CREVICE_HALF + wide * 0.5)
			var outer: float = jamb + toward * wide * 0.5
			var spots: Array[float] = [outer, lerpf(outer, middle, 0.5), middle, lerpf(outer, middle, 0.5)]
			var along: float = spots[k] + rng.randf_range(-0.1, 0.1)
			var out: float = deep * 0.55 if k == 3 else rng.randf_range(-0.25, 0.25)
			var at := Vector3(along - jamb, -0.3, out)
			var inward: float = CREVICE_LEAN * toward if k == 2 else rng.randf_range(-0.08, 0.08)
			var lean := Basis(Vector3.BACK, -inward) * Basis(Vector3.RIGHT, rng.randf_range(-0.08, 0.08))
			var shaded: ShaderMaterial = view.shaded_material(mesh, rng.randi() % view.SHADES.size(), RoomBorders.bank_tone(view, side, key, k))
			append_mesh(heap, mesh, Transform3D(lean * Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(stretch), at)
				* Transform3D(Basis(), -Vector3(box.get_center().x, box.position.y, box.get_center().z)), shaded)
			tops.append(Vector2(at.x, tall - 0.35))
		if cover == "curtain":
			# lichen hanging from the rocks' tops over both faces, uneven, thick enough to read as an overgrown rockslide
			for face: float in [-1.0, 1.0]:
				for top: Vector2 in tops:
					for n: int in range(rng.randi_range(3, 5)):
						var length: float = top.y * rng.randf_range(0.45, 0.85)
						var x: float = top.x + rng.randf_range(-0.6, 0.6)
						var sway := Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12))
						append_mesh(heap, strand, Transform3D(sway * Basis.from_scale(Vector3(rng.randf_range(0.9, 1.6), length,
							rng.randf_range(0.9, 1.6))), Vector3(x, top.y - length * 0.5, face * rng.randf_range(0.55, 0.8))), lichen)
		var leaf := MeshInstance3D.new()
		leaf.name = PIECE if i == 0 else PIECE_B
		leaf.mesh = heap
		leaf.set_meta("made", "rock")
		holder.add_child(leaf)
		WayLid.hang_leaf(view, leaf, turn, Vector3.DOWN if i == 0 else Vector3.UP, Vector3(jamb, foot, 0.0), Vector3.ONE,
			Transform3D.IDENTITY, WayGrowthLook.PART)
