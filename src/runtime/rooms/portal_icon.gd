class_name PortalIcon
extends Node3D


const TOWER_TINT := Color(0.96, 0.95, 0.91)
const TOWER_DARK := Color(0.30, 0.29, 0.30)
const TOWER_SATURATION: float = 0.1
const TOWER_STOREY: float = 1.8
const TOWER_LOWEST: float = 7.0
const TOWER_TALLEST: float = 11.0
const TOWER_SHARE: float = 0.86
const TOWER_WIDEST: float = 7.0
const TOWER_SLENDER: float = 1.2
const DOOR_HEIGHT: float = 3.2
const DARK_ROOF := Color(0.24, 0.22, 0.26)
const HUT_WOOD := Color(0.62, 0.52, 0.40)
const THATCH := Color(0.70, 0.60, 0.42)
const KERB_STONE := Color(0.64, 0.62, 0.58)
const LANDING_WOOD := Color(0.45, 0.37, 0.28)
const WAYMARK: String = "waymark"
const WAYMARK_HEIGHT: float = 2.2
const WAYMARK_STONE := Color(0.43, 0.40, 0.35)
const WAYMARK_FOOT := Color(0.31, 0.28, 0.23)
const INSIDE_ROW: String = "front_inside"
const WAY_UP: float = Grid.LEVEL_HEIGHT
const HEAD_TOP: String = "head_top"
const BARE_HEAD: String = "bare_head"
const LANDING_TOP: float = WAY_UP - 0.025
const LANDING_THICK: float = 0.35
const LANDING_MARGIN: float = 1.4
const TREE_FOOT := Vector2(0.3, 0.3)
const TREE_GIRTH: float = 0.55
const TREE_REACH: float = 0.9
const TREE_CROWN: float = 0.9
const TREE_FORK: float = 1.1
const TREE_BOUGH: float = 0.16
const PATH_POST: float = 2.8
const PATH_STONE: float = 2.2
const MOUND_SHARE: float = 0.44
const MOUND_RISE: float = 0.46
const MOUND_SINK: float = 0.6
const MOUND_POWER: float = 2.0
const MOUND_FOOT: float = 0.88
const MOUND_EASE: float = 0.07
const BARROW_DOOR: float = 2.6
const BARROW_JAMB: float = 0.6
const BARROW_WALL: float = 0.55
const BARROW_WALL_STONE: float = 1.3
const BARROW_KERB_STEP: float = 3.0
const BARROW_STONE := Color(0.56, 0.55, 0.53)
const BARROW_ROCK := Color(0.95, 0.94, 0.92)
const MOUTH_INSET: float = 0.6
const MOUTH_WIDTH := Vector2(2.4, 3.4)
const MOUTH_HEIGHT: float = 3.1
const MOUTH_ROCK_TALLEST: float = 6.0
const MOUTH_FLANK: float = 2.0
const FADE_OPACITY: float = 0.5

var kind: String = ""
var space: StringName = &""
var origin: String = ""
var pieces: Array[MeshInstance3D] = []
var glows: Array[GeometryInstance3D] = []
var faded: bool = false
var unlit: bool = false
var shell_panes: MultiMeshInstance3D = null
var extent := AABB()
var earthen: bool = false
var model_path: String = ""
var model_seat := Transform3D.IDENTITY
var model_coats: Array[Material] = []

const ENTRANCE_PIECE: String = "entrance_piece"
const ENTRANCE_TALL: String = "entrance_tall"
const ENTRANCE_META: StringName = &"entrance"
const DOOR_LEAF_MIDDLE: StringName = &"door_leaf_middle"

static func named_model(record: Dictionary) -> String:
	var path: String = str(record.get("model", ""))
	return "" if path.is_empty() or path == EntranceModels.BUILT else path

func build(record: Dictionary, look: Dictionary) -> void:
	model_look = look
	earthen = false
	kind = str(record.get("icon", "house"))
	space = record.get("id", &"")
	origin = str(record.get("icon_by", ""))
	name = "Portal_" + kind
	set_meta("space", str(space))
	set_meta("origin", origin); set_meta(INSIDE_ROW, bool(record.get(INSIDE_ROW, false)))
	if CampOutside.stand(self, record):
		refresh_extent()
		return
	var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE)
	var quarter: bool = posmod(roundi(SpaceSchema.fit_facing(record) / 90.0), 2) == 1
	var across: float = size.y if quarter else size.x
	var deep: float = size.x if quarter else size.y
	var box: Dictionary = record.get("box", {})
	var levels: int = 1
	if box.has("low"):
		levels = (box["high"] as Vector3i).z - (box["low"] as Vector3i).z + 1
	var stairwell: Dictionary = record.get("stairwell", {})
	var hand_hole: String = SmialModel.name_of(str(record.get("model", "")))
	if not hand_hole.is_empty() and smial(record) and build_smial_model(across, deep, hand_hole):
		earthen = true
		refresh_extent()
		return
	if HouseKitCrown.build_portal(self, str(space)):
		refresh_extent()
		attach_inhabited_porch(kind, record)
		return
	if kind in ["house", "hut", "cave", "door"] and str(record.get("kind", "")) != "barrow" and not smial(record) \
			and (not hand_hole.is_empty() or (str(record.get("model", "")).is_empty() and home(record) and OldKit.front_stands(catalogue_of(), space))) and build_home(across, deep, hand_hole):
		refresh_extent()
		attach_inhabited_porch(kind, record)
		return
	var hand_model: String = str(record.get("model", ""))
	if kind == "cave" and MouthFrame.mouth_model(hand_model):
		set_meta(CaveMouth.HAND_MOUTH, MouthFrame.mouth_model_id(hand_model))
		hand_model = ""
	var grown: float = float(record.get("model_scale", 1.0))
	if not hand_model.is_empty() and hand_model != EntranceModels.BUILT \
			and build_model(hand_model, across * grown, deep * grown, float(record.get("model_height", INF))):
		if bool(record.get("model_ruins", false)):
			for part: Array in TownModel.ruins(across, deep, look, look_seed(), minf(across, deep) * grown):
				add_piece(part[0], Transform3D.IDENTITY, part[1], str(part[2]))
		earthen = not hand_hole.is_empty()
		refresh_extent()
		attach_inhabited_porch(kind, record)
		return
	var entrance: String = "" if record.has("stairwell") or (kind in ["house", "hut"] and (smial(record) or home(record))) else str(record.get(ENTRANCE_PIECE, ""))
	if not entrance.is_empty() and build_entrance(entrance, record, across, deep, levels):
		refresh_extent()
		return
	if kind in OldKit.BUILT_ICONS and not OldKit.front_stands(catalogue_of(), space):
		refresh_extent()
		return
	match kind:
		"tower":
			build_tower(across, deep, levels, bool(record.get("dark", false)), bool(record.get("inside", false)))
		"dark_tower":
			build_dark_tower(across, deep, levels, bool(record.get("inside", false)))
		"gate":
			build_door(across, deep, look)
		"cave":
			CaveMouth.build_cave(self, record, across, deep, look, front_aside(record, across))
		"stair":
			if stairwell.is_empty():
				build_stair(across, deep, look)
			else:
				build_stair_head(stairwell, look, str(record.get("kind", "")))
		"shaft":
			if stairwell.is_empty():
				build_stair(across, deep, look)
			else:
				build_shaft_rim(stairwell, look, str(record.get("kind", "")))
		"door":
			if str(record.get("kind", "")) == "barrow" and str(record.get("name", "")).to_lower().contains("cairn"):
				build_cairn(across, deep, look, record)
			elif str(record.get("kind", "")) == "barrow":
				build_barrow(across, deep, look, record)
			else:
				build_door(across, deep, look)
		"town":
			for part: Array in TownModel.walled(across, deep, look, look_seed(), town_gates(record), str(record.get("town_gate", "")) == "great"):
				add_piece(part[0], Transform3D.IDENTITY, part[1], str(part[2]))
		"village":
			for part: Array in TownModel.village(across, deep, look, look_seed(), in_shire(record)):
				add_piece(part[0], Transform3D.IDENTITY, part[1], str(part[2]))
		"ship":
			for part: Array in ShipModel.pieces(record, across, deep):
				var material: Material = OpeningDark.volume(part[0], Vector3.UP, part[2]) \
					if str(part[3]) == ShipModel.HOLE_LABEL else plain_material(part[2])
				add_piece(part[0], part[1], material, str(part[3]))
		"hut":
			if smial(record):
				build_hole(across, deep, look)
			elif wild(record):
				build_cabin(across, deep, look)
			else:
				build_hut(across, deep, look)
		SpaceSchema.LEGEND_DOOR:
			if not stairwell.is_empty():
				build_hatch(stairwell, look)
		WAYMARK:
			build_waymark(across, deep)
		"thicket":
			if str(record.get("variant", "")) == "lean_to": LeanTo.build(self, across, deep, look)
			else: build_thicket(across, deep, look, str(record.get("variant", "thicket")), bool(record.get("ruin", false)))
		"path":
			if str(record.get("family", "")) == "path" or str(record.get("origin", "")) == "hand" or open_air_outside():
				build_trail(across, deep, look)
			else:
				build_path(across, deep, look)
		_:
			if smial(record):
				build_hole(across, deep, look)
			elif kind == "house" and wild(record):
				build_cabin(across, deep, look)
			else:
				build_house(across, deep, look)
	refresh_extent()
	attach_inhabited_porch(kind, record)

static func front_door(icon: Node3D, box: AABB) -> Array[Vector3]:
	if icon.has_meta(HouseKitCrown.DOOR_FOOT_META) and icon.has_meta(HouseKitCrown.DOOR_SIDE_META):
		return [icon.get_meta(HouseKitCrown.DOOR_FOOT_META), RectIndex.side_normal(Grid.SIDES.find(str(icon.get_meta(HouseKitCrown.DOOR_SIDE_META))))]
	return [Vector3(float(icon.get_meta(DOOR_LEAF_MIDDLE, box.get_center().x)), box.position.y, box.position.z), Vector3.FORWARD]

func attach_inhabited_porch(icon_kind: String, record: Dictionary) -> void:
	light_home(icon_kind, record)
	var catalogue: MapCatalogue = catalogue_of()
	var way: Dictionary = EntranceModels.way_of(catalogue, record, way_in())
	SecretDark.hang(self, catalogue, str(way.get("room", "")), str(way.get("dir", "")))

func light_home(icon_kind: String, record: Dictionary) -> void:
	if extent.size == Vector3.ZERO or not icon_kind in ["house", "hut", "tower"]:
		return
	if bool(record.get("ruin", false)) or bool(record.get("model_ruins", false)) or bool(record.get("dark", false)):
		return
	if str(record.get("kind", "")) == "barrow":
		return
	var title: String = str(record.get("name", "")).to_lower()
	var lower_model: String = str(record.get("model", "")).to_lower()
	for bad: String in RoomWindows.UNINHABITED_WORDS:
		if title.contains(bad) or lower_model.contains(bad):
			return
	var y: float = clampf(extent.size.y * 0.35, 1.8, 2.8)
	var door: Array[Vector3] = front_door(self, extent)
	if not has_meta(HouseKitCrown.NO_LAMP_META):
		glows.append(PropLights.attach_porch(self, door[0] + Vector3.UP * y + door[1] * 0.35))
	if not model_path.is_empty():
		var panes: MultiMeshInstance3D = ModelWindows.attach(self, model_path, model_seat, record)
		if panes != null:
			glows.append(panes)
	show_glows()

func build_model(path: String, across: float, deep: float, tallest: float = INF) -> bool:
	return place_model(path, across, deep, tallest, 0.0, false, "Model")

func build_entrance(piece: String, record: Dictionary, across: float, deep: float, levels: int) -> bool:
	var look: String = EntranceModels.look_of_piece(piece)
	var tower: bool = look in EntranceModels.TOWER_LOOKS
	var tallest: float = tower_size(across, deep, levels, bool(record.get("inside", false))).y if tower \
		else float(record.get(ENTRANCE_TALL, EntranceModels.tallest_of(piece)))
	var aside: float = front_aside(record, across)
	if look == "cave_door":
		var before: int = pieces.size()
		build_cave_mouth(across, deep, model_look, aside)
		if not place_model(NatureKit.path_of(piece), across, deep, CAVE_DOOR_TALL, aside, true, "Entrance"):
			for each: MeshInstance3D in pieces.slice(before):
				remove_child(each)
				each.queue_free()
			pieces.resize(before)
			return false
		for each: MeshInstance3D in pieces:
			if str(each.name) == "Entrance":
				each.position += Vector3(0.0, -CAVE_DOOR_SINK, MOUTH_INSET)
		set_meta(ENTRANCE_META, piece)
		set_meta("entrance_look", look)
		return true
	if not place_model(NatureKit.path_of(piece), across, deep, tallest, aside, true, "Entrance"):
		return false
	earthen = DressedMouth.dress(self, record, piece) if look in CaveMouth.DRESSED else bool(NatureKit.entry_of(piece).get("earthen", false))
	set_meta(ENTRANCE_META, piece)
	set_meta("entrance_look", look)
	return true

func place_model(path: String, across: float, deep: float, tallest: float, aside: float, to_front: bool, label: String, shift: Vector2 = Vector2.ZERO, claim: bool = true) -> bool:
	var scene: PackedScene = KitLoad.scene(path) if ResourceLoader.exists(path) else null
	if scene == null:
		push_warning("PortalIcon: the model %s of space %s does not load; its icon is drawn instead" % [path, space])
		return false
	var root: Node = scene.instantiate()
	var found: Array[Array] = []
	model_meshes(root, Transform3D(Basis(Vector3.UP, PI)), found)
	root.free()
	if found.is_empty():
		push_warning("PortalIcon: the model %s of space %s has no mesh; its icon is drawn instead" % [path, space])
		return false
	var bounds := AABB()
	for each: Array in found:
		var box: AABB = (each[1] as Transform3D) * (each[0] as Mesh).get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	var fit: float = minf(minf(across / maxf(bounds.size.x, 0.001), deep / maxf(bounds.size.z, 0.001)),
		tallest / maxf(bounds.size.y, 0.001))
	var centre: Vector3 = bounds.get_center()
	var at := Vector3(-centre.x * fit, -bounds.position.y * fit, -centre.z * fit)
	if to_front:
		var room: float = maxf(across - bounds.size.x * fit, 0.0) * 0.5
		at.x += clampf(aside, -room, room)
		at.z = -deep * 0.5 - bounds.position.z * fit
	at += Vector3(shift.x, 0.0, shift.y)
	var seat := Transform3D(Basis.from_scale(Vector3.ONE * fit), at)
	RoomTrees.platform_shell(path, scene, found)
	if claim:
		model_coats.clear()
	for each: Array in found:
		var solid: Material = model_material(each[2])
		var source: Material = each[2]
		var cards: bool = (each[0] as Mesh).has_meta(Palette.CANOPY_CUTOUT)
		if cards:
			var leaf := Palette.shade(source as StandardMaterial3D, model_look.get("tint", Palette.COUNTRY), float(model_look.get("saturation", Palette.SATURATION)))
			solid = TreeStand.crown_material(leaf, "", each[0], 0)
		var faded_coat := leaf_veil(solid) if cards else MaterialLibrary.faded_model(source, FADE_OPACITY)
		var coats: Array[Material] = [solid, faded_coat]
		var piece: MeshInstance3D = add_piece(each[0], seat * (each[1] as Transform3D), coats[0], label)
		piece.set_meta("faded_material", coats[1]); piece.set_meta(HouseDoor.LEAF, each[3])
		if claim and model_coats.is_empty():
			model_coats = coats
	if claim:
		set_meta("model", path)
		model_path = path
		model_seat = seat
		mark_door_leaf(path, found, seat)
		for mouth: Vector3 in ChimneySmoke.model_mouths(path, seat * Transform3D(Basis(Vector3.UP, PI))):
			smoke_at(mouth)
		add_to_group(WaySeat.MODELS)
		WaySeat.moved(self)
	return true

func mark_door_leaf(path: String, found: Array[Array], seat: Transform3D) -> void:
	var designs: Dictionary = OverlaySchema.plain_designs()
	var key: String = path.trim_prefix("res://assets/").get_basename()
	var front: Array = TypedRead.arr(TypedRead.dict(TypedRead.dict(TypedRead.dict(designs, key), "faces"), "front"), "leaves")
	var box := AABB()
	for each: Array in found:
		var leaf: String = each[3]
		if not leaf.is_empty() and (leaf in front or not designs.has(key)):
			var part: AABB = (each[1] as Transform3D) * (each[0] as Mesh).get_aabb()
			box = part if box.size == Vector3.ZERO else box.merge(part)
	if box.size != Vector3.ZERO:
		set_meta(DOOR_LEAF_MIDDLE, (seat * box.get_center()).x)

func place_shell(path: String, draft: HouseDraft, label: String) -> bool:
	var plan: Dictionary = JsonFile.fixed(path)
	if plan.is_empty():
		push_warning("PortalIcon: the plan %s of space %s does not read; its rooms stand open" % [path, space])
		return false
	var house: HouseDraft = draft if draft != null and draft.ready() else HouseDraft.ready_for(null, str(space), HouseKitCrown.plan_walls(plan), false)
	var turn := Transform3D(Basis(Vector3.UP, PI))
	for part: Array in HouseKitCrown.plan_parts(plan, house.pour):
		var mesh: Mesh = part[0]
		var pose: Transform3D = part[1]
		var material: Material = part[2]
		var piece := add_piece(mesh, turn * pose, material, label)
		DrawReach.cast(piece)
		PieceSurfaces.dress(piece, {&"house_shade": HouseKitCrown.shade_of(str(space))})
	if not house.panes.poses.is_empty():
		shell_panes = house.panes.node()
		shell_panes.transform = turn
		add_child(shell_panes)
	glows.append_array(ChimneySmoke.of_plan(self, plan, turn, ChimneySmoke.hearth_of(catalogue_of(), TypedRead.arr(plan, "rooms")), look_seed()))
	set_meta(HouseKitCrown.DOOR_FOOT_META, turn * HouseKitCrown.plan_foot(plan))
	set_meta(HouseKitCrown.DOOR_SIDE_META, "north")
	set_meta("model", path)
	return true

var model_look: Dictionary = {}
const MODEL_OWN_COLOUR: float = 0.5

func model_material(material: Material) -> Material:
	var source := material as StandardMaterial3D
	if source == null or model_look.is_empty():
		return material
	if PlantColours.natural(source):
		return Palette.shade(source, model_look.get("tint", Palette.COUNTRY), float(model_look.get("saturation", Palette.SATURATION)))
	var tint: Color = (model_look.get("tint", Color.WHITE) as Color).lerp(Color.WHITE, MODEL_OWN_COLOUR)
	var saturation: float = lerpf(float(model_look.get("saturation", Palette.SATURATION)), 1.0, MODEL_OWN_COLOUR)
	return Palette.shade(source, tint, saturation)

func look_seed() -> String:
	var catalogue: MapCatalogue = catalogue_of()
	return SpaceSchema.seed_of(catalogue.layout if catalogue != null else null, str(space))

func catalogue_of() -> MapCatalogue:
	var root: Node = get_parent()
	return root.get("catalogue") as MapCatalogue if root != null else null

func overlay_of() -> MapOverlay:
	var root: Node = get_parent()
	return root.get("overlay") as MapOverlay if root != null else null

func way_in() -> Dictionary:
	var root: Node = get_parent()
	var way: Variant = root.get("entry") if root != null else null
	return way if way is Dictionary else {}

func outside_room() -> String:
	return str(way_in().get("room", ""))

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for piece: String in NatureKit.PIECES.keys() + ImportedPieces.rows().keys():
		var path: String = NatureKit.path_of(str(piece))
		if not NatureKit.entry_of(str(piece)).has("entrance") or path.is_empty() or not ResourceLoader.exists(path):
			continue
		var root: Node = KitLoad.scene(path).instantiate()
		var found: Array[Array] = []
		model_meshes(root, Transform3D.IDENTITY, found)
		root.free()
		for each: Array in found:
			var view := MeshInstance3D.new()
			view.mesh = each[0]
			view.material_override = MaterialLibrary.faded_model(each[2], FADE_OPACITY)
			drawn.append({"piece": view})
	drawn.append({"material": MaterialLibrary.front_depth(BaseMaterial3D.CULL_BACK, SeeThroughOrder.MODEL_DEPTH), "on": Palette.fade_sources()})
	return drawn

static func model_meshes(node: Node, frame: Transform3D, found: Array[Array]) -> void:
	var here: Transform3D = frame * (node as Node3D).transform if node is Node3D else frame
	var view := node as MeshInstance3D
	if view != null and view.mesh != null:
		var mesh: Mesh = view.mesh
		var parts: Array[Mesh] = GpuReadback.singles(mesh)
		for surface: int in range(mesh.get_surface_count()):
			var material: Material = view.material_override
			if material == null:
				material = view.get_surface_override_material(surface)
			if material == null:
				material = mesh.surface_get_material(surface)
			if material == null:
				material = plain_material(TOWER_TINT)
			found.append([parts[surface], here, material, str(node.name if str(node.name).begins_with(GemLeaves.NODE_PREFIX) else node.get_parent().name) if GemLeaves.is_leaf(node) else ""])
	for child: Node in node.get_children():
		model_meshes(child, here, found)

func town_gates(record: Dictionary) -> Array[int]:
	var gates: Array[int] = [1]
	var root: Node = get_parent()
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	if catalogue == null:
		return gates
	var outside: Dictionary[String, bool] = {}
	for crossing: Array in SpaceRead.crossings_of(catalogue.layout, record.get("id", &"")):
		outside[str(crossing[2]) if catalogue.layout.frame_of(str(crossing[0])) == record.get("id", &"") else str(crossing[0])] = true
	if outside.size() > 1:
		gates.append(3)
	if outside.size() > 3:
		gates.append_array([0, 2])
	return gates

func in_shire(record: Dictionary) -> bool:
	var root: Node = get_parent()
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	var overlay: MapOverlay = root.get("overlay") as MapOverlay if root != null else null
	var outside: String = outside_room()
	if catalogue == null or overlay == null or not catalogue.room_table.has(outside):
		return false
	return BakedRooms.flag(catalogue, outside, "shire")

func smial(record: Dictionary) -> bool:
	var root: Node = get_parent()
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	if catalogue == null:
		return false
	if record.has("smial_rooms"):
		return (record["smial_rooms"] as Array).any(func(room: Variant) -> bool: return BakedRooms.flag(catalogue, str(room), "smial"))
	return SettleRead.smial(catalogue.layout, StringName(str(record.get("id", ""))))

func home(record: Dictionary) -> bool:
	var root: Node = get_parent()
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	if catalogue == null:
		return false
	if record.has("smial_rooms"):
		return (record["smial_rooms"] as Array).any(func(room: Variant) -> bool: return BakedRooms.flag(catalogue, str(room), "home"))
	return SettleRead.home(catalogue.layout, StringName(str(record.get("id", ""))))

func build_home(across: float, deep: float, hand: String = "") -> bool:
	var placed: Dictionary = SmialModel.cosy(look_seed(), Rect2(-across * 0.5, -deep * 0.5, across, deep), hand)
	if placed.is_empty() or not add_smial_parts(placed):
		return false
	set_meta("smial_home", true)
	return true

func add_smial_parts(placed: Dictionary) -> bool:
	var parts: Array[Array] = SmialModel.parts(str(placed["name"]))
	if parts.is_empty():
		return false
	for each: Array in parts:
		var piece: MeshInstance3D = add_piece(each[0], (placed["transform"] as Transform3D) * (each[1] as Transform3D), each[2], "Model")
		piece.set_meta("faded_material", MaterialLibrary.faded_model(each[2], FADE_OPACITY))
		if each.size() > 3 and not str(each[3]).is_empty():
			piece.set_meta(HouseDoor.LEAF, str(each[3]))
	var seat: Transform3D = placed["transform"]
	for mouth: Vector3 in ChimneySmoke.model_mouths(TypedRead.text(placed, "path"), seat):
		smoke_at(mouth)
	set_meta("smial_model", str(placed["name"]))
	set_meta("smial_door", placed["door"])
	set_meta("smial_size", placed["size"])
	return true

func build_hole(across: float, deep: float, look: Dictionary) -> void:
	if not build_smial_model(across, deep):
		build_smial(across, deep, look)

func build_smial_model(across: float, deep: float, hand: String = "") -> bool:
	var ground: Rect2 = smial_ground(across, deep)
	var placed: Dictionary = SmialModel.fit(hand, ground, true) if not hand.is_empty() else SmialModel.choose(look_seed(), ground)
	return not placed.is_empty() and add_smial_parts(placed)

static func smial_ground(across: float, deep: float) -> Rect2:
	var bank: float = clampf(minf(across, deep) * 0.16, 1.0, 3.2)
	var width: float = maxf(across - 2.0 * (Smial.WALL_OUT + bank), 5.0)
	var depth: float = maxf(deep - (Smial.WALL_OUT + bank) - Smial.FACE_OUT, 5.0)
	var reach: float = width * 0.5 + Smial.WALL_OUT + bank
	return Rect2(-reach, -deep * 0.5, 2.0 * reach, Smial.FACE_OUT + depth + Smial.WALL_OUT + bank)

func build_smial(across: float, deep: float, look: Dictionary) -> void:
	var bank: float = clampf(minf(across, deep) * 0.16, 1.0, 3.2)
	var width: float = maxf(across - 2.0 * (Smial.WALL_OUT + bank), 5.0)
	var depth: float = maxf(deep - (Smial.WALL_OUT + bank) - Smial.FACE_OUT, 5.0)
	var rect := Rect2(-width * 0.5, -deep * 0.5 + Smial.FACE_OUT, width, depth)
	var spec: Dictionary = {"rect": rect, "sides": ["bank", "front", "bank", "bank"], "banks": [bank, 0.0, bank, bank]}
	var door_at := Vector3(0.0, 0.0, rect.position.y - Smial.FACE_OUT)
	for part: Array in Smial.build([spec], door_at, Vector3.FORWARD, look, look_seed()):
		var piece: MeshInstance3D = add_piece(part[0], Transform3D.IDENTITY, part[1], str(part[2]))
		if str(part[2]) == "Turf":
			piece.set_meta("faded_material", MaterialLibrary.faded_model(Palette.shade(null, look.get("turf", Smial.TURF), 1.0, 0.0, Palette.DETAIL_NONE), Palette.FADE_OPACITY))

	smoke_at(Smial.chimney_top([spec], look_seed(), 0.0))

func hearth() -> ChimneySmoke.Hearth:
	var known := catalogue_of()
	return ChimneySmoke.hearth_of(known, SpaceRead.members_of(known.layout, space) if known != null and known.layout != null else [])

func smoke_at(at: Vector3) -> void:
	var lived := hearth()
	if at != Vector3.INF and lived != ChimneySmoke.Hearth.COLD:
		glows.append(ChimneySmoke.rise(self, at, lived, look_seed()))

static func front_aside(record: Dictionary, across: float) -> float:
	var placement: Transform3D = record.get("placement", Transform3D.IDENTITY)
	var to_room: Vector2 = (record.get("front_fit", {}) as Dictionary).get("toward", Vector2.ZERO)
	var toward: Vector3 = placement.basis.orthonormalized().inverse() * Vector3(to_room.x, 0.0, -to_room.y)
	var reach: float = maxf(across * 0.5 - MOUTH_WIDTH.y, 0.0)
	return clampf(toward.x, -reach, reach)

static func tower_size(across: float, deep: float, levels: int, inside: bool) -> Vector2:
	var width: float = minf(minf(across, deep) * TOWER_SHARE, TOWER_WIDEST)
	var height: float = clampf(levels * TOWER_STOREY, TOWER_LOWEST, TOWER_TALLEST)
	if inside:
		return Vector2(width, height)
	var tall: float = maxf(levels * Grid.LEVEL_HEIGHT, TOWER_LOWEST)
	var wide: float = maxf(width, minf(minf(across, deep) * TOWER_SHARE, tall / TOWER_SLENDER))
	return Vector2(wide, maxf(minf(tall, wide * 3.0), height))

func build_tower(across: float, deep: float, levels: int, dark: bool, inside: bool = true) -> void:
	var sized: Vector2 = tower_size(across, deep, levels, inside)
	var width: float = sized.x
	var height: float = sized.y
	var tint: Color = TOWER_DARK if dark else TOWER_TINT
	var shaft: Mesh = NatureMeshes.mesh("tower_round")
	if shaft == null:
		var plain := ShapeLibrary.make_cylinder(width * 0.5, width * 0.5, height)
		add_piece(plain, Transform3D(Basis(), Vector3(0.0, height * 0.5, 0.0)), plain_material(tint), "Shaft")
		return
	var native: float = NatureKit.height_of("tower_round")
	var count: int = maxi(1, roundi(height / (width * native)))
	var rise: float = height / (count * native)
	var material: ShaderMaterial = Palette.shade(shaft.surface_get_material(0) as StandardMaterial3D, tint, TOWER_SATURATION)
	for storey: int in range(count):
		add_piece(shaft, Transform3D(Basis.from_scale(Vector3(width, rise, width)), Vector3(0.0, storey * native * rise, 0.0)),
			material, "Shaft")
	var top: Mesh = NatureMeshes.mesh("tower_battlements")
	if top != null:
		add_piece(top, Transform3D(Basis.from_scale(Vector3(width, width, width)), Vector3(0.0, height, 0.0)),
			Palette.shade(top.surface_get_material(0) as StandardMaterial3D, tint, TOWER_SATURATION), "Battlements")
	add_door(Vector3(0.0, 0.0, -width * 0.5 - 0.02), tint)

func build_house(across: float, deep: float, look: Dictionary) -> void:
	var width: float = across * 0.8
	var depth: float = deep * 0.8
	var walls := ShapeLibrary.make_box(Vector3(width, WallPieces.HEIGHT, depth))
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.35)
	add_piece(walls, Transform3D(Basis(), Vector3(0.0, WallPieces.HEIGHT * 0.5, 0.0)),
		Palette.shade(null, tint * Color(0.86, 0.80, 0.70), 1.0, 0.0, Palette.DETAIL_ROCK), "Walls")
	var roof: Mesh = NatureMeshes.mesh("roof_gable")
	if roof != null:
		var stretch := Vector3((width + 1.6) / NatureKit.width_of("roof_gable"), 3.2 / NatureKit.height_of("roof_gable"),
			(depth + 1.6) / NatureKit.depth_of("roof_gable"))
		add_piece(roof, Transform3D(Basis.from_scale(stretch), Vector3(0.0, WallPieces.HEIGHT, 0.0)),
			Palette.shade(roof.surface_get_material(0) as StandardMaterial3D, tint * MapRoof.ROOF_TINT, MapRoof.ROOF_SATURATION,
				0.02, Palette.DETAIL_THATCH), "Roof")
	add_door(Vector3(0.0, 0.0, -depth * 0.5 - 0.02), tint)

func build_door(across: float, deep: float, look: Dictionary) -> void:
	var front: float = 0.0
	for segment: Dictionary in CaveKit.segments(true, "gate"):
		var shape: Mesh = CaveKit.mesh(str(segment["piece"]), "worked")
		if shape != null:
			front = maxf(front, -shape.get_aabb().position.z)
	var z: float = -deep * 0.5 + front
	for segment: Dictionary in CaveKit.segments(true, "gate"):
		var piece: String = str(segment["piece"])
		var mesh: Mesh = CaveKit.mesh(piece, "worked")
		if mesh == null:
			continue
		var stretch: float = across / Grid.SIZE
		var at := Vector3(float(segment["offset"]) * stretch, 0.0, z)
		var material: ShaderMaterial = kit_material(mesh, look)
		if bool(segment.get("single", false)):
			add_piece(mesh, Transform3D(Basis.from_scale(Vector3(stretch, 1.0, 1.0)), at), material, "Arch")
		else:
			for yaw: float in [0.0, PI]:
				add_piece(mesh, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(stretch, 1.0, CaveKit.FACE_DEPTH)), at),
					material, "Wall")
	add_door(Vector3(0.0, 0.0, z), (look.get("tint", Palette.COUNTRY) as Color), DoorwayOpenings.of(CaveKit.path_of("gate", "worked").trim_prefix("res://assets/").trim_suffix(".glb")),
		across / Grid.SIZE)

func build_stair(across: float, deep: float, look: Dictionary) -> void:
	var mesh: Mesh = LooseStone.mesh("stairs", "worked")
	if mesh != null:
		var stretch := Vector3(minf(across, LooseStone.STAIRS_WIDTH * 1.5) / LooseStone.STAIRS_WIDTH, 0.5,
			minf(deep, LooseStone.STAIRS_DEPTH) / LooseStone.STAIRS_DEPTH)
		add_piece(mesh, Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(stretch), Vector3(0.0, -LooseStone.STAIRS_RISE * 0.5, 0.0)),
			kit_material(mesh, look), "Stairs")
	var hole := ShapeLibrary.make_quad(Vector2(minf(across, 4.0), minf(deep, 6.0)))
	add_piece(hole, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.02, 0.0)), OpeningDark.flat(look.get("tint", OpeningDark.ROCK)),
		"Opening")

func build_dark_tower(across: float, deep: float, levels: int, inside: bool = true) -> void:
	var foot: Mesh = NatureMeshes.mesh("dark_tower_foot")
	var shaft: Mesh = NatureMeshes.mesh("dark_tower_shaft")
	if foot == null or shaft == null:
		build_tower(across, deep, levels, true, inside)
		return
	var sized: Vector2 = tower_size(across, deep, levels, inside)
	var width: float = sized.x
	var height: float = sized.y
	var s: float = width / NatureKit.width_of("dark_tower_foot")
	var stone: ShaderMaterial = Palette.shade(foot.surface_get_material(0) as StandardMaterial3D, TOWER_DARK, TOWER_SATURATION)
	var turn := Basis(Vector3.UP, PI)
	add_piece(foot, Transform3D(turn * Basis.from_scale(Vector3.ONE * s), Vector3.ZERO), stone, "GroundStorey")
	var y: float = NatureKit.height_of("dark_tower_foot") * s
	var native: float = NatureKit.height_of("dark_tower_shaft") * s
	var rest: float = maxf(height - y, native * 0.5)
	var count: int = maxi(1, roundi(rest / native))
	var rise: float = rest / (count * native)
	for storey: int in range(count):
		add_piece(shaft, Transform3D(turn * Basis.from_scale(Vector3(s, s * rise, s)), Vector3(0.0, y, 0.0)), stone, "Shaft")
		y += native * rise
	var top: Mesh = NatureMeshes.mesh("dark_tower_top")
	if top != null:
		add_piece(top, Transform3D(turn * Basis.from_scale(Vector3.ONE * s), Vector3(0.0, y, 0.0)), stone, "Battlements")
	var roof: Mesh = NatureMeshes.mesh("dark_tower_roof")
	if roof != null:
		add_piece(roof, Transform3D(turn * Basis.from_scale(Vector3(s, s * 1.4, s)), Vector3(0.0, y, 0.0)),
			Palette.shade(roof.surface_get_material(0) as StandardMaterial3D, DARK_ROOF, 0.12, 0.0, Palette.DETAIL_SLATE), "Roof")

const CAVE_DOOR_TALL: float = 3.6
const CAVE_DOOR_SINK: float = 0.25

func build_cave_mouth(across: float, deep: float, look: Dictionary, aside: float = 0.0) -> void:
	var rock: Color = (look.get("tint", Palette.COUNTRY) as Color) * Color(0.86, 0.85, 0.84)
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	var front: float = -deep * 0.5 + MOUTH_INSET
	var wide: float = clampf(across * 0.24, MOUTH_WIDTH.x, MOUTH_WIDTH.y)
	var tall: float = clampf(minf(across, deep) * 0.3, MOUTH_HEIGHT + 1.4, MOUTH_ROCK_TALLEST)
	var brow: Mesh = NatureMeshes.mesh("cave_overhang")
	if brow != null:
		var stretch: float = (wide + 1.4) / NatureKit.width_of("cave_overhang")
		add_piece(brow, Transform3D(Basis.from_scale(Vector3(stretch, 1.0, 1.0)), Vector3(aside, MOUTH_HEIGHT - 3.25, front + 0.9)),
			kit_material(brow, look), "Brow")
	var flank: float = maxf(across * 0.5 - absf(aside) - wide * 0.5, MOUTH_FLANK)
	var heap: Array[Array] = [
		["boulder_round_a", -1.0, 0.0, 0.92, 0.0], ["boulder_round_c", 1.0, 0.0, 0.84, 0.0],
		["boulder_round_b", 0.0, 0.10, 1.0, 0.30], ["boulder_round_c", -0.55, 0.30, 0.8, 0.34], ["boulder_round_a", 0.55, 0.32, 0.74, 0.34],
		["boulder_round_b", 0.0, 0.52, 0.8, 0.40], ["boulder_round_a", -0.4, 0.74, 0.5, 0.34], ["boulder_round_c", 0.42, 0.78, 0.46, 0.34]]
	for i: int in range(heap.size()):
		var entry: Array = heap[i]
		var piece: String = entry[0]
		var mesh: Mesh = NatureMeshes.mesh(piece)
		if mesh == null:
			continue
		var high: float = tall * float(entry[3])
		var width: float = float(entry[4]) * across if float(entry[4]) > 0.0 else flank
		var sx: float = width / NatureKit.width_of(piece)
		var sy: float = minf(high / NatureKit.height_of(piece), sx * DressedMouth.TALLEST)
		var sz: float = minf(sx, deep * 0.5 / NatureKit.width_of(piece))
		var x: float = aside + float(entry[1]) * ((wide + width) * 0.5 - 0.3) if float(entry[4]) <= 0.0 else float(entry[1]) * across * 0.5
		var z: float = front + width * 0.35 + float(entry[2]) * maxf(deep - width, 0.0)
		if float(entry[4]) > 0.0 and absf(float(entry[1])) < 0.01 and float(entry[2]) < 0.2:
			var over := Transform3D(Basis(Vector3.UP, i * 1.9) * Basis.from_scale(Vector3(sx, maxf(sy - MOUTH_HEIGHT / NatureKit.height_of(piece), sy * 0.35), sz)),
				Vector3(aside, MOUTH_HEIGHT - 0.2, front + 1.6))
			add_piece(mesh, over, Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK), "Rock")
			continue
		var place := Transform3D(Basis(Vector3.UP, i * 1.9) * Basis.from_scale(Vector3(sx, sy, sz)), Vector3(x, 0.0, z))
		add_piece(mesh, place, Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK),
			"Rock" if i < 3 else "Hill")

const INSET_WIDTH: float = 2.6
const INSET_HEIGHT: float = 3.3
const INSET_RECESS: float = 1.6
const INSET_PROUD: float = 0.5
const INSET_DARK: float = 0.6
const ROOT_BARK := Color(0.36, 0.28, 0.20)
const TIMBER_LEAF := Color(0.42, 0.33, 0.24)

func build_inset(look: Dictionary, lintel: bool = true, crawl: bool = false, frame: Dictionary = {}) -> void:
	for piece: MeshInstance3D in pieces:
		remove_child(piece)
		piece.queue_free()
	pieces.clear()
	var rock: Color = (look.get("tint", Palette.COUNTRY) as Color) * Color(1.04, 1.03, 1.0)
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	var tone: Color = MouthFrame.tone_of(frame, lintel, catalogue_of(), overlay_of())
	if not frame.is_empty() and MouthFrame.build(self, frame, tone):
		refresh_extent()
		return
	var wide: float = CaveMouth.CRAWL_SIZE.x if crawl else INSET_WIDTH
	var spring: float = (CaveMouth.CRAWL_SIZE.y if crawl else INSET_HEIGHT) - wide * 0.5
	MouthFrame.dark(self, wide * 0.5, spring, INSET_DARK, tone, 1.0)
	var seed: int = hash(look_seed())
	for side: float in [-1.0, 1.0]:
		var piece: String = "outcrop" if side < 0.0 else "outcrop_b"
		var mesh: Mesh = NatureMeshes.mesh(piece)
		if mesh == null:
			continue
		var high: float = spring + wide * 0.5 + 0.6 + 0.4 * float((seed >> (4 if side < 0.0 else 9)) & 3) / 3.0
		var sx: float = 1.5 / NatureKit.width_of(piece)
		var sy: float = high / NatureKit.height_of(piece)
		var turn := Basis(Vector3.UP, side * 0.35 + float(seed & 7) * 0.2) * Basis(Vector3.RIGHT, 0.08)
		add_piece(mesh, Transform3D(turn * Basis.from_scale(Vector3(sx, sy, sx)), Vector3(side * (wide * 0.5 + 0.5), -0.2, 0.55)),
			Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK), "Frame")
	var slab: Mesh = NatureMeshes.mesh("rock_f") if lintel else null
	if slab != null:
		for layer: int in range(2):
			var jitter: float = float((seed >> (layer * 5 + 2)) & 15) / 15.0 - 0.5
			var span: float = wide + 1.5 - 0.4 * layer + 0.4 * jitter
			var thick: float = 0.8 - 0.15 * layer
			var scale := Vector3(span / NatureKit.width_of("rock_f"), thick / NatureKit.height_of("rock_f"), 1.9 / NatureKit.width_of("rock_f"))
			var at := Vector3(0.3 * jitter, spring + wide * 0.5 - 0.1 + 0.62 * layer, 0.75 + 0.3 * layer)
			add_piece(slab, Transform3D(Basis(Vector3.BACK, 0.09 * jitter) * Basis(Vector3.UP, 0.25 * jitter + PI * layer) * Basis.from_scale(scale), at),
				Palette.shade(slab.surface_get_material(0) as StandardMaterial3D, rock * Color(0.95, 0.95, 0.94), saturation, 0.0, Palette.DETAIL_ROCK), "Lintel")
	add_piece(ShapeLibrary.make_box(Vector3(wide + 0.5, 0.18, 0.9)), Transform3D(Basis(Vector3.UP, 0.04), Vector3(0.0, 0.0, 0.1)),
		plain_material(rock * Color(0.92, 0.91, 0.88)), "Threshold")
	refresh_extent()

static func face_hash01(n: int) -> float:
	return float(((n * 2654435761) & 0xFFFFFFFF) >> 8 & 0xFFFF) / 65535.0

func wild(record: Dictionary) -> bool:
	var root: Node = get_parent()
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	var outside: String = outside_room()
	if catalogue == null or not catalogue.room_table.has(outside):
		return false
	if StringName(str(record.get("parent", MapLayout.WORLD))) != MapLayout.WORLD:
		return false
	return not catalogue.layout.ground.settled(outside)

func build_cabin(across: float, deep: float, look: Dictionary) -> void:
	var wall: Mesh = NatureMeshes.mesh("hut_wall")
	var door: Mesh = NatureMeshes.mesh("hut_door")
	if wall == null or door == null or bool(get_meta(INSIDE_ROW, false)):
		build_hut(across, deep, look)
		return
	var side: float = clampf(minf(across, deep) * 0.32, 2.8, 4.0)
	var high: float = clampf(side * 0.6, 1.9, 2.4)
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.4) * HUT_WOOD * Color(0.85, 0.82, 0.78)
	var wood: ShaderMaterial = Palette.shade(wall.surface_get_material(0) as StandardMaterial3D, tint, 0.4)
	for quarter: int in [0, 1, 2]:
		add_piece(door if quarter == 1 else wall, Transform3D(Basis(Vector3.UP, quarter * PI * 0.5) * Basis.from_scale(Vector3(side, high, side)),
			Vector3.ZERO), wood, "Wall")
	var stone: Color = (look.get("tint", Palette.COUNTRY) as Color)
	var rock: Array[Array] = [["boulder", -0.4, 0.5, 1.0], ["rock", 0.0, 0.54, 1.1], ["boulder", 0.4, 0.5, 1.0], ["rock_tall", -0.15, 0.62, 0.7]]
	for i: int in range(rock.size()):
		var entry: Array = rock[i]
		var mesh: Mesh = NatureMeshes.mesh(str(entry[0]))
		if mesh == null:
			continue
		var scale: float = side * float(entry[3]) / NatureKit.width_of(str(entry[0]))
		add_piece(mesh, Transform3D(Basis(Vector3.UP, i * 1.9) * Basis.from_scale(Vector3.ONE * scale),
			Vector3(side * float(entry[1]), 0.0, side * float(entry[2]))),
			Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, stone, float(look.get("saturation", Palette.SATURATION)), 0.0,
				Palette.DETAIL_ROCK), "Rock")
	var roof: Mesh = NatureMeshes.mesh("hut_roof")
	if roof != null:
		var eaves: float = (side + 0.7) / NatureKit.width_of("hut_roof")
		add_piece(roof, Transform3D(Basis.from_scale(Vector3(eaves, side * 0.45 / NatureKit.height_of("hut_roof"), eaves)), Vector3(0.0, high, 0.0)),
			Palette.shade(roof.surface_get_material(0) as StandardMaterial3D, tint.lerp(THATCH, 0.75), MapRoof.ROOF_SATURATION, 0.02,
				Palette.DETAIL_THATCH), "Roof")

func build_waymark(across: float, deep: float) -> void:
	var x: float = minf(across * 0.5 - 0.8, 2.0) if deep < Grid.SIZE * 0.5 else 0.0
	var z: float = 0.0 if deep < Grid.SIZE * 0.5 else -deep * 0.5 + 1.2
	var foot := ShapeLibrary.make_cylinder(0.7, 0.55, 0.2, 7)
	add_piece(foot, Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.8)), Vector3(x, 0.05, z)), plain_material(WAYMARK_FOOT), "Plinth")
	var stone := ShapeLibrary.make_cylinder(0.3, 0.16, WAYMARK_HEIGHT, 5, 1)
	add_piece(stone, Transform3D(Basis(Vector3.RIGHT, 0.08) * Basis.from_scale(Vector3(1.0, 1.0, 0.7)), Vector3(x, WAYMARK_HEIGHT * 0.5, z)),
		plain_material(WAYMARK_STONE), "Stone")
	var low := ShapeLibrary.make_cylinder(0.22, 0.12, 0.6, 5)
	add_piece(low, Transform3D(Basis(Vector3.FORWARD, 0.25), Vector3(x + 0.45, 0.3, z + 0.15)), plain_material(WAYMARK_STONE.darkened(0.12)), "Stone")

func build_hut(across: float, deep: float, look: Dictionary) -> void:
	var wall: Mesh = NatureMeshes.mesh("hut_wall")
	var door: Mesh = NatureMeshes.mesh("hut_door")
	if wall == null or door == null:
		build_house(across * 0.7, deep * 0.7, look)
		return
	var side: float = clampf(minf(across, deep) * 0.55, 3.0, 6.0)
	var high: float = clampf(side * 0.72, 2.6, 3.4)
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.45) * HUT_WOOD
	var wood: ShaderMaterial = Palette.shade(wall.surface_get_material(0) as StandardMaterial3D, tint, 0.45)
	for quarter: int in range(4):
		var mesh: Mesh = door if quarter == 1 else wall
		add_piece(mesh, Transform3D(Basis(Vector3.UP, quarter * PI * 0.5) * Basis.from_scale(Vector3(side, high, side)), Vector3.ZERO),
			wood, "Wall")
	var roof: Mesh = NatureMeshes.mesh("hut_roof")
	if roof != null:
		var eaves: float = (side + 0.9) / NatureKit.width_of("hut_roof")
		add_piece(roof, Transform3D(Basis.from_scale(Vector3(eaves, side * 0.8 / NatureKit.height_of("hut_roof"), eaves)), Vector3(0.0, high, 0.0)),
			Palette.shade(roof.surface_get_material(0) as StandardMaterial3D, tint.lerp(THATCH, 0.7), MapRoof.ROOF_SATURATION, 0.02,
				Palette.DETAIL_THATCH), "Roof")

func open_air_outside() -> bool:
	var root: Node = get_parent()
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	var outside: String = outside_room()
	if catalogue == null or not catalogue.room_table.has(outside):
		return false
	return catalogue.layout.terrain_of(outside) in ["MOUNTAINS", "HILLS", "RAPIDS"]

func build_trail(across: float, deep: float, look: Dictionary) -> void:
	var tint: Color = look.get("tint", Palette.COUNTRY)
	var sat: float = float(look.get("saturation", Palette.SATURATION))
	var k: float = clampf(minf(across, deep) / TRAIL_FULL, 0.4, 1.0)
	var gap: float = clampf(minf(across, deep) * 0.12, 1.4, 2.0) * k
	var reach: float = -clampf(deep * 0.25, 0.0, 2.0) * k
	var jaws: Array[Array] = [["outcrop", -1.0, 3.6, 0.35], ["outcrop_b", 1.0, 3.0, -0.4], ["rock_tall", -1.0, 2.2, 0.2], ["outcrop_c", 1.0, 2.0, -0.2]]
	for i: int in range(jaws.size()):
		var entry: Array = jaws[i]
		var mesh: Mesh = NatureMeshes.mesh(str(entry[0]))
		if mesh == null:
			continue
		var tall: float = float(entry[2]) * (0.9 if i % 2 == 0 else 1.0) * k
		var s: float = tall / NatureKit.height_of(str(entry[0]))
		var out: float = float(entry[1]) * (gap * 0.5 + tall * 0.18 + (0.7 * k if i >= 2 else 0.0))
		add_piece(mesh, Transform3D(Basis(Vector3.UP, i * 1.7) * Basis(Vector3.FORWARD, float(entry[3]) * 0.12) * Basis.from_scale(Vector3(s, s, s)),
			Vector3(out, 0.0, reach + ((0.0 if i < 2 else -0.8) + 0.3 * i) * k)),
			Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, tint, sat, 0.0, Palette.DETAIL_ROCK), "Rock")
	var flat: Mesh = NatureMeshes.mesh("rock_small_flat")
	if flat != null:
		for step: int in range(4):
			var w: float = 1.1 * k / NatureKit.width_of("rock_small_flat")
			add_piece(flat, Transform3D(Basis(Vector3.UP, step * 1.3) * Basis.from_scale(Vector3(w, 1.0, w)),
				Vector3(0.15 * (step % 2) - 0.1, 0.02, reach + (1.3 - step * 1.1) * k)),
				Palette.shade(flat.surface_get_material(0) as StandardMaterial3D, tint, sat, 0.0, Palette.DETAIL_ROCK), "Way")
	var cairn: Mesh = NatureMeshes.mesh("rustic_cairn")
	if cairn != null:
		var c: float = 1.5 * k / NatureKit.height_of("rustic_cairn")
		add_piece(cairn, Transform3D(Basis(Vector3.UP, 0.6) * Basis.from_scale(Vector3.ONE * c), Vector3(-gap * 0.5 - 1.1 * k, 0.0, reach + 2.0 * k)),
			Palette.shade(cairn.surface_get_material(0) as StandardMaterial3D, tint, sat, 0.0, Palette.DETAIL_ROCK), "Cairn")
	var stone: Mesh = NatureMeshes.mesh("menhir")
	if stone != null:
		var s: float = PATH_STONE * k / NatureKit.height_of("menhir")
		add_piece(stone, Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 0.08) * Basis.from_scale(Vector3(s * 0.55, s, s * 0.55)),
			Vector3(gap * 0.5 + 1.2 * k, 0.0, reach + 2.2 * k)), Palette.shade(stone.surface_get_material(0) as StandardMaterial3D,
			tint.lerp(Color.WHITE, 0.15), sat, 0.0, Palette.DETAIL_ROCK), "Stone")

const TRAIL_FULL: float = 16.0

const THICKET_TALLEST: float = 4.4
const THICKET_FULL: float = 16.0
const BARK := Color(0.56, 0.47, 0.38)
const EARTH := Color(0.58, 0.48, 0.37)
const RUIN_PLASTER := Color(0.66, 0.63, 0.57)
const THICKET_BRUSH: Array[String] = ["hedge_leaf_wide", "hedge_leaf_b", "hedge_leaf_a", "hedge_leaf_d"]
const THICKET_LOW: Array[String] = ["fern", "hedge_leaf_d", "grass_large", "hedge_leaf_a"]

func build_thicket(across: float, deep: float, look: Dictionary, variant: String, ruin: bool) -> void:
	var tint: Color = look.get("tint", Palette.COUNTRY)
	var sat: float = float(look.get("saturation", Palette.SATURATION))
	var k: float = clampf(minf(across, deep) / THICKET_FULL, 0.4, 1.0)
	var gap: float = clampf(minf(across, deep) * 0.12, 1.4, 2.0) * k
	var front: float = -clampf(deep * 0.25, 0.0, 2.0) * k
	var middle := Vector3(0.0, 0.0, front + 1.4 * k)
	var grain: float = float(posmod(look_seed().hash(), 997))
	var dim: bool = variant in ["willows", "web"]
	var leaf: Color = tint * (Color(0.70, 0.72, 0.68) if dim else Color.WHITE)
	var bark: Color = tint * BARK * (Color(0.72, 0.72, 0.72) if dim else Color.WHITE)
	var hole := ShapeLibrary.make_sphere(0.5, 1.0, 18, 9, true)
	var high: float = (0.75 if variant == "roots" else (1.2 if variant == "fallen_trunk" else 1.6)) * k
	var sunk: float = (0.35 if variant == "roots" else 0.0) * k
	add_piece(hole, Transform3D(Basis.from_scale(Vector3(gap, high * 2.0, 1.1 * k)), Vector3(0.0, -sunk, front + 0.75 * k)),
		OpeningDark.volume(hole, Vector3.BACK, bark), "Opening")
	var low: bool = variant == "roots"
	var reach := Vector2(gap * 0.5 + 1.3 * k, 1.5 * k)
	var opening: float = asin(clampf((gap * 0.5 + 0.45 * k) / reach.x, 0.0, 0.95))
	var count: int = 7 if low or variant == "bower" else 9
	var brush: Array[String] = THICKET_LOW if low else THICKET_BRUSH
	var tallest: float = 0.9 if low else (1.5 if variant in ["thicket", "fallen_trunk"] else 1.2)
	for i: int in range(count):
		var turn: float = -PI * 0.5 + opening + (TAU - 2.0 * opening) * float(i) / float(count - 1)
		var wander: float = 1.0 + 0.16 * sin(grain * 0.37 + i * 2.3)
		var at: Vector3 = middle + Vector3(cos(turn) * reach.x, 0.0, sin(turn) * reach.y) * wander
		var wide: float = (1.2 + 0.5 * absf(sin(grain + i * 1.9))) * k
		if absf(at.x) < gap * 0.5 + wide * 0.6 and at.z < middle.z:
			at.x = signf(at.x if at.x != 0.0 else 1.0) * (gap * 0.5 + wide * 0.6)
		var tall: float = tallest * (0.75 + 0.25 * absf(cos(grain * 0.5 + i * 1.3))) * k
		add_growth(brush[i % brush.size()], at, wide, tall, Basis(Vector3.UP, i * 1.7 + grain), leaf, sat, "Brush")
	match variant:
		"willows":
			var lean: Array[Array] = [["tree_mirk_c", -1.0, 0.45, 0.0, 0.24], ["tree_mirk_d", 1.0, 0.45, 0.1, 0.2],
				["tree_pale_c", -1.0, 1.2, 0.7, 0.16], ["tree_mirk_c", 1.0, 1.15, 0.8, 0.18]]
			for i: int in range(lean.size()):
				var entry: Array = lean[i]
				var side: float = float(entry[1])
				add_growth(str(entry[0]), Vector3(side * (gap * 0.5 + float(entry[2]) * k), 0.0, front + (0.5 + float(entry[3])) * k),
					0.9 * k, (3.9 - 0.3 * i) * k, Basis(Vector3.BACK, side * float(entry[4])) * Basis(Vector3.UP, i * 2.1), leaf, sat, "Tree")
		"web":
			for side: float in [-1.0, 1.0]:
				add_growth("tree_ancient_c" if side < 0.0 else "tree_mirk", Vector3(side * (gap * 0.5 + 0.35 * k), 0.0, front + 0.6 * k),
					1.0 * k, (4.1 if side < 0.0 else 3.8) * k, Basis(Vector3.UP, side * 1.3), leaf, sat, "Tree")
			var silk: ArrayMesh = TerrainDressing.web_mesh()
			var webs: Array[Array] = [[-0.3, 1.5, 0.55, 0.8], [0.32, 1.9, -0.5, 0.7], [0.0, 2.55, 0.15, 1.0]]
			for entry: Array in webs:
				add_piece(silk, Transform3D(Basis(Vector3.BACK, float(entry[2])) * Basis.from_scale(Vector3.ONE * float(entry[3]) * gap * 0.62),
					Vector3(float(entry[0]) * gap, float(entry[1]) * k, front + 0.45 * k)), silk.surface_get_material(0), "Web")
		"bower":
			for side: float in [-1.0, 1.0]:
				add_growth("tree_ancient" if side < 0.0 else "tree_ancient_b", Vector3(side * (gap * 0.5 + 0.7 * k), 0.0, front + 1.0 * k),
					1.4 * k, 3.6 * k, Basis(Vector3.BACK, side * 0.22) * Basis(Vector3.UP, side * 0.9), leaf, sat, "Tree")
			for arch: int in range(3):
				var bend: float = gap * 0.5 + (0.35 - 0.08 * arch) * k
				var centre := Vector3(0.05 * (arch - 1), 0.75 * k, front + (0.3 + 0.55 * arch) * k)
				arch_of_logs(centre, bend, bend * 1.35, 0.26 * k, 5, grain + arch, bark, sat, "Bough")
		"roots":
			add_growth("boulder", middle + Vector3(0.0, -0.25 * k, 0.35 * k), gap + 2.6 * k, 1.5 * k, Basis(Vector3.UP, grain), tint * EARTH, sat,
				"Earth", Palette.DETAIL_ROCK)
			add_growth("tree_ancient", middle + Vector3(0.15 * k, 0.6 * k, 0.9 * k), 1.6 * k, 3.6 * k, Basis(Vector3.UP, grain * 0.3), leaf, sat, "Tree")
			arch_of_logs(Vector3(0.0, -0.15 * k, front + 0.7 * k), gap * 0.55, 0.95 * k, 0.22 * k, 4, grain, bark, sat, "Root")
			for i: int in range(4):
				var side: float = -1.0 if i % 2 == 0 else 1.0
				var row: float = 0.0 if i < 2 else 1.0
				var out: float = gap * 0.5 + (0.5 + 0.45 * row) * k
				add_log(Vector3(side * out, 0.18 * k, front + (0.9 + 0.35 * row) * k), 1.5 * k, 0.2 * k,
					Basis(Vector3.UP, side * (0.5 + 0.3 * row)) * Basis(Vector3.BACK, side * -0.32), bark, sat, "Root")
		_:
			for side: float in [-1.0, 1.0]:
				add_growth("tree_broadleaf_d" if side < 0.0 else "tree_young", middle + Vector3(side * (gap * 0.5 + 1.0 * k), 0.0, 0.6 * k),
					1.6 * k, (3.7 if side < 0.0 else 3.3) * k, Basis(Vector3.UP, grain + side), leaf, sat, "Tree")
			if variant == "fallen_trunk":
				var length: float = gap + 2.8 * k
				add_log(Vector3(0.25 * k, high + 0.3 * k, front + 0.85 * k), length, 0.62 * k, Basis(Vector3.UP, 0.14) * Basis(Vector3.BACK, 0.07),
					bark, sat, "Trunk")
				add_growth("stump", Vector3(-length * 0.5 + 0.1 * k, 0.0, front + 0.6 * k), 1.1 * k, 0.9 * k, Basis(Vector3.UP, grain), bark, sat, "Trunk")
	if ruin:
		var plaster: StandardMaterial3D = plain_material(tint * RUIN_PLASTER)
		var stubs: Array[Array] = [[-0.55, 1.9, 1.5, 0.12], [-0.2, 1.4, 0.7, 0.12], [0.75, 1.3, 1.1, -0.2]]
		for entry: Array in stubs:
			var block := ShapeLibrary.make_box(Vector3(float(entry[2]) * k, float(entry[1]) * k, 0.28 * k))
			add_piece(block, Transform3D(Basis(Vector3.UP, float(entry[3])) * Basis(Vector3.BACK, float(entry[3]) * 0.15),
				middle + Vector3(float(entry[0]) * reach.x, float(entry[1]) * k * 0.5 - 0.1 * k, reach.y * 0.55)), plaster, "Wall")

func add_growth(piece: String, at: Vector3, wide: float, tall: float, turn: Basis, tint: Color, saturation: float, label: String,
		detail: int = -1) -> void:
	if label == "Tree":
		piece = NatureKit.trial_swap(NatureKit.trial_looks(), piece, absi(("%s|%.2f|%.2f" % [piece, at.x, at.z]).hash()))
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if mesh == null:
		var blob := ShapeLibrary.make_sphere(0.5, 1.0)
		add_piece(blob, Transform3D(turn * Basis.from_scale(Vector3(wide, tall, wide)), at + Vector3(0.0, tall * 0.5, 0.0)),
			plain_material(tint * Color(0.5, 0.56, 0.42)), label)
		return
	var box: AABB = mesh.get_aabb()
	var stretch := Vector3.ONE * wide / maxf(maxf(box.size.x, box.size.z), 0.001)
	stretch.y = tall / maxf(box.size.y, 0.001)
	add_kit_mesh(mesh, Transform3D(turn * Basis.from_scale(stretch), at - turn * (Vector3(box.get_center().x, box.position.y, box.get_center().z) * stretch)), tint, saturation,
		label, detail)

func add_log(at: Vector3, length: float, thick: float, turn: Basis, tint: Color, saturation: float, label: String) -> void:
	var piece: String = "log_small" if length > thick * 3.3 else "log"
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if mesh == null:
		var rod := ShapeLibrary.make_cylinder(0.5, 0.5, 1.0, 10)
		add_piece(rod, Transform3D(turn * Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(thick, length, thick)), at),
			plain_material(tint), label)
		return
	var box: AABB = mesh.get_aabb()
	var along: Basis = Basis() if box.size.x >= box.size.z else Basis(Vector3.UP, PI * 0.5)
	var native := Vector3(maxf(box.size.x, box.size.z), box.size.y, minf(box.size.x, box.size.z))
	var stretch := Vector3(length / maxf(native.x, 0.001), thick / maxf(native.y, 0.001), thick / maxf(native.z, 0.001))
	var shape: Basis = turn * Basis.from_scale(stretch) * along
	add_kit_mesh(mesh, Transform3D(shape, at - shape * box.get_center()), tint, saturation, label, -1)

func arch_of_logs(centre: Vector3, wide: float, high: float, thick: float, segments: int, wobble: float, tint: Color, saturation: float,
		label: String) -> void:
	for m: int in range(segments):
		var a: float = PI * float(m) / float(segments)
		var b: float = PI * float(m + 1) / float(segments)
		var from := Vector3(cos(a) * wide, sin(a) * high, 0.0)
		var to := Vector3(cos(b) * wide, sin(b) * high, 0.0)
		var span: Vector3 = to - from
		var tilt: float = atan2(span.y, span.x)
		add_log(centre + (from + to) * 0.5 + Vector3(0.0, 0.0, 0.08 * sin(wobble + m * 2.1)), span.length() * 1.3, thick,
			Basis(Vector3.UP, 0.12 * sin(wobble * 0.7 + m)) * Basis(Vector3.BACK, tilt), tint, saturation, label)

func add_kit_mesh(mesh: Mesh, placement: Transform3D, tint: Color, saturation: float, label: String, detail: int) -> void:
	for surface: int in range(mesh.get_surface_count()):
		add_piece(surface_of(mesh, surface), placement, Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, tint, saturation,
			0.0, detail), label)

static func surface_of(mesh: Mesh, surface: int) -> Mesh:
	if mesh.get_surface_count() == 1:
		return mesh
	var single := ArrayMesh.new()
	GpuReadback.add_held(single, mesh.surface_get_primitive_type(surface), GpuReadback.arrays(mesh, surface))
	return single

func build_path(across: float, deep: float, look: Dictionary) -> void:
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color)
	var post: Mesh = NatureMeshes.mesh("signpost")
	var aside: float = minf(minf(across, deep), Grid.SIZE) * 0.3
	if post != null:
		var s: float = PATH_POST / NatureKit.height_of("signpost")
		add_piece(post, Transform3D(Basis(Vector3.UP, PI * 0.8) * Basis.from_scale(Vector3.ONE * s), Vector3(-aside, 0.0, 0.0)),
			Palette.shade(post.surface_get_material(0) as StandardMaterial3D, tint.lerp(Color.WHITE, 0.3) * HUT_WOOD, 0.35), "Signpost")
	var cairn: Array[Array] = [["rock_small", -0.5, 0.4, 0.9], ["rock_small_a", 0.3, 0.6, 0.8], ["rock_small_c", 0.1, -0.2, 0.7],
		["rock_small", -0.1, 0.1, 1.2]]
	for i: int in range(cairn.size()):
		var entry: Array = cairn[i]
		var mesh: Mesh = NatureMeshes.mesh(str(entry[0]))
		if mesh == null:
			continue
		var s: float = float(entry[3]) / NatureKit.width_of(str(entry[0]))
		add_piece(mesh, Transform3D(Basis(Vector3.UP, i * 2.1) * Basis.from_scale(Vector3.ONE * s),
			Vector3(-aside + float(entry[1]), (0.35 if i == 3 else 0.0), float(entry[2]) + 0.6)),
			Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, tint, float(look.get("saturation", Palette.SATURATION)),
				0.0, Palette.DETAIL_ROCK), "Cairn")
	var stone: Mesh = NatureMeshes.mesh("menhir")
	if stone != null:
		var s: float = PATH_STONE / NatureKit.height_of("menhir")
		add_piece(stone, Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 0.08) * Basis.from_scale(Vector3(s * 0.55, s, s * 0.55)),
			Vector3(aside, 0.0, 0.4)), Palette.shade(stone.surface_get_material(0) as StandardMaterial3D, tint.lerp(Color.WHITE, 0.15),
			float(look.get("saturation", Palette.SATURATION)), 0.0, Palette.DETAIL_ROCK), "Stone")

func build_cairn(across: float, deep: float, look: Dictionary, record: Dictionary) -> void:
	var ground: Dictionary = ground_of(record, look)
	if not bool(ground["land"]):
		build_door(across, deep, look)
		return
	earthen = true
	var stones: Array[Array] = []
	var mouth: Array[Array] = []
	for part: Array in MoundModel.tall_cairn(across, deep):
		var label: String = part[3]
		if label == "Doorway":
			mouth.append(part)
		else:
			stones.append(part)
	for part: Array in MoundModel.drawn_of("cairn|%s|%s" % [across, deep], stones):
		var shape: Mesh = part[0]
		var placed: Transform3D = part[1]
		var material: Material = part[2]
		var piece: MeshInstance3D = add_piece(shape, placed, material, "Mound")
		piece.set_meta("faded_material", MaterialLibrary.faded_model(material, Palette.FADE_OPACITY))
	for part: Array in mouth:
		var shape: Mesh = part[0]
		var placed: Transform3D = part[1]
		var material: Material = part[2]
		add_piece(shape, placed, material, "Doorway")

func build_barrow(across: float, deep: float, look: Dictionary, record: Dictionary = {}) -> void:
	var ground: Dictionary = ground_of(record, look)
	if not bool(ground["land"]):
		build_door(across, deep, look)
		return
	var shape: Dictionary = barrow_shape(across, deep, float(ground["low"]))
	earthen = true
	var radius: float = shape["radius"]
	var sink: float = shape["sink"]
	var door_high: float = shape["door_high"]
	var door_wide: float = shape["door_wide"]
	var face: float = shape["face"]
	var cut: float = shape["cut"]
	var material := RoomAttach.ground_material(null, {"ground_color": ground["tint"], "terrain_type": int(ground["type"]),
		"map_origin": ground["origin"]})
	var mound: MeshInstance3D = add_piece(mound_mesh(shape), Transform3D.IDENTITY, material, "Mound")
	mound.set_meta("faded_material", MaterialLibrary.faded_model(Palette.shade(null, ground["tint"], 1.0, 0.0, Palette.DETAIL_NONE), Palette.FADE_OPACITY))
	var tint: Color = look.get("tint", Palette.COUNTRY)
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	var stone: ShaderMaterial = Palette.shade(null, tint * BARROW_STONE, saturation, 0.0, Palette.DETAIL_ROCK)
	var hollow := ShapeLibrary.make_box(Vector3(door_wide, door_high, 1.4))
	add_piece(hollow, Transform3D(Basis(), Vector3(0.0, door_high * 0.5, face - 0.15 + 0.7)),
		OpeningDark.volume(hollow, Vector3.BACK, tint * BARROW_STONE), "Doorway")
	for end: float in [-1.0, 1.0]:
		var jamb := ShapeLibrary.make_box(Vector3(BARROW_JAMB, door_high + 0.15, 0.9))
		add_piece(jamb, Transform3D(Basis(Vector3.UP, end * 0.04), Vector3(end * (door_wide + BARROW_JAMB) * 0.5, (door_high + 0.15) * 0.5 - 0.05,
			face - 0.05)), stone, "Jamb")
	var lintel := ShapeLibrary.make_box(Vector3(door_wide + BARROW_JAMB * 2.0 + 0.5, 0.6, 1.3))
	add_piece(lintel, Transform3D(Basis(Vector3.FORWARD, 0.03), Vector3(0.0, door_high + 0.4, face + 0.05)), stone, "Capstone")
	var foot: float = -radius * float(shape["foot"])
	var z: float = face
	var k: int = 0
	while z > foot + 0.3:
		var length: float = minf(BARROW_WALL_STONE, z - foot)
		var middle: float = z - length * 0.5
		for end: float in [-1.0, 1.0]:
			var x: float = end * (cut - BARROW_WALL * 0.5)
			var inner: float = mound_height(shape, Vector2(end * cut, z)) + 0.1
			var outer: float = mound_height(shape, Vector2(end * cut, z - length)) + 0.1
			if maxf(inner, outer) < 0.15:
				continue
			var tilt: float = atan2(inner - outer, length)
			var tall: float = (inner + outer) * 0.5 + sink + length * 0.5 * absf(sin(tilt))
			var block := ShapeLibrary.make_box(Vector3(BARROW_WALL, tall, length / cos(tilt) - 0.08))
			var top := Vector3(x, (inner + outer) * 0.5, middle)
			var turn := Basis(Vector3.UP, (float((k * 7 + int(end + 1.0)) % 5) - 2.0) * 0.015) * Basis(Vector3.RIGHT, -tilt)
			add_piece(block, Transform3D(turn, top - turn * Vector3(0.0, tall * 0.5, 0.0)), stone, "Passage")
		z -= length
		k += 1
	var ring: float = radius * float(shape["foot"]) + 0.25
	var count: int = maxi(8, roundi(TAU * ring / BARROW_KERB_STEP))
	var rock: Mesh = NatureMeshes.mesh("rock_small_a")
	for i: int in range(count):
		var angle: float = TAU * (i + 0.5) / count
		var at := Vector3(sin(angle) * ring, 0.0, -cos(angle) * ring)
		if at.z < 0.0 and absf(at.x) < cut + 1.2:
			continue
		var size: float = 1.2 + float((i * 5) % 4) * 0.13
		var turn := Basis(Vector3.UP, -angle + float(i % 3) * 0.3)
		if rock != null:
			var s: float = size / NatureKit.width_of("rock_small_a")
			add_piece(rock, Transform3D(turn * Basis.from_scale(Vector3(s, s * 1.3, s * 0.8)), at + Vector3.DOWN * 0.1),
				Palette.shade(rock.surface_get_material(0) as StandardMaterial3D, tint * BARROW_ROCK, saturation, 0.0, Palette.DETAIL_ROCK), "Kerb")
		else:
			var block := ShapeLibrary.make_box(Vector3(size, size * 0.5, size * 0.6))
			add_piece(block, Transform3D(turn, at + Vector3.UP * size * 0.2), stone, "Kerb")

static func barrow_shape(across: float, deep: float, low: float = 0.0) -> Dictionary:
	var radius: float = minf(across, deep) * MOUND_SHARE
	var foot: float = radius * MOUND_FOOT
	var door_high: float = clampf(radius * 0.2, 1.6, BARROW_DOOR)
	var rise: float = maxf(foot * MOUND_RISE, door_high + 2.0)
	var sink: float = MOUND_SINK + clampf(-low, 0.0, rise * 0.5)
	var door_wide: float = door_high * 0.55
	var shape: Dictionary = {"radius": radius, "foot": MOUND_FOOT, "rise": rise, "sink": sink, "door_high": door_high,
		"door_wide": door_wide, "cut": door_wide * 0.5 + BARROW_JAMB + BARROW_WALL}
	var over: float = (door_high + 1.1 + MOUND_EASE) / (rise + MOUND_EASE)
	shape["face"] = -foot * sqrt(maxf(1.0 - pow(minf(over, 1.0), 1.0 / MOUND_POWER), 0.0))
	return shape

static func mound_height(shape: Dictionary, at: Vector2) -> float:
	var radius: float = shape["radius"]
	var foot: float = radius * float(shape["foot"])
	var r: float = at.length()
	if r <= foot:
		var t: float = r / foot
		return -MOUND_EASE + (float(shape["rise"]) + MOUND_EASE) * pow(1.0 - t * t, MOUND_POWER)
	var u: float = clampf((r - foot) / maxf(radius - foot, 0.01), 0.0, 1.0)
	return -MOUND_EASE - (float(shape["sink"]) - MOUND_EASE) * u * u * (3.0 - 2.0 * u)

static func mound_mesh(shape: Dictionary) -> ArrayMesh:
	var radius: float = shape["radius"]
	var reach: float = radius + 0.2
	var step: float = maxf(radius / 22.0, 0.35)
	var face: float = shape["face"]
	var cut: float = shape["cut"]
	var bottom: float = -float(shape["sink"])
	var xs: Array[float] = []
	var zs: Array[float] = []
	var n: int = ceili(reach * 2.0 / step)
	for i: int in range(n + 1):
		xs.append(-reach + i * reach * 2.0 / n)
		zs.append(-reach + i * reach * 2.0 / n)
	for x: float in [-cut - 0.05, -cut, cut, cut + 0.05]:
		xs.append(x)
	for z: float in [face - 0.05, face]:
		zs.append(z)
	xs.sort()
	zs.sort()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index: Dictionary[Vector2i, int] = {}
	var count: int = 0
	for j: int in range(zs.size()):
		for i: int in range(xs.size()):
			var at := Vector2(xs[i], zs[j])
			var y: float = mound_height(shape, at)
			if at.y < face and absf(at.x) < cut + 0.01:
				y = bottom
			tool.set_uv(Vector2(at.x, at.y))
			tool.add_vertex(Vector3(at.x, y, at.y))
			index[Vector2i(i, j)] = count
			count += 1
	for j: int in range(zs.size() - 1):
		for i: int in range(xs.size() - 1):
			var closest := Vector2(minf(absf(xs[i]), absf(xs[i + 1])) if xs[i] * xs[i + 1] > 0.0 else 0.0,
				minf(absf(zs[j]), absf(zs[j + 1])) if zs[j] * zs[j + 1] > 0.0 else 0.0).length()
			if closest > radius:
				continue
			var a: int = index[Vector2i(i, j)]
			var b: int = index[Vector2i(i + 1, j)]
			var c: int = index[Vector2i(i + 1, j + 1)]
			var d: int = index[Vector2i(i, j + 1)]
			for corner: int in [a, b, c, a, c, d]:
				tool.add_index(corner)
	tool.generate_normals()
	return GpuReadback.made(tool)

func ground_of(record: Dictionary, look: Dictionary) -> Dictionary:
	var found: Dictionary = {"tint": Color(Vocab.ground_colour("FIELD")), "type": 0, "land": true, "origin": Vector2.ZERO, "low": 0.0}
	var root: Node = get_parent()
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	var overlay: MapOverlay = root.get("overlay") as MapOverlay if root != null else null
	var outside: String = outside_room()
	if catalogue == null or overlay == null or not catalogue.room_table.has(outside):
		found["tint"] = (look.get("tint", Palette.COUNTRY) as Color) * Color(0.6, 0.66, 0.5)
		return found
	var terrain: String = FootRead.ground_terrain(catalogue, record, outside)
	found["tint"] = Color(Vocab.ground_colour(terrain)) if FootRead.stated_ground(record) \
		else Color(str(overlay.resolve(catalogue, outside).get("ground_color", Vocab.ground_colour(terrain))))
	found["type"] = int(GroundKinds.TYPES.get(terrain, 0))
	found["land"] = int(found["type"]) in GroundKinds.LAND_TYPES and not BakedRooms.indoor(catalogue, outside)
	var layout: MapLayout = catalogue.layout
	var placed: Transform3D = record.get("placement", Transform3D.IDENTITY)
	found["origin"] = Vector2(placed.origin.x, placed.origin.z)
	if bool(record.get("inside", true)) or not layout.has_land() or StringName(str(record.get("parent", MapLayout.WORLD))) != MapLayout.WORLD:
		return found
	var half: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE) * 0.5
	var low: float = 0.0
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2.ZERO]:
		var at: Vector3 = placed * Vector3(corner.x * (half.x - 1.0), 0.0, corner.y * (half.y - 1.0))
		var cell := Vector3i(roundi(at.x / Grid.SIZE), roundi(-at.z / Grid.SIZE), 0)
		low = minf(low, layout.ground.at_cell(cell) - float(record.get("land", 0.0)))
	found["low"] = low
	return found

func build_stair_head(stairwell: Dictionary, look: Dictionary, place: String = "") -> void:
	var size: Vector2 = stairwell.get("size", Vector2(1.8, 5.0))
	var hole: Rect2 = stairwell.get("hole", Rect2(-size / 2.0, size))
	if str(stairwell.get("way", "down")) == "down" and place in NATURAL_PLACES:
		StoneRing.build(self, hole, look, true)
		return
	var stone: ShaderMaterial = Palette.shade(null, (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.3) * KERB_STONE,
		1.0, 0.0, Palette.DETAIL_ROCK)
	if str(stairwell.get("way", "down")) == "down":
		StoneRing.border(self, hole, stone)
		return
	if bool(stairwell.get(WayMouth.BARE_SKY, false)):
		set_meta(BARE_HEAD, true)
		return
	var back: float = size.y * 0.5
	var landing := ShapeLibrary.make_box(Vector3(size.x + 0.8, 0.3, 1.8))
	add_piece(landing, Transform3D(Basis(), Vector3(0.0, float(stairwell.get(HEAD_TOP, WAY_UP)) - 0.15, back - 0.7)), stone, "Landing")

const HATCH_DOOR: float = 2.2

func build_hatch(stairwell: Dictionary, look: Dictionary) -> void:
	var size: Vector2 = stairwell.get("size", Vector2(1.8, 1.8))
	var hole: Rect2 = stairwell.get("hole", Rect2(-size / 2.0, size))
	var wood: StandardMaterial3D = plain_material((look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.3) * LANDING_WOOD)
	var leaf_wood: StandardMaterial3D = plain_material((look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.3) * LANDING_WOOD * Color(0.8, 0.76, 0.72))
	if str(stairwell.get("way", "down")) == "down":
		var wide: float = clampf(hole.size.x, 1.0, 2.2)
		var deep: float = clampf(hole.size.y, 1.0, 2.2)
		var middle: Vector2 = hole.get_center()
		for edge: Array in [[Vector3(0.0, 0.0, -deep * 0.5), Vector3(wide + 0.3, 0.12, 0.15)], [Vector3(0.0, 0.0, deep * 0.5), Vector3(wide + 0.3, 0.12, 0.15)],
				[Vector3(-wide * 0.5, 0.0, 0.0), Vector3(0.15, 0.12, deep)], [Vector3(wide * 0.5, 0.0, 0.0), Vector3(0.15, 0.12, deep)]]:
			var board := ShapeLibrary.make_box(edge[1])
			add_piece(board, Transform3D(Basis(), Vector3(middle.x, 0.06, middle.y) + (edge[0] as Vector3)), wood, "Hatch")
		var leaf := ShapeLibrary.make_box(Vector3(wide, 0.08, deep))
		var hinge := Vector3(middle.x, 0.1, middle.y + deep * 0.5)
		var open := Basis(Vector3.RIGHT, deg_to_rad(-70.0))
		add_piece(leaf, Transform3D(open, hinge + open * Vector3(0.0, 0.0, -deep * 0.5)), leaf_wood, "HatchLeaf")
		return
	var across: float = clampf(size.x, 1.0, 1.6)
	for x: float in [-across * 0.5, across * 0.5]:
		var post := ShapeLibrary.make_box(Vector3(0.16, HATCH_DOOR, 0.16))
		add_piece(post, Transform3D(Basis(), Vector3(x, HATCH_DOOR * 0.5, 0.0)), wood, "Hatch")
	var lintel := ShapeLibrary.make_box(Vector3(across + 0.3, 0.16, 0.2))
	add_piece(lintel, Transform3D(Basis(), Vector3(0.0, HATCH_DOOR, 0.0)), wood, "Hatch")
	var plank := ShapeLibrary.make_box(Vector3(across - 0.12, HATCH_DOOR - 0.1, 0.06))
	add_piece(plank, Transform3D(Basis(), Vector3(0.0, (HATCH_DOOR - 0.1) * 0.5, 0.0)), leaf_wood, "HatchLeaf")

const NATURAL_PLACES: Array[String] = ["cave", "mine", "barrow"]

func build_shaft_rim(stairwell: Dictionary, look: Dictionary, place: String) -> void:
	var size: Vector2 = stairwell.get("size", Vector2(2.0, 2.0))
	var hole: Rect2 = stairwell.get("hole", Rect2(-size / 2.0, size))
	var way_kind: String = str(stairwell.get("kind", ""))
	var face_stuff: String = WayMouth.face_material(str(stairwell.get("material", "")))
	var natural: bool = (place in NATURAL_PLACES or way_kind in ["climb", "hole"]) and face_stuff != "stone"
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.25)
	if str(stairwell.get("way", "down")) == "down":
		if natural:
			StoneRing.build(self, hole, look, true)
		else:
			StoneRing.border(self, hole, Palette.shade(null, tint * KERB_STONE, 1.0, 0.0, Palette.DETAIL_ROCK))
		return
	var reach: Vector2 = landing_reach(size)
	if WayMouth.rim_tree(way_kind, stairwell):
		if not build_tree_model_rim(stairwell, look):
			build_tree_rim(reach, look)
		return
	var rock: bool = WayMouth.rim_rock(way_kind, stairwell)
	var wooden: bool = not rock or face_stuff == "wood"
	if rock and not wooden:
		var mass := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
		mass.rock_mass(Rect2(-reach / 2.0, reach), LANDING_TOP, face_stuff)
		mass.mass_holds(Rect2(-reach / 2.0, reach), LANDING_TOP, face_stuff)
		var stuff: String = WayMaterial.STONE if face_stuff == "stone" else WayMaterial.ROCK
		add_piece(mass.plain_mesh(), Transform3D(), WayMaterial.plain(look.get("tint", Palette.COUNTRY) as Color, stuff), "RockFace")
		return
	if not rock and bool(stairwell.get(WayMouth.BARE_SKY, false)):
		set_meta(BARE_HEAD, true)
		return
	var material: ShaderMaterial = Palette.shade(null, tint * LANDING_WOOD, 1.0, 0.0, Palette.DETAIL_TIMBER)
	var over: float = 0.0 if rock else float(stairwell.get(HEAD_TOP, WAY_UP)) - WAY_UP
	var landing := ShapeLibrary.make_box(Vector3(reach.x, LANDING_THICK, reach.y))
	add_piece(landing, Transform3D(Basis(), Vector3(0.0, LANDING_TOP + over - LANDING_THICK * 0.5, 0.0)), material, "Landing")
	if rock:
		var face := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
		face.rock_face(Vector3(0.0, 0.0, size.y / 2.0), size.x - 0.2, LANDING_TOP - LANDING_THICK * 0.5, face_stuff)
		var mesh: ArrayMesh = face.timber_mesh() if face.timber_mesh() != null else face.plain_mesh()
		add_piece(mesh, Transform3D(), material, "RockFace")
		return
	for rail: Array in [[Vector3(reach.x, 0.12, 0.12), Vector3(0.0, WAY_UP + 0.75, reach.y * 0.5)],
			[Vector3(0.12, 0.12, reach.y), Vector3(-reach.x * 0.5, WAY_UP + 0.75, 0.0)],
			[Vector3(0.12, 0.12, reach.y), Vector3(reach.x * 0.5, WAY_UP + 0.75, 0.0)]]:
		var bar := ShapeLibrary.make_box(rail[0])
		add_piece(bar, Transform3D(Basis(), (rail[1] as Vector3) + Vector3(0.0, over, 0.0)), material, "Rail")

static func leaf_veil(solid: Material) -> ShaderMaterial:
	var veil := solid.duplicate() as ShaderMaterial
	veil.set_shader_parameter("veil", 1.0 - FADE_OPACITY)
	return veil

func build_tree_model_rim(stairwell: Dictionary, look: Dictionary) -> bool:
	var platform: float = float(stairwell.get(WayMouth.TREE_PLATFORM, 0.0))
	var mesh: Mesh = RoomTrees.model_mesh(WayMouth.tree_model_of(stairwell), platform)
	if mesh == null:
		return false
	var pose := RoomTrees.model_placed(mesh, 0.0, LANDING_TOP, platform, 0.0)
	var tint: Color = look.get("tint", Palette.COUNTRY)
	var saturation := float(look.get("saturation", Palette.SATURATION))
	if mesh.has_meta(Palette.CANOPY_CUTOUT) and mesh is ArrayMesh:
		var parts := RoomTrees.PlatformOak.parts(mesh as ArrayMesh)
		for surface: int in range(parts.size()):
			var solid := RoomTrees.model_material(mesh, surface, tint, saturation)
			var part := add_piece(parts[surface], pose, solid, RoomTrees.MODEL_NODE)
			if surface == RoomTrees.PlatformOak.LEAVES:
				part.set_meta("faded_material", leaf_veil(solid))
	else:
		add_piece(mesh, pose, RoomTrees.model_shade(mesh, 0, tint, saturation), RoomTrees.MODEL_NODE)
	return true

func build_tree_rim(reach: Vector2, look: Dictionary) -> void:
	var tree := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	var deck: float = LANDING_TOP - LANDING_THICK
	tree.trunk(Vector3(TREE_FOOT.x, 0.0, TREE_FOOT.y), deck + TREE_CROWN, TREE_GIRTH, 1.0, TREE_REACH)
	var top := Vector3(TREE_FOOT.x, deck - TREE_FORK, TREE_FOOT.y)
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
		var under := Vector3(corner.x * reach.x * 0.38, deck - 0.12, corner.y * reach.y * 0.38)
		tree.tube(top, under, TREE_BOUGH, TREE_BOUGH * 0.55, "bark", 6)
		var above := Vector3(TREE_FOOT.x, deck + 0.3, TREE_FOOT.y)
		tree.tube(above, above + Vector3(corner.x * reach.x * 0.45, TREE_CROWN * 1.6, -corner.y * reach.y * 0.45), TREE_BOUGH * 0.8, TREE_BOUGH * 0.3, "bark", 5)
	add_piece(tree.timber_mesh(), Transform3D(), WayMaterial.plain(look.get("tint", Palette.COUNTRY) as Color, WayMaterial.TIMBER), "Trunk")
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.25)
	var landing := ShapeLibrary.make_box(Vector3(reach.x, LANDING_THICK, reach.y))
	add_piece(landing, Transform3D(Basis(), Vector3(0.0, LANDING_TOP - LANDING_THICK * 0.5, 0.0)),
		Palette.shade(null, tint * LANDING_WOOD, 1.0, 0.0, Palette.DETAIL_TIMBER), "Landing")

static func landing_reach(size: Vector2) -> Vector2:
	return size + Vector2(LANDING_MARGIN, LANDING_MARGIN)

func add_door(at: Vector3, tint: Color, opening: Dictionary = {}, wide: float = 1.0) -> void:
	var mesh: Mesh = NatureMeshes.mesh("tower_door")
	if mesh == null:
		return
	var stretch: float = DOOR_HEIGHT / NatureKit.height_of("tower_door")
	var scale := Vector3.ONE * stretch
	var bounds: AABB = mesh.get_aabb()
	if not opening.is_empty() and bounds.size.z > 0.0 and bounds.size.y > 0.0:
		scale = Vector3(stretch, float(opening["height"]) / bounds.size.y, float(opening["width"]) * wide / bounds.size.z)
	add_piece(mesh, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(scale), at),
		Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, tint * Color(0.72, 0.6, 0.48), 0.35), "Door")

func kit_material(mesh: Mesh, look: Dictionary) -> ShaderMaterial:
	return Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, look.get("tint", Palette.COUNTRY),
		float(look.get("saturation", Palette.SATURATION)))

static func plain_material(tint: Color) -> StandardMaterial3D:
	return MaterialLibrary.standard(tint, 0.95)

func drop_piece(piece: MeshInstance3D) -> void:
	pieces.erase(piece)

func add_piece(mesh: Mesh, placement: Transform3D, material: Material, label: String) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.name = label
	view.mesh = mesh
	view.transform = placement
	view.material_override = material
	view.set_meta("opaque_material", material)
	view.set_meta("label", label)
	add_child(view)
	pieces.append(view)
	if faded:
		PieceSurfaces.fade(view, PieceSurfaces.IN_WAY, true, look_in_way)
	return view

func add_skin(mesh: Mesh, placement: Transform3D, label: String) -> MeshInstance3D:
	if model_coats.is_empty():
		return null
	var piece: MeshInstance3D = add_piece(mesh, placement, model_coats[0], label)
	piece.set_meta("faded_material", model_coats[1])
	return piece

func refresh_extent() -> void:
	extent = AABB()
	for piece: MeshInstance3D in pieces:
		var box: AABB = piece.transform * piece.mesh.get_aabb()
		extent = box if extent.size == Vector3.ZERO else extent.merge(box)

func set_faded(value: bool) -> void:
	if value == faded:
		return
	faded = value
	if shell_panes != null:
		shell_panes.visible = not value
	show_glows()
	for piece: MeshInstance3D in pieces:
		PieceSurfaces.fade(piece, PieceSurfaces.IN_WAY, value, look_in_way)

func look_in_way(material: Material, piece: GeometryInstance3D) -> Material:
	if piece.has_meta("faded_material"):
		return piece.get_meta("faded_material") as Material
	return MaterialLibrary.faded_model(material, FADE_OPACITY)

func show_glows() -> void:
	for glow: GeometryInstance3D in glows:
		glow.visible = not faded and not unlit

func blocks(from: Vector3, to: Vector3) -> bool:
	return not pieces.is_empty() and SightCone.Model.blocks(pieces, extent, global_transform, from, to)
