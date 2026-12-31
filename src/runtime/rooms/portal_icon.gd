class_name PortalIcon
extends Node3D
const LapSpy_portal_icon = preload("res://tools/lap_spy.gd")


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
	LapSpy_portal_icon.lap("portal_icon:79")
	var path: String = str(record.get("model", ""))
	LapSpy_portal_icon.lap("portal_icon:80")
	return "" if path.is_empty() or path == EntranceModels.BUILT else path

func build(record: Dictionary, look: Dictionary) -> void:
	LapSpy_portal_icon.lap("portal_icon:83")
	model_look = look
	LapSpy_portal_icon.lap("portal_icon:84")
	earthen = false
	LapSpy_portal_icon.lap("portal_icon:85")
	kind = str(record.get("icon", "house"))
	LapSpy_portal_icon.lap("portal_icon:86")
	space = record.get("id", &"")
	LapSpy_portal_icon.lap("portal_icon:87")
	origin = str(record.get("icon_by", ""))
	LapSpy_portal_icon.lap("portal_icon:88")
	name = "Portal_" + kind
	LapSpy_portal_icon.lap("portal_icon:89")
	set_meta("space", str(space))
	LapSpy_portal_icon.lap("portal_icon:90")
	set_meta("origin", origin); set_meta(INSIDE_ROW, bool(record.get(INSIDE_ROW, false)))
	LapSpy_portal_icon.lap("portal_icon:91")
	if CampOutside.stand(self, record):
		LapSpy_portal_icon.lap("portal_icon:92")
		refresh_extent()
		LapSpy_portal_icon.lap("portal_icon:93")
		return
	LapSpy_portal_icon.lap("portal_icon:94")
	var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE)
	LapSpy_portal_icon.lap("portal_icon:95")
	var quarter: bool = posmod(roundi(SpaceSchema.fit_facing(record) / 90.0), 2) == 1
	LapSpy_portal_icon.lap("portal_icon:96")
	var across: float = size.y if quarter else size.x
	LapSpy_portal_icon.lap("portal_icon:97")
	var deep: float = size.x if quarter else size.y
	LapSpy_portal_icon.lap("portal_icon:98")
	var box: Dictionary = record.get("box", {})
	LapSpy_portal_icon.lap("portal_icon:99")
	var levels: int = 1
	LapSpy_portal_icon.lap("portal_icon:100")
	if box.has("low"):
		LapSpy_portal_icon.lap("portal_icon:101")
		levels = (box["high"] as Vector3i).z - (box["low"] as Vector3i).z + 1
	LapSpy_portal_icon.lap("portal_icon:102")
	var stairwell: Dictionary = record.get("stairwell", {})
	LapSpy_portal_icon.lap("portal_icon:103")
	var hand_hole: String = SmialModel.name_of(str(record.get("model", "")))
	LapSpy_portal_icon.lap("portal_icon:104")
	if not hand_hole.is_empty() and smial(record) and build_smial_model(across, deep, hand_hole):
		LapSpy_portal_icon.lap("portal_icon:105")
		earthen = true
		LapSpy_portal_icon.lap("portal_icon:106")
		refresh_extent()
		LapSpy_portal_icon.lap("portal_icon:107")
		return
	LapSpy_portal_icon.lap("portal_icon:108")
	if HouseKitCrown.build_portal(self, str(space)):
		LapSpy_portal_icon.lap("portal_icon:109")
		refresh_extent()
		LapSpy_portal_icon.lap("portal_icon:110")
		attach_inhabited_porch(kind, record)
		LapSpy_portal_icon.lap("portal_icon:111")
		return
	LapSpy_portal_icon.lap("portal_icon:112")
	if kind in ["house", "hut", "cave", "door"] and str(record.get("kind", "")) != "barrow" and not smial(record) \
			and (not hand_hole.is_empty() or (str(record.get("model", "")).is_empty() and home(record))) and build_home(across, deep, hand_hole):
		LapSpy_portal_icon.lap("portal_icon:114")
		refresh_extent()
		LapSpy_portal_icon.lap("portal_icon:115")
		attach_inhabited_porch(kind, record)
		LapSpy_portal_icon.lap("portal_icon:116")
		return
	LapSpy_portal_icon.lap("portal_icon:117")
	var hand_model: String = str(record.get("model", ""))
	LapSpy_portal_icon.lap("portal_icon:118")
	if kind == "cave" and MouthFrame.mouth_model(hand_model):
		LapSpy_portal_icon.lap("portal_icon:119")
		set_meta(CaveMouth.HAND_MOUTH, MouthFrame.mouth_model_id(hand_model))
		LapSpy_portal_icon.lap("portal_icon:120")
		hand_model = ""
	LapSpy_portal_icon.lap("portal_icon:121")
	var grown: float = float(record.get("model_scale", 1.0))
	LapSpy_portal_icon.lap("portal_icon:122")
	if not hand_model.is_empty() and hand_model != EntranceModels.BUILT \
			and build_model(hand_model, across * grown, deep * grown, float(record.get("model_height", INF))):
		LapSpy_portal_icon.lap("portal_icon:124")
		if bool(record.get("model_ruins", false)):
			LapSpy_portal_icon.lap("portal_icon:125")
			for part: Array in TownModel.ruins(across, deep, look, look_seed(), minf(across, deep) * grown):
				LapSpy_portal_icon.lap("portal_icon:126")
				add_piece(part[0], Transform3D.IDENTITY, part[1], str(part[2]))
		LapSpy_portal_icon.lap("portal_icon:127")
		earthen = not hand_hole.is_empty()
		LapSpy_portal_icon.lap("portal_icon:128")
		refresh_extent()
		LapSpy_portal_icon.lap("portal_icon:129")
		attach_inhabited_porch(kind, record)
		LapSpy_portal_icon.lap("portal_icon:130")
		return
	LapSpy_portal_icon.lap("portal_icon:131")
	var entrance: String = "" if record.has("stairwell") or (kind in ["house", "hut"] and (smial(record) or home(record))) else str(record.get(ENTRANCE_PIECE, ""))
	LapSpy_portal_icon.lap("portal_icon:132")
	if not entrance.is_empty() and build_entrance(entrance, record, across, deep, levels):
		LapSpy_portal_icon.lap("portal_icon:133")
		refresh_extent()
		LapSpy_portal_icon.lap("portal_icon:134")
		return
	LapSpy_portal_icon.lap("portal_icon:135")
	match kind:
		"tower":
			LapSpy_portal_icon.lap("portal_icon:137")
			build_tower(across, deep, levels, bool(record.get("dark", false)), bool(record.get("inside", false)))
		"dark_tower":
			LapSpy_portal_icon.lap("portal_icon:139")
			build_dark_tower(across, deep, levels, bool(record.get("inside", false)))
		"gate":
			LapSpy_portal_icon.lap("portal_icon:141")
			build_door(across, deep, look)
		"cave":
			LapSpy_portal_icon.lap("portal_icon:143")
			CaveMouth.build_cave(self, record, across, deep, look, front_aside(record, across))
		"stair":
			LapSpy_portal_icon.lap("portal_icon:145")
			if stairwell.is_empty():
				LapSpy_portal_icon.lap("portal_icon:146")
				build_stair(across, deep, look)
			else:
				LapSpy_portal_icon.lap("portal_icon:148")
				build_stair_head(stairwell, look, str(record.get("kind", "")))
		"shaft":
			LapSpy_portal_icon.lap("portal_icon:150")
			if stairwell.is_empty():
				LapSpy_portal_icon.lap("portal_icon:151")
				build_stair(across, deep, look)
			else:
				LapSpy_portal_icon.lap("portal_icon:153")
				build_shaft_rim(stairwell, look, str(record.get("kind", "")))
		"door":
			LapSpy_portal_icon.lap("portal_icon:155")
			if str(record.get("kind", "")) == "barrow" and str(record.get("name", "")).to_lower().contains("cairn"):
				LapSpy_portal_icon.lap("portal_icon:156")
				build_cairn(across, deep, look, record)
			elif str(record.get("kind", "")) == "barrow":
				LapSpy_portal_icon.lap("portal_icon:158")
				build_barrow(across, deep, look, record)
			else:
				LapSpy_portal_icon.lap("portal_icon:160")
				build_door(across, deep, look)
		"town":
			LapSpy_portal_icon.lap("portal_icon:162")
			for part: Array in TownModel.walled(across, deep, look, look_seed(), town_gates(record), str(record.get("town_gate", "")) == "great"):
				LapSpy_portal_icon.lap("portal_icon:163")
				add_piece(part[0], Transform3D.IDENTITY, part[1], str(part[2]))
		"village":
			LapSpy_portal_icon.lap("portal_icon:165")
			for part: Array in TownModel.village(across, deep, look, look_seed(), in_shire(record)):
				LapSpy_portal_icon.lap("portal_icon:166")
				add_piece(part[0], Transform3D.IDENTITY, part[1], str(part[2]))
		"ship":
			LapSpy_portal_icon.lap("portal_icon:168")
			for part: Array in ShipModel.pieces(record, across, deep):
				LapSpy_portal_icon.lap("portal_icon:169")
				var material: Material = OpeningDark.volume(part[0], Vector3.UP, part[2]) \
					if str(part[3]) == ShipModel.HOLE_LABEL else plain_material(part[2])
				LapSpy_portal_icon.lap("portal_icon:171")
				add_piece(part[0], part[1], material, str(part[3]))
		"hut":
			LapSpy_portal_icon.lap("portal_icon:173")
			if smial(record):
				LapSpy_portal_icon.lap("portal_icon:174")
				build_hole(across, deep, look)
			elif wild(record):
				LapSpy_portal_icon.lap("portal_icon:176")
				build_cabin(across, deep, look)
			else:
				LapSpy_portal_icon.lap("portal_icon:178")
				build_hut(across, deep, look)
		SpaceSchema.LEGEND_DOOR:
			LapSpy_portal_icon.lap("portal_icon:180")
			if not stairwell.is_empty():
				LapSpy_portal_icon.lap("portal_icon:181")
				build_hatch(stairwell, look)
		WAYMARK:
			LapSpy_portal_icon.lap("portal_icon:183")
			build_waymark(across, deep)
		"thicket":
			LapSpy_portal_icon.lap("portal_icon:185")
			if str(record.get("variant", "")) == "lean_to": LeanTo.build(self, across, deep, look)
			else: build_thicket(across, deep, look, str(record.get("variant", "thicket")), bool(record.get("ruin", false)))
		"path":
			LapSpy_portal_icon.lap("portal_icon:188")
			if str(record.get("family", "")) == "path" or str(record.get("origin", "")) == "hand" or open_air_outside():
				LapSpy_portal_icon.lap("portal_icon:189")
				build_trail(across, deep, look)
			else:
				LapSpy_portal_icon.lap("portal_icon:191")
				build_path(across, deep, look)
		_:
			LapSpy_portal_icon.lap("portal_icon:193")
			if smial(record):
				LapSpy_portal_icon.lap("portal_icon:194")
				build_hole(across, deep, look)
			elif kind == "house" and wild(record):
				LapSpy_portal_icon.lap("portal_icon:196")
				build_cabin(across, deep, look)
			else:
				LapSpy_portal_icon.lap("portal_icon:198")
				build_house(across, deep, look)
	LapSpy_portal_icon.lap("portal_icon:199")
	refresh_extent()
	LapSpy_portal_icon.lap("portal_icon:200")
	attach_inhabited_porch(kind, record)

static func front_door(icon: Node3D, box: AABB) -> Array[Vector3]:
	LapSpy_portal_icon.lap("portal_icon:203")
	if icon.has_meta(HouseKitCrown.DOOR_FOOT_META) and icon.has_meta(HouseKitCrown.DOOR_SIDE_META):
		LapSpy_portal_icon.lap("portal_icon:204")
		return [icon.get_meta(HouseKitCrown.DOOR_FOOT_META), RectIndex.side_normal(Grid.SIDES.find(str(icon.get_meta(HouseKitCrown.DOOR_SIDE_META))))]
	LapSpy_portal_icon.lap("portal_icon:205")
	return [Vector3(float(icon.get_meta(DOOR_LEAF_MIDDLE, box.get_center().x)), box.position.y, box.position.z), Vector3.FORWARD]

func attach_inhabited_porch(icon_kind: String, record: Dictionary) -> void:
	LapSpy_portal_icon.lap("portal_icon:208")
	light_home(icon_kind, record)
	LapSpy_portal_icon.lap("portal_icon:209")
	var catalogue: MapCatalogue = catalogue_of()
	LapSpy_portal_icon.lap("portal_icon:210")
	var way: Dictionary = EntranceModels.way_of(catalogue, record, way_in())
	LapSpy_portal_icon.lap("portal_icon:211")
	SecretDark.hang(self, catalogue, str(way.get("room", "")), str(way.get("dir", "")))

func light_home(icon_kind: String, record: Dictionary) -> void:
	LapSpy_portal_icon.lap("portal_icon:214")
	if extent.size == Vector3.ZERO or not icon_kind in ["house", "hut", "tower"]:
		LapSpy_portal_icon.lap("portal_icon:215")
		return
	LapSpy_portal_icon.lap("portal_icon:216")
	if bool(record.get("ruin", false)) or bool(record.get("model_ruins", false)) or bool(record.get("dark", false)):
		LapSpy_portal_icon.lap("portal_icon:217")
		return
	LapSpy_portal_icon.lap("portal_icon:218")
	if str(record.get("kind", "")) == "barrow":
		LapSpy_portal_icon.lap("portal_icon:219")
		return
	LapSpy_portal_icon.lap("portal_icon:220")
	var title: String = str(record.get("name", "")).to_lower()
	LapSpy_portal_icon.lap("portal_icon:221")
	var lower_model: String = str(record.get("model", "")).to_lower()
	LapSpy_portal_icon.lap("portal_icon:222")
	for bad: String in RoomWindows.UNINHABITED_WORDS:
		LapSpy_portal_icon.lap("portal_icon:223")
		if title.contains(bad) or lower_model.contains(bad):
			LapSpy_portal_icon.lap("portal_icon:224")
			return
	LapSpy_portal_icon.lap("portal_icon:225")
	var y: float = clampf(extent.size.y * 0.35, 1.8, 2.8)
	LapSpy_portal_icon.lap("portal_icon:226")
	var door: Array[Vector3] = front_door(self, extent)
	LapSpy_portal_icon.lap("portal_icon:227")
	if not has_meta(HouseKitCrown.NO_LAMP_META):
		LapSpy_portal_icon.lap("portal_icon:228")
		glows.append(PropLights.attach_porch(self, door[0] + Vector3.UP * y + door[1] * 0.35))
	LapSpy_portal_icon.lap("portal_icon:229")
	if not model_path.is_empty():
		LapSpy_portal_icon.lap("portal_icon:230")
		var panes: MultiMeshInstance3D = ModelWindows.attach(self, model_path, model_seat, record)
		LapSpy_portal_icon.lap("portal_icon:231")
		if panes != null:
			LapSpy_portal_icon.lap("portal_icon:232")
			glows.append(panes)
	LapSpy_portal_icon.lap("portal_icon:233")
	show_glows()

func build_model(path: String, across: float, deep: float, tallest: float = INF) -> bool:
	LapSpy_portal_icon.lap("portal_icon:236")
	return place_model(path, across, deep, tallest, 0.0, false, "Model")

func build_entrance(piece: String, record: Dictionary, across: float, deep: float, levels: int) -> bool:
	LapSpy_portal_icon.lap("portal_icon:239")
	var look: String = EntranceModels.look_of_piece(piece)
	LapSpy_portal_icon.lap("portal_icon:240")
	var tower: bool = look in EntranceModels.TOWER_LOOKS
	LapSpy_portal_icon.lap("portal_icon:241")
	var tallest: float = tower_size(across, deep, levels, bool(record.get("inside", false))).y if tower \
		else float(record.get(ENTRANCE_TALL, EntranceModels.tallest_of(piece)))
	LapSpy_portal_icon.lap("portal_icon:243")
	var aside: float = front_aside(record, across)
	LapSpy_portal_icon.lap("portal_icon:244")
	if look == "cave_door":
		LapSpy_portal_icon.lap("portal_icon:245")
		var before: int = pieces.size()
		LapSpy_portal_icon.lap("portal_icon:246")
		build_cave_mouth(across, deep, model_look, aside)
		LapSpy_portal_icon.lap("portal_icon:247")
		if not place_model(NatureKit.path_of(piece), across, deep, CAVE_DOOR_TALL, aside, true, "Entrance"):
			LapSpy_portal_icon.lap("portal_icon:248")
			for each: MeshInstance3D in pieces.slice(before):
				LapSpy_portal_icon.lap("portal_icon:249")
				remove_child(each)
				LapSpy_portal_icon.lap("portal_icon:250")
				each.queue_free()
			LapSpy_portal_icon.lap("portal_icon:251")
			pieces.resize(before)
			LapSpy_portal_icon.lap("portal_icon:252")
			return false
		LapSpy_portal_icon.lap("portal_icon:253")
		for each: MeshInstance3D in pieces:
			LapSpy_portal_icon.lap("portal_icon:254")
			if str(each.name) == "Entrance":
				LapSpy_portal_icon.lap("portal_icon:255")
				each.position += Vector3(0.0, -CAVE_DOOR_SINK, MOUTH_INSET)
		LapSpy_portal_icon.lap("portal_icon:256")
		set_meta(ENTRANCE_META, piece)
		LapSpy_portal_icon.lap("portal_icon:257")
		set_meta("entrance_look", look)
		LapSpy_portal_icon.lap("portal_icon:258")
		return true
	LapSpy_portal_icon.lap("portal_icon:259")
	if not place_model(NatureKit.path_of(piece), across, deep, tallest, aside, true, "Entrance"):
		LapSpy_portal_icon.lap("portal_icon:260")
		return false
	LapSpy_portal_icon.lap("portal_icon:261")
	earthen = DressedMouth.dress(self, record, piece) if look in CaveMouth.DRESSED else bool(NatureKit.entry_of(piece).get("earthen", false))
	LapSpy_portal_icon.lap("portal_icon:262")
	set_meta(ENTRANCE_META, piece)
	LapSpy_portal_icon.lap("portal_icon:263")
	set_meta("entrance_look", look)
	LapSpy_portal_icon.lap("portal_icon:264")
	return true

func place_model(path: String, across: float, deep: float, tallest: float, aside: float, to_front: bool, label: String, shift: Vector2 = Vector2.ZERO, claim: bool = true) -> bool:
	LapSpy_portal_icon.lap("portal_icon:267")
	var scene: PackedScene = KitLoad.scene(path) if ResourceLoader.exists(path) else null
	LapSpy_portal_icon.lap("portal_icon:268")
	if scene == null:
		LapSpy_portal_icon.lap("portal_icon:269")
		push_warning("PortalIcon: the model %s of space %s does not load; its icon is drawn instead" % [path, space])
		LapSpy_portal_icon.lap("portal_icon:270")
		return false
	LapSpy_portal_icon.lap("portal_icon:271")
	var root: Node = scene.instantiate()
	LapSpy_portal_icon.lap("portal_icon:272")
	var found: Array[Array] = []
	LapSpy_portal_icon.lap("portal_icon:273")
	model_meshes(root, Transform3D(Basis(Vector3.UP, PI)), found)
	LapSpy_portal_icon.lap("portal_icon:274")
	root.free()
	LapSpy_portal_icon.lap("portal_icon:275")
	if found.is_empty():
		LapSpy_portal_icon.lap("portal_icon:276")
		push_warning("PortalIcon: the model %s of space %s has no mesh; its icon is drawn instead" % [path, space])
		LapSpy_portal_icon.lap("portal_icon:277")
		return false
	LapSpy_portal_icon.lap("portal_icon:278")
	var bounds := AABB()
	LapSpy_portal_icon.lap("portal_icon:279")
	for each: Array in found:
		LapSpy_portal_icon.lap("portal_icon:280")
		var box: AABB = (each[1] as Transform3D) * (each[0] as Mesh).get_aabb()
		LapSpy_portal_icon.lap("portal_icon:281")
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	LapSpy_portal_icon.lap("portal_icon:282")
	var fit: float = minf(minf(across / maxf(bounds.size.x, 0.001), deep / maxf(bounds.size.z, 0.001)),
		tallest / maxf(bounds.size.y, 0.001))
	LapSpy_portal_icon.lap("portal_icon:284")
	var centre: Vector3 = bounds.get_center()
	LapSpy_portal_icon.lap("portal_icon:285")
	var at := Vector3(-centre.x * fit, -bounds.position.y * fit, -centre.z * fit)
	LapSpy_portal_icon.lap("portal_icon:286")
	if to_front:
		LapSpy_portal_icon.lap("portal_icon:287")
		var room: float = maxf(across - bounds.size.x * fit, 0.0) * 0.5
		LapSpy_portal_icon.lap("portal_icon:288")
		at.x += clampf(aside, -room, room)
		LapSpy_portal_icon.lap("portal_icon:289")
		at.z = -deep * 0.5 - bounds.position.z * fit
	LapSpy_portal_icon.lap("portal_icon:290")
	at += Vector3(shift.x, 0.0, shift.y)
	LapSpy_portal_icon.lap("portal_icon:291")
	var seat := Transform3D(Basis.from_scale(Vector3.ONE * fit), at)
	LapSpy_portal_icon.lap("portal_icon:292")
	RoomTrees.platform_shell(path, scene, found)
	LapSpy_portal_icon.lap("portal_icon:293")
	if claim:
		LapSpy_portal_icon.lap("portal_icon:294")
		model_coats.clear()
	LapSpy_portal_icon.lap("portal_icon:295")
	for each: Array in found:
		LapSpy_portal_icon.lap("portal_icon:296")
		var solid: Material = model_material(each[2])
		LapSpy_portal_icon.lap("portal_icon:297")
		var source: Material = each[2]
		LapSpy_portal_icon.lap("portal_icon:298")
		var cards: bool = (each[0] as Mesh).has_meta(Palette.CANOPY_CUTOUT)
		LapSpy_portal_icon.lap("portal_icon:299")
		if cards:
			LapSpy_portal_icon.lap("portal_icon:300")
			var leaf := Palette.shade(source as StandardMaterial3D, model_look.get("tint", Palette.COUNTRY), float(model_look.get("saturation", Palette.SATURATION)))
			LapSpy_portal_icon.lap("portal_icon:301")
			solid = TreeStand.crown_material(leaf, "", each[0], 0)
		LapSpy_portal_icon.lap("portal_icon:302")
		var faded_coat := leaf_veil(solid) if cards else MaterialLibrary.faded_model(source, FADE_OPACITY)
		LapSpy_portal_icon.lap("portal_icon:303")
		var coats: Array[Material] = [solid, faded_coat]
		LapSpy_portal_icon.lap("portal_icon:304")
		var piece: MeshInstance3D = add_piece(each[0], seat * (each[1] as Transform3D), coats[0], label)
		LapSpy_portal_icon.lap("portal_icon:305")
		piece.set_meta("faded_material", coats[1]); piece.set_meta(HouseDoor.LEAF, each[3])
		LapSpy_portal_icon.lap("portal_icon:306")
		if claim and model_coats.is_empty():
			LapSpy_portal_icon.lap("portal_icon:307")
			model_coats = coats
	LapSpy_portal_icon.lap("portal_icon:308")
	if claim:
		LapSpy_portal_icon.lap("portal_icon:309")
		set_meta("model", path)
		LapSpy_portal_icon.lap("portal_icon:310")
		model_path = path
		LapSpy_portal_icon.lap("portal_icon:311")
		model_seat = seat
		LapSpy_portal_icon.lap("portal_icon:312")
		mark_door_leaf(path, found, seat)
		LapSpy_portal_icon.lap("portal_icon:313")
		for mouth: Vector3 in ChimneySmoke.model_mouths(path, seat * Transform3D(Basis(Vector3.UP, PI))):
			LapSpy_portal_icon.lap("portal_icon:314")
			smoke_at(mouth)
		LapSpy_portal_icon.lap("portal_icon:315")
		add_to_group(WaySeat.MODELS)
		LapSpy_portal_icon.lap("portal_icon:316")
		WaySeat.moved(self)
	LapSpy_portal_icon.lap("portal_icon:317")
	return true

func mark_door_leaf(path: String, found: Array[Array], seat: Transform3D) -> void:
	LapSpy_portal_icon.lap("portal_icon:320")
	var designs: Dictionary = OverlaySchema.plain_designs()
	LapSpy_portal_icon.lap("portal_icon:321")
	var key: String = path.trim_prefix("res://assets/").get_basename()
	LapSpy_portal_icon.lap("portal_icon:322")
	var front: Array = TypedRead.arr(TypedRead.dict(TypedRead.dict(TypedRead.dict(designs, key), "faces"), "front"), "leaves")
	LapSpy_portal_icon.lap("portal_icon:323")
	var box := AABB()
	LapSpy_portal_icon.lap("portal_icon:324")
	for each: Array in found:
		LapSpy_portal_icon.lap("portal_icon:325")
		var leaf: String = each[3]
		LapSpy_portal_icon.lap("portal_icon:326")
		if not leaf.is_empty() and (leaf in front or not designs.has(key)):
			LapSpy_portal_icon.lap("portal_icon:327")
			var part: AABB = (each[1] as Transform3D) * (each[0] as Mesh).get_aabb()
			LapSpy_portal_icon.lap("portal_icon:328")
			box = part if box.size == Vector3.ZERO else box.merge(part)
	LapSpy_portal_icon.lap("portal_icon:329")
	if box.size != Vector3.ZERO:
		LapSpy_portal_icon.lap("portal_icon:330")
		set_meta(DOOR_LEAF_MIDDLE, (seat * box.get_center()).x)

func place_shell(path: String, draft: HouseDraft, label: String) -> bool:
	LapSpy_portal_icon.lap("portal_icon:333")
	var plan: Dictionary = JsonFile.fixed(path)
	LapSpy_portal_icon.lap("portal_icon:334")
	if plan.is_empty():
		LapSpy_portal_icon.lap("portal_icon:335")
		push_warning("PortalIcon: the plan %s of space %s does not read; its rooms stand open" % [path, space])
		LapSpy_portal_icon.lap("portal_icon:336")
		return false
	LapSpy_portal_icon.lap("portal_icon:337")
	var house: HouseDraft = draft if draft != null and draft.ready() else HouseDraft.ready_for(null, str(space), HouseKitCrown.plan_walls(plan), false)
	LapSpy_portal_icon.lap("portal_icon:338")
	var turn := Transform3D(Basis(Vector3.UP, PI))
	LapSpy_portal_icon.lap("portal_icon:339")
	for part: Array in HouseKitCrown.plan_parts(plan, house.pour):
		LapSpy_portal_icon.lap("portal_icon:340")
		var mesh: Mesh = part[0]
		LapSpy_portal_icon.lap("portal_icon:341")
		var pose: Transform3D = part[1]
		LapSpy_portal_icon.lap("portal_icon:342")
		var material: Material = part[2]
		LapSpy_portal_icon.lap("portal_icon:343")
		var piece := add_piece(mesh, turn * pose, material, label)
		LapSpy_portal_icon.lap("portal_icon:344")
		DrawReach.cast(piece)
		LapSpy_portal_icon.lap("portal_icon:345")
		PieceSurfaces.dress(piece, {&"house_shade": HouseKitCrown.shade_of(str(space))})
	LapSpy_portal_icon.lap("portal_icon:346")
	if not house.panes.poses.is_empty():
		LapSpy_portal_icon.lap("portal_icon:347")
		shell_panes = house.panes.node()
		LapSpy_portal_icon.lap("portal_icon:348")
		shell_panes.transform = turn
		LapSpy_portal_icon.lap("portal_icon:349")
		add_child(shell_panes)
	LapSpy_portal_icon.lap("portal_icon:350")
	glows.append_array(ChimneySmoke.of_plan(self, plan, turn, ChimneySmoke.hearth_of(catalogue_of(), TypedRead.arr(plan, "rooms")), look_seed()))
	LapSpy_portal_icon.lap("portal_icon:351")
	set_meta(HouseKitCrown.DOOR_FOOT_META, turn * HouseKitCrown.plan_foot(plan))
	LapSpy_portal_icon.lap("portal_icon:352")
	set_meta(HouseKitCrown.DOOR_SIDE_META, "north")
	LapSpy_portal_icon.lap("portal_icon:353")
	set_meta("model", path)
	LapSpy_portal_icon.lap("portal_icon:354")
	return true

var model_look: Dictionary = {}
const MODEL_OWN_COLOUR: float = 0.5

func model_material(material: Material) -> Material:
	LapSpy_portal_icon.lap("portal_icon:360")
	var source := material as StandardMaterial3D
	LapSpy_portal_icon.lap("portal_icon:361")
	if source == null or model_look.is_empty():
		LapSpy_portal_icon.lap("portal_icon:362")
		return material
	LapSpy_portal_icon.lap("portal_icon:363")
	if PlantColours.natural(source):
		LapSpy_portal_icon.lap("portal_icon:364")
		return Palette.shade(source, model_look.get("tint", Palette.COUNTRY), float(model_look.get("saturation", Palette.SATURATION)))
	LapSpy_portal_icon.lap("portal_icon:365")
	var tint: Color = (model_look.get("tint", Color.WHITE) as Color).lerp(Color.WHITE, MODEL_OWN_COLOUR)
	LapSpy_portal_icon.lap("portal_icon:366")
	var saturation: float = lerpf(float(model_look.get("saturation", Palette.SATURATION)), 1.0, MODEL_OWN_COLOUR)
	LapSpy_portal_icon.lap("portal_icon:367")
	return Palette.shade(source, tint, saturation)

func look_seed() -> String:
	LapSpy_portal_icon.lap("portal_icon:370")
	var catalogue: MapCatalogue = catalogue_of()
	LapSpy_portal_icon.lap("portal_icon:371")
	return SpaceSchema.seed_of(catalogue.layout if catalogue != null else null, str(space))

func catalogue_of() -> MapCatalogue:
	LapSpy_portal_icon.lap("portal_icon:374")
	var root: Node = get_parent()
	LapSpy_portal_icon.lap("portal_icon:375")
	return root.get("catalogue") as MapCatalogue if root != null else null

func overlay_of() -> MapOverlay:
	LapSpy_portal_icon.lap("portal_icon:378")
	var root: Node = get_parent()
	LapSpy_portal_icon.lap("portal_icon:379")
	return root.get("overlay") as MapOverlay if root != null else null

func way_in() -> Dictionary:
	LapSpy_portal_icon.lap("portal_icon:382")
	var root: Node = get_parent()
	LapSpy_portal_icon.lap("portal_icon:383")
	var way: Variant = root.get("entry") if root != null else null
	LapSpy_portal_icon.lap("portal_icon:384")
	return way if way is Dictionary else {}

func outside_room() -> String:
	LapSpy_portal_icon.lap("portal_icon:387")
	return str(way_in().get("room", ""))

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_portal_icon.lap("portal_icon:390")
	var drawn: Array[Dictionary] = []
	LapSpy_portal_icon.lap("portal_icon:391")
	for piece: String in NatureKit.PIECES.keys() + ImportedPieces.rows().keys():
		LapSpy_portal_icon.lap("portal_icon:392")
		var path: String = NatureKit.path_of(str(piece))
		LapSpy_portal_icon.lap("portal_icon:393")
		if not NatureKit.entry_of(str(piece)).has("entrance") or path.is_empty() or not ResourceLoader.exists(path):
			LapSpy_portal_icon.lap("portal_icon:394")
			continue
		LapSpy_portal_icon.lap("portal_icon:395")
		var root: Node = KitLoad.scene(path).instantiate()
		LapSpy_portal_icon.lap("portal_icon:396")
		var found: Array[Array] = []
		LapSpy_portal_icon.lap("portal_icon:397")
		model_meshes(root, Transform3D.IDENTITY, found)
		LapSpy_portal_icon.lap("portal_icon:398")
		root.free()
		LapSpy_portal_icon.lap("portal_icon:399")
		for each: Array in found:
			LapSpy_portal_icon.lap("portal_icon:400")
			var view := MeshInstance3D.new()
			LapSpy_portal_icon.lap("portal_icon:401")
			view.mesh = each[0]
			LapSpy_portal_icon.lap("portal_icon:402")
			view.material_override = MaterialLibrary.faded_model(each[2], FADE_OPACITY)
			LapSpy_portal_icon.lap("portal_icon:403")
			drawn.append({"piece": view})
	LapSpy_portal_icon.lap("portal_icon:404")
	drawn.append({"material": MaterialLibrary.front_depth(BaseMaterial3D.CULL_BACK, SeeThroughOrder.MODEL_DEPTH), "on": Palette.fade_sources()})
	LapSpy_portal_icon.lap("portal_icon:405")
	return drawn

static func model_meshes(node: Node, frame: Transform3D, found: Array[Array]) -> void:
	LapSpy_portal_icon.lap("portal_icon:408")
	var here: Transform3D = frame * (node as Node3D).transform if node is Node3D else frame
	LapSpy_portal_icon.lap("portal_icon:409")
	var view := node as MeshInstance3D
	LapSpy_portal_icon.lap("portal_icon:410")
	if view != null and view.mesh != null:
		LapSpy_portal_icon.lap("portal_icon:411")
		var mesh: Mesh = view.mesh
		LapSpy_portal_icon.lap("portal_icon:412")
		var parts: Array[Mesh] = GpuReadback.singles(mesh)
		LapSpy_portal_icon.lap("portal_icon:413")
		for surface: int in range(mesh.get_surface_count()):
			LapSpy_portal_icon.lap("portal_icon:414")
			var material: Material = view.material_override
			LapSpy_portal_icon.lap("portal_icon:415")
			if material == null:
				LapSpy_portal_icon.lap("portal_icon:416")
				material = view.get_surface_override_material(surface)
			LapSpy_portal_icon.lap("portal_icon:417")
			if material == null:
				LapSpy_portal_icon.lap("portal_icon:418")
				material = mesh.surface_get_material(surface)
			LapSpy_portal_icon.lap("portal_icon:419")
			if material == null:
				LapSpy_portal_icon.lap("portal_icon:420")
				material = plain_material(TOWER_TINT)
			LapSpy_portal_icon.lap("portal_icon:421")
			found.append([parts[surface], here, material, str(node.name if str(node.name).begins_with(GemLeaves.NODE_PREFIX) else node.get_parent().name) if GemLeaves.is_leaf(node) else ""])
	LapSpy_portal_icon.lap("portal_icon:422")
	for child: Node in node.get_children():
		LapSpy_portal_icon.lap("portal_icon:423")
		model_meshes(child, here, found)

func town_gates(record: Dictionary) -> Array[int]:
	LapSpy_portal_icon.lap("portal_icon:426")
	var gates: Array[int] = [1]
	LapSpy_portal_icon.lap("portal_icon:427")
	var root: Node = get_parent()
	LapSpy_portal_icon.lap("portal_icon:428")
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	LapSpy_portal_icon.lap("portal_icon:429")
	if catalogue == null:
		LapSpy_portal_icon.lap("portal_icon:430")
		return gates
	LapSpy_portal_icon.lap("portal_icon:431")
	var outside: Dictionary[String, bool] = {}
	LapSpy_portal_icon.lap("portal_icon:432")
	for crossing: Array in SpaceRead.crossings_of(catalogue.layout, record.get("id", &"")):
		LapSpy_portal_icon.lap("portal_icon:433")
		outside[str(crossing[2]) if catalogue.layout.frame_of(str(crossing[0])) == record.get("id", &"") else str(crossing[0])] = true
	LapSpy_portal_icon.lap("portal_icon:434")
	if outside.size() > 1:
		LapSpy_portal_icon.lap("portal_icon:435")
		gates.append(3)
	LapSpy_portal_icon.lap("portal_icon:436")
	if outside.size() > 3:
		LapSpy_portal_icon.lap("portal_icon:437")
		gates.append_array([0, 2])
	LapSpy_portal_icon.lap("portal_icon:438")
	return gates

func in_shire(record: Dictionary) -> bool:
	LapSpy_portal_icon.lap("portal_icon:441")
	var root: Node = get_parent()
	LapSpy_portal_icon.lap("portal_icon:442")
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	LapSpy_portal_icon.lap("portal_icon:443")
	var overlay: MapOverlay = root.get("overlay") as MapOverlay if root != null else null
	LapSpy_portal_icon.lap("portal_icon:444")
	var outside: String = outside_room()
	LapSpy_portal_icon.lap("portal_icon:445")
	if catalogue == null or overlay == null or not catalogue.room_table.has(outside):
		LapSpy_portal_icon.lap("portal_icon:446")
		return false
	LapSpy_portal_icon.lap("portal_icon:447")
	return BakedRooms.flag(catalogue, outside, "shire")

func smial(record: Dictionary) -> bool:
	LapSpy_portal_icon.lap("portal_icon:450")
	var root: Node = get_parent()
	LapSpy_portal_icon.lap("portal_icon:451")
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	LapSpy_portal_icon.lap("portal_icon:452")
	if catalogue == null:
		LapSpy_portal_icon.lap("portal_icon:453")
		return false
	LapSpy_portal_icon.lap("portal_icon:454")
	if record.has("smial_rooms"):
		LapSpy_portal_icon.lap("portal_icon:455")
		return (record["smial_rooms"] as Array).any(func(room: Variant) -> bool: return BakedRooms.flag(catalogue, str(room), "smial"))
	LapSpy_portal_icon.lap("portal_icon:456")
	return SettleRead.smial(catalogue.layout, StringName(str(record.get("id", ""))))

func home(record: Dictionary) -> bool:
	LapSpy_portal_icon.lap("portal_icon:459")
	var root: Node = get_parent()
	LapSpy_portal_icon.lap("portal_icon:460")
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	LapSpy_portal_icon.lap("portal_icon:461")
	if catalogue == null:
		LapSpy_portal_icon.lap("portal_icon:462")
		return false
	LapSpy_portal_icon.lap("portal_icon:463")
	if record.has("smial_rooms"):
		LapSpy_portal_icon.lap("portal_icon:464")
		return (record["smial_rooms"] as Array).any(func(room: Variant) -> bool: return BakedRooms.flag(catalogue, str(room), "home"))
	LapSpy_portal_icon.lap("portal_icon:465")
	return SettleRead.home(catalogue.layout, StringName(str(record.get("id", ""))))

func build_home(across: float, deep: float, hand: String = "") -> bool:
	LapSpy_portal_icon.lap("portal_icon:468")
	var placed: Dictionary = SmialModel.cosy(look_seed(), Rect2(-across * 0.5, -deep * 0.5, across, deep), hand)
	LapSpy_portal_icon.lap("portal_icon:469")
	if placed.is_empty() or not add_smial_parts(placed):
		LapSpy_portal_icon.lap("portal_icon:470")
		return false
	LapSpy_portal_icon.lap("portal_icon:471")
	set_meta("smial_home", true)
	LapSpy_portal_icon.lap("portal_icon:472")
	return true

func add_smial_parts(placed: Dictionary) -> bool:
	LapSpy_portal_icon.lap("portal_icon:475")
	var parts: Array[Array] = SmialModel.parts(str(placed["name"]))
	LapSpy_portal_icon.lap("portal_icon:476")
	if parts.is_empty():
		LapSpy_portal_icon.lap("portal_icon:477")
		return false
	LapSpy_portal_icon.lap("portal_icon:478")
	for each: Array in parts:
		LapSpy_portal_icon.lap("portal_icon:479")
		var piece: MeshInstance3D = add_piece(each[0], (placed["transform"] as Transform3D) * (each[1] as Transform3D), each[2], "Model")
		LapSpy_portal_icon.lap("portal_icon:480")
		piece.set_meta("faded_material", MaterialLibrary.faded_model(each[2], FADE_OPACITY))
		LapSpy_portal_icon.lap("portal_icon:481")
		if each.size() > 3 and not str(each[3]).is_empty():
			LapSpy_portal_icon.lap("portal_icon:482")
			piece.set_meta(HouseDoor.LEAF, str(each[3]))
	LapSpy_portal_icon.lap("portal_icon:483")
	var seat: Transform3D = placed["transform"]
	LapSpy_portal_icon.lap("portal_icon:484")
	for mouth: Vector3 in ChimneySmoke.model_mouths(TypedRead.text(placed, "path"), seat):
		LapSpy_portal_icon.lap("portal_icon:485")
		smoke_at(mouth)
	LapSpy_portal_icon.lap("portal_icon:486")
	set_meta("smial_model", str(placed["name"]))
	LapSpy_portal_icon.lap("portal_icon:487")
	set_meta("smial_door", placed["door"])
	LapSpy_portal_icon.lap("portal_icon:488")
	set_meta("smial_size", placed["size"])
	LapSpy_portal_icon.lap("portal_icon:489")
	return true

func build_hole(across: float, deep: float, look: Dictionary) -> void:
	LapSpy_portal_icon.lap("portal_icon:492")
	if not build_smial_model(across, deep):
		LapSpy_portal_icon.lap("portal_icon:493")
		build_smial(across, deep, look)

func build_smial_model(across: float, deep: float, hand: String = "") -> bool:
	LapSpy_portal_icon.lap("portal_icon:496")
	var ground: Rect2 = smial_ground(across, deep)
	LapSpy_portal_icon.lap("portal_icon:497")
	var placed: Dictionary = SmialModel.fit(hand, ground, true) if not hand.is_empty() else SmialModel.choose(look_seed(), ground)
	LapSpy_portal_icon.lap("portal_icon:498")
	return not placed.is_empty() and add_smial_parts(placed)

static func smial_ground(across: float, deep: float) -> Rect2:
	LapSpy_portal_icon.lap("portal_icon:501")
	var bank: float = clampf(minf(across, deep) * 0.16, 1.0, 3.2)
	LapSpy_portal_icon.lap("portal_icon:502")
	var width: float = maxf(across - 2.0 * (Smial.WALL_OUT + bank), 5.0)
	LapSpy_portal_icon.lap("portal_icon:503")
	var depth: float = maxf(deep - (Smial.WALL_OUT + bank) - Smial.FACE_OUT, 5.0)
	LapSpy_portal_icon.lap("portal_icon:504")
	var reach: float = width * 0.5 + Smial.WALL_OUT + bank
	LapSpy_portal_icon.lap("portal_icon:505")
	return Rect2(-reach, -deep * 0.5, 2.0 * reach, Smial.FACE_OUT + depth + Smial.WALL_OUT + bank)

func build_smial(across: float, deep: float, look: Dictionary) -> void:
	LapSpy_portal_icon.lap("portal_icon:508")
	var bank: float = clampf(minf(across, deep) * 0.16, 1.0, 3.2)
	LapSpy_portal_icon.lap("portal_icon:509")
	var width: float = maxf(across - 2.0 * (Smial.WALL_OUT + bank), 5.0)
	LapSpy_portal_icon.lap("portal_icon:510")
	var depth: float = maxf(deep - (Smial.WALL_OUT + bank) - Smial.FACE_OUT, 5.0)
	LapSpy_portal_icon.lap("portal_icon:511")
	var rect := Rect2(-width * 0.5, -deep * 0.5 + Smial.FACE_OUT, width, depth)
	LapSpy_portal_icon.lap("portal_icon:512")
	var spec: Dictionary = {"rect": rect, "sides": ["bank", "front", "bank", "bank"], "banks": [bank, 0.0, bank, bank]}
	LapSpy_portal_icon.lap("portal_icon:513")
	var door_at := Vector3(0.0, 0.0, rect.position.y - Smial.FACE_OUT)
	LapSpy_portal_icon.lap("portal_icon:514")
	for part: Array in Smial.build([spec], door_at, Vector3.FORWARD, look, look_seed()):
		LapSpy_portal_icon.lap("portal_icon:515")
		var piece: MeshInstance3D = add_piece(part[0], Transform3D.IDENTITY, part[1], str(part[2]))
		LapSpy_portal_icon.lap("portal_icon:516")
		if str(part[2]) == "Turf":
			LapSpy_portal_icon.lap("portal_icon:517")
			piece.set_meta("faded_material", MaterialLibrary.faded_model(Palette.shade(null, look.get("turf", Smial.TURF), 1.0, 0.0, Palette.DETAIL_NONE), Palette.FADE_OPACITY))

	LapSpy_portal_icon.lap("portal_icon:519")
	smoke_at(Smial.chimney_top([spec], look_seed(), 0.0))

func hearth() -> ChimneySmoke.Hearth:
	LapSpy_portal_icon.lap("portal_icon:522")
	var known := catalogue_of()
	LapSpy_portal_icon.lap("portal_icon:523")
	return ChimneySmoke.hearth_of(known, SpaceRead.members_of(known.layout, space) if known != null and known.layout != null else [])

func smoke_at(at: Vector3) -> void:
	LapSpy_portal_icon.lap("portal_icon:526")
	var lived := hearth()
	LapSpy_portal_icon.lap("portal_icon:527")
	if at != Vector3.INF and lived != ChimneySmoke.Hearth.COLD:
		LapSpy_portal_icon.lap("portal_icon:528")
		glows.append(ChimneySmoke.rise(self, at, lived, look_seed()))

static func front_aside(record: Dictionary, across: float) -> float:
	LapSpy_portal_icon.lap("portal_icon:531")
	var placement: Transform3D = record.get("placement", Transform3D.IDENTITY)
	LapSpy_portal_icon.lap("portal_icon:532")
	var to_room: Vector2 = (record.get("front_fit", {}) as Dictionary).get("toward", Vector2.ZERO)
	LapSpy_portal_icon.lap("portal_icon:533")
	var toward: Vector3 = placement.basis.orthonormalized().inverse() * Vector3(to_room.x, 0.0, -to_room.y)
	LapSpy_portal_icon.lap("portal_icon:534")
	var reach: float = maxf(across * 0.5 - MOUTH_WIDTH.y, 0.0)
	LapSpy_portal_icon.lap("portal_icon:535")
	return clampf(toward.x, -reach, reach)

static func tower_size(across: float, deep: float, levels: int, inside: bool) -> Vector2:
	LapSpy_portal_icon.lap("portal_icon:538")
	var width: float = minf(minf(across, deep) * TOWER_SHARE, TOWER_WIDEST)
	LapSpy_portal_icon.lap("portal_icon:539")
	var height: float = clampf(levels * TOWER_STOREY, TOWER_LOWEST, TOWER_TALLEST)
	LapSpy_portal_icon.lap("portal_icon:540")
	if inside:
		LapSpy_portal_icon.lap("portal_icon:541")
		return Vector2(width, height)
	LapSpy_portal_icon.lap("portal_icon:542")
	var tall: float = maxf(levels * Grid.LEVEL_HEIGHT, TOWER_LOWEST)
	LapSpy_portal_icon.lap("portal_icon:543")
	var wide: float = maxf(width, minf(minf(across, deep) * TOWER_SHARE, tall / TOWER_SLENDER))
	LapSpy_portal_icon.lap("portal_icon:544")
	return Vector2(wide, maxf(minf(tall, wide * 3.0), height))

func build_tower(across: float, deep: float, levels: int, dark: bool, inside: bool = true) -> void:
	LapSpy_portal_icon.lap("portal_icon:547")
	var sized: Vector2 = tower_size(across, deep, levels, inside)
	LapSpy_portal_icon.lap("portal_icon:548")
	var width: float = sized.x
	LapSpy_portal_icon.lap("portal_icon:549")
	var height: float = sized.y
	LapSpy_portal_icon.lap("portal_icon:550")
	var tint: Color = TOWER_DARK if dark else TOWER_TINT
	LapSpy_portal_icon.lap("portal_icon:551")
	var shaft: Mesh = NatureMeshes.mesh("tower_round")
	LapSpy_portal_icon.lap("portal_icon:552")
	if shaft == null:
		LapSpy_portal_icon.lap("portal_icon:553")
		var plain := ShapeLibrary.make_cylinder(width * 0.5, width * 0.5, height)
		LapSpy_portal_icon.lap("portal_icon:554")
		add_piece(plain, Transform3D(Basis(), Vector3(0.0, height * 0.5, 0.0)), plain_material(tint), "Shaft")
		LapSpy_portal_icon.lap("portal_icon:555")
		return
	LapSpy_portal_icon.lap("portal_icon:556")
	var native: float = NatureKit.height_of("tower_round")
	LapSpy_portal_icon.lap("portal_icon:557")
	var count: int = maxi(1, roundi(height / (width * native)))
	LapSpy_portal_icon.lap("portal_icon:558")
	var rise: float = height / (count * native)
	LapSpy_portal_icon.lap("portal_icon:559")
	var material: ShaderMaterial = Palette.shade(shaft.surface_get_material(0) as StandardMaterial3D, tint, TOWER_SATURATION)
	LapSpy_portal_icon.lap("portal_icon:560")
	for storey: int in range(count):
		LapSpy_portal_icon.lap("portal_icon:561")
		add_piece(shaft, Transform3D(Basis.from_scale(Vector3(width, rise, width)), Vector3(0.0, storey * native * rise, 0.0)),
			material, "Shaft")
	LapSpy_portal_icon.lap("portal_icon:563")
	var top: Mesh = NatureMeshes.mesh("tower_battlements")
	LapSpy_portal_icon.lap("portal_icon:564")
	if top != null:
		LapSpy_portal_icon.lap("portal_icon:565")
		add_piece(top, Transform3D(Basis.from_scale(Vector3(width, width, width)), Vector3(0.0, height, 0.0)),
			Palette.shade(top.surface_get_material(0) as StandardMaterial3D, tint, TOWER_SATURATION), "Battlements")
	LapSpy_portal_icon.lap("portal_icon:567")
	add_door(Vector3(0.0, 0.0, -width * 0.5 - 0.02), tint)

func build_house(across: float, deep: float, look: Dictionary) -> void:
	LapSpy_portal_icon.lap("portal_icon:570")
	var width: float = across * 0.8
	LapSpy_portal_icon.lap("portal_icon:571")
	var depth: float = deep * 0.8
	LapSpy_portal_icon.lap("portal_icon:572")
	var walls := ShapeLibrary.make_box(Vector3(width, WallPieces.HEIGHT, depth))
	LapSpy_portal_icon.lap("portal_icon:573")
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.35)
	LapSpy_portal_icon.lap("portal_icon:574")
	add_piece(walls, Transform3D(Basis(), Vector3(0.0, WallPieces.HEIGHT * 0.5, 0.0)),
		Palette.shade(null, tint * Color(0.86, 0.80, 0.70), 1.0, 0.0, Palette.DETAIL_ROCK), "Walls")
	LapSpy_portal_icon.lap("portal_icon:576")
	var roof: Mesh = NatureMeshes.mesh("roof_gable")
	LapSpy_portal_icon.lap("portal_icon:577")
	if roof != null:
		LapSpy_portal_icon.lap("portal_icon:578")
		var stretch := Vector3((width + 1.6) / NatureKit.width_of("roof_gable"), 3.2 / NatureKit.height_of("roof_gable"),
			(depth + 1.6) / NatureKit.depth_of("roof_gable"))
		LapSpy_portal_icon.lap("portal_icon:580")
		add_piece(roof, Transform3D(Basis.from_scale(stretch), Vector3(0.0, WallPieces.HEIGHT, 0.0)),
			Palette.shade(roof.surface_get_material(0) as StandardMaterial3D, tint * MapRoof.ROOF_TINT, MapRoof.ROOF_SATURATION,
				0.02, Palette.DETAIL_THATCH), "Roof")
	LapSpy_portal_icon.lap("portal_icon:583")
	add_door(Vector3(0.0, 0.0, -depth * 0.5 - 0.02), tint)

func build_door(across: float, deep: float, look: Dictionary) -> void:
	LapSpy_portal_icon.lap("portal_icon:586")
	var front: float = 0.0
	LapSpy_portal_icon.lap("portal_icon:587")
	for segment: Dictionary in CaveKit.segments(true, "gate"):
		LapSpy_portal_icon.lap("portal_icon:588")
		var shape: Mesh = CaveKit.mesh(str(segment["piece"]), "worked")
		LapSpy_portal_icon.lap("portal_icon:589")
		if shape != null:
			LapSpy_portal_icon.lap("portal_icon:590")
			front = maxf(front, -shape.get_aabb().position.z)
	LapSpy_portal_icon.lap("portal_icon:591")
	var z: float = -deep * 0.5 + front
	LapSpy_portal_icon.lap("portal_icon:592")
	for segment: Dictionary in CaveKit.segments(true, "gate"):
		LapSpy_portal_icon.lap("portal_icon:593")
		var piece: String = str(segment["piece"])
		LapSpy_portal_icon.lap("portal_icon:594")
		var mesh: Mesh = CaveKit.mesh(piece, "worked")
		LapSpy_portal_icon.lap("portal_icon:595")
		if mesh == null:
			LapSpy_portal_icon.lap("portal_icon:596")
			continue
		LapSpy_portal_icon.lap("portal_icon:597")
		var stretch: float = across / Grid.SIZE
		LapSpy_portal_icon.lap("portal_icon:598")
		var at := Vector3(float(segment["offset"]) * stretch, 0.0, z)
		LapSpy_portal_icon.lap("portal_icon:599")
		var material: ShaderMaterial = kit_material(mesh, look)
		LapSpy_portal_icon.lap("portal_icon:600")
		if bool(segment.get("single", false)):
			LapSpy_portal_icon.lap("portal_icon:601")
			add_piece(mesh, Transform3D(Basis.from_scale(Vector3(stretch, 1.0, 1.0)), at), material, "Arch")
		else:
			LapSpy_portal_icon.lap("portal_icon:603")
			for yaw: float in [0.0, PI]:
				LapSpy_portal_icon.lap("portal_icon:604")
				add_piece(mesh, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(stretch, 1.0, CaveKit.FACE_DEPTH)), at),
					material, "Wall")
	LapSpy_portal_icon.lap("portal_icon:606")
	add_door(Vector3(0.0, 0.0, z), (look.get("tint", Palette.COUNTRY) as Color), DoorwayOpenings.of(CaveKit.path_of("gate", "worked").trim_prefix("res://assets/").trim_suffix(".glb")),
		across / Grid.SIZE)

func build_stair(across: float, deep: float, look: Dictionary) -> void:
	LapSpy_portal_icon.lap("portal_icon:610")
	var mesh: Mesh = CaveKit.mesh("stairs", "worked")
	LapSpy_portal_icon.lap("portal_icon:611")
	if mesh != null:
		LapSpy_portal_icon.lap("portal_icon:612")
		var stretch := Vector3(minf(across, CaveKit.STAIRS_WIDTH * 1.5) / CaveKit.STAIRS_WIDTH, 0.5,
			minf(deep, CaveKit.STAIRS_DEPTH) / CaveKit.STAIRS_DEPTH)
		LapSpy_portal_icon.lap("portal_icon:614")
		add_piece(mesh, Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(stretch), Vector3(0.0, -CaveKit.STAIRS_RISE * 0.5, 0.0)),
			kit_material(mesh, look), "Stairs")
	LapSpy_portal_icon.lap("portal_icon:616")
	var hole := ShapeLibrary.make_quad(Vector2(minf(across, 4.0), minf(deep, 6.0)))
	LapSpy_portal_icon.lap("portal_icon:617")
	add_piece(hole, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.02, 0.0)), OpeningDark.flat(look.get("tint", OpeningDark.ROCK)),
		"Opening")

func build_dark_tower(across: float, deep: float, levels: int, inside: bool = true) -> void:
	LapSpy_portal_icon.lap("portal_icon:621")
	var foot: Mesh = NatureMeshes.mesh("dark_tower_foot")
	LapSpy_portal_icon.lap("portal_icon:622")
	var shaft: Mesh = NatureMeshes.mesh("dark_tower_shaft")
	LapSpy_portal_icon.lap("portal_icon:623")
	if foot == null or shaft == null:
		LapSpy_portal_icon.lap("portal_icon:624")
		build_tower(across, deep, levels, true, inside)
		LapSpy_portal_icon.lap("portal_icon:625")
		return
	LapSpy_portal_icon.lap("portal_icon:626")
	var sized: Vector2 = tower_size(across, deep, levels, inside)
	LapSpy_portal_icon.lap("portal_icon:627")
	var width: float = sized.x
	LapSpy_portal_icon.lap("portal_icon:628")
	var height: float = sized.y
	LapSpy_portal_icon.lap("portal_icon:629")
	var s: float = width / NatureKit.width_of("dark_tower_foot")
	LapSpy_portal_icon.lap("portal_icon:630")
	var stone: ShaderMaterial = Palette.shade(foot.surface_get_material(0) as StandardMaterial3D, TOWER_DARK, TOWER_SATURATION)
	LapSpy_portal_icon.lap("portal_icon:631")
	var turn := Basis(Vector3.UP, PI)
	LapSpy_portal_icon.lap("portal_icon:632")
	add_piece(foot, Transform3D(turn * Basis.from_scale(Vector3.ONE * s), Vector3.ZERO), stone, "GroundStorey")
	LapSpy_portal_icon.lap("portal_icon:633")
	var y: float = NatureKit.height_of("dark_tower_foot") * s
	LapSpy_portal_icon.lap("portal_icon:634")
	var native: float = NatureKit.height_of("dark_tower_shaft") * s
	LapSpy_portal_icon.lap("portal_icon:635")
	var rest: float = maxf(height - y, native * 0.5)
	LapSpy_portal_icon.lap("portal_icon:636")
	var count: int = maxi(1, roundi(rest / native))
	LapSpy_portal_icon.lap("portal_icon:637")
	var rise: float = rest / (count * native)
	LapSpy_portal_icon.lap("portal_icon:638")
	for storey: int in range(count):
		LapSpy_portal_icon.lap("portal_icon:639")
		add_piece(shaft, Transform3D(turn * Basis.from_scale(Vector3(s, s * rise, s)), Vector3(0.0, y, 0.0)), stone, "Shaft")
		LapSpy_portal_icon.lap("portal_icon:640")
		y += native * rise
	LapSpy_portal_icon.lap("portal_icon:641")
	var top: Mesh = NatureMeshes.mesh("dark_tower_top")
	LapSpy_portal_icon.lap("portal_icon:642")
	if top != null:
		LapSpy_portal_icon.lap("portal_icon:643")
		add_piece(top, Transform3D(turn * Basis.from_scale(Vector3.ONE * s), Vector3(0.0, y, 0.0)), stone, "Battlements")
	LapSpy_portal_icon.lap("portal_icon:644")
	var roof: Mesh = NatureMeshes.mesh("dark_tower_roof")
	LapSpy_portal_icon.lap("portal_icon:645")
	if roof != null:
		LapSpy_portal_icon.lap("portal_icon:646")
		add_piece(roof, Transform3D(turn * Basis.from_scale(Vector3(s, s * 1.4, s)), Vector3(0.0, y, 0.0)),
			Palette.shade(roof.surface_get_material(0) as StandardMaterial3D, DARK_ROOF, 0.12, 0.0, Palette.DETAIL_SLATE), "Roof")

const CAVE_DOOR_TALL: float = 3.6
const CAVE_DOOR_SINK: float = 0.25

func build_cave_mouth(across: float, deep: float, look: Dictionary, aside: float = 0.0) -> void:
	LapSpy_portal_icon.lap("portal_icon:653")
	var rock: Color = (look.get("tint", Palette.COUNTRY) as Color) * Color(0.86, 0.85, 0.84)
	LapSpy_portal_icon.lap("portal_icon:654")
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	LapSpy_portal_icon.lap("portal_icon:655")
	var front: float = -deep * 0.5 + MOUTH_INSET
	LapSpy_portal_icon.lap("portal_icon:656")
	var wide: float = clampf(across * 0.24, MOUTH_WIDTH.x, MOUTH_WIDTH.y)
	LapSpy_portal_icon.lap("portal_icon:657")
	var tall: float = clampf(minf(across, deep) * 0.3, MOUTH_HEIGHT + 1.4, MOUTH_ROCK_TALLEST)
	LapSpy_portal_icon.lap("portal_icon:658")
	var brow: Mesh = NatureMeshes.mesh("cave_overhang")
	LapSpy_portal_icon.lap("portal_icon:659")
	if brow != null:
		LapSpy_portal_icon.lap("portal_icon:660")
		var stretch: float = (wide + 1.4) / NatureKit.width_of("cave_overhang")
		LapSpy_portal_icon.lap("portal_icon:661")
		add_piece(brow, Transform3D(Basis.from_scale(Vector3(stretch, 1.0, 1.0)), Vector3(aside, MOUTH_HEIGHT - 3.25, front + 0.9)),
			kit_material(brow, look), "Brow")
	LapSpy_portal_icon.lap("portal_icon:663")
	var flank: float = maxf(across * 0.5 - absf(aside) - wide * 0.5, MOUTH_FLANK)
	LapSpy_portal_icon.lap("portal_icon:664")
	var heap: Array[Array] = [
		["boulder_round_a", -1.0, 0.0, 0.92, 0.0], ["boulder_round_c", 1.0, 0.0, 0.84, 0.0],
		["boulder_round_b", 0.0, 0.10, 1.0, 0.30], ["boulder_round_c", -0.55, 0.30, 0.8, 0.34], ["boulder_round_a", 0.55, 0.32, 0.74, 0.34],
		["boulder_round_b", 0.0, 0.52, 0.8, 0.40], ["boulder_round_a", -0.4, 0.74, 0.5, 0.34], ["boulder_round_c", 0.42, 0.78, 0.46, 0.34]]
	LapSpy_portal_icon.lap("portal_icon:668")
	for i: int in range(heap.size()):
		LapSpy_portal_icon.lap("portal_icon:669")
		var entry: Array = heap[i]
		LapSpy_portal_icon.lap("portal_icon:670")
		var piece: String = entry[0]
		LapSpy_portal_icon.lap("portal_icon:671")
		var mesh: Mesh = NatureMeshes.mesh(piece)
		LapSpy_portal_icon.lap("portal_icon:672")
		if mesh == null:
			LapSpy_portal_icon.lap("portal_icon:673")
			continue
		LapSpy_portal_icon.lap("portal_icon:674")
		var high: float = tall * float(entry[3])
		LapSpy_portal_icon.lap("portal_icon:675")
		var width: float = float(entry[4]) * across if float(entry[4]) > 0.0 else flank
		LapSpy_portal_icon.lap("portal_icon:676")
		var sx: float = width / NatureKit.width_of(piece)
		LapSpy_portal_icon.lap("portal_icon:677")
		var sy: float = minf(high / NatureKit.height_of(piece), sx * DressedMouth.TALLEST)
		LapSpy_portal_icon.lap("portal_icon:678")
		var sz: float = minf(sx, deep * 0.5 / NatureKit.width_of(piece))
		LapSpy_portal_icon.lap("portal_icon:679")
		var x: float = aside + float(entry[1]) * ((wide + width) * 0.5 - 0.3) if float(entry[4]) <= 0.0 else float(entry[1]) * across * 0.5
		LapSpy_portal_icon.lap("portal_icon:680")
		var z: float = front + width * 0.35 + float(entry[2]) * maxf(deep - width, 0.0)
		LapSpy_portal_icon.lap("portal_icon:681")
		if float(entry[4]) > 0.0 and absf(float(entry[1])) < 0.01 and float(entry[2]) < 0.2:
			LapSpy_portal_icon.lap("portal_icon:682")
			var over := Transform3D(Basis(Vector3.UP, i * 1.9) * Basis.from_scale(Vector3(sx, maxf(sy - MOUTH_HEIGHT / NatureKit.height_of(piece), sy * 0.35), sz)),
				Vector3(aside, MOUTH_HEIGHT - 0.2, front + 1.6))
			LapSpy_portal_icon.lap("portal_icon:684")
			add_piece(mesh, over, Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK), "Rock")
			LapSpy_portal_icon.lap("portal_icon:685")
			continue
		LapSpy_portal_icon.lap("portal_icon:686")
		var place := Transform3D(Basis(Vector3.UP, i * 1.9) * Basis.from_scale(Vector3(sx, sy, sz)), Vector3(x, 0.0, z))
		LapSpy_portal_icon.lap("portal_icon:687")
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
	LapSpy_portal_icon.lap("portal_icon:699")
	for piece: MeshInstance3D in pieces:
		LapSpy_portal_icon.lap("portal_icon:700")
		remove_child(piece)
		LapSpy_portal_icon.lap("portal_icon:701")
		piece.queue_free()
	LapSpy_portal_icon.lap("portal_icon:702")
	pieces.clear()
	LapSpy_portal_icon.lap("portal_icon:703")
	var rock: Color = (look.get("tint", Palette.COUNTRY) as Color) * Color(1.04, 1.03, 1.0)
	LapSpy_portal_icon.lap("portal_icon:704")
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	LapSpy_portal_icon.lap("portal_icon:705")
	var tone: Color = MouthFrame.tone_of(frame, lintel, catalogue_of(), overlay_of())
	LapSpy_portal_icon.lap("portal_icon:706")
	if not frame.is_empty() and MouthFrame.build(self, frame, tone):
		LapSpy_portal_icon.lap("portal_icon:707")
		refresh_extent()
		LapSpy_portal_icon.lap("portal_icon:708")
		return
	LapSpy_portal_icon.lap("portal_icon:709")
	var wide: float = CaveMouth.CRAWL_SIZE.x if crawl else INSET_WIDTH
	LapSpy_portal_icon.lap("portal_icon:710")
	var spring: float = (CaveMouth.CRAWL_SIZE.y if crawl else INSET_HEIGHT) - wide * 0.5
	LapSpy_portal_icon.lap("portal_icon:711")
	MouthFrame.dark(self, wide * 0.5, spring, INSET_DARK, tone, 1.0)
	LapSpy_portal_icon.lap("portal_icon:712")
	var seed: int = hash(look_seed())
	LapSpy_portal_icon.lap("portal_icon:713")
	for side: float in [-1.0, 1.0]:
		LapSpy_portal_icon.lap("portal_icon:714")
		var piece: String = "outcrop" if side < 0.0 else "outcrop_b"
		LapSpy_portal_icon.lap("portal_icon:715")
		var mesh: Mesh = NatureMeshes.mesh(piece)
		LapSpy_portal_icon.lap("portal_icon:716")
		if mesh == null:
			LapSpy_portal_icon.lap("portal_icon:717")
			continue
		LapSpy_portal_icon.lap("portal_icon:718")
		var high: float = spring + wide * 0.5 + 0.6 + 0.4 * float((seed >> (4 if side < 0.0 else 9)) & 3) / 3.0
		LapSpy_portal_icon.lap("portal_icon:719")
		var sx: float = 1.5 / NatureKit.width_of(piece)
		LapSpy_portal_icon.lap("portal_icon:720")
		var sy: float = high / NatureKit.height_of(piece)
		LapSpy_portal_icon.lap("portal_icon:721")
		var turn := Basis(Vector3.UP, side * 0.35 + float(seed & 7) * 0.2) * Basis(Vector3.RIGHT, 0.08)
		LapSpy_portal_icon.lap("portal_icon:722")
		add_piece(mesh, Transform3D(turn * Basis.from_scale(Vector3(sx, sy, sx)), Vector3(side * (wide * 0.5 + 0.5), -0.2, 0.55)),
			Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK), "Frame")
	LapSpy_portal_icon.lap("portal_icon:724")
	var slab: Mesh = NatureMeshes.mesh("rock_f") if lintel else null
	LapSpy_portal_icon.lap("portal_icon:725")
	if slab != null:
		LapSpy_portal_icon.lap("portal_icon:726")
		for layer: int in range(2):
			LapSpy_portal_icon.lap("portal_icon:727")
			var jitter: float = float((seed >> (layer * 5 + 2)) & 15) / 15.0 - 0.5
			LapSpy_portal_icon.lap("portal_icon:728")
			var span: float = wide + 1.5 - 0.4 * layer + 0.4 * jitter
			LapSpy_portal_icon.lap("portal_icon:729")
			var thick: float = 0.8 - 0.15 * layer
			LapSpy_portal_icon.lap("portal_icon:730")
			var scale := Vector3(span / NatureKit.width_of("rock_f"), thick / NatureKit.height_of("rock_f"), 1.9 / NatureKit.width_of("rock_f"))
			LapSpy_portal_icon.lap("portal_icon:731")
			var at := Vector3(0.3 * jitter, spring + wide * 0.5 - 0.1 + 0.62 * layer, 0.75 + 0.3 * layer)
			LapSpy_portal_icon.lap("portal_icon:732")
			add_piece(slab, Transform3D(Basis(Vector3.BACK, 0.09 * jitter) * Basis(Vector3.UP, 0.25 * jitter + PI * layer) * Basis.from_scale(scale), at),
				Palette.shade(slab.surface_get_material(0) as StandardMaterial3D, rock * Color(0.95, 0.95, 0.94), saturation, 0.0, Palette.DETAIL_ROCK), "Lintel")
	LapSpy_portal_icon.lap("portal_icon:734")
	add_piece(ShapeLibrary.make_box(Vector3(wide + 0.5, 0.18, 0.9)), Transform3D(Basis(Vector3.UP, 0.04), Vector3(0.0, 0.0, 0.1)),
		plain_material(rock * Color(0.92, 0.91, 0.88)), "Threshold")
	LapSpy_portal_icon.lap("portal_icon:736")
	refresh_extent()

static func face_hash01(n: int) -> float:
	LapSpy_portal_icon.lap("portal_icon:739")
	return float(((n * 2654435761) & 0xFFFFFFFF) >> 8 & 0xFFFF) / 65535.0

func wild(record: Dictionary) -> bool:
	LapSpy_portal_icon.lap("portal_icon:742")
	var root: Node = get_parent()
	LapSpy_portal_icon.lap("portal_icon:743")
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	LapSpy_portal_icon.lap("portal_icon:744")
	var outside: String = outside_room()
	LapSpy_portal_icon.lap("portal_icon:745")
	if catalogue == null or not catalogue.room_table.has(outside):
		LapSpy_portal_icon.lap("portal_icon:746")
		return false
	LapSpy_portal_icon.lap("portal_icon:747")
	if StringName(str(record.get("parent", MapLayout.WORLD))) != MapLayout.WORLD:
		LapSpy_portal_icon.lap("portal_icon:748")
		return false
	LapSpy_portal_icon.lap("portal_icon:749")
	return not catalogue.layout.ground.settled(outside)

func build_cabin(across: float, deep: float, look: Dictionary) -> void:
	LapSpy_portal_icon.lap("portal_icon:752")
	var wall: Mesh = NatureMeshes.mesh("hut_wall")
	LapSpy_portal_icon.lap("portal_icon:753")
	var door: Mesh = NatureMeshes.mesh("hut_door")
	LapSpy_portal_icon.lap("portal_icon:754")
	if wall == null or door == null or bool(get_meta(INSIDE_ROW, false)):
		LapSpy_portal_icon.lap("portal_icon:755")
		build_hut(across, deep, look)
		LapSpy_portal_icon.lap("portal_icon:756")
		return
	LapSpy_portal_icon.lap("portal_icon:757")
	var side: float = clampf(minf(across, deep) * 0.32, 2.8, 4.0)
	LapSpy_portal_icon.lap("portal_icon:758")
	var high: float = clampf(side * 0.6, 1.9, 2.4)
	LapSpy_portal_icon.lap("portal_icon:759")
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.4) * HUT_WOOD * Color(0.85, 0.82, 0.78)
	LapSpy_portal_icon.lap("portal_icon:760")
	var wood: ShaderMaterial = Palette.shade(wall.surface_get_material(0) as StandardMaterial3D, tint, 0.4)
	LapSpy_portal_icon.lap("portal_icon:761")
	for quarter: int in [0, 1, 2]:
		LapSpy_portal_icon.lap("portal_icon:762")
		add_piece(door if quarter == 1 else wall, Transform3D(Basis(Vector3.UP, quarter * PI * 0.5) * Basis.from_scale(Vector3(side, high, side)),
			Vector3.ZERO), wood, "Wall")
	LapSpy_portal_icon.lap("portal_icon:764")
	var stone: Color = (look.get("tint", Palette.COUNTRY) as Color)
	LapSpy_portal_icon.lap("portal_icon:765")
	var rock: Array[Array] = [["boulder", -0.4, 0.5, 1.0], ["rock", 0.0, 0.54, 1.1], ["boulder", 0.4, 0.5, 1.0], ["rock_tall", -0.15, 0.62, 0.7]]
	LapSpy_portal_icon.lap("portal_icon:766")
	for i: int in range(rock.size()):
		LapSpy_portal_icon.lap("portal_icon:767")
		var entry: Array = rock[i]
		LapSpy_portal_icon.lap("portal_icon:768")
		var mesh: Mesh = NatureMeshes.mesh(str(entry[0]))
		LapSpy_portal_icon.lap("portal_icon:769")
		if mesh == null:
			LapSpy_portal_icon.lap("portal_icon:770")
			continue
		LapSpy_portal_icon.lap("portal_icon:771")
		var scale: float = side * float(entry[3]) / NatureKit.width_of(str(entry[0]))
		LapSpy_portal_icon.lap("portal_icon:772")
		add_piece(mesh, Transform3D(Basis(Vector3.UP, i * 1.9) * Basis.from_scale(Vector3.ONE * scale),
			Vector3(side * float(entry[1]), 0.0, side * float(entry[2]))),
			Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, stone, float(look.get("saturation", Palette.SATURATION)), 0.0,
				Palette.DETAIL_ROCK), "Rock")
	LapSpy_portal_icon.lap("portal_icon:776")
	var roof: Mesh = NatureMeshes.mesh("hut_roof")
	LapSpy_portal_icon.lap("portal_icon:777")
	if roof != null:
		LapSpy_portal_icon.lap("portal_icon:778")
		var eaves: float = (side + 0.7) / NatureKit.width_of("hut_roof")
		LapSpy_portal_icon.lap("portal_icon:779")
		add_piece(roof, Transform3D(Basis.from_scale(Vector3(eaves, side * 0.45 / NatureKit.height_of("hut_roof"), eaves)), Vector3(0.0, high, 0.0)),
			Palette.shade(roof.surface_get_material(0) as StandardMaterial3D, tint.lerp(THATCH, 0.75), MapRoof.ROOF_SATURATION, 0.02,
				Palette.DETAIL_THATCH), "Roof")

func build_waymark(across: float, deep: float) -> void:
	LapSpy_portal_icon.lap("portal_icon:784")
	var x: float = minf(across * 0.5 - 0.8, 2.0) if deep < Grid.SIZE * 0.5 else 0.0
	LapSpy_portal_icon.lap("portal_icon:785")
	var z: float = 0.0 if deep < Grid.SIZE * 0.5 else -deep * 0.5 + 1.2
	LapSpy_portal_icon.lap("portal_icon:786")
	var foot := ShapeLibrary.make_cylinder(0.7, 0.55, 0.2, 7)
	LapSpy_portal_icon.lap("portal_icon:787")
	add_piece(foot, Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.8)), Vector3(x, 0.05, z)), plain_material(WAYMARK_FOOT), "Plinth")
	LapSpy_portal_icon.lap("portal_icon:788")
	var stone := ShapeLibrary.make_cylinder(0.3, 0.16, WAYMARK_HEIGHT, 5, 1)
	LapSpy_portal_icon.lap("portal_icon:789")
	add_piece(stone, Transform3D(Basis(Vector3.RIGHT, 0.08) * Basis.from_scale(Vector3(1.0, 1.0, 0.7)), Vector3(x, WAYMARK_HEIGHT * 0.5, z)),
		plain_material(WAYMARK_STONE), "Stone")
	LapSpy_portal_icon.lap("portal_icon:791")
	var low := ShapeLibrary.make_cylinder(0.22, 0.12, 0.6, 5)
	LapSpy_portal_icon.lap("portal_icon:792")
	add_piece(low, Transform3D(Basis(Vector3.FORWARD, 0.25), Vector3(x + 0.45, 0.3, z + 0.15)), plain_material(WAYMARK_STONE.darkened(0.12)), "Stone")

func build_hut(across: float, deep: float, look: Dictionary) -> void:
	LapSpy_portal_icon.lap("portal_icon:795")
	var wall: Mesh = NatureMeshes.mesh("hut_wall")
	LapSpy_portal_icon.lap("portal_icon:796")
	var door: Mesh = NatureMeshes.mesh("hut_door")
	LapSpy_portal_icon.lap("portal_icon:797")
	if wall == null or door == null:
		LapSpy_portal_icon.lap("portal_icon:798")
		build_house(across * 0.7, deep * 0.7, look)
		LapSpy_portal_icon.lap("portal_icon:799")
		return
	LapSpy_portal_icon.lap("portal_icon:800")
	var side: float = clampf(minf(across, deep) * 0.55, 3.0, 6.0)
	LapSpy_portal_icon.lap("portal_icon:801")
	var high: float = clampf(side * 0.72, 2.6, 3.4)
	LapSpy_portal_icon.lap("portal_icon:802")
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.45) * HUT_WOOD
	LapSpy_portal_icon.lap("portal_icon:803")
	var wood: ShaderMaterial = Palette.shade(wall.surface_get_material(0) as StandardMaterial3D, tint, 0.45)
	LapSpy_portal_icon.lap("portal_icon:804")
	for quarter: int in range(4):
		LapSpy_portal_icon.lap("portal_icon:805")
		var mesh: Mesh = door if quarter == 1 else wall
		LapSpy_portal_icon.lap("portal_icon:806")
		add_piece(mesh, Transform3D(Basis(Vector3.UP, quarter * PI * 0.5) * Basis.from_scale(Vector3(side, high, side)), Vector3.ZERO),
			wood, "Wall")
	LapSpy_portal_icon.lap("portal_icon:808")
	var roof: Mesh = NatureMeshes.mesh("hut_roof")
	LapSpy_portal_icon.lap("portal_icon:809")
	if roof != null:
		LapSpy_portal_icon.lap("portal_icon:810")
		var eaves: float = (side + 0.9) / NatureKit.width_of("hut_roof")
		LapSpy_portal_icon.lap("portal_icon:811")
		add_piece(roof, Transform3D(Basis.from_scale(Vector3(eaves, side * 0.8 / NatureKit.height_of("hut_roof"), eaves)), Vector3(0.0, high, 0.0)),
			Palette.shade(roof.surface_get_material(0) as StandardMaterial3D, tint.lerp(THATCH, 0.7), MapRoof.ROOF_SATURATION, 0.02,
				Palette.DETAIL_THATCH), "Roof")

func open_air_outside() -> bool:
	LapSpy_portal_icon.lap("portal_icon:816")
	var root: Node = get_parent()
	LapSpy_portal_icon.lap("portal_icon:817")
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	LapSpy_portal_icon.lap("portal_icon:818")
	var outside: String = outside_room()
	LapSpy_portal_icon.lap("portal_icon:819")
	if catalogue == null or not catalogue.room_table.has(outside):
		LapSpy_portal_icon.lap("portal_icon:820")
		return false
	LapSpy_portal_icon.lap("portal_icon:821")
	return catalogue.layout.terrain_of(outside) in ["MOUNTAINS", "HILLS", "RAPIDS"]

func build_trail(across: float, deep: float, look: Dictionary) -> void:
	LapSpy_portal_icon.lap("portal_icon:824")
	var tint: Color = look.get("tint", Palette.COUNTRY)
	LapSpy_portal_icon.lap("portal_icon:825")
	var sat: float = float(look.get("saturation", Palette.SATURATION))
	LapSpy_portal_icon.lap("portal_icon:826")
	var k: float = clampf(minf(across, deep) / TRAIL_FULL, 0.4, 1.0)
	LapSpy_portal_icon.lap("portal_icon:827")
	var gap: float = clampf(minf(across, deep) * 0.12, 1.4, 2.0) * k
	LapSpy_portal_icon.lap("portal_icon:828")
	var reach: float = -clampf(deep * 0.25, 0.0, 2.0) * k
	LapSpy_portal_icon.lap("portal_icon:829")
	var jaws: Array[Array] = [["outcrop", -1.0, 3.6, 0.35], ["outcrop_b", 1.0, 3.0, -0.4], ["rock_tall", -1.0, 2.2, 0.2], ["outcrop_c", 1.0, 2.0, -0.2]]
	LapSpy_portal_icon.lap("portal_icon:830")
	for i: int in range(jaws.size()):
		LapSpy_portal_icon.lap("portal_icon:831")
		var entry: Array = jaws[i]
		LapSpy_portal_icon.lap("portal_icon:832")
		var mesh: Mesh = NatureMeshes.mesh(str(entry[0]))
		LapSpy_portal_icon.lap("portal_icon:833")
		if mesh == null:
			LapSpy_portal_icon.lap("portal_icon:834")
			continue
		LapSpy_portal_icon.lap("portal_icon:835")
		var tall: float = float(entry[2]) * (0.9 if i % 2 == 0 else 1.0) * k
		LapSpy_portal_icon.lap("portal_icon:836")
		var s: float = tall / NatureKit.height_of(str(entry[0]))
		LapSpy_portal_icon.lap("portal_icon:837")
		var out: float = float(entry[1]) * (gap * 0.5 + tall * 0.18 + (0.7 * k if i >= 2 else 0.0))
		LapSpy_portal_icon.lap("portal_icon:838")
		add_piece(mesh, Transform3D(Basis(Vector3.UP, i * 1.7) * Basis(Vector3.FORWARD, float(entry[3]) * 0.12) * Basis.from_scale(Vector3(s, s, s)),
			Vector3(out, 0.0, reach + ((0.0 if i < 2 else -0.8) + 0.3 * i) * k)),
			Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, tint, sat, 0.0, Palette.DETAIL_ROCK), "Rock")
	LapSpy_portal_icon.lap("portal_icon:841")
	var flat: Mesh = NatureMeshes.mesh("rock_small_flat")
	LapSpy_portal_icon.lap("portal_icon:842")
	if flat != null:
		LapSpy_portal_icon.lap("portal_icon:843")
		for step: int in range(4):
			LapSpy_portal_icon.lap("portal_icon:844")
			var w: float = 1.1 * k / NatureKit.width_of("rock_small_flat")
			LapSpy_portal_icon.lap("portal_icon:845")
			add_piece(flat, Transform3D(Basis(Vector3.UP, step * 1.3) * Basis.from_scale(Vector3(w, 1.0, w)),
				Vector3(0.15 * (step % 2) - 0.1, 0.02, reach + (1.3 - step * 1.1) * k)),
				Palette.shade(flat.surface_get_material(0) as StandardMaterial3D, tint, sat, 0.0, Palette.DETAIL_ROCK), "Way")
	LapSpy_portal_icon.lap("portal_icon:848")
	var cairn: Mesh = NatureMeshes.mesh("rustic_cairn")
	LapSpy_portal_icon.lap("portal_icon:849")
	if cairn != null:
		LapSpy_portal_icon.lap("portal_icon:850")
		var c: float = 1.5 * k / NatureKit.height_of("rustic_cairn")
		LapSpy_portal_icon.lap("portal_icon:851")
		add_piece(cairn, Transform3D(Basis(Vector3.UP, 0.6) * Basis.from_scale(Vector3.ONE * c), Vector3(-gap * 0.5 - 1.1 * k, 0.0, reach + 2.0 * k)),
			Palette.shade(cairn.surface_get_material(0) as StandardMaterial3D, tint, sat, 0.0, Palette.DETAIL_ROCK), "Cairn")
	LapSpy_portal_icon.lap("portal_icon:853")
	var stone: Mesh = NatureMeshes.mesh("menhir")
	LapSpy_portal_icon.lap("portal_icon:854")
	if stone != null:
		LapSpy_portal_icon.lap("portal_icon:855")
		var s: float = PATH_STONE * k / NatureKit.height_of("menhir")
		LapSpy_portal_icon.lap("portal_icon:856")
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
	LapSpy_portal_icon.lap("portal_icon:871")
	var tint: Color = look.get("tint", Palette.COUNTRY)
	LapSpy_portal_icon.lap("portal_icon:872")
	var sat: float = float(look.get("saturation", Palette.SATURATION))
	LapSpy_portal_icon.lap("portal_icon:873")
	var k: float = clampf(minf(across, deep) / THICKET_FULL, 0.4, 1.0)
	LapSpy_portal_icon.lap("portal_icon:874")
	var gap: float = clampf(minf(across, deep) * 0.12, 1.4, 2.0) * k
	LapSpy_portal_icon.lap("portal_icon:875")
	var front: float = -clampf(deep * 0.25, 0.0, 2.0) * k
	LapSpy_portal_icon.lap("portal_icon:876")
	var middle := Vector3(0.0, 0.0, front + 1.4 * k)
	LapSpy_portal_icon.lap("portal_icon:877")
	var grain: float = float(posmod(look_seed().hash(), 997))
	LapSpy_portal_icon.lap("portal_icon:878")
	var dim: bool = variant in ["willows", "web"]
	LapSpy_portal_icon.lap("portal_icon:879")
	var leaf: Color = tint * (Color(0.70, 0.72, 0.68) if dim else Color.WHITE)
	LapSpy_portal_icon.lap("portal_icon:880")
	var bark: Color = tint * BARK * (Color(0.72, 0.72, 0.72) if dim else Color.WHITE)
	LapSpy_portal_icon.lap("portal_icon:881")
	var hole := ShapeLibrary.make_sphere(0.5, 1.0, 18, 9, true)
	LapSpy_portal_icon.lap("portal_icon:882")
	var high: float = (0.75 if variant == "roots" else (1.2 if variant == "fallen_trunk" else 1.6)) * k
	LapSpy_portal_icon.lap("portal_icon:883")
	var sunk: float = (0.35 if variant == "roots" else 0.0) * k
	LapSpy_portal_icon.lap("portal_icon:884")
	add_piece(hole, Transform3D(Basis.from_scale(Vector3(gap, high * 2.0, 1.1 * k)), Vector3(0.0, -sunk, front + 0.75 * k)),
		OpeningDark.volume(hole, Vector3.BACK, bark), "Opening")
	LapSpy_portal_icon.lap("portal_icon:886")
	var low: bool = variant == "roots"
	LapSpy_portal_icon.lap("portal_icon:887")
	var reach := Vector2(gap * 0.5 + 1.3 * k, 1.5 * k)
	LapSpy_portal_icon.lap("portal_icon:888")
	var opening: float = asin(clampf((gap * 0.5 + 0.45 * k) / reach.x, 0.0, 0.95))
	LapSpy_portal_icon.lap("portal_icon:889")
	var count: int = 7 if low or variant == "bower" else 9
	LapSpy_portal_icon.lap("portal_icon:890")
	var brush: Array[String] = THICKET_LOW if low else THICKET_BRUSH
	LapSpy_portal_icon.lap("portal_icon:891")
	var tallest: float = 0.9 if low else (1.5 if variant in ["thicket", "fallen_trunk"] else 1.2)
	LapSpy_portal_icon.lap("portal_icon:892")
	for i: int in range(count):
		LapSpy_portal_icon.lap("portal_icon:893")
		var turn: float = -PI * 0.5 + opening + (TAU - 2.0 * opening) * float(i) / float(count - 1)
		LapSpy_portal_icon.lap("portal_icon:894")
		var wander: float = 1.0 + 0.16 * sin(grain * 0.37 + i * 2.3)
		LapSpy_portal_icon.lap("portal_icon:895")
		var at: Vector3 = middle + Vector3(cos(turn) * reach.x, 0.0, sin(turn) * reach.y) * wander
		LapSpy_portal_icon.lap("portal_icon:896")
		var wide: float = (1.2 + 0.5 * absf(sin(grain + i * 1.9))) * k
		LapSpy_portal_icon.lap("portal_icon:897")
		if absf(at.x) < gap * 0.5 + wide * 0.6 and at.z < middle.z:
			LapSpy_portal_icon.lap("portal_icon:898")
			at.x = signf(at.x if at.x != 0.0 else 1.0) * (gap * 0.5 + wide * 0.6)
		LapSpy_portal_icon.lap("portal_icon:899")
		var tall: float = tallest * (0.75 + 0.25 * absf(cos(grain * 0.5 + i * 1.3))) * k
		LapSpy_portal_icon.lap("portal_icon:900")
		add_growth(brush[i % brush.size()], at, wide, tall, Basis(Vector3.UP, i * 1.7 + grain), leaf, sat, "Brush")
	LapSpy_portal_icon.lap("portal_icon:901")
	match variant:
		"willows":
			LapSpy_portal_icon.lap("portal_icon:903")
			var lean: Array[Array] = [["tree_mirk_c", -1.0, 0.45, 0.0, 0.24], ["tree_mirk_d", 1.0, 0.45, 0.1, 0.2],
				["tree_pale_c", -1.0, 1.2, 0.7, 0.16], ["tree_mirk_c", 1.0, 1.15, 0.8, 0.18]]
			LapSpy_portal_icon.lap("portal_icon:905")
			for i: int in range(lean.size()):
				LapSpy_portal_icon.lap("portal_icon:906")
				var entry: Array = lean[i]
				LapSpy_portal_icon.lap("portal_icon:907")
				var side: float = float(entry[1])
				LapSpy_portal_icon.lap("portal_icon:908")
				add_growth(str(entry[0]), Vector3(side * (gap * 0.5 + float(entry[2]) * k), 0.0, front + (0.5 + float(entry[3])) * k),
					0.9 * k, (3.9 - 0.3 * i) * k, Basis(Vector3.BACK, side * float(entry[4])) * Basis(Vector3.UP, i * 2.1), leaf, sat, "Tree")
		"web":
			LapSpy_portal_icon.lap("portal_icon:911")
			for side: float in [-1.0, 1.0]:
				LapSpy_portal_icon.lap("portal_icon:912")
				add_growth("tree_ancient_c" if side < 0.0 else "tree_mirk", Vector3(side * (gap * 0.5 + 0.35 * k), 0.0, front + 0.6 * k),
					1.0 * k, (4.1 if side < 0.0 else 3.8) * k, Basis(Vector3.UP, side * 1.3), leaf, sat, "Tree")
			LapSpy_portal_icon.lap("portal_icon:914")
			var silk: ArrayMesh = TerrainDressing.web_mesh()
			LapSpy_portal_icon.lap("portal_icon:915")
			var webs: Array[Array] = [[-0.3, 1.5, 0.55, 0.8], [0.32, 1.9, -0.5, 0.7], [0.0, 2.55, 0.15, 1.0]]
			LapSpy_portal_icon.lap("portal_icon:916")
			for entry: Array in webs:
				LapSpy_portal_icon.lap("portal_icon:917")
				add_piece(silk, Transform3D(Basis(Vector3.BACK, float(entry[2])) * Basis.from_scale(Vector3.ONE * float(entry[3]) * gap * 0.62),
					Vector3(float(entry[0]) * gap, float(entry[1]) * k, front + 0.45 * k)), silk.surface_get_material(0), "Web")
		"bower":
			LapSpy_portal_icon.lap("portal_icon:920")
			for side: float in [-1.0, 1.0]:
				LapSpy_portal_icon.lap("portal_icon:921")
				add_growth("tree_ancient" if side < 0.0 else "tree_ancient_b", Vector3(side * (gap * 0.5 + 0.7 * k), 0.0, front + 1.0 * k),
					1.4 * k, 3.6 * k, Basis(Vector3.BACK, side * 0.22) * Basis(Vector3.UP, side * 0.9), leaf, sat, "Tree")
			LapSpy_portal_icon.lap("portal_icon:923")
			for arch: int in range(3):
				LapSpy_portal_icon.lap("portal_icon:924")
				var bend: float = gap * 0.5 + (0.35 - 0.08 * arch) * k
				LapSpy_portal_icon.lap("portal_icon:925")
				var centre := Vector3(0.05 * (arch - 1), 0.75 * k, front + (0.3 + 0.55 * arch) * k)
				LapSpy_portal_icon.lap("portal_icon:926")
				arch_of_logs(centre, bend, bend * 1.35, 0.26 * k, 5, grain + arch, bark, sat, "Bough")
		"roots":
			LapSpy_portal_icon.lap("portal_icon:928")
			add_growth("boulder", middle + Vector3(0.0, -0.25 * k, 0.35 * k), gap + 2.6 * k, 1.5 * k, Basis(Vector3.UP, grain), tint * EARTH, sat,
				"Earth", Palette.DETAIL_ROCK)
			LapSpy_portal_icon.lap("portal_icon:930")
			add_growth("tree_ancient", middle + Vector3(0.15 * k, 0.6 * k, 0.9 * k), 1.6 * k, 3.6 * k, Basis(Vector3.UP, grain * 0.3), leaf, sat, "Tree")
			LapSpy_portal_icon.lap("portal_icon:931")
			arch_of_logs(Vector3(0.0, -0.15 * k, front + 0.7 * k), gap * 0.55, 0.95 * k, 0.22 * k, 4, grain, bark, sat, "Root")
			LapSpy_portal_icon.lap("portal_icon:932")
			for i: int in range(4):
				LapSpy_portal_icon.lap("portal_icon:933")
				var side: float = -1.0 if i % 2 == 0 else 1.0
				LapSpy_portal_icon.lap("portal_icon:934")
				var row: float = 0.0 if i < 2 else 1.0
				LapSpy_portal_icon.lap("portal_icon:935")
				var out: float = gap * 0.5 + (0.5 + 0.45 * row) * k
				LapSpy_portal_icon.lap("portal_icon:936")
				add_log(Vector3(side * out, 0.18 * k, front + (0.9 + 0.35 * row) * k), 1.5 * k, 0.2 * k,
					Basis(Vector3.UP, side * (0.5 + 0.3 * row)) * Basis(Vector3.BACK, side * -0.32), bark, sat, "Root")
		_:
			LapSpy_portal_icon.lap("portal_icon:939")
			for side: float in [-1.0, 1.0]:
				LapSpy_portal_icon.lap("portal_icon:940")
				add_growth("tree_broadleaf_d" if side < 0.0 else "tree_young", middle + Vector3(side * (gap * 0.5 + 1.0 * k), 0.0, 0.6 * k),
					1.6 * k, (3.7 if side < 0.0 else 3.3) * k, Basis(Vector3.UP, grain + side), leaf, sat, "Tree")
			LapSpy_portal_icon.lap("portal_icon:942")
			if variant == "fallen_trunk":
				LapSpy_portal_icon.lap("portal_icon:943")
				var length: float = gap + 2.8 * k
				LapSpy_portal_icon.lap("portal_icon:944")
				add_log(Vector3(0.25 * k, high + 0.3 * k, front + 0.85 * k), length, 0.62 * k, Basis(Vector3.UP, 0.14) * Basis(Vector3.BACK, 0.07),
					bark, sat, "Trunk")
				LapSpy_portal_icon.lap("portal_icon:946")
				add_growth("stump", Vector3(-length * 0.5 + 0.1 * k, 0.0, front + 0.6 * k), 1.1 * k, 0.9 * k, Basis(Vector3.UP, grain), bark, sat, "Trunk")
	LapSpy_portal_icon.lap("portal_icon:947")
	if ruin:
		LapSpy_portal_icon.lap("portal_icon:948")
		var plaster: StandardMaterial3D = plain_material(tint * RUIN_PLASTER)
		LapSpy_portal_icon.lap("portal_icon:949")
		var stubs: Array[Array] = [[-0.55, 1.9, 1.5, 0.12], [-0.2, 1.4, 0.7, 0.12], [0.75, 1.3, 1.1, -0.2]]
		LapSpy_portal_icon.lap("portal_icon:950")
		for entry: Array in stubs:
			LapSpy_portal_icon.lap("portal_icon:951")
			var block := ShapeLibrary.make_box(Vector3(float(entry[2]) * k, float(entry[1]) * k, 0.28 * k))
			LapSpy_portal_icon.lap("portal_icon:952")
			add_piece(block, Transform3D(Basis(Vector3.UP, float(entry[3])) * Basis(Vector3.BACK, float(entry[3]) * 0.15),
				middle + Vector3(float(entry[0]) * reach.x, float(entry[1]) * k * 0.5 - 0.1 * k, reach.y * 0.55)), plaster, "Wall")

func add_growth(piece: String, at: Vector3, wide: float, tall: float, turn: Basis, tint: Color, saturation: float, label: String,
		detail: int = -1) -> void:
	LapSpy_portal_icon.lap("portal_icon:957")
	if label == "Tree":
		LapSpy_portal_icon.lap("portal_icon:958")
		piece = NatureKit.trial_swap(NatureKit.trial_looks(), piece, absi(("%s|%.2f|%.2f" % [piece, at.x, at.z]).hash()))
	LapSpy_portal_icon.lap("portal_icon:959")
	var mesh: Mesh = NatureMeshes.mesh(piece)
	LapSpy_portal_icon.lap("portal_icon:960")
	if mesh == null:
		LapSpy_portal_icon.lap("portal_icon:961")
		var blob := ShapeLibrary.make_sphere(0.5, 1.0)
		LapSpy_portal_icon.lap("portal_icon:962")
		add_piece(blob, Transform3D(turn * Basis.from_scale(Vector3(wide, tall, wide)), at + Vector3(0.0, tall * 0.5, 0.0)),
			plain_material(tint * Color(0.5, 0.56, 0.42)), label)
		LapSpy_portal_icon.lap("portal_icon:964")
		return
	LapSpy_portal_icon.lap("portal_icon:965")
	var box: AABB = mesh.get_aabb()
	LapSpy_portal_icon.lap("portal_icon:966")
	var stretch := Vector3.ONE * wide / maxf(maxf(box.size.x, box.size.z), 0.001)
	LapSpy_portal_icon.lap("portal_icon:967")
	stretch.y = tall / maxf(box.size.y, 0.001)
	LapSpy_portal_icon.lap("portal_icon:968")
	add_kit_mesh(mesh, Transform3D(turn * Basis.from_scale(stretch), at - turn * (Vector3(box.get_center().x, box.position.y, box.get_center().z) * stretch)), tint, saturation,
		label, detail)

func add_log(at: Vector3, length: float, thick: float, turn: Basis, tint: Color, saturation: float, label: String) -> void:
	LapSpy_portal_icon.lap("portal_icon:972")
	var piece: String = "log_small" if length > thick * 3.3 else "log"
	LapSpy_portal_icon.lap("portal_icon:973")
	var mesh: Mesh = NatureMeshes.mesh(piece)
	LapSpy_portal_icon.lap("portal_icon:974")
	if mesh == null:
		LapSpy_portal_icon.lap("portal_icon:975")
		var rod := ShapeLibrary.make_cylinder(0.5, 0.5, 1.0, 10)
		LapSpy_portal_icon.lap("portal_icon:976")
		add_piece(rod, Transform3D(turn * Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(thick, length, thick)), at),
			plain_material(tint), label)
		LapSpy_portal_icon.lap("portal_icon:978")
		return
	LapSpy_portal_icon.lap("portal_icon:979")
	var box: AABB = mesh.get_aabb()
	LapSpy_portal_icon.lap("portal_icon:980")
	var along: Basis = Basis() if box.size.x >= box.size.z else Basis(Vector3.UP, PI * 0.5)
	LapSpy_portal_icon.lap("portal_icon:981")
	var native := Vector3(maxf(box.size.x, box.size.z), box.size.y, minf(box.size.x, box.size.z))
	LapSpy_portal_icon.lap("portal_icon:982")
	var stretch := Vector3(length / maxf(native.x, 0.001), thick / maxf(native.y, 0.001), thick / maxf(native.z, 0.001))
	LapSpy_portal_icon.lap("portal_icon:983")
	var shape: Basis = turn * Basis.from_scale(stretch) * along
	LapSpy_portal_icon.lap("portal_icon:984")
	add_kit_mesh(mesh, Transform3D(shape, at - shape * box.get_center()), tint, saturation, label, -1)

func arch_of_logs(centre: Vector3, wide: float, high: float, thick: float, segments: int, wobble: float, tint: Color, saturation: float,
		label: String) -> void:
	LapSpy_portal_icon.lap("portal_icon:988")
	for m: int in range(segments):
		LapSpy_portal_icon.lap("portal_icon:989")
		var a: float = PI * float(m) / float(segments)
		LapSpy_portal_icon.lap("portal_icon:990")
		var b: float = PI * float(m + 1) / float(segments)
		LapSpy_portal_icon.lap("portal_icon:991")
		var from := Vector3(cos(a) * wide, sin(a) * high, 0.0)
		LapSpy_portal_icon.lap("portal_icon:992")
		var to := Vector3(cos(b) * wide, sin(b) * high, 0.0)
		LapSpy_portal_icon.lap("portal_icon:993")
		var span: Vector3 = to - from
		LapSpy_portal_icon.lap("portal_icon:994")
		var tilt: float = atan2(span.y, span.x)
		LapSpy_portal_icon.lap("portal_icon:995")
		add_log(centre + (from + to) * 0.5 + Vector3(0.0, 0.0, 0.08 * sin(wobble + m * 2.1)), span.length() * 1.3, thick,
			Basis(Vector3.UP, 0.12 * sin(wobble * 0.7 + m)) * Basis(Vector3.BACK, tilt), tint, saturation, label)

func add_kit_mesh(mesh: Mesh, placement: Transform3D, tint: Color, saturation: float, label: String, detail: int) -> void:
	LapSpy_portal_icon.lap("portal_icon:999")
	for surface: int in range(mesh.get_surface_count()):
		LapSpy_portal_icon.lap("portal_icon:1000")
		add_piece(surface_of(mesh, surface), placement, Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, tint, saturation,
			0.0, detail), label)

static func surface_of(mesh: Mesh, surface: int) -> Mesh:
	LapSpy_portal_icon.lap("portal_icon:1004")
	if mesh.get_surface_count() == 1:
		LapSpy_portal_icon.lap("portal_icon:1005")
		return mesh
	LapSpy_portal_icon.lap("portal_icon:1006")
	var single := ArrayMesh.new()
	LapSpy_portal_icon.lap("portal_icon:1007")
	GpuReadback.add_held(single, mesh.surface_get_primitive_type(surface), GpuReadback.arrays(mesh, surface))
	LapSpy_portal_icon.lap("portal_icon:1008")
	return single

func build_path(across: float, deep: float, look: Dictionary) -> void:
	LapSpy_portal_icon.lap("portal_icon:1011")
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color)
	LapSpy_portal_icon.lap("portal_icon:1012")
	var post: Mesh = NatureMeshes.mesh("signpost")
	LapSpy_portal_icon.lap("portal_icon:1013")
	var aside: float = minf(minf(across, deep), Grid.SIZE) * 0.3
	LapSpy_portal_icon.lap("portal_icon:1014")
	if post != null:
		LapSpy_portal_icon.lap("portal_icon:1015")
		var s: float = PATH_POST / NatureKit.height_of("signpost")
		LapSpy_portal_icon.lap("portal_icon:1016")
		add_piece(post, Transform3D(Basis(Vector3.UP, PI * 0.8) * Basis.from_scale(Vector3.ONE * s), Vector3(-aside, 0.0, 0.0)),
			Palette.shade(post.surface_get_material(0) as StandardMaterial3D, tint.lerp(Color.WHITE, 0.3) * HUT_WOOD, 0.35), "Signpost")
	LapSpy_portal_icon.lap("portal_icon:1018")
	var cairn: Array[Array] = [["rock_small", -0.5, 0.4, 0.9], ["rock_small_a", 0.3, 0.6, 0.8], ["rock_small_c", 0.1, -0.2, 0.7],
		["rock_small", -0.1, 0.1, 1.2]]
	LapSpy_portal_icon.lap("portal_icon:1020")
	for i: int in range(cairn.size()):
		LapSpy_portal_icon.lap("portal_icon:1021")
		var entry: Array = cairn[i]
		LapSpy_portal_icon.lap("portal_icon:1022")
		var mesh: Mesh = NatureMeshes.mesh(str(entry[0]))
		LapSpy_portal_icon.lap("portal_icon:1023")
		if mesh == null:
			LapSpy_portal_icon.lap("portal_icon:1024")
			continue
		LapSpy_portal_icon.lap("portal_icon:1025")
		var s: float = float(entry[3]) / NatureKit.width_of(str(entry[0]))
		LapSpy_portal_icon.lap("portal_icon:1026")
		add_piece(mesh, Transform3D(Basis(Vector3.UP, i * 2.1) * Basis.from_scale(Vector3.ONE * s),
			Vector3(-aside + float(entry[1]), (0.35 if i == 3 else 0.0), float(entry[2]) + 0.6)),
			Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, tint, float(look.get("saturation", Palette.SATURATION)),
				0.0, Palette.DETAIL_ROCK), "Cairn")
	LapSpy_portal_icon.lap("portal_icon:1030")
	var stone: Mesh = NatureMeshes.mesh("menhir")
	LapSpy_portal_icon.lap("portal_icon:1031")
	if stone != null:
		LapSpy_portal_icon.lap("portal_icon:1032")
		var s: float = PATH_STONE / NatureKit.height_of("menhir")
		LapSpy_portal_icon.lap("portal_icon:1033")
		add_piece(stone, Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 0.08) * Basis.from_scale(Vector3(s * 0.55, s, s * 0.55)),
			Vector3(aside, 0.0, 0.4)), Palette.shade(stone.surface_get_material(0) as StandardMaterial3D, tint.lerp(Color.WHITE, 0.15),
			float(look.get("saturation", Palette.SATURATION)), 0.0, Palette.DETAIL_ROCK), "Stone")

func build_cairn(across: float, deep: float, look: Dictionary, record: Dictionary) -> void:
	LapSpy_portal_icon.lap("portal_icon:1038")
	var ground: Dictionary = ground_of(record, look)
	LapSpy_portal_icon.lap("portal_icon:1039")
	if not bool(ground["land"]):
		LapSpy_portal_icon.lap("portal_icon:1040")
		build_door(across, deep, look)
		LapSpy_portal_icon.lap("portal_icon:1041")
		return
	LapSpy_portal_icon.lap("portal_icon:1042")
	earthen = true
	LapSpy_portal_icon.lap("portal_icon:1043")
	var stones: Array[Array] = []
	LapSpy_portal_icon.lap("portal_icon:1044")
	var mouth: Array[Array] = []
	LapSpy_portal_icon.lap("portal_icon:1045")
	for part: Array in MoundModel.tall_cairn(across, deep):
		LapSpy_portal_icon.lap("portal_icon:1046")
		var label: String = part[3]
		LapSpy_portal_icon.lap("portal_icon:1047")
		if label == "Doorway":
			LapSpy_portal_icon.lap("portal_icon:1048")
			mouth.append(part)
		else:
			LapSpy_portal_icon.lap("portal_icon:1050")
			stones.append(part)
	LapSpy_portal_icon.lap("portal_icon:1051")
	for part: Array in MoundModel.drawn_of("cairn|%s|%s" % [across, deep], stones):
		LapSpy_portal_icon.lap("portal_icon:1052")
		var shape: Mesh = part[0]
		LapSpy_portal_icon.lap("portal_icon:1053")
		var placed: Transform3D = part[1]
		LapSpy_portal_icon.lap("portal_icon:1054")
		var material: Material = part[2]
		LapSpy_portal_icon.lap("portal_icon:1055")
		var piece: MeshInstance3D = add_piece(shape, placed, material, "Mound")
		LapSpy_portal_icon.lap("portal_icon:1056")
		piece.set_meta("faded_material", MaterialLibrary.faded_model(material, Palette.FADE_OPACITY))
	LapSpy_portal_icon.lap("portal_icon:1057")
	for part: Array in mouth:
		LapSpy_portal_icon.lap("portal_icon:1058")
		var shape: Mesh = part[0]
		LapSpy_portal_icon.lap("portal_icon:1059")
		var placed: Transform3D = part[1]
		LapSpy_portal_icon.lap("portal_icon:1060")
		var material: Material = part[2]
		LapSpy_portal_icon.lap("portal_icon:1061")
		add_piece(shape, placed, material, "Doorway")

func build_barrow(across: float, deep: float, look: Dictionary, record: Dictionary = {}) -> void:
	LapSpy_portal_icon.lap("portal_icon:1064")
	var ground: Dictionary = ground_of(record, look)
	LapSpy_portal_icon.lap("portal_icon:1065")
	if not bool(ground["land"]):
		LapSpy_portal_icon.lap("portal_icon:1066")
		build_door(across, deep, look)
		LapSpy_portal_icon.lap("portal_icon:1067")
		return
	LapSpy_portal_icon.lap("portal_icon:1068")
	var shape: Dictionary = barrow_shape(across, deep, float(ground["low"]))
	LapSpy_portal_icon.lap("portal_icon:1069")
	earthen = true
	LapSpy_portal_icon.lap("portal_icon:1070")
	var radius: float = shape["radius"]
	LapSpy_portal_icon.lap("portal_icon:1071")
	var sink: float = shape["sink"]
	LapSpy_portal_icon.lap("portal_icon:1072")
	var door_high: float = shape["door_high"]
	LapSpy_portal_icon.lap("portal_icon:1073")
	var door_wide: float = shape["door_wide"]
	LapSpy_portal_icon.lap("portal_icon:1074")
	var face: float = shape["face"]
	LapSpy_portal_icon.lap("portal_icon:1075")
	var cut: float = shape["cut"]
	LapSpy_portal_icon.lap("portal_icon:1076")
	var material := RoomAttach.ground_material(null, {"ground_color": ground["tint"], "terrain_type": int(ground["type"]),
		"map_origin": ground["origin"]})
	LapSpy_portal_icon.lap("portal_icon:1078")
	var mound: MeshInstance3D = add_piece(mound_mesh(shape), Transform3D.IDENTITY, material, "Mound")
	LapSpy_portal_icon.lap("portal_icon:1079")
	mound.set_meta("faded_material", MaterialLibrary.faded_model(Palette.shade(null, ground["tint"], 1.0, 0.0, Palette.DETAIL_NONE), Palette.FADE_OPACITY))
	LapSpy_portal_icon.lap("portal_icon:1080")
	var tint: Color = look.get("tint", Palette.COUNTRY)
	LapSpy_portal_icon.lap("portal_icon:1081")
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	LapSpy_portal_icon.lap("portal_icon:1082")
	var stone: ShaderMaterial = Palette.shade(null, tint * BARROW_STONE, saturation, 0.0, Palette.DETAIL_ROCK)
	LapSpy_portal_icon.lap("portal_icon:1083")
	var hollow := ShapeLibrary.make_box(Vector3(door_wide, door_high, 1.4))
	LapSpy_portal_icon.lap("portal_icon:1084")
	add_piece(hollow, Transform3D(Basis(), Vector3(0.0, door_high * 0.5, face - 0.15 + 0.7)),
		OpeningDark.volume(hollow, Vector3.BACK, tint * BARROW_STONE), "Doorway")
	LapSpy_portal_icon.lap("portal_icon:1086")
	for end: float in [-1.0, 1.0]:
		LapSpy_portal_icon.lap("portal_icon:1087")
		var jamb := ShapeLibrary.make_box(Vector3(BARROW_JAMB, door_high + 0.15, 0.9))
		LapSpy_portal_icon.lap("portal_icon:1088")
		add_piece(jamb, Transform3D(Basis(Vector3.UP, end * 0.04), Vector3(end * (door_wide + BARROW_JAMB) * 0.5, (door_high + 0.15) * 0.5 - 0.05,
			face - 0.05)), stone, "Jamb")
	LapSpy_portal_icon.lap("portal_icon:1090")
	var lintel := ShapeLibrary.make_box(Vector3(door_wide + BARROW_JAMB * 2.0 + 0.5, 0.6, 1.3))
	LapSpy_portal_icon.lap("portal_icon:1091")
	add_piece(lintel, Transform3D(Basis(Vector3.FORWARD, 0.03), Vector3(0.0, door_high + 0.4, face + 0.05)), stone, "Capstone")
	LapSpy_portal_icon.lap("portal_icon:1092")
	var foot: float = -radius * float(shape["foot"])
	LapSpy_portal_icon.lap("portal_icon:1093")
	var z: float = face
	LapSpy_portal_icon.lap("portal_icon:1094")
	var k: int = 0
	LapSpy_portal_icon.lap("portal_icon:1095")
	while z > foot + 0.3:
		LapSpy_portal_icon.lap("portal_icon:1096")
		var length: float = minf(BARROW_WALL_STONE, z - foot)
		LapSpy_portal_icon.lap("portal_icon:1097")
		var middle: float = z - length * 0.5
		LapSpy_portal_icon.lap("portal_icon:1098")
		for end: float in [-1.0, 1.0]:
			LapSpy_portal_icon.lap("portal_icon:1099")
			var x: float = end * (cut - BARROW_WALL * 0.5)
			LapSpy_portal_icon.lap("portal_icon:1100")
			var inner: float = mound_height(shape, Vector2(end * cut, z)) + 0.1
			LapSpy_portal_icon.lap("portal_icon:1101")
			var outer: float = mound_height(shape, Vector2(end * cut, z - length)) + 0.1
			LapSpy_portal_icon.lap("portal_icon:1102")
			if maxf(inner, outer) < 0.15:
				LapSpy_portal_icon.lap("portal_icon:1103")
				continue
			LapSpy_portal_icon.lap("portal_icon:1104")
			var tilt: float = atan2(inner - outer, length)
			LapSpy_portal_icon.lap("portal_icon:1105")
			var tall: float = (inner + outer) * 0.5 + sink + length * 0.5 * absf(sin(tilt))
			LapSpy_portal_icon.lap("portal_icon:1106")
			var block := ShapeLibrary.make_box(Vector3(BARROW_WALL, tall, length / cos(tilt) - 0.08))
			LapSpy_portal_icon.lap("portal_icon:1107")
			var top := Vector3(x, (inner + outer) * 0.5, middle)
			LapSpy_portal_icon.lap("portal_icon:1108")
			var turn := Basis(Vector3.UP, (float((k * 7 + int(end + 1.0)) % 5) - 2.0) * 0.015) * Basis(Vector3.RIGHT, -tilt)
			LapSpy_portal_icon.lap("portal_icon:1109")
			add_piece(block, Transform3D(turn, top - turn * Vector3(0.0, tall * 0.5, 0.0)), stone, "Passage")
		LapSpy_portal_icon.lap("portal_icon:1110")
		z -= length
		LapSpy_portal_icon.lap("portal_icon:1111")
		k += 1
	LapSpy_portal_icon.lap("portal_icon:1112")
	var ring: float = radius * float(shape["foot"]) + 0.25
	LapSpy_portal_icon.lap("portal_icon:1113")
	var count: int = maxi(8, roundi(TAU * ring / BARROW_KERB_STEP))
	LapSpy_portal_icon.lap("portal_icon:1114")
	var rock: Mesh = NatureMeshes.mesh("rock_small_a")
	LapSpy_portal_icon.lap("portal_icon:1115")
	for i: int in range(count):
		LapSpy_portal_icon.lap("portal_icon:1116")
		var angle: float = TAU * (i + 0.5) / count
		LapSpy_portal_icon.lap("portal_icon:1117")
		var at := Vector3(sin(angle) * ring, 0.0, -cos(angle) * ring)
		LapSpy_portal_icon.lap("portal_icon:1118")
		if at.z < 0.0 and absf(at.x) < cut + 1.2:
			LapSpy_portal_icon.lap("portal_icon:1119")
			continue
		LapSpy_portal_icon.lap("portal_icon:1120")
		var size: float = 1.2 + float((i * 5) % 4) * 0.13
		LapSpy_portal_icon.lap("portal_icon:1121")
		var turn := Basis(Vector3.UP, -angle + float(i % 3) * 0.3)
		LapSpy_portal_icon.lap("portal_icon:1122")
		if rock != null:
			LapSpy_portal_icon.lap("portal_icon:1123")
			var s: float = size / NatureKit.width_of("rock_small_a")
			LapSpy_portal_icon.lap("portal_icon:1124")
			add_piece(rock, Transform3D(turn * Basis.from_scale(Vector3(s, s * 1.3, s * 0.8)), at + Vector3.DOWN * 0.1),
				Palette.shade(rock.surface_get_material(0) as StandardMaterial3D, tint * BARROW_ROCK, saturation, 0.0, Palette.DETAIL_ROCK), "Kerb")
		else:
			LapSpy_portal_icon.lap("portal_icon:1127")
			var block := ShapeLibrary.make_box(Vector3(size, size * 0.5, size * 0.6))
			LapSpy_portal_icon.lap("portal_icon:1128")
			add_piece(block, Transform3D(turn, at + Vector3.UP * size * 0.2), stone, "Kerb")

static func barrow_shape(across: float, deep: float, low: float = 0.0) -> Dictionary:
	LapSpy_portal_icon.lap("portal_icon:1131")
	var radius: float = minf(across, deep) * MOUND_SHARE
	LapSpy_portal_icon.lap("portal_icon:1132")
	var foot: float = radius * MOUND_FOOT
	LapSpy_portal_icon.lap("portal_icon:1133")
	var door_high: float = clampf(radius * 0.2, 1.6, BARROW_DOOR)
	LapSpy_portal_icon.lap("portal_icon:1134")
	var rise: float = maxf(foot * MOUND_RISE, door_high + 2.0)
	LapSpy_portal_icon.lap("portal_icon:1135")
	var sink: float = MOUND_SINK + clampf(-low, 0.0, rise * 0.5)
	LapSpy_portal_icon.lap("portal_icon:1136")
	var door_wide: float = door_high * 0.55
	LapSpy_portal_icon.lap("portal_icon:1137")
	var shape: Dictionary = {"radius": radius, "foot": MOUND_FOOT, "rise": rise, "sink": sink, "door_high": door_high,
		"door_wide": door_wide, "cut": door_wide * 0.5 + BARROW_JAMB + BARROW_WALL}
	LapSpy_portal_icon.lap("portal_icon:1139")
	var over: float = (door_high + 1.1 + MOUND_EASE) / (rise + MOUND_EASE)
	LapSpy_portal_icon.lap("portal_icon:1140")
	shape["face"] = -foot * sqrt(maxf(1.0 - pow(minf(over, 1.0), 1.0 / MOUND_POWER), 0.0))
	LapSpy_portal_icon.lap("portal_icon:1141")
	return shape

static func mound_height(shape: Dictionary, at: Vector2) -> float:
	LapSpy_portal_icon.lap("portal_icon:1144")
	var radius: float = shape["radius"]
	LapSpy_portal_icon.lap("portal_icon:1145")
	var foot: float = radius * float(shape["foot"])
	LapSpy_portal_icon.lap("portal_icon:1146")
	var r: float = at.length()
	LapSpy_portal_icon.lap("portal_icon:1147")
	if r <= foot:
		LapSpy_portal_icon.lap("portal_icon:1148")
		var t: float = r / foot
		LapSpy_portal_icon.lap("portal_icon:1149")
		return -MOUND_EASE + (float(shape["rise"]) + MOUND_EASE) * pow(1.0 - t * t, MOUND_POWER)
	LapSpy_portal_icon.lap("portal_icon:1150")
	var u: float = clampf((r - foot) / maxf(radius - foot, 0.01), 0.0, 1.0)
	LapSpy_portal_icon.lap("portal_icon:1151")
	return -MOUND_EASE - (float(shape["sink"]) - MOUND_EASE) * u * u * (3.0 - 2.0 * u)

static func mound_mesh(shape: Dictionary) -> ArrayMesh:
	LapSpy_portal_icon.lap("portal_icon:1154")
	var radius: float = shape["radius"]
	LapSpy_portal_icon.lap("portal_icon:1155")
	var reach: float = radius + 0.2
	LapSpy_portal_icon.lap("portal_icon:1156")
	var step: float = maxf(radius / 22.0, 0.35)
	LapSpy_portal_icon.lap("portal_icon:1157")
	var face: float = shape["face"]
	LapSpy_portal_icon.lap("portal_icon:1158")
	var cut: float = shape["cut"]
	LapSpy_portal_icon.lap("portal_icon:1159")
	var bottom: float = -float(shape["sink"])
	LapSpy_portal_icon.lap("portal_icon:1160")
	var xs: Array[float] = []
	LapSpy_portal_icon.lap("portal_icon:1161")
	var zs: Array[float] = []
	LapSpy_portal_icon.lap("portal_icon:1162")
	var n: int = ceili(reach * 2.0 / step)
	LapSpy_portal_icon.lap("portal_icon:1163")
	for i: int in range(n + 1):
		LapSpy_portal_icon.lap("portal_icon:1164")
		xs.append(-reach + i * reach * 2.0 / n)
		LapSpy_portal_icon.lap("portal_icon:1165")
		zs.append(-reach + i * reach * 2.0 / n)
	LapSpy_portal_icon.lap("portal_icon:1166")
	for x: float in [-cut - 0.05, -cut, cut, cut + 0.05]:
		LapSpy_portal_icon.lap("portal_icon:1167")
		xs.append(x)
	LapSpy_portal_icon.lap("portal_icon:1168")
	for z: float in [face - 0.05, face]:
		LapSpy_portal_icon.lap("portal_icon:1169")
		zs.append(z)
	LapSpy_portal_icon.lap("portal_icon:1170")
	xs.sort()
	LapSpy_portal_icon.lap("portal_icon:1171")
	zs.sort()
	LapSpy_portal_icon.lap("portal_icon:1172")
	var tool := SurfaceTool.new()
	LapSpy_portal_icon.lap("portal_icon:1173")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_portal_icon.lap("portal_icon:1174")
	var index: Dictionary[Vector2i, int] = {}
	LapSpy_portal_icon.lap("portal_icon:1175")
	var count: int = 0
	LapSpy_portal_icon.lap("portal_icon:1176")
	for j: int in range(zs.size()):
		LapSpy_portal_icon.lap("portal_icon:1177")
		for i: int in range(xs.size()):
			LapSpy_portal_icon.lap("portal_icon:1178")
			var at := Vector2(xs[i], zs[j])
			LapSpy_portal_icon.lap("portal_icon:1179")
			var y: float = mound_height(shape, at)
			LapSpy_portal_icon.lap("portal_icon:1180")
			if at.y < face and absf(at.x) < cut + 0.01:
				LapSpy_portal_icon.lap("portal_icon:1181")
				y = bottom
			LapSpy_portal_icon.lap("portal_icon:1182")
			tool.set_uv(Vector2(at.x, at.y))
			LapSpy_portal_icon.lap("portal_icon:1183")
			tool.add_vertex(Vector3(at.x, y, at.y))
			LapSpy_portal_icon.lap("portal_icon:1184")
			index[Vector2i(i, j)] = count
			LapSpy_portal_icon.lap("portal_icon:1185")
			count += 1
	LapSpy_portal_icon.lap("portal_icon:1186")
	for j: int in range(zs.size() - 1):
		LapSpy_portal_icon.lap("portal_icon:1187")
		for i: int in range(xs.size() - 1):
			LapSpy_portal_icon.lap("portal_icon:1188")
			var closest := Vector2(minf(absf(xs[i]), absf(xs[i + 1])) if xs[i] * xs[i + 1] > 0.0 else 0.0,
				minf(absf(zs[j]), absf(zs[j + 1])) if zs[j] * zs[j + 1] > 0.0 else 0.0).length()
			LapSpy_portal_icon.lap("portal_icon:1190")
			if closest > radius:
				LapSpy_portal_icon.lap("portal_icon:1191")
				continue
			LapSpy_portal_icon.lap("portal_icon:1192")
			var a: int = index[Vector2i(i, j)]
			LapSpy_portal_icon.lap("portal_icon:1193")
			var b: int = index[Vector2i(i + 1, j)]
			LapSpy_portal_icon.lap("portal_icon:1194")
			var c: int = index[Vector2i(i + 1, j + 1)]
			LapSpy_portal_icon.lap("portal_icon:1195")
			var d: int = index[Vector2i(i, j + 1)]
			LapSpy_portal_icon.lap("portal_icon:1196")
			for corner: int in [a, b, c, a, c, d]:
				LapSpy_portal_icon.lap("portal_icon:1197")
				tool.add_index(corner)
	LapSpy_portal_icon.lap("portal_icon:1198")
	tool.generate_normals()
	LapSpy_portal_icon.lap("portal_icon:1199")
	return GpuReadback.made(tool)

func ground_of(record: Dictionary, look: Dictionary) -> Dictionary:
	LapSpy_portal_icon.lap("portal_icon:1202")
	var found: Dictionary = {"tint": Color(Vocab.ground_colour("FIELD")), "type": 0, "land": true, "origin": Vector2.ZERO, "low": 0.0}
	LapSpy_portal_icon.lap("portal_icon:1203")
	var root: Node = get_parent()
	LapSpy_portal_icon.lap("portal_icon:1204")
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	LapSpy_portal_icon.lap("portal_icon:1205")
	var overlay: MapOverlay = root.get("overlay") as MapOverlay if root != null else null
	LapSpy_portal_icon.lap("portal_icon:1206")
	var outside: String = outside_room()
	LapSpy_portal_icon.lap("portal_icon:1207")
	if catalogue == null or overlay == null or not catalogue.room_table.has(outside):
		LapSpy_portal_icon.lap("portal_icon:1208")
		found["tint"] = (look.get("tint", Palette.COUNTRY) as Color) * Color(0.6, 0.66, 0.5)
		LapSpy_portal_icon.lap("portal_icon:1209")
		return found
	LapSpy_portal_icon.lap("portal_icon:1210")
	var terrain: String = FootRead.ground_terrain(catalogue, record, outside)
	LapSpy_portal_icon.lap("portal_icon:1211")
	found["tint"] = Color(Vocab.ground_colour(terrain)) if FootRead.stated_ground(record) \
		else Color(str(overlay.resolve(catalogue, outside).get("ground_color", Vocab.ground_colour(terrain))))
	LapSpy_portal_icon.lap("portal_icon:1213")
	found["type"] = int(GroundKinds.TYPES.get(terrain, 0))
	LapSpy_portal_icon.lap("portal_icon:1214")
	found["land"] = int(found["type"]) in GroundKinds.LAND_TYPES and not BakedRooms.indoor(catalogue, outside)
	LapSpy_portal_icon.lap("portal_icon:1215")
	var layout: MapLayout = catalogue.layout
	LapSpy_portal_icon.lap("portal_icon:1216")
	var placed: Transform3D = record.get("placement", Transform3D.IDENTITY)
	LapSpy_portal_icon.lap("portal_icon:1217")
	found["origin"] = Vector2(placed.origin.x, placed.origin.z)
	LapSpy_portal_icon.lap("portal_icon:1218")
	if bool(record.get("inside", true)) or not layout.has_land() or StringName(str(record.get("parent", MapLayout.WORLD))) != MapLayout.WORLD:
		LapSpy_portal_icon.lap("portal_icon:1219")
		return found
	LapSpy_portal_icon.lap("portal_icon:1220")
	var half: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE) * 0.5
	LapSpy_portal_icon.lap("portal_icon:1221")
	var low: float = 0.0
	LapSpy_portal_icon.lap("portal_icon:1222")
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2.ZERO]:
		LapSpy_portal_icon.lap("portal_icon:1223")
		var at: Vector3 = placed * Vector3(corner.x * (half.x - 1.0), 0.0, corner.y * (half.y - 1.0))
		LapSpy_portal_icon.lap("portal_icon:1224")
		var cell := Vector3i(roundi(at.x / Grid.SIZE), roundi(-at.z / Grid.SIZE), 0)
		LapSpy_portal_icon.lap("portal_icon:1225")
		low = minf(low, layout.ground.at_cell(cell) - float(record.get("land", 0.0)))
	LapSpy_portal_icon.lap("portal_icon:1226")
	found["low"] = low
	LapSpy_portal_icon.lap("portal_icon:1227")
	return found

func build_stair_head(stairwell: Dictionary, look: Dictionary, place: String = "") -> void:
	LapSpy_portal_icon.lap("portal_icon:1230")
	var size: Vector2 = stairwell.get("size", Vector2(1.8, 5.0))
	LapSpy_portal_icon.lap("portal_icon:1231")
	var hole: Rect2 = stairwell.get("hole", Rect2(-size / 2.0, size))
	LapSpy_portal_icon.lap("portal_icon:1232")
	if str(stairwell.get("way", "down")) == "down" and place in NATURAL_PLACES:
		LapSpy_portal_icon.lap("portal_icon:1233")
		StoneRing.build(self, hole, look, true)
		LapSpy_portal_icon.lap("portal_icon:1234")
		return
	LapSpy_portal_icon.lap("portal_icon:1235")
	var stone: ShaderMaterial = Palette.shade(null, (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.3) * KERB_STONE,
		1.0, 0.0, Palette.DETAIL_ROCK)
	LapSpy_portal_icon.lap("portal_icon:1237")
	if str(stairwell.get("way", "down")) == "down":
		LapSpy_portal_icon.lap("portal_icon:1238")
		StoneRing.border(self, hole, stone)
		LapSpy_portal_icon.lap("portal_icon:1239")
		return
	LapSpy_portal_icon.lap("portal_icon:1240")
	if bool(stairwell.get(WayMouth.BARE_SKY, false)):
		LapSpy_portal_icon.lap("portal_icon:1241")
		set_meta(BARE_HEAD, true)
		LapSpy_portal_icon.lap("portal_icon:1242")
		return
	LapSpy_portal_icon.lap("portal_icon:1243")
	var back: float = size.y * 0.5
	LapSpy_portal_icon.lap("portal_icon:1244")
	var landing := ShapeLibrary.make_box(Vector3(size.x + 0.8, 0.3, 1.8))
	LapSpy_portal_icon.lap("portal_icon:1245")
	add_piece(landing, Transform3D(Basis(), Vector3(0.0, float(stairwell.get(HEAD_TOP, WAY_UP)) - 0.15, back - 0.7)), stone, "Landing")

const HATCH_DOOR: float = 2.2

func build_hatch(stairwell: Dictionary, look: Dictionary) -> void:
	LapSpy_portal_icon.lap("portal_icon:1250")
	var size: Vector2 = stairwell.get("size", Vector2(1.8, 1.8))
	LapSpy_portal_icon.lap("portal_icon:1251")
	var hole: Rect2 = stairwell.get("hole", Rect2(-size / 2.0, size))
	LapSpy_portal_icon.lap("portal_icon:1252")
	var wood: StandardMaterial3D = plain_material((look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.3) * LANDING_WOOD)
	LapSpy_portal_icon.lap("portal_icon:1253")
	var leaf_wood: StandardMaterial3D = plain_material((look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.3) * LANDING_WOOD * Color(0.8, 0.76, 0.72))
	LapSpy_portal_icon.lap("portal_icon:1254")
	if str(stairwell.get("way", "down")) == "down":
		LapSpy_portal_icon.lap("portal_icon:1255")
		var wide: float = clampf(hole.size.x, 1.0, 2.2)
		LapSpy_portal_icon.lap("portal_icon:1256")
		var deep: float = clampf(hole.size.y, 1.0, 2.2)
		LapSpy_portal_icon.lap("portal_icon:1257")
		var middle: Vector2 = hole.get_center()
		LapSpy_portal_icon.lap("portal_icon:1258")
		for edge: Array in [[Vector3(0.0, 0.0, -deep * 0.5), Vector3(wide + 0.3, 0.12, 0.15)], [Vector3(0.0, 0.0, deep * 0.5), Vector3(wide + 0.3, 0.12, 0.15)],
				[Vector3(-wide * 0.5, 0.0, 0.0), Vector3(0.15, 0.12, deep)], [Vector3(wide * 0.5, 0.0, 0.0), Vector3(0.15, 0.12, deep)]]:
			LapSpy_portal_icon.lap("portal_icon:1260")
			var board := ShapeLibrary.make_box(edge[1])
			LapSpy_portal_icon.lap("portal_icon:1261")
			add_piece(board, Transform3D(Basis(), Vector3(middle.x, 0.06, middle.y) + (edge[0] as Vector3)), wood, "Hatch")
		LapSpy_portal_icon.lap("portal_icon:1262")
		var leaf := ShapeLibrary.make_box(Vector3(wide, 0.08, deep))
		LapSpy_portal_icon.lap("portal_icon:1263")
		var hinge := Vector3(middle.x, 0.1, middle.y + deep * 0.5)
		LapSpy_portal_icon.lap("portal_icon:1264")
		var open := Basis(Vector3.RIGHT, deg_to_rad(-70.0))
		LapSpy_portal_icon.lap("portal_icon:1265")
		add_piece(leaf, Transform3D(open, hinge + open * Vector3(0.0, 0.0, -deep * 0.5)), leaf_wood, "HatchLeaf")
		LapSpy_portal_icon.lap("portal_icon:1266")
		return
	LapSpy_portal_icon.lap("portal_icon:1267")
	var across: float = clampf(size.x, 1.0, 1.6)
	LapSpy_portal_icon.lap("portal_icon:1268")
	for x: float in [-across * 0.5, across * 0.5]:
		LapSpy_portal_icon.lap("portal_icon:1269")
		var post := ShapeLibrary.make_box(Vector3(0.16, HATCH_DOOR, 0.16))
		LapSpy_portal_icon.lap("portal_icon:1270")
		add_piece(post, Transform3D(Basis(), Vector3(x, HATCH_DOOR * 0.5, 0.0)), wood, "Hatch")
	LapSpy_portal_icon.lap("portal_icon:1271")
	var lintel := ShapeLibrary.make_box(Vector3(across + 0.3, 0.16, 0.2))
	LapSpy_portal_icon.lap("portal_icon:1272")
	add_piece(lintel, Transform3D(Basis(), Vector3(0.0, HATCH_DOOR, 0.0)), wood, "Hatch")
	LapSpy_portal_icon.lap("portal_icon:1273")
	var plank := ShapeLibrary.make_box(Vector3(across - 0.12, HATCH_DOOR - 0.1, 0.06))
	LapSpy_portal_icon.lap("portal_icon:1274")
	add_piece(plank, Transform3D(Basis(), Vector3(0.0, (HATCH_DOOR - 0.1) * 0.5, 0.0)), leaf_wood, "HatchLeaf")

const NATURAL_PLACES: Array[String] = ["cave", "mine", "barrow"]

func build_shaft_rim(stairwell: Dictionary, look: Dictionary, place: String) -> void:
	LapSpy_portal_icon.lap("portal_icon:1279")
	var size: Vector2 = stairwell.get("size", Vector2(2.0, 2.0))
	LapSpy_portal_icon.lap("portal_icon:1280")
	var hole: Rect2 = stairwell.get("hole", Rect2(-size / 2.0, size))
	LapSpy_portal_icon.lap("portal_icon:1281")
	var way_kind: String = str(stairwell.get("kind", ""))
	LapSpy_portal_icon.lap("portal_icon:1282")
	var face_stuff: String = WayMouth.face_material(str(stairwell.get("material", "")))
	LapSpy_portal_icon.lap("portal_icon:1283")
	var natural: bool = (place in NATURAL_PLACES or way_kind in ["climb", "hole"]) and face_stuff != "stone"
	LapSpy_portal_icon.lap("portal_icon:1284")
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.25)
	LapSpy_portal_icon.lap("portal_icon:1285")
	if str(stairwell.get("way", "down")) == "down":
		LapSpy_portal_icon.lap("portal_icon:1286")
		if natural:
			LapSpy_portal_icon.lap("portal_icon:1287")
			StoneRing.build(self, hole, look, true)
		else:
			LapSpy_portal_icon.lap("portal_icon:1289")
			StoneRing.border(self, hole, Palette.shade(null, tint * KERB_STONE, 1.0, 0.0, Palette.DETAIL_ROCK))
		LapSpy_portal_icon.lap("portal_icon:1290")
		return
	LapSpy_portal_icon.lap("portal_icon:1291")
	var reach: Vector2 = landing_reach(size)
	LapSpy_portal_icon.lap("portal_icon:1292")
	if WayMouth.rim_tree(way_kind, stairwell):
		LapSpy_portal_icon.lap("portal_icon:1293")
		if not build_tree_model_rim(stairwell, look):
			LapSpy_portal_icon.lap("portal_icon:1294")
			build_tree_rim(reach, look)
		LapSpy_portal_icon.lap("portal_icon:1295")
		return
	LapSpy_portal_icon.lap("portal_icon:1296")
	var rock: bool = WayMouth.rim_rock(way_kind, stairwell)
	LapSpy_portal_icon.lap("portal_icon:1297")
	var wooden: bool = not rock or face_stuff == "wood"
	LapSpy_portal_icon.lap("portal_icon:1298")
	if rock and not wooden:
		LapSpy_portal_icon.lap("portal_icon:1299")
		var mass := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
		LapSpy_portal_icon.lap("portal_icon:1300")
		mass.rock_mass(Rect2(-reach / 2.0, reach), LANDING_TOP, face_stuff)
		LapSpy_portal_icon.lap("portal_icon:1301")
		mass.mass_holds(Rect2(-reach / 2.0, reach), LANDING_TOP, face_stuff)
		LapSpy_portal_icon.lap("portal_icon:1302")
		var stuff: String = WayMaterial.STONE if face_stuff == "stone" else WayMaterial.ROCK
		LapSpy_portal_icon.lap("portal_icon:1303")
		add_piece(mass.plain_mesh(), Transform3D(), WayMaterial.plain(look.get("tint", Palette.COUNTRY) as Color, stuff), "RockFace")
		LapSpy_portal_icon.lap("portal_icon:1304")
		return
	LapSpy_portal_icon.lap("portal_icon:1305")
	if not rock and bool(stairwell.get(WayMouth.BARE_SKY, false)):
		LapSpy_portal_icon.lap("portal_icon:1306")
		set_meta(BARE_HEAD, true)
		LapSpy_portal_icon.lap("portal_icon:1307")
		return
	LapSpy_portal_icon.lap("portal_icon:1308")
	var material: ShaderMaterial = Palette.shade(null, tint * LANDING_WOOD, 1.0, 0.0, Palette.DETAIL_TIMBER)
	LapSpy_portal_icon.lap("portal_icon:1309")
	var over: float = 0.0 if rock else float(stairwell.get(HEAD_TOP, WAY_UP)) - WAY_UP
	LapSpy_portal_icon.lap("portal_icon:1310")
	var landing := ShapeLibrary.make_box(Vector3(reach.x, LANDING_THICK, reach.y))
	LapSpy_portal_icon.lap("portal_icon:1311")
	add_piece(landing, Transform3D(Basis(), Vector3(0.0, LANDING_TOP + over - LANDING_THICK * 0.5, 0.0)), material, "Landing")
	LapSpy_portal_icon.lap("portal_icon:1312")
	if rock:
		LapSpy_portal_icon.lap("portal_icon:1313")
		var face := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
		LapSpy_portal_icon.lap("portal_icon:1314")
		face.rock_face(Vector3(0.0, 0.0, size.y / 2.0), size.x - 0.2, LANDING_TOP - LANDING_THICK * 0.5, face_stuff)
		LapSpy_portal_icon.lap("portal_icon:1315")
		var mesh: ArrayMesh = face.timber_mesh() if face.timber_mesh() != null else face.plain_mesh()
		LapSpy_portal_icon.lap("portal_icon:1316")
		add_piece(mesh, Transform3D(), material, "RockFace")
		LapSpy_portal_icon.lap("portal_icon:1317")
		return
	LapSpy_portal_icon.lap("portal_icon:1318")
	for rail: Array in [[Vector3(reach.x, 0.12, 0.12), Vector3(0.0, WAY_UP + 0.75, reach.y * 0.5)],
			[Vector3(0.12, 0.12, reach.y), Vector3(-reach.x * 0.5, WAY_UP + 0.75, 0.0)],
			[Vector3(0.12, 0.12, reach.y), Vector3(reach.x * 0.5, WAY_UP + 0.75, 0.0)]]:
		LapSpy_portal_icon.lap("portal_icon:1321")
		var bar := ShapeLibrary.make_box(rail[0])
		LapSpy_portal_icon.lap("portal_icon:1322")
		add_piece(bar, Transform3D(Basis(), (rail[1] as Vector3) + Vector3(0.0, over, 0.0)), material, "Rail")

static func leaf_veil(solid: Material) -> ShaderMaterial:
	LapSpy_portal_icon.lap("portal_icon:1325")
	var veil := solid.duplicate() as ShaderMaterial
	LapSpy_portal_icon.lap("portal_icon:1326")
	veil.set_shader_parameter("veil", 1.0 - FADE_OPACITY)
	LapSpy_portal_icon.lap("portal_icon:1327")
	return veil

func build_tree_model_rim(stairwell: Dictionary, look: Dictionary) -> bool:
	LapSpy_portal_icon.lap("portal_icon:1330")
	var platform: float = float(stairwell.get(WayMouth.TREE_PLATFORM, 0.0))
	LapSpy_portal_icon.lap("portal_icon:1331")
	var mesh: Mesh = RoomTrees.model_mesh(WayMouth.tree_model_of(stairwell), platform)
	LapSpy_portal_icon.lap("portal_icon:1332")
	if mesh == null:
		LapSpy_portal_icon.lap("portal_icon:1333")
		return false
	LapSpy_portal_icon.lap("portal_icon:1334")
	var pose := RoomTrees.model_placed(mesh, 0.0, LANDING_TOP, platform, 0.0)
	LapSpy_portal_icon.lap("portal_icon:1335")
	var tint: Color = look.get("tint", Palette.COUNTRY)
	LapSpy_portal_icon.lap("portal_icon:1336")
	var saturation := float(look.get("saturation", Palette.SATURATION))
	LapSpy_portal_icon.lap("portal_icon:1337")
	if mesh.has_meta(Palette.CANOPY_CUTOUT) and mesh is ArrayMesh:
		LapSpy_portal_icon.lap("portal_icon:1338")
		var parts := RoomTrees.PlatformOak.parts(mesh as ArrayMesh)
		LapSpy_portal_icon.lap("portal_icon:1339")
		for surface: int in range(parts.size()):
			LapSpy_portal_icon.lap("portal_icon:1340")
			var solid := RoomTrees.model_material(mesh, surface, tint, saturation)
			LapSpy_portal_icon.lap("portal_icon:1341")
			var part := add_piece(parts[surface], pose, solid, RoomTrees.MODEL_NODE)
			LapSpy_portal_icon.lap("portal_icon:1342")
			if surface == RoomTrees.PlatformOak.LEAVES:
				LapSpy_portal_icon.lap("portal_icon:1343")
				part.set_meta("faded_material", leaf_veil(solid))
	else:
		LapSpy_portal_icon.lap("portal_icon:1345")
		add_piece(mesh, pose, RoomTrees.model_shade(mesh, 0, tint, saturation), RoomTrees.MODEL_NODE)
	LapSpy_portal_icon.lap("portal_icon:1346")
	return true

func build_tree_rim(reach: Vector2, look: Dictionary) -> void:
	LapSpy_portal_icon.lap("portal_icon:1349")
	var tree := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	LapSpy_portal_icon.lap("portal_icon:1350")
	var deck: float = LANDING_TOP - LANDING_THICK
	LapSpy_portal_icon.lap("portal_icon:1351")
	tree.trunk(Vector3(TREE_FOOT.x, 0.0, TREE_FOOT.y), deck + TREE_CROWN, TREE_GIRTH, 1.0, TREE_REACH)
	LapSpy_portal_icon.lap("portal_icon:1352")
	var top := Vector3(TREE_FOOT.x, deck - TREE_FORK, TREE_FOOT.y)
	LapSpy_portal_icon.lap("portal_icon:1353")
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
		LapSpy_portal_icon.lap("portal_icon:1354")
		var under := Vector3(corner.x * reach.x * 0.38, deck - 0.12, corner.y * reach.y * 0.38)
		LapSpy_portal_icon.lap("portal_icon:1355")
		tree.tube(top, under, TREE_BOUGH, TREE_BOUGH * 0.55, "bark", 6)
		LapSpy_portal_icon.lap("portal_icon:1356")
		var above := Vector3(TREE_FOOT.x, deck + 0.3, TREE_FOOT.y)
		LapSpy_portal_icon.lap("portal_icon:1357")
		tree.tube(above, above + Vector3(corner.x * reach.x * 0.45, TREE_CROWN * 1.6, -corner.y * reach.y * 0.45), TREE_BOUGH * 0.8, TREE_BOUGH * 0.3, "bark", 5)
	LapSpy_portal_icon.lap("portal_icon:1358")
	add_piece(tree.timber_mesh(), Transform3D(), WayMaterial.plain(look.get("tint", Palette.COUNTRY) as Color, WayMaterial.TIMBER), "Trunk")
	LapSpy_portal_icon.lap("portal_icon:1359")
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.25)
	LapSpy_portal_icon.lap("portal_icon:1360")
	var landing := ShapeLibrary.make_box(Vector3(reach.x, LANDING_THICK, reach.y))
	LapSpy_portal_icon.lap("portal_icon:1361")
	add_piece(landing, Transform3D(Basis(), Vector3(0.0, LANDING_TOP - LANDING_THICK * 0.5, 0.0)),
		Palette.shade(null, tint * LANDING_WOOD, 1.0, 0.0, Palette.DETAIL_TIMBER), "Landing")

static func landing_reach(size: Vector2) -> Vector2:
	LapSpy_portal_icon.lap("portal_icon:1365")
	return size + Vector2(LANDING_MARGIN, LANDING_MARGIN)

func add_door(at: Vector3, tint: Color, opening: Dictionary = {}, wide: float = 1.0) -> void:
	LapSpy_portal_icon.lap("portal_icon:1368")
	var mesh: Mesh = NatureMeshes.mesh("tower_door")
	LapSpy_portal_icon.lap("portal_icon:1369")
	if mesh == null:
		LapSpy_portal_icon.lap("portal_icon:1370")
		return
	LapSpy_portal_icon.lap("portal_icon:1371")
	var stretch: float = DOOR_HEIGHT / NatureKit.height_of("tower_door")
	LapSpy_portal_icon.lap("portal_icon:1372")
	var scale := Vector3.ONE * stretch
	LapSpy_portal_icon.lap("portal_icon:1373")
	var bounds: AABB = mesh.get_aabb()
	LapSpy_portal_icon.lap("portal_icon:1374")
	if not opening.is_empty() and bounds.size.z > 0.0 and bounds.size.y > 0.0:
		LapSpy_portal_icon.lap("portal_icon:1375")
		scale = Vector3(stretch, float(opening["height"]) / bounds.size.y, float(opening["width"]) * wide / bounds.size.z)
	LapSpy_portal_icon.lap("portal_icon:1376")
	add_piece(mesh, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(scale), at),
		Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, tint * Color(0.72, 0.6, 0.48), 0.35), "Door")

func kit_material(mesh: Mesh, look: Dictionary) -> ShaderMaterial:
	LapSpy_portal_icon.lap("portal_icon:1380")
	return Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, look.get("tint", Palette.COUNTRY),
		float(look.get("saturation", Palette.SATURATION)))

static func plain_material(tint: Color) -> StandardMaterial3D:
	LapSpy_portal_icon.lap("portal_icon:1384")
	return MaterialLibrary.standard(tint, 0.95)

func drop_piece(piece: MeshInstance3D) -> void:
	LapSpy_portal_icon.lap("portal_icon:1387")
	pieces.erase(piece)

func add_piece(mesh: Mesh, placement: Transform3D, material: Material, label: String) -> MeshInstance3D:
	LapSpy_portal_icon.lap("portal_icon:1390")
	var view := MeshInstance3D.new()
	LapSpy_portal_icon.lap("portal_icon:1391")
	view.name = label
	LapSpy_portal_icon.lap("portal_icon:1392")
	view.mesh = mesh
	LapSpy_portal_icon.lap("portal_icon:1393")
	view.transform = placement
	LapSpy_portal_icon.lap("portal_icon:1394")
	view.material_override = material
	LapSpy_portal_icon.lap("portal_icon:1395")
	view.set_meta("opaque_material", material)
	LapSpy_portal_icon.lap("portal_icon:1396")
	view.set_meta("label", label)
	LapSpy_portal_icon.lap("portal_icon:1397")
	add_child(view)
	LapSpy_portal_icon.lap("portal_icon:1398")
	pieces.append(view)
	LapSpy_portal_icon.lap("portal_icon:1399")
	if faded:
		LapSpy_portal_icon.lap("portal_icon:1400")
		PieceSurfaces.fade(view, PieceSurfaces.IN_WAY, true, look_in_way)
	LapSpy_portal_icon.lap("portal_icon:1401")
	return view

func add_skin(mesh: Mesh, placement: Transform3D, label: String) -> MeshInstance3D:
	LapSpy_portal_icon.lap("portal_icon:1404")
	if model_coats.is_empty():
		LapSpy_portal_icon.lap("portal_icon:1405")
		return null
	LapSpy_portal_icon.lap("portal_icon:1406")
	var piece: MeshInstance3D = add_piece(mesh, placement, model_coats[0], label)
	LapSpy_portal_icon.lap("portal_icon:1407")
	piece.set_meta("faded_material", model_coats[1])
	LapSpy_portal_icon.lap("portal_icon:1408")
	return piece

func refresh_extent() -> void:
	LapSpy_portal_icon.lap("portal_icon:1411")
	extent = AABB()
	LapSpy_portal_icon.lap("portal_icon:1412")
	for piece: MeshInstance3D in pieces:
		LapSpy_portal_icon.lap("portal_icon:1413")
		var box: AABB = piece.transform * piece.mesh.get_aabb()
		LapSpy_portal_icon.lap("portal_icon:1414")
		extent = box if extent.size == Vector3.ZERO else extent.merge(box)

func set_faded(value: bool) -> void:
	LapSpy_portal_icon.lap("portal_icon:1417")
	if value == faded:
		LapSpy_portal_icon.lap("portal_icon:1418")
		return
	LapSpy_portal_icon.lap("portal_icon:1419")
	faded = value
	LapSpy_portal_icon.lap("portal_icon:1420")
	if shell_panes != null:
		LapSpy_portal_icon.lap("portal_icon:1421")
		shell_panes.visible = not value
	LapSpy_portal_icon.lap("portal_icon:1422")
	show_glows()
	LapSpy_portal_icon.lap("portal_icon:1423")
	for piece: MeshInstance3D in pieces:
		LapSpy_portal_icon.lap("portal_icon:1424")
		PieceSurfaces.fade(piece, PieceSurfaces.IN_WAY, value, look_in_way)

func look_in_way(material: Material, piece: GeometryInstance3D) -> Material:
	LapSpy_portal_icon.lap("portal_icon:1427")
	if piece.has_meta("faded_material"):
		LapSpy_portal_icon.lap("portal_icon:1428")
		return piece.get_meta("faded_material") as Material
	LapSpy_portal_icon.lap("portal_icon:1429")
	return MaterialLibrary.faded_model(material, FADE_OPACITY)

func show_glows() -> void:
	LapSpy_portal_icon.lap("portal_icon:1432")
	for glow: GeometryInstance3D in glows:
		LapSpy_portal_icon.lap("portal_icon:1433")
		glow.visible = not faded and not unlit

func blocks(from: Vector3, to: Vector3) -> bool:
	LapSpy_portal_icon.lap("portal_icon:1436")
	return not pieces.is_empty() and SightCone.Model.blocks(pieces, extent, global_transform, from, to)
