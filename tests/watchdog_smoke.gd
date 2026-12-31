# tier: fast own
extends "res://tests/test_support.gd"

const DEADLINE_S: float = 2.0
const HOLD_S: float = 6.0
const SLACK_S: float = 25.0
const STAMP: String = "^\\d{4}-\\d\\d-\\d\\dT\\d\\d:\\d\\d:\\d\\d\\.\\d{3} "

var failed: bool = false

func run() -> void:
	stops_at_once()
	var blocked: Dictionary = child("block")
	check(blocked["code"] != 0, "a blocked main thread is ended, not quit (exit %d)" % blocked["code"])
	check(blocked["seconds"] >= DEADLINE_S, "the watchdog respects the configured minimum")
	timing_check(blocked["seconds"] < DEADLINE_S + SLACK_S,
		"a blocked main thread is ended about the deadline later (%.1f s)" % blocked["seconds"])
	var text: String = blocked["log"]
	var silent: float = silence(text)
	check(silent >= DEADLINE_S, "the watchdog respects the configured minimum")
	timing_check(silent < DEADLINE_S + 2.0, "the frame was given the deadline, no more (%.1f s)" % silent)
	check(text.contains("Watchdog: no frame for"), "the game's log says the watchdog stopped the game")
	check(text.contains("test.block"), "the report names the scope open (test.block)")
	check(text.contains("the main thread:"), "the report says what the main thread did")
	check(text.contains("watchdog_child: blocking the main thread"), "the game's own lines are in its log")
	var stamp := RegEx.create_from_string(STAMP)
	var lines: PackedStringArray = text.strip_edges().split("\n")
	var unstamped: PackedStringArray = []
	for line: String in lines:
		if stamp.search(line) == null:
			unstamped.append(line)
	check(not lines.is_empty() and unstamped.is_empty(), "every log line is led by its time: %s" % [unstamped.slice(0, 3)])
	var marker: Dictionary = blocked["marker"]
	check_eq(str(marker.get("state", "")), UncleanExit.STALLED, "the marker says the game stalled")
	check(str(marker.get("why", "")).contains("no frame for"), "the marker says why: %s" % str(marker.get("why", "")))
	check(str(marker.get("log", "")) == blocked["log_path"], "the marker names the run's log")

	var locked := child("queue_locked")
	var locked_marker: Dictionary = TypedRead.dict_of(locked["marker"])
	check(locked["code"] != 0 and locked_marker.get("state") == UncleanExit.STALLED,
		"a writer mutex held across the deadline cannot block a stall marker or termination")
	check(str(locked_marker.get("why", "")).contains("test.writer_locked"), "the independent marker names the blocked frame")
	check(not str(locked_marker.get("log", "")).is_empty(), "the marker retains the name of the pending game log")

	var held: Dictionary = child("hold")
	var held_silent: float = silence(str(held["log"]))
	check(held_silent >= HOLD_S, "the watchdog respects the configured minimum")
	timing_check(held_silent < HOLD_S + 2.0, "a busy hold lets the frame last its own limit (%.1f s, hold %.0f s)" % [held_silent, HOLD_S])
	check(str(held["log"]).contains("a test's hold"), "the report names the hold standing")
	check_eq(str(TypedRead.dict_of(held["marker"]).get("state", "")), UncleanExit.STALLED, "the held freeze is marked too")

	var endless: Dictionary = child("endless")
	check(endless["code"] != 0 and endless["seconds"] >= HOLD_S / 2.0, "a quit whose frames go on for ever is ended at its limit")
	check(str(endless["log"]).contains("the quit did not end in time"), "the log says that the quit did not end")
	check_eq(str(TypedRead.dict_of(endless["marker"]).get("state", "")), UncleanExit.STALLED, "and it is marked")

	var crashed: Dictionary = child("crash")
	check_eq(str(TypedRead.dict_of(crashed["marker"]).get("state", "")), UncleanExit.CRASHED, "a crash marks the run crashed")
	check(str(crashed["log"]).contains("Program crashed with signal"), "the crash's backtrace is in the game's log")

	var last := str(crashed["log"])
	check(last.contains("SHADER phase=bind ") and last.contains("index=72 kind=res://fixture.gdshader#3#3#0")
		and not last.contains("SHADER phase=pass_end "), "The interrupted shader request survives the crash")
	var killed := child("killed")
	var engine_log := str(killed["engine_log"])
	check(killed["code"] != 0 and killed["code"] != 3 and engine_log.contains("SHADER phase=bind ")
		and engine_log.contains("index=72 kind=res://fixture.gdshader#3#3#0") and not engine_log.contains(GameLog.CRASH_CUE),
		"The engine log retains the shader request after an abrupt kill without the crash handler")
	var clean: Dictionary = child("clean")
	check_eq(clean["code"], 0, "a clean end exits 0")
	check(TypedRead.dict_of(clean["marker"]).is_empty() and not FileAccess.file_exists(clean["marker_path"]),
		"a clean end leaves no marker")
	print("watchdog_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func stops_at_once() -> void:
	var marker_path: String = test_path("watchdog-stop.json")
	OS.set_environment(Watchdog.ENV, "1")
	var dog: Watchdog = Watchdog.install(root, null, marker_path)
	OS.unset_environment(Watchdog.ENV)
	check(dog != null, "the watchdog arms when asked")
	if dog == null:
		return
	var longest_ms: float = 0.0
	for attempt: int in range(5):
		OS.delay_msec(37)
		var began: int = Time.get_ticks_usec()
		dog.stop()
		longest_ms = maxf(longest_ms, (Time.get_ticks_usec() - began) / 1000.0)
		dog.start()
	timing_check(longest_ms < 20.0, "stop() returns at once, not after the watcher's period (longest %.1f ms of 5)" % longest_ms)
	dog.finish()
	check(not FileAccess.file_exists(marker_path), "finish() removes the marker")
	dog.free()

static func silence(text: String) -> float:
	var found: RegExMatch = RegEx.create_from_string("no frame for ([0-9.]+) s").search(text)
	return found.get_string(1).to_float() if found != null else -1.0

func child(mode: String) -> Dictionary:
	var marker_path: String = ProjectSettings.globalize_path(test_path("watchdog-%s.json" % mode))
	var logs: String = ProjectSettings.globalize_path(test_path("watchdog-logs-%s" % mode))
	DirAccess.remove_absolute(marker_path)
	if DirAccess.dir_exists_absolute(logs):
		for old: String in DirAccess.get_files_at(logs):
			DirAccess.remove_absolute(logs.path_join(old))
	var engine_path := ProjectSettings.globalize_path(test_path("watchdog-engine-%s.log" % mode))
	DirAccess.remove_absolute(engine_path)
	var words := PackedStringArray([OS.get_executable_path(), "--headless", "--log-file", engine_path, "--path",
		ProjectSettings.globalize_path("res://"), "--script", "res://tests/watchdog_child.gd", "--", "--mode=" + mode,
		"--marker=" + marker_path, "--logs=" + logs, "--hold-s=%s" % HOLD_S])
	var quoted := PackedStringArray()
	for word: String in words:
		quoted.append("'%s'" % word.replace("'", "'\\''"))
	var command: String = "ulimit -c 0; INDEMMA_WATCHDOG=1 INDEMMA_WATCHDOG_S=%s exec %s" % [DEADLINE_S, " ".join(quoted)]
	var output: Array = []
	var began: int = Time.get_ticks_msec()
	var code: int = OS.execute("bash", PackedStringArray(["-c", command]), output, true)
	var seconds: float = (Time.get_ticks_msec() - began) / 1000.0
	var log_path: String = ""
	if DirAccess.dir_exists_absolute(logs):
		for file_name: String in DirAccess.get_files_at(logs):
			if file_name.begins_with(GameLog.PREFIX):
				log_path = logs.path_join(file_name)
	var text: String = FileAccess.get_file_as_string(log_path) if not log_path.is_empty() else ""
	print("watchdog_smoke: %s ended with %d after %.1f s; log %s" % [mode, code, seconds, log_path.get_file()])
	if log_path.is_empty():
		print("  | " + "\n  | ".join(str("\n".join(PackedStringArray(output))).split("\n").slice(-20)))
	var engine_log := FileAccess.get_file_as_string(engine_path)
	DirAccess.remove_absolute(engine_path)
	return {"engine_log": engine_log, "code": code, "seconds": seconds, "log": text, "log_path": log_path,
		"marker": UncleanExit.read(marker_path), "marker_path": marker_path}
