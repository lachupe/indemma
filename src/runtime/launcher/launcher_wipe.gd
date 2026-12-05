class_name LauncherWipe
extends RefCounted

# A fresh start (FEAT.510; the user, 2026-12-05: "Add an option to the launcher to completely wipe local settings. For
# me for testing, when i will relaunch new versions, to be able to fully re-live the fresh startup."). The one place
# that knows what a first start depends on; the launcher's "Reset to a fresh start…" and `--wipe-settings` call it.
#
# What makes a start a first one, all of it Indemma's own and nothing found by a pattern:
#   the user folder   OS.get_user_data_dir(): a release's game and its launcher share it (custom_user_dir_name
#                     "indemma", in the release's override.cfg and project.godot's .launcher override;
#                     tests/test_launcher_export.py keeps the two the same). Everything in it goes: the settings and
#                     renderer.cfg, the UI theme and palette, the start wizard's state, profiles, characters and rules,
#                     window layouts, keys, the connection and the synced map, the play databases, the logs, the
#                     shader, pipeline and space caches. Kept unless the game goes too: packs/ (the updates PackLoader
#                     loads from user://)
#   the old folder    the user folder's name before the rename (UserDataMigration.old_folder): the game's first start
#                     moves what it holds back in, so it goes whole
#   the launcher's    <install>/launcher-settings.cfg ("Update automatically"), LauncherRun.SETTINGS
#
# With `with_game` ("also delete the downloaded game (re-download everything)") also: the installed release's files
# but the program the launcher runs in (LauncherPlan.is_running_program: the engine's and the launcher's files stay),
# the installed manifest, .previous/ (the Go back point) and .update/ (downloads in progress; not the lock), and the
# user folder's packs/. The next check then downloads the release again and adopts the program files in place.
#
# A link is removed as a link, never followed; every path removed lies under the install or a user folder (checked
# before each removal). A file that cannot be removed (held open) is said, the rest still goes.

## The user folder's packs (PackLoader.USER_ROOT's packs/manifest.json): part of the downloaded game.
const USER_PACKS: String = "packs"

var install_root: String = ""
## The user folder first, then the old-name folder ("" where there is none).
var user_folder: String = ""
var old_folder: String = ""
var with_game: bool = false


## The wipe of the running release: its install root and the user folder this program runs with.
static func for_release(install: String, game_too: bool) -> LauncherWipe:
	return LauncherWipe.new(install, OS.get_user_data_dir(), game_too)


func _init(install: String, user: String, game_too: bool = false) -> void:
	install_root = install.simplify_path()
	user_folder = user.simplify_path()
	var old: String = UserDataMigration.old_folder(user_folder)
	old_folder = old.simplify_path() if not old.is_empty() else ""
	with_game = game_too


## Why the wipe cannot run now; "" when it can.
func refusal() -> String:
	for folder: String in [install_root, user_folder]:
		if not _safe_root(folder):
			return "refused: %s is not a folder a wipe may touch" % folder
	var running: String = LauncherInstaller.new(install_root).game_running()
	if not running.is_empty():
		return "the game is running from this folder: close it first"
	return ""


## Every path the wipe removes (absolute, the ones there now), in order: the user folder's entries, the old folder,
## the launcher's settings, then the game's files when `with_game`.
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


## What stays: the downloaded game (unless `with_game`) and the launcher's program, as lines for the confirmation.
func kept() -> PackedStringArray:
	var out := PackedStringArray()
	if not with_game:
		out.append("the downloaded game in %s" % install_root)
		if _there(user_folder.path_join(USER_PACKS)):
			out.append(user_folder.path_join(USER_PACKS))
	out.append("the launcher's program and launcher.cfg in %s" % install_root)
	return out


## Removes targets(); the paths that could not be removed, each with why (empty when all went).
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


## Removes `path` (a link as a link, a folder with what it holds) and adds what could not be removed to `failed`.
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


## The names in `folder`, hidden ones too; empty when it is not there.
static func _entries(folder: String) -> PackedStringArray:
	var names := PackedStringArray()
	var dir: DirAccess = DirAccess.open(folder)
	if dir == null:
		return names
	dir.include_hidden = true
	names.append_array(dir.get_directories())
	names.append_array(dir.get_files())
	return names


## Whether `path` lies under the install root, the user folder or the old folder (never one of them itself).
func _inside(path: String) -> bool:
	var simple: String = path.simplify_path()
	for root: String in [install_root, user_folder, old_folder]:
		if not root.is_empty() and simple.begins_with(root.trim_suffix("/") + "/"):
			return true
	return simple == old_folder and not old_folder.is_empty()


## A folder deep enough to be a program's own (never "", a drive or the file system's root, or a top folder).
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
