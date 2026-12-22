extends RefCounted

const CREATURES: String = "res://assets/creatures"
const PER_KIND: int = 2

var tree: SceneTree
var only: String = ""
var every: bool = OS.get_cmdline_user_args().has("--all")
var poses: Array[Transform3D] = []
var posed: bool = false

func _init(of_tree: SceneTree) -> void:
	tree = of_tree
	OS.low_processor_usage_mode_sleep_usec = 0
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--model="):
			only = argument.trim_prefix("--model=")

func over_bodies(measure: Callable, later_contact: bool = false) -> void:
	var holder := Node3D.new()
	tree.root.add_child(holder)
	for path: String in bodies():
		var rig := RetargetedBody.new()
		holder.add_child(rig)
		if rig.build(path, later_contact):
			var updated: Callable = on_updated.bind(rig.target_skeleton)
			rig.target_skeleton.skeleton_updated.connect(updated)
			await measure.call(rig, path.get_file().get_basename())
			rig.target_skeleton.skeleton_updated.disconnect(updated)
		rig.queue_free()
		await tree.process_frame
	holder.queue_free()

func bodies() -> PackedStringArray:
	var paths: PackedStringArray = [only] if not only.is_empty() else CreatureCatalogue.find_models(CREATURES)
	paths.sort()
	var chosen: PackedStringArray = []
	var of_kind: Dictionary[String, int] = {}
	for path: String in paths:
		var scene := load(path) as PackedScene
		if scene == null:
			continue
		var probe: Node = scene.instantiate()
		if RetargetedBody.wants_library(probe):
			var kind: String = kind_of(probe)
			of_kind[kind] = int(of_kind.get(kind, 0)) + 1
			if every or of_kind[kind] <= PER_KIND:
				chosen.append(path)
		probe.free()
	return chosen

static func kind_of(body: Node) -> String:
	var skeleton: Skeleton3D = RetargetedBody.first_skeleton(body)
	for rig: Array in RetargetedBody.TARGET_RIGS:
		if skeleton.find_bone(str(rig[0])) >= 0:
			return "%s of %d bones" % [rig[0], skeleton.get_bone_count()]
	return ""

func posed_at(rig: RetargetedBody, clip: String, at: float) -> void:
	rig.pose(clip, at)
	for frame: int in range(2):
		posed = false
		while not posed:
			await tree.process_frame

func on_updated(skeleton: Skeleton3D) -> void:
	poses.clear()
	for bone: int in range(skeleton.get_bone_count()):
		poses.append(skeleton.get_bone_global_pose(bone))
	posed = true
