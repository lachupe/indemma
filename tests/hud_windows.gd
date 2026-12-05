extends RefCounted


static func scripts() -> Array[String]:
	var all: Array[String] = []
	collect("res://src/runtime/hud", all)
	var found: Array[String] = []
	for path: String in all:
		if FileAccess.get_file_as_string(path).contains("HudStyle.window_ground(self"):
			found.append(path)
	var grown: bool = true
	while grown:
		grown = false
		for path: String in all:
			if found.has(path):
				continue
			var text: String = FileAccess.get_file_as_string(path)
			for parent: String in found.duplicate():
				if text.contains("extends \"%s\"" % parent):
					found.append(path)
					grown = true
					break
	found.sort()
	return found

static func made() -> Array[Control]:
	var windows: Array[Control] = []
	for path: String in scripts():
		var script := load(path) as GDScript
		var window := script.new() as Control if script != null and script.can_instantiate() else null
		if window != null:
			window.name = path.get_file().get_basename()
			window.visible = false
			windows.append(window)
	return windows

static func collect(folder: String, into: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			into.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		collect(folder.path_join(sub), into)
