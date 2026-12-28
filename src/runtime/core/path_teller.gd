class_name PathTeller
extends RefCounted

var clipboard: Callable = func(text: String) -> void: DisplayServer.clipboard_set(text)

func tell(what: String, path: String) -> String:
	var full: String = ProjectSettings.globalize_path(path)
	clipboard.call(full)
	return "%s: %s (copied to the clipboard)" % [what, full]
