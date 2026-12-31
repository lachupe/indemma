class_name WaySeat
extends RefCounted
const LapSpy_way_seat = preload("res://tools/lap_spy.gd")

const SEAT: String = "seat"
const LINE: String = "line"
const FRONT: String = "front"
const SEATED: String = "seated"
const MODELS: StringName = &"way_models"
const UNFRAMED: String = "unframed"
const LEAF_SKINS: String = "res://data/leaf_skins.json"
const SQUARE_LEAF: String = "props/meshy-openings/Door_Leaf_Planks"

static func hangs(face: Dictionary) -> bool:
	LapSpy_way_seat.lap("way_seat:14")
	return TypedRead.text(face, SEAT) == LINE or TypedRead.flag(face, SEATED)

static func waits(row: Dictionary, f: String) -> bool:
	LapSpy_way_seat.lap("way_seat:17")
	var face := TypedRead.dict(TypedRead.dict(row, "faces"), f)
	LapSpy_way_seat.lap("way_seat:18")
	return TypedRead.text(face, SEAT) == FRONT and not TypedRead.flag(face, SEATED) and not TypedRead.flag(face, "falls") and not WayRecords.unseen(face)

static func moved(icon: Node3D) -> void:
	LapSpy_way_seat.lap("way_seat:21")
	if icon.is_inside_tree():
		LapSpy_way_seat.lap("way_seat:22")
		icon.get_tree().call_group_flags(SceneTree.GROUP_CALL_DEFERRED | SceneTree.GROUP_CALL_UNIQUE, WayObject.GROUP, &"settle")

static func nearest(way: Node3D, space: String) -> PortalIcon:
	LapSpy_way_seat.lap("way_seat:25")
	var found: PortalIcon = null
	LapSpy_way_seat.lap("way_seat:26")
	for node: Node in way.get_tree().get_nodes_in_group(MODELS):
		LapSpy_way_seat.lap("way_seat:27")
		var icon := node as PortalIcon
		LapSpy_way_seat.lap("way_seat:28")
		if icon == null or str(icon.space) != space:
			LapSpy_way_seat.lap("way_seat:29")
			continue
		LapSpy_way_seat.lap("way_seat:30")
		if found == null or icon.global_position.distance_squared_to(way.global_position) < found.global_position.distance_squared_to(way.global_position):
			LapSpy_way_seat.lap("way_seat:31")
			found = icon
	LapSpy_way_seat.lap("way_seat:32")
	return found

static func model_key(icon: PortalIcon) -> String:
	LapSpy_way_seat.lap("way_seat:35")
	return icon.model_path.trim_prefix("res://assets/").get_basename()

static func doorway(key: String) -> Dictionary:
	LapSpy_way_seat.lap("way_seat:38")
	var design := TypedRead.dict(OverlaySchema.plain_designs(), key)
	LapSpy_way_seat.lap("way_seat:39")
	var measured := TypedRead.dict(design, "doorway")
	LapSpy_way_seat.lap("way_seat:40")
	return measured if not measured.is_empty() else TypedRead.dict(TypedRead.dict(design, WayCover.BARE), "opening")

static func on_front(icon: PortalIcon, row: Dictionary, f: String) -> Dictionary:
	LapSpy_way_seat.lap("way_seat:43")
	var opening := doorway(model_key(icon))
	LapSpy_way_seat.lap("way_seat:44")
	if opening.is_empty():
		LapSpy_way_seat.lap("way_seat:45")
		return {}
	LapSpy_way_seat.lap("way_seat:46")
	var frame: Transform3D = icon.global_transform * icon.model_seat * Transform3D(Basis(Vector3.UP, PI))
	LapSpy_way_seat.lap("way_seat:47")
	var inward: Vector3 = -(frame.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
	LapSpy_way_seat.lap("way_seat:48")
	var at := frame * sill_point(icon, opening)
	LapSpy_way_seat.lap("way_seat:49")
	var width: float = TypedRead.num(opening, "width") * frame.basis.x.length()
	LapSpy_way_seat.lap("way_seat:50")
	var height: float = TypedRead.num(opening, "height") * frame.basis.y.length()
	LapSpy_way_seat.lap("way_seat:51")
	return {"row": seated(row, f, width, height, TypedRead.text(opening, "shape")), "at": Transform3D(Basis(Vector3.UP.cross(inward), Vector3.UP, inward), at)}

static func leaf_model(row: Dictionary, f: String, shape: String) -> Dictionary:
	LapSpy_way_seat.lap("way_seat:54")
	var leaf := TypedRead.dict(row, "leaf")
	LapSpy_way_seat.lap("way_seat:55")
	var own := TypedRead.dict(TypedRead.dict(TypedRead.dict(leaf, "per_face"), f), "model")
	LapSpy_way_seat.lap("way_seat:56")
	if own.is_empty():
		LapSpy_way_seat.lap("way_seat:57")
		own = TypedRead.dict(leaf, "model")
	LapSpy_way_seat.lap("way_seat:58")
	var shapes := DoorwayOpenings.leaf_shapes()
	LapSpy_way_seat.lap("way_seat:59")
	var file := TypedRead.text(own, "file")
	LapSpy_way_seat.lap("way_seat:60")
	if TypedRead.text(TypedRead.dict(shapes, file.trim_prefix("res://assets/").get_basename()), "shape") == shape:
		LapSpy_way_seat.lap("way_seat:61")
		return own
	LapSpy_way_seat.lap("way_seat:62")
	var key: String = plain_key(shape, TypedRead.text(leaf, "material"))
	LapSpy_way_seat.lap("way_seat:63")
	var measured := TypedRead.dict(shapes, key)
	LapSpy_way_seat.lap("way_seat:64")
	var size: Array = [TypedRead.num(measured, "width"), TypedRead.num(measured, "height"), TypedRead.num(measured, "depth")]
	LapSpy_way_seat.lap("way_seat:65")
	return {"file": "res://assets/%s.glb" % key, "kit": "", "pair": false, "size": size}

static func plain_key(shape: String, material: String) -> String:
	LapSpy_way_seat.lap("way_seat:68")
	if shape != DoorwayOpenings.ARCH:
		LapSpy_way_seat.lap("way_seat:69")
		return SQUARE_LEAF
	LapSpy_way_seat.lap("way_seat:70")
	return WallKits.plain_leaf(material in WayLid.STONY).path.trim_prefix("res://assets/").get_basename()

static func seated(row: Dictionary, f: String, width: float, height: float, shape: String) -> Dictionary:
	LapSpy_way_seat.lap("way_seat:73")
	var local := row.duplicate(true)
	LapSpy_way_seat.lap("way_seat:74")
	var face: Dictionary = local["faces"][f]
	LapSpy_way_seat.lap("way_seat:75")
	face["wall"] = "model:" + WayObject.model_space(row)
	LapSpy_way_seat.lap("way_seat:76")
	var window: Dictionary = face["window"]
	LapSpy_way_seat.lap("way_seat:77")
	window.erase("near")
	LapSpy_way_seat.lap("way_seat:78")
	window.merge({"width": width, "height": height, "depth": WayObject.LEAF_DEPTH}, true)
	LapSpy_way_seat.lap("way_seat:79")
	var leaf: Dictionary = local["leaf"]
	LapSpy_way_seat.lap("way_seat:80")
	var per_face := TypedRead.dict(leaf, "per_face")
	LapSpy_way_seat.lap("way_seat:81")
	var model := leaf_model(row, f, shape).duplicate()
	LapSpy_way_seat.lap("way_seat:82")
	model[UNFRAMED] = true
	LapSpy_way_seat.lap("way_seat:83")
	per_face[f] = {"kind": "kit", "model": model, "size": [width, height]}
	LapSpy_way_seat.lap("way_seat:84")
	leaf["per_face"] = per_face
	LapSpy_way_seat.lap("way_seat:85")
	local["frame"] = {"kind": "none"}
	LapSpy_way_seat.lap("way_seat:86")
	face[SEATED] = true
	LapSpy_way_seat.lap("way_seat:87")
	return local

static func unframed(file: String, whole: Mesh) -> Mesh:
	LapSpy_way_seat.lap("way_seat:90")
	var record := TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(LEAF_SKINS)), "models"),
			file.trim_prefix("res://assets/").get_basename())
	LapSpy_way_seat.lap("way_seat:92")
	if record.is_empty():
		LapSpy_way_seat.lap("way_seat:93")
		return whole
	LapSpy_way_seat.lap("way_seat:94")
	return WayObject.cut_of(whole, "unframed", func() -> Mesh:
		var made := WayCover.skin_mesh(record)
		made.surface_set_material(0, whole.surface_get_material(0))
		return made)

static func sill_point(icon: PortalIcon, opening: Dictionary) -> Vector3:
	LapSpy_way_seat.lap("way_seat:100")
	var foot: float = icon.model_seat.affine_inverse().origin.y
	LapSpy_way_seat.lap("way_seat:101")
	return Vector3(TypedRead.num(opening, "x"), foot + TypedRead.num(opening, "sill"), TypedRead.num(opening, "z"))
