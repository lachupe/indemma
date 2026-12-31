class_name QuitWindow
extends RefCounted

const LIBRARY: String = "res://native/mumecore_godot.gdextension"
const NATIVE_CLASS: StringName = &"WindowHide"
const SYSTEMS: PackedStringArray = ["X11", "Windows", "macOS"]
const FULLSCREEN: Array[DisplayServer.WindowMode] = [
	DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


static func open_native() -> Variant:
	var missing: String = NativeLoader.load_library(LIBRARY, NATIVE_CLASS)
	if not missing.is_empty():
		return missing
	return ClassDB.instantiate(NATIVE_CLASS)


static func hide(opener: Callable = QuitWindow.open_native, system: String = DisplayServer.get_name()) -> String:
	if not system in SYSTEMS:
		return "%s has no way to take a window off the screen" % system
	if system == "macOS" and DisplayServer.window_get_mode() in FULLSCREEN:
		return "a fullscreen window has a space of its own on macOS"
	var opened: Variant = opener.call()
	if not opened is RefCounted:
		return str(opened)
	var native: RefCounted = opened
	var gone: bool = native.call(&"hide", DisplayServer.window_get_native_handle(DisplayServer.DISPLAY_HANDLE),
		DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE))
	return "" if gone else "the system did not take the window off the screen"
