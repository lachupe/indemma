extends RefCounted

# The HUD's window kinds for the window rule tests (tests/window_room_rule.gd (in tests/window_fit_smoke.gd), tests/window_front_rule.gd (in tests/window_region_smoke.gd)): every
# script under src/runtime/hud that takes its ground from HudStyle.window_ground() (as tests/window_fit_smoke.gd finds
# them), and the scripts that extend one of those, made fresh and named after their file.

## The scripts' paths, sorted.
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

## One fresh window of each kind, hidden, named after its file.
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
