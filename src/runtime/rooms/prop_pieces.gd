class_name PropPieces
extends Node3D

const NAME: StringName = &"PropPieces"
const MODEL_KEY: StringName = &"model_key"
const TINT: StringName = &"model_tint"
const FOLLOWED: Array[StringName] = [DrawReach.META_REACH, DrawReach.META_REACH_EYES, DrawReach.META_HOLD]
const HIDDEN := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)

var view: Node3D = null
var drawn: Array[MultiMeshInstance3D] = []
var buffers: Array[PackedFloat32Array] = []

static func of(room: Node3D) -> PropPieces:
	return room.get_node_or_null(NodePath(NAME)) as PropPieces

static func lay(room: Node3D, group: Node3D) -> PropPieces:
	var keys: Dictionary[String, int] = {}
	var models: Array[MeshInstance3D] = []
	var poses: Array[Array] = []
	var pieces: Array[Array] = []
	for child: Node in group.get_children():
		var holder := child as PropHolder
		if holder == null or holder.behaves or MapProps.extent_of(holder).size.y * holder.scale.y >= PropHolder.SHELL_TALL:
			continue
		var place: Transform3D = NatureKit.relative_transform(holder, room)
		for each: Node in holder.get_children():
			var piece := each as MeshInstance3D
			if piece == null or not batched(piece):
				continue
			var key: String = setting_key(piece)
			if not keys.has(key):
				keys[key] = models.size()
				models.append(piece)
				poses.append([])
			var batch: int = keys[key]
			pieces.append([holder, piece, batch, poses[batch].size()])
			poses[batch].append(place * piece.transform)
	if pieces.is_empty():
		return null
	var made := PropPieces.new()
	made.name = NAME
	made.view = room
	for batch: int in range(models.size()):
		made.drawn.append(made.batch_of(models[batch], poses[batch]))
	for laid: Array in pieces:
		var holder: PropHolder = laid[0]
		var piece: MeshInstance3D = laid[1]
		holder.drawn_by = made
		holder.add_piece(int(laid[2]), int(laid[3]), piece.transform, piece.mesh, str(piece.get_meta(MODEL_KEY)), piece.get_meta(TINT, Color.WHITE))
		holder.remove_child(piece)
		piece.free()
	room.add_child(made)
	return made

static func batched(piece: MeshInstance3D) -> bool:
	if piece.mesh == null or not piece.visible or piece.get_child_count() > 0 or not piece.has_meta(MODEL_KEY):
		return false
	return material_of(piece) != null or not any_override(piece)

static func any_override(piece: MeshInstance3D) -> bool:
	for surface: int in range(piece.get_surface_override_material_count()):
		if piece.get_surface_override_material(surface) != null:
			return true
	return piece.material_override != null

static func material_of(piece: MeshInstance3D) -> Material:
	if piece.material_override != null:
		return piece.material_override
	var found: Material = null
	for surface: int in range(piece.get_surface_override_material_count()):
		var each: Material = piece.get_surface_override_material(surface)
		if each == null or (found != null and each != found):
			return null
		found = each
	return found

static func setting_key(piece: MeshInstance3D) -> String:
	var material: Material = material_of(piece)
	var follow: Array = []
	for meta: StringName in FOLLOWED:
		follow.append(piece.get_meta(meta) if piece.has_meta(meta) else null)
	return "%d|%d|%d|%d|%d|%s|%s|%s|%s|%s|%s|%d|%s" % [piece.mesh.get_instance_id(), material.get_instance_id() if material != null else 0,
		piece.cast_shadow, piece.layers, piece.visibility_range_fade_mode, piece.lod_bias, piece.visibility_range_begin,
		piece.visibility_range_begin_margin, piece.visibility_range_end, piece.visibility_range_end_margin, piece.extra_cull_margin,
		int(piece.is_in_group(DrawReach.GROUP)), follow]

func batch_of(model: MeshInstance3D, poses: Array) -> MultiMeshInstance3D:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = model.mesh
	instances.instance_count = poses.size()
	var buffer := PackedFloat32Array()
	buffer.resize(poses.size() * 12)
	for index: int in range(poses.size()):
		write(buffer, index, poses[index])
	instances.buffer = buffer
	buffers.append(buffer)
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = instances
	batch.material_override = material_of(model)
	batch.cast_shadow = model.cast_shadow
	batch.layers = model.layers
	batch.lod_bias = model.lod_bias
	batch.extra_cull_margin = model.extra_cull_margin
	batch.visibility_range_begin = model.visibility_range_begin
	batch.visibility_range_begin_margin = model.visibility_range_begin_margin
	batch.visibility_range_end = model.visibility_range_end
	batch.visibility_range_end_margin = model.visibility_range_end_margin
	batch.visibility_range_fade_mode = model.visibility_range_fade_mode
	for meta: StringName in FOLLOWED:
		if model.has_meta(meta):
			batch.set_meta(meta, model.get_meta(meta))
	if model.is_in_group(DrawReach.GROUP):
		batch.add_to_group(DrawReach.GROUP)
	batch.set_meta(MODEL_KEY, model.get_meta(MODEL_KEY))
	add_child(batch)
	return batch

static func write(buffer: PackedFloat32Array, index: int, pose: Transform3D) -> void:
	var at: int = index * 12
	var basis: Basis = pose.basis
	buffer[at] = basis.x.x
	buffer[at + 1] = basis.y.x
	buffer[at + 2] = basis.z.x
	buffer[at + 3] = pose.origin.x
	buffer[at + 4] = basis.x.y
	buffer[at + 5] = basis.y.y
	buffer[at + 6] = basis.z.y
	buffer[at + 7] = pose.origin.y
	buffer[at + 8] = basis.x.z
	buffer[at + 9] = basis.y.z
	buffer[at + 10] = basis.z.z
	buffer[at + 11] = pose.origin.z

func move(holder: PropHolder, present: bool) -> void:
	var shown: bool = present and holder.is_inside_tree() and holder.is_visible_in_tree() and view != null and is_instance_valid(view) \
		and view.is_ancestor_of(holder)
	var place: Transform3D = NatureKit.relative_transform(holder, view) if shown else Transform3D()
	for index: int in range(holder.laid_count()):
		var batch: int = holder.batches[index]
		var pose: Transform3D = place * holder.locals[index] if shown else HIDDEN
		write(buffers[batch], holder.rows[index], pose)
		drawn[batch].multimesh.set_instance_transform(holder.rows[index], pose)

func poses(batch: MultiMeshInstance3D) -> Array:
	var found: Array = []
	var buffer: PackedFloat32Array = buffers[drawn.find(batch)]
	for index: int in range(buffer.size() / 12):
		var pose: Transform3D = BatchPoses.from_rows(buffer, index * 12)
		if pose.basis.determinant() != 0.0:
			found.append(pose)
	return found

func pose_of(holder: PropHolder, index: int) -> Transform3D:
	return BatchPoses.from_rows(buffers[holder.batches[index]], holder.rows[index] * 12)

func rows(room_index: int, models: Dictionary[String, int], into: Dictionary) -> void:
	for holder: PropHolder in holders():
		for index: int in range(holder.laid_count()):
			var key: String = holder.keys[index]
			if not models.has(key):
				models[key] = models.size()
			var pose: Transform3D = NatureKit.relative_transform(holder, view) * holder.locals[index]
			var size: Vector3 = pose.basis.get_scale()
			var turn: Quaternion = pose.basis.orthonormalized().get_rotation_quaternion()
			(into["room"] as Array).append(room_index)
			(into["model"] as Array).append(models[key])
			(into["position"] as Array).append([pose.origin.x, pose.origin.y, pose.origin.z])
			(into["rotation"] as Array).append([turn.x, turn.y, turn.z, turn.w])
			(into["scale"] as Array).append([size.x, size.y, size.z])
			var tint: Color = holder.tints[index]
			(into["colour"] as Array).append([tint.r, tint.g, tint.b])
			(into["flags"] as Array).append(0)

func holders() -> Array[PropHolder]:
	var found: Array[PropHolder] = []
	var seen: Dictionary[int, bool] = {}
	var group: Node = view.get_node_or_null("Props") if view != null else null
	if group == null:
		return found
	for child: Node in group.get_children():
		var holder := child as PropHolder
		if holder != null and holder.drawn_by == self and not seen.has(holder.get_instance_id()):
			seen[holder.get_instance_id()] = true
			found.append(holder)
	return found

static func empty_rows() -> Dictionary:
	return {"room": [], "model": [], "position": [], "rotation": [], "scale": [], "colour": [], "flags": []}
