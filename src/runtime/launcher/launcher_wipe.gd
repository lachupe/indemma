class_name LauncherWipe
extends RefCounted


const USER_PACKS: String = "packs"

var install_root: String = ""
var user_folder: String = ""
var old_folder: String = ""
var with_game: bool = false


static func for_release(install: String, game_too: bool) -> LauncherWipe:
	return LauncherWipe.new(install, OS.get_user_data_dir(), game_too)


func _init(install: String, user: String, game_too: bool = false) -> void:
	install_root = install.simplify_path()
	user_folder = user.simplify_path()
	var old: String = UserDataMigration.old_folder(user_folder)
	old_folder = old.simplify_path() if not old.is_empty() else ""
	with_game = game_too


func refusal() -> String:
	for folder: String in [install_root, user_folder]:
		if not _safe_root(folder):
			return "refused: %s is not a folder a wipe may touch" % folder
	var running: String = LauncherInstaller.new(install_root).game_running()
	if not running.is_empty():
		return "the game is running from this folder: close it first"
	return ""


func targets() -> PackedStringArray:
	var out := PackedStringArray()
	for name: String in _entries(user_folder):
		if name != USER_PACKS or with_game:
			out.append(user_folder.path_join(name))
	if not old_folder.is_empty() and _safe_root(old_folder) and _there(old_folder):
		out.append(old_folder)
	var settings: String = install_root.path_join(LauncherRun.SETTINGS)
	if _there(settings):
		out.append(settings)
	if with_game:
		out.append_array(_game_targets())
	return out


func kept() -> PackedStringArray:
	var out := PackedStringArray()
	if not with_game:
		out.append("the downloaded game in %s" % install_root)
		if _there(user_folder.path_join(USER_PACKS)):
			out.append(user_folder.path_join(USER_PACKS))
	out.append("the launcher's program and launcher.cfg in %s" % install_root)
	return out


func wipe() -> PackedStringArray:
	var failed := PackedStringArray()
	var why: String = refusal()
	if not why.is_empty():
		failed.append(why)
		return failed
	for path: String in targets():
		_remove(path, failed)
	return failed


func _game_targets() -> PackedStringArray:
	var out := PackedStringArray()
	var installed: ReleaseManifest = ReleaseManifest.read(install_root)
	if installed != null:
		for entry: ReleaseManifest.Entry in installed.entries:
			if LauncherPlan.is_running_program(entry.name):
				continue
			for part: ReleaseManifest.Part in entry.parts:
				var path: String = install_root.path_join(part.file).simplify_path()
				if not part.file.is_empty() and _inside(path) and _there(path) and path not in out:
					out.append(path)
		out.append(install_root.path_join(ReleaseManifest.PATH))
	var previous: String = install_root.path_join(LauncherInstaller.PREVIOUS)
	if _there(previous):
		out.append(previous)
	var work: String = install_root.path_join(LauncherInstaller.WORK)
	for name: String in _entries(work):
		if name != LauncherInstaller.LOCK:
			out.append(work.path_join(name))
	return out


func _remove(path: String, failed: PackedStringArray) -> void:
	if not _inside(path):
		failed.append("%s: outside the install and the user folders, not touched" % path)
		return
	var parent: DirAccess = DirAccess.open(path.get_base_dir())
	if parent == null:
		failed.append("%s: its folder cannot be opened" % path)
		return
	if not parent.is_link(path) and DirAccess.dir_exists_absolute(path):
		for name: String in _entries(path):
			_remove(path.path_join(name), failed)
	var err: Error = DirAccess.remove_absolute(path)
	if err != OK and _there(path):
		failed.append("%s: %s" % [path, error_string(err)])


static func _entries(folder: String) -> PackedStringArray:
	var names := PackedStringArray()
	var dir: DirAccess = DirAccess.open(folder)
	if dir == null:
		return names
	dir.include_hidden = true
	names.append_array(dir.get_directories())
	names.append_array(dir.get_files())
	return names


func _inside(path: String) -> bool:
	var simple: String = path.simplify_path()
	for root: String in [install_root, user_folder, old_folder]:
		if not root.is_empty() and simple.begins_with(root.trim_suffix("/") + "/"):
			return true
	return simple == old_folder and not old_folder.is_empty()


static func _safe_root(folder: String) -> bool:
	if folder.is_empty() or not folder.is_absolute_path():
		return false
	var parts: PackedStringArray = folder.trim_suffix("/").replace("\\", "/").split("/", false)
	return parts.size() >= 2


static func _there(path: String) -> bool:
	return FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path) or _dangling_link(path)


static func _dangling_link(path: String) -> bool:
	var parent: DirAccess = DirAccess.open(path.get_base_dir())
	return parent != null and parent.is_link(path)
