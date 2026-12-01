class_name UserDataMigration
extends RefCounted

# The player's user folder across the rename to Indemma (ADR 0192, FEAT.441; tools/rename_repos.py --names). Its
# name follows the project's: a release and its launcher keep user:// in <data>/indemma (custom_user_dir_name, in
# the release's override.cfg and project.godot), which was <data>/mume3d; a checkout keeps it in Godot's
# app_userdata/<application/config/name>, which was "MUME · Room Playground" before the name became Indemma. Godot
# makes the new folder at the start and finds nothing in it, so at the game's start, once:
#   - every entry of the old folder the new one does not have yet (the settings, the profiles and rules, the play
#     databases, the caches) is moved over, a rename on the same disk; what the engine already made in the new
#     folder (its logs, a shader cache) stays and the old one's is left behind;
#   - the renderer file's settings section under its old name ([mume3d]) is renamed to the game's section, and its
#     values are set for this run, since the engine read the file before it was there.
# The old folder keeps a note (NOTE) saying where everything went. Before the rename the names are the same and
# nothing happens. A leaf with no state. rename_repos: keep-file

## A user folder's name now -> its name before the rename.
const OLD_FOLDERS: Dictionary[String, String] = {"indemma": "mume3d", "Indemma": "MUME · Room Playground"}
## The settings section's old name (renderer.cfg, override.cfg).
const OLD_SECTION: String = "mume3d"
## The note left in the old folder after a move.
const NOTE: String = "MOVED-TO-INDEMMA.txt"

## The folder `user_dir` had before the rename, beside it, or "" where its name never changed.
static func old_folder(user_dir: String) -> String:
	var name: String = user_dir.trim_suffix("/").get_file()
	if not OLD_FOLDERS.has(name):
		return ""
	return user_dir.trim_suffix("/").get_base_dir().path_join(OLD_FOLDERS[name])

## Moves each entry of `old_dir` that `new_dir` lacks into `new_dir`; the names moved. Nothing where `old_dir` is
## empty, missing or `new_dir` itself.
static func move_over(old_dir: String, new_dir: String) -> PackedStringArray:
	var moved := PackedStringArray()
	if old_dir.is_empty() or old_dir == new_dir or not DirAccess.dir_exists_absolute(old_dir):
		return moved
	var from: DirAccess = DirAccess.open(old_dir)
	if from == null:
		return moved
	from.include_hidden = true
	DirAccess.make_dir_recursive_absolute(new_dir)
	var names: PackedStringArray = from.get_files()
	names.append_array(from.get_directories())
	for name: String in names:
		var to: String = new_dir.path_join(name)
		if name == NOTE or FileAccess.file_exists(to) or DirAccess.dir_exists_absolute(to):
			continue
		if DirAccess.rename_absolute(old_dir.path_join(name), to) == OK:
			moved.append(name)
	if not moved.is_empty():
		AtomicFile.write_text(old_dir.path_join(NOTE), "The project is now named Indemma: its files moved to %s (%s).\n" % [
			new_dir, ", ".join(moved)])
	return moved

## The settings file at `path`: its [`old_section`] keys that [`new_section`] lacks put there and the old section
## dropped. Whether the file changed.
static func rename_section(path: String, old_section: String, new_section: String) -> bool:
	if old_section == new_section or not FileAccess.file_exists(path):
		return false
	var file := ConfigFile.new()
	if file.load(path) != OK or not file.has_section(old_section):
		return false
	for key: String in file.get_section_keys(old_section):
		if not file.has_section_key(new_section, key):
			file.set_value(new_section, key, file.get_value(old_section, key))
	file.erase_section(old_section)
	return file.save(path) == OK

## The running settings "<section>/<key>" from the file's [`section`] where this run has none yet (the engine read
## the file at the start, before it was moved or renamed). How many were set.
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

## At the game's start: the old user folder moved over and the renderer file's section renamed (`section` is the
## game's own, GraphicsSettings.SECTION). The line to log, or "" where nothing was to do.
static func at_start(section: String, settings_file: String = "user://renderer.cfg",
		user_dir: String = OS.get_user_data_dir()) -> String:
	var moved: PackedStringArray = move_over(old_folder(user_dir), user_dir)
	var path: String = ProjectSettings.globalize_path(settings_file) if settings_file.begins_with("user://") else settings_file
	var renamed: bool = rename_section(path, OLD_SECTION, section)
	var loaded: int = load_section(path, section) if (renamed or settings_file.get_file() in moved) else 0
	if moved.is_empty() and not renamed:
		return ""
	return "UserDataMigration: moved %d entries from %s (%s)%s%s" % [moved.size(), old_folder(user_dir), ", ".join(moved),
		"; [%s] renamed to [%s]" % [OLD_SECTION, section] if renamed else "",
		"; %d settings set for this run" % loaded if loaded > 0 else ""]
