class_name PackLoader
extends Node

# Loads a release's packs before anything reads them (FEAT.418, ADRs 0177 and 0179). A release registers this script
# as the first autoload (named ReleasePacks: an autoload may not share its class name) in the override.cfg beside its
# executable, so a repo checkout never runs it and keeps res:// as the tree. The install's packs/manifest.json names every pack beside the executable. user://packs/manifest.json
# names the packs an update has put there. Pack by pack the update's copy wins when the code accepts its format and its
# file has the size its entry names; otherwise the install's copy is used and the refusal is said. The engine pack is
# the executable itself and is never loaded here. The code pack is the one Godot loaded at start (<executable>.pck),
# unless an update holds a newer one for the same Godot version. Packs load in a fixed order: code, playdata, world,
# then the rest as the install lists them. One start-log line says which packs from where, and what was refused.

const ENGINE: String = "engine"
const CODE: String = "code"
## The launcher's own pack (FEAT.424): named in the manifest so that the launcher updates itself, never loaded here.
const LAUNCHER: String = "launcher"
const VERSION_SETTING: String = "application/config/version"
const FIRST: PackedStringArray = ["code", "playdata", "world"]
const USER_ROOT: String = "user://"
## The launcher's go-back point beside the install and its mark (LauncherInstaller.PREVIOUS and STARTED).
const PREVIOUS: String = ".previous"
const STARTED: String = "started"


## One pack to load: where its file is and whether an update gave it.
class Choice:
	extends RefCounted
	var name: String = ""
	var version: String = ""
	var path: String = ""
	var from_update: bool = false


## What plan() decided: the packs in load order, and a line for each update copy refused.
class Plan:
	extends RefCounted
	var choices: Array[Choice] = []
	var refused: PackedStringArray = []
	var release: String = ""
	## The code's version: an update's, or the install's that Godot loaded at start.
	var code: String = ""


## The line this run wrote ("" in a repo checkout).
var summary: String = ""
var failed: PackedStringArray = []


func _init() -> void:
	# The launcher (launcher.pck, its export's custom feature) reads the same override.cfg but loads no pack.
	if OS.has_feature(LAUNCHER):
		return
	start(OS.get_executable_path().get_base_dir(), USER_ROOT)


## Loads the packs the install under `install_root` names, each from `update_root` where an update holds an accepted
## copy. Nothing happens without an install manifest (a repo checkout).
func start(install_root: String, update_root: String) -> void:
	var install: ReleaseManifest = ReleaseManifest.read(install_root)
	if install == null:
		return
	var plan_made: Plan = plan(install, ReleaseManifest.read(update_root), install_root, update_root, PackLoader.file_size)
	# The release's name is the installed manifest's, so that override.cfg stays the same from release to release (an
	# engine file the launcher installs once, FEAT.424).
	ProjectSettings.set_setting(VERSION_SETTING, plan_made.release)
	for choice: Choice in plan_made.choices:
		if not ProjectSettings.load_resource_pack(choice.path, true):
			failed.append("%s (%s)" % [choice.name, choice.path])
	summary = describe(plan_made, failed)
	print(summary)
	if not failed.is_empty():
		push_error("packs: could not load " + ", ".join(failed))
	else:
		_install_root = install_root
		mark_running(install_root)


## The launcher's Go back stays offered until the game has run this long on a new release (the 2026-12-01 review, F6:
## not at the first second, so a release that crashes at login or draws a broken world can still be gone back from).
const STARTED_AFTER_S: float = 180.0
## Beside the install while the game runs (LauncherInstaller.GAME_MARK): its process id and executable's name, so the
## launcher never switches files under it (F3).
const GAME_MARK: String = ".game-running"

var _install_root: String = ""


func _ready() -> void:
	if _install_root.is_empty():
		return
	get_tree().create_timer(STARTED_AFTER_S).timeout.connect(func() -> void: mark_started(_install_root))


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and not _install_root.is_empty():
		var mark: String = _install_root.path_join(GAME_MARK)
		if FileAccess.get_file_as_string(mark).get_slice("\n", 0).strip_edges().to_int() == OS.get_process_id():
			DirAccess.remove_absolute(mark)


## Writes the game's mark beside the install (F3); a failure only means the launcher cannot see the game.
static func mark_running(install_root: String) -> void:
	AtomicFile.write_text(install_root.path_join(GAME_MARK), "%d\n%s\n" % [OS.get_process_id(),
		OS.get_executable_path().get_file()])


## Tells the launcher that the game started on the installed release (FEAT.424 slice 3): while the release before
## the launcher's last update is kept (<root>/.previous/), its mark `started` ends the launcher's Go back offer, and
## the launcher's next run removes the kept files.
static func mark_started(install_root: String) -> void:
	var previous: String = install_root.path_join(PREVIOUS)
	if not DirAccess.dir_exists_absolute(previous) or FileAccess.file_exists(previous.path_join(STARTED)):
		return
	AtomicFile.write_text(previous.path_join(STARTED), Time.get_datetime_string_from_system(true))


## Which copy of each pack loads, in order. `size_of(path)` gives a file's size, or -1 when it is not there.
static func plan(install: ReleaseManifest, update: ReleaseManifest, install_root: String, update_root: String,
		size_of: Callable) -> Plan:
	var made := Plan.new()
	made.release = install.release
	for problem: String in install.problems:
		made.refused.append(problem)
	if update != null:
		for problem: String in update.problems:
			made.refused.append(problem)
	var code: ReleaseManifest.Entry = install.entry(CODE)
	var code_update: ReleaseManifest.Entry = update.entry(CODE) if update != null else null
	if code_update != null:
		if code_update.godot != _engine_version():
			made.refused.append("code %s: made for Godot %s" % [code_update.version, code_update.godot])
			code_update = null
		elif size_of.call(update_root.path_join(code_update.file)) != code_update.bytes:
			made.refused.append("code %s: its file is missing or has the wrong size" % code_update.version)
			code_update = null
	var reader: ReleaseManifest.Entry = code_update if code_update != null else code
	made.code = "" if reader == null else reader.version + (" (update)" if code_update != null else "")
	if code_update != null:
		made.choices.append(_choice(code_update, update_root, true))
	for entry: ReleaseManifest.Entry in _in_order(install):
		if entry.name == ENGINE or entry.name.begins_with(ENGINE + "-") or entry.name == CODE or entry.name == LAUNCHER:
			continue
		var newer: ReleaseManifest.Entry = update.entry(entry.name) if update != null else null
		if newer != null:
			if not _reads(reader, newer.name, newer.format, entry.format):
				made.refused.append("%s %s: format %d, the code reads %s" % [newer.name, newer.version, newer.format,
					_formats(reader, newer.name, entry.format)])
				newer = null
			elif size_of.call(update_root.path_join(newer.file)) != newer.bytes:
				made.refused.append("%s %s: its file is missing or has the wrong size" % [newer.name, newer.version])
				newer = null
		if newer != null:
			made.choices.append(_choice(newer, update_root, true))
		else:
			made.choices.append(_choice(entry, install_root, false))
	return made


static func describe(made: Plan, could_not: PackedStringArray = []) -> String:
	var named: PackedStringArray = [] if made.code.is_empty() else ["code " + made.code]
	var assets: int = 0
	var updated: int = 0
	for choice: Choice in made.choices:
		if choice.from_update:
			updated += 1
		if choice.name == CODE:
			continue
		if choice.name in FIRST:
			named.append("%s %s%s" % [choice.name, choice.version, " (update)" if choice.from_update else ""])
		else:
			assets += 1
	var line: String = "packs: release %s; %s; %d asset packs; %d from updates" % [made.release, ", ".join(named), assets,
		updated]
	if not made.refused.is_empty():
		line += "; refused: " + "; ".join(made.refused)
	if not could_not.is_empty():
		line += "; could not load: " + ", ".join(could_not)
	return line


static func file_size(path: String) -> int:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	return -1 if file == null else int(file.get_length())


static func _in_order(install: ReleaseManifest) -> Array[ReleaseManifest.Entry]:
	var ordered: Array[ReleaseManifest.Entry] = []
	for name: String in FIRST:
		var entry: ReleaseManifest.Entry = install.entry(name)
		if entry != null:
			ordered.append(entry)
	for entry: ReleaseManifest.Entry in install.entries:
		if entry.name not in FIRST:
			ordered.append(entry)
	return ordered


static func _choice(entry: ReleaseManifest.Entry, root: String, from_update: bool) -> Choice:
	var choice := Choice.new()
	choice.name = entry.name
	choice.version = entry.version
	choice.path = root.path_join(entry.file)
	choice.from_update = from_update
	return choice


## Whether the code reads that format of the pack: the code's accepts list names it, or the code lists nothing for the
## pack and the format is the installed one.
static func _reads(reader: ReleaseManifest.Entry, pack: String, format: int, installed: int) -> bool:
	if reader != null and reader.accepts.has(pack):
		return reader.accepts_format(pack, format)
	return format == installed


static func _formats(reader: ReleaseManifest.Entry, pack: String, installed: int) -> String:
	if reader == null or not reader.accepts.has(pack):
		return str(installed)
	return str(Array(reader.accepts[pack]))


## "4.7.2" for Godot 4.7.2-stable: what a code pack's `godot` names.
static func _engine_version() -> String:
	var info: Dictionary = Engine.get_version_info()
	var text: String = "%d.%d" % [TypedRead.int_val(info["major"]), TypedRead.int_val(info["minor"])]
	if TypedRead.int_val(info["patch"]) > 0:
		text += ".%d" % TypedRead.int_val(info["patch"])
	return text
