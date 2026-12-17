class_name ViewHold
extends RefCounted

var _viewport: Viewport = null
var _camera: Camera3D = null
var _shown: Camera3D = null

func holding() -> bool:
	return _camera != null

func cover(parent: Node) -> bool:
	if holding() or parent == null or not parent.is_inside_tree():
		return false
	_viewport = parent.get_viewport()
	_shown = _viewport.get_camera_3d()
	_camera = Camera3D.new()
	_camera.name = "ViewHold"
	_camera.cull_mask = 0
	_camera.top_level = true
	parent.add_child(_camera)
	_follow()
	RenderingServer.frame_pre_draw.connect(_follow)
	return true

func lift() -> void:
	if not holding():
		return
	if RenderingServer.frame_pre_draw.is_connected(_follow):
		RenderingServer.frame_pre_draw.disconnect(_follow)
	if _shown != null and is_instance_valid(_shown) and _shown.is_inside_tree():
		_shown.make_current()
	if is_instance_valid(_camera):
		_camera.queue_free()
	_camera = null
	_shown = null
	_viewport = null

func _follow() -> void:
	if not is_instance_valid(_camera) or not is_instance_valid(_viewport):
		return
	var now: Camera3D = _viewport.get_camera_3d()
	if now != null and now != _camera:
		_shown = now
	if _shown == null or not is_instance_valid(_shown) or not _shown.is_inside_tree():
		return
	_camera.global_transform = _shown.global_transform
	_camera.projection = _shown.projection
	_camera.fov = _shown.fov
	_camera.size = _shown.size
	_camera.h_offset = _shown.h_offset
	_camera.v_offset = _shown.v_offset
	_camera.keep_aspect = _shown.keep_aspect
	_camera.frustum_offset = _shown.frustum_offset
	_camera.near = _shown.near
	_camera.far = _shown.far
	_camera.environment = _shown.environment
	_camera.attributes = _shown.attributes
	if now != _camera:
		_camera.make_current()
