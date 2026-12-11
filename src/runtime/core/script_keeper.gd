extends RefCounted

const ROOTS: PackedStringArray = ["res://src", "res://tests", "res://scenes", "res://addons", "res://bake", "res://tools"]
const HELD_SCRIPTS: StringName = &"_indemma_exit_scripts"

static func hold_loaded() -> void:
	var scripts: Dictionary[Script, bool] = {}
	for root: String in ROOTS:
		_hold_under(root, scripts)
	ThemeDB.set_meta(HELD_SCRIPTS, scripts)

static func _hold_under(folder: String, scripts: Dictionary[Script, bool]) -> void:
	var dir := DirAccess.open(folder)
	if dir == null:
		return
	for name: String in dir.get_directories():
		if not name.begins_with("."):
			_hold_under(folder.path_join(name), scripts)
	for name: String in dir.get_files():
		if name.ends_with(".gd"):
			_hold_script(ResourceLoader.get_cached_ref(folder.path_join(name)) as Script, scripts)

static func _hold_script(script: Script, scripts: Dictionary[Script, bool]) -> void:
	if script == null or scripts.has(script):
		return
	scripts[script] = true
	_hold_script(script.get_base_script(), scripts)
	for value: Variant in script.get_script_constant_map().values():
		if value is Script:
			var held: Script = value
			_hold_script(held, scripts)
