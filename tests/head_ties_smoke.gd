# tier: map
extends "res://tests/test_support.gd"

const CAST: PackedStringArray = ["Spell_Simple_Enter", "Spell_Simple_Idle", "Spell_Simple_Shoot", "Spell_Simple_Exit"]
const SHARE_SLACK: float = 0.01
const DRIFT_SLACK: float = 0.002
const STEPS: int = 8

var failed: bool = false
var poses: Array[Transform3D] = []
var posed: bool = false

func run() -> void:
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--model="):
			only = arg.substr(8)
	var paths: PackedStringArray = [only] if not only.is_empty() else CreatureCatalogue.find_models("res://assets/creatures")
	var holder := Node3D.new()
	root.add_child(holder)
	var tied_bodies: int = 0
	var most_drift: float = 0.0
	var most_where: String = ""
	for path: String in paths:
		var scene := load(path) as PackedScene
		if scene == null:
			continue
		var probe: Node = scene.instantiate()
		var wanted: bool = RetargetedBody.wants_library(probe)
		probe.free()
		if not wanted:
			continue
		var rig := RetargetedBody.new()
		holder.add_child(rig)
		if not rig.build(path):
			rig.queue_free()
			continue
		var skeleton: Skeleton3D = rig.target_skeleton
		var name: String = path.get_file().get_basename()
		var head: int = skeleton.find_bone("Head")
		var faces: Array[Dictionary] = []
		for node: Node in skeleton.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh.skin == null or not mesh.mesh is ArrayMesh:
				continue
			var ties: HeadTies = HeadTies.of(mesh)
			check(ties != null, "%s: its skinned mesh %s went through the head's ties" % [name, mesh.name])
			if ties == null or ties.head < 0:
				continue
			var face: Dictionary = shares(mesh, skeleton, ties)
			check(int(face["under"]) == 0, "%s: no vertex of the face or the beard is held less by the head than its reach (%d of %d, worst %s)"
				% [name, int(face["under"]), int(face["tried"]), str(face["worst"])])
			faces.append(face)
		if head < 0 or faces.is_empty():
			rig.queue_free()
			await process_frame
			continue
		tied_bodies += 1
		skeleton.skeleton_updated.connect(on_updated.bind(skeleton))
		var size: float = body_height(skeleton)
		for clip: String in CAST:
			if not rig.has_clip(clip):
				continue
			var length: float = rig.player.get_animation(clip).length
			for step: int in range(STEPS + 1):
				await posed_at(rig, clip, length * float(step) / float(STEPS))
				for face: Dictionary in faces:
					var drift: float = face_drift(face, head) / size
					if drift > most_drift:
						most_drift = drift
						most_where = "%s in %s" % [name, clip]
					if drift > DRIFT_SLACK:
						check(false, "%s: in %s the face moves with the head (it strays %.4f of the body's height)" % [name, clip, drift])
						break
		skeleton.skeleton_updated.disconnect(on_updated)
		rig.queue_free()
		await process_frame
	check(tied_bodies > 5 or not only.is_empty(), "bodies with a head were tied (%d)" % tied_bodies)
	holder.queue_free()
	print("head_ties: %d bodies; the face strays from the head at most %.5f of the body's height (%s)" % [tied_bodies, most_drift, most_where])
	if not failed:
		print("head ties smoke OK: the face and the beard move with the head")
	end_test(1 if failed else 0)

static func shares(mesh: MeshInstance3D, skeleton: Skeleton3D, ties: HeadTies) -> Dictionary:
	var bones: PackedInt32Array = HeadTies.bind_bones(skeleton, mesh.skin)
	var head_binds := PackedInt32Array()
	for bind: int in range(bones.size()):
		if bones[bind] in ties.heads:
			head_binds.append(bind)
	var under: int = 0
	var tried: int = 0
	var worst: String = ""
	var held := PackedVector3Array()
	var held_binds: Array[PackedInt32Array] = []
	var held_weights: Array[PackedFloat32Array] = []
	var source: ArrayMesh = mesh.mesh
	for surface: int in range(source.get_surface_count()):
		var arrays: Array = source.surface_get_arrays(surface)
		if arrays[Mesh.ARRAY_BONES] == null:
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var binds: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per: int = binds.size() / maxi(vertices.size(), 1)
		for index: int in range(vertices.size()):
			var reach: float = ties.reach(vertices[index])
			if reach <= 0.0:
				continue
			tried += 1
			var share: float = HeadTies.share_of(binds, weights, index * per, per, head_binds)
			if share < reach - SHARE_SLACK:
				under += 1
				worst = "%.2f held where %.2f reached" % [share, reach]
			if reach >= 1.0:
				held.append(vertices[index])
				held_binds.append(binds.slice(index * per, index * per + per))
				held_weights.append(weights.slice(index * per, index * per + per))
	return {"under": under, "tried": tried, "worst": worst, "mesh": mesh, "bones": bones, "held": held,
		"binds": held_binds, "weights": held_weights}

func face_drift(face: Dictionary, head: int) -> float:
	var mesh: MeshInstance3D = face["mesh"]
	var bones: PackedInt32Array = face["bones"]
	var held: PackedVector3Array = face["held"]
	var held_binds: Array[PackedInt32Array] = face["binds"]
	var held_weights: Array[PackedFloat32Array] = face["weights"]
	var head_bind: int = bones.find(head)
	var rigid: Transform3D = poses[head] * mesh.skin.get_bind_pose(head_bind)
	var most: float = 0.0
	for index: int in range(held.size()):
		var at := Vector3.ZERO
		for slot: int in range(held_binds[index].size()):
			var weight: float = held_weights[index][slot]
			if weight <= 0.0:
				continue
			var bind: int = held_binds[index][slot]
			at += (poses[bones[bind]] * mesh.skin.get_bind_pose(bind) * held[index]) * weight
		most = maxf(most, at.distance_to(rigid * held[index]))
	return most

static func body_height(skeleton: Skeleton3D) -> float:
	var head: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone("Head")).origin
	var hips: int = skeleton.find_bone("Hips")
	var low: Vector3 = skeleton.get_bone_global_rest(hips).origin if hips >= 0 else Vector3.ZERO
	return maxf(absf(head.y - low.y) * 2.0, 0.001)

func posed_at(rig: RetargetedBody, clip: String, at: float) -> void:
	rig.pose(clip, at)
	for frame: int in range(2):
		posed = false
		while not posed:
			await process_frame

func on_updated(skeleton: Skeleton3D) -> void:
	poses.clear()
	for bone: int in range(skeleton.get_bone_count()):
		poses.append(skeleton.get_bone_global_pose(bone))
	posed = true
