class_name WayObject
extends Node3D
const LapSpy_way_object = preload("res://tools/lap_spy.gd")

const COVER: String = "cover"
const LEAF: String = "leaf"
const NOTHING: String = "none"
const MARKER: String = "marker"
const WALLED: String = "walled"
const MARKER_NODE: String = "WayMarker"
const COVER_WHOLE: float = 0.75
const COVER_NODE: String = "WayCover"
const LEAF_NODE: String = "WayLeaf"
const LEAF_KIND: StringName = &"leaf"
const LEAF_FOUND: StringName = &"found"
const FRAME_NODE: String = "WayFrame"
const SUPPORT_NODE: String = "WaySupport"
const HOLDER: String = "Ways"
const LEAF_DEPTH: float = 0.12
const DRAWER: String = "way_object"
const GATE_LEAVES: Array[String] = ["field_gate", "timber_gate", "palisade_gate"]
const SOFT_LEAVES: Array[String] = ["cloth", "curtain", "growth", "thicket"]
const GROWTH_LEAVES: Array[String] = ["thicket", "branches", "burrow"]
const TIMBER: Color = Color(0.36, 0.24, 0.14)
const SUPPORT_THICKNESS: float = 0.30
const SUPPORT_CLEARANCE: float = 0.005
const SUPPORT_BEAM_SPAN: float = 1.1
const SUPPORT_BEAM_HEIGHT: float = 1.0 / 3.0

var row: Dictionary = {}
var face: String = "a"
var shown: String = ""
var made: int = 0
var label: Label3D = null
var held_open: bool = false
var held_from: String = ""
var over_wall: String = ""
var kept_back: bool = false
var support_kept: bool = false
var standing_in: bool = false

var _whole: Dictionary[MeshInstance3D, Mesh] = {}
var _catalogue: MapCatalogue = null
var hung_over: MapOverlay = null
var _doors: Node = null
var _watched: PackedStringArray = []
var _discovery: DiscoveryPolicy = null
var _baked: Dictionary = {}
var _stood: Transform3D = Transform3D.IDENTITY
var _warned: bool = false

const GROUP: StringName = &"way_objects"
const DOORS_GROUP: StringName = &"way_doors"

static func use_doors(doors: Node) -> void:
	LapSpy_way_object.lap("way_object:55")
	doors.add_to_group(DOORS_GROUP)
	LapSpy_way_object.lap("way_object:56")
	if not doors.is_inside_tree():
		LapSpy_way_object.lap("way_object:57")
		return
	LapSpy_way_object.lap("way_object:58")
	for node: Node in doors.get_tree().get_nodes_in_group(GROUP):
		LapSpy_way_object.lap("way_object:59")
		var way: WayObject = node as WayObject
		LapSpy_way_object.lap("way_object:60")
		if way != null:
			LapSpy_way_object.lap("way_object:61")
			way.follow_doors(doors)

static func doors_in(tree: SceneTree) -> Node:
	LapSpy_way_object.lap("way_object:64")
	return tree.get_first_node_in_group(DOORS_GROUP)

func follow_doors(doors: Node) -> void:
	LapSpy_way_object.lap("way_object:67")
	if _doors != doors:
		LapSpy_way_object.lap("way_object:68")
		follow(_catalogue, doors, _discovery)

func _enter_tree() -> void:
	LapSpy_way_object.lap("way_object:71")
	add_to_group(GROUP)
	LapSpy_way_object.lap("way_object:72")
	add_to_group(key_group())
	LapSpy_way_object.lap("way_object:73")
	var doors: Node = doors_in(get_tree())
	LapSpy_way_object.lap("way_object:74")
	if _catalogue != null and doors != null:
		LapSpy_way_object.lap("way_object:75")
		follow_doors(doors)
	LapSpy_way_object.lap("way_object:76")
	if WaySeat.waits(row, face):
		LapSpy_way_object.lap("way_object:77")
		settle.call_deferred()
	LapSpy_way_object.lap("way_object:78")
	meet_knob.call_deferred()
	LapSpy_way_object.lap("way_object:79")
	announce(true)

func _exit_tree() -> void:
	LapSpy_way_object.lap("way_object:82")
	announce(false)

func key_group() -> StringName:
	LapSpy_way_object.lap("way_object:85")
	return StringName("way_faces_%s" % row.get("key"))

func meet_knob() -> void:
	LapSpy_way_object.lap("way_object:88")
	if _catalogue == null or CaveMouth.knob_of(self, own_face()) == null:
		LapSpy_way_object.lap("way_object:89")
		return
	LapSpy_way_object.lap("way_object:90")
	shown = ""
	LapSpy_way_object.lap("way_object:91")
	refresh()

func own_face() -> Dictionary:
	LapSpy_way_object.lap("way_object:94")
	return TypedRead.dict(TypedRead.dict(row, "faces"), face)

func _notification(what: int) -> void:
	LapSpy_way_object.lap("way_object:97")
	if what == NOTIFICATION_PREDELETE:
		LapSpy_way_object.lap("way_object:98")
		unwatch()

func unwatch() -> void:
	LapSpy_way_object.lap("way_object:101")
	if _doors != null and is_instance_valid(_doors) and not _watched.is_empty():
		LapSpy_way_object.lap("way_object:102")
		_doors.call(&"unwatch", self, _watched)
	LapSpy_way_object.lap("way_object:103")
	_watched = PackedStringArray()

func door_sides() -> Array[Dictionary]:
	LapSpy_way_object.lap("way_object:106")
	var out: Array[Dictionary] = []
	LapSpy_way_object.lap("way_object:107")
	for f: String in faces():
		LapSpy_way_object.lap("way_object:108")
		out.append(TypedRead.dict(TypedRead.dict(row, "faces"), f))
	LapSpy_way_object.lap("way_object:109")
	var behind := TypedRead.dict(TypedRead.dict(TypedRead.dict(row, "faces"), face), "follows")
	LapSpy_way_object.lap("way_object:110")
	if not behind.is_empty():
		LapSpy_way_object.lap("way_object:111")
		out.append(behind)
	LapSpy_way_object.lap("way_object:112")
	return out

func door_keys() -> PackedStringArray:
	LapSpy_way_object.lap("way_object:115")
	var keys := PackedStringArray()
	LapSpy_way_object.lap("way_object:116")
	if _doors == null or not _doors.has_method(&"key_of"):
		LapSpy_way_object.lap("way_object:117")
		return keys
	LapSpy_way_object.lap("way_object:118")
	for side: Dictionary in door_sides():
		LapSpy_way_object.lap("way_object:119")
		var key: String = str(_doors.call(&"key_of", _catalogue, TypedRead.text(side, "room")))
		LapSpy_way_object.lap("way_object:120")
		if not key.is_empty() and not key in keys:
			LapSpy_way_object.lap("way_object:121")
			keys.append(key)
	LapSpy_way_object.lap("way_object:122")
	return keys

const KIT_DOORS: String = "kit:"

static func model_space(row_in: Dictionary) -> String:
	LapSpy_way_object.lap("way_object:127")
	var drawer: String = str(row_in.get("drawer", ""))
	LapSpy_way_object.lap("way_object:128")
	if drawer.begins_with("model:gem:"):
		LapSpy_way_object.lap("way_object:129")
		return drawer.trim_prefix("model:gem:")
	LapSpy_way_object.lap("way_object:130")
	if drawer.begins_with("model:"):
		LapSpy_way_object.lap("way_object:131")
		return drawer.trim_prefix("model:")
	LapSpy_way_object.lap("way_object:132")
	return ""

static func draws_face(row_in: Dictionary, f: String) -> bool:
	LapSpy_way_object.lap("way_object:135")
	return seats_face(row_in, f) or closes_wall(row_in, f)

static func closes_wall(row_in: Dictionary, f: String) -> bool:
	LapSpy_way_object.lap("way_object:138")
	var side := TypedRead.dict(TypedRead.dict(row_in, "faces"), f)
	LapSpy_way_object.lap("way_object:139")
	return covered(row_in, f) and not WayRecords.unseen(side) and not TypedRead.flag(side, "falls") and TypedRead.text(TypedRead.dict(side, "cover"), "of") != LEAF

static func seats_face(row_in: Dictionary, f: String) -> bool:
	LapSpy_way_object.lap("way_object:142")
	var faces: Dictionary = row_in.get("faces", {}) if row_in.get("faces") is Dictionary else {}
	LapSpy_way_object.lap("way_object:143")
	if not faces.has(f) or bool((faces[f] as Dictionary).get("falls", false)) or WayRecords.unseen(faces[f]):
		LapSpy_way_object.lap("way_object:144")
		return false
	LapSpy_way_object.lap("way_object:145")
	if str(row_in.get("drawer", "")) == DRAWER:
		LapSpy_way_object.lap("way_object:146")
		return true
	LapSpy_way_object.lap("way_object:147")
	var space: String = model_space(row_in)
	LapSpy_way_object.lap("way_object:148")
	if space.is_empty():
		LapSpy_way_object.lap("way_object:149")
		return false
	LapSpy_way_object.lap("way_object:150")
	if frames_of(row_in).size() > 1:
		LapSpy_way_object.lap("way_object:151")
		return TypedRead.text(TypedRead.dict(faces, f), "frame") == space or WaySeat.hangs(TypedRead.dict(faces, f))
	LapSpy_way_object.lap("way_object:152")
	return WayRecords.shuts(row_in) and not space.begins_with(KIT_DOORS) and f != model_face(row_in)

const APART: String = "apart"

static func placed(catalogue: MapCatalogue, row_in: Dictionary) -> Dictionary:
	LapSpy_way_object.lap("way_object:157")
	return standing_apart(row_in, apart_faces(catalogue, row_in))

static func apart_faces(catalogue: MapCatalogue, row_in: Dictionary) -> Array:
	LapSpy_way_object.lap("way_object:160")
	var faces := TypedRead.dict(row_in, "faces")
	LapSpy_way_object.lap("way_object:161")
	return faces.keys().filter(func(f: String) -> bool: return WayRecords.conceals(TypedRead.dict(faces, f)) and in_built_wall(faces, f) and far_room_apart(catalogue, faces, f))

static func standing_apart(row_in: Dictionary, apart: Array) -> Dictionary:
	LapSpy_way_object.lap("way_object:164")
	var faces := TypedRead.dict(row_in, "faces")
	LapSpy_way_object.lap("way_object:165")
	if faces.keys().all(func(f: String) -> bool: return stands_apart(row_in, f) == (f in apart)):
		LapSpy_way_object.lap("way_object:166")
		return row_in
	LapSpy_way_object.lap("way_object:167")
	var local := row_in.duplicate(true)
	LapSpy_way_object.lap("way_object:168")
	for f: String in faces:
		LapSpy_way_object.lap("way_object:169")
		if f in apart:
			LapSpy_way_object.lap("way_object:170")
			local["faces"][f][APART] = true
		else:
			LapSpy_way_object.lap("way_object:172")
			(local["faces"][f] as Dictionary).erase(APART)
	LapSpy_way_object.lap("way_object:173")
	return local

func reseat() -> void:
	LapSpy_way_object.lap("way_object:176")
	var holder := get_parent() as Node3D
	LapSpy_way_object.lap("way_object:177")
	if _catalogue == null or not is_inside_tree() or (holder != null and not holder.is_visible_in_tree()):
		LapSpy_way_object.lap("way_object:178")
		return
	LapSpy_way_object.lap("way_object:179")
	var stands := stands_in_for_hinge()
	LapSpy_way_object.lap("way_object:180")
	var apart := apart_faces(_catalogue, row)
	LapSpy_way_object.lap("way_object:181")
	if stands:
		LapSpy_way_object.lap("way_object:182")
		apart.append(face)
	LapSpy_way_object.lap("way_object:183")
	var next := standing_apart(row, apart)
	LapSpy_way_object.lap("way_object:184")
	if stands == standing_in and is_same(next, row):
		LapSpy_way_object.lap("way_object:185")
		return
	LapSpy_way_object.lap("way_object:186")
	standing_in = stands
	LapSpy_way_object.lap("way_object:187")
	row = next
	LapSpy_way_object.lap("way_object:188")
	redraw()
	LapSpy_way_object.lap("way_object:189")
	var view := room_view()
	LapSpy_way_object.lap("way_object:190")
	if view != null:
		LapSpy_way_object.lap("way_object:191")
		frame_node(Placement.view_ground(view))

func hinge_frame() -> Transform3D:
	LapSpy_way_object.lap("way_object:194")
	var seat := hinge_of(row)
	LapSpy_way_object.lap("way_object:195")
	var hinge := TypedRead.dict(TypedRead.dict(row, "faces"), seat)
	LapSpy_way_object.lap("way_object:196")
	var layout := _catalogue.layout
	LapSpy_way_object.lap("way_object:197")
	var room := TypedRead.text(hinge, "room")
	LapSpy_way_object.lap("way_object:198")
	var there := window_transform(hinge, MapLayout.room_scale(layout, room)) * placed_in_city(MallornFrames.gate_of(TypedRead.text(row, "key")), seat)
	LapSpy_way_object.lap("way_object:199")
	var level := level_of(RectIndex.shape_back_of(layout, room))
	LapSpy_way_object.lap("way_object:200")
	var mouthed := mouth_seated(there.origin, hinge, mouth_of(_catalogue, hinge), layout.dims_of(room))
	LapSpy_way_object.lap("way_object:201")
	there.origin = mouthed if mouthed.is_finite() else Vector3(there.origin.x, unbuilt_floor(_catalogue, room, there.origin), there.origin.z)
	LapSpy_way_object.lap("way_object:202")
	var view := room_view()
	LapSpy_way_object.lap("way_object:203")
	var frame: StringName = view.placed_in if view != null else MapLayout.WORLD
	LapSpy_way_object.lap("way_object:204")
	var beyond := RectIndex.room_transform(layout, own_room(), frame).affine_inverse() * RectIndex.room_transform(layout, room, frame)
	LapSpy_way_object.lap("way_object:205")
	return transform.affine_inverse() * beyond * Transform3D(level * there.basis, there.origin)

static func unbuilt_floor(catalogue: MapCatalogue, id: String, local: Vector3) -> float:
	LapSpy_way_object.lap("way_object:208")
	if BakedRooms.flag(catalogue, id, "aloft"):
		LapSpy_way_object.lap("way_object:209")
		return TreeDeck.TOP
	LapSpy_way_object.lap("way_object:210")
	var roof: RoofWalk = RoofWalk.of(catalogue, id)
	LapSpy_way_object.lap("way_object:211")
	if roof != null:
		LapSpy_way_object.lap("way_object:212")
		return roof.height(local)
	LapSpy_way_object.lap("way_object:213")
	var field: CaveRoomField = CaveRoomField.of_room(catalogue, id)
	LapSpy_way_object.lap("way_object:214")
	if field != null:
		LapSpy_way_object.lap("way_object:215")
		return field.stand_at(local.x, local.z)
	LapSpy_way_object.lap("way_object:216")
	var layout: MapLayout = catalogue.layout
	LapSpy_way_object.lap("way_object:217")
	var drawn: float = layout.ground.drawn_floor(id, local)
	LapSpy_way_object.lap("way_object:218")
	var swum: float = DrawnGround.swum_over(layout.ground, id, RectIndex.room_transform(layout, id), local) if layout.ground.surfaced(id) else NAN
	LapSpy_way_object.lap("way_object:219")
	return maxf(drawn, swum) if not is_nan(swum) else drawn

static func level_of(back: Basis) -> Basis:
	LapSpy_way_object.lap("way_object:222")
	return Basis.from_scale(Vector3(back.x.x, 1.0, back.z.z))

func unstretch(back: Basis) -> void:
	LapSpy_way_object.lap("way_object:225")
	basis = level_of(back) * basis
	LapSpy_way_object.lap("way_object:226")
	var leaf := get_node_or_null(LEAF_NODE) as Node3D
	LapSpy_way_object.lap("way_object:227")
	if not standing_in or leaf == null or WayRecords.hangs_own_gate(row, face) or CaveMouth.knob_of(self, own_face()) != null:
		LapSpy_way_object.lap("way_object:228")
		return
	LapSpy_way_object.lap("way_object:229")
	var set_in: float = leaf.position.z
	LapSpy_way_object.lap("way_object:230")
	leaf.transform = hinge_frame()
	LapSpy_way_object.lap("way_object:231")
	if kept_back:
		LapSpy_way_object.lap("way_object:232")
		leaf.position.z = set_in

func holds_hinge() -> bool:
	LapSpy_way_object.lap("way_object:235")
	return face == hinge_of(row)

func shares_leaf() -> bool:
	LapSpy_way_object.lap("way_object:238")
	return TypedRead.text(row, "drawer") == DRAWER and WayRecords.shuts(row) and not DiscoveryPolicy.row_conceals(row)

func stands_in_for_hinge() -> bool:
	LapSpy_way_object.lap("way_object:241")
	var faces := TypedRead.dict(row, "faces")
	LapSpy_way_object.lap("way_object:242")
	var hinge := hinge_of(row)
	LapSpy_way_object.lap("way_object:243")
	if not shares_leaf() or holds_hinge() or not _catalogue.discovering() or not faces.has(hinge) \
			or TypedRead.dict(faces, hinge).get("frame") != TypedRead.dict(faces, face).get("frame"):
		LapSpy_way_object.lap("way_object:245")
		return false
	LapSpy_way_object.lap("way_object:246")
	return not other_faces().any(func(way: WayObject) -> bool: return way.holds_hinge() and (way.get_parent() as Node3D).is_visible_in_tree())

func other_faces() -> Array[WayObject]:
	LapSpy_way_object.lap("way_object:249")
	var out: Array[WayObject] = []
	LapSpy_way_object.lap("way_object:250")
	for node: Node in get_tree().get_nodes_in_group(key_group()):
		LapSpy_way_object.lap("way_object:251")
		var way := node as WayObject
		LapSpy_way_object.lap("way_object:252")
		if way != null and way != self and way.get_world_3d() == get_world_3d():
			LapSpy_way_object.lap("way_object:253")
			out.append(way)
	LapSpy_way_object.lap("way_object:254")
	return out

func tell_other_faces() -> void:
	LapSpy_way_object.lap("way_object:257")
	for way: WayObject in other_faces():
		LapSpy_way_object.lap("way_object:258")
		way.reseat.call_deferred()

func announce(stands: bool) -> void:
	LapSpy_way_object.lap("way_object:261")
	if not shares_leaf():
		LapSpy_way_object.lap("way_object:262")
		return
	LapSpy_way_object.lap("way_object:263")
	var holder := get_parent() as Node3D
	LapSpy_way_object.lap("way_object:264")
	var heard := tell_other_faces if holds_hinge() else reseat
	LapSpy_way_object.lap("way_object:265")
	if holder != null and stands != holder.visibility_changed.is_connected(heard):
		LapSpy_way_object.lap("way_object:266")
		if stands:
			LapSpy_way_object.lap("way_object:267")
			holder.visibility_changed.connect(heard, 0 if holds_hinge() else CONNECT_DEFERRED)
		else:
			LapSpy_way_object.lap("way_object:269")
			holder.visibility_changed.disconnect(heard)
	LapSpy_way_object.lap("way_object:270")
	if holds_hinge():
		LapSpy_way_object.lap("way_object:271")
		tell_other_faces()
	elif stands:
		LapSpy_way_object.lap("way_object:273")
		reseat.call_deferred()

static func in_built_wall(faces: Dictionary, f: String) -> bool:
	LapSpy_way_object.lap("way_object:276")
	var wall := TypedRead.text(TypedRead.dict(faces, f), "wall")
	LapSpy_way_object.lap("way_object:277")
	return wall == "kit" or wall.begins_with("course:")

static func far_room_apart(catalogue: MapCatalogue, faces: Dictionary, f: String) -> bool:
	LapSpy_way_object.lap("way_object:280")
	var face := TypedRead.dict(faces, f)
	LapSpy_way_object.lap("way_object:281")
	var side := Grid.SIDES.find(TypedRead.text(face, "dir"))
	LapSpy_way_object.lap("way_object:282")
	var room := TypedRead.text(face, "room")
	LapSpy_way_object.lap("way_object:283")
	if side < 0 or faces.size() < 2 or not catalogue.room_table.has(room):
		LapSpy_way_object.lap("way_object:284")
		return false
	LapSpy_way_object.lap("way_object:285")
	var beside: Array = catalogue.layout.beside(room, side)
	LapSpy_way_object.lap("way_object:286")
	return faces.keys().all(func(other: String) -> bool: return other == f or not beside.has(TypedRead.text(TypedRead.dict(faces, other), "room")))

static func stands_apart(row_in: Dictionary, f: String) -> bool:
	LapSpy_way_object.lap("way_object:289")
	return TypedRead.flag(TypedRead.dict(TypedRead.dict(row_in, "faces"), f), APART)

static func frames_of(row_in: Dictionary) -> Array[String]:
	LapSpy_way_object.lap("way_object:292")
	var out: Array[String] = []
	LapSpy_way_object.lap("way_object:293")
	var faces := TypedRead.dict(row_in, "faces")
	LapSpy_way_object.lap("way_object:294")
	for f: String in faces:
		LapSpy_way_object.lap("way_object:295")
		var frame := TypedRead.text(TypedRead.dict(faces, f), "frame")
		LapSpy_way_object.lap("way_object:296")
		if not frame in out:
			LapSpy_way_object.lap("way_object:297")
			out.append(frame)
	LapSpy_way_object.lap("way_object:298")
	return out

static func face_rooms(row_in: Dictionary) -> Array:
	LapSpy_way_object.lap("way_object:301")
	return TypedRead.dict(row_in, "faces").values().map(func(side: Variant) -> String: return TypedRead.text(TypedRead.dict_of(side), "room"))

static func in_planned_wall(catalogue: MapCatalogue, rooms: Array) -> bool:
	LapSpy_way_object.lap("way_object:304")
	var sockets := BuildingIndex.resolved(catalogue, "sockets")
	LapSpy_way_object.lap("way_object:305")
	return rooms.any(func(id: String) -> bool: return (sockets.get(id, Vector2.ZERO) as Vector2).y > 0.0)

static func model_face(row_in: Dictionary) -> String:
	LapSpy_way_object.lap("way_object:308")
	var space := model_space(row_in)
	LapSpy_way_object.lap("way_object:309")
	if space.is_empty():
		LapSpy_way_object.lap("way_object:310")
		return ""
	LapSpy_way_object.lap("way_object:311")
	var faces := TypedRead.dict(row_in, "faces")
	LapSpy_way_object.lap("way_object:312")
	var crosses := frames_of(row_in).size() > 1
	LapSpy_way_object.lap("way_object:313")
	var hinge := hinge_of(row_in)
	LapSpy_way_object.lap("way_object:314")
	var found := ""
	LapSpy_way_object.lap("way_object:315")
	for f: String in faces:
		LapSpy_way_object.lap("way_object:316")
		var side := TypedRead.dict(faces, f)
		LapSpy_way_object.lap("way_object:317")
		if WayRecords.unseen(side):
			LapSpy_way_object.lap("way_object:318")
			continue
		LapSpy_way_object.lap("way_object:319")
		var stands := TypedRead.text(side, "frame") != space and not WaySeat.hangs(side) if crosses else TypedRead.text(side, "wall").begins_with("model:")
		LapSpy_way_object.lap("way_object:320")
		if stands and (found.is_empty() or f == hinge):
			LapSpy_way_object.lap("way_object:321")
			found = f
	LapSpy_way_object.lap("way_object:322")
	return found

static func behind_model(row_in: Dictionary, f: String) -> bool:
	LapSpy_way_object.lap("way_object:325")
	var stood := model_face(row_in)
	LapSpy_way_object.lap("way_object:326")
	return not stood.is_empty() and stood != f and frames_of(row_in).size() == 1

static func on_model(row_in: Dictionary, f: String) -> bool:
	LapSpy_way_object.lap("way_object:329")
	if TypedRead.text(row_in, "drawer") != DRAWER or not hangs_leaf(row_in, f):
		LapSpy_way_object.lap("way_object:330")
		return false
	LapSpy_way_object.lap("way_object:331")
	var faces := TypedRead.dict(row_in, "faces")
	LapSpy_way_object.lap("way_object:332")
	var frame := TypedRead.text(TypedRead.dict(faces, f), "frame")
	LapSpy_way_object.lap("way_object:333")
	for each: String in faces:
		LapSpy_way_object.lap("way_object:334")
		var side := TypedRead.dict(faces, each)
		LapSpy_way_object.lap("way_object:335")
		if TypedRead.text(side, "frame") == frame and TypedRead.text(side, "wall").begins_with("model:"):
			LapSpy_way_object.lap("way_object:336")
			return true
	LapSpy_way_object.lap("way_object:337")
	return false

static func make(row_in: Dictionary, f: String, tall: float = 1.0) -> WayObject:
	LapSpy_way_object.lap("way_object:340")
	if not draws_face(row_in, f) and not WaySeat.waits(row_in, f):
		LapSpy_way_object.lap("way_object:341")
		return null
	LapSpy_way_object.lap("way_object:342")
	var faces: Dictionary = row_in.get("faces", {}) if row_in.get("faces") is Dictionary else {}
	LapSpy_way_object.lap("way_object:343")
	var why: String = refusal(row_in, f)
	LapSpy_way_object.lap("way_object:344")
	if not why.is_empty():
		LapSpy_way_object.lap("way_object:345")
		push_error("WayObject: way row %s %s: an unfinished bake (FIX.907, fact face.wall: bake/ways/way_records.py set_walls() never stamped it); nothing drawn"
				% [str(row_in.get("key", "")), why])
		LapSpy_way_object.lap("way_object:347")
		return null
	LapSpy_way_object.lap("way_object:348")
	var way := WayObject.new()
	LapSpy_way_object.lap("way_object:349")
	var stood := MallornFrames.gate_of(TypedRead.text(row_in, "key"))
	LapSpy_way_object.lap("way_object:350")
	way.row = city_gate(row_in, stood) if not stood.is_empty() else portal_gate(row_in, f)
	LapSpy_way_object.lap("way_object:351")
	way.face = f
	LapSpy_way_object.lap("way_object:352")
	way.name = "Way_%s_%s" % [str((faces[f] as Dictionary).get("room", "")), str((faces[f] as Dictionary).get("dir", ""))]
	LapSpy_way_object.lap("way_object:353")
	way.transform = window_transform(faces[f], tall) * placed_in_city(stood, f)
	LapSpy_way_object.lap("way_object:354")
	return way

static func city_gate(source: Dictionary, stood: Dictionary) -> Dictionary:
	LapSpy_way_object.lap("way_object:357")
	var local := source.duplicate(true)
	LapSpy_way_object.lap("way_object:358")
	TypedRead.dict(local, "leaf").merge(TypedRead.dict(stood, "leaf"), true)
	LapSpy_way_object.lap("way_object:359")
	return local

static func placed_in_city(stood: Dictionary, f: String) -> Transform3D:
	LapSpy_way_object.lap("way_object:362")
	var seat := TypedRead.dict(TypedRead.dict(stood, "seats"), f)
	LapSpy_way_object.lap("way_object:363")
	if seat.is_empty():
		LapSpy_way_object.lap("way_object:364")
		return Transform3D.IDENTITY
	LapSpy_way_object.lap("way_object:365")
	var at := MallornFrames.pair(seat["at"])
	LapSpy_way_object.lap("way_object:366")
	return Transform3D(Basis(Vector3.UP, TypedRead.num(seat, "turn")), Vector3(at.x, 0.0, at.y))

static func portal_gate(source: Dictionary, f: String) -> Dictionary:
	LapSpy_way_object.lap("way_object:369")
	if source.get("kind") != "portal" or source.get("drawer") != DRAWER or not WayRecords.shuts(source):
		LapSpy_way_object.lap("way_object:370")
		return source
	LapSpy_way_object.lap("way_object:371")
	var model := HouseKitCrown.gate_model(TypedRead.text(source, "key"))
	LapSpy_way_object.lap("way_object:372")
	var frame := TypedRead.text(model, "lift_frame")
	LapSpy_way_object.lap("way_object:373")
	if frame.is_empty() or TypedRead.dict(TypedRead.dict(source, "faces"), f).get("frame") != frame:
		LapSpy_way_object.lap("way_object:374")
		return source
	LapSpy_way_object.lap("way_object:375")
	var local := source.duplicate(true)
	LapSpy_way_object.lap("way_object:376")
	local["leaf"].merge({"kind":"portcullis", "material":"iron", "model":model, "opening":source["opening"]}, true)
	LapSpy_way_object.lap("way_object:377")
	return local

static func refusal(row_in: Dictionary, f: String = "") -> String:
	LapSpy_way_object.lap("way_object:380")
	var faces: Dictionary = row_in.get("faces", {}) if row_in.get("faces") is Dictionary else {}
	LapSpy_way_object.lap("way_object:381")
	var own: bool = str(row_in.get("drawer", "")) == DRAWER
	LapSpy_way_object.lap("way_object:382")
	for key: String in faces:
		LapSpy_way_object.lap("way_object:383")
		if not own and not f.is_empty() and key != f:
			LapSpy_way_object.lap("way_object:384")
			continue
		LapSpy_way_object.lap("way_object:385")
		if not own and f.is_empty() and not draws_face(row_in, key):
			LapSpy_way_object.lap("way_object:386")
			continue
		LapSpy_way_object.lap("way_object:387")
		var face_row: Dictionary = faces[key] if faces[key] is Dictionary else {}
		LapSpy_way_object.lap("way_object:388")
		if str(face_row.get("wall", "")).is_empty():
			LapSpy_way_object.lap("way_object:389")
			return "face %s has no wall" % key
		LapSpy_way_object.lap("way_object:390")
		var window: Dictionary = face_row.get("window", {}) if face_row.get("window") is Dictionary else {}
		LapSpy_way_object.lap("way_object:391")
		if not window.has("depth"):
			LapSpy_way_object.lap("way_object:392")
			return "face %s's window has no depth" % key
	LapSpy_way_object.lap("way_object:393")
	if not own:
		LapSpy_way_object.lap("way_object:394")
		return ""
	LapSpy_way_object.lap("way_object:395")
	var leaf: Dictionary = row_in.get("leaf", {}) if row_in.get("leaf") is Dictionary else {}
	LapSpy_way_object.lap("way_object:396")
	if not str(leaf.get("kind", "none")) in ["none", ""] and not faces.has(hinge_of(row_in)):
		LapSpy_way_object.lap("way_object:397")
		return "its leaf has no seat (leaf.hinge %s)" % [leaf.get("hinge")]
	LapSpy_way_object.lap("way_object:398")
	return ""

static func hang_all(view: Node3D, room_id: String, catalogue: MapCatalogue, overlay: MapOverlay = null) -> void:
	LapSpy_way_object.lap("way_object:401")
	if catalogue == null:
		LapSpy_way_object.lap("way_object:402")
		return
	LapSpy_way_object.lap("way_object:403")
	var holder: Node3D = null
	LapSpy_way_object.lap("way_object:404")
	var walls: Dictionary = over_walls(catalogue, overlay)
	LapSpy_way_object.lap("way_object:405")
	for pair: Array in WayRecords.sides_of(catalogue, room_id):
		LapSpy_way_object.lap("way_object:406")
		var way: WayObject = make(placed(catalogue, TypedRead.dict(WayRecords.sides(catalogue), str(pair[0]))), str(pair[1]), MapLayout.room_scale(catalogue.layout, room_id) if catalogue.layout != null else 1.0)
		LapSpy_way_object.lap("way_object:407")
		if way == null:
			LapSpy_way_object.lap("way_object:408")
			continue
		LapSpy_way_object.lap("way_object:409")
		way.over_wall = str(walls.get(str(pair[0]), ""))
		LapSpy_way_object.lap("way_object:410")
		way.hung_over = overlay
		LapSpy_way_object.lap("way_object:411")
		if holder == null:
			LapSpy_way_object.lap("way_object:412")
			holder = Node3D.new()
			LapSpy_way_object.lap("way_object:413")
			holder.name = HOLDER
			LapSpy_way_object.lap("way_object:414")
			view.add_child(holder)
		LapSpy_way_object.lap("way_object:415")
		holder.add_child(way)
		LapSpy_way_object.lap("way_object:416")
		if not way.seat_mouth(catalogue, room_id):
			LapSpy_way_object.lap("way_object:417")
			way.stand_on(Placement.view_ground(view))
		LapSpy_way_object.lap("way_object:418")
		way.frame_node(Placement.view_ground(view))
		LapSpy_way_object.lap("way_object:419")
		if view is MapRoomView:
			LapSpy_way_object.lap("way_object:420")
			way.labelled(view as MapRoomView)
		LapSpy_way_object.lap("way_object:421")
		way.follow(catalogue, doors_in(way.get_tree()) if way.is_inside_tree() else null, DiscoveryPolicy.of(catalogue))
	LapSpy_way_object.lap("way_object:422")
	if holder != null and view is MapRoomView:
		LapSpy_way_object.lap("way_object:423")
		for side: int in range(Grid.SIDES.size()):
			LapSpy_way_object.lap("way_object:424")
			InsideOnly.tag_leaves(view as MapRoomView, side)

static func hang_listed(view: MapRoomView, room_id: String, catalogue: MapCatalogue, ways: PackedStringArray) -> void:
	LapSpy_way_object.lap("way_object:427")
	var holder := Node3D.new()
	LapSpy_way_object.lap("way_object:428")
	holder.name = HOLDER
	LapSpy_way_object.lap("way_object:429")
	view.add_child(holder)
	LapSpy_way_object.lap("way_object:430")
	for listed: String in ways:
		LapSpy_way_object.lap("way_object:431")
		var way := make(placed(catalogue, TypedRead.dict(WayRecords.sides(catalogue), listed.get_slice(" ", 0))), listed.get_slice(" ", 1), MapLayout.room_scale(catalogue.layout, room_id))
		LapSpy_way_object.lap("way_object:432")
		if way == null:
			LapSpy_way_object.lap("way_object:433")
			continue
		LapSpy_way_object.lap("way_object:434")
		way.hung_over = view.room_build.overlay
		LapSpy_way_object.lap("way_object:435")
		holder.add_child(way)
		LapSpy_way_object.lap("way_object:436")
		way.stand_on(Placement.view_ground(view))
		LapSpy_way_object.lap("way_object:437")
		way.frame_node(Placement.view_ground(view))
		LapSpy_way_object.lap("way_object:438")
		way.follow(catalogue, doors_in(way.get_tree()) if way.is_inside_tree() else null, DiscoveryPolicy.of(catalogue))

static func over_walls(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	LapSpy_way_object.lap("way_object:441")
	if overlay == null:
		LapSpy_way_object.lap("way_object:442")
		return {}
	LapSpy_way_object.lap("way_object:443")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy_way_object.lap("way_object:444")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy_way_object.lap("way_object:445")
	return pieces.over_wall if pieces != null else {}

static func middle_of(view: MapRoomView, side: int) -> Vector3:
	LapSpy_way_object.lap("way_object:448")
	if view.freed_sides.has(side):
		LapSpy_way_object.lap("way_object:449")
		return view.freed_sides[side]["door"]
	LapSpy_way_object.lap("way_object:450")
	for way: WayObject in of_view(view):
		LapSpy_way_object.lap("way_object:451")
		if way.direction() == Grid.SIDES[side]:
			LapSpy_way_object.lap("way_object:452")
			return (way.get_parent() as Node3D).transform * way.position
	LapSpy_way_object.lap("way_object:453")
	return Vector3.INF

static func meshes_at(view: Node3D, direction: String) -> Array[MeshInstance3D]:
	LapSpy_way_object.lap("way_object:456")
	var out: Array[MeshInstance3D] = []
	LapSpy_way_object.lap("way_object:457")
	for way: WayObject in of_view(view):
		LapSpy_way_object.lap("way_object:458")
		if way.exit_direction() == direction:
			LapSpy_way_object.lap("way_object:459")
			for node: Node in way.find_children("*", "MeshInstance3D", true, false):
				LapSpy_way_object.lap("way_object:460")
				out.append(node as MeshInstance3D)
	LapSpy_way_object.lap("way_object:461")
	return out

static func of_view(view: Node3D) -> Array[WayObject]:
	LapSpy_way_object.lap("way_object:464")
	var out: Array[WayObject] = []
	LapSpy_way_object.lap("way_object:465")
	var holder: Node = view.get_node_or_null(HOLDER)
	LapSpy_way_object.lap("way_object:466")
	if holder != null:
		LapSpy_way_object.lap("way_object:467")
		for way: Node in holder.get_children():
			LapSpy_way_object.lap("way_object:468")
			if way is WayObject:
				LapSpy_way_object.lap("way_object:469")
				out.append(way as WayObject)
	LapSpy_way_object.lap("way_object:470")
	return out

static func window_transform(face_row: Dictionary, tall: float = 1.0) -> Transform3D:
	LapSpy_way_object.lap("way_object:473")
	var window: Dictionary = face_row.get("window", {})
	LapSpy_way_object.lap("way_object:474")
	var at: Array = window.get("at", [0.0, 0.0])
	LapSpy_way_object.lap("way_object:475")
	var side: int = Grid.SIDES.find(str(face_row.get("dir", "")))
	LapSpy_way_object.lap("way_object:476")
	var out: Vector3 = RectIndex.side_normal(side) if side >= 0 else Vector3.BACK
	LapSpy_way_object.lap("way_object:477")
	var across: Vector3 = Vector3.UP.cross(out)
	LapSpy_way_object.lap("way_object:478")
	return Transform3D(Basis(across, Vector3.UP * tall, out), Vector3(float(at[0]), 0.0, -float(at[1])))

func stand_on(ground: Callable) -> void:
	LapSpy_way_object.lap("way_object:481")
	var height: float = float(ground.call(position)) if ground.is_valid() else NAN
	LapSpy_way_object.lap("way_object:482")
	position = Vector3(position.x, height if is_finite(height) else 0.0, position.z)

func settle() -> void:
	LapSpy_way_object.lap("way_object:485")
	var baked: Dictionary = row if _baked.is_empty() else _baked
	LapSpy_way_object.lap("way_object:486")
	if not WaySeat.waits(baked, face) or not is_inside_tree():
		LapSpy_way_object.lap("way_object:487")
		return
	LapSpy_way_object.lap("way_object:488")
	if _baked.is_empty():
		LapSpy_way_object.lap("way_object:489")
		_baked = row
		LapSpy_way_object.lap("way_object:490")
		_stood = transform
	LapSpy_way_object.lap("way_object:491")
	row = _baked
	LapSpy_way_object.lap("way_object:492")
	transform = _stood
	LapSpy_way_object.lap("way_object:493")
	var icon := WaySeat.nearest(self, model_space(row))
	LapSpy_way_object.lap("way_object:494")
	if icon != null:
		LapSpy_way_object.lap("way_object:495")
		var found := WaySeat.on_front(icon, row, face)
		LapSpy_way_object.lap("way_object:496")
		if not found.is_empty():
			LapSpy_way_object.lap("way_object:497")
			row = found["row"]
			LapSpy_way_object.lap("way_object:498")
			global_transform = found["at"]
		elif not _warned:
			LapSpy_way_object.lap("way_object:500")
			_warned = true
			LapSpy_way_object.lap("way_object:501")
			push_warning("WayObject: way row %s: no doorway is measured on the front of %s; no leaf hangs there" % [str(row.get("key", "")), icon.model_path])
	LapSpy_way_object.lap("way_object:502")
	redraw()

func redraw() -> void:
	LapSpy_way_object.lap("way_object:505")
	still_leaves()
	LapSpy_way_object.lap("way_object:506")
	for child: Node in get_children():
		LapSpy_way_object.lap("way_object:507")
		remove_child(child)
		LapSpy_way_object.lap("way_object:508")
		child.free()
	LapSpy_way_object.lap("way_object:509")
	label = null
	LapSpy_way_object.lap("way_object:510")
	shown = ""
	LapSpy_way_object.lap("way_object:511")
	kept_back = false
	LapSpy_way_object.lap("way_object:512")
	_whole.clear()
	LapSpy_way_object.lap("way_object:513")
	if _catalogue != null and draws_face(row, face):
		LapSpy_way_object.lap("way_object:514")
		follow(_catalogue, _doors, _discovery)

func seat_mouth(catalogue: MapCatalogue, room_id: String) -> bool:
	LapSpy_way_object.lap("way_object:517")
	_catalogue = catalogue
	LapSpy_way_object.lap("way_object:518")
	var face_row: Dictionary = row["faces"][face]
	LapSpy_way_object.lap("way_object:519")
	var mouth: Dictionary = mouth_of(catalogue, face_row)
	LapSpy_way_object.lap("way_object:520")
	var dims: Vector2 = catalogue.layout.dims_of(room_id) if catalogue != null and catalogue.layout != null and catalogue.room_table.has(room_id) else Vector2.ONE
	LapSpy_way_object.lap("way_object:521")
	return seat_mouth_of(mouth, dims)

func seat_mouth_of(mouth: Dictionary, dims: Vector2 = Vector2.ONE) -> bool:
	LapSpy_way_object.lap("way_object:524")
	var seated := mouth_seated(position, row["faces"][face], mouth, dims)
	LapSpy_way_object.lap("way_object:525")
	if not seated.is_finite():
		LapSpy_way_object.lap("way_object:526")
		return false
	LapSpy_way_object.lap("way_object:527")
	position = seated
	LapSpy_way_object.lap("way_object:528")
	return true

static func mouth_seated(at: Vector3, face_row: Dictionary, mouth: Dictionary, dims: Vector2) -> Vector3:
	LapSpy_way_object.lap("way_object:531")
	var side: int = Grid.SIDES.find(str(face_row.get("dir", "")))
	LapSpy_way_object.lap("way_object:532")
	if mouth.is_empty() or side < 0:
		LapSpy_way_object.lap("way_object:533")
		return Vector3.INF
	LapSpy_way_object.lap("way_object:534")
	var seat: Vector2 = mouth["seat"] as Vector2
	LapSpy_way_object.lap("way_object:535")
	var out: Vector3 = RectIndex.side_normal(side) * (seat.x + CaveMouth.SEAT_FRONT)
	LapSpy_way_object.lap("way_object:536")
	var along: Vector3 = Vector3(seat.y, 0.0, 0.0) if side == 1 or side == 3 else Vector3(0.0, 0.0, -seat.y)
	LapSpy_way_object.lap("way_object:537")
	var shift: Vector3 = out + along
	LapSpy_way_object.lap("way_object:538")
	return Vector3(at.x + shift.x / maxf(dims.x, 0.01), -float(mouth.get("sink", 0.0)), at.z + shift.z / maxf(dims.y, 0.01))

static func mouth_word(seats: Variant, face_row: Dictionary) -> String:
	LapSpy_way_object.lap("way_object:541")
	if not seats is Dictionary:
		LapSpy_way_object.lap("way_object:542")
		return ""
	LapSpy_way_object.lap("way_object:543")
	var key: String = "%s:%s" % [TypedRead.text(face_row, "room"), TypedRead.text(face_row, "dir")]
	LapSpy_way_object.lap("way_object:544")
	return TypedRead.text(TypedRead.dict(TypedRead.dict(seats as Dictionary, CaveMouth.DRAWN), key), "drawn")

static func mouth_of_seats(seats: Variant, face_row: Dictionary) -> Dictionary:
	LapSpy_way_object.lap("way_object:547")
	if not seats is Dictionary:
		LapSpy_way_object.lap("way_object:548")
		return {}
	LapSpy_way_object.lap("way_object:549")
	var key: String = "%s:%s" % [str(face_row.get("room", "")), str(face_row.get("dir", ""))]
	LapSpy_way_object.lap("way_object:550")
	if mouth_word(seats, face_row) != "pocket":
		LapSpy_way_object.lap("way_object:551")
		return {}
	LapSpy_way_object.lap("way_object:552")
	var frame_row: Variant = ((seats as Dictionary).get("frames", {}) as Dictionary).get(key)
	LapSpy_way_object.lap("way_object:553")
	if not frame_row is Dictionary:
		LapSpy_way_object.lap("way_object:554")
		return {}
	LapSpy_way_object.lap("way_object:555")
	var opening: Dictionary = MouthFrame.opening_of(frame_row as Dictionary)
	LapSpy_way_object.lap("way_object:556")
	if opening.is_empty():
		LapSpy_way_object.lap("way_object:557")
		return {}
	LapSpy_way_object.lap("way_object:558")
	var seat_row: Variant = ((seats as Dictionary).get("seats", {}) as Dictionary).get(key)
	LapSpy_way_object.lap("way_object:559")
	opening["seat"] = Vector2(float((seat_row as Array)[0]), float((seat_row as Array)[1])) if seat_row is Array and (seat_row as Array).size() >= 2 else Vector2.ZERO
	LapSpy_way_object.lap("way_object:560")
	return opening

static func mouth_of(catalogue: MapCatalogue, face_row: Dictionary) -> Dictionary:
	LapSpy_way_object.lap("way_object:563")
	if catalogue == null:
		LapSpy_way_object.lap("way_object:564")
		return {}
	LapSpy_way_object.lap("way_object:565")
	return mouth_of_seats(KeptClear.mouth_seats(catalogue), face_row)

static func course_height(face_row: Dictionary) -> float:
	LapSpy_way_object.lap("way_object:568")
	if not str(face_row.get("wall", "")).begins_with("course:"):
		LapSpy_way_object.lap("way_object:569")
		return NAN
	LapSpy_way_object.lap("way_object:570")
	var measured: float = TypedRead.num(face_row, "course_top")
	LapSpy_way_object.lap("way_object:571")
	if measured > 0.0:
		LapSpy_way_object.lap("way_object:572")
		return measured
	LapSpy_way_object.lap("way_object:573")
	var flanks: Variant = face_row.get("flanks")
	LapSpy_way_object.lap("way_object:574")
	if not flanks is Array:
		LapSpy_way_object.lap("way_object:575")
		return NAN
	LapSpy_way_object.lap("way_object:576")
	var low: float = INF
	LapSpy_way_object.lap("way_object:577")
	for value: Variant in flanks as Array:
		LapSpy_way_object.lap("way_object:578")
		var h: float = float(value)
		LapSpy_way_object.lap("way_object:579")
		if h > 0.0:
			LapSpy_way_object.lap("way_object:580")
			low = minf(low, h)
	LapSpy_way_object.lap("way_object:581")
	return low if low < INF else NAN

static func opening_of_seats(row_in: Dictionary, f: String, seats: Variant) -> Dictionary:
	LapSpy_way_object.lap("way_object:584")
	var face_row: Dictionary = (row_in.get("faces", {}) as Dictionary).get(f, {})
	LapSpy_way_object.lap("way_object:585")
	var mouth: Dictionary = mouth_of_seats(seats, face_row)
	LapSpy_way_object.lap("way_object:586")
	if not mouth.is_empty():
		LapSpy_way_object.lap("way_object:587")
		return mouth
	LapSpy_way_object.lap("way_object:588")
	var window: Dictionary = face_row.get("window", {}) if face_row.get("window") is Dictionary else {}
	LapSpy_way_object.lap("way_object:589")
	var leaf: Dictionary = seated_leaf(row_in, f)
	LapSpy_way_object.lap("way_object:590")
	var said: Array = leaf.get("size", []) if leaf.get("size") is Array else []
	LapSpy_way_object.lap("way_object:591")
	var width: float = float(said[0]) if said.size() == 2 else float(window.get("width", 1.4))
	LapSpy_way_object.lap("way_object:592")
	var height: float = float(said[1]) if said.size() == 2 else float(window.get("height", 2.4))
	LapSpy_way_object.lap("way_object:593")
	var hole: Vector2 = CaveMouth.knob_opening(mouth_word(seats, face_row))
	LapSpy_way_object.lap("way_object:594")
	if hole != Vector2.ZERO:
		LapSpy_way_object.lap("way_object:595")
		width = hole.x
		LapSpy_way_object.lap("way_object:596")
		height = hole.y
	LapSpy_way_object.lap("way_object:597")
	var course_h: float = course_height(face_row)
	LapSpy_way_object.lap("way_object:598")
	if not is_nan(course_h):
		LapSpy_way_object.lap("way_object:599")
		height = minf(height, course_h)
	LapSpy_way_object.lap("way_object:600")
	return {"width": width, "height": height, "depth": float(window.get("depth", 0.0)), "sink": 0.0}

static func opening_of(row_in: Dictionary, f: String, catalogue: MapCatalogue = null) -> Dictionary:
	LapSpy_way_object.lap("way_object:603")
	return opening_of_seats(row_in, f, KeptClear.mouth_seats(catalogue) if catalogue != null else null)

static func filling(row_in: Dictionary, f: String, open: bool, found: bool) -> String:
	LapSpy_way_object.lap("way_object:606")
	if not open and not found and covered(row_in, f):
		LapSpy_way_object.lap("way_object:607")
		return COVER
	LapSpy_way_object.lap("way_object:608")
	return LEAF if hangs_leaf(row_in, f) else NOTHING

static func covered(row_in: Dictionary, f: String) -> bool:
	LapSpy_way_object.lap("way_object:611")
	var face_row: Dictionary = (row_in.get("faces", {}) as Dictionary).get(f, {})
	LapSpy_way_object.lap("way_object:612")
	return face_row.get("cover") is Dictionary and (DiscoveryPolicy.face_conceals(face_row) \
			or (not ring_cover_of(row_in, f).is_empty() and DiscoveryPolicy.row_conceals(row_in)))

static func reads_as_wall(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_way_object.lap("way_object:616")
	var row_in := WayRecords.side_row(catalogue, id, direction)
	LapSpy_way_object.lap("way_object:617")
	if row_in.is_empty():
		LapSpy_way_object.lap("way_object:618")
		return catalogue.known_targets(id, direction).is_empty()
	LapSpy_way_object.lap("way_object:619")
	if HouseDoor.walled_up(catalogue, row_in, id):
		LapSpy_way_object.lap("way_object:620")
		return true
	LapSpy_way_object.lap("way_object:621")
	var shown_here: bool = DiscoveryPolicy.of(catalogue).row_shown(row_in, func() -> bool: return HouseDoor.in_whole_wall(catalogue, row_in, id))
	LapSpy_way_object.lap("way_object:622")
	var faces := TypedRead.dict(row_in, "faces")
	LapSpy_way_object.lap("way_object:623")
	return not shown_here and faces.keys().any(func(f: String) -> bool:
		var face_row := TypedRead.dict(faces, f)
		return TypedRead.text(face_row, "room") == id and TypedRead.text(face_row, "dir") == direction and covered(row_in, f))

static func hangs_leaf(row_in: Dictionary, f: String) -> bool:
	LapSpy_way_object.lap("way_object:628")
	var leaf: Dictionary = row_in.get("leaf", {}) if row_in.get("leaf") is Dictionary else {}
	LapSpy_way_object.lap("way_object:629")
	return not str(leaf.get("kind", "none")) in ["none", ""] and WayRecords.shuts(row_in) and seats(row_in).has(f)

static func mouth_hangs(row_in: Dictionary, f: String) -> bool:
	LapSpy_way_object.lap("way_object:632")
	var leaf := TypedRead.dict(row_in, "leaf")
	LapSpy_way_object.lap("way_object:633")
	if TypedRead.text(leaf, "kind", "none") in ["none", ""] or not WayRecords.shuts(row_in) or leafless(row_in, f):
		LapSpy_way_object.lap("way_object:634")
		return false
	LapSpy_way_object.lap("way_object:635")
	var faces := TypedRead.dict(row_in, "faces")
	LapSpy_way_object.lap("way_object:636")
	var frame := TypedRead.text(TypedRead.dict(faces, f), "frame")
	LapSpy_way_object.lap("way_object:637")
	return not seats(row_in).any(func(seat: String) -> bool: return TypedRead.text(TypedRead.dict(faces, seat), "frame") == frame)

static func seats(row_in: Dictionary) -> Array[String]:
	LapSpy_way_object.lap("way_object:640")
	var out: Array[String] = []
	LapSpy_way_object.lap("way_object:641")
	var faces: Dictionary = row_in.get("faces", {}) if row_in.get("faces") is Dictionary else {}
	LapSpy_way_object.lap("way_object:642")
	if str(row_in.get("drawer", "")) != DRAWER:
		LapSpy_way_object.lap("way_object:643")
		var seated: Array[String] = []
		LapSpy_way_object.lap("way_object:644")
		for f: String in faces:
			LapSpy_way_object.lap("way_object:645")
			var frame := TypedRead.text(TypedRead.dict(faces, f), "frame")
			LapSpy_way_object.lap("way_object:646")
			if seats_face(row_in, f) and not leafless(row_in, f) and not frame in seated:
				LapSpy_way_object.lap("way_object:647")
				seated.append(frame)
				LapSpy_way_object.lap("way_object:648")
				out.append(f)
		LapSpy_way_object.lap("way_object:649")
		return out
	LapSpy_way_object.lap("way_object:650")
	var hinge: String = hinge_of(row_in)
	LapSpy_way_object.lap("way_object:651")
	if not faces.has(hinge):
		LapSpy_way_object.lap("way_object:652")
		return out
	LapSpy_way_object.lap("way_object:653")
	var drawn_in: String = str((faces[hinge] as Dictionary).get("frame", ""))
	LapSpy_way_object.lap("way_object:654")
	for f: String in faces:
		LapSpy_way_object.lap("way_object:655")
		if not leafless(row_in, f) and not WayRecords.unseen(TypedRead.dict(faces, f)) and (f == hinge or str((faces[f] as Dictionary).get("frame", "")) != drawn_in or stands_apart(row_in, f)):
			LapSpy_way_object.lap("way_object:656")
			out.append(f)
	LapSpy_way_object.lap("way_object:657")
	return out

static func leafless(row_in: Dictionary, f: String) -> bool:
	LapSpy_way_object.lap("way_object:660")
	return TypedRead.flag(TypedRead.dict(TypedRead.dict(row_in, "faces"), f), "leafless")

static func hinge_of(row_in: Dictionary) -> String:
	LapSpy_way_object.lap("way_object:663")
	var leaf: Dictionary = row_in.get("leaf", {}) if row_in.get("leaf") is Dictionary else {}
	LapSpy_way_object.lap("way_object:664")
	var frame := TypedRead.text(TypedRead.dict(leaf, "model"), "lift_frame")
	LapSpy_way_object.lap("way_object:665")
	if not frame.is_empty() and not leaf.has("hinge"):
		LapSpy_way_object.lap("way_object:666")
		var faces := TypedRead.dict(row_in, "faces")
		LapSpy_way_object.lap("way_object:667")
		for side: String in faces:
			LapSpy_way_object.lap("way_object:668")
			if TypedRead.dict(faces, side).get("frame") == frame:
				LapSpy_way_object.lap("way_object:669")
				return side
	LapSpy_way_object.lap("way_object:670")
	return str(leaf.get("hinge", ""))

static func seated_leaf(row_in: Dictionary, f: String = "") -> Dictionary:
	LapSpy_way_object.lap("way_object:673")
	var leaf: Dictionary = (row_in.get("leaf", {}) as Dictionary).duplicate() if row_in.get("leaf") is Dictionary else {}
	LapSpy_way_object.lap("way_object:674")
	var per_face: Dictionary = leaf.get("per_face", {}) if leaf.get("per_face") is Dictionary else {}
	LapSpy_way_object.lap("way_object:675")
	var seat: Variant = per_face.get(f if per_face.has(f) else hinge_of(row_in))
	LapSpy_way_object.lap("way_object:676")
	if seat is Dictionary:
		LapSpy_way_object.lap("way_object:677")
		leaf.merge(seat as Dictionary, true)
	LapSpy_way_object.lap("way_object:678")
	leaf.erase("per_face")
	LapSpy_way_object.lap("way_object:679")
	leaf["turned"] = not f.is_empty() and str(leaf.get("rock_face", f)) != f
	LapSpy_way_object.lap("way_object:680")
	return leaf

static func unfinished(leaf: Dictionary) -> Dictionary:
	LapSpy_way_object.lap("way_object:683")
	var model: Dictionary = TypedRead.dict(leaf, "model")
	LapSpy_way_object.lap("way_object:684")
	if not model.has("finish"):
		LapSpy_way_object.lap("way_object:685")
		return leaf
	LapSpy_way_object.lap("way_object:686")
	var bare: Dictionary = leaf.duplicate()
	LapSpy_way_object.lap("way_object:687")
	bare["model"] = model.duplicate()
	LapSpy_way_object.lap("way_object:688")
	(bare["model"] as Dictionary).erase("finish")
	LapSpy_way_object.lap("way_object:689")
	return bare

func leaf_thickness() -> float:
	LapSpy_way_object.lap("way_object:692")
	return thickness_of(row, face)

static func thickness_of(row_in: Dictionary, f: String) -> float:
	LapSpy_way_object.lap("way_object:695")
	var model: Variant = seated_leaf(row_in, f).get("model")
	LapSpy_way_object.lap("way_object:696")
	var size: Array = (model as Dictionary).get("size", []) if model is Dictionary and (model as Dictionary).get("size") is Array else []
	LapSpy_way_object.lap("way_object:697")
	return float(size[2]) if size.size() == 3 and float(size[2]) > 0.0 else LEAF_DEPTH

func draw_state(open: bool, found: bool) -> void:
	LapSpy_way_object.lap("way_object:700")
	InsideOnly.blind(self, HouseDoor.work_unseen_from(_catalogue, row, face, open), false)
	LapSpy_way_object.lap("way_object:701")
	var now: String = WALLED if HouseDoor.walled_up(_catalogue, row, own_room()) else (MARKER if not over_wall.is_empty() else filling(row, face, open, found))
	LapSpy_way_object.lap("way_object:702")
	var knob := CaveMouth.knob_of(self, own_face())
	LapSpy_way_object.lap("way_object:703")
	if knob != null and now == NOTHING and mouth_hangs(row, face):
		LapSpy_way_object.lap("way_object:704")
		now = LEAF
	LapSpy_way_object.lap("way_object:705")
	support_kept = keeps_to_own_room(row, face, open, found)
	LapSpy_way_object.lap("way_object:706")
	show_support(now)
	LapSpy_way_object.lap("way_object:707")
	if knob != null:
		LapSpy_way_object.lap("way_object:708")
		knob.visible = now != COVER
	LapSpy_way_object.lap("way_object:709")
	if now == shown:
		LapSpy_way_object.lap("way_object:710")
		if now != LEAF:
			LapSpy_way_object.lap("way_object:711")
			return
		LapSpy_way_object.lap("way_object:712")
		if open or (hung_kind() == leaf_kind() and (not secret_way() or hung_found() == found)):
			LapSpy_way_object.lap("way_object:713")
			keep_to_own_room(keeps_to_own_room(row, face, open, found))
			LapSpy_way_object.lap("way_object:714")
			swing(open, true)
			LapSpy_way_object.lap("way_object:715")
			return
	LapSpy_way_object.lap("way_object:716")
	var ajar: bool = now == shown and stands_open()
	LapSpy_way_object.lap("way_object:717")
	still_leaves()
	LapSpy_way_object.lap("way_object:718")
	keep_label(false)
	LapSpy_way_object.lap("way_object:719")
	shown = now
	LapSpy_way_object.lap("way_object:720")
	made += 1
	LapSpy_way_object.lap("way_object:721")
	kept_back = false
	LapSpy_way_object.lap("way_object:722")
	_whole.clear()
	LapSpy_way_object.lap("way_object:723")
	for child: Node in get_children():
		LapSpy_way_object.lap("way_object:724")
		if child == label or child.name == FRAME_NODE or child.name == SUPPORT_NODE:
			LapSpy_way_object.lap("way_object:725")
			continue
		LapSpy_way_object.lap("way_object:726")
		remove_child(child)
		LapSpy_way_object.lap("way_object:727")
		child.queue_free()
	LapSpy_way_object.lap("way_object:728")
	if label != null:
		LapSpy_way_object.lap("way_object:729")
		label.visible = not now in [COVER, WALLED]
		LapSpy_way_object.lap("way_object:730")
		InsideOnly.look_again(label)
	LapSpy_way_object.lap("way_object:731")
	var frame: Node3D = get_node_or_null(FRAME_NODE) as Node3D
	LapSpy_way_object.lap("way_object:732")
	if frame != null:
		LapSpy_way_object.lap("way_object:733")
		frame.visible = now != WALLED
	LapSpy_way_object.lap("way_object:734")
	match now:
		COVER:
			LapSpy_way_object.lap("way_object:736")
			fade_with_side(cover_node())
		LEAF:
			LapSpy_way_object.lap("way_object:738")
			fade_with_side(leaf_node(found))
			LapSpy_way_object.lap("way_object:739")
			keep_to_own_room(keeps_to_own_room(row, face, open, found))
			LapSpy_way_object.lap("way_object:740")
			if ajar:
				LapSpy_way_object.lap("way_object:741")
				swing(true, false)
			LapSpy_way_object.lap("way_object:742")
			swing(open, ajar)
		MARKER:
			LapSpy_way_object.lap("way_object:744")
			marker()

func hung_kind() -> String:
	LapSpy_way_object.lap("way_object:747")
	var node: Node = get_node_or_null(LEAF_NODE)
	LapSpy_way_object.lap("way_object:748")
	return str(node.get_meta(LEAF_KIND)) if node != null else ""

func hung_found() -> bool:
	LapSpy_way_object.lap("way_object:751")
	var node: Node = get_node_or_null(LEAF_NODE)
	LapSpy_way_object.lap("way_object:752")
	return bool(node.get_meta(LEAF_FOUND, false)) if node != null else false

func stands_open() -> bool:
	LapSpy_way_object.lap("way_object:755")
	var leaves: Array[MeshInstance3D] = hung_leaves(self)
	LapSpy_way_object.lap("way_object:756")
	return not leaves.is_empty() and Door.of(leaves[0]).open

func still_leaves() -> void:
	LapSpy_way_object.lap("way_object:759")
	for leaf: MeshInstance3D in hung_leaves(self):
		LapSpy_way_object.lap("way_object:760")
		var door: Door = Door.of(leaf)
		LapSpy_way_object.lap("way_object:761")
		if door.tween != null and door.tween.is_valid():
			LapSpy_way_object.lap("way_object:762")
			door.tween.kill()
		LapSpy_way_object.lap("way_object:763")
		door.tween = null

static func keeps_to_own_room(row_in: Dictionary, f: String, open: bool, found: bool) -> bool:
	LapSpy_way_object.lap("way_object:766")
	return not open and not found and not covered_across(row_in, f).is_empty()

static func covered_across(row_in: Dictionary, f: String) -> String:
	LapSpy_way_object.lap("way_object:769")
	var sides: Dictionary = TypedRead.dict(row_in, "faces")
	LapSpy_way_object.lap("way_object:770")
	var frame: String = TypedRead.text(TypedRead.dict(sides, f), "frame")
	LapSpy_way_object.lap("way_object:771")
	for other: String in sides:
		LapSpy_way_object.lap("way_object:772")
		if other != f and TypedRead.text(TypedRead.dict(sides, other), "frame") == frame and covered(row_in, other):
			LapSpy_way_object.lap("way_object:773")
			return other
	LapSpy_way_object.lap("way_object:774")
	return ""

static func course_cover_of(row_in: Dictionary, f: String) -> Dictionary:
	LapSpy_way_object.lap("way_object:777")
	var cover: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(row_in, "faces"), f), "cover")
	LapSpy_way_object.lap("way_object:778")
	return cover if TypedRead.text(cover, "of") == "course" else {}

static func ring_cover_of(row_in: Dictionary, f: String) -> Dictionary:
	LapSpy_way_object.lap("way_object:781")
	var cover: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(row_in, "faces"), f), "cover")
	LapSpy_way_object.lap("way_object:782")
	return cover if TypedRead.text(cover, "of") == "ring" else {}

static func seen_through(row_in: Dictionary, f: String) -> bool:
	LapSpy_way_object.lap("way_object:785")
	return TypedRead.text(course_cover_of(row_in, f), "mesh") in SEEN_THROUGH

static func cover_height(row_in: Dictionary, f: String) -> float:
	LapSpy_way_object.lap("way_object:788")
	var top: float = 0.0
	LapSpy_way_object.lap("way_object:789")
	for stone: Variant in TypedRead.arr(course_cover_of(row_in, f), "stones"):
		LapSpy_way_object.lap("way_object:790")
		if stone is Array and (stone as Array).size() > 6:
			LapSpy_way_object.lap("way_object:791")
			top = maxf(top, float((stone as Array)[3]) + float((stone as Array)[6]))
	LapSpy_way_object.lap("way_object:792")
	return top if top > 0.0 else INF

func keep_to_own_room(kept: bool) -> void:
	LapSpy_way_object.lap("way_object:795")
	keep_label(kept)
	LapSpy_way_object.lap("way_object:796")
	var node: Node3D = get_node_or_null(LEAF_NODE) as Node3D
	LapSpy_way_object.lap("way_object:797")
	if node == null or kept == kept_back:
		LapSpy_way_object.lap("way_object:798")
		return
	LapSpy_way_object.lap("way_object:799")
	kept_back = kept
	LapSpy_way_object.lap("way_object:800")
	if kept:
		LapSpy_way_object.lap("way_object:801")
		set_back(node)
		LapSpy_way_object.lap("way_object:802")
		var across: String = covered_across(row, face)
		LapSpy_way_object.lap("way_object:803")
		if hides_leaf(node, across):
			LapSpy_way_object.lap("way_object:804")
			InsideOnly.tag(node, PackedStringArray([own_room()]))
		else:
			LapSpy_way_object.lap("way_object:806")
			InsideOnly.untag(node)
			LapSpy_way_object.lap("way_object:807")
			node.visible = true
	else:
		LapSpy_way_object.lap("way_object:809")
		InsideOnly.untag(node)
		LapSpy_way_object.lap("way_object:810")
		node.visible = true
		LapSpy_way_object.lap("way_object:811")
		for piece: MeshInstance3D in _whole:
			LapSpy_way_object.lap("way_object:812")
			piece.mesh = _whole[piece]
		LapSpy_way_object.lap("way_object:813")
		_whole.clear()
		LapSpy_way_object.lap("way_object:814")
		node.position.z = 0.0
	LapSpy_way_object.lap("way_object:815")
	var body: StaticBody3D = node.get_node_or_null("Collider") as StaticBody3D
	LapSpy_way_object.lap("way_object:816")
	if body != null:
		LapSpy_way_object.lap("way_object:817")
		var board: CollisionShape3D = body.get_child(0) as CollisionShape3D
		LapSpy_way_object.lap("way_object:818")
		var end: float = node.position.z + board.position.z + (board.shape as BoxShape3D).size.z * 0.5
		LapSpy_way_object.lap("way_object:819")
		body.position.z = minf(0.0, leaf_end(row, face) - end) if kept else 0.0

func hides_leaf(node: Node3D, across: String) -> bool:
	LapSpy_way_object.lap("way_object:822")
	return seen_through(row, across) or leaf_top(node) * transform.basis.y.length() > cover_height(row, across) * scale_across(across) + COVER_TOLERANCE

func scale_across(across: String) -> float:
	LapSpy_way_object.lap("way_object:825")
	if _catalogue == null or _catalogue.layout == null:
		LapSpy_way_object.lap("way_object:826")
		return 1.0
	LapSpy_way_object.lap("way_object:827")
	return MapLayout.room_scale(_catalogue.layout, TypedRead.text(TypedRead.dict(TypedRead.dict(row, "faces"), across), "room"))

func leaf_top(node: Node3D) -> float:
	LapSpy_way_object.lap("way_object:830")
	var stands: Dictionary[MeshInstance3D, Transform3D] = shut_places(node, Transform3D(Basis.IDENTITY, node.position))
	LapSpy_way_object.lap("way_object:831")
	var top: float = 0.0
	LapSpy_way_object.lap("way_object:832")
	for piece: MeshInstance3D in stands:
		LapSpy_way_object.lap("way_object:833")
		top = maxf(top, (stands[piece] * piece.mesh.get_aabb()).end.y)
	LapSpy_way_object.lap("way_object:834")
	return top

func keep_label(kept: bool) -> void:
	LapSpy_way_object.lap("way_object:837")
	if label == null or label.has_meta(InsideOnly.META) == kept:
		LapSpy_way_object.lap("way_object:838")
		return
	LapSpy_way_object.lap("way_object:839")
	if kept:
		LapSpy_way_object.lap("way_object:840")
		InsideOnly.tag(label, PackedStringArray([own_room()]))
	else:
		LapSpy_way_object.lap("way_object:842")
		InsideOnly.untag(label)
	LapSpy_way_object.lap("way_object:843")
	label.visible = not kept

func set_back(node: Node3D) -> void:
	LapSpy_way_object.lap("way_object:846")
	var stands: Dictionary[MeshInstance3D, Transform3D] = shut_places(node, Transform3D.IDENTITY)
	LapSpy_way_object.lap("way_object:847")
	var near: float = INF
	LapSpy_way_object.lap("way_object:848")
	var far: float = -INF
	LapSpy_way_object.lap("way_object:849")
	for piece: MeshInstance3D in stands:
		LapSpy_way_object.lap("way_object:850")
		var box: AABB = stands[piece] * piece.mesh.get_aabb()
		LapSpy_way_object.lap("way_object:851")
		near = minf(near, box.position.z)
		LapSpy_way_object.lap("way_object:852")
		far = maxf(far, box.end.z)
	LapSpy_way_object.lap("way_object:853")
	var limit: float = leaf_end(row, face)
	LapSpy_way_object.lap("way_object:854")
	if far <= limit:
		LapSpy_way_object.lap("way_object:855")
		return
	LapSpy_way_object.lap("way_object:856")
	var window: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(row, "faces"), face), "window")
	LapSpy_way_object.lap("way_object:857")
	var front: float = TypedRead.num(window, "near", window_size().z * 0.5)
	LapSpy_way_object.lap("way_object:858")
	var back: float = clampf(near + front, 0.0, far - limit)
	LapSpy_way_object.lap("way_object:859")
	node.position.z = -back
	LapSpy_way_object.lap("way_object:860")
	if far - back <= limit + 0.001:
		LapSpy_way_object.lap("way_object:861")
		return
	LapSpy_way_object.lap("way_object:862")
	for piece: MeshInstance3D in stands:
		LapSpy_way_object.lap("way_object:863")
		var at: Transform3D = Transform3D(Basis.IDENTITY, node.position) * stands[piece]
		LapSpy_way_object.lap("way_object:864")
		if (at * piece.mesh.get_aabb()).end.z > limit - PRESSED_BACK:
			LapSpy_way_object.lap("way_object:865")
			_whole[piece] = piece.mesh
			LapSpy_way_object.lap("way_object:866")
			piece.mesh = pressed(piece.mesh, at, limit, far - back)

static func shut_places(node: Node3D, at: Transform3D) -> Dictionary[MeshInstance3D, Transform3D]:
	LapSpy_way_object.lap("way_object:869")
	var out: Dictionary[MeshInstance3D, Transform3D] = {}
	LapSpy_way_object.lap("way_object:870")
	for child: Node in node.get_children():
		LapSpy_way_object.lap("way_object:871")
		var part: Node3D = child as Node3D
		LapSpy_way_object.lap("way_object:872")
		if part == null:
			LapSpy_way_object.lap("way_object:873")
			continue
		LapSpy_way_object.lap("way_object:874")
		var door: Door = Door.of(part)
		LapSpy_way_object.lap("way_object:875")
		var stands: Transform3D = at * (door.transform_at(0.0) if door != null else part.transform)
		LapSpy_way_object.lap("way_object:876")
		var piece: MeshInstance3D = part as MeshInstance3D
		LapSpy_way_object.lap("way_object:877")
		if piece != null and piece.mesh != null and piece.mesh.get_surface_count() > 0:
			LapSpy_way_object.lap("way_object:878")
			out[piece] = stands
		LapSpy_way_object.lap("way_object:879")
		out.merge(shut_places(part, stands))
	LapSpy_way_object.lap("way_object:880")
	return out

static func pressed(mesh: Mesh, at: Transform3D, limit: float, far: float) -> ArrayMesh:
	LapSpy_way_object.lap("way_object:883")
	var start: float = limit - PRESSED_BACK
	LapSpy_way_object.lap("way_object:884")
	var share: float = PRESSED_BACK / (far - start) - 1.0
	LapSpy_way_object.lap("way_object:885")
	var out: Vector3 = at.basis.inverse() * Vector3.BACK
	LapSpy_way_object.lap("way_object:886")
	var source: ArrayMesh = mesh as ArrayMesh
	LapSpy_way_object.lap("way_object:887")
	var result := ArrayMesh.new()
	LapSpy_way_object.lap("way_object:888")
	for surface: int in range(mesh.get_surface_count()):
		LapSpy_way_object.lap("way_object:889")
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		LapSpy_way_object.lap("way_object:890")
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_way_object.lap("way_object:891")
		for i: int in range(points.size()):
			LapSpy_way_object.lap("way_object:892")
			var past: float = (at * points[i]).z - start
			LapSpy_way_object.lap("way_object:893")
			if past > 0.0:
				LapSpy_way_object.lap("way_object:894")
				points[i] += out * (past * share)
		LapSpy_way_object.lap("way_object:895")
		arrays[Mesh.ARRAY_VERTEX] = points
		LapSpy_way_object.lap("way_object:896")
		GpuReadback.add_held(result, source.surface_get_primitive_type(surface) if source != null else Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
				source.surface_get_format(surface) & GpuReadback.CARRIED_FORMAT if source != null else 0)
		LapSpy_way_object.lap("way_object:898")
		result.surface_set_material(surface, mesh.surface_get_material(surface))
	LapSpy_way_object.lap("way_object:899")
	ModelMeshes.mark(result, KitLoad.paths_of(mesh))
	LapSpy_way_object.lap("way_object:900")
	return result

func swing(open: bool, animate: bool) -> void:
	LapSpy_way_object.lap("way_object:903")
	var node: Node3D = get_node_or_null(LEAF_NODE) as Node3D
	LapSpy_way_object.lap("way_object:904")
	if node == null:
		LapSpy_way_object.lap("way_object:905")
		return
	LapSpy_way_object.lap("way_object:906")
	var view: MapRoomView = room_view()
	LapSpy_way_object.lap("way_object:907")
	var leaves: Array[MeshInstance3D] = hung_leaves(node)
	LapSpy_way_object.lap("way_object:908")
	var body: StaticBody3D = node.get_node_or_null("Collider") as StaticBody3D
	LapSpy_way_object.lap("way_object:909")
	if body != null:
		LapSpy_way_object.lap("way_object:910")
		for shape: Node in body.get_children():
			LapSpy_way_object.lap("way_object:911")
			(shape as CollisionShape3D).disabled = open
	LapSpy_way_object.lap("way_object:912")
	if leaves.is_empty():
		LapSpy_way_object.lap("way_object:913")
		node.visible = not open
		LapSpy_way_object.lap("way_object:914")
		InsideOnly.look_again(node)
		LapSpy_way_object.lap("way_object:915")
		return
	LapSpy_way_object.lap("way_object:916")
	WayLid.swing_leaves(view, leaves, open, animate and view != null and is_inside_tree(), open and turns_away())

func turns_away() -> bool:
	LapSpy_way_object.lap("way_object:919")
	var seat := hinge_of(row) if standing_in else face
	LapSpy_way_object.lap("way_object:920")
	var sides := TypedRead.dict(row, "faces")
	LapSpy_way_object.lap("way_object:921")
	var here := TypedRead.dict(sides, seat)
	LapSpy_way_object.lap("way_object:922")
	var frame := TypedRead.text(here, "frame")
	LapSpy_way_object.lap("way_object:923")
	if CaveMouth.knob_of(self, own_face()) != null or not sides.keys().any(func(other: String) -> bool: return other != seat and TypedRead.text(TypedRead.dict(sides, other), "frame") == frame):
		LapSpy_way_object.lap("way_object:924")
		return false
	LapSpy_way_object.lap("way_object:925")
	return TypedRead.text(here, "room") == held_from or open_from(here)

func open_from(side: Dictionary) -> bool:
	LapSpy_way_object.lap("way_object:928")
	if _doors == null or not _doors.has_method(&"is_open") or not _doors.has_method(&"key_of"):
		LapSpy_way_object.lap("way_object:929")
		return false
	LapSpy_way_object.lap("way_object:930")
	var key: String = str(_doors.call(&"key_of", _catalogue, TypedRead.text(side, "room")))
	LapSpy_way_object.lap("way_object:931")
	return bool(_doors.call(&"is_open", key, WayRecords.exit_of(side)))

static func hung_leaves(node: Node) -> Array[MeshInstance3D]:
	LapSpy_way_object.lap("way_object:934")
	var out: Array[MeshInstance3D] = []
	LapSpy_way_object.lap("way_object:935")
	for child: Node in node.get_children():
		LapSpy_way_object.lap("way_object:936")
		if child is MeshInstance3D and Door.of(child) != null:
			LapSpy_way_object.lap("way_object:937")
			out.append(child as MeshInstance3D)
		LapSpy_way_object.lap("way_object:938")
		out.append_array(hung_leaves(child))
	LapSpy_way_object.lap("way_object:939")
	return out

func fade_with_side(node: Node) -> void:
	LapSpy_way_object.lap("way_object:942")
	var view: MapRoomView = room_view()
	LapSpy_way_object.lap("way_object:943")
	var side: int = Grid.SIDES.find(direction())
	LapSpy_way_object.lap("way_object:944")
	if view == null or node == null:
		LapSpy_way_object.lap("way_object:945")
		return
	LapSpy_way_object.lap("way_object:946")
	if side < 0:
		LapSpy_way_object.lap("way_object:947")
		view.note_late_piece()
		LapSpy_way_object.lap("way_object:948")
		return
	LapSpy_way_object.lap("way_object:949")
	for piece: Node in node.find_children("*", "GeometryInstance3D", true, false):
		LapSpy_way_object.lap("way_object:950")
		view.fade_with_side(side, piece as GeometryInstance3D)

const FREE_FRAME: String = "posts"
const FREE_POST: float = 0.24

func free_frame(frame: Dictionary) -> void:
	LapSpy_way_object.lap("way_object:956")
	var said: Array = frame.get("size", []) if frame.get("size") is Array else []
	LapSpy_way_object.lap("way_object:957")
	var width: float = float(said[0]) if said.size() > 1 else window_size().x
	LapSpy_way_object.lap("way_object:958")
	var height: float = float(said[1]) if said.size() > 1 else window_size().y
	LapSpy_way_object.lap("way_object:959")
	var node := Node3D.new()
	LapSpy_way_object.lap("way_object:960")
	node.name = FRAME_NODE
	LapSpy_way_object.lap("way_object:961")
	add_child(node)
	LapSpy_way_object.lap("way_object:962")
	var parts: Array[Transform3D] = []
	LapSpy_way_object.lap("way_object:963")
	for x: float in [-(width + FREE_POST) * 0.5, (width + FREE_POST) * 0.5]:
		LapSpy_way_object.lap("way_object:964")
		parts.append(Transform3D(Basis.from_scale(Vector3(FREE_POST, height + FREE_POST, FREE_POST)), Vector3(x, (height + FREE_POST) * 0.5, 0.0)))
	LapSpy_way_object.lap("way_object:965")
	parts.append(Transform3D(Basis.from_scale(Vector3(width + FREE_POST * 3.0, FREE_POST, FREE_POST * 1.2)), Vector3(0.0, height + FREE_POST * 0.5, 0.0)))
	LapSpy_way_object.lap("way_object:966")
	var tool := SurfaceTool.new()
	LapSpy_way_object.lap("way_object:967")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_way_object.lap("way_object:968")
	var bar := BoxMesh.new()
	LapSpy_way_object.lap("way_object:969")
	for part: Transform3D in parts:
		LapSpy_way_object.lap("way_object:970")
		GpuReadback.append(tool, bar, 0, part)
	LapSpy_way_object.lap("way_object:971")
	tool.generate_normals()
	LapSpy_way_object.lap("way_object:972")
	var posts := MeshInstance3D.new()
	LapSpy_way_object.lap("way_object:973")
	posts.name = "FreeFrame"
	LapSpy_way_object.lap("way_object:974")
	posts.mesh = GpuReadback.made(tool)
	LapSpy_way_object.lap("way_object:975")
	var material: Material = Palette.shade(null, TIMBER.darkened(0.25), 1.0, 0.0, Palette.DETAIL_NONE)
	LapSpy_way_object.lap("way_object:976")
	posts.material_override = material
	LapSpy_way_object.lap("way_object:977")
	posts.set_meta("opaque_material", material)
	LapSpy_way_object.lap("way_object:978")
	node.add_child(posts)
	LapSpy_way_object.lap("way_object:979")
	fade_with_side(node)

class TowerGate:
	const JAMB: float = 0.24
	const LINTEL: float = 0.4
	const PLANKS: int = 5
	const BANDS: Array[float] = [0.5, 1.7, 2.9]
	const BARS: Array[float] = [0.0, 0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.3]
	const RAILS: Array[Vector2] = [Vector2(5.4, 3.5), Vector2(7.1, 3.3)]
	const BITE: float = 0.12
	const OPAQUE: StringName = &"opaque_material"

	static func soffit(passage: Dictionary, x: float) -> float:
		var last := Vector2.ZERO
		for point: Variant in TypedRead.arr(passage, "soffit"):
			var pair: Array = TypedRead.arr_of(point)
			var next := Vector2(TypedRead.num_of(pair[0]), TypedRead.num_of(pair[1]))
			if absf(x) <= next.x:
				return next.y if next.x <= last.x else remap(absf(x), last.x, next.x, last.y, next.y)
			last = next
		return last.y

	static func build(opening: Vector2, passage: Dictionary) -> Node3D:
		var oak := SurfaceTool.new()
		var iron := SurfaceTool.new()
		oak.begin(Mesh.PRIMITIVE_TRIANGLES)
		iron.begin(Mesh.PRIMITIVE_TRIANGLES)
		var half := opening.x * 0.5
		var reach := TypedRead.num(passage, "half")
		var broad := (reach - half - JAMB) / PLANKS
		var block := func(tool: SurfaceTool, at: Vector3, size: Vector3) -> void:
			HouseKitCrown._append_box(tool, size, Transform3D(Basis.IDENTITY, at))
		for hand: float in [-1.0, 1.0]:
			block.call(oak, Vector3(hand * (half + JAMB * 0.5), opening.y * 0.5, 0.0), Vector3(JAMB, opening.y, 0.32))
			for i: int in PLANKS:
				block.call(oak, Vector3(hand * (half + JAMB + broad * (i + 0.5)), opening.y * 0.5, 0.0), Vector3(broad, opening.y, 0.16 + 0.05 * (i % 2)))
			for y: float in BANDS:
				block.call(iron, Vector3(hand * (half + JAMB + reach) * 0.5, y, 0.0), Vector3(reach - half - JAMB, 0.14, 0.27))
			for x: float in BARS:
				if x == 0.0 and hand < 0.0:
					continue
				var foot := opening.y + LINTEL
				var top := soffit(passage, x) + BITE
				block.call(iron, Vector3(hand * x, (foot + top) * 0.5, 0.0), Vector3(0.1, top - foot, 0.1))
		block.call(oak, Vector3(0.0, opening.y + LINTEL * 0.5, 0.0), Vector3(reach * 2.0, LINTEL, 0.36))
		for rail: Vector2 in RAILS:
			block.call(iron, Vector3(0.0, rail.x, 0.0), Vector3(rail.y * 2.0, 0.12, 0.14))
		var node := Node3D.new()
		var tools: Dictionary[String, SurfaceTool] = {"oak": oak, "iron": iron}
		for kind: String in tools:
			var piece := MeshInstance3D.new()
			piece.mesh = GpuReadback.made(tools[kind])
			piece.material_override = HouseScans.material_for(kind)
			piece.set_meta(OPAQUE, piece.material_override)
			node.add_child(piece)
		return node

const PART_FOLDER: String = "house_parts/tharbad/"

static func part_mesh(part: String) -> Mesh:
	LapSpy_way_object.lap("way_object:1039")
	return CaveKit.loaded(PART_FOLDER + part, "res://assets/%s%s.glb" % [PART_FOLDER, part])

static func part_piece(part: String, piece_name: String) -> MeshInstance3D:
	LapSpy_way_object.lap("way_object:1042")
	var mesh := part_mesh(part)
	LapSpy_way_object.lap("way_object:1043")
	if mesh == null:
		LapSpy_way_object.lap("way_object:1044")
		return null
	LapSpy_way_object.lap("way_object:1045")
	var piece := MeshInstance3D.new()
	LapSpy_way_object.lap("way_object:1046")
	piece.name = piece_name
	LapSpy_way_object.lap("way_object:1047")
	piece.mesh = mesh
	LapSpy_way_object.lap("way_object:1048")
	var material: Material = HouseScans.piece_material(mesh)
	LapSpy_way_object.lap("way_object:1049")
	if material != null:
		LapSpy_way_object.lap("way_object:1050")
		piece.material_override = material
		LapSpy_way_object.lap("way_object:1051")
		piece.set_meta("opaque_material", material)
	LapSpy_way_object.lap("way_object:1052")
	return piece

static func gatehouse_node(part: String) -> Node3D:
	LapSpy_way_object.lap("way_object:1055")
	var piece := part_piece(part, "Gatehouse")
	LapSpy_way_object.lap("way_object:1056")
	if piece == null:
		LapSpy_way_object.lap("way_object:1057")
		return null
	LapSpy_way_object.lap("way_object:1058")
	var node := Node3D.new()
	LapSpy_way_object.lap("way_object:1059")
	node.add_child(piece)
	LapSpy_way_object.lap("way_object:1060")
	return node

func great_leaves(node: Node3D, leaves: Dictionary) -> void:
	LapSpy_way_object.lap("way_object:1063")
	var half: float = TypedRead.num(leaves, "half")
	LapSpy_way_object.lap("way_object:1064")
	var high: float = TypedRead.num(leaves, "high")
	LapSpy_way_object.lap("way_object:1065")
	var plane := Transform3D(Basis(), Vector3(0.0, 0.0, TypedRead.num(leaves, "at")))
	LapSpy_way_object.lap("way_object:1066")
	for hand: float in [-1.0, 1.0]:
		LapSpy_way_object.lap("way_object:1067")
		var piece := part_piece(TypedRead.text(leaves, "left" if hand < 0.0 else "right"), "LeafPiece")
		LapSpy_way_object.lap("way_object:1068")
		if piece == null:
			LapSpy_way_object.lap("way_object:1069")
			continue
		LapSpy_way_object.lap("way_object:1070")
		node.add_child(piece)
		LapSpy_way_object.lap("way_object:1071")
		var hinge := Vector3(hand * half, 0.0, 0.0)
		LapSpy_way_object.lap("way_object:1072")
		WayLid.hang_leaf(room_view(), piece, plane, Vector3.DOWN if hand > 0.0 else Vector3.UP, hinge, Vector3.ONE,
			Transform3D(Basis(), -hinge), WayLid.DOOR_SWING)
	LapSpy_way_object.lap("way_object:1074")
	node.add_child(collider(Vector3(half * 2.0, high, 0.3), Vector3(0.0, high * 0.5, plane.origin.z)))

const GATE_TOWER: float = 6.5
const GATE_TOWER_OUT: float = 2.6

func frame_node(ground: Callable) -> void:
	LapSpy_way_object.lap("way_object:1080")
	var frame: Dictionary = row.get("frame", {}) if row.get("frame") is Dictionary else {}
	LapSpy_way_object.lap("way_object:1081")
	if not seats(row).has(face):
		LapSpy_way_object.lap("way_object:1082")
		return
	LapSpy_way_object.lap("way_object:1083")
	if str(frame.get("kind", "")) == "kit_gate":
		LapSpy_way_object.lap("way_object:1084")
		var part := TypedRead.text(HouseKitCrown.gate_model(str(row.get("key", ""))), "gatehouse")
		LapSpy_way_object.lap("way_object:1085")
		if not part.is_empty() and hangs_leaf(row, face) and not covered(row, face):
			LapSpy_way_object.lap("way_object:1086")
			var gate := gatehouse_node(part)
			LapSpy_way_object.lap("way_object:1087")
			if gate != null:
				LapSpy_way_object.lap("way_object:1088")
				gate.name = FRAME_NODE
				LapSpy_way_object.lap("way_object:1089")
				add_child(gate)
				LapSpy_way_object.lap("way_object:1090")
				fade_with_side(gate)
		LapSpy_way_object.lap("way_object:1091")
		return
	LapSpy_way_object.lap("way_object:1092")
	if str(frame.get("kind", "")) == KeptClear.GATE_TOWER:
		LapSpy_way_object.lap("way_object:1093")
		if hangs_leaf(row, face) and not covered(row, face):
			LapSpy_way_object.lap("way_object:1094")
			var gate := TowerGate.build(leaf_size(), TypedRead.dict(frame, "passage"))
			LapSpy_way_object.lap("way_object:1095")
			gate.name = FRAME_NODE
			LapSpy_way_object.lap("way_object:1096")
			add_child(gate)
			LapSpy_way_object.lap("way_object:1097")
			fade_with_side(gate)
		LapSpy_way_object.lap("way_object:1098")
		return
	LapSpy_way_object.lap("way_object:1099")
	if str(frame.get("kind", "")) == FREE_FRAME:
		LapSpy_way_object.lap("way_object:1100")
		free_frame(frame)
		LapSpy_way_object.lap("way_object:1101")
		return
	LapSpy_way_object.lap("way_object:1102")
	if str(frame.get("kind", "")) != "gate_towers":
		LapSpy_way_object.lap("way_object:1103")
		return
	LapSpy_way_object.lap("way_object:1104")
	var piece: String = str(frame.get("piece", ""))
	LapSpy_way_object.lap("way_object:1105")
	var mesh: Mesh = NatureMeshes.mesh(piece) if NatureKit.has(piece) else null
	LapSpy_way_object.lap("way_object:1106")
	if mesh == null:
		LapSpy_way_object.lap("way_object:1107")
		return
	LapSpy_way_object.lap("way_object:1108")
	var node := Node3D.new()
	LapSpy_way_object.lap("way_object:1109")
	node.name = FRAME_NODE
	LapSpy_way_object.lap("way_object:1110")
	add_child(node)
	LapSpy_way_object.lap("way_object:1111")
	var scale_by: float = NatureKit.scale_for(piece, GATE_TOWER)
	LapSpy_way_object.lap("way_object:1112")
	var half: float = window_size().x * 0.5
	LapSpy_way_object.lap("way_object:1113")
	for sign_value: float in [-1.0, 1.0]:
		LapSpy_way_object.lap("way_object:1114")
		var tower := MeshInstance3D.new()
		LapSpy_way_object.lap("way_object:1115")
		tower.name = "GateTower%d" % (1 if sign_value < 0.0 else 2)
		LapSpy_way_object.lap("way_object:1116")
		tower.mesh = mesh
		LapSpy_way_object.lap("way_object:1117")
		var x: float = sign_value * (half + GATE_TOWER_OUT)
		LapSpy_way_object.lap("way_object:1118")
		var at: Vector3 = transform * Vector3(x, 0.0, 0.0)
		LapSpy_way_object.lap("way_object:1119")
		var height: float = float(ground.call(at)) if ground.is_valid() else NAN
		LapSpy_way_object.lap("way_object:1120")
		tower.transform = Transform3D(Basis.from_scale(Vector3.ONE * scale_by), Vector3(x, (height - position.y) / transform.basis.y.length() if is_finite(height) else 0.0, 0.0))
		LapSpy_way_object.lap("way_object:1121")
		var view: MapRoomView = room_view()
		LapSpy_way_object.lap("way_object:1122")
		if view != null:
			LapSpy_way_object.lap("way_object:1123")
			tower.material_override = view.kit_material(mesh)
			LapSpy_way_object.lap("way_object:1124")
			tower.set_meta("opaque_material", tower.material_override)
		LapSpy_way_object.lap("way_object:1125")
		node.add_child(tower)
	LapSpy_way_object.lap("way_object:1126")
	fade_with_side(node)

static func support_usable(box: AABB) -> bool:
	LapSpy_way_object.lap("way_object:1129")
	return box.size.x > 0.0 and box.size.y > 0.0 and box.size.z > 0.0

static func support_cross(sizes: Vector3) -> float:
	LapSpy_way_object.lap("way_object:1132")
	return SUPPORT_THICKNESS / maxf(sizes.x, sizes.z)

static func post_scale(sizes: Vector3, height: float) -> Vector3:
	LapSpy_way_object.lap("way_object:1135")
	var cross: float = support_cross(sizes)
	LapSpy_way_object.lap("way_object:1136")
	return Vector3(cross, height / sizes.y, cross)

static func post_transform(box: AABB, height: float, width: float, side: float, z_offset: float) -> Transform3D:
	LapSpy_way_object.lap("way_object:1139")
	var scaled: Vector3 = post_scale(box.size, height)
	LapSpy_way_object.lap("way_object:1140")
	return Transform3D(Basis.from_scale(scaled), Vector3(side * width * 0.5 - box.get_center().x * scaled.x,
			-box.position.y * scaled.y, z_offset - box.get_center().z * scaled.z))

static func post_depth(box: AABB) -> float:
	LapSpy_way_object.lap("way_object:1144")
	return box.size.z * support_cross(box.size)

static func beam_lies(sizes: Vector3) -> bool:
	LapSpy_way_object.lap("way_object:1147")
	return sizes.x >= sizes.y and sizes.x >= sizes.z

static func beam_span(opening: Vector2) -> float:
	LapSpy_way_object.lap("way_object:1150")
	return opening.x * SUPPORT_BEAM_SPAN

static func beam_scale(sizes: Vector3, opening: Vector2, count: int) -> float:
	LapSpy_way_object.lap("way_object:1153")
	return beam_span(opening) / (float(count) * sizes.x)

static func beam_count(sizes: Vector3, opening: Vector2) -> int:
	LapSpy_way_object.lap("way_object:1156")
	var count: int = 1
	LapSpy_way_object.lap("way_object:1157")
	while sizes.y * beam_scale(sizes, opening, count) > opening.y * SUPPORT_BEAM_HEIGHT:
		LapSpy_way_object.lap("way_object:1158")
		count += 1
	LapSpy_way_object.lap("way_object:1159")
	return count

static func beam_depth(box: AABB, opening: Vector2) -> float:
	LapSpy_way_object.lap("way_object:1162")
	var sizes: Vector3 = box.size
	LapSpy_way_object.lap("way_object:1163")
	if beam_lies(sizes):
		LapSpy_way_object.lap("way_object:1164")
		return sizes.z * beam_scale(sizes, opening, beam_count(sizes, opening))
	LapSpy_way_object.lap("way_object:1165")
	return sizes.z * support_cross(sizes)

static func support_depth(post_box: AABB, beam_box: AABB, opening: Vector2) -> float:
	LapSpy_way_object.lap("way_object:1168")
	return maxf(post_depth(post_box), beam_depth(beam_box, opening))

static func support_offset(leaf_far: float, side_sign: float, depth: float) -> float:
	LapSpy_way_object.lap("way_object:1171")
	return side_sign * (leaf_far + SUPPORT_CLEARANCE + depth * 0.5)

static func standing_beam_transform(box: AABB, opening: Vector2, z_offset: float) -> Transform3D:
	LapSpy_way_object.lap("way_object:1174")
	var sizes: Vector3 = box.size
	LapSpy_way_object.lap("way_object:1175")
	var cross: float = support_cross(sizes)
	LapSpy_way_object.lap("way_object:1176")
	var stretch: float = opening.x / sizes.y
	LapSpy_way_object.lap("way_object:1177")
	var beam_basis := Basis(Vector3(0.0, -cross, 0.0), Vector3(stretch, 0.0, 0.0), Vector3(0.0, 0.0, cross))
	LapSpy_way_object.lap("way_object:1178")
	return Transform3D(beam_basis, Vector3(-stretch * box.get_center().y,
			opening.y - sizes.x * cross * 0.5 + cross * box.get_center().x, z_offset - cross * box.get_center().z))

static func lying_beam_transforms(box: AABB, opening: Vector2, z_offset: float) -> Array[Transform3D]:
	LapSpy_way_object.lap("way_object:1182")
	var sizes: Vector3 = box.size
	LapSpy_way_object.lap("way_object:1183")
	var count: int = beam_count(sizes, opening)
	LapSpy_way_object.lap("way_object:1184")
	var even: float = beam_scale(sizes, opening, count)
	LapSpy_way_object.lap("way_object:1185")
	var span: float = beam_span(opening)
	LapSpy_way_object.lap("way_object:1186")
	var length: float = sizes.x * even
	LapSpy_way_object.lap("way_object:1187")
	var beam_basis := Basis.from_scale(Vector3.ONE * even)
	LapSpy_way_object.lap("way_object:1188")
	var center: Vector3 = box.get_center()
	LapSpy_way_object.lap("way_object:1189")
	var out: Array[Transform3D] = []
	LapSpy_way_object.lap("way_object:1190")
	for index: int in count:
		LapSpy_way_object.lap("way_object:1191")
		var middle := Vector3(-span * 0.5 + (float(index) + 0.5) * length, opening.y - sizes.y * even * 0.5, z_offset)
		LapSpy_way_object.lap("way_object:1192")
		out.append(Transform3D(beam_basis, middle - beam_basis * center))
	LapSpy_way_object.lap("way_object:1193")
	return out

static func beam_transforms(box: AABB, opening: Vector2, z_offset: float) -> Array[Transform3D]:
	LapSpy_way_object.lap("way_object:1196")
	if beam_lies(box.size):
		LapSpy_way_object.lap("way_object:1197")
		return lying_beam_transforms(box, opening, z_offset)
	LapSpy_way_object.lap("way_object:1198")
	var out: Array[Transform3D] = []
	LapSpy_way_object.lap("way_object:1199")
	out.append(standing_beam_transform(box, opening, z_offset))
	LapSpy_way_object.lap("way_object:1200")
	return out

func support_plane(post_box: AABB, beam_box: AABB, opening: Vector3) -> float:
	LapSpy_way_object.lap("way_object:1203")
	var depth: float = support_depth(post_box, beam_box, Vector2(opening.x, opening.y))
	LapSpy_way_object.lap("way_object:1204")
	var leaf: Dictionary = row.get("leaf", {}) if row.get("leaf") is Dictionary else {}
	LapSpy_way_object.lap("way_object:1205")
	var leaf_kind: String = str(leaf.get("kind", "none"))
	LapSpy_way_object.lap("way_object:1206")
	if leaf_kind == "none" or leaf_kind.is_empty():
		LapSpy_way_object.lap("way_object:1207")
		return 0.0
	LapSpy_way_object.lap("way_object:1208")
	var leaf_face: String = hinge_of(row)
	LapSpy_way_object.lap("way_object:1209")
	if leaf_face.is_empty() or not TypedRead.dict(row, "faces").has(leaf_face):
		LapSpy_way_object.lap("way_object:1210")
		leaf_face = face
	LapSpy_way_object.lap("way_object:1211")
	var leaf_window: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(row, "faces"), leaf_face), "window")
	LapSpy_way_object.lap("way_object:1212")
	var leaf_depth: float = TypedRead.num(leaf_window, "depth", opening.z)
	LapSpy_way_object.lap("way_object:1213")
	var leaf_far: float = leaf_depth * 0.5 + thickness_of(row, leaf_face) * 0.5
	LapSpy_way_object.lap("way_object:1214")
	var side_sign: float = 1.0 if leaf_face == face else -1.0
	LapSpy_way_object.lap("way_object:1215")
	return support_offset(leaf_far, side_sign, depth)

func add_support_posts(node: Node3D, mesh: Mesh, box: AABB, opening: Vector3, z_offset: float) -> void:
	LapSpy_way_object.lap("way_object:1218")
	for side: float in [-1.0, 1.0]:
		LapSpy_way_object.lap("way_object:1219")
		var post := MeshInstance3D.new()
		LapSpy_way_object.lap("way_object:1220")
		post.name = "Post%d" % (1 if side < 0.0 else 2)
		LapSpy_way_object.lap("way_object:1221")
		post.mesh = mesh
		LapSpy_way_object.lap("way_object:1222")
		post.transform = post_transform(box, opening.y, opening.x, side, z_offset)
		LapSpy_way_object.lap("way_object:1223")
		node.add_child(post)

func add_support_beam(node: Node3D, mesh: Mesh, box: AABB, opening: Vector3, z_offset: float) -> void:
	LapSpy_way_object.lap("way_object:1226")
	var made: Array[Transform3D] = beam_transforms(box, Vector2(opening.x, opening.y), z_offset)
	LapSpy_way_object.lap("way_object:1227")
	for index: int in made.size():
		LapSpy_way_object.lap("way_object:1228")
		var beam := MeshInstance3D.new()
		LapSpy_way_object.lap("way_object:1229")
		beam.name = "Beam" if index == 0 else "Beam%d" % (index + 1)
		LapSpy_way_object.lap("way_object:1230")
		beam.mesh = mesh
		LapSpy_way_object.lap("way_object:1231")
		beam.transform = made[index]
		LapSpy_way_object.lap("way_object:1232")
		node.add_child(beam)

func skin_support(node: Node3D) -> void:
	LapSpy_way_object.lap("way_object:1235")
	var view: MapRoomView = room_view()
	LapSpy_way_object.lap("way_object:1236")
	if view != null:
		LapSpy_way_object.lap("way_object:1237")
		for part: Node in node.get_children():
			LapSpy_way_object.lap("way_object:1238")
			var piece: MeshInstance3D = part as MeshInstance3D
			LapSpy_way_object.lap("way_object:1239")
			var skin: ShaderMaterial = view.kit_material(piece.mesh)
			LapSpy_way_object.lap("way_object:1240")
			piece.material_override = skin
			LapSpy_way_object.lap("way_object:1241")
			piece.set_meta("opaque_material", skin)
	LapSpy_way_object.lap("way_object:1242")
	fade_with_side(node)

func show_support(now: String) -> void:
	LapSpy_way_object.lap("way_object:1245")
	var support: Node3D = get_node_or_null(SUPPORT_NODE) as Node3D
	LapSpy_way_object.lap("way_object:1246")
	if support == null:
		LapSpy_way_object.lap("way_object:1247")
		return
	LapSpy_way_object.lap("way_object:1248")
	var stands: bool = now != WALLED and now != COVER
	LapSpy_way_object.lap("way_object:1249")
	if stands and support_kept:
		LapSpy_way_object.lap("way_object:1250")
		support.set_meta(InsideOnly.STANDING, true)
		LapSpy_way_object.lap("way_object:1251")
		InsideOnly.tag(support, PackedStringArray([own_room()]))
		LapSpy_way_object.lap("way_object:1252")
		return
	LapSpy_way_object.lap("way_object:1253")
	InsideOnly.untag(support)
	LapSpy_way_object.lap("way_object:1254")
	support.visible = stands

func support_node() -> void:
	LapSpy_way_object.lap("way_object:1257")
	if get_node_or_null(SUPPORT_NODE) != null:
		LapSpy_way_object.lap("way_object:1258")
		return
	LapSpy_way_object.lap("way_object:1259")
	var support: Dictionary = TypedRead.dict(row, "support")
	LapSpy_way_object.lap("way_object:1260")
	if support.is_empty() or face != TypedRead.text(support, "face"):
		LapSpy_way_object.lap("way_object:1261")
		return
	LapSpy_way_object.lap("way_object:1262")
	var post_mesh: Mesh = NatureMeshes.installed(TypedRead.text(support, "post"))
	LapSpy_way_object.lap("way_object:1263")
	var beam_mesh: Mesh = NatureMeshes.installed(TypedRead.text(support, "beam"))
	LapSpy_way_object.lap("way_object:1264")
	if post_mesh == null or beam_mesh == null:
		LapSpy_way_object.lap("way_object:1265")
		return
	LapSpy_way_object.lap("way_object:1266")
	var post_box: AABB = post_mesh.get_aabb()
	LapSpy_way_object.lap("way_object:1267")
	var beam_box: AABB = beam_mesh.get_aabb()
	LapSpy_way_object.lap("way_object:1268")
	if not support_usable(post_box) or not support_usable(beam_box):
		LapSpy_way_object.lap("way_object:1269")
		return
	LapSpy_way_object.lap("way_object:1270")
	var opening: Vector3 = window_size()
	LapSpy_way_object.lap("way_object:1271")
	if opening.x <= 0.0 or opening.y <= 0.0:
		LapSpy_way_object.lap("way_object:1272")
		return
	LapSpy_way_object.lap("way_object:1273")
	var z_offset: float = support_plane(post_box, beam_box, opening)
	LapSpy_way_object.lap("way_object:1274")
	var node := Node3D.new()
	LapSpy_way_object.lap("way_object:1275")
	node.name = SUPPORT_NODE
	LapSpy_way_object.lap("way_object:1276")
	add_child(node)
	LapSpy_way_object.lap("way_object:1277")
	show_support(shown)
	LapSpy_way_object.lap("way_object:1278")
	add_support_posts(node, post_mesh, post_box, opening, z_offset)
	LapSpy_way_object.lap("way_object:1279")
	add_support_beam(node, beam_mesh, beam_box, opening, z_offset)
	LapSpy_way_object.lap("way_object:1280")
	skin_support(node)

func marker() -> Node3D:
	LapSpy_way_object.lap("way_object:1283")
	var view: MapRoomView = room_view()
	LapSpy_way_object.lap("way_object:1284")
	if view != null and view.get_node_or_null(RoomExits.WAY_OUT + direction()) != null:
		LapSpy_way_object.lap("way_object:1285")
		return null
	LapSpy_way_object.lap("way_object:1286")
	var holder := Node3D.new()
	LapSpy_way_object.lap("way_object:1287")
	holder.name = MARKER_NODE
	LapSpy_way_object.lap("way_object:1288")
	add_child(holder)
	LapSpy_way_object.lap("way_object:1289")
	RoomExits.way_marker(view, _catalogue, str((row["faces"][face] as Dictionary).get("far", "")), Vector3.UP * (window_size().y * 0.5), holder)
	LapSpy_way_object.lap("way_object:1290")
	return holder

func follow(catalogue: MapCatalogue, doors: Node, discovery: DiscoveryPolicy) -> void:
	LapSpy_way_object.lap("way_object:1293")
	unwatch()
	LapSpy_way_object.lap("way_object:1294")
	_catalogue = catalogue
	LapSpy_way_object.lap("way_object:1295")
	_doors = doors
	LapSpy_way_object.lap("way_object:1296")
	_discovery = discovery
	LapSpy_way_object.lap("way_object:1297")
	InsideOnly.face_exit(self, catalogue, own_room(), direction())
	LapSpy_way_object.lap("way_object:1298")
	support_node()
	LapSpy_way_object.lap("way_object:1299")
	if _doors != null and _doors.has_method(&"watch"):
		LapSpy_way_object.lap("way_object:1300")
		_watched = door_keys()
		LapSpy_way_object.lap("way_object:1301")
		_doors.call(&"watch", self, _watched)
	LapSpy_way_object.lap("way_object:1302")
	if _discovery != null and not _discovery.secrets_changed.is_connected(_on_secrets):
		LapSpy_way_object.lap("way_object:1303")
		_discovery.secrets_changed.connect(_on_secrets)
	LapSpy_way_object.lap("way_object:1304")
	refresh()

func _on_secrets(_id: String, _direction: String) -> void:
	LapSpy_way_object.lap("way_object:1307")
	refresh()

func refresh() -> void:
	LapSpy_way_object.lap("way_object:1310")
	if not draws_face(row, face):
		LapSpy_way_object.lap("way_object:1311")
		return
	LapSpy_way_object.lap("way_object:1312")
	if label == null and _catalogue != null and is_found() and room_view() != null:
		LapSpy_way_object.lap("way_object:1313")
		labelled(room_view())
	LapSpy_way_object.lap("way_object:1314")
	draw_state(held_open or is_open(), is_found())

static func hold_open(view: Node3D, open: bool, from: String = "") -> void:
	LapSpy_way_object.lap("way_object:1317")
	for way: WayObject in of_view(view):
		LapSpy_way_object.lap("way_object:1318")
		way.held_open = open
		LapSpy_way_object.lap("way_object:1319")
		way.held_from = from if open else ""
		LapSpy_way_object.lap("way_object:1320")
		way.refresh()

static func open_at(view: Node3D, direction: String) -> bool:
	LapSpy_way_object.lap("way_object:1323")
	for way: WayObject in of_view(view):
		LapSpy_way_object.lap("way_object:1324")
		if way.exit_direction() == direction and draws_face(way.row, way.face) and WayRecords.shuts(way.row) and (way.held_open or way.is_open()):
			LapSpy_way_object.lap("way_object:1325")
			return true
	LapSpy_way_object.lap("way_object:1326")
	return false

func is_open() -> bool:
	LapSpy_way_object.lap("way_object:1329")
	if not WayRecords.shuts(row):
		LapSpy_way_object.lap("way_object:1330")
		return true
	LapSpy_way_object.lap("way_object:1331")
	return door_sides().any(open_from)

func is_found() -> bool:
	LapSpy_way_object.lap("way_object:1334")
	return _discovery != null and _discovery.row_shown(row, func() -> bool: return HouseDoor.in_whole_wall(_catalogue, row, own_room()))

func own_room() -> String:
	LapSpy_way_object.lap("way_object:1337")
	return TypedRead.text(TypedRead.dict(TypedRead.dict(row, "faces"), face), "room")

func direction() -> String:
	LapSpy_way_object.lap("way_object:1340")
	return str((row["faces"][face] as Dictionary).get("dir", ""))

func exit_direction() -> String:
	LapSpy_way_object.lap("way_object:1343")
	return WayRecords.exit_of(row["faces"][face] as Dictionary)

func room_view() -> MapRoomView:
	LapSpy_way_object.lap("way_object:1346")
	var holder: Node = get_parent()
	LapSpy_way_object.lap("way_object:1347")
	return holder.get_parent() as MapRoomView if holder != null else null

func leaf_kind() -> String:
	LapSpy_way_object.lap("way_object:1350")
	var leaf: Dictionary = seated_leaf(row, face)
	LapSpy_way_object.lap("way_object:1351")
	var found_as: String = str(WayLid.FOUND_AS.get(str(leaf.get("found_leaf", "")), ""))
	LapSpy_way_object.lap("way_object:1352")
	if not found_as.is_empty() and secret_way() and is_found():
		LapSpy_way_object.lap("way_object:1353")
		return found_as
	LapSpy_way_object.lap("way_object:1354")
	return str(leaf.get("kind", ""))

func leaf_material() -> String:
	LapSpy_way_object.lap("way_object:1357")
	var leaf: Dictionary = seated_leaf(row, face)
	LapSpy_way_object.lap("way_object:1358")
	if leaf_kind() != str(leaf.get("kind", "")) and not str(leaf.get("found_material", "")).is_empty():
		LapSpy_way_object.lap("way_object:1359")
		return str(leaf["found_material"])
	LapSpy_way_object.lap("way_object:1360")
	return str(leaf.get("material", ""))

func secret_way() -> bool:
	LapSpy_way_object.lap("way_object:1363")
	for f: String in faces():
		LapSpy_way_object.lap("way_object:1364")
		if bool((row["faces"][f] as Dictionary).get("secret", false)):
			LapSpy_way_object.lap("way_object:1365")
			return true
	LapSpy_way_object.lap("way_object:1366")
	return false

func leaf_size() -> Vector2:
	LapSpy_way_object.lap("way_object:1369")
	var open: Dictionary = opening_of(row, face, _catalogue)
	LapSpy_way_object.lap("way_object:1370")
	return Vector2(float(open["width"]), float(open["height"]))

func wall_family(view: MapRoomView) -> String:
	LapSpy_way_object.lap("way_object:1373")
	if str((row["faces"][face] as Dictionary).get("wall", "")) == NOTHING:
		LapSpy_way_object.lap("way_object:1374")
		return ""
	LapSpy_way_object.lap("way_object:1375")
	var side: int = Grid.SIDES.find(direction())
	LapSpy_way_object.lap("way_object:1376")
	var family: String = view.cave_sides[side] if side >= 0 and side < view.cave_sides.size() else ""
	LapSpy_way_object.lap("way_object:1377")
	if family.is_empty() or not WallKits.available(family):
		LapSpy_way_object.lap("way_object:1378")
		family = view.masonry if WallKits.available(view.masonry) else ""
	LapSpy_way_object.lap("way_object:1379")
	return family

func labelled(view: MapRoomView) -> void:
	LapSpy_way_object.lap("way_object:1382")
	if not draws_face(row, face):
		LapSpy_way_object.lap("way_object:1383")
		return
	LapSpy_way_object.lap("way_object:1384")
	if _catalogue != null and _catalogue.discovering() and not _catalogue.drawn(own_room()):
		LapSpy_way_object.lap("way_object:1385")
		return
	LapSpy_way_object.lap("way_object:1386")
	var side: int = Grid.SIDES.find(direction())
	LapSpy_way_object.lap("way_object:1387")
	if side < 0 or side >= view.door_entries.size():
		LapSpy_way_object.lap("way_object:1388")
		return
	LapSpy_way_object.lap("way_object:1389")
	var entry: Dictionary = view.door_entries[side]
	LapSpy_way_object.lap("way_object:1390")
	if entry.is_empty() and _catalogue != null and is_found():
		LapSpy_way_object.lap("way_object:1391")
		entry = KnownExits.entry_on(_catalogue, str((row["faces"][face] as Dictionary).get("room", "")), side)
	LapSpy_way_object.lap("way_object:1392")
	if exit_direction() == "up" and _catalogue != null and is_found():
		LapSpy_way_object.lap("way_object:1393")
		entry = {"label": KnownExits.label(_catalogue, own_room(), "up")}
	LapSpy_way_object.lap("way_object:1394")
	if entry.is_empty() or int(entry.get("shown_face", 0)) != 0:
		LapSpy_way_object.lap("way_object:1395")
		return
	LapSpy_way_object.lap("way_object:1396")
	var text: String = str(entry.get("label", ""))
	LapSpy_way_object.lap("way_object:1397")
	if text.is_empty():
		LapSpy_way_object.lap("way_object:1398")
		return
	LapSpy_way_object.lap("way_object:1399")
	var secret: bool = bool((row["faces"][face] as Dictionary).get("secret", false))
	LapSpy_way_object.lap("way_object:1400")
	label = RoomExits.marker_label(text, Vector3.UP * (window_size().y + 0.45), Color("aad6d5") if secret else Color("d0c9ae"), self)
	LapSpy_way_object.lap("way_object:1401")
	label.name = "WayLabel"

func faces() -> Array:
	LapSpy_way_object.lap("way_object:1404")
	return (row.get("faces", {}) as Dictionary).keys()

func window_size(of_face: String = face) -> Vector3:
	LapSpy_way_object.lap("way_object:1407")
	var face_row: Dictionary = row["faces"][of_face]
	LapSpy_way_object.lap("way_object:1408")
	var mouth: Dictionary = mouth_of(_catalogue, face_row)
	LapSpy_way_object.lap("way_object:1409")
	if not mouth.is_empty():
		LapSpy_way_object.lap("way_object:1410")
		return Vector3(float(mouth["width"]), float(mouth["height"]), float(mouth["depth"]))
	LapSpy_way_object.lap("way_object:1411")
	var window: Dictionary = face_row.get("window", {})
	LapSpy_way_object.lap("way_object:1412")
	return Vector3(float(window.get("width", 1.4)), float(window.get("height", 2.4)), float(window["depth"]))

func cover_node() -> Node3D:
	LapSpy_way_object.lap("way_object:1415")
	var size: Vector3 = window_size()
	LapSpy_way_object.lap("way_object:1416")
	var cover: Dictionary = row["faces"][face]["cover"]
	LapSpy_way_object.lap("way_object:1417")
	var node := Node3D.new()
	LapSpy_way_object.lap("way_object:1418")
	node.name = COVER_NODE
	LapSpy_way_object.lap("way_object:1419")
	node.set_meta("cover", cover)
	LapSpy_way_object.lap("way_object:1420")
	add_child(node)
	LapSpy_way_object.lap("way_object:1421")
	var view: MapRoomView = room_view()
	LapSpy_way_object.lap("way_object:1422")
	match str(cover.get("of", "")):
		"leaf":
			LapSpy_way_object.lap("way_object:1424")
			if view == null:
				LapSpy_way_object.lap("way_object:1425")
				return node
			LapSpy_way_object.lap("way_object:1426")
			var side: int = Grid.SIDES.find(direction())
			LapSpy_way_object.lap("way_object:1427")
			var leaf: Dictionary = unfinished(seated_leaf(row, face))
			LapSpy_way_object.lap("way_object:1428")
			if WayLooks.cover(view, node, side, TypedRead.text(cover, "word")) or WayLooks.build(view, node, side, leaf, str(leaf.get("kind", "")),
					str(leaf.get("material", "")), leaf_size(), wall_family(view), true, _catalogue):
				LapSpy_way_object.lap("way_object:1430")
				node.add_child(collider(size, Vector3(0.0, size.y * 0.5, size.z * 0.5)))
		"kit":
			LapSpy_way_object.lap("way_object:1432")
			kit_cover(node, cover, size, view)
		"course":
			LapSpy_way_object.lap("way_object:1434")
			course_cover(node, cover, size, view)
			LapSpy_way_object.lap("way_object:1435")
			run_behind(node, TypedRead.dict(cover, "behind"))
		"ring":
			LapSpy_way_object.lap("way_object:1437")
			ring_cover(node, cover)
			LapSpy_way_object.lap("way_object:1438")
			own_bay(node, TypedRead.dict(cover, "bay"), view)
	LapSpy_way_object.lap("way_object:1439")
	return node

func run_behind(node: Node3D, run: Dictionary) -> void:
	LapSpy_way_object.lap("way_object:1442")
	if run.is_empty():
		LapSpy_way_object.lap("way_object:1443")
		return
	LapSpy_way_object.lap("way_object:1444")
	var behind := Node3D.new()
	LapSpy_way_object.lap("way_object:1445")
	behind.name = "Behind"
	LapSpy_way_object.lap("way_object:1446")
	node.add_child(behind)
	LapSpy_way_object.lap("way_object:1447")
	ring_cover(behind, run)

func own_bay(node: Node3D, bay: Dictionary, view: MapRoomView) -> void:
	LapSpy_way_object.lap("way_object:1450")
	if bay.is_empty():
		LapSpy_way_object.lap("way_object:1451")
		return
	LapSpy_way_object.lap("way_object:1452")
	var own := Node3D.new()
	LapSpy_way_object.lap("way_object:1453")
	own.name = "OwnBay"
	LapSpy_way_object.lap("way_object:1454")
	node.add_child(own)
	LapSpy_way_object.lap("way_object:1455")
	kit_cover(own, bay, bay_size(bay), view)

static func bay_size(bay: Dictionary) -> Vector3:
	LapSpy_way_object.lap("way_object:1458")
	return Vector3(TypedRead.num(bay, "width"), TypedRead.num(bay, "height"), 0.0)

func kit_cover(node: Node3D, cover: Dictionary, size: Vector3, view: MapRoomView) -> void:
	LapSpy_way_object.lap("way_object:1461")
	var family: String = str(cover.get("family", ""))
	LapSpy_way_object.lap("way_object:1462")
	if not WallKits.available(family):
		LapSpy_way_object.lap("way_object:1463")
		return
	LapSpy_way_object.lap("way_object:1464")
	var made: Array = cover_cut(row, face, cover, size)
	LapSpy_way_object.lap("way_object:1465")
	if made.is_empty():
		LapSpy_way_object.lap("way_object:1466")
		return
	LapSpy_way_object.lap("way_object:1467")
	var mesh: Mesh = made[0]
	LapSpy_way_object.lap("way_object:1468")
	var cut: Mesh = made[1]
	LapSpy_way_object.lap("way_object:1469")
	var span: Vector2 = made[2]
	LapSpy_way_object.lap("way_object:1470")
	var piece := MeshInstance3D.new()
	LapSpy_way_object.lap("way_object:1471")
	piece.name = "CoverPiece"
	LapSpy_way_object.lap("way_object:1472")
	piece.mesh = cut
	LapSpy_way_object.lap("way_object:1473")
	if view != null:
		LapSpy_way_object.lap("way_object:1474")
		var rng := RandomNumberGenerator.new()
		LapSpy_way_object.lap("way_object:1475")
		rng.seed = (str(row.get("key", "")) + ":face-cover").hash()
		LapSpy_way_object.lap("way_object:1476")
		var shade: int = 1 + rng.randi() % 3
		LapSpy_way_object.lap("way_object:1477")
		var coursed: ShaderMaterial = coursed_material(cover, mesh, size.x, span, shade)
		LapSpy_way_object.lap("way_object:1478")
		piece.material_override = coursed if coursed != null else view.shaded_material(mesh, shade)
	LapSpy_way_object.lap("way_object:1479")
	node.add_child(piece)
	LapSpy_way_object.lap("way_object:1480")
	node.add_child(collider(Vector3(size.x, size.y, span.y - span.x), Vector3(0.0, size.y * 0.5, (span.x + span.y) * 0.5)))

static func cover_cut(row_in: Dictionary, f: String, cover: Dictionary, size: Vector3) -> Array:
	LapSpy_way_object.lap("way_object:1483")
	var family: String = str(cover.get("family", ""))
	LapSpy_way_object.lap("way_object:1484")
	var mesh: Mesh = CaveKit.mesh("wall", family, str(cover.get("kit", "")))
	LapSpy_way_object.lap("way_object:1485")
	if mesh != null and mesh.get_aabb().size.x < COVER_WHOLE * CaveKit.SEGMENT:
		LapSpy_way_object.lap("way_object:1486")
		mesh = CaveKit.mesh("wall", family)
	LapSpy_way_object.lap("way_object:1487")
	if mesh == null:
		LapSpy_way_object.lap("way_object:1488")
		return []
	LapSpy_way_object.lap("way_object:1489")
	var span: Vector2 = cover_span(row_in, f, float((cover["reach"] as Array)[0]))
	LapSpy_way_object.lap("way_object:1490")
	var key: String = "cut:%.3f:%.3f:%.3f:%.3f" % [size.x, size.y, span.x, span.y]
	LapSpy_way_object.lap("way_object:1491")
	var cut: Mesh = cut_of(mesh, key, cut_to_window.bind(mesh, Vector2(size.x, size.y), span))
	LapSpy_way_object.lap("way_object:1492")
	return [] if cut == null else [mesh, cut, span]

static func coursed_material(cover: Dictionary, mesh: Mesh, width: float, span: Vector2, shade: int = 0) -> ShaderMaterial:
	LapSpy_way_object.lap("way_object:1495")
	var kit: String = CaveKit.kit_of(mesh)
	LapSpy_way_object.lap("way_object:1496")
	var path: String = WallKits.path_of(kit, "wall")
	LapSpy_way_object.lap("way_object:1497")
	if HouseScans.piece_material(mesh) != null:
		LapSpy_way_object.lap("way_object:1498")
		return null
	LapSpy_way_object.lap("way_object:1499")
	if not SideFinish.coursed(path):
		LapSpy_way_object.lap("way_object:1500")
		return faced_material(TypedRead.arr(cover, "look"), mesh, path, shade)
	LapSpy_way_object.lap("way_object:1501")
	var tint: Color = WallKits.tint_of(kit) * SideFinish.tone_of(TypedRead.arr(cover, "look"))
	LapSpy_way_object.lap("way_object:1502")
	var box: AABB = mesh.get_aabb()
	LapSpy_way_object.lap("way_object:1503")
	var press: float = cut_press(box, span)
	LapSpy_way_object.lap("way_object:1504")
	return Palette.coursed_over(SideFinish.finish_of(mesh, path, tint, 1.0),
			Vector4(cut_start(box, width), box.size.x, box.position.x, box.size.y), Vector3(span.x - press * box.position.z, press, box.position.y))

static func faced_material(look: Array, mesh: Mesh, path: String, shade: int) -> ShaderMaterial:
	LapSpy_way_object.lap("way_object:1508")
	var kit: String = CaveKit.kit_of(mesh)
	LapSpy_way_object.lap("way_object:1509")
	if look.is_empty() or path.is_empty():
		LapSpy_way_object.lap("way_object:1510")
		return null
	LapSpy_way_object.lap("way_object:1511")
	var own: bool = WallKits.own_colour(kit)
	LapSpy_way_object.lap("way_object:1512")
	var colours: Array = SideFinish.look_colour(look)
	LapSpy_way_object.lap("way_object:1513")
	var tint: Color = WallKits.tint_of(kit) if own else colours[0] as Color
	LapSpy_way_object.lap("way_object:1514")
	var step: Color = Color.WHITE if WallKits.even(kit) else Palette.WALL_SHADES[clampi(shade, 0, Palette.WALL_SHADES.size() - 1)]
	LapSpy_way_object.lap("way_object:1515")
	return SideFinish.face_material(mesh, path, WallKits.stone_of(kit), tint * step * SideFinish.tone_of(look), 1.0 if own else float(colours[1]))

static func cut_press(box: AABB, span: Vector2) -> float:
	LapSpy_way_object.lap("way_object:1518")
	return minf(1.0, (span.y - span.x) / maxf(box.size.z, 0.001))

static func cut_start(box: AABB, width: float) -> float:
	LapSpy_way_object.lap("way_object:1521")
	return -ceili(width / box.size.x) * box.size.x * 0.5

static func cut_of(source: Mesh, key: String, make: Callable) -> Mesh:
	LapSpy_way_object.lap("way_object:1524")
	if ModelMeshes.is_stand_in(source):
		LapSpy_way_object.lap("way_object:1525")
		return ModelMeshes.derived(source, make)
	LapSpy_way_object.lap("way_object:1526")
	return ModelMeshes.keep(_made, "%s:%s" % [key, source.resource_path if not source.resource_path.is_empty() else str(source.get_instance_id())], make)

static func board_of(row_in: Dictionary, f: String, catalogue: MapCatalogue = null) -> Vector3:
	LapSpy_way_object.lap("way_object:1529")
	var open: Dictionary = opening_of(row_in, f, catalogue)
	LapSpy_way_object.lap("way_object:1530")
	return Vector3(float(open["width"]), float(open["height"]), thickness_of(row_in, f))

static func gate_leaf(kind: String, leaf: Dictionary, board: Vector3) -> Mesh:
	LapSpy_way_object.lap("way_object:1533")
	var gate: Mesh = leaf_model(leaf_piece(kind == "palisade_gate", str(leaf.get("named", ""))), board.x, board.y)
	LapSpy_way_object.lap("way_object:1534")
	return gate if gate != null else gate_mesh(board.x, board.y)

static func prepare(catalogue: MapCatalogue) -> Array[Callable]:
	LapSpy_way_object.lap("way_object:1537")
	var out: Array[Callable] = [func() -> void: woven_source(), func() -> void: web_material()]
	LapSpy_way_object.lap("way_object:1538")
	out.append_array(WayRubbleLook.warm_pieces())
	LapSpy_way_object.lap("way_object:1539")
	for row_in: Variant in WayRecords.sides(catalogue).values():
		LapSpy_way_object.lap("way_object:1540")
		if not row_in is Dictionary:
			LapSpy_way_object.lap("way_object:1541")
			continue
		LapSpy_way_object.lap("way_object:1542")
		var row_dict: Dictionary = placed(catalogue, row_in as Dictionary)
		LapSpy_way_object.lap("way_object:1543")
		var faces_of: Dictionary = row_dict.get("faces", {}) if row_dict.get("faces") is Dictionary else {}
		LapSpy_way_object.lap("way_object:1544")
		for f: String in faces_of:
			LapSpy_way_object.lap("way_object:1545")
			if draws_face(row_dict, f) and refusal(row_dict, f).is_empty():
				LapSpy_way_object.lap("way_object:1546")
				out.append(prepare_face.bind(row_dict, f))
	LapSpy_way_object.lap("way_object:1547")
	return out

static func prepare_face(row_in: Dictionary, f: String) -> void:
	LapSpy_way_object.lap("way_object:1550")
	var face_row: Dictionary = row_in["faces"][f]
	LapSpy_way_object.lap("way_object:1551")
	var cover: Variant = face_row.get("cover")
	LapSpy_way_object.lap("way_object:1552")
	if cover is Dictionary and str((cover as Dictionary).get("of", "")) == "kit" and WallKits.available(str((cover as Dictionary).get("family", ""))):
		LapSpy_way_object.lap("way_object:1553")
		var window: Dictionary = face_row.get("window", {})
		LapSpy_way_object.lap("way_object:1554")
		cover_cut(row_in, f, cover, Vector3(float(window.get("width", 1.4)), float(window.get("height", 2.4)), float(window["depth"])))
	LapSpy_way_object.lap("way_object:1555")
	var behind: Dictionary = TypedRead.dict(course_cover_of(row_in, f), "behind")
	LapSpy_way_object.lap("way_object:1556")
	if not behind.is_empty():
		LapSpy_way_object.lap("way_object:1557")
		ring_cut(behind)
	LapSpy_way_object.lap("way_object:1558")
	var ring: Dictionary = ring_cover_of(row_in, f)
	LapSpy_way_object.lap("way_object:1559")
	if not ring.is_empty():
		LapSpy_way_object.lap("way_object:1560")
		ring_cut(ring)
		LapSpy_way_object.lap("way_object:1561")
		var bay: Dictionary = TypedRead.dict(ring, "bay")
		LapSpy_way_object.lap("way_object:1562")
		if not bay.is_empty() and WallKits.available(TypedRead.text(bay, "family")):
			LapSpy_way_object.lap("way_object:1563")
			cover_cut(row_in, f, bay, bay_size(bay))
	LapSpy_way_object.lap("way_object:1564")
	var leaf: Dictionary = seated_leaf(row_in, f)
	LapSpy_way_object.lap("way_object:1565")
	var kind: String = str(leaf.get("kind", ""))
	LapSpy_way_object.lap("way_object:1566")
	if WayRecords.hangs_own_gate(row_in, f):
		LapSpy_way_object.lap("way_object:1567")
		own_gate_mesh(TypedRead.dict(leaf, "hung"))
		LapSpy_way_object.lap("way_object:1568")
		return
	LapSpy_way_object.lap("way_object:1569")
	if not str(leaf.get("file", "")).is_empty():
		LapSpy_way_object.lap("way_object:1570")
		return
	LapSpy_way_object.lap("way_object:1571")
	var board: Vector3 = board_of(row_in, f)
	LapSpy_way_object.lap("way_object:1572")
	if kind in GATE_LEAVES:
		LapSpy_way_object.lap("way_object:1573")
		gate_leaf(kind, leaf, board)
	elif kind in ["cloth", "curtain"]:
		LapSpy_way_object.lap("way_object:1575")
		hanging_sheet(board.x, board.y, "folded")

static func cover_span(row_in: Dictionary, f: String, half: float) -> Vector2:
	LapSpy_way_object.lap("way_object:1578")
	var back: float = 0.0
	LapSpy_way_object.lap("way_object:1579")
	for seat: String in seats(row_in):
		LapSpy_way_object.lap("way_object:1580")
		if seat != f and hangs_leaf(row_in, seat) and not covered(row_in, seat):
			LapSpy_way_object.lap("way_object:1581")
			back = minf(back, -leaf_end(row_in, seat) - COVER_CLEAR)
	LapSpy_way_object.lap("way_object:1582")
	return Vector2(minf(-half, back - COVER_THIN), back)

static func leaf_end(row_in: Dictionary, seat: String) -> float:
	LapSpy_way_object.lap("way_object:1585")
	var window := TypedRead.dict(TypedRead.dict(TypedRead.dict(row_in, "faces"), seat), "window")
	LapSpy_way_object.lap("way_object:1586")
	if window.has("near") and TypedRead.text(seated_leaf(row_in, seat), "kind") in WayLooks.HUNG_BY_THE_JAMB:
		LapSpy_way_object.lap("way_object:1587")
		return maxf(0.0, thickness_of(row_in, seat) - TypedRead.num(window, "near"))
	LapSpy_way_object.lap("way_object:1588")
	return 0.0

const WINDOW_PLANES: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, -1), Vector2i(1, 1)]

const COVER_CLEAR: float = 0.01

const COVER_THIN: float = 0.04

const PRESSED_BACK: float = 0.05

const SEEN_THROUGH: Array[String] = ["fence"]

const COVER_TOLERANCE: float = 0.05

const CUT_LEAST: float = 0.001

const ON_THE_CUT: float = 0.0001

const LAYER_SLACK: float = 0.01

static func cut_to_window(wall: Mesh, window: Vector2, span: Vector2, low: float = 0.0, layers: int = 1, closed: bool = false, stretch: float = 1.0) -> ArrayMesh:
	LapSpy_way_object.lap("way_object:1609")
	var box: AABB = wall.get_aabb()
	LapSpy_way_object.lap("way_object:1610")
	if box.size.x <= 0.01 or box.size.y <= 0.01:
		LapSpy_way_object.lap("way_object:1611")
		return null
	LapSpy_way_object.lap("way_object:1612")
	var across: int = ceili(window.x / box.size.x)
	LapSpy_way_object.lap("way_object:1613")
	var up: int = ceili((window.y / stretch + low - CUT_LEAST) / box.size.y)
	LapSpy_way_object.lap("way_object:1614")
	var limits: Array[float] = [-window.x * 0.5, window.x * 0.5, 0.0, window.y]
	LapSpy_way_object.lap("way_object:1615")
	var press: float = cut_press(box, span)
	LapSpy_way_object.lap("way_object:1616")
	var lay := Basis.from_scale(Vector3(1.0, stretch, press))
	LapSpy_way_object.lap("way_object:1617")
	var turn := Basis.from_scale(Vector3(1.0, 1.0 / stretch, 1.0 / press))
	LapSpy_way_object.lap("way_object:1618")
	var step: float = (span.y - span.x - box.size.z * press) / maxf(layers - 1.0, 1.0) if layers > 1 else 0.0
	LapSpy_way_object.lap("way_object:1619")
	var beyond: float = across * box.size.x * 0.5 - window.x * 0.5
	LapSpy_way_object.lap("way_object:1620")
	var past: Array[float] = [beyond, beyond, low, (up * box.size.y - low) * stretch - window.y]
	LapSpy_way_object.lap("way_object:1621")
	var result := ArrayMesh.new()
	LapSpy_way_object.lap("way_object:1622")
	for surface: int in range(wall.get_surface_count()):
		LapSpy_way_object.lap("way_object:1623")
		var arrays: Array = GpuReadback.arrays(wall, surface)
		LapSpy_way_object.lap("way_object:1624")
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
			LapSpy_way_object.lap("way_object:1625")
			continue
		LapSpy_way_object.lap("way_object:1626")
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_way_object.lap("way_object:1627")
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		LapSpy_way_object.lap("way_object:1628")
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		LapSpy_way_object.lap("way_object:1629")
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		LapSpy_way_object.lap("way_object:1630")
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		LapSpy_way_object.lap("way_object:1631")
		var slots: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2] if arrays[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
		LapSpy_way_object.lap("way_object:1632")
		var coloured: bool = colours.size() == points.size()
		LapSpy_way_object.lap("way_object:1633")
		var slotted: bool = slots.size() == points.size()
		LapSpy_way_object.lap("way_object:1634")
		var tool := SurfaceTool.new()
		LapSpy_way_object.lap("way_object:1635")
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		LapSpy_way_object.lap("way_object:1636")
		var laid: int = 0
		LapSpy_way_object.lap("way_object:1637")
		for i: int in across:
			LapSpy_way_object.lap("way_object:1638")
			for tile: int in up * layers:
				LapSpy_way_object.lap("way_object:1639")
				var layer: int = floori(tile / float(up))
				LapSpy_way_object.lap("way_object:1640")
				var near: float = span.x + step * layer
				LapSpy_way_object.lap("way_object:1641")
				var shift := Vector3(cut_start(box, window.x) + (i + 0.5) * box.size.x - box.get_center().x,
						(tile - layer * up) * box.size.y - box.position.y - low, near / press - box.position.z)
				LapSpy_way_object.lap("way_object:1643")
				for t: int in range(0, order.size() - 2, 3):
					LapSpy_way_object.lap("way_object:1644")
					var polygon: Array = []
					LapSpy_way_object.lap("way_object:1645")
					for k: int in 3:
						LapSpy_way_object.lap("way_object:1646")
						var at: int = order[t + k]
						LapSpy_way_object.lap("way_object:1647")
						polygon.append([lay * (points[at] + shift), (turn * (normals[at] if at < normals.size() else Vector3.BACK)).normalized(),
								uvs[at] if at < uvs.size() else Vector2.ZERO,
								colours[at] if coloured else Color.WHITE, slots[at] if slotted else Vector2.ZERO])
					LapSpy_way_object.lap("way_object:1650")
					for plane: Vector2i in WINDOW_PLANES:
						LapSpy_way_object.lap("way_object:1651")
						polygon = clipped(polygon, plane.x, plane.y, limits[plane.x * 2 + (1 if plane.y > 0 else 0)])
						LapSpy_way_object.lap("way_object:1652")
						if polygon.size() < 3:
							LapSpy_way_object.lap("way_object:1653")
							break
					LapSpy_way_object.lap("way_object:1654")
					for k: int in range(1, polygon.size() - 1):
						LapSpy_way_object.lap("way_object:1655")
						for corner: Array in [polygon[0], polygon[k], polygon[k + 1]]:
							LapSpy_way_object.lap("way_object:1656")
							cut_vertex(tool, corner, corner[1], coloured, slotted)
							LapSpy_way_object.lap("way_object:1657")
							laid += 1
					LapSpy_way_object.lap("way_object:1658")
					if closed and polygon.size() >= 3:
						LapSpy_way_object.lap("way_object:1659")
						close_cut(tool, polygon, limits, past, near + box.size.z * press * 0.5, coloured, slotted)
		LapSpy_way_object.lap("way_object:1660")
		if laid == 0:
			LapSpy_way_object.lap("way_object:1661")
			continue
		LapSpy_way_object.lap("way_object:1662")
		if not uvs.is_empty():
			LapSpy_way_object.lap("way_object:1663")
			tool.generate_tangents()
		LapSpy_way_object.lap("way_object:1664")
		GpuReadback.made(tool, result)
		LapSpy_way_object.lap("way_object:1665")
		result.surface_set_material(result.get_surface_count() - 1, wall.surface_get_material(surface))
	LapSpy_way_object.lap("way_object:1666")
	return result if result.get_surface_count() > 0 else null

static func close_cut(tool: SurfaceTool, polygon: Array, limits: Array[float], past: Array[float], middle: float, coloured: bool, slotted: bool) -> void:
	LapSpy_way_object.lap("way_object:1669")
	for plane: Vector2i in WINDOW_PLANES:
		LapSpy_way_object.lap("way_object:1670")
		var at: int = plane.x * 2 + (1 if plane.y > 0 else 0)
		LapSpy_way_object.lap("way_object:1671")
		if past[at] <= CUT_LEAST:
			LapSpy_way_object.lap("way_object:1672")
			continue
		LapSpy_way_object.lap("way_object:1673")
		var normal := Vector3.ZERO
		LapSpy_way_object.lap("way_object:1674")
		normal[plane.x] = plane.y
		LapSpy_way_object.lap("way_object:1675")
		for i: int in polygon.size():
			LapSpy_way_object.lap("way_object:1676")
			var here: Array = polygon[i]
			LapSpy_way_object.lap("way_object:1677")
			var next: Array = polygon[(i + 1) % polygon.size()]
			LapSpy_way_object.lap("way_object:1678")
			var from: Vector3 = here[0]
			LapSpy_way_object.lap("way_object:1679")
			var to: Vector3 = next[0]
			LapSpy_way_object.lap("way_object:1680")
			if absf(from[plane.x] - limits[at]) > ON_THE_CUT or absf(to[plane.x] - limits[at]) > ON_THE_CUT:
				LapSpy_way_object.lap("way_object:1681")
				continue
			LapSpy_way_object.lap("way_object:1682")
			var corners: Array = [here, next, [Vector3(to.x, to.y, middle), normal, next[2], next[3], next[4]], [Vector3(from.x, from.y, middle), normal, here[2], here[3], here[4]]]
			LapSpy_way_object.lap("way_object:1683")
			if (to - from).cross(Vector3(0.0, 0.0, middle - from.z)).dot(normal) > 0.0:
				LapSpy_way_object.lap("way_object:1684")
				corners.reverse()
			LapSpy_way_object.lap("way_object:1685")
			for k: int in [0, 1, 2, 0, 2, 3]:
				LapSpy_way_object.lap("way_object:1686")
				cut_vertex(tool, corners[k], normal, coloured, slotted)

static func cut_vertex(tool: SurfaceTool, corner: Array, normal: Vector3, coloured: bool, slotted: bool) -> void:
	LapSpy_way_object.lap("way_object:1689")
	var at: Vector3 = corner[0]
	LapSpy_way_object.lap("way_object:1690")
	var uv: Vector2 = corner[2]
	LapSpy_way_object.lap("way_object:1691")
	tool.set_normal(normal)
	LapSpy_way_object.lap("way_object:1692")
	tool.set_uv(uv)
	LapSpy_way_object.lap("way_object:1693")
	if coloured:
		LapSpy_way_object.lap("way_object:1694")
		var tone: Color = corner[3]
		LapSpy_way_object.lap("way_object:1695")
		tool.set_color(tone)
	LapSpy_way_object.lap("way_object:1696")
	if slotted:
		LapSpy_way_object.lap("way_object:1697")
		var slot: Vector2 = corner[4]
		LapSpy_way_object.lap("way_object:1698")
		tool.set_uv2(slot)
	LapSpy_way_object.lap("way_object:1699")
	tool.add_vertex(at)

static func clipped(polygon: Array, axis: int, side: int, limit: float) -> Array:
	LapSpy_way_object.lap("way_object:1702")
	var out: Array = []
	LapSpy_way_object.lap("way_object:1703")
	for i: int in polygon.size():
		LapSpy_way_object.lap("way_object:1704")
		var here: Array = polygon[i]
		LapSpy_way_object.lap("way_object:1705")
		var next: Array = polygon[(i + 1) % polygon.size()]
		LapSpy_way_object.lap("way_object:1706")
		var a: float = side * ((here[0] as Vector3)[axis] - limit)
		LapSpy_way_object.lap("way_object:1707")
		var b: float = side * ((next[0] as Vector3)[axis] - limit)
		LapSpy_way_object.lap("way_object:1708")
		if a <= 0.0:
			LapSpy_way_object.lap("way_object:1709")
			out.append(here)
		LapSpy_way_object.lap("way_object:1710")
		if (a < 0.0 and b > 0.0) or (a > 0.0 and b < 0.0):
			LapSpy_way_object.lap("way_object:1711")
			var t: float = a / (a - b)
			LapSpy_way_object.lap("way_object:1712")
			out.append([(here[0] as Vector3).lerp(next[0], t), (here[1] as Vector3).lerp(next[1], t).normalized(), (here[2] as Vector2).lerp(next[2], t),
				(here[3] as Color).lerp(next[3], t), (here[4] as Vector2).lerp(next[4], t)])
	LapSpy_way_object.lap("way_object:1714")
	return out

static func ring_cut(cover: Dictionary) -> Array:
	LapSpy_way_object.lap("way_object:1717")
	var path: String = TypedRead.text(cover, "path")
	LapSpy_way_object.lap("way_object:1718")
	var scale_to: float = TypedRead.num(cover, "scale")
	LapSpy_way_object.lap("way_object:1719")
	var mesh: Mesh = CaveKit.loaded(CaveKit.DRAWN_KEY + path.trim_prefix("res://assets/").trim_suffix(".glb"), path)
	LapSpy_way_object.lap("way_object:1720")
	if mesh == null or scale_to <= 0.0:
		LapSpy_way_object.lap("way_object:1721")
		return []
	LapSpy_way_object.lap("way_object:1722")
	var size := Vector2(TypedRead.num(cover, "width") / TypedRead.num(cover, "stretch", 1.0), TypedRead.num(cover, "height")) / scale_to
	LapSpy_way_object.lap("way_object:1723")
	var span: Vector2 = ring_span(cover)
	LapSpy_way_object.lap("way_object:1724")
	var deep: Vector2 = (Vector2(-span.y, -span.x) if TypedRead.flag(cover, "turned") else span) / scale_to
	LapSpy_way_object.lap("way_object:1725")
	var layers: int = maxi(1, ceili((deep.y - deep.x) / maxf(mesh.get_aabb().size.z, 0.001) - LAYER_SLACK))
	LapSpy_way_object.lap("way_object:1726")
	var key: String = "ring:%.4f:%.4f:%.4f:%.4f" % [size.x, size.y, deep.x, deep.y]
	LapSpy_way_object.lap("way_object:1727")
	var cut: Mesh = cut_of(mesh, key, cut_to_window.bind(mesh, size, deep, 0.0, layers, true))
	LapSpy_way_object.lap("way_object:1728")
	return [] if cut == null else [mesh, cut, scale_to]

static func ring_span(cover: Dictionary) -> Vector2:
	LapSpy_way_object.lap("way_object:1731")
	var ends: Array = TypedRead.arr(cover, "span")
	LapSpy_way_object.lap("way_object:1732")
	return Vector2(TypedRead.num_of(ends[0]), TypedRead.num_of(ends[1])) if ends.size() == 2 else Vector2.ZERO

static func ring_material(mesh: Mesh, shade: int, turns: bool = false) -> Material:
	LapSpy_way_object.lap("way_object:1735")
	var scanned := HouseScans.piece_material(mesh, turns)
	LapSpy_way_object.lap("way_object:1736")
	if scanned != null:
		LapSpy_way_object.lap("way_object:1737")
		return scanned
	LapSpy_way_object.lap("way_object:1738")
	var source := mesh.surface_get_material(0) as StandardMaterial3D
	LapSpy_way_object.lap("way_object:1739")
	for surface: int in range(mesh.get_surface_count()):
		LapSpy_way_object.lap("way_object:1740")
		var candidate := mesh.surface_get_material(surface) as StandardMaterial3D
		LapSpy_way_object.lap("way_object:1741")
		if candidate != null and candidate.resource_name in Palette.ROCK_MATERIALS:
			LapSpy_way_object.lap("way_object:1742")
			source = candidate
			LapSpy_way_object.lap("way_object:1743")
			break
	LapSpy_way_object.lap("way_object:1744")
	return WallSurfaces.dressed(Palette.shade(source, Palette.WALL_SHADES[clampi(shade, 0, Palette.WALL_SHADES.size() - 1)], 1.0))

func ring_cover(node: Node3D, cover: Dictionary) -> void:
	LapSpy_way_object.lap("way_object:1747")
	var made_of: Array = ring_cut(cover)
	LapSpy_way_object.lap("way_object:1748")
	if made_of.is_empty():
		LapSpy_way_object.lap("way_object:1749")
		return
	LapSpy_way_object.lap("way_object:1750")
	var source: Mesh = made_of[0]
	LapSpy_way_object.lap("way_object:1751")
	var cut: Mesh = made_of[1]
	LapSpy_way_object.lap("way_object:1752")
	var scale_to: float = made_of[2]
	LapSpy_way_object.lap("way_object:1753")
	var foot: float = TypedRead.num(cover, "foot")
	LapSpy_way_object.lap("way_object:1754")
	var piece := MeshInstance3D.new()
	LapSpy_way_object.lap("way_object:1755")
	piece.name = "CoverPiece"
	LapSpy_way_object.lap("way_object:1756")
	piece.mesh = cut
	LapSpy_way_object.lap("way_object:1757")
	piece.material_override = ring_material(source, TypedRead.int_of(cover, "shade"))
	LapSpy_way_object.lap("way_object:1758")
	piece.set_meta("opaque_material", piece.material_override)
	LapSpy_way_object.lap("way_object:1759")
	var facing: Basis = Basis(Vector3.UP, PI if TypedRead.flag(cover, "turned") else 0.0).scaled(Vector3(scale_to * TypedRead.num(cover, "stretch", 1.0), scale_to, scale_to))
	LapSpy_way_object.lap("way_object:1760")
	var lean := Basis(Vector3(1.0, TypedRead.num(cover, "rise", 0.0) / TypedRead.num(cover, "width"), 0.0), Vector3.UP, Vector3.BACK)
	LapSpy_way_object.lap("way_object:1761")
	piece.transform = Transform3D(lean * facing, Vector3(0.0, foot, 0.0))
	LapSpy_way_object.lap("way_object:1762")
	node.add_child(piece)
	LapSpy_way_object.lap("way_object:1763")
	var span: Vector2 = ring_span(cover)
	LapSpy_way_object.lap("way_object:1764")
	var high: float = TypedRead.num(cover, "height")
	LapSpy_way_object.lap("way_object:1765")
	node.add_child(collider(Vector3(TypedRead.num(cover, "width"), high, span.y - span.x), Vector3(0.0, foot + high * 0.5, (span.x + span.y) * 0.5)))

func course_cover(node: Node3D, cover: Dictionary, size: Vector3, view: MapRoomView) -> void:
	LapSpy_way_object.lap("way_object:1768")
	var stones: Array = cover.get("stones", []) if cover.get("stones") is Array else []
	LapSpy_way_object.lap("way_object:1769")
	if view == null or not view.course_stones.is_valid() or stones.is_empty():
		LapSpy_way_object.lap("way_object:1770")
		return
	LapSpy_way_object.lap("way_object:1771")
	var laid: Node3D = view.course_stones.call(stones)
	LapSpy_way_object.lap("way_object:1772")
	if laid == null:
		LapSpy_way_object.lap("way_object:1773")
		return
	LapSpy_way_object.lap("way_object:1774")
	laid.name = "CoverStones"
	LapSpy_way_object.lap("way_object:1775")
	var box: AABB = laid.get_meta(&"box")
	LapSpy_way_object.lap("way_object:1776")
	var span: Vector2 = cover_span(row, face, box.size.z * 0.5)
	LapSpy_way_object.lap("way_object:1777")
	var press: float = (span.y - span.x) / maxf(box.size.z, 0.001)
	LapSpy_way_object.lap("way_object:1778")
	laid.transform = Transform3D(Basis.from_scale(Vector3(1.0, 1.0, press)), Vector3(0.0, 0.0, (span.x + span.y) * 0.5 - box.get_center().z * press))
	LapSpy_way_object.lap("way_object:1779")
	node.add_child(laid)
	LapSpy_way_object.lap("way_object:1780")
	node.add_child(collider(Vector3(size.x, box.end.y, span.y - span.x), Vector3(0.0, box.end.y * 0.5, (span.x + span.y) * 0.5)))

static func seat_near(leaf: Dictionary, window: Dictionary, mouth: Dictionary, planned: bool) -> void:
	LapSpy_way_object.lap("way_object:1783")
	if not mouth.is_empty():
		LapSpy_way_object.lap("way_object:1784")
		leaf["near"] = 0.0
	elif window.has("near") and not planned:
		LapSpy_way_object.lap("way_object:1786")
		leaf["near"] = window["near"]

func leaf_node(found: bool = false) -> Node3D:
	LapSpy_way_object.lap("way_object:1789")
	var seat := hinge_of(row) if standing_in else face
	LapSpy_way_object.lap("way_object:1790")
	var size: Vector3 = window_size(seat)
	LapSpy_way_object.lap("way_object:1791")
	var leaf: Dictionary = seated_leaf(row, seat)
	LapSpy_way_object.lap("way_object:1792")
	var kind: String = leaf_kind()
	LapSpy_way_object.lap("way_object:1793")
	var window := TypedRead.dict(TypedRead.dict(TypedRead.dict(row, "faces"), seat), "window")
	LapSpy_way_object.lap("way_object:1794")
	seat_near(leaf, window, mouth_of(_catalogue, TypedRead.dict(TypedRead.dict(row, "faces"), seat)),
			window.has("near") and in_planned_wall(_catalogue, face_rooms(row)))
	LapSpy_way_object.lap("way_object:1796")
	if kind == "iron_gate" and not secret_way():
		LapSpy_way_object.lap("way_object:1797")
		var model := HouseKitCrown.gate_model(str(row.get("key", "")))
		LapSpy_way_object.lap("way_object:1798")
		if not model.is_empty():
			LapSpy_way_object.lap("way_object:1799")
			leaf["model"] = model
	LapSpy_way_object.lap("way_object:1800")
	var node := Node3D.new()
	LapSpy_way_object.lap("way_object:1801")
	node.name = LEAF_NODE
	LapSpy_way_object.lap("way_object:1802")
	node.set_meta(LEAF_KIND, kind)
	LapSpy_way_object.lap("way_object:1803")
	node.set_meta(LEAF_FOUND, found)
	LapSpy_way_object.lap("way_object:1804")
	add_child(node)
	LapSpy_way_object.lap("way_object:1805")
	if WayRecords.hangs_own_gate(row, face):
		LapSpy_way_object.lap("way_object:1806")
		hang_own_gate(node, TypedRead.dict(leaf, "hung"))
		LapSpy_way_object.lap("way_object:1807")
		return node
	LapSpy_way_object.lap("way_object:1808")
	var hung_from: WayLookSide = null
	LapSpy_way_object.lap("way_object:1809")
	if standing_in:
		LapSpy_way_object.lap("way_object:1810")
		node.transform = hinge_frame()
		LapSpy_way_object.lap("way_object:1811")
		var hinge := TypedRead.dict(TypedRead.dict(row, "faces"), seat)
		LapSpy_way_object.lap("way_object:1812")
		if room_view() != null and hung_over != null and Grid.SIDES.has(TypedRead.text(hinge, "dir")):
			LapSpy_way_object.lap("way_object:1813")
			hung_from = WayLookSide.across(hung_over, _catalogue, TypedRead.text(hinge, "room"), TypedRead.text(hinge, "dir"),
					TypedRead.text(hinge, "wall") != NOTHING)
			LapSpy_way_object.lap("way_object:1815")
			node.set_meta(WayLookSide.META, hung_from)
	LapSpy_way_object.lap("way_object:1816")
	if standing_in and WayRecords.hangs_own_gate(row, seat):
		LapSpy_way_object.lap("way_object:1817")
		hang_own_gate(node, TypedRead.dict(leaf, "hung"), seat)
		LapSpy_way_object.lap("way_object:1818")
		return node
	LapSpy_way_object.lap("way_object:1819")
	var great := TypedRead.dict(HouseKitCrown.gate_model(str(row.get("key", ""))), "leaves")
	LapSpy_way_object.lap("way_object:1820")
	if not great.is_empty():
		LapSpy_way_object.lap("way_object:1821")
		great_leaves(node, great)
		LapSpy_way_object.lap("way_object:1822")
		return node
	LapSpy_way_object.lap("way_object:1823")
	var pivot: String = str(leaf.get("pivot", "left"))
	LapSpy_way_object.lap("way_object:1824")
	var side_pivot: String = pivot if seat == "a" else ("right" if pivot == "left" else "left")
	LapSpy_way_object.lap("way_object:1825")
	node.set_meta("pivot", side_pivot)
	LapSpy_way_object.lap("way_object:1826")
	node.set_meta("hinge", hinge_of(row) if not hinge_of(row).is_empty() else face)
	LapSpy_way_object.lap("way_object:1827")
	var board: Vector3 = board_of(row, seat, _catalogue)
	LapSpy_way_object.lap("way_object:1828")
	var knob := CaveMouth.knob_of(self, own_face())
	LapSpy_way_object.lap("way_object:1829")
	if knob != null:
		LapSpy_way_object.lap("way_object:1830")
		var mouth := CaveMouth.knob_leaf_size(knob)
		LapSpy_way_object.lap("way_object:1831")
		board = Vector3(mouth.x, mouth.y, board.z)
		LapSpy_way_object.lap("way_object:1832")
		node.global_transform = CaveMouth.knob_leaf_place(knob)
	LapSpy_way_object.lap("way_object:1833")
	var lift := TypedRead.dict(leaf, "model").has("lift_frame")
	LapSpy_way_object.lap("way_object:1834")
	if lift:
		LapSpy_way_object.lap("way_object:1835")
		var wall := RoomBuild.side(room_view(), Grid.SIDES.find(direction()))
		LapSpy_way_object.lap("way_object:1836")
		for span: Dictionary in TypedRead.arr(wall, "stretches"):
			LapSpy_way_object.lap("way_object:1837")
			if span["kind"] == "gap":
				LapSpy_way_object.lap("way_object:1838")
				board.x = float(span["to"]) - float(span["from"])
				LapSpy_way_object.lap("way_object:1839")
				board.y = TypedRead.num(span, "top", board.y)
				LapSpy_way_object.lap("way_object:1840")
				break
	LapSpy_way_object.lap("way_object:1841")
	var middle := Vector3(0.0, board.y * 0.5, TypedRead.num(TypedRead.dict(leaf, "model"), "at") if lift else size.z * 0.5)
	LapSpy_way_object.lap("way_object:1842")
	var file: String = str(leaf.get("file", ""))
	LapSpy_way_object.lap("way_object:1843")
	var mesh: Mesh = CaveKit.loaded("way_leaf/" + file, "res://assets/%s.glb" % file) if not file.is_empty() else null
	LapSpy_way_object.lap("way_object:1844")
	var view: MapRoomView = room_view()
	LapSpy_way_object.lap("way_object:1845")
	if mesh == null and view != null and WayLooks.build(view, node, Grid.SIDES.find(direction()), leaf, kind, leaf_material(),
			Vector2(board.x, board.y), hung_from.family if hung_from != null else wall_family(view), secret_way(), _catalogue, found):
		LapSpy_way_object.lap("way_object:1847")
		pass
	elif mesh != null:
		LapSpy_way_object.lap("way_object:1849")
		var box: AABB = mesh.get_aabb()
		LapSpy_way_object.lap("way_object:1850")
		var piece := MeshInstance3D.new()
		LapSpy_way_object.lap("way_object:1851")
		piece.name = "LeafPiece"
		LapSpy_way_object.lap("way_object:1852")
		piece.mesh = mesh
		LapSpy_way_object.lap("way_object:1853")
		var stretch := Vector3(board.x / maxf(box.size.x, 0.01), board.y / maxf(box.size.y, 0.01), 1.0)
		LapSpy_way_object.lap("way_object:1854")
		piece.transform = Transform3D(Basis.from_scale(stretch), middle) * Transform3D(Basis(), -box.get_center())
		LapSpy_way_object.lap("way_object:1855")
		node.add_child(piece)
	elif kind in GATE_LEAVES:
		LapSpy_way_object.lap("way_object:1857")
		var piece := MeshInstance3D.new()
		LapSpy_way_object.lap("way_object:1858")
		piece.name = "LeafPiece"
		LapSpy_way_object.lap("way_object:1859")
		piece.mesh = gate_leaf(kind, leaf, board)
		LapSpy_way_object.lap("way_object:1860")
		piece.material_override = Palette.shade(piece.mesh.surface_get_material(0) as StandardMaterial3D, Color.WHITE, 1.0) \
				if piece.mesh.has_meta(LEAF_MODEL) else Palette.shade(null, RoomDoors.GATE_TIMBER, 1.0, 0.0, Palette.DETAIL_NONE)
		LapSpy_way_object.lap("way_object:1862")
		piece.position = Vector3(board.x * 0.5, 0.0, size.z * 0.5)
		LapSpy_way_object.lap("way_object:1863")
		node.add_child(piece)
	elif kind in ["iron_gate", "portcullis"] and WayLid.bars_leaf() != null:
		LapSpy_way_object.lap("way_object:1865")
		var bars: WallKits.Leaf = WayLid.bars_leaf()
		LapSpy_way_object.lap("way_object:1866")
		var mesh_bars: Mesh = CaveKit.loaded("look/leaf/%s" % bars.path.get_file(), bars.path)
		LapSpy_way_object.lap("way_object:1867")
		var box_bars: AABB = mesh_bars.get_aabb()
		LapSpy_way_object.lap("way_object:1868")
		var piece := MeshInstance3D.new()
		LapSpy_way_object.lap("way_object:1869")
		piece.name = "LeafPiece"
		LapSpy_way_object.lap("way_object:1870")
		piece.mesh = mesh_bars
		LapSpy_way_object.lap("way_object:1871")
		piece.transform = Transform3D(Basis.from_scale(Vector3(board.x / maxf(box_bars.size.x, 0.01), board.y / maxf(box_bars.size.y, 0.01), 1.0)),
				middle) * Transform3D(Basis(), -box_bars.get_center())
		LapSpy_way_object.lap("way_object:1873")
		node.add_child(piece)
	elif kind in ["cloth", "curtain"]:
		LapSpy_way_object.lap("way_object:1875")
		var sheet := MeshInstance3D.new()
		LapSpy_way_object.lap("way_object:1876")
		sheet.name = "LeafPiece"
		LapSpy_way_object.lap("way_object:1877")
		sheet.mesh = hanging_sheet(board.x, board.y, "folded")
		LapSpy_way_object.lap("way_object:1878")
		sheet.position = middle
		LapSpy_way_object.lap("way_object:1879")
		node.add_child(sheet)
	LapSpy_way_object.lap("way_object:1880")
	if node.get_child_count() == 0:
		LapSpy_way_object.lap("way_object:1881")
		return node
	LapSpy_way_object.lap("way_object:1882")
	var right: bool = kind in GATE_LEAVES or side_pivot == "right"
	LapSpy_way_object.lap("way_object:1883")
	var hinge := Vector3(board.x * 0.5 if right else -board.x * 0.5, 0.0, middle.z - board.z * 0.5)
	LapSpy_way_object.lap("way_object:1884")
	for piece: Node in node.get_children():
		LapSpy_way_object.lap("way_object:1885")
		if not kind in SOFT_LEAVES and piece is MeshInstance3D and piece.name == "LeafPiece" and Door.of(piece) == null:
			LapSpy_way_object.lap("way_object:1886")
			var mesh_piece := piece as MeshInstance3D
			LapSpy_way_object.lap("way_object:1887")
			WayLid.hang_leaf(view, mesh_piece, Transform3D.IDENTITY, Vector3.DOWN if right else Vector3.UP, hinge, Vector3.ONE,
				Transform3D(Basis(), -hinge) * mesh_piece.transform, WayLid.DOOR_SWING)
	LapSpy_way_object.lap("way_object:1889")
	if not kind in SOFT_LEAVES:
		LapSpy_way_object.lap("way_object:1890")
		node.add_child(collider(board, middle))
	LapSpy_way_object.lap("way_object:1891")
	if knob != null:
		LapSpy_way_object.lap("way_object:1892")
		CaveMouth.knob_seat_leaves(node, knob, Vector2(board.x, board.y), view)
	LapSpy_way_object.lap("way_object:1893")
	return node

func hang_own_gate(node: Node3D, hung: Dictionary, of_face: String = face) -> void:
	LapSpy_way_object.lap("way_object:1896")
	var mesh: Mesh = own_gate_mesh(hung)
	LapSpy_way_object.lap("way_object:1897")
	var stand: Dictionary = TypedRead.dict(TypedRead.dict(hung, "stands"), of_face)
	LapSpy_way_object.lap("way_object:1898")
	if mesh == null or stand.is_empty():
		LapSpy_way_object.lap("way_object:1899")
		return
	LapSpy_way_object.lap("way_object:1900")
	var turned: float = PI if TypedRead.flag(stand, "turned") else 0.0
	LapSpy_way_object.lap("way_object:1901")
	var frame := Transform3D(Basis(Vector3.UP, turned), Vector3(0.0, TypedRead.num(stand, "foot"), TypedRead.num(stand, "out")))
	LapSpy_way_object.lap("way_object:1902")
	var offset := Transform3D(Basis.IDENTITY, triple(hung, "offset"))
	LapSpy_way_object.lap("way_object:1903")
	var material: Material = ring_material(mesh, TypedRead.int_of(hung, "shade"), true)
	LapSpy_way_object.lap("way_object:1904")
	var size: Vector3 = triple(hung, "size")
	LapSpy_way_object.lap("way_object:1905")
	var middle := Vector3(0.0, size.y * 0.5, 0.0)
	LapSpy_way_object.lap("way_object:1906")
	for said: Variant in TypedRead.arr(hung, "leaves"):
		LapSpy_way_object.lap("way_object:1907")
		var leaf: Dictionary = TypedRead.dict_of(said)
		LapSpy_way_object.lap("way_object:1908")
		var hinge: Vector3 = triple(leaf, "hinge")
		LapSpy_way_object.lap("way_object:1909")
		var piece := MeshInstance3D.new()
		LapSpy_way_object.lap("way_object:1910")
		piece.name = "LeafPiece"
		LapSpy_way_object.lap("way_object:1911")
		piece.mesh = mesh
		LapSpy_way_object.lap("way_object:1912")
		piece.material_override = material
		LapSpy_way_object.lap("way_object:1913")
		piece.set_meta("opaque_material", material)
		LapSpy_way_object.lap("way_object:1914")
		node.add_child(piece, true)
		LapSpy_way_object.lap("way_object:1915")
		WayLid.hang_leaf(room_view(), piece, frame, triple(leaf, "axis"), hinge, triple(leaf, "stretch"), offset, WayLid.DOOR_SWING)
		LapSpy_way_object.lap("way_object:1916")
		Door.of(piece).fixed = true
		LapSpy_way_object.lap("way_object:1917")
		middle.z = hinge.z
	LapSpy_way_object.lap("way_object:1918")
	node.add_child(collider(size, frame * middle))

static func own_gate_mesh(hung: Dictionary) -> Mesh:
	LapSpy_way_object.lap("way_object:1921")
	var path: String = TypedRead.text(hung, "path")
	LapSpy_way_object.lap("way_object:1922")
	return CaveKit.loaded(CaveKit.DRAWN_KEY + path.trim_prefix("res://assets/").trim_suffix(".glb"), path)

static func triple(from: Dictionary, key: String) -> Vector3:
	LapSpy_way_object.lap("way_object:1925")
	var said: Array = TypedRead.arr(from, key)
	LapSpy_way_object.lap("way_object:1926")
	return Vector3(TypedRead.num_of(said[0]), TypedRead.num_of(said[1]), TypedRead.num_of(said[2])) if said.size() == 3 else Vector3.ZERO

const CLOTH_COLOURS: Array[Color] = [Color(0.28, 0.15, 0.12), Color(0.34, 0.27, 0.15), Color(0.19, 0.24, 0.17), Color(0.17, 0.20, 0.26)]

const WEB_COLOUR := Color(0.62, 0.62, 0.60)
const WEB_ALPHA := 0.85

const HIDE_COLOUR := Color(0.30, 0.22, 0.15)

static var _made: Dictionary[String, Mesh] = {}

static func hanging_sheet(width: float, height: float, make: String) -> Mesh:
	LapSpy_way_object.lap("way_object:1938")
	var flat: bool = make in ["web", "woven"]
	LapSpy_way_object.lap("way_object:1939")
	var key: String = "%.2f:%.2f:%s" % [width, height, flat]
	LapSpy_way_object.lap("way_object:1940")
	if _made.has(key):
		LapSpy_way_object.lap("way_object:1941")
		return _made[key]
	LapSpy_way_object.lap("way_object:1942")
	var depth: float = 0.035 if flat else 0.12
	LapSpy_way_object.lap("way_object:1943")
	var folds: int = maxi(2, roundi(width / (1.1 if flat else 0.42)))
	LapSpy_way_object.lap("way_object:1944")
	var steps: int = folds * 4
	LapSpy_way_object.lap("way_object:1945")
	var tool := SurfaceTool.new()
	LapSpy_way_object.lap("way_object:1946")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_way_object.lap("way_object:1947")
	for face: int in range(2):
		LapSpy_way_object.lap("way_object:1948")
		tool.set_smooth_group(face)
		LapSpy_way_object.lap("way_object:1949")
		for i: int in range(steps):
			LapSpy_way_object.lap("way_object:1950")
			var corners: Array[Vector3] = []
			LapSpy_way_object.lap("way_object:1951")
			for step: int in [i, i + 1]:
				LapSpy_way_object.lap("way_object:1952")
				var x: float = -width * 0.5 + width * float(step) / float(steps)
				LapSpy_way_object.lap("way_object:1953")
				var z: float = depth * 0.5 * sin(TAU * float(folds * step) / float(steps))
				LapSpy_way_object.lap("way_object:1954")
				corners.append(Vector3(x, -height * 0.5, z))
				LapSpy_way_object.lap("way_object:1955")
				corners.append(Vector3(x, height * 0.5, z))
			LapSpy_way_object.lap("way_object:1956")
			var order: Array[int] = [0, 1, 3, 0, 3, 2]
			LapSpy_way_object.lap("way_object:1957")
			if face == 1:
				LapSpy_way_object.lap("way_object:1958")
				order.assign([0, 3, 1, 0, 2, 3])
			LapSpy_way_object.lap("way_object:1959")
			for index: int in order:
				LapSpy_way_object.lap("way_object:1960")
				var corner: Vector3 = corners[index]
				LapSpy_way_object.lap("way_object:1961")
				tool.set_uv(Vector2(corner.x / width + 0.5, 0.5 - corner.y / height))
				LapSpy_way_object.lap("way_object:1962")
				tool.add_vertex(corner)
	LapSpy_way_object.lap("way_object:1963")
	tool.generate_normals()
	LapSpy_way_object.lap("way_object:1964")
	var mesh: ArrayMesh = GpuReadback.made(tool)
	LapSpy_way_object.lap("way_object:1965")
	_made[key] = mesh
	LapSpy_way_object.lap("way_object:1966")
	return mesh

static func hanging_dress(make: String, key: String) -> Material:
	LapSpy_way_object.lap("way_object:1969")
	if make == "web":
		LapSpy_way_object.lap("way_object:1970")
		return web_material()
	LapSpy_way_object.lap("way_object:1971")
	var colour: Color = HIDE_COLOUR if make == "hide" else CLOTH_COLOURS[absi(key.hash()) % CLOTH_COLOURS.size()]
	LapSpy_way_object.lap("way_object:1972")
	var woven: bool = make == "woven"
	LapSpy_way_object.lap("way_object:1973")
	return Palette.shade(woven_source() if woven else null, colour, 1.0, 0.0, Palette.DETAIL_NONE)

static var _woven: StandardMaterial3D
static var _web: StandardMaterial3D

static func web_material() -> StandardMaterial3D:
	LapSpy_way_object.lap("way_object:1979")
	if _web == null:
		LapSpy_way_object.lap("way_object:1980")
		_web = StandardMaterial3D.new()
		LapSpy_way_object.lap("way_object:1981")
		_web.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		LapSpy_way_object.lap("way_object:1982")
		_web.cull_mode = BaseMaterial3D.CULL_DISABLED
		LapSpy_way_object.lap("way_object:1983")
		_web.roughness = 1.0
		LapSpy_way_object.lap("way_object:1984")
		_web.set_meta(&"strands", WayLooks.web_strands())
		LapSpy_way_object.lap("way_object:1985")
		dress_web()
	LapSpy_way_object.lap("way_object:1986")
	return _web

static func dress_web() -> void:
	LapSpy_way_object.lap("way_object:1989")
	var web: StandardMaterial3D = web_material()
	LapSpy_way_object.lap("way_object:1990")
	web.albedo_color = SpiderComfort.MIST_COLOUR if SpiderComfort.ladybirds else Color(WEB_COLOUR, WEB_ALPHA)
	LapSpy_way_object.lap("way_object:1991")
	web.albedo_texture = null if SpiderComfort.ladybirds else web.get_meta(&"strands") as Texture2D

static func woven_source() -> StandardMaterial3D:
	LapSpy_way_object.lap("way_object:1994")
	if _woven != null:
		LapSpy_way_object.lap("way_object:1995")
		return _woven
	LapSpy_way_object.lap("way_object:1996")
	var size := Vector2i(16, 12)
	LapSpy_way_object.lap("way_object:1997")
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	LapSpy_way_object.lap("way_object:1998")
	for y: int in range(size.y):
		LapSpy_way_object.lap("way_object:1999")
		for x: int in range(size.x):
			LapSpy_way_object.lap("way_object:2000")
			var grey: float = 0.85
			LapSpy_way_object.lap("way_object:2001")
			var lozenge: float = absf(x - 7.5) / 8.0 + absf(y - 5.5) / 6.0
			LapSpy_way_object.lap("way_object:2002")
			if x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1:
				LapSpy_way_object.lap("way_object:2003")
				grey = 0.5
			elif y == 2 or y == size.y - 3:
				LapSpy_way_object.lap("way_object:2005")
				grey = 0.68
			elif lozenge < 0.3:
				LapSpy_way_object.lap("way_object:2007")
				grey = 1.0
			elif lozenge < 0.42:
				LapSpy_way_object.lap("way_object:2009")
				grey = 0.66
			LapSpy_way_object.lap("way_object:2010")
			image.set_pixel(x, y, Color(grey, grey, grey))
	LapSpy_way_object.lap("way_object:2011")
	_woven = StandardMaterial3D.new()
	LapSpy_way_object.lap("way_object:2012")
	_woven.albedo_texture = ImageTexture.create_from_image(image)
	LapSpy_way_object.lap("way_object:2013")
	return _woven

static func collider(size: Vector3, at: Vector3) -> StaticBody3D:
	LapSpy_way_object.lap("way_object:2016")
	var body := StaticBody3D.new()
	LapSpy_way_object.lap("way_object:2017")
	body.name = "Collider"
	LapSpy_way_object.lap("way_object:2018")
	var shape := CollisionShape3D.new()
	LapSpy_way_object.lap("way_object:2019")
	var box := BoxShape3D.new()
	LapSpy_way_object.lap("way_object:2020")
	box.size = size
	LapSpy_way_object.lap("way_object:2021")
	shape.shape = box
	LapSpy_way_object.lap("way_object:2022")
	shape.position = at
	LapSpy_way_object.lap("way_object:2023")
	body.add_child(shape)
	LapSpy_way_object.lap("way_object:2024")
	return body

const LEAF_PIECES: Dictionary = {"field": "m1121_gate_field", "wattle": "m1121_gate_wattle", "palisade": "m1121_gate_palisade"}
const WATTLE_WORDS: Array[String] = ["wattle", "hurdle"]

static func leaf_piece(palisade: bool, name: String) -> String:
	LapSpy_way_object.lap("way_object:2030")
	if palisade:
		LapSpy_way_object.lap("way_object:2031")
		return LEAF_PIECES["palisade"]
	LapSpy_way_object.lap("way_object:2032")
	var words: String = name.to_lower()
	LapSpy_way_object.lap("way_object:2033")
	for word: String in WATTLE_WORDS:
		LapSpy_way_object.lap("way_object:2034")
		if words.contains(word):
			LapSpy_way_object.lap("way_object:2035")
			return LEAF_PIECES["wattle"]
	LapSpy_way_object.lap("way_object:2036")
	return LEAF_PIECES["field"]

const LEAF_MODEL: StringName = &"leaf_model"

static func leaf_model(piece: String, width: float, height: float) -> Mesh:
	LapSpy_way_object.lap("way_object:2041")
	var key: String = "leaf:%s:%.3f:%.3f" % [piece, width, height]
	LapSpy_way_object.lap("way_object:2042")
	if _made.has(key):
		LapSpy_way_object.lap("way_object:2043")
		return _made[key]
	LapSpy_way_object.lap("way_object:2044")
	var whole: Mesh = NatureMeshes.mesh(piece) if NatureKit.has(piece) else null
	LapSpy_way_object.lap("way_object:2045")
	if whole == null:
		LapSpy_way_object.lap("way_object:2046")
		return null
	LapSpy_way_object.lap("way_object:2047")
	var box: AABB = whole.get_aabb()
	LapSpy_way_object.lap("way_object:2048")
	var turn: bool = box.size.z > box.size.x
	LapSpy_way_object.lap("way_object:2049")
	var long: float = maxf(box.size.z if turn else box.size.x, 0.001)
	LapSpy_way_object.lap("way_object:2050")
	var fit := Vector3(width / long, height / maxf(box.size.y, 0.001), width / long)
	LapSpy_way_object.lap("way_object:2051")
	var centre: Vector3 = box.get_center()
	LapSpy_way_object.lap("way_object:2052")
	var made := ArrayMesh.new()
	LapSpy_way_object.lap("way_object:2053")
	for surface: int in range(whole.get_surface_count()):
		LapSpy_way_object.lap("way_object:2054")
		var arrays: Array = GpuReadback.arrays(whole, surface)
		LapSpy_way_object.lap("way_object:2055")
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_way_object.lap("way_object:2056")
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		LapSpy_way_object.lap("way_object:2057")
		for i: int in range(vertices.size()):
			LapSpy_way_object.lap("way_object:2058")
			var v := Vector3(vertices[i].x - centre.x, vertices[i].y - box.position.y, vertices[i].z - centre.z)
			LapSpy_way_object.lap("way_object:2059")
			if turn:
				LapSpy_way_object.lap("way_object:2060")
				v = Vector3(v.z, v.y, -v.x)
			LapSpy_way_object.lap("way_object:2061")
			vertices[i] = Vector3(v.x * fit.x - width * 0.5, v.y * fit.y, v.z * fit.z)
		LapSpy_way_object.lap("way_object:2062")
		for i: int in range(normals.size()):
			LapSpy_way_object.lap("way_object:2063")
			var n: Vector3 = Vector3(normals[i].z, normals[i].y, -normals[i].x) if turn else normals[i]
			LapSpy_way_object.lap("way_object:2064")
			normals[i] = (n / fit).normalized()
		LapSpy_way_object.lap("way_object:2065")
		arrays[Mesh.ARRAY_VERTEX] = vertices
		LapSpy_way_object.lap("way_object:2066")
		if not normals.is_empty():
			LapSpy_way_object.lap("way_object:2067")
			arrays[Mesh.ARRAY_NORMAL] = normals
		LapSpy_way_object.lap("way_object:2068")
		arrays[Mesh.ARRAY_TANGENT] = null
		LapSpy_way_object.lap("way_object:2069")
		GpuReadback.add_surface(made, whole.surface_get_primitive_type(surface), arrays)
		LapSpy_way_object.lap("way_object:2070")
		made.surface_set_material(surface, whole.surface_get_material(surface))
	LapSpy_way_object.lap("way_object:2071")
	made.set_meta(LEAF_MODEL, piece)
	LapSpy_way_object.lap("way_object:2072")
	if not ModelMeshes.is_stand_in(whole):
		LapSpy_way_object.lap("way_object:2073")
		_made[key] = made
	LapSpy_way_object.lap("way_object:2074")
	return made

static func gate_mesh(width: float, height: float) -> Mesh:
	LapSpy_way_object.lap("way_object:2077")
	var key: String = "gate:%.3f:%.3f" % [width, height]
	LapSpy_way_object.lap("way_object:2078")
	if _made.has(key):
		LapSpy_way_object.lap("way_object:2079")
		return _made[key]
	LapSpy_way_object.lap("way_object:2080")
	var tool := SurfaceTool.new()
	LapSpy_way_object.lap("way_object:2081")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_way_object.lap("way_object:2082")
	var bar := BoxMesh.new()
	LapSpy_way_object.lap("way_object:2083")
	var parts: Array[Transform3D] = []
	LapSpy_way_object.lap("way_object:2084")
	var stile: float = 0.12
	LapSpy_way_object.lap("way_object:2085")
	for x: float in [-stile * 0.5, -width + stile * 0.5]:
		LapSpy_way_object.lap("way_object:2086")
		parts.append(Transform3D(Basis.from_scale(Vector3(stile, height, 0.1)), Vector3(x, height * 0.5, 0.0)))
	LapSpy_way_object.lap("way_object:2087")
	for y: float in [0.18, height * 0.55, height - 0.07]:
		LapSpy_way_object.lap("way_object:2088")
		parts.append(Transform3D(Basis.from_scale(Vector3(width, 0.11, 0.07)), Vector3(-width * 0.5, y, 0.0)))
	LapSpy_way_object.lap("way_object:2089")
	var rise: float = height - 0.25
	LapSpy_way_object.lap("way_object:2090")
	var span: float = width - stile
	LapSpy_way_object.lap("way_object:2091")
	var long: float = sqrt(rise * rise + span * span)
	LapSpy_way_object.lap("way_object:2092")
	parts.append(Transform3D(Basis(Vector3.BACK, -atan2(rise, span)) * Basis.from_scale(Vector3(long, 0.1, 0.06)),
		Vector3(-width * 0.5, 0.18 + rise * 0.5 - 0.06, 0.0)))
	LapSpy_way_object.lap("way_object:2094")
	for part: Transform3D in parts:
		LapSpy_way_object.lap("way_object:2095")
		GpuReadback.append(tool, bar, 0, part)
	LapSpy_way_object.lap("way_object:2096")
	tool.generate_normals()
	LapSpy_way_object.lap("way_object:2097")
	_made[key] = GpuReadback.made(tool)
	LapSpy_way_object.lap("way_object:2098")
	return _made[key]
