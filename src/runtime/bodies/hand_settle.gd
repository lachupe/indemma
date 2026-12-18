extends Node

const BodyProps = preload("res://src/runtime/bodies/body_props.gd")

var view: Node3D
var skeleton: Skeleton3D
var prop: Node3D
var bone: int = -1
var unit: float = 1.0
var kind: String = ""
var upright: Callable
var seen: int = 0

func _enter_tree() -> void:
	skeleton.skeleton_updated.connect(settle)

func _exit_tree() -> void:
	if skeleton.skeleton_updated.is_connected(settle):
		skeleton.skeleton_updated.disconnect(settle)

func settle() -> void:
	seen += 1
	if seen < BodyProps.SETTLE_UPDATES or (upright.is_valid() and not TypedRead.flag_of(upright.call())):
		return
	var bone_view: Transform3D = BodyProps.view_transform(skeleton, view) * skeleton.get_bone_global_pose(bone)
	prop.transform = bone_view.affine_inverse() * BodyProps.hand_goal(skeleton, bone, bone_view, view, unit, kind)
	prop.visible = true
	skeleton.skeleton_updated.disconnect(settle)
	queue_free()
