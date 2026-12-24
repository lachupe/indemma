class_name CameraPointer
extends RefCounted

var camera_button: Callable
var held: Dictionary[MouseButton, MouseButton] = {}

static func is_wheel(button: MouseButton) -> bool:
	return button in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]

func prune(mask: int, kept: MouseButton) -> void:
	for physical: MouseButton in held.keys():
		if held[physical] != kept and mask & (1 << (physical - 1)) == 0:
			held.erase(physical)

func clear() -> void:
	held.clear()

func mapped(event: InputEvent, preview: bool = false) -> InputEvent:
	if not camera_button.is_valid():
		return event
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		var physical: MouseButton = button.button_index
		var role: MouseButton
		if not button.pressed and held.has(physical):
			role = held[physical]
			if not preview:
				held.erase(physical)
		else:
			role = camera_button.call(button)
			if not preview and button.pressed and not is_wheel(physical):
				held[physical] = role
		if role == physical:
			return button
		var mapped_button := button.duplicate() as InputEventMouseButton
		mapped_button.button_index = role
		return mapped_button
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var mask: int = 0
		for physical: MouseButton in held:
			var role: MouseButton = held[physical]
			if role != MOUSE_BUTTON_NONE and motion.button_mask & (1 << (physical - 1)):
				mask |= 1 << (role - 1)
		if mask != motion.button_mask:
			var mapped_motion := motion.duplicate() as InputEventMouseMotion
			mapped_motion.button_mask = mask as MouseButtonMask
			return mapped_motion
	return event
