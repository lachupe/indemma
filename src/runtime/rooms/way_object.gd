class_name WayObject
extends Node3D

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
const LEAF_DEPTH: float = DoorwayOpenings.LEAF_DEPTH
const DRAWER: String = "way_object"
const GATE_LEAVES: Array[String] = ["field_gate", "timber_gate", "palisade_gate"]
const SHEET_LEAVES: Array[String] = ["cloth", "curtain"]
const PREPARED_LEAVES: Array[String] = GATE_LEAVES + SHEET_LEAVES
const SOFT_LEAVES: Array[String] = ["cloth", "curtain", "growth", "thicket"]
const GROWTH_LEAVES: Array[String] = ["thicket", "branches", "burrow"]
const OPEN_BEHIND: Array[String] = [NOTHING, "course:fence", "course:hedgerow", "course:drystone_wall", "course:palisade", "course:ruined_wall", "course:broken_wall"]
const TIMBER: Color = Color(0.36, 0.24, 0.14)
const SLAB_STONE: Color = Color(0.42, 0.38, 0.35)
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
	doors.add_to_group(DOORS_GROUP)
	if not doors.is_inside_tree():
		return
	for node: Node in doors.get_tree().get_nodes_in_group(GROUP):
		var way: WayObject = node as WayObject
		if way != null:
			way.follow_doors(doors)

static func doors_in(tree: SceneTree) -> Node:
	return tree.get_first_node_in_group(DOORS_GROUP)

func follow_doors(doors: Node) -> void:
	if _doors != doors:
		follow(_catalogue, doors, _discovery)

func _enter_tree() -> void:
	add_to_group(GROUP)
	add_to_group(key_group())
	var doors: Node = doors_in(get_tree())
	if _catalogue != null and doors != null:
		follow_doors(doors)
	if WaySeat.waits(row, face):
		settle.call_deferred()
	meet_knob.call_deferred()
	announce(true)

func _exit_tree() -> void:
	announce(false)

func key_group() -> StringName:
	return StringName("way_faces_%s" % row.get("key"))

func meet_knob() -> void:
	if _catalogue == null or CaveMouth.knob_of(self, own_face()) == null:
		return
	shown = ""
	refresh()

func own_face() -> Dictionary:
	return TypedRead.dict(TypedRead.dict(row, "faces"), face)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		unwatch()

func unwatch() -> void:
	if _doors != null and is_instance_valid(_doors) and not _watched.is_empty():
		_doors.call(&"unwatch", self, _watched)
	_watched = PackedStringArray()

func door_sides() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f: String in faces():
		out.append(TypedRead.dict(TypedRead.dict(row, "faces"), f))
	var behind := TypedRead.dict(TypedRead.dict(TypedRead.dict(row, "faces"), face), "follows")
	if not behind.is_empty():
		out.append(behind)
	return out

func door_keys() -> PackedStringArray:
	var keys := PackedStringArray()
	if _doors == null or not _doors.has_method(&"key_of"):
		return keys
	for side: Dictionary in door_sides():
		var key: String = str(_doors.call(&"key_of", _catalogue, TypedRead.text(side, "room")))
		if not key.is_empty() and not key in keys:
			keys.append(key)
	return keys

const KIT_DOORS: String = "kit:"

static func model_space(row_in: Dictionary) -> String:
	var drawer: String = str(row_in.get("drawer", ""))
	if drawer.begins_with("model:gem:"):
		return drawer.trim_prefix("model:gem:")
	if drawer.begins_with("model:"):
		return drawer.trim_prefix("model:")
	return ""

static func draws_face(row_in: Dictionary, f: String) -> bool:
	return seats_face(row_in, f) or closes_wall(row_in, f)

static func closes_wall(row_in: Dictionary, f: String) -> bool:
	var side := TypedRead.dict(TypedRead.dict(row_in, "faces"), f)
	return covered(row_in, f) and not WayRecords.unseen(side) and not TypedRead.flag(side, "falls") and TypedRead.text(TypedRead.dict(side, "cover"), "of") != LEAF

static func seats_face(row_in: Dictionary, f: String) -> bool:
	var faces: Dictionary = row_in.get("faces", {}) if row_in.get("faces") is Dictionary else {}
	if not faces.has(f) or bool((faces[f] as Dictionary).get("falls", false)) or WayRecords.unseen(faces[f]):
		return false
	if str(row_in.get("drawer", "")) == DRAWER:
		return true
	var space: String = model_space(row_in)
	if space.is_empty():
		return false
	if frames_of(row_in).size() > 1:
		return TypedRead.text(TypedRead.dict(faces, f), "frame") == space or WaySeat.hangs(TypedRead.dict(faces, f))
	return WayRecords.shuts(row_in) and not space.begins_with(KIT_DOORS) and f != model_face(row_in)

const APART: String = "apart"

static func placed(catalogue: MapCatalogue, row_in: Dictionary) -> Dictionary:
	return standing_apart(row_in, apart_faces(catalogue, row_in))

static func apart_faces(catalogue: MapCatalogue, row_in: Dictionary) -> Array:
	var faces := TypedRead.dict(row_in, "faces")
	return faces.keys().filter(func(f: String) -> bool: return WayRecords.conceals(TypedRead.dict(faces, f)) and in_built_wall(faces, f) and far_room_apart(catalogue, faces, f))

static func standing_apart(row_in: Dictionary, apart: Array) -> Dictionary:
	var faces := TypedRead.dict(row_in, "faces")
	if faces.keys().all(func(f: String) -> bool: return stands_apart(row_in, f) == (f in apart)):
		return row_in
	var local := row_in.duplicate(true)
	for f: String in faces:
		if f in apart:
			local["faces"][f][APART] = true
		else:
			(local["faces"][f] as Dictionary).erase(APART)
	return local

func reseat() -> void:
	var holder := get_parent() as Node3D
	if _catalogue == null or not is_inside_tree() or (holder != null and not holder.is_visible_in_tree()):
		return
	var stands := stands_in_for_hinge()
	var apart := apart_faces(_catalogue, row)
	if stands:
		apart.append(face)
	var next := standing_apart(row, apart)
	if stands == standing_in and is_same(next, row):
		return
	standing_in = stands
	row = next
	redraw()
	var view := room_view()
	if view != null:
		frame_node(Placement.view_ground(view))

func house_inset(catalogue: MapCatalogue, seat: String) -> float:
	var faces := TypedRead.dict(row, "faces")
	var here := TypedRead.dict(faces, seat)
	var room := TypedRead.text(here, "room")
	var facing := TypedRead.text(here, "dir")
	var own := WholeHouse.set_in(catalogue, room, facing)
	var side := Grid.SIDES.find(facing)
	if own > 0.0 or side < 0 or faces.size() != 2 or seat != hinge_of(row) or not shares_leaf() or catalogue.layout == null:
		return own
	for other: String in faces:
		if other == seat:
			continue
		var opposite := TypedRead.dict(faces, other)
		var room_across := TypedRead.text(opposite, "room")
		var back := TypedRead.text(opposite, "dir")
		var inset := WholeHouse.set_in(catalogue, room_across, back)
		if inset <= 0.0 or Grid.SIDES.find(back) != (side + 2) % Grid.SIDES.size():
			continue
		var layout := catalogue.layout
		if layout.frame_of(room) != layout.frame_of(room_across) or not layout.beside(room, side).has(room_across):
			continue
		var normal := RectIndex.side_normal(side)
		var metres := RectIndex.size_basis(layout, room_across) * (normal * inset)
		return -metres.dot(normal) / (RectIndex.size_basis(layout, room) * normal).dot(normal)
	return own

func hinge_frame() -> Transform3D:
	var seat := hinge_of(row)
	var hinge := TypedRead.dict(TypedRead.dict(row, "faces"), seat)
	var layout := _catalogue.layout
	var room := TypedRead.text(hinge, "room")
	var there := window_transform(hinge, MapLayout.room_scale(layout, room)) * placed_in_city(MallornFrames.gate_of(TypedRead.text(row, "key")), seat)
	there.origin -= there.basis.z * house_inset(_catalogue, seat)
	var level := level_of(RectIndex.shape_back_of(layout, room))
	var mouthed := mouth_seated(there.origin, hinge, mouth_of(_catalogue, hinge), layout.dims_of(room))
	there.origin = mouthed if mouthed.is_finite() else Vector3(there.origin.x, unbuilt_floor(_catalogue, room, there.origin), there.origin.z)
	var view := room_view()
	var frame: StringName = view.placed_in if view != null else MapLayout.WORLD
	var beyond := RectIndex.room_transform(layout, own_room(), frame).affine_inverse() * RectIndex.room_transform(layout, room, frame)
	return transform.affine_inverse() * beyond * Transform3D(level * there.basis, there.origin)

static func unbuilt_floor(catalogue: MapCatalogue, id: String, local: Vector3) -> float:
	if BakedRooms.flag(catalogue, id, "aloft"):
		return TreeDeck.TOP
	var roof: RoofWalk = RoofWalk.of(catalogue, id)
	if roof != null:
		return roof.height(local)
	var field: CaveRoomField = CaveRoomField.of_room(catalogue, id)
	if field != null:
		return field.stand_at(local.x, local.z)
	var layout: MapLayout = catalogue.layout
	var drawn: float = layout.ground.drawn_floor(id, local)
	var swum: float = DrawnGround.swum_over(layout.ground, id, RectIndex.room_transform(layout, id), local) if layout.ground.surfaced(id) else NAN
	return maxf(drawn, swum) if not is_nan(swum) else drawn

static func level_of(back: Basis) -> Basis:
	return Basis.from_scale(Vector3(back.x.x, 1.0, back.z.z))

func unstretch(back: Basis) -> void:
	basis = level_of(back) * basis
	var leaf := get_node_or_null(LEAF_NODE) as Node3D
	if not standing_in or leaf == null or WayRecords.hangs_own_gate(row, face) or CaveMouth.knob_of(self, own_face()) != null:
		return
	var set_in: float = leaf.position.z
	leaf.transform = hinge_frame()
	if kept_back:
		leaf.position.z = set_in

func holds_hinge() -> bool:
	return face == hinge_of(row)

func shares_leaf() -> bool:
	return TypedRead.text(row, "drawer") == DRAWER and WayRecords.shuts(row) and not DiscoveryPolicy.row_conceals(row)

func stands_in_for_hinge() -> bool:
	var faces := TypedRead.dict(row, "faces")
	var hinge := hinge_of(row)
	if not shares_leaf() or holds_hinge() or not faces.has(hinge) \
			or TypedRead.dict(faces, hinge).get("frame") != TypedRead.dict(faces, face).get("frame"):
		return false
	return not other_faces().any(func(way: WayObject) -> bool: return way.holds_hinge() and way.is_visible_in_tree())

func other_faces() -> Array[WayObject]:
	var out: Array[WayObject] = []
	for node: Node in get_tree().get_nodes_in_group(key_group()):
		var way := node as WayObject
		if way != null and way != self and way.get_world_3d() == get_world_3d():
			out.append(way)
	return out

func tell_other_faces() -> void:
	for way: WayObject in other_faces():
		way.reseat.call_deferred()

func announce(stands: bool) -> void:
	if not shares_leaf():
		return
	var heard := tell_other_faces if holds_hinge() else reseat
	if stands != visibility_changed.is_connected(heard):
		if stands:
			visibility_changed.connect(heard, 0 if holds_hinge() else CONNECT_DEFERRED)
		else:
			visibility_changed.disconnect(heard)
	if holds_hinge():
		tell_other_faces()
	elif stands:
		reseat.call_deferred()

static func in_built_wall(faces: Dictionary, f: String) -> bool:
	var wall := TypedRead.text(TypedRead.dict(faces, f), "wall")
	return wall == "kit" or wall.begins_with("course:")

static func far_room_apart(catalogue: MapCatalogue, faces: Dictionary, f: String) -> bool:
	var face := TypedRead.dict(faces, f)
	var side := Grid.SIDES.find(TypedRead.text(face, "dir"))
	var room := TypedRead.text(face, "room")
	if side < 0 or faces.size() < 2 or not catalogue.room_table.has(room):
		return false
	var beside: Array = catalogue.layout.beside(room, side)
	return faces.keys().all(func(other: String) -> bool: return other == f or not beside.has(TypedRead.text(TypedRead.dict(faces, other), "room")))

static func stands_apart(row_in: Dictionary, f: String) -> bool:
	return TypedRead.flag(TypedRead.dict(TypedRead.dict(row_in, "faces"), f), APART)

static func frames_of(row_in: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var faces := TypedRead.dict(row_in, "faces")
	for f: String in faces:
		var frame := TypedRead.text(TypedRead.dict(faces, f), "frame")
		if not frame in out:
			out.append(frame)
	return out

static func face_rooms(row_in: Dictionary) -> Array:
	return TypedRead.dict(row_in, "faces").values().map(func(side: Variant) -> String: return TypedRead.text(TypedRead.dict_of(side), "room"))

static func in_planned_wall(catalogue: MapCatalogue, rooms: Array) -> bool:
	var sockets := BuildingIndex.resolved(catalogue, "sockets")
	return rooms.any(func(id: String) -> bool: return (sockets.get(id, Vector2.ZERO) as Vector2).y > 0.0)

static func model_face(row_in: Dictionary) -> String:
	var space := model_space(row_in)
	if space.is_empty():
		return ""
	var faces := TypedRead.dict(row_in, "faces")
	var crosses := frames_of(row_in).size() > 1
	var hinge := hinge_of(row_in)
	var found := ""
	for f: String in faces:
		var side := TypedRead.dict(faces, f)
		if WayRecords.unseen(side):
			continue
		var stands := TypedRead.text(side, "frame") != space and not WaySeat.hangs(side) if crosses else TypedRead.text(side, "wall").begins_with("model:")
		if stands and (found.is_empty() or f == hinge):
			found = f
	return found

static func behind_model(row_in: Dictionary, f: String) -> bool:
	var stood := model_face(row_in)
	return not stood.is_empty() and stood != f and frames_of(row_in).size() == 1

static func on_model(row_in: Dictionary, f: String) -> bool:
	if TypedRead.text(row_in, "drawer") != DRAWER or not hangs_leaf(row_in, f):
		return false
	var faces := TypedRead.dict(row_in, "faces")
	var frame := TypedRead.text(TypedRead.dict(faces, f), "frame")
	for each: String in faces:
		var side := TypedRead.dict(faces, each)
		if TypedRead.text(side, "frame") == frame and TypedRead.text(side, "wall").begins_with("model:"):
			return true
	return false

static func make(row_in: Dictionary, f: String, tall: float = 1.0) -> WayObject:
	if not draws_face(row_in, f) and not WaySeat.waits(row_in, f):
		return null
	var faces: Dictionary = row_in.get("faces", {}) if row_in.get("faces") is Dictionary else {}
	var why: String = refusal(row_in, f)
	if not why.is_empty():
		push_error("WayObject: way row %s %s: an unfinished bake (FIX.907, fact face.wall: bake/ways/way_records.py set_walls() never stamped it); nothing drawn"
				% [str(row_in.get("key", "")), why])
		return null
	var way := WayObject.new()
	var stood := MallornFrames.gate_of(TypedRead.text(row_in, "key"))
	way.row = city_gate(row_in, stood) if not stood.is_empty() else portal_gate(row_in, f)
	way.face = f
	way.name = "Way_%s_%s" % [str((faces[f] as Dictionary).get("room", "")), str((faces[f] as Dictionary).get("dir", ""))]
	way.transform = window_transform(faces[f], tall) * placed_in_city(stood, f)
	return way

static func city_gate(source: Dictionary, stood: Dictionary) -> Dictionary:
	var local := source.duplicate(true)
	TypedRead.dict(local, "leaf").merge(TypedRead.dict(stood, "leaf"), true)
	return local

static func placed_in_city(stood: Dictionary, f: String) -> Transform3D:
	var seat := TypedRead.dict(TypedRead.dict(stood, "seats"), f)
	if seat.is_empty():
		return Transform3D.IDENTITY
	var at := MallornFrames.pair(seat["at"])
	return Transform3D(Basis(Vector3.UP, TypedRead.num(seat, "turn")), Vector3(at.x, 0.0, at.y))

static func portal_gate(source: Dictionary, f: String) -> Dictionary:
	if source.get("kind") != "portal" or source.get("drawer") != DRAWER or not WayRecords.shuts(source):
		return source
	var model := HouseKitCrown.gate_model(TypedRead.text(source, "key"))
	var frame := TypedRead.text(model, "lift_frame")
	if frame.is_empty() or TypedRead.dict(TypedRead.dict(source, "faces"), f).get("frame") != frame:
		return source
	var local := source.duplicate(true)
	local["leaf"].merge({"kind":"portcullis", "material":"iron", "model":model, "opening":source["opening"]}, true)
	return local

static func refusal(row_in: Dictionary, f: String = "") -> String:
	var faces: Dictionary = row_in.get("faces", {}) if row_in.get("faces") is Dictionary else {}
	var own: bool = str(row_in.get("drawer", "")) == DRAWER
	for key: String in faces:
		if not own and not f.is_empty() and key != f:
			continue
		if not own and f.is_empty() and not draws_face(row_in, key):
			continue
		var face_row: Dictionary = faces[key] if faces[key] is Dictionary else {}
		if str(face_row.get("wall", "")).is_empty():
			return "face %s has no wall" % key
		var window: Dictionary = face_row.get("window", {}) if face_row.get("window") is Dictionary else {}
		if not window.has("depth"):
			return "face %s's window has no depth" % key
	if not own:
		return ""
	var leaf: Dictionary = row_in.get("leaf", {}) if row_in.get("leaf") is Dictionary else {}
	if not str(leaf.get("kind", "none")) in ["none", ""] and not faces.has(hinge_of(row_in)):
		return "its leaf has no seat (leaf.hinge %s)" % [leaf.get("hinge")]
	return ""

static func hang_all(view: Node3D, room_id: String, catalogue: MapCatalogue, overlay: MapOverlay = null) -> void:
	if catalogue == null:
		return
	var holder: Node3D = null
	var walls: Dictionary = over_walls(catalogue, overlay)
	for pair: Array in WayRecords.sides_of(catalogue, room_id):
		var tall := MapLayout.room_scale(catalogue.layout, room_id) if catalogue.layout != null else 1.0
		var way := make(placed(catalogue, TypedRead.dict(WayRecords.sides(catalogue), str(pair[0]))), str(pair[1]), tall)
		if way == null:
			continue
		way.over_wall = str(walls.get(str(pair[0]), ""))
		way.hung_over = overlay
		if holder == null:
			holder = Node3D.new()
			holder.name = HOLDER
			view.add_child(holder)
		way.position -= way.basis.z * way.house_inset(catalogue, way.face)
		holder.add_child(way)
		if not way.seat_mouth(catalogue, room_id):
			way.stand_on(Placement.view_ground(view))
		way.frame_node(Placement.view_ground(view))
		if view is MapRoomView:
			way.labelled(view as MapRoomView)
		way.follow(catalogue, doors_in(way.get_tree()) if way.is_inside_tree() else null, DiscoveryPolicy.of(catalogue))
	if holder != null and view is MapRoomView:
		for side: int in range(Grid.SIDES.size()):
			InsideOnly.tag_leaves(view as MapRoomView, side)

static func hang_listed(view: MapRoomView, room_id: String, catalogue: MapCatalogue, ways: PackedStringArray) -> void:
	var holder := Node3D.new()
	holder.name = HOLDER
	view.add_child(holder)
	for listed: String in ways:
		var way := make(placed(catalogue, TypedRead.dict(WayRecords.sides(catalogue), listed.get_slice(" ", 0))), listed.get_slice(" ", 1), MapLayout.room_scale(catalogue.layout, room_id))
		if way == null:
			continue
		way.hung_over = view.room_build.overlay
		way.position -= way.basis.z * way.house_inset(catalogue, way.face)
		holder.add_child(way)
		way.stand_on(Placement.view_ground(view))
		way.frame_node(Placement.view_ground(view))
		way.follow(catalogue, doors_in(way.get_tree()) if way.is_inside_tree() else null, DiscoveryPolicy.of(catalogue))

static func over_walls(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	if overlay == null:
		return {}
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	return pieces.over_wall if pieces != null else {}

static func middle_of(view: MapRoomView, side: int) -> Vector3:
	if view.freed_sides.has(side):
		return view.freed_sides[side]["door"]
	for way: WayObject in of_view(view):
		if way.direction() == Grid.SIDES[side]:
			return (way.get_parent() as Node3D).transform * way.position
	return Vector3.INF

static func meshes_at(view: Node3D, direction: String) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for way: WayObject in of_view(view):
		if way.exit_direction() == direction:
			for node: Node in way.find_children("*", "MeshInstance3D", true, false):
				out.append(node as MeshInstance3D)
	return out

static func of_view(view: Node3D) -> Array[WayObject]:
	var out: Array[WayObject] = []
	var holder: Node = view.get_node_or_null(HOLDER)
	if holder != null:
		for way: Node in holder.get_children():
			if way is WayObject:
				out.append(way as WayObject)
	return out

static func window_transform(face_row: Dictionary, tall: float = 1.0) -> Transform3D:
	var window: Dictionary = face_row.get("window", {})
	var at: Array = window.get("at", [0.0, 0.0])
	var side: int = Grid.SIDES.find(str(face_row.get("dir", "")))
	var out: Vector3 = RectIndex.side_normal(side) if side >= 0 else Vector3.BACK
	var across: Vector3 = Vector3.UP.cross(out)
	return Transform3D(Basis(across, Vector3.UP * tall, out), Vector3(float(at[0]), 0.0, -float(at[1])))

func stand_on(ground: Callable) -> void:
	var height: float = float(ground.call(position)) if ground.is_valid() else NAN
	position = Vector3(position.x, height if is_finite(height) else 0.0, position.z)

func settle() -> void:
	var baked: Dictionary = row if _baked.is_empty() else _baked
	if not WaySeat.waits(baked, face) or not is_inside_tree():
		return
	if _baked.is_empty():
		_baked = row
		_stood = transform
	row = _baked
	transform = _stood
	var icon := WaySeat.nearest(self, model_space(row))
	if icon != null:
		var found := WaySeat.on_front(icon, row, face)
		if not found.is_empty():
			row = found["row"]
			global_transform = found["at"]
		elif not _warned:
			_warned = true
			push_warning("WayObject: way row %s: no doorway is measured on the front of %s; no leaf hangs there" % [str(row.get("key", "")), icon.model_path])
	redraw()

func redraw() -> void:
	still_leaves()
	for child: Node in get_children():
		remove_child(child)
		child.free()
	label = null
	shown = ""
	kept_back = false
	_whole.clear()
	if _catalogue != null and draws_face(row, face):
		follow(_catalogue, _doors, _discovery)

func seat_mouth(catalogue: MapCatalogue, room_id: String) -> bool:
	_catalogue = catalogue
	var face_row: Dictionary = row["faces"][face]
	var mouth: Dictionary = mouth_of(catalogue, face_row)
	var dims: Vector2 = catalogue.layout.dims_of(room_id) if catalogue != null and catalogue.layout != null and catalogue.room_table.has(room_id) else Vector2.ONE
	return seat_mouth_of(mouth, dims)

func seat_mouth_of(mouth: Dictionary, dims: Vector2 = Vector2.ONE) -> bool:
	var seated := mouth_seated(position, row["faces"][face], mouth, dims)
	if not seated.is_finite():
		return false
	position = seated
	return true

static func mouth_seated(at: Vector3, face_row: Dictionary, mouth: Dictionary, dims: Vector2) -> Vector3:
	var side: int = Grid.SIDES.find(str(face_row.get("dir", "")))
	if mouth.is_empty() or side < 0:
		return Vector3.INF
	var seat: Vector2 = mouth["seat"] as Vector2
	var out: Vector3 = RectIndex.side_normal(side) * (seat.x + CaveMouth.SEAT_FRONT)
	var along: Vector3 = Vector3(seat.y, 0.0, 0.0) if side == 1 or side == 3 else Vector3(0.0, 0.0, -seat.y)
	var shift: Vector3 = out + along
	return Vector3(at.x + shift.x / maxf(dims.x, 0.01), -float(mouth.get("sink", 0.0)), at.z + shift.z / maxf(dims.y, 0.01))

static func mouth_word(seats: Variant, face_row: Dictionary) -> String:
	if not seats is Dictionary:
		return ""
	var key: String = "%s:%s" % [TypedRead.text(face_row, "room"), TypedRead.text(face_row, "dir")]
	return TypedRead.text(TypedRead.dict(TypedRead.dict(seats as Dictionary, CaveMouth.DRAWN), key), "drawn")

static func mouth_of_seats(seats: Variant, face_row: Dictionary) -> Dictionary:
	if not seats is Dictionary:
		return {}
	var key: String = "%s:%s" % [str(face_row.get("room", "")), str(face_row.get("dir", ""))]
	if mouth_word(seats, face_row) != "pocket":
		return {}
	var frame_row: Variant = ((seats as Dictionary).get("frames", {}) as Dictionary).get(key)
	if not frame_row is Dictionary:
		return {}
	var opening: Dictionary = MouthFrame.opening_of(frame_row as Dictionary)
	if opening.is_empty():
		return {}
	var seat_row: Variant = ((seats as Dictionary).get("seats", {}) as Dictionary).get(key)
	opening["seat"] = Vector2(float((seat_row as Array)[0]), float((seat_row as Array)[1])) if seat_row is Array and (seat_row as Array).size() >= 2 else Vector2.ZERO
	return opening

static func mouth_of(catalogue: MapCatalogue, face_row: Dictionary) -> Dictionary:
	if catalogue == null:
		return {}
	return mouth_of_seats(KeptClear.mouth_seats(catalogue), face_row)

static func course_height(face_row: Dictionary) -> float:
	if not str(face_row.get("wall", "")).begins_with("course:"):
		return NAN
	var measured: float = TypedRead.num(face_row, "course_top")
	if measured > 0.0:
		return measured
	var flanks: Variant = face_row.get("flanks")
	if not flanks is Array:
		return NAN
	var low: float = INF
	for value: Variant in flanks as Array:
		var h: float = float(value)
		if h > 0.0:
			low = minf(low, h)
	return low if low < INF else NAN

static func opening_of_seats(row_in: Dictionary, f: String, seats: Variant) -> Dictionary:
	var face_row: Dictionary = (row_in.get("faces", {}) as Dictionary).get(f, {})
	var mouth: Dictionary = mouth_of_seats(seats, face_row)
	if not mouth.is_empty():
		return mouth
	var window: Dictionary = face_row.get("window", {}) if face_row.get("window") is Dictionary else {}
	var leaf: Dictionary = seated_leaf(row_in, f)
	var said: Array = leaf.get("size", []) if leaf.get("size") is Array else []
	var width: float = float(said[0]) if said.size() == 2 else float(window.get("width", 1.4))
	var height: float = float(said[1]) if said.size() == 2 else float(window.get("height", 2.4))
	var hole: Vector2 = CaveMouth.knob_opening(mouth_word(seats, face_row))
	if hole != Vector2.ZERO:
		width = hole.x
		height = hole.y
	var course_h: float = course_height(face_row)
	if not is_nan(course_h):
		height = minf(height, course_h)
	return {"width": width, "height": height, "depth": float(window.get("depth", 0.0)), "sink": 0.0}

static func opening_of(row_in: Dictionary, f: String, catalogue: MapCatalogue = null) -> Dictionary:
	return opening_of_seats(row_in, f, KeptClear.mouth_seats(catalogue) if catalogue != null else null)

static func filling(row_in: Dictionary, f: String, open: bool, found: bool) -> String:
	if not open and not found and covered(row_in, f):
		return COVER
	return LEAF if hangs_leaf(row_in, f) else NOTHING

static func covered(row_in: Dictionary, f: String) -> bool:
	var face_row: Dictionary = (row_in.get("faces", {}) as Dictionary).get(f, {})
	return face_row.get("cover") is Dictionary and (DiscoveryPolicy.face_conceals(face_row) \
			or (not ring_cover_of(row_in, f).is_empty() and DiscoveryPolicy.row_conceals(row_in)))

static func reads_as_wall(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	var row_in := WayRecords.side_row(catalogue, id, direction)
	if row_in.is_empty():
		return catalogue.known_targets(id, direction).is_empty()
	if HouseDoor.walled_up(catalogue, row_in, id):
		return true
	var shown_here: bool = DiscoveryPolicy.of(catalogue).row_shown(row_in, func() -> bool: return HouseDoor.in_whole_wall(catalogue, row_in, id))
	var faces := TypedRead.dict(row_in, "faces")
	return not shown_here and faces.keys().any(func(f: String) -> bool:
		var face_row := TypedRead.dict(faces, f)
		return TypedRead.text(face_row, "room") == id and TypedRead.text(face_row, "dir") == direction and covered(row_in, f))

static func hangs_leaf(row_in: Dictionary, f: String) -> bool:
	var leaf: Dictionary = row_in.get("leaf", {}) if row_in.get("leaf") is Dictionary else {}
	return not str(leaf.get("kind", "none")) in ["none", ""] and WayRecords.shuts(row_in) and seats(row_in).has(f)

static func mouth_hangs(row_in: Dictionary, f: String) -> bool:
	var leaf := TypedRead.dict(row_in, "leaf")
	if TypedRead.text(leaf, "kind", "none") in ["none", ""] or not WayRecords.shuts(row_in) or leafless(row_in, f):
		return false
	var faces := TypedRead.dict(row_in, "faces")
	var frame := TypedRead.text(TypedRead.dict(faces, f), "frame")
	return not seats(row_in).any(func(seat: String) -> bool: return TypedRead.text(TypedRead.dict(faces, seat), "frame") == frame)

static func seats(row_in: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var faces: Dictionary = row_in.get("faces", {}) if row_in.get("faces") is Dictionary else {}
	if str(row_in.get("drawer", "")) != DRAWER:
		var seated: Array[String] = []
		for f: String in faces:
			var frame := TypedRead.text(TypedRead.dict(faces, f), "frame")
			if seats_face(row_in, f) and not leafless(row_in, f) and not frame in seated:
				seated.append(frame)
				out.append(f)
		return out
	var hinge: String = hinge_of(row_in)
	if not faces.has(hinge):
		return out
	var drawn_in: String = str((faces[hinge] as Dictionary).get("frame", ""))
	for f: String in faces:
		if not leafless(row_in, f) and not WayRecords.unseen(TypedRead.dict(faces, f)) and (f == hinge or str((faces[f] as Dictionary).get("frame", "")) != drawn_in or stands_apart(row_in, f)):
			out.append(f)
	return out

static func leafless(row_in: Dictionary, f: String) -> bool:
	return TypedRead.flag(TypedRead.dict(TypedRead.dict(row_in, "faces"), f), "leafless")

static func hinge_of(row_in: Dictionary) -> String:
	var leaf: Dictionary = row_in.get("leaf", {}) if row_in.get("leaf") is Dictionary else {}
	var frame := TypedRead.text(TypedRead.dict(leaf, "model"), "lift_frame")
	if not frame.is_empty() and not leaf.has("hinge"):
		var faces := TypedRead.dict(row_in, "faces")
		for side: String in faces:
			if TypedRead.dict(faces, side).get("frame") == frame:
				return side
	return str(leaf.get("hinge", ""))

static func seated_leaf(row_in: Dictionary, f: String = "") -> Dictionary:
	var leaf: Dictionary = (row_in.get("leaf", {}) as Dictionary).duplicate() if row_in.get("leaf") is Dictionary else {}
	var per_face: Dictionary = leaf.get("per_face", {}) if leaf.get("per_face") is Dictionary else {}
	var seat: Variant = per_face.get(f if per_face.has(f) else hinge_of(row_in))
	if seat is Dictionary:
		leaf.merge(seat as Dictionary, true)
	leaf.erase("per_face")
	leaf["turned"] = not f.is_empty() and str(leaf.get("rock_face", f)) != f
	return leaf

static func unfinished(leaf: Dictionary) -> Dictionary:
	var model: Dictionary = TypedRead.dict(leaf, "model")
	if not model.has("finish"):
		return leaf
	var bare: Dictionary = leaf.duplicate()
	bare["model"] = model.duplicate()
	(bare["model"] as Dictionary).erase("finish")
	return bare

func leaf_thickness() -> float:
	return thickness_of(row, face)

static func thickness_of(row_in: Dictionary, f: String) -> float:
	return DoorwayOpenings.thickness(seated_leaf(row_in, f))

func draw_state(open: bool, found: bool) -> void:
	InsideOnly.blind(self, HouseDoor.work_unseen_from(_catalogue, row, face, open), false)
	var now: String = WALLED if HouseDoor.walled_up(_catalogue, row, own_room()) else (MARKER if not over_wall.is_empty() else filling(row, face, open, found))
	var knob := CaveMouth.knob_of(self, own_face())
	if knob != null and now == NOTHING and mouth_hangs(row, face):
		now = LEAF
	support_kept = keeps_to_own_room(row, face, open, found)
	show_support(now)
	if knob != null:
		knob.visible = now != COVER
	if now == shown:
		if now != LEAF:
			return
		if open or (hung_kind() == leaf_kind() and (not secret_way() or hung_found() == found)):
			keep_to_own_room(keeps_to_own_room(row, face, open, found), open)
			swing(open, true)
			return
	var ajar: bool = now == shown and stands_open()
	still_leaves()
	keep_label(false)
	shown = now
	made += 1
	kept_back = false
	_whole.clear()
	for child: Node in get_children():
		if child == label or child.name == FRAME_NODE or child.name == SUPPORT_NODE:
			continue
		remove_child(child)
		child.queue_free()
	if label != null:
		label.visible = not now in [COVER, WALLED]
		InsideOnly.look_again(label)
	var frame: Node3D = get_node_or_null(FRAME_NODE) as Node3D
	if frame != null:
		frame.visible = now != WALLED
	match now:
		COVER:
			fade_with_side(cover_node())
		LEAF:
			fade_with_side(leaf_node(found))
			keep_to_own_room(keeps_to_own_room(row, face, open, found), open)
			if ajar:
				swing(true, false)
			swing(open, ajar)
		MARKER:
			marker()

func hung_kind() -> String:
	var node: Node = get_node_or_null(LEAF_NODE)
	return str(node.get_meta(LEAF_KIND)) if node != null else ""

func hung_found() -> bool:
	var node: Node = get_node_or_null(LEAF_NODE)
	return bool(node.get_meta(LEAF_FOUND, false)) if node != null else false

func stands_open() -> bool:
	var leaves: Array[MeshInstance3D] = hung_leaves(self)
	return not leaves.is_empty() and Door.of(leaves[0]).open

func still_leaves() -> void:
	for leaf: MeshInstance3D in hung_leaves(self):
		var door: Door = Door.of(leaf)
		if door.tween != null and door.tween.is_valid():
			door.tween.kill()
		door.tween = null

static func keeps_to_own_room(row_in: Dictionary, f: String, open: bool, found: bool) -> bool:
	return not open and not found and not covered_across(row_in, f).is_empty()

static func covered_across(row_in: Dictionary, f: String) -> String:
	var sides: Dictionary = TypedRead.dict(row_in, "faces")
	var frame: String = TypedRead.text(TypedRead.dict(sides, f), "frame")
	for other: String in sides:
		if other != f and TypedRead.text(TypedRead.dict(sides, other), "frame") == frame and covered(row_in, other):
			return other
	return ""

static func course_cover_of(row_in: Dictionary, f: String) -> Dictionary:
	var cover: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(row_in, "faces"), f), "cover")
	return cover if TypedRead.text(cover, "of") == "course" else {}

static func ring_cover_of(row_in: Dictionary, f: String) -> Dictionary:
	var cover: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(row_in, "faces"), f), "cover")
	return cover if TypedRead.text(cover, "of") == "ring" else {}

static func seen_through(row_in: Dictionary, f: String) -> bool:
	return TypedRead.text(course_cover_of(row_in, f), "mesh") in SEEN_THROUGH

static func cover_reach(row_in: Dictionary, f: String, low: float, high: float, side: float) -> float:
	var face_row: Dictionary = TypedRead.dict(TypedRead.dict(row_in, "faces"), f)
	var window: Dictionary = TypedRead.dict(face_row, "window")
	var hole: float = TypedRead.num(window, "width") * 0.5 + COVER_TOLERANCE
	var at: Array = TypedRead.arr(window, "at")
	var off: float = Vector3(float(at[0]), 0.0, -float(at[1])).dot(window_transform(face_row).basis.x) if at.size() > 1 else 0.0
	var flanks: Array = TypedRead.arr(face_row, "flanks")
	var wall: float = float(flanks.min()) if not flanks.is_empty() and low + off >= -side - COVER_TOLERANCE and high + off <= side + COVER_TOLERANCE else 0.0
	var stones: Array = TypedRead.arr(course_cover_of(row_in, f), "stones")
	if stones.is_empty():
		return maxf(wall, TypedRead.num(window, "height") if low >= -hole and high <= hole else 0.0)
	var span := Vector2(INF, -INF)
	for stone: Array in stones:
		span = Vector2(minf(span.x, float(stone[2]) - float(stone[5]) * 0.5), maxf(span.y, float(stone[2]) + float(stone[5]) * 0.5))
	var least: float = INF
	var steps: int = ceili((high - low) / REACH_STEP) + 1
	for i: int in range(steps + 1):
		var x: float = lerpf(low, high, float(i) / steps)
		var top: float = 0.0
		for stone: Array in stones:
			if absf(x - float(stone[2])) <= float(stone[5]) * 0.5 + COVER_TOLERANCE:
				top = maxf(top, float(stone[3]) + float(stone[6]))
		least = minf(least, wall if x < span.x - COVER_TOLERANCE or x > span.y + COVER_TOLERANCE else top)
	return least

func keep_to_own_room(kept: bool, open: bool) -> void:
	keep_label(kept)
	var node: Node3D = get_node_or_null(LEAF_NODE) as Node3D
	if node == null:
		return
	if kept != kept_back:
		kept_back = kept
		stand_back(node, kept)
	var known: bool = _discovery.row_known(row) if _discovery != null else not kept
	var alone: bool = keeps_to_own_room(row, face, open, known) and hides_leaf(node, covered_across(row, face))
	if alone == node.has_meta(InsideOnly.META):
		return
	if alone:
		InsideOnly.tag(node, PackedStringArray([own_room()]))
	else:
		InsideOnly.untag(node)
		node.visible = true

func stand_back(node: Node3D, kept: bool) -> void:
	if kept:
		set_back(node)
	else:
		for piece: MeshInstance3D in _whole:
			piece.mesh = _whole[piece]
		_whole.clear()
		node.position.z = 0.0
	var body: StaticBody3D = node.get_node_or_null("Collider") as StaticBody3D
	if body != null:
		var board: CollisionShape3D = body.get_child(0) as CollisionShape3D
		var end: float = node.position.z + board.position.z + (board.shape as BoxShape3D).size.z * 0.5
		body.position.z = minf(0.0, leaf_end(row, face) - end) if kept else 0.0

func hides_leaf(node: Node3D, across: String) -> bool:
	if seen_through(row, across):
		return true
	var tall: float = transform.basis.y.length()
	var side: float = side_across(across)
	var stands: Dictionary[MeshInstance3D, Transform3D] = shut_places(node, node.transform)
	for piece: MeshInstance3D in stands:
		var box: AABB = stands[piece] * piece.mesh.get_aabb()
		if box.end.y * tall > cover_reach(row, across, -box.end.x, -box.position.x, side) * scale_across(across) + COVER_TOLERANCE:
			return true
	return false

func side_across(across: String) -> float:
	var face_row: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), across)
	var dims: Vector2 = Vector2.ONE if _catalogue == null or _catalogue.layout == null else _catalogue.layout.dims_of(TypedRead.text(face_row, "room"))
	return Grid.SIZE * 0.5 * (dims.x if TypedRead.text(face_row, "dir") in ["north", "south"] else dims.y)

func scale_across(across: String) -> float:
	if _catalogue == null or _catalogue.layout == null:
		return 1.0
	return MapLayout.room_scale(_catalogue.layout, TypedRead.text(TypedRead.dict(TypedRead.dict(row, "faces"), across), "room"))

func keep_label(kept: bool) -> void:
	if label == null or label.has_meta(InsideOnly.META) == kept:
		return
	if kept:
		InsideOnly.tag(label, PackedStringArray([own_room()]))
	else:
		InsideOnly.untag(label)
	label.visible = not kept

func set_back(node: Node3D) -> void:
	var stands: Dictionary[MeshInstance3D, Transform3D] = shut_places(node, Transform3D.IDENTITY)
	var near: float = INF
	var far: float = -INF
	for piece: MeshInstance3D in stands:
		var box: AABB = stands[piece] * piece.mesh.get_aabb()
		near = minf(near, box.position.z)
		far = maxf(far, box.end.z)
	var limit: float = leaf_end(row, face)
	if far <= limit:
		return
	var window: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(row, "faces"), face), "window")
	var front: float = TypedRead.num(window, "near", window_size().z * 0.5)
	var back: float = clampf(near + front, 0.0, far - limit)
	node.position.z = -back
	if far - back <= limit + 0.001:
		return
	for piece: MeshInstance3D in stands:
		var at: Transform3D = Transform3D(Basis.IDENTITY, node.position) * stands[piece]
		if (at * piece.mesh.get_aabb()).end.z > limit - PRESSED_BACK:
			_whole[piece] = piece.mesh
			piece.mesh = pressed(piece.mesh, at, limit, far - back)

static func shut_places(node: Node3D, at: Transform3D) -> Dictionary[MeshInstance3D, Transform3D]:
	var out: Dictionary[MeshInstance3D, Transform3D] = {}
	for child: Node in node.get_children():
		var part: Node3D = child as Node3D
		if part == null:
			continue
		var door: Door = Door.of(part)
		var stands: Transform3D = at * (door.transform_at(0.0) if door != null else part.transform)
		var piece: MeshInstance3D = part as MeshInstance3D
		if piece != null and piece.mesh != null and piece.mesh.get_surface_count() > 0:
			out[piece] = stands
		out.merge(shut_places(part, stands))
	return out

static func pressed(mesh: Mesh, at: Transform3D, limit: float, far: float) -> ArrayMesh:
	var start: float = limit - PRESSED_BACK
	var share: float = PRESSED_BACK / (far - start) - 1.0
	var out: Vector3 = at.basis.inverse() * Vector3.BACK
	var source: ArrayMesh = mesh as ArrayMesh
	var result := ArrayMesh.new()
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in range(points.size()):
			var past: float = (at * points[i]).z - start
			if past > 0.0:
				points[i] += out * (past * share)
		arrays[Mesh.ARRAY_VERTEX] = points
		GpuReadback.add_held(result, source.surface_get_primitive_type(surface) if source != null else Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
				source.surface_get_format(surface) & GpuReadback.CARRIED_FORMAT if source != null else 0)
		result.surface_set_material(surface, mesh.surface_get_material(surface))
	ModelMeshes.mark(result, KitLoad.paths_of(mesh))
	return result

func swing(open: bool, animate: bool) -> void:
	var node: Node3D = get_node_or_null(LEAF_NODE) as Node3D
	if node == null:
		return
	var view: MapRoomView = room_view()
	var leaves: Array[MeshInstance3D] = hung_leaves(node)
	var body: StaticBody3D = node.get_node_or_null("Collider") as StaticBody3D
	if body != null:
		for shape: Node in body.get_children():
			(shape as CollisionShape3D).disabled = open
	if leaves.is_empty():
		node.visible = not open
		InsideOnly.look_again(node)
		return
	WayLid.swing_leaves(view, leaves, open, animate and view != null and is_inside_tree(), open and turns_away())

func turns_away() -> bool:
	var seat := hinge_of(row) if standing_in else face
	var sides := TypedRead.dict(row, "faces")
	var here := TypedRead.dict(sides, seat)
	if CaveMouth.knob_of(self, own_face()) != null or not (backed(sides, seat) or swings_into_open(here, hung_kind())):
		return false
	return TypedRead.text(here, "room") == held_from or open_from(here)

static func swings_into_open(side: Dictionary, kind: String) -> bool:
	return TypedRead.text(side, "wall") in OPEN_BEHIND and not kind in DoorwayOpenings.ROLLED and not kind in DoorwayOpenings.PARTED

func open_from(side: Dictionary) -> bool:
	if _doors == null or not _doors.has_method(&"is_open") or not _doors.has_method(&"key_of"):
		return false
	var key: String = str(_doors.call(&"key_of", _catalogue, TypedRead.text(side, "room")))
	return bool(_doors.call(&"is_open", key, WayRecords.exit_of(side)))

static func hung_leaves(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child: Node in node.get_children():
		if child is MeshInstance3D and Door.of(child) != null:
			out.append(child as MeshInstance3D)
		out.append_array(hung_leaves(child))
	return out

func fade_with_side(node: Node) -> void:
	var view: MapRoomView = room_view()
	var side: int = Grid.SIDES.find(direction())
	if view == null or node == null:
		return
	if side < 0:
		view.note_late_piece()
		return
	for piece: Node in node.find_children("*", "GeometryInstance3D", true, false):
		view.fade_with_side(side, piece as GeometryInstance3D)

const FREE_FRAME: String = "posts"
const FREE_POST: float = 0.24

func free_frame(frame: Dictionary) -> void:
	var said: Array = frame.get("size", []) if frame.get("size") is Array else []
	var width: float = float(said[0]) if said.size() > 1 else window_size().x
	var height: float = float(said[1]) if said.size() > 1 else window_size().y
	var node := Node3D.new()
	node.name = FRAME_NODE
	add_child(node)
	var parts: Array[Transform3D] = []
	for x: float in [-(width + FREE_POST) * 0.5, (width + FREE_POST) * 0.5]:
		parts.append(Transform3D(Basis.from_scale(Vector3(FREE_POST, height + FREE_POST, FREE_POST)), Vector3(x, (height + FREE_POST) * 0.5, 0.0)))
	parts.append(Transform3D(Basis.from_scale(Vector3(width + FREE_POST * 3.0, FREE_POST, FREE_POST * 1.2)), Vector3(0.0, height + FREE_POST * 0.5, 0.0)))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bar := BoxMesh.new()
	for part: Transform3D in parts:
		GpuReadback.append(tool, bar, 0, part)
	tool.generate_normals()
	var posts := MeshInstance3D.new()
	posts.name = "FreeFrame"
	posts.mesh = GpuReadback.made(tool)
	var material: Material = Palette.shade(null, TIMBER.darkened(0.25), 1.0, 0.0, Palette.DETAIL_NONE)
	posts.material_override = material
	posts.set_meta("opaque_material", material)
	node.add_child(posts)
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

static func part_file(part: String) -> String:
	return "res://assets/%s%s.glb" % [PART_FOLDER, part]

static func part_mesh(part: String) -> Mesh:
	return CaveKit.loaded(PART_FOLDER + part, part_file(part))

const DOOR_MODELS: String = "res://data/door_models.json"

static func leaf_files() -> Array[String]:
	var files: Array[String] = []
	for leaf_row: Variant in TypedRead.arr(WallKits.table(), "plain_leaves"):
		var leaf: WallKits.Leaf = WallKits.leaf_from(leaf_row)
		if leaf != null:
			files.append(leaf.path)
	for door: Variant in TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(DOOR_MODELS)), "doors").values():
		files.append(TypedRead.text(TypedRead.dict_of(door), "model"))
	for edge: String in HouseKitCrown.gate_models():
		var gate: Dictionary = HouseKitCrown.gate_model(edge)
		var leaves: Dictionary = TypedRead.dict(gate, "leaves")
		for part: String in [TypedRead.text(leaves, "left"), TypedRead.text(leaves, "right"), TypedRead.text(gate, "gatehouse")]:
			if not part.is_empty():
				files.append(part_file(part))
	return files

static func part_piece(part: String, piece_name: String) -> MeshInstance3D:
	var mesh := part_mesh(part)
	if mesh == null:
		return null
	var piece := MeshInstance3D.new()
	piece.name = piece_name
	piece.mesh = mesh
	var material: Material = HouseScans.piece_material(mesh)
	if material != null:
		piece.material_override = material
		piece.set_meta("opaque_material", material)
	return piece

static func gatehouse_node(part: String) -> Node3D:
	var piece := part_piece(part, "Gatehouse")
	if piece == null:
		return null
	var node := Node3D.new()
	node.add_child(piece)
	return node

func great_leaves(node: Node3D, leaves: Dictionary) -> void:
	var half: float = TypedRead.num(leaves, "half")
	var high: float = TypedRead.num(leaves, "high")
	var plane := Transform3D(Basis(), Vector3(0.0, 0.0, TypedRead.num(leaves, "at")))
	for hand: float in [-1.0, 1.0]:
		var piece := part_piece(TypedRead.text(leaves, "left" if hand < 0.0 else "right"), "LeafPiece")
		if piece == null:
			continue
		node.add_child(piece)
		var hinge := Vector3(hand * half, 0.0, 0.0)
		WayLid.hang_leaf(room_view(), piece, plane, Vector3.DOWN if hand > 0.0 else Vector3.UP, hinge, Vector3.ONE,
			Transform3D(Basis(), -hinge), WayLid.DOOR_SWING)
	node.add_child(collider(Vector3(half * 2.0, high, 0.3), Vector3(0.0, high * 0.5, plane.origin.z)))

const GATE_TOWER: float = 6.5
const GATE_TOWER_OUT: float = 2.6

func frame_node(ground: Callable) -> void:
	var frame: Dictionary = row.get("frame", {}) if row.get("frame") is Dictionary else {}
	if not seats(row).has(face):
		return
	if str(frame.get("kind", "")) == "kit_gate":
		var part := TypedRead.text(HouseKitCrown.gate_model(str(row.get("key", ""))), "gatehouse")
		if not part.is_empty() and hangs_leaf(row, face) and not covered(row, face):
			var gate := gatehouse_node(part)
			if gate != null:
				gate.name = FRAME_NODE
				add_child(gate)
				fade_with_side(gate)
		return
	if str(frame.get("kind", "")) == KeptClear.GATE_TOWER:
		if hangs_leaf(row, face) and not covered(row, face):
			var gate := TowerGate.build(leaf_size(), TypedRead.dict(frame, "passage"))
			gate.name = FRAME_NODE
			add_child(gate)
			fade_with_side(gate)
		return
	if str(frame.get("kind", "")) == FREE_FRAME:
		free_frame(frame)
		return
	if str(frame.get("kind", "")) != "gate_towers":
		return
	var piece: String = str(frame.get("piece", ""))
	var mesh: Mesh = NatureMeshes.mesh(piece) if NatureKit.has(piece) else null
	if mesh == null:
		return
	var node := Node3D.new()
	node.name = FRAME_NODE
	add_child(node)
	var scale_by: float = NatureKit.scale_for(piece, GATE_TOWER)
	var half: float = window_size().x * 0.5
	for sign_value: float in [-1.0, 1.0]:
		var tower := MeshInstance3D.new()
		tower.name = "GateTower%d" % (1 if sign_value < 0.0 else 2)
		tower.mesh = mesh
		var x: float = sign_value * (half + GATE_TOWER_OUT)
		var at: Vector3 = transform * Vector3(x, 0.0, 0.0)
		var height: float = float(ground.call(at)) if ground.is_valid() else NAN
		tower.transform = Transform3D(Basis.from_scale(Vector3.ONE * scale_by), Vector3(x, (height - position.y) / transform.basis.y.length() if is_finite(height) else 0.0, 0.0))
		var view: MapRoomView = room_view()
		if view != null:
			tower.material_override = view.kit_material(mesh)
			tower.set_meta("opaque_material", tower.material_override)
		node.add_child(tower)
	fade_with_side(node)

static func support_usable(box: AABB) -> bool:
	return box.size.x > 0.0 and box.size.y > 0.0 and box.size.z > 0.0

static func support_cross(sizes: Vector3) -> float:
	return SUPPORT_THICKNESS / maxf(sizes.x, sizes.z)

static func post_scale(sizes: Vector3, height: float) -> Vector3:
	var cross: float = support_cross(sizes)
	return Vector3(cross, height / sizes.y, cross)

static func post_transform(box: AABB, height: float, width: float, side: float, z_offset: float) -> Transform3D:
	var scaled: Vector3 = post_scale(box.size, height)
	return Transform3D(Basis.from_scale(scaled), Vector3(side * width * 0.5 - box.get_center().x * scaled.x,
			-box.position.y * scaled.y, z_offset - box.get_center().z * scaled.z))

static func post_depth(box: AABB) -> float:
	return box.size.z * support_cross(box.size)

static func beam_lies(sizes: Vector3) -> bool:
	return sizes.x >= sizes.y and sizes.x >= sizes.z

static func beam_span(opening: Vector2) -> float:
	return opening.x * SUPPORT_BEAM_SPAN

static func beam_scale(sizes: Vector3, opening: Vector2, count: int) -> float:
	return beam_span(opening) / (float(count) * sizes.x)

static func beam_count(sizes: Vector3, opening: Vector2) -> int:
	var count: int = 1
	while sizes.y * beam_scale(sizes, opening, count) > opening.y * SUPPORT_BEAM_HEIGHT:
		count += 1
	return count

static func beam_depth(box: AABB, opening: Vector2) -> float:
	var sizes: Vector3 = box.size
	if beam_lies(sizes):
		return sizes.z * beam_scale(sizes, opening, beam_count(sizes, opening))
	return sizes.z * support_cross(sizes)

static func support_depth(post_box: AABB, beam_box: AABB, opening: Vector2) -> float:
	return maxf(post_depth(post_box), beam_depth(beam_box, opening))

static func support_offset(leaf_far: float, side_sign: float, depth: float) -> float:
	return side_sign * (leaf_far + SUPPORT_CLEARANCE + depth * 0.5)

static func standing_beam_transform(box: AABB, opening: Vector2, z_offset: float) -> Transform3D:
	var sizes: Vector3 = box.size
	var cross: float = support_cross(sizes)
	var stretch: float = opening.x / sizes.y
	var beam_basis := Basis(Vector3(0.0, -cross, 0.0), Vector3(stretch, 0.0, 0.0), Vector3(0.0, 0.0, cross))
	return Transform3D(beam_basis, Vector3(-stretch * box.get_center().y,
			opening.y - sizes.x * cross * 0.5 + cross * box.get_center().x, z_offset - cross * box.get_center().z))

static func lying_beam_transforms(box: AABB, opening: Vector2, z_offset: float) -> Array[Transform3D]:
	var sizes: Vector3 = box.size
	var count: int = beam_count(sizes, opening)
	var even: float = beam_scale(sizes, opening, count)
	var span: float = beam_span(opening)
	var length: float = sizes.x * even
	var beam_basis := Basis.from_scale(Vector3.ONE * even)
	var center: Vector3 = box.get_center()
	var out: Array[Transform3D] = []
	for index: int in count:
		var middle := Vector3(-span * 0.5 + (float(index) + 0.5) * length, opening.y - sizes.y * even * 0.5, z_offset)
		out.append(Transform3D(beam_basis, middle - beam_basis * center))
	return out

static func beam_transforms(box: AABB, opening: Vector2, z_offset: float) -> Array[Transform3D]:
	if beam_lies(box.size):
		return lying_beam_transforms(box, opening, z_offset)
	var out: Array[Transform3D] = []
	out.append(standing_beam_transform(box, opening, z_offset))
	return out

func support_plane(post_box: AABB, beam_box: AABB, opening: Vector3) -> float:
	var depth: float = support_depth(post_box, beam_box, Vector2(opening.x, opening.y))
	var leaf: Dictionary = row.get("leaf", {}) if row.get("leaf") is Dictionary else {}
	var leaf_kind: String = str(leaf.get("kind", "none"))
	if leaf_kind == "none" or leaf_kind.is_empty():
		return 0.0
	var leaf_face: String = hinge_of(row)
	if leaf_face.is_empty() or not TypedRead.dict(row, "faces").has(leaf_face):
		leaf_face = face
	var leaf_window: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(row, "faces"), leaf_face), "window")
	var leaf_depth: float = TypedRead.num(leaf_window, "depth", opening.z)
	var leaf_far: float = leaf_depth * 0.5 + thickness_of(row, leaf_face) * 0.5
	var side_sign: float = 1.0 if leaf_face == face else -1.0
	return support_offset(leaf_far, side_sign, depth)

func add_support_posts(node: Node3D, mesh: Mesh, box: AABB, opening: Vector3, z_offset: float) -> void:
	for side: float in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		post.name = "Post%d" % (1 if side < 0.0 else 2)
		post.mesh = mesh
		post.transform = post_transform(box, opening.y, opening.x, side, z_offset)
		node.add_child(post)

func add_support_beam(node: Node3D, mesh: Mesh, box: AABB, opening: Vector3, z_offset: float) -> void:
	var made: Array[Transform3D] = beam_transforms(box, Vector2(opening.x, opening.y), z_offset)
	for index: int in made.size():
		var beam := MeshInstance3D.new()
		beam.name = "Beam" if index == 0 else "Beam%d" % (index + 1)
		beam.mesh = mesh
		beam.transform = made[index]
		node.add_child(beam)

func skin_support(node: Node3D) -> void:
	var view: MapRoomView = room_view()
	if view != null:
		for part: Node in node.get_children():
			var piece: MeshInstance3D = part as MeshInstance3D
			var skin: ShaderMaterial = view.kit_material(piece.mesh)
			piece.material_override = skin
			piece.set_meta("opaque_material", skin)
	fade_with_side(node)

func show_support(now: String) -> void:
	var support: Node3D = get_node_or_null(SUPPORT_NODE) as Node3D
	if support == null:
		return
	var stands: bool = now != WALLED and now != COVER
	if stands and support_kept:
		support.set_meta(InsideOnly.STANDING, true)
		InsideOnly.tag(support, PackedStringArray([own_room()]))
		return
	InsideOnly.untag(support)
	support.visible = stands

func support_node() -> void:
	if get_node_or_null(SUPPORT_NODE) != null:
		return
	var support: Dictionary = TypedRead.dict(row, "support")
	if support.is_empty() or face != TypedRead.text(support, "face"):
		return
	var post_mesh: Mesh = NatureMeshes.installed(TypedRead.text(support, "post"))
	var beam_mesh: Mesh = NatureMeshes.installed(TypedRead.text(support, "beam"))
	if post_mesh == null or beam_mesh == null:
		return
	var post_box: AABB = post_mesh.get_aabb()
	var beam_box: AABB = beam_mesh.get_aabb()
	if not support_usable(post_box) or not support_usable(beam_box):
		return
	var opening: Vector3 = window_size()
	if opening.x <= 0.0 or opening.y <= 0.0:
		return
	var z_offset: float = support_plane(post_box, beam_box, opening)
	var node := Node3D.new()
	node.name = SUPPORT_NODE
	add_child(node)
	show_support(shown)
	add_support_posts(node, post_mesh, post_box, opening, z_offset)
	add_support_beam(node, beam_mesh, beam_box, opening, z_offset)
	skin_support(node)

func marker() -> Node3D:
	var view: MapRoomView = room_view()
	if view != null and view.get_node_or_null(RoomExits.WAY_OUT + direction()) != null:
		return null
	var holder := Node3D.new()
	holder.name = MARKER_NODE
	add_child(holder)
	RoomExits.way_marker(view, _catalogue, str((row["faces"][face] as Dictionary).get("far", "")), Vector3.UP * (window_size().y * 0.5), holder)
	return holder

func follow(catalogue: MapCatalogue, doors: Node, discovery: DiscoveryPolicy) -> void:
	unwatch()
	_catalogue = catalogue
	_doors = doors
	_discovery = discovery
	InsideOnly.face_exit(self, catalogue, own_room(), direction())
	support_node()
	if _doors != null and _doors.has_method(&"watch"):
		_watched = door_keys()
		_doors.call(&"watch", self, _watched)
	if _discovery != null and not _discovery.secrets_changed.is_connected(_on_secrets):
		_discovery.secrets_changed.connect(_on_secrets)
	refresh()

func _on_secrets(_id: String, _direction: String) -> void:
	refresh()

func refresh() -> void:
	if not draws_face(row, face):
		return
	var face_row: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), face)
	InsideOnly.bury(self, BuriedWays.buried(_catalogue, own_room(), TypedRead.text(face_row, "dir")))
	if label == null and _catalogue != null and is_found() and room_view() != null:
		labelled(room_view())
	draw_state(held_open or is_open(), is_found())

static func hold_open(view: Node3D, open: bool, from: String = "") -> void:
	for way: WayObject in of_view(view):
		way.held_open = open
		way.held_from = from if open else ""
		way.refresh()

static func open_at(view: Node3D, direction: String) -> bool:
	for way: WayObject in of_view(view):
		if way.exit_direction() == direction and draws_face(way.row, way.face) and WayRecords.shuts(way.row) and (way.held_open or way.is_open()):
			return true
	return false

func is_open() -> bool:
	if not WayRecords.shuts(row):
		return true
	return door_sides().any(open_from)

func is_found() -> bool:
	return _discovery != null and _discovery.row_shown(row, func() -> bool: return HouseDoor.in_whole_wall(_catalogue, row, own_room()))

func own_room() -> String:
	return TypedRead.text(TypedRead.dict(TypedRead.dict(row, "faces"), face), "room")

func direction() -> String:
	return str((row["faces"][face] as Dictionary).get("dir", ""))

func exit_direction() -> String:
	return WayRecords.exit_of(row["faces"][face] as Dictionary)

func room_view() -> MapRoomView:
	var holder: Node = get_parent()
	return holder.get_parent() as MapRoomView if holder != null else null

func leaf_kind() -> String:
	var leaf: Dictionary = seated_leaf(row, face)
	if not SeatedSlab.seat_of(leaf).is_empty():
		return TypedRead.text(leaf, "kind")
	var found_as: String = str(WayLid.FOUND_AS.get(str(leaf.get("found_leaf", "")), ""))
	if not found_as.is_empty() and secret_way() and is_found():
		return found_as
	return str(leaf.get("kind", ""))

func leaf_material() -> String:
	var leaf: Dictionary = seated_leaf(row, face)
	var found_material: String = str(leaf.get("found_material", ""))
	if not found_material.is_empty() and WayLid.FOUND_AS.has(str(leaf.get("found_leaf", ""))) and secret_way() and is_found():
		return found_material
	return str(leaf.get("material", ""))

func wears_timber_leaf() -> bool:
	return str(seated_leaf(row, face).get("found_leaf", "")) == "kit" and secret_way() and is_found()

func secret_way() -> bool:
	for f: String in faces():
		if bool((row["faces"][f] as Dictionary).get("secret", false)):
			return true
	return false

func leaf_size() -> Vector2:
	var open: Dictionary = opening_of(row, face, _catalogue)
	return Vector2(float(open["width"]), float(open["height"]))

func wall_family(view: MapRoomView) -> String:
	if str((row["faces"][face] as Dictionary).get("wall", "")) == NOTHING:
		return ""
	var side: int = Grid.SIDES.find(direction())
	var family: String = view.cave_sides[side] if side >= 0 and side < view.cave_sides.size() else ""
	if family.is_empty() or not WallKits.available(family):
		family = view.masonry if WallKits.available(view.masonry) else ""
	return family

func labelled(view: MapRoomView) -> void:
	if not draws_face(row, face):
		return
	if _catalogue != null and _catalogue.discovering() and not _catalogue.drawn(own_room()):
		return
	var side: int = Grid.SIDES.find(direction())
	if side < 0 or side >= view.door_entries.size():
		return
	var entry: Dictionary = view.door_entries[side]
	if entry.is_empty() and _catalogue != null and is_found():
		entry = KnownExits.entry_on(_catalogue, str((row["faces"][face] as Dictionary).get("room", "")), side)
	if exit_direction() == "up" and _catalogue != null and is_found():
		entry = {"label": KnownExits.label(_catalogue, own_room(), "up")}
	if entry.is_empty() or int(entry.get("shown_face", 0)) != 0:
		return
	var text: String = str(entry.get("label", ""))
	if text.is_empty():
		return
	var secret: bool = bool((row["faces"][face] as Dictionary).get("secret", false))
	label = RoomExits.marker_label(text, Vector3.UP * (window_size().y + 0.45), Color("aad6d5") if secret else Color("d0c9ae"), self)
	label.name = "WayLabel"

func faces() -> Array:
	return (row.get("faces", {}) as Dictionary).keys()

func window_size(of_face: String = face) -> Vector3:
	var face_row: Dictionary = row["faces"][of_face]
	var mouth: Dictionary = mouth_of(_catalogue, face_row)
	if not mouth.is_empty():
		return Vector3(float(mouth["width"]), float(mouth["height"]), float(mouth["depth"]))
	var window: Dictionary = face_row.get("window", {})
	return Vector3(float(window.get("width", 1.4)), float(window.get("height", 2.4)), float(window["depth"]))

func cover_node() -> Node3D:
	var size: Vector3 = window_size()
	var cover: Dictionary = row["faces"][face]["cover"]
	var node := Node3D.new()
	node.name = COVER_NODE
	node.set_meta("cover", cover)
	add_child(node)
	var view: MapRoomView = room_view()
	match str(cover.get("of", "")):
		"leaf":
			if view == null:
				return node
			var side: int = Grid.SIDES.find(direction())
			var leaf: Dictionary = unfinished(seated_leaf(row, face))
			if WayLooks.cover(view, node, side, TypedRead.text(cover, "word")) or WayLooks.build(view, node, side, leaf, str(leaf.get("kind", "")),
					str(leaf.get("material", "")), leaf_size(), wall_family(view), true, _catalogue):
				node.add_child(collider(size, Vector3(0.0, size.y * 0.5, size.z * 0.5)))
		"kit":
			kit_cover(node, cover, size, view)
		"course":
			course_cover(node, cover, size, view)
			run_behind(node, TypedRead.dict(cover, "behind"))
		"ring":
			ring_cover(node, cover)
			own_bay(node, TypedRead.dict(cover, "bay"), view)
	return node

func run_behind(node: Node3D, run: Dictionary) -> void:
	if run.is_empty():
		return
	var behind := Node3D.new()
	behind.name = "Behind"
	node.add_child(behind)
	ring_cover(behind, run)

func own_bay(node: Node3D, bay: Dictionary, view: MapRoomView) -> void:
	if bay.is_empty():
		return
	var own := Node3D.new()
	own.name = "OwnBay"
	node.add_child(own)
	kit_cover(own, bay, bay_size(bay), view)

static func bay_size(bay: Dictionary) -> Vector3:
	return Vector3(TypedRead.num(bay, "width"), TypedRead.num(bay, "height"), 0.0)

func kit_cover(node: Node3D, cover: Dictionary, size: Vector3, view: MapRoomView) -> void:
	var family: String = str(cover.get("family", ""))
	if not WallKits.available(family):
		return
	var made: Array = cover_cut(row, face, cover, size)
	if made.is_empty():
		return
	var mesh: Mesh = made[0]
	var cut: Mesh = made[1]
	var span: Vector2 = made[2]
	var piece := MeshInstance3D.new()
	piece.name = "CoverPiece"
	piece.mesh = cut
	if view != null:
		var rng := RandomNumberGenerator.new()
		rng.seed = (str(row.get("key", "")) + ":face-cover").hash()
		var shade: int = 1 + rng.randi() % 3
		var coursed: ShaderMaterial = coursed_material(cover, mesh, size.x, span, shade)
		piece.material_override = coursed if coursed != null else view.shaded_material(mesh, shade)
	node.add_child(piece)
	node.add_child(collider(Vector3(size.x, size.y, span.y - span.x), Vector3(0.0, size.y * 0.5, (span.x + span.y) * 0.5)))

static func cover_cut(row_in: Dictionary, f: String, cover: Dictionary, size: Vector3) -> Array:
	var family: String = str(cover.get("family", ""))
	var mesh: Mesh = CaveKit.mesh("wall", family, str(cover.get("kit", "")))
	if mesh != null and mesh.get_aabb().size.x < COVER_WHOLE * CaveKit.SEGMENT:
		mesh = CaveKit.mesh("wall", family)
	if mesh == null:
		return []
	var span: Vector2 = cover_span(row_in, f, float((cover["reach"] as Array)[0]))
	var key: String = "cut:%.3f:%.3f:%.3f:%.3f" % [size.x, size.y, span.x, span.y]
	var cut: Mesh = cut_of(mesh, key, cut_to_window.bind(mesh, Vector2(size.x, size.y), span))
	return [] if cut == null else [mesh, cut, span]

static func coursed_material(cover: Dictionary, mesh: Mesh, width: float, span: Vector2, shade: int = 0) -> ShaderMaterial:
	var kit: String = CaveKit.kit_of(mesh)
	var path: String = WallKits.path_of(kit, "wall")
	if HouseScans.piece_material(mesh) != null:
		return null
	if not SideFinish.coursed(path):
		return faced_material(TypedRead.arr(cover, "look"), mesh, path, shade)
	var tint: Color = WallKits.tint_of(kit) * SideFinish.tone_of(TypedRead.arr(cover, "look"))
	var box: AABB = mesh.get_aabb()
	var press: float = cut_press(box, span)
	return Palette.coursed_over(SideFinish.finish_of(mesh, path, tint, 1.0),
			Vector4(cut_start(box, width), box.size.x, box.position.x, box.size.y), Vector3(span.x - press * box.position.z, press, box.position.y))

static func faced_material(look: Array, mesh: Mesh, path: String, shade: int) -> ShaderMaterial:
	var kit: String = CaveKit.kit_of(mesh)
	if look.is_empty() or path.is_empty():
		return null
	var own: bool = WallKits.own_colour(kit)
	var colours: Array = SideFinish.look_colour(look)
	var tint: Color = WallKits.tint_of(kit) if own else colours[0] as Color
	var step: Color = Color.WHITE if WallKits.even(kit) else Palette.WALL_SHADES[clampi(shade, 0, Palette.WALL_SHADES.size() - 1)]
	return SideFinish.face_material(mesh, path, WallKits.stone_of(kit), tint * step * SideFinish.tone_of(look), 1.0 if own else float(colours[1]))

static func cut_press(box: AABB, span: Vector2) -> float:
	return minf(1.0, (span.y - span.x) / maxf(box.size.z, 0.001))

static func cut_start(box: AABB, width: float) -> float:
	return -ceili(width / box.size.x) * box.size.x * 0.5

static func cut_of(source: Mesh, key: String, make: Callable) -> Mesh:
	if ModelMeshes.is_stand_in(source):
		return ModelMeshes.derived(source, make)
	return ModelMeshes.keep(_made, "%s:%s" % [key, source.resource_path if not source.resource_path.is_empty() else str(source.get_instance_id())], make)

static func board_of(row_in: Dictionary, f: String, catalogue: MapCatalogue = null) -> Vector3:
	var open: Dictionary = opening_of(row_in, f, catalogue)
	return Vector3(float(open["width"]), float(open["height"]), thickness_of(row_in, f))

static func gate_leaf(kind: String, leaf: Dictionary, board: Vector3) -> Mesh:
	var gate: Mesh = leaf_model(leaf_piece(kind == "palisade_gate", str(leaf.get("named", ""))), board.x, board.y)
	return gate if gate != null else gate_mesh(board.x, board.y)

static func prepare(catalogue: MapCatalogue) -> Array[Callable]:
	var out: Array[Callable] = [func() -> void: woven_source(), func() -> void: web_material()]
	out.append_array(WayRubbleLook.warm_pieces())
	for row_in: Variant in WayRecords.sides(catalogue).values():
		if not row_in is Dictionary or not makes_meshes(row_in as Dictionary):
			continue
		var row_dict: Dictionary = placed(catalogue, row_in as Dictionary)
		var faces_of: Dictionary = row_dict.get("faces", {}) if row_dict.get("faces") is Dictionary else {}
		for f: String in faces_of:
			if draws_face(row_dict, f) and refusal(row_dict, f).is_empty():
				out.append(prepare_face.bind(row_dict, f))
	return out

static func makes_meshes(row_in: Dictionary) -> bool:
	for face: Variant in TypedRead.dict(row_in, "faces").values():
		if TypedRead.dict_of(face).get("cover") is Dictionary:
			return true
	var leaf := TypedRead.dict(row_in, "leaf")
	if leaf.has("hung") or makes_leaf(leaf):
		return true
	return TypedRead.dict(leaf, "per_face").values().any(func(seat: Variant) -> bool: return makes_leaf(TypedRead.dict_of(seat)))

static func makes_leaf(leaf: Dictionary) -> bool:
	return TypedRead.text(leaf, "kind") in PREPARED_LEAVES

static func prepare_face(row_in: Dictionary, f: String) -> void:
	var face_row: Dictionary = row_in["faces"][f]
	var cover: Variant = face_row.get("cover")
	if cover is Dictionary and str((cover as Dictionary).get("of", "")) == "kit" and WallKits.available(str((cover as Dictionary).get("family", ""))):
		var window: Dictionary = face_row.get("window", {})
		cover_cut(row_in, f, cover, Vector3(float(window.get("width", 1.4)), float(window.get("height", 2.4)), float(window["depth"])))
	var behind: Dictionary = TypedRead.dict(course_cover_of(row_in, f), "behind")
	if not behind.is_empty():
		ring_cut(behind)
	var ring: Dictionary = ring_cover_of(row_in, f)
	if not ring.is_empty():
		ring_cut(ring)
		var bay: Dictionary = TypedRead.dict(ring, "bay")
		if not bay.is_empty() and WallKits.available(TypedRead.text(bay, "family")):
			cover_cut(row_in, f, bay, bay_size(bay))
	var leaf: Dictionary = seated_leaf(row_in, f)
	var kind: String = str(leaf.get("kind", ""))
	if WayRecords.hangs_own_gate(row_in, f):
		own_gate_mesh(TypedRead.dict(leaf, "hung"))
		return
	if not str(leaf.get("file", "")).is_empty():
		return
	var board: Vector3 = board_of(row_in, f)
	if kind in GATE_LEAVES:
		gate_leaf(kind, leaf, board)
	elif kind in SHEET_LEAVES:
		hanging_sheet(board.x, board.y, "folded")

static func cover_span(row_in: Dictionary, f: String, half: float) -> Vector2:
	var back: float = 0.0
	for seat: String in seats(row_in):
		if seat != f and hangs_leaf(row_in, seat) and not covered(row_in, seat):
			back = minf(back, -leaf_end(row_in, seat) - COVER_CLEAR)
	return Vector2(minf(-half, back - COVER_THIN), back)

static func leaf_end(row_in: Dictionary, seat: String) -> float:
	var window := TypedRead.dict(TypedRead.dict(TypedRead.dict(row_in, "faces"), seat), "window")
	if window.has("near") and TypedRead.text(seated_leaf(row_in, seat), "kind") in WayLooks.HUNG_BY_THE_JAMB:
		return maxf(0.0, thickness_of(row_in, seat) - TypedRead.num(window, "near"))
	return 0.0

const WINDOW_PLANES: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, -1), Vector2i(1, 1)]

const COVER_CLEAR: float = 0.01

const COVER_THIN: float = 0.04

const PRESSED_BACK: float = 0.05

const SEEN_THROUGH: Array[String] = ["fence"]

const COVER_TOLERANCE: float = 0.05

const REACH_STEP: float = 0.1

const CUT_LEAST: float = 0.001

const ON_THE_CUT: float = 0.0001

const LAYER_SLACK: float = 0.01

static func cut_to_window(wall: Mesh, window: Vector2, span: Vector2, low: float = 0.0, layers: int = 1, closed: bool = false, stretch: float = 1.0) -> ArrayMesh:
	var box: AABB = wall.get_aabb()
	if box.size.x <= 0.01 or box.size.y <= 0.01:
		return null
	var across: int = ceili(window.x / box.size.x)
	var up: int = ceili((window.y / stretch + low - CUT_LEAST) / box.size.y)
	var limits: Array[float] = [-window.x * 0.5, window.x * 0.5, 0.0, window.y]
	var press: float = cut_press(box, span)
	var lay := Basis.from_scale(Vector3(1.0, stretch, press))
	var turn := Basis.from_scale(Vector3(1.0, 1.0 / stretch, 1.0 / press))
	var step: float = (span.y - span.x - box.size.z * press) / maxf(layers - 1.0, 1.0) if layers > 1 else 0.0
	var beyond: float = across * box.size.x * 0.5 - window.x * 0.5
	var past: Array[float] = [beyond, beyond, low, (up * box.size.y - low) * stretch - window.y]
	var result := ArrayMesh.new()
	for surface: int in range(wall.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(wall, surface)
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var slots: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2] if arrays[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
		var coloured: bool = colours.size() == points.size()
		var slotted: bool = slots.size() == points.size()
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var laid: int = 0
		for i: int in across:
			for tile: int in up * layers:
				var layer: int = floori(tile / float(up))
				var near: float = span.x + step * layer
				var shift := Vector3(cut_start(box, window.x) + (i + 0.5) * box.size.x - box.get_center().x,
						(tile - layer * up) * box.size.y - box.position.y - low, near / press - box.position.z)
				for t: int in range(0, order.size() - 2, 3):
					var polygon: Array = []
					for k: int in 3:
						var at: int = order[t + k]
						polygon.append([lay * (points[at] + shift), (turn * (normals[at] if at < normals.size() else Vector3.BACK)).normalized(),
								uvs[at] if at < uvs.size() else Vector2.ZERO,
								colours[at] if coloured else Color.WHITE, slots[at] if slotted else Vector2.ZERO])
					for plane: Vector2i in WINDOW_PLANES:
						polygon = clipped(polygon, plane.x, plane.y, limits[plane.x * 2 + (1 if plane.y > 0 else 0)])
						if polygon.size() < 3:
							break
					for k: int in range(1, polygon.size() - 1):
						for corner: Array in [polygon[0], polygon[k], polygon[k + 1]]:
							cut_vertex(tool, corner, corner[1], coloured, slotted)
							laid += 1
					if closed and polygon.size() >= 3:
						close_cut(tool, polygon, limits, past, near + box.size.z * press * 0.5, coloured, slotted)
		if laid == 0:
			continue
		if not uvs.is_empty():
			tool.generate_tangents()
		GpuReadback.made(tool, result)
		result.surface_set_material(result.get_surface_count() - 1, wall.surface_get_material(surface))
	return result if result.get_surface_count() > 0 else null

static func close_cut(tool: SurfaceTool, polygon: Array, limits: Array[float], past: Array[float], middle: float, coloured: bool, slotted: bool) -> void:
	for plane: Vector2i in WINDOW_PLANES:
		var at: int = plane.x * 2 + (1 if plane.y > 0 else 0)
		if past[at] <= CUT_LEAST:
			continue
		var normal := Vector3.ZERO
		normal[plane.x] = plane.y
		for i: int in polygon.size():
			var here: Array = polygon[i]
			var next: Array = polygon[(i + 1) % polygon.size()]
			var from: Vector3 = here[0]
			var to: Vector3 = next[0]
			if absf(from[plane.x] - limits[at]) > ON_THE_CUT or absf(to[plane.x] - limits[at]) > ON_THE_CUT:
				continue
			var corners: Array = [here, next, [Vector3(to.x, to.y, middle), normal, next[2], next[3], next[4]], [Vector3(from.x, from.y, middle), normal, here[2], here[3], here[4]]]
			if (to - from).cross(Vector3(0.0, 0.0, middle - from.z)).dot(normal) > 0.0:
				corners.reverse()
			for k: int in [0, 1, 2, 0, 2, 3]:
				cut_vertex(tool, corners[k], normal, coloured, slotted)

static func cut_vertex(tool: SurfaceTool, corner: Array, normal: Vector3, coloured: bool, slotted: bool) -> void:
	var at: Vector3 = corner[0]
	var uv: Vector2 = corner[2]
	tool.set_normal(normal)
	tool.set_uv(uv)
	if coloured:
		var tone: Color = corner[3]
		tool.set_color(tone)
	if slotted:
		var slot: Vector2 = corner[4]
		tool.set_uv2(slot)
	tool.add_vertex(at)

static func clipped(polygon: Array, axis: int, side: int, limit: float) -> Array:
	var out: Array = []
	for i: int in polygon.size():
		var here: Array = polygon[i]
		var next: Array = polygon[(i + 1) % polygon.size()]
		var a: float = side * ((here[0] as Vector3)[axis] - limit)
		var b: float = side * ((next[0] as Vector3)[axis] - limit)
		if a <= 0.0:
			out.append(here)
		if (a < 0.0 and b > 0.0) or (a > 0.0 and b < 0.0):
			var t: float = a / (a - b)
			out.append([(here[0] as Vector3).lerp(next[0], t), (here[1] as Vector3).lerp(next[1], t).normalized(), (here[2] as Vector2).lerp(next[2], t),
				(here[3] as Color).lerp(next[3], t), (here[4] as Vector2).lerp(next[4], t)])
	return out

static func ring_cut(cover: Dictionary) -> Array:
	var path: String = TypedRead.text(cover, "path")
	var scale_to: float = TypedRead.num(cover, "scale")
	var mesh: Mesh = CaveKit.loaded(CaveKit.DRAWN_KEY + path.trim_prefix("res://assets/").trim_suffix(".glb"), path)
	if mesh == null or scale_to <= 0.0:
		return []
	var size := Vector2(TypedRead.num(cover, "width") / TypedRead.num(cover, "stretch", 1.0), TypedRead.num(cover, "height")) / scale_to
	var span: Vector2 = ring_span(cover)
	var deep: Vector2 = (Vector2(-span.y, -span.x) if TypedRead.flag(cover, "turned") else span) / scale_to
	var layers: int = maxi(1, ceili((deep.y - deep.x) / maxf(mesh.get_aabb().size.z, 0.001) - LAYER_SLACK))
	var key: String = "ring:%.4f:%.4f:%.4f:%.4f" % [size.x, size.y, deep.x, deep.y]
	var cut: Mesh = cut_of(mesh, key, cut_to_window.bind(mesh, size, deep, 0.0, layers, true))
	return [] if cut == null else [mesh, cut, scale_to]

static func ring_span(cover: Dictionary) -> Vector2:
	var ends: Array = TypedRead.arr(cover, "span")
	return Vector2(TypedRead.num_of(ends[0]), TypedRead.num_of(ends[1])) if ends.size() == 2 else Vector2.ZERO

static func ring_material(mesh: Mesh, shade: int, turns: bool = false) -> Material:
	var scanned := HouseScans.piece_material(mesh, turns)
	if scanned != null:
		return scanned
	var source := mesh.surface_get_material(0) as StandardMaterial3D
	for surface: int in range(mesh.get_surface_count()):
		var candidate := mesh.surface_get_material(surface) as StandardMaterial3D
		if candidate != null and candidate.resource_name in Palette.ROCK_MATERIALS:
			source = candidate
			break
	return WallSurfaces.dressed(Palette.shade(source, Palette.WALL_SHADES[clampi(shade, 0, Palette.WALL_SHADES.size() - 1)], 1.0))

func ring_cover(node: Node3D, cover: Dictionary) -> void:
	var made_of: Array = ring_cut(cover)
	if made_of.is_empty():
		return
	var source: Mesh = made_of[0]
	var cut: Mesh = made_of[1]
	var scale_to: float = made_of[2]
	var foot: float = TypedRead.num(cover, "foot")
	var piece := MeshInstance3D.new()
	piece.name = "CoverPiece"
	piece.mesh = cut
	piece.material_override = ring_material(source, TypedRead.int_of(cover, "shade"))
	piece.set_meta("opaque_material", piece.material_override)
	var facing: Basis = Basis(Vector3.UP, PI if TypedRead.flag(cover, "turned") else 0.0).scaled(Vector3(scale_to * TypedRead.num(cover, "stretch", 1.0), scale_to, scale_to))
	var lean := Basis(Vector3(1.0, TypedRead.num(cover, "rise", 0.0) / TypedRead.num(cover, "width"), 0.0), Vector3.UP, Vector3.BACK)
	piece.transform = Transform3D(lean * facing, Vector3(0.0, foot, 0.0))
	node.add_child(piece)
	var span: Vector2 = ring_span(cover)
	var high: float = TypedRead.num(cover, "height")
	node.add_child(collider(Vector3(TypedRead.num(cover, "width"), high, span.y - span.x), Vector3(0.0, foot + high * 0.5, (span.x + span.y) * 0.5)))

func course_cover(node: Node3D, cover: Dictionary, size: Vector3, view: MapRoomView) -> void:
	var stones: Array = cover.get("stones", []) if cover.get("stones") is Array else []
	if view == null or not view.course_stones.is_valid() or stones.is_empty():
		return
	var laid: Node3D = view.course_stones.call(stones)
	if laid == null:
		return
	laid.name = "CoverStones"
	var box: AABB = laid.get_meta(&"box")
	var span: Vector2 = cover_span(row, face, box.size.z * 0.5)
	var press: float = (span.y - span.x) / maxf(box.size.z, 0.001)
	laid.transform = Transform3D(Basis.from_scale(Vector3(1.0, 1.0, press)), Vector3(0.0, 0.0, (span.x + span.y) * 0.5 - box.get_center().z * press))
	node.add_child(laid)
	node.add_child(collider(Vector3(size.x, box.end.y, span.y - span.x), Vector3(0.0, box.end.y * 0.5, (span.x + span.y) * 0.5)))

static func seat_near(leaf: Dictionary, window: Dictionary, mouth: Dictionary, planned: bool) -> void:
	if not mouth.is_empty():
		leaf["near"] = 0.0
	elif window.has("near") and not planned:
		leaf["near"] = window["near"]

func leaf_node(found: bool = false) -> Node3D:
	var seat := hinge_of(row) if standing_in else face
	var size: Vector3 = window_size(seat)
	var leaf: Dictionary = seated_leaf(row, seat)
	var kind: String = leaf_kind()
	if wears_timber_leaf() and TypedRead.text(TypedRead.dict(leaf, "model"), "kit").is_empty():
		leaf.erase("model")
	var window := TypedRead.dict(TypedRead.dict(TypedRead.dict(row, "faces"), seat), "window")
	seat_near(leaf, window, mouth_of(_catalogue, TypedRead.dict(TypedRead.dict(row, "faces"), seat)),
			window.has("near") and in_planned_wall(_catalogue, face_rooms(row)))
	if kind == "iron_gate" and not secret_way():
		var model := HouseKitCrown.gate_model(str(row.get("key", "")))
		if not model.is_empty():
			leaf["model"] = model
	var node := Node3D.new()
	node.name = LEAF_NODE
	node.set_meta(LEAF_KIND, kind)
	node.set_meta(LEAF_FOUND, found)
	add_child(node)
	if WayRecords.hangs_own_gate(row, face):
		hang_own_gate(node, TypedRead.dict(leaf, "hung"))
		return node
	var hung_from: WayLookSide = null
	if standing_in:
		node.transform = hinge_frame()
		var hinge := TypedRead.dict(TypedRead.dict(row, "faces"), seat)
		if room_view() != null and hung_over != null and Grid.SIDES.has(TypedRead.text(hinge, "dir")):
			hung_from = WayLookSide.across(hung_over, _catalogue, TypedRead.text(hinge, "room"), TypedRead.text(hinge, "dir"),
					TypedRead.text(hinge, "wall") != NOTHING)
			node.set_meta(WayLookSide.META, hung_from)
	if standing_in and WayRecords.hangs_own_gate(row, seat):
		hang_own_gate(node, TypedRead.dict(leaf, "hung"), seat)
		return node
	var slab_seat := SeatedSlab.seat_of(leaf)
	if not slab_seat.is_empty():
		hang_seated_slab(node, slab_seat, seat)
		return node
	var cut := CutLeaf.cut_of(row, seat)
	if not cut.is_empty():
		hang_cut_leaf(node, cut, seat)
		return node
	var great := TypedRead.dict(HouseKitCrown.gate_model(str(row.get("key", ""))), "leaves")
	if not great.is_empty():
		great_leaves(node, great)
		return node
	var pivot: String = str(leaf.get("pivot", "left"))
	var side_pivot: String = pivot if seat == "a" else ("right" if pivot == "left" else "left")
	node.set_meta("pivot", side_pivot)
	node.set_meta("hinge", hinge_of(row) if not hinge_of(row).is_empty() else face)
	var board: Vector3 = board_of(row, seat, _catalogue)
	var knob := CaveMouth.knob_of(self, own_face())
	if knob != null:
		var mouth := CaveMouth.knob_leaf_size(knob)
		board = Vector3(mouth.x, mouth.y, board.z)
		node.global_transform = CaveMouth.knob_leaf_place(knob)
	var lift := TypedRead.dict(leaf, "model").has("lift_frame")
	if lift:
		var wall := RoomBuild.side(room_view(), Grid.SIDES.find(direction()))
		for span: Dictionary in TypedRead.arr(wall, "stretches"):
			if span["kind"] == "gap":
				board.x = float(span["to"]) - float(span["from"])
				board.y = TypedRead.num(span, "top", board.y)
				break
	var middle := Vector3(0.0, board.y * 0.5, TypedRead.num(TypedRead.dict(leaf, "model"), "at") if lift else size.z * 0.5)
	var file: String = str(leaf.get("file", ""))
	var mesh: Mesh = CaveKit.loaded("way_leaf/" + file, "res://assets/%s.glb" % file) if not file.is_empty() else null
	var view: MapRoomView = room_view()
	if mesh == null and view != null and WayLooks.build(view, node, Grid.SIDES.find(direction()), leaf, kind, leaf_material(),
			Vector2(board.x, board.y), hung_from.family if hung_from != null else wall_family(view), secret_way() and not wears_timber_leaf(), _catalogue, found):
		if knob == null:
			open_flat(node, seat)
	elif mesh != null:
		var box: AABB = mesh.get_aabb()
		var piece := MeshInstance3D.new()
		piece.name = "LeafPiece"
		piece.mesh = mesh
		var stretch := Vector3(board.x / maxf(box.size.x, 0.01), board.y / maxf(box.size.y, 0.01), 1.0)
		piece.transform = Transform3D(Basis.from_scale(stretch), middle) * Transform3D(Basis(), -box.get_center())
		node.add_child(piece)
	elif kind in GATE_LEAVES:
		var piece := MeshInstance3D.new()
		piece.name = "LeafPiece"
		piece.mesh = gate_leaf(kind, leaf, board)
		piece.material_override = Palette.shade(piece.mesh.surface_get_material(0) as StandardMaterial3D, Color.WHITE, 1.0) \
				if piece.mesh.has_meta(LEAF_MODEL) else Palette.shade(null, RoomDoors.GATE_TIMBER, 1.0, 0.0, Palette.DETAIL_NONE)
		piece.position = Vector3(board.x * 0.5, 0.0, size.z * 0.5)
		node.add_child(piece)
	elif kind in ["iron_gate", "portcullis"] and WayLid.bars_mesh() != null:
		var mesh_bars: Mesh = WayLid.bars_mesh()
		var box_bars: AABB = mesh_bars.get_aabb()
		var piece := MeshInstance3D.new()
		piece.name = "LeafPiece"
		piece.mesh = mesh_bars
		piece.transform = Transform3D(Basis.from_scale(Vector3(board.x / maxf(box_bars.size.x, 0.01), board.y / maxf(box_bars.size.y, 0.01), 1.0)),
				middle) * Transform3D(Basis(), -box_bars.get_center())
		node.add_child(piece)
	elif kind in SHEET_LEAVES:
		var sheet := MeshInstance3D.new()
		sheet.name = "LeafPiece"
		sheet.mesh = hanging_sheet(board.x, board.y, "folded")
		sheet.position = middle
		node.add_child(sheet)
	if node.get_child_count() == 0:
		return node
	var right: bool = kind in GATE_LEAVES or side_pivot == "right"
	var hinge := Vector3(board.x * 0.5 if right else -board.x * 0.5, 0.0, middle.z - board.z * 0.5)
	for piece: Node in node.get_children():
		if not kind in SOFT_LEAVES and piece is MeshInstance3D and piece.name == "LeafPiece" and Door.of(piece) == null:
			var mesh_piece := piece as MeshInstance3D
			WayLid.hang_leaf(view, mesh_piece, Transform3D.IDENTITY, Vector3.DOWN if right else Vector3.UP, hinge, Vector3.ONE,
				Transform3D(Basis(), -hinge) * mesh_piece.transform, WayLid.DOOR_SWING)
	if TypedRead.flag(leaf, "fixed"):
		for hung: MeshInstance3D in hung_leaves(node):
			Door.of(hung).fixed = true
	if not kind in SOFT_LEAVES:
		node.add_child(collider(board, middle))
	if knob != null:
		CaveMouth.knob_seat_leaves(node, knob, Vector2(board.x, board.y), view)
	return node

func hang_seated_slab(node: Node3D, slab_seat: Dictionary, seat: String) -> void:
	var faces_of := TypedRead.dict(row, "faces")
	var stands := TypedRead.text(slab_seat, "face")
	var stones: Dictionary[bool, Material] = {}
	for f: String in faces_of:
		var stone: Material = RockMass.shell_face(_catalogue, TypedRead.text(TypedRead.dict(faces_of, f), "room"))
		stones[f == stands] = stone if stone != null else Palette.shade(null, SLAB_STONE, 1.0, 0.0, Palette.DETAIL_NONE)
	node.set_meta("hinge", stands)
	SeatedSlab.hang(room_view(), node, slab_seat, room_zero(), seat != stands, stones.get(true), stones.get(false, stones.get(true)))

func hang_cut_leaf(node: Node3D, cut: Dictionary, seat: String) -> void:
	var stands := hinge_of(row)
	var hinged := TypedRead.dict(TypedRead.dict(row, "faces"), stands)
	var stone: Material = RockMass.shell_face(_catalogue, TypedRead.text(hinged, "room"))
	node.set_meta("hinge", stands)
	CutLeaf.hang(room_view(), node, cut, TypedRead.num(TypedRead.dict(hinged, "window"), "near"), room_zero(), seat != stands,
		stone if stone != null else Palette.shade(null, SLAB_STONE, 1.0, 0.0, Palette.DETAIL_NONE))

func room_zero() -> float:
	return -hinge_floor() if standing_in else -position.y / maxf(transform.basis.y.length(), 0.001)

func hinge_floor() -> float:
	var hinge := TypedRead.dict(TypedRead.dict(row, "faces"), hinge_of(row))
	var room := TypedRead.text(hinge, "room")
	var tall: float = MapLayout.room_scale(_catalogue.layout, room)
	return unbuilt_floor(_catalogue, room, window_transform(hinge, tall).origin) / tall

func open_flat(node: Node3D, seat: String) -> void:
	var here := TypedRead.dict(TypedRead.dict(row, "faces"), seat)
	if not folds_back(row, seat, str(node.get_meta(LEAF_KIND))) or not mouth_of(_catalogue, here).is_empty():
		return
	var window := window_transform(here)
	for leaf: MeshInstance3D in hung_leaves(node):
		if not Door.of(leaf).fixed:
			Door.of(leaf).open_angle = flat_angle(window, leaf)

static func folds_back(row_in: Dictionary, seat: String, kind: String) -> bool:
	var sides := TypedRead.dict(row_in, "faces")
	return TypedRead.text(TypedRead.dict(sides, seat), "wall") == "kit" and kind in WayLooks.HUNG_BY_THE_JAMB and not backed(sides, seat)

static func flat_angle(window: Transform3D, leaf: MeshInstance3D) -> float:
	var door: Door = Door.of(leaf)
	var shut: AABB = WayLid.leaf_bounds(leaf, door.shut_transform())
	var long: float = maxf(absf(shut.position.x - door.hinge.x), absf(shut.end.x - door.hinge.x))
	var along: float = absf((window * (door.frame * door.hinge)).dot(window.basis.x))
	var free: float = OverlaySchema.ROOM_HALF - along - absf(door.hinge.z)
	return acos(-clampf(free / maxf(long, 0.001), 0.0, 1.0))

static func backed(sides: Dictionary, seat: String) -> bool:
	var frame := TypedRead.text(TypedRead.dict(sides, seat), "frame")
	return sides.keys().any(func(other: String) -> bool: return other != seat and TypedRead.text(TypedRead.dict(sides, other), "frame") == frame)

func hang_own_gate(node: Node3D, hung: Dictionary, of_face: String = face) -> void:
	var mesh: Mesh = own_gate_mesh(hung)
	var stand: Dictionary = TypedRead.dict(TypedRead.dict(hung, "stands"), of_face)
	if mesh == null or stand.is_empty():
		return
	var turned: float = PI if TypedRead.flag(stand, "turned") else 0.0
	var frame := Transform3D(Basis(Vector3.UP, turned), Vector3(0.0, TypedRead.num(stand, "foot"), TypedRead.num(stand, "out")))
	var offset := Transform3D(Basis.IDENTITY, triple(hung, "offset"))
	var material: Material = ring_material(mesh, TypedRead.int_of(hung, "shade"), true)
	var size: Vector3 = triple(hung, "size")
	var middle := Vector3(0.0, size.y * 0.5, 0.0)
	for said: Variant in TypedRead.arr(hung, "leaves"):
		var leaf: Dictionary = TypedRead.dict_of(said)
		var hinge: Vector3 = triple(leaf, "hinge")
		var piece := MeshInstance3D.new()
		piece.name = "LeafPiece"
		piece.mesh = mesh
		piece.material_override = material
		piece.set_meta("opaque_material", material)
		node.add_child(piece, true)
		WayLid.hang_leaf(room_view(), piece, frame, triple(leaf, "axis"), hinge, triple(leaf, "stretch"), offset, WayLid.DOOR_SWING)
		Door.of(piece).fixed = true
		middle.z = hinge.z
	node.add_child(collider(size, frame * middle))

static func own_gate_mesh(hung: Dictionary) -> Mesh:
	var path: String = TypedRead.text(hung, "path")
	return CaveKit.loaded(CaveKit.DRAWN_KEY + path.trim_prefix("res://assets/").trim_suffix(".glb"), path)

static func triple(from: Dictionary, key: String) -> Vector3:
	var said: Array = TypedRead.arr(from, key)
	return Vector3(TypedRead.num_of(said[0]), TypedRead.num_of(said[1]), TypedRead.num_of(said[2])) if said.size() == 3 else Vector3.ZERO

const CLOTH_COLOURS: Array[Color] = [Color(0.28, 0.15, 0.12), Color(0.34, 0.27, 0.15), Color(0.19, 0.24, 0.17), Color(0.17, 0.20, 0.26)]

const WEB_COLOUR := Color(0.62, 0.62, 0.60)
const WEB_ALPHA := 0.85

const HIDE_COLOUR := Color(0.30, 0.22, 0.15)

static var _made: Dictionary[String, Mesh] = {}

static func hanging_sheet(width: float, height: float, make: String) -> Mesh:
	var flat: bool = make in ["web", "woven"]
	var key: String = "%.2f:%.2f:%s" % [width, height, flat]
	if _made.has(key):
		return _made[key]
	var depth: float = 0.035 if flat else 0.12
	var folds: int = maxi(2, roundi(width / (1.1 if flat else 0.42)))
	var steps: int = folds * 4
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: int in range(2):
		tool.set_smooth_group(face)
		for i: int in range(steps):
			var corners: Array[Vector3] = []
			for step: int in [i, i + 1]:
				var x: float = -width * 0.5 + width * float(step) / float(steps)
				var z: float = depth * 0.5 * sin(TAU * float(folds * step) / float(steps))
				corners.append(Vector3(x, -height * 0.5, z))
				corners.append(Vector3(x, height * 0.5, z))
			var order: Array[int] = [0, 1, 3, 0, 3, 2]
			if face == 1:
				order.assign([0, 3, 1, 0, 2, 3])
			for index: int in order:
				var corner: Vector3 = corners[index]
				tool.set_uv(Vector2(corner.x / width + 0.5, 0.5 - corner.y / height))
				tool.add_vertex(corner)
	tool.generate_normals()
	var mesh: ArrayMesh = GpuReadback.made(tool)
	_made[key] = mesh
	return mesh

static func hanging_dress(make: String, key: String) -> Material:
	if make == "web":
		return web_material()
	var colour: Color = HIDE_COLOUR if make == "hide" else CLOTH_COLOURS[absi(key.hash()) % CLOTH_COLOURS.size()]
	var woven: bool = make == "woven"
	return Palette.shade(woven_source() if woven else null, colour, 1.0, 0.0, Palette.DETAIL_NONE)

static var _woven: StandardMaterial3D
static var _web: StandardMaterial3D

static func web_material() -> StandardMaterial3D:
	if _web == null:
		_web = StandardMaterial3D.new()
		_web.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_web.cull_mode = BaseMaterial3D.CULL_DISABLED
		_web.roughness = 1.0
		_web.set_meta(&"strands", WayLooks.web_strands())
		dress_web()
	return _web

static func dress_web() -> void:
	var web: StandardMaterial3D = web_material()
	web.albedo_color = SpiderComfort.MIST_COLOUR if SpiderComfort.ladybirds else Color(WEB_COLOUR, WEB_ALPHA)
	web.albedo_texture = null if SpiderComfort.ladybirds else web.get_meta(&"strands") as Texture2D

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

static func collider(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Collider"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)
	return body

const LEAF_PIECES: Dictionary = {"field": "m1121_gate_field", "wattle": "m1121_gate_wattle", "palisade": "m1121_gate_palisade"}
const WATTLE_WORDS: Array[String] = ["wattle", "hurdle"]

static func leaf_piece(palisade: bool, name: String) -> String:
	if palisade:
		return LEAF_PIECES["palisade"]
	var words: String = name.to_lower()
	for word: String in WATTLE_WORDS:
		if words.contains(word):
			return LEAF_PIECES["wattle"]
	return LEAF_PIECES["field"]

const LEAF_MODEL: StringName = &"leaf_model"

static func leaf_model(piece: String, width: float, height: float) -> Mesh:
	var key: String = "leaf:%s:%.3f:%.3f" % [piece, width, height]
	if _made.has(key):
		return _made[key]
	var whole: Mesh = NatureMeshes.mesh(piece) if NatureKit.has(piece) else null
	if whole == null:
		return null
	var box: AABB = whole.get_aabb()
	var turn: bool = box.size.z > box.size.x
	var long: float = maxf(box.size.z if turn else box.size.x, 0.001)
	var fit := Vector3(width / long, height / maxf(box.size.y, 0.001), width / long)
	var centre: Vector3 = box.get_center()
	var made := ArrayMesh.new()
	for surface: int in range(whole.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(whole, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		for i: int in range(vertices.size()):
			var v := Vector3(vertices[i].x - centre.x, vertices[i].y - box.position.y, vertices[i].z - centre.z)
			if turn:
				v = Vector3(v.z, v.y, -v.x)
			vertices[i] = Vector3(v.x * fit.x - width * 0.5, v.y * fit.y, v.z * fit.z)
		for i: int in range(normals.size()):
			var n: Vector3 = Vector3(normals[i].z, normals[i].y, -normals[i].x) if turn else normals[i]
			normals[i] = (n / fit).normalized()
		arrays[Mesh.ARRAY_VERTEX] = vertices
		if not normals.is_empty():
			arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TANGENT] = null
		GpuReadback.add_surface(made, whole.surface_get_primitive_type(surface), arrays)
		made.surface_set_material(surface, whole.surface_get_material(surface))
	made.set_meta(LEAF_MODEL, piece)
	if not ModelMeshes.is_stand_in(whole):
		_made[key] = made
	return made

static func gate_mesh(width: float, height: float) -> Mesh:
	var key: String = "gate:%.3f:%.3f" % [width, height]
	if _made.has(key):
		return _made[key]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bar := BoxMesh.new()
	var parts: Array[Transform3D] = []
	var stile: float = 0.12
	for x: float in [-stile * 0.5, -width + stile * 0.5]:
		parts.append(Transform3D(Basis.from_scale(Vector3(stile, height, 0.1)), Vector3(x, height * 0.5, 0.0)))
	for y: float in [0.18, height * 0.55, height - 0.07]:
		parts.append(Transform3D(Basis.from_scale(Vector3(width, 0.11, 0.07)), Vector3(-width * 0.5, y, 0.0)))
	var rise: float = height - 0.25
	var span: float = width - stile
	var long: float = sqrt(rise * rise + span * span)
	parts.append(Transform3D(Basis(Vector3.BACK, -atan2(rise, span)) * Basis.from_scale(Vector3(long, 0.1, 0.06)),
		Vector3(-width * 0.5, 0.18 + rise * 0.5 - 0.06, 0.0)))
	for part: Transform3D in parts:
		GpuReadback.append(tool, bar, 0, part)
	tool.generate_normals()
	_made[key] = GpuReadback.made(tool)
	return _made[key]
