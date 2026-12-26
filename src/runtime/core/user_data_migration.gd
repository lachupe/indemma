class_name UserDataMigration
extends RefCounted


const OLD_FOLDERS: Dictionary[String, String] = {"indemma": "mume3d", "Indemma": "MUME · Room Playground"}
const OLD_SECTION: String = "mume3d"
const NOTE: String = "MOVED-TO-INDEMMA.txt"

static func old_folder(user_dir: String) -> String:
	var name: String = user_dir.trim_suffix("/").get_file()
	if not OLD_FOLDERS.has(name):
		return ""
	return user_dir.trim_suffix("/").get_base_dir().path_join(OLD_FOLDERS[name])

static func move_over(old_dir: String, new_dir: String, issues: PackedStringArray = []) -> PackedStringArray:
	var moved := PackedStringArray()
	if old_dir.is_empty() or old_dir == new_dir or not DirAccess.dir_exists_absolute(old_dir):
		return moved
	var from: DirAccess = DirAccess.open(old_dir)
	if from == null:
		issues.append("Could not open %s (%s)" % [old_dir, error_string(DirAccess.get_open_error())])
		return moved
	from.include_hidden = true
	var created: Error = DirAccess.make_dir_recursive_absolute(new_dir)
	if created != OK:
		issues.append("Could not create %s (%s)" % [new_dir, error_string(created)])
		return moved
	var destination := DirAccess.open(new_dir)
	if destination == null:
		issues.append("Could not open %s (%s)" % [new_dir, error_string(DirAccess.get_open_error())])
		return moved
	var names: PackedStringArray = from.get_files()
	names.append_array(from.get_directories())
	for name: String in names:
		var to: String = new_dir.path_join(name)
		if name == NOTE or FileAccess.file_exists(to) or DirAccess.dir_exists_absolute(to) or destination.is_link(to):
			continue
		var source: String = old_dir.path_join(name)
		var result: Error = DirAccess.rename_absolute(source, to)
		if result == OK:
			moved.append(name)
		else:
			issues.append("Could not move %s to %s (%s)" % [source, to, error_string(result)])
	if not moved.is_empty():
		var note: String = old_dir.path_join(NOTE)
		var message: String = "The project is now named Indemma: its files moved to %s (%s).\n" % [new_dir, ", ".join(moved)]
		_write(note, message, issues)
	return moved

static func rename_section(path: String, old_section: String, new_section: String, issues: PackedStringArray = []) -> bool:
	if old_section == new_section or not FileAccess.file_exists(path):
		return false
	var file := ConfigFile.new()
	var read: Error = file.load(path)
	if read != OK:
		issues.append("Could not read %s (%s)" % [path, error_string(read)])
		return false
	if not file.has_section(old_section):
		return false
	for key: String in file.get_section_keys(old_section):
		if not file.has_section_key(new_section, key):
			file.set_value(new_section, key, file.get_value(old_section, key))
	file.erase_section(old_section)
	return _write(path, file.encode_to_text(), issues)

static func _write(path: String, text: String, issues: PackedStringArray) -> bool:
	var result: Error = AtomicFile.write_text(path, text)
	if result != OK:
		issues.append("Could not write %s (%s)" % [path, error_string(result)])
	return result == OK

static func load_section(path: String, section: String) -> int:
	var file := ConfigFile.new()
	if section.is_empty() or file.load(path) != OK or not file.has_section(section):
		return 0
	var count: int = 0
	for key: String in file.get_section_keys(section):
		var setting: String = "%s/%s" % [section, key]
		if not ProjectSettings.has_setting(setting):
			ProjectSettings.set_setting(setting, file.get_value(section, key))
			count += 1
	return count

static func at_start(section: String, settings_file: String = "user://renderer.cfg",
		user_dir: String = OS.get_user_data_dir()) -> String:
	var issues: PackedStringArray = []
	var moved: PackedStringArray = move_over(old_folder(user_dir), user_dir, issues)
	var path: String = ProjectSettings.globalize_path(settings_file) if settings_file.begins_with("user://") else settings_file
	var renamed: bool = rename_section(path, OLD_SECTION, section, issues)
	var loaded: int = load_section(path, section) if (renamed or settings_file.get_file() in moved) else 0
	var summary: PackedStringArray = []
	if not moved.is_empty():
		summary.append("moved %d entries from %s (%s)" % [moved.size(), old_folder(user_dir), ", ".join(moved)])
	if renamed:
		summary.append("[%s] renamed to [%s]" % [OLD_SECTION, section])
	if loaded > 0:
		summary.append("%d settings set for this run" % loaded)
	summary.append_array(issues)
	return "UserDataMigration: " + "; ".join(summary) if not summary.is_empty() else ""
