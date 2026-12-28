class_name WaySeat
extends RefCounted

const SEAT: String = "seat"
const LINE: String = "line"
const FRONT: String = "front"
const SEATED: String = "seated"
const MODELS: StringName = &"way_models"

static func hangs(face: Dictionary) -> bool:
	return TypedRead.text(face, SEAT) == LINE or TypedRead.flag(face, SEATED)

static func waits(row: Dictionary, f: String) -> bool:
	var face := TypedRead.dict(TypedRead.dict(row, "faces"), f)
	return TypedRead.text(face, SEAT) == FRONT and not TypedRead.flag(face, SEATED) and not TypedRead.flag(face, "falls")

static func moved(icon: Node3D) -> void:
	if icon.is_inside_tree():
		icon.get_tree().call_group_flags(SceneTree.GROUP_CALL_DEFERRED | SceneTree.GROUP_CALL_UNIQUE, WayObject.GROUP, &"settle")

static func nearest(way: Node3D, space: String) -> PortalIcon:
	var found: PortalIcon = null
	for node: Node in way.get_tree().get_nodes_in_group(MODELS):
		var icon := node as PortalIcon
		if icon == null or str(icon.space) != space:
			continue
		if found == null or icon.global_position.distance_squared_to(way.global_position) < found.global_position.distance_squared_to(way.global_position):
			found = icon
	return found

static func model_key(icon: PortalIcon) -> String:
	return icon.model_path.trim_prefix("res://assets/").get_basename()

static func doorway(key: String) -> Dictionary:
	var design := TypedRead.dict(OverlaySchema.plain_designs(), key)
	var measured := TypedRead.dict(design, "doorway")
	return measured if not measured.is_empty() else TypedRead.dict(TypedRead.dict(design, WayCover.BARE), "opening")

static func on_front(icon: PortalIcon, row: Dictionary, f: String) -> Dictionary:
	var opening := doorway(model_key(icon))
	if opening.is_empty():
		return {}
	var frame: Transform3D = icon.global_transform * icon.model_seat * Transform3D(Basis(Vector3.UP, PI))
	var inward: Vector3 = -(frame.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
	var at := frame * sill_point(icon, opening)
	var width: float = TypedRead.num(opening, "width") * frame.basis.x.length()
	var height: float = TypedRead.num(opening, "height") * frame.basis.y.length()
	return {"row": seated(row, f, width, height), "at": Transform3D(Basis(Vector3.UP.cross(inward), Vector3.UP, inward), at)}

static func seated(row: Dictionary, f: String, width: float, height: float) -> Dictionary:
	var local := row.duplicate(true)
	var face: Dictionary = local["faces"][f]
	face["wall"] = "model:" + WayObject.model_space(row)
	var window: Dictionary = face["window"]
	window.erase("near")
	window.merge({"width": width, "height": height, "depth": WayObject.LEAF_DEPTH}, true)
	var leaf: Dictionary = local["leaf"]
	var per_face := TypedRead.dict(leaf, "per_face")
	per_face[f] = {"size": [width, height]}
	leaf["per_face"] = per_face
	local["frame"] = {"kind": "none"}
	face[SEATED] = true
	return local

static func sill_point(icon: PortalIcon, opening: Dictionary) -> Vector3:
	var foot: float = icon.model_seat.affine_inverse().origin.y
	return Vector3(TypedRead.num(opening, "x"), foot + TypedRead.num(opening, "sill"), TypedRead.num(opening, "z"))
