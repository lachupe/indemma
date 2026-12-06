class_name ScriptRun
extends RefCounted

# A script run (a test, a probe, a capture: Godot started with --script) must never write the player's own files. Its
# user:// is the machine's real one unless XDG_DATA_HOME points elsewhere: run.sh sets a test folder for tests/ scripts,
# but a tools/ script (tools/hud_capture.gd, 2026-11-29) ran on the real one and typed six sample rules (eat bread, F5,
# $door=gate) into the player's Core profile (FIX.697). The one guard for that: a writer of the player's files asks
# players_file() and refuses, and the folders a script run reads and writes its rules in come through players(), which
# sends them to a scratch folder of this run. A leaf with no state.

## The environment variable naming the folder taken as the player's real user folder, in place of Godot's own under
## ~/.local/share: a test names its own user folder there to see the guard work (tests/script_run_guard_smoke.gd).
const PLAYERS_ROOT_ENV: String = "INDEMMA_PLAYERS_ROOT"

## Whether Godot runs a script (`--script PATH` or `-s PATH`) rather than the game.
static func active() -> bool:
	var args: PackedStringArray = OS.get_cmdline_args()
	return "--script" in args or "-s" in args or Array(args).any(func(arg: String) -> bool: return arg.begins_with("--script="))

## Whether user:// of this process is the player's real one (Godot's app_userdata under ~/.local/share).
static func on_players_folder() -> bool:
	var named: String = OS.get_environment(PLAYERS_ROOT_ENV)
	var real: String = named if not named.is_empty() else OS.get_environment("HOME").path_join(".local/share/godot/app_userdata")
	return ProjectSettings.globalize_path("user://").begins_with(real)

## Whether writing `path` would write the player's own files from a script run.
static func players_file(path: String) -> bool:
	return path.begins_with("user://") and active() and on_players_folder()

## `path`, or the same path under this run's scratch folder where a script run would otherwise touch the player's files.
static func players(path: String) -> String:
	if not players_file(path):
		return path
	# One scratch folder per process (no state kept: the same name every call).
	var scratch: String = OS.get_temp_dir().path_join("indemma-script-user-%d" % OS.get_process_id())
	if not DirAccess.dir_exists_absolute(scratch):
		DirAccess.make_dir_recursive_absolute(scratch)
		print("ScriptRun: a script run keeps its rules in %s, not the player's user:// (FIX.697)" % scratch)
	return scratch.path_join(path.trim_prefix("user://"))

## Says why `path` is refused (a push_error) and returns true when it is the player's file in a script run.
static func refuses(path: String, who: String) -> bool:
	if not players_file(path):
		return false
	push_error("%s: a script run may not write the player's %s (FIX.697; set XDG_DATA_HOME or a scratch root)" % [who, path])
	return true
