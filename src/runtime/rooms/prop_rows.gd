class_name PropRows
extends RefCounted

const MODEL_KEY: StringName = &"model_key"
const TINT: StringName = &"model_tint"

static func empty() -> Dictionary:
	return {"room": [], "model": [], "position": [], "rotation": [], "scale": [], "colour": [], "flags": []}

static func of(view: Node3D, room_index: int, models: Dictionary[String, int], into: Dictionary) -> int:
	var group: Node3D = view.get_node_or_null("Props") as Node3D
	if group == null:
		return 0
	var count: int = 0
	for child: Node in group.get_children():
		var holder := child as Node3D
		if holder == null:
			continue
		for each: Node in holder.find_children("*", "MeshInstance3D", true, false):
			var piece := each as MeshInstance3D
			if piece.mesh == null or not piece.has_meta(MODEL_KEY):
				continue
			var key: String = str(piece.get_meta(MODEL_KEY))
			if not models.has(key):
				models[key] = models.size()
			var pose: Transform3D = NatureKit.relative_transform(piece, view)
			var size: Vector3 = pose.basis.get_scale()
			var turn: Quaternion = pose.basis.orthonormalized().get_rotation_quaternion()
			var tint: Color = piece.get_meta(TINT, Color.WHITE)
			(into["room"] as Array).append(room_index)
			(into["model"] as Array).append(models[key])
			(into["position"] as Array).append([pose.origin.x, pose.origin.y, pose.origin.z])
			(into["rotation"] as Array).append([turn.x, turn.y, turn.z, turn.w])
			(into["scale"] as Array).append([size.x, size.y, size.z])
			(into["colour"] as Array).append([tint.r, tint.g, tint.b])
			(into["flags"] as Array).append(TileStore.BEHAVES if behaves(piece, holder) else 0)
			count += 1
	return count

static func behaves(piece: MeshInstance3D, holder: Node3D) -> bool:
	if piece.get_child_count() > 0:
		return true
	var walk: Node = piece.get_parent()
	while walk != null and walk != holder:
		if walk.get_script() != null:
			return true
		walk = walk.get_parent()
	return false
