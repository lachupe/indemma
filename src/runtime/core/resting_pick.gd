class_name RestingPick
extends RefCounted

const REPICK_MSEC: int = 100

var _kept: bool = false
var _msec: int = 0
var _point := Vector2.ZERO
var _rect := Rect2()
var _camera: int = 0
var _view := Transform3D.IDENTITY
var _lens := Projection.IDENTITY
var _room: Variant = null

func stands(point: Vector2, viewport: Viewport, room: Variant) -> bool:
	var camera: Camera3D = viewport.get_camera_3d()
	var camera_id: int = 0
	var view := Transform3D.IDENTITY
	var lens := Projection.IDENTITY
	if camera != null:
		camera_id = camera.get_instance_id()
		view = camera.get_camera_transform()
		lens = camera.get_camera_projection()
	var rect: Rect2 = viewport.get_visible_rect()
	var now: int = Time.get_ticks_msec()
	if _kept and now - _msec < REPICK_MSEC and point == _point and rect == _rect and camera_id == _camera \
			and view.is_equal_approx(_view) and lens == _lens and room == _room:
		return true
	_kept = false
	_msec = now
	_point = point
	_rect = rect
	_camera = camera_id
	_view = view
	_lens = lens
	_room = room
	return false

func keep() -> void:
	_kept = true

func drop() -> void:
	_kept = false
