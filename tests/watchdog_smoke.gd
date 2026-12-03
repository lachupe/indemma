# tier: fast own
extends "res://tests/test_support.gd"

# The watchdog (FEAT.472), in child Godots of the project (tests/watchdog_child.gd; a Godot of its own: it starts four):
#   - a main thread blocked for good is ended about the deadline later (INDEMMA_WATCHDOG_S, short here) with the
#     watchdog's report in the game's log -- what ran: the scope open, the phase, the main thread's state -- every line
#     led by its time, and the unclean-exit marker saying "stalled";
#   - a busy hold (Watchdog.busy()) lets the frame last its own limit, not the deadline;
#   - a crash marks the run "crashed" through the log's crash hook, and the backtrace is in the log;
#   - a clean end leaves no marker.
#
#   ./run.sh --headless --script tests/watchdog_smoke.gd

const DEADLINE_S: float = 2.0
const HOLD_S: float = 6.0
## The child's start (the engine, the project's classes) on a busy machine, past its deadline.
const SLACK_S: float = 25.0
const STAMP: String = "^\\d{4}-\\d\\d-\\d\\dT\\d\\d:\\d\\d:\\d\\d\\.\\d{3} "

var failed: bool = false

func run() -> void:
	var blocked: Dictionary = child("block")
	check(blocked["code"] != 0, "a blocked main thread is ended, not quit (exit %d)" % blocked["code"])
	check(blocked["seconds"] >= DEADLINE_S and blocked["seconds"] < DEADLINE_S + SLACK_S,
		"a blocked main thread is ended about the deadline later (%.1f s)" % blocked["seconds"])
	var text: String = blocked["log"]
	var silent: float = silence(text)
	check(silent >= DEADLINE_S and silent < DEADLINE_S + 2.0, "the frame was given the deadline, no more (%.1f s)" % silent)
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

	var held: Dictionary = child("hold")
	var held_silent: float = silence(str(held["log"]))
	check(held_silent >= HOLD_S and held_silent < HOLD_S + 2.0, "a busy hold lets the frame last its own limit (%.1f s, hold %.0f s)" % [held_silent, HOLD_S])
	check(str(held["log"]).contains("a test's hold"), "the report names the hold standing")
	check_eq(str(TypedRead.dict_of(held["marker"]).get("state", "")), UncleanExit.STALLED, "the held freeze is marked too")

	var crashed: Dictionary = child("crash")
	check_eq(str(TypedRead.dict_of(crashed["marker"]).get("state", "")), UncleanExit.CRASHED, "a crash marks the run crashed")
	check(str(crashed["log"]).contains("Program crashed with signal"), "the crash's backtrace is in the game's log")

	var clean: Dictionary = child("clean")
	check_eq(clean["code"], 0, "a clean end exits 0")
	check(TypedRead.dict_of(clean["marker"]).is_empty() and not FileAccess.file_exists(clean["marker_path"]),
		"a clean end leaves no marker")
	print("watchdog_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

## The silence the watchdog's report gives ("no frame for 2.1 s"), -1 where there is none.
static func silence(text: String) -> float:
	var found: RegExMatch = RegEx.create_from_string("no frame for ([0-9.]+) s").search(text)
	return found.get_string(1).to_float() if found != null else -1.0

## Runs tests/watchdog_child.gd in `mode` with the short deadline, no core dump. Returns its exit code, its seconds,
## its log's text and path, the marker it left and the marker's path.
func child(mode: String) -> Dictionary:
	var marker_path: String = ProjectSettings.globalize_path(test_path("watchdog-%s.json" % mode))
	var logs: String = ProjectSettings.globalize_path(test_path("watchdog-logs-%s" % mode))
	DirAccess.remove_absolute(marker_path)
	if DirAccess.dir_exists_absolute(logs):
		for old: String in DirAccess.get_files_at(logs):
			DirAccess.remove_absolute(logs.path_join(old))
	# No core dump for the crash (ulimit), the watchdog armed with the short deadline. One command line for bash -c: the
	# engine passes no words after it as "$0" and "$@".
	var words := PackedStringArray([OS.get_executable_path(), "--headless", "--path",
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
	return {"code": code, "seconds": seconds, "log": text, "log_path": log_path,
		"marker": UncleanExit.read(marker_path), "marker_path": marker_path}
