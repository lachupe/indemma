class_name KeysDialog
extends RefCounted

static func source_words(origin: String) -> String:
	return RuleRows.source_words(origin)

static func summary(command: String, search: String = "") -> String:
	return RuleRows.summary(command, search)

static func lines_of(command: String) -> PackedStringArray:
	return CommandCodeBox.lines_of(command)

static func joined(text: String) -> String:
	return CommandCodeBox.joined(text)

static func is_modifier_key(key: InputEventKey) -> bool:
	return KeyCaptureControl.is_modifier_key(key)

static func is_capture_left(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	if click != null:
		return click.pressed and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
	var key := event as InputEventKey
	return key != null and key.pressed and key.keycode == KEY_ESCAPE

static func key_input(key: InputEventKey) -> String:
	return KeyCaptureControl.key_input(key)

static func key_label(key: InputEventKey) -> String:
	return KeyCaptureControl.key_label(key)
