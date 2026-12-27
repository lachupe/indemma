class_name WaySeat
extends RefCounted

const SEAT: String = "seat"
const SEATED: String = "seated"
const MODELS: StringName = &"way_models"
const REACH: float = 0.5 * Grid.SIZE
const MODEL_NORMALS: Dictionary = {"front": Vector3.BACK, "back": Vector3.FORWARD, "right": Vector3.RIGHT, "left": Vector3.LEFT}

static func waits(row: Dictionary, f: String) -> bool:
	var face := TypedRead.dict(TypedRead.dict(row, "faces"), f)
	return face.has(SEAT) and not TypedRead.flag(face, "falls")

static func moved(way: Node3D) -> void:
	if way.is_inside_tree():
		way.get_tree().call_group_flags(SceneTree.GROUP_CALL_DEFERRED | SceneTree.GROUP_CALL_UNIQUE, WayObject.GROUP, &"settle")

static func nearest(way: Node3D, space: String) -> PortalIcon:
	var found: PortalIcon = null
	for node: Node in way.get_tree().get_nodes_in_group(MODELS):
		var icon := node as PortalIcon
		if icon == null or str(icon.space) != space:
			continue
		if found == null or icon.global_position.distance_squared_to(way.global_position) < found.global_position.distance_squared_to(way.global_position):
			found = icon
	return found

static func turned_to(icon: PortalIcon, toward: Vector3) -> Dictionary:
	var frame: Transform3D = icon.global_transform * icon.model_seat * Transform3D(Basis(Vector3.UP, PI))
	var best: String = ""
	var score: float = -INF
	for face: String in MODEL_NORMALS:
		var fit: float = (frame.basis * (MODEL_NORMALS[face] as Vector3)).normalized().dot(toward)
		if fit > score:
			best = face
			score = fit
	return {"face": best, "frame": frame}

static func surface(way: Node3D, row: Dictionary) -> Dictionary:
	var icon := nearest(way, WayObject.model_space(row))
	if icon == null or icon.model_path.is_empty():
		return {}
	var out: Vector3 = (way.get_parent() as Node3D).global_basis * way.basis.z if way.get_parent() is Node3D else way.basis.z
	var turned: Dictionary = turned_to(icon, -out.normalized())
	var key: String = icon.model_path.trim_prefix("res://assets/").get_basename()
	var design := TypedRead.dict(OverlaySchema.plain_designs(), key)
	var face: String = turned["face"]
	if not TypedRead.arr(TypedRead.dict(TypedRead.dict(design, "faces"), face), "leaves").is_empty():
		return {"own": true}
	var stands := TypedRead.dict(design, "stands")
	if not stands.has(face):
		return {}
	var point: Vector3 = (turned["frame"] as Transform3D) * ((MODEL_NORMALS[face] as Vector3).abs() * TypedRead.num(stands, face))
	var behind: float = (point - way.global_position).dot(out.normalized())
	return {"behind": behind, "local": behind / out.length()} if absf(behind) <= REACH else {}

static func seated(row: Dictionary, f: String, on_model: bool) -> Dictionary:
	var local := row.duplicate(true)
	var face: Dictionary = local["faces"][f]
	var leaf: Dictionary = local["leaf"]
	var per_face: Dictionary = leaf.get("per_face", {}) if leaf.get("per_face") is Dictionary else {}
	if on_model:
		face["wall"] = "model:" + WayObject.model_space(row)
		(face["window"] as Dictionary).erase("near")
		face["window"]["depth"] = WayObject.LEAF_DEPTH
		per_face[f] = {}
		local["frame"] = {"kind": "none"}
	else:
		var said := (per_face.get(f, {}) as Dictionary).duplicate()
		said.merge(face[SEAT] as Dictionary, true)
		per_face[f] = said
	leaf["per_face"] = per_face
	face[SEATED] = true
	return local
