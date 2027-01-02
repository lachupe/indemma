class_name WindowHook
extends Node3D

var attached: MapWindow

func attach(to: MapWindow) -> void:
	attached = to

func building() -> bool:
	return false

func land_changed(_areas: Array[Rect2]) -> void:
	pass

func forget_meshes() -> void:
	pass

func see_past(_camera: Camera3D, _focus: Vector3, _see_through: bool) -> void:
	pass
