class_name GameLog
extends Logger

# The game's own log, a line with its time (FEAT.472): every line the engine logs -- print(), printerr(), an error or
# warning, the crash handler's backtrace -- is written to user://logs/indemma-<start time>.log as
# "2026-12-03T00:53:41.123 <line>", flushed at once, so that what the game said before it froze or died is on the disk
# with when it said it (2026-12-03: the engine's godot.log has no times, and lost its tail at the crash; Fable's
# analysis, storage/fable-1203-crash, C4). The engine's own godot.log and the terminal go on as before beside it.
#
# Installed by the game's main scene (MapExplorer._ready()) and taken out as it is freed (uninstall()). One file a run,
# the last KEEP kept (the launcher offers the one a crashed run left: UncleanExit's "log"). The crash
# hook: the engine's crash handler logs "Program crashed with signal N" through every logger before it aborts (checked
# on 4.7.2), so the line marks the run CRASHED (UncleanExit.mark()) and the backtrace that follows lands here too.
#
# Called from any thread (the engine's loggers are): one Mutex round the file. The watchdog writes through write_now(),
# which never waits long for it (the main thread may be stuck inside a write).

const DIR: String = "user://logs"
const PREFIX: String = "indemma-"
const KEEP: int = 5
## The engine's crash handler's line (core: handle_crash), the crash hook's cue.
const CRASH_CUE: String = "Program crashed with signal"

## The file of this run.
var path: String = ""
## The marker a crash is written to ("" none: the watchdog is not armed).
var marker_path: String = ""
var _file: FileAccess = null
var _lock: Mutex = Mutex.new()
## The local time's offset from UTC, in seconds (read once).
var _bias_s: int = 0
var _crash_marked: bool = false

## Opens this run's log under `dir` (the older ones beyond KEEP removed) and adds it to the engine's loggers. The
## caller holds it and calls uninstall() before the program ends. Null where the file cannot be made.
static func install(dir: String = DIR) -> GameLog:
	var made := GameLog.new()
	if not made.open(dir):
		return null
	OS.add_logger(made)
	return made

## Takes the log out of the engine's loggers: before the program ends, as a script's logger left to the engine's own
## teardown aborts the process (checked on 4.7.2). The main scene's free calls it (MapExplorer).
func uninstall() -> void:
	OS.remove_logger(self)
	_lock.lock()
	_file = null
	_lock.unlock()

## Opens a new file under `dir`. Whether it could.
func open(dir: String) -> bool:
	DirAccess.make_dir_recursive_absolute(dir)
	prune(dir, KEEP - 1)
	_bias_s = TypedRead.int_val(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var stamp: String = Time.get_datetime_string_from_system(false).replace(":", "").replace("T", "-")
	path = dir.path_join("%s%s-%d.log" % [PREFIX, stamp, OS.get_process_id()])
	_file = AtomicFile.open_log(path, true)
	return _file != null

## Removes all but the newest `keep` logs of the game under `dir`.
static func prune(dir: String, keep: int) -> void:
	var logs: Array[String] = []
	for file_name: String in DirAccess.get_files_at(dir):
		if file_name.begins_with(PREFIX) and file_name.ends_with(".log"):
			logs.append(file_name)
	logs.sort()
	for k: int in range(maxi(0, logs.size() - keep)):
		DirAccess.remove_absolute(dir.path_join(logs[k]))

func _log_message(message: String, _error: bool) -> void:
	write(message)
	if not marker_path.is_empty() and not _crash_marked and message.contains(CRASH_CUE):
		_crash_marked = true
		UncleanExit.mark(UncleanExit.CRASHED, message.strip_edges().get_slice(": ", 1), marker_path)

func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
		error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	var kind: String = "WARNING" if error_type == ERROR_TYPE_WARNING else "ERROR"
	write("%s: %s\n   at: %s (%s:%d)" % [kind, rationale if not rationale.is_empty() else code, function, file, line])

## Writes `text`, each line with the time.
func write(text: String) -> void:
	var stamped: String = stamp(text)
	_lock.lock()
	_store(stamped)
	_lock.unlock()

## Writes `text` without waiting more than `wait_ms` for a write under way (the watchdog's: the main thread may be
## stuck inside one); past that it writes through a file of its own.
func write_now(text: String, wait_ms: int = 1000) -> void:
	var stamped: String = stamp(text)
	var until: int = Time.get_ticks_msec() + wait_ms
	while not _lock.try_lock():
		if Time.get_ticks_msec() >= until:
			var own: FileAccess = AtomicFile.open_log(path, false)
			if own != null:
				own.store_string(stamped)
				own.close()
			return
		OS.delay_msec(10)
	_store(stamped)
	_lock.unlock()

## `text`'s lines, each led by the local time to the millisecond, and ended.
func stamp(text: String) -> String:
	var unix: float = Time.get_unix_time_from_system()
	var at: String = "%s.%03d " % [Time.get_datetime_string_from_unix_time(int(unix) + _bias_s), int(fmod(unix, 1.0) * 1000.0)]
	var lines: PackedStringArray = text.trim_suffix("\n").split("\n")
	return at + ("\n" + at).join(lines) + "\n"

func _store(stamped: String) -> void:
	if _file == null:
		return
	_file.store_string(stamped)
	_file.flush()
