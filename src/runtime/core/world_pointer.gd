class_name WorldPointer
extends RefCounted

static func covered(viewport: Viewport) -> bool:
	if viewport.disable_3d or _over_subwindow(viewport):
		return true
	var control: Control = viewport.gui_get_hovered_control()
	while control != null:
		if control.mouse_filter == Control.MOUSE_FILTER_STOP:
			return true
		if control.top_level:
			return false
		control = control.get_parent() as Control
	return false

static func _over_subwindow(viewport: Viewport) -> bool:
	var at: Vector2 = viewport.get_mouse_position()
	for window: Window in viewport.get_embedded_subwindows():
		if window.visible and Rect2(window.position, window.size).has_point(at):
			return true
	return false
