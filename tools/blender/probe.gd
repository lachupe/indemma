extends SceneTree

# Loads a GLB from an absolute path at runtime and reports what a Indemma body needs.
#   ./run.sh --headless --script /abs/probe.gd -- --file=/abs/model.glb [--names]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var file: String = ""
	var show_names: bool = false
	file = HeadlessWorld.argument("file", file)
	show_names = show_names or HeadlessWorld.flag("names")
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error: Error = document.append_from_file(file, state)
	if error != OK:
		print("PROBE load failed: ", error_string(error))
		quit(1)
		return
	var scene: Node3D = document.generate_scene(state) as Node3D
	root.add_child(scene)
	print("PROBE file ", file.get_file())

	for node: Node in scene.find_children("*", "Skeleton3D", true, false):
		var skeleton := node as Skeleton3D
		print("PROBE skeleton %s bones=%d" % [skeleton.name, skeleton.get_bone_count()])
		if show_names:
			var names := PackedStringArray()
			for bone: int in range(skeleton.get_bone_count()):
				var parent: int = skeleton.get_bone_parent(bone)
				names.append("%s<%s" % [skeleton.get_bone_name(bone), skeleton.get_bone_name(parent) if parent >= 0 else "-"])
			print("PROBE bones ", ", ".join(names))
		# Rest pose of the arms: angle of the upper arm below the horizontal, in world space.
		for bone: int in range(skeleton.get_bone_count()):
			var lower: String = skeleton.get_bone_name(bone).to_lower().replace("_", "").replace(".", "")
			if lower.begins_with("upperarm"):
				var children: PackedInt32Array = skeleton.get_bone_children(bone)
				if children.is_empty():
					continue
				var basis: Basis = skeleton.global_transform.basis
				var from: Vector3 = basis * skeleton.get_bone_global_rest(bone).origin
				var to: Vector3 = basis * skeleton.get_bone_global_rest(children[0]).origin
				var direction: Vector3 = (to - from).normalized()
				print("PROBE arm %s dir=(%.2f, %.2f, %.2f) below-horizontal=%.1f deg" % [
					skeleton.get_bone_name(bone), direction.x, direction.y, direction.z,
					rad_to_deg(-asin(direction.y))])

	var bounds := AABB()
	var first: bool = true
	var vertices: int = 0
	var triangles: int = 0
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		var mesh_vertices: int = 0
		var mesh_triangles: int = 0
		for surface: int in range(instance.mesh.get_surface_count()):
			var arrays: Array = instance.mesh.surface_get_arrays(surface)
			var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			mesh_vertices += positions.size()
			mesh_triangles += (indices.size() if indices.size() > 0 else positions.size()) / 3
		vertices += mesh_vertices
		triangles += mesh_triangles
		var box: AABB = skinned_bounds(instance)
		bounds = box if first else bounds.merge(box)
		first = false
		print("PROBE mesh %s surfaces=%d verts=%d tris=%d skin=%s skeleton=%s" % [
			instance.name, instance.mesh.get_surface_count(), mesh_vertices, mesh_triangles,
			instance.skin != null, instance.skeleton])
	print("PROBE total verts=%d tris=%d size w×h×d = %.3f × %.3f × %.3f (y from %.3f)" % [
		vertices, triangles, bounds.size.x, bounds.size.y, bounds.size.z, bounds.position.y])

	for node: Node in scene.find_children("*", "AnimationPlayer", true, false):
		var player := node as AnimationPlayer
		for clip: StringName in player.get_animation_list():
			var animation: Animation = player.get_animation(clip)
			var resolved: int = 0
			for track: int in range(animation.get_track_count()):
				var path: NodePath = animation.track_get_path(track)
				var target: Node = player.get_node(player.root_node).get_node_or_null(NodePath(str(path.get_concatenated_names())))
				if target is Skeleton3D and path.get_subname_count() > 0:
					if (target as Skeleton3D).find_bone(path.get_subname(0)) >= 0:
						resolved += 1
				elif target != null:
					resolved += 1
			print("PROBE anim %s length=%.2fs tracks=%d resolved=%d" % [
				clip, animation.length, animation.get_track_count(), resolved])
	quit(0)

## Bounds of a mesh as drawn at rest: a skinned mesh's vertices carried by its bones.
func skinned_bounds(instance: MeshInstance3D) -> AABB:
	var skeleton := instance.get_node_or_null(instance.skeleton) as Skeleton3D
	if instance.skin == null or skeleton == null:
		return instance.global_transform * instance.get_aabb()
	var binds: Array[Transform3D] = []
	for bind: int in range(instance.skin.get_bind_count()):
		var bone: int = instance.skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(instance.skin.get_bind_name(bind))
		binds.append(skeleton.global_transform * skeleton.get_bone_global_rest(bone) * instance.skin.get_bind_pose(bind))
	var box := AABB()
	var first: bool = true
	for surface: int in range(instance.mesh.get_surface_count()):
		var arrays: Array = instance.mesh.surface_get_arrays(surface)
		var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per: int = bones.size() / maxi(positions.size(), 1)
		for vertex: int in range(positions.size()):
			var at := Vector3.ZERO
			for k: int in range(per):
				var weight: float = weights[vertex * per + k]
				if weight > 0.0:
					at += weight * (binds[bones[vertex * per + k]] * positions[vertex])
			if first:
				box = AABB(at, Vector3.ZERO)
				first = false
			else:
				box = box.expand(at)
	return box
