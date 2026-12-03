class_name UncleanExit
extends RefCounted

# The unclean-exit marker (FEAT.472, FEAT.473): the one place that decides where it lives and what it holds. The game
# writes it as it starts (begin(): "running", its process and its log), its watchdog (Watchdog) or its log's crash hook
# (GameLog, on the engine's "Program crashed with signal") say why it ended (mark()), and a clean exit removes it
# (clear(): QuitExit.now() and the watchdog's free, through Watchdog.finish()). So a marker whose process is gone is a
# game that did not close cleanly, whatever ended it: a freeze the watchdog stopped, a crash, the system's out-of-memory
# killer, a power cut. The launcher reads it once at its next start (take()) and offers the log (LauncherWindow).
#
# Where: user://unclean-exit.json. A release and its launcher share the user folder (<data>/indemma, UserDataMigration's
# header), so the launcher sees the game's marker; a checkout's game keeps it in app_userdata/Indemma, which a launcher
# never reads (nothing is offered there: a developer has the terminal). Written only where the watchdog is armed
# (Watchdog.wanted(): not headless, not under the debugger, not INDEMMA_WATCHDOG=0), so tests and tools leave none.
#
# The file, JSON: {"schema": 1, "pid", "exe" (the executable's file name, so that a number since given to another
# program does not count), "started" and "time" (UTC, ISO), "state" (STATES), "why" (words: what ran, the signal), "log"
# (the game's log of that run, an absolute path; GameLog)}. A leaf with no state: every call reads and writes the file,
# from any thread (the watchdog's and the crash's are not the main thread).

const PATH: String = "user://unclean-exit.json"
const SCHEMA: int = 1
const RUNNING: String = "running"
const STALLED: String = "stalled"
const CRASHED: String = "crashed"
const STATES: PackedStringArray = [RUNNING, STALLED, CRASHED]

## The game starts: the marker says it runs, with its log.
static func begin(log_path: String, path: String = PATH) -> void:
	var now: String = Time.get_datetime_string_from_system(true)
	_write(path, {"schema": SCHEMA, "pid": OS.get_process_id(), "exe": OS.get_executable_path().get_file(),
		"started": now, "time": now, "state": RUNNING, "why": "",
		"log": ProjectSettings.globalize_path(log_path) if not log_path.is_empty() else ""})

## Says why this process ends uncleanly (STALLED, CRASHED). Only this process's own marker is changed: none where the
## game never began one (the watchdog not armed).
static func mark(state: String, why: String, path: String = PATH) -> void:
	var marker: Dictionary = read(path)
	if TypedRead.int_val(marker.get("pid", 0)) != OS.get_process_id():
		return
	marker["state"] = state
	marker["why"] = why
	marker["time"] = Time.get_datetime_string_from_system(true)
	_write(path, marker)

## The clean exit: this process's marker is removed.
static func clear(path: String = PATH) -> void:
	var marker: Dictionary = read(path)
	if not marker.is_empty() and TypedRead.int_val(marker.get("pid", 0)) == OS.get_process_id():
		DirAccess.remove_absolute(path)

## The marker as it stands, {} where there is none or it cannot be read.
static func read(path: String = PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JsonFile.read_quiet(path)
	return parsed if parsed is Dictionary else {}

## The marker of a game that ended without closing cleanly: its process is gone (`alive`, (pid: int, exe: String) ->
## bool, says not). {} where there is none, or its game still runs.
static func left(alive: Callable, path: String = PATH) -> Dictionary:
	var marker: Dictionary = read(path)
	if marker.is_empty():
		return {}
	var pid: int = TypedRead.int_val(marker.get("pid", 0))
	if pid > 0 and (pid == OS.get_process_id() or alive.call(pid, str(marker.get("exe", "")))):
		return {}
	return marker

## left(), and the marker removed: what it says is offered once.
static func take(alive: Callable, path: String = PATH) -> Dictionary:
	var marker: Dictionary = left(alive, path)
	if not marker.is_empty():
		DirAccess.remove_absolute(path)
	return marker

## The marker's account in words, for the player: "froze (no frame for 30 s) and was stopped: …", "crashed: …",
## "ended without closing (stopped by the system, out of memory, or the power)".
static func words(marker: Dictionary) -> String:
	var why: String = str(marker.get("why", "")).strip_edges().get_slice("\n", 0)
	match str(marker.get("state", "")):
		STALLED:
			return "froze and was stopped" + (": " + why if not why.is_empty() else "")
		CRASHED:
			return "crashed" + (": " + why if not why.is_empty() else "")
	return "ended without closing (stopped by the system, out of memory, or a power cut)"

static func _write(path: String, marker: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	JsonFile.write(path, marker, JsonFile.Style.TAB)
