# tier: fast
extends "res://tests/test_support.gd"

# The launcher's notice of a game that did not close cleanly (FEAT.473; the marker is UncleanExit's, FEAT.472). With a
# marker whose process is gone the window says so with the marker's account and the log's path, offers Open log folder
# and Copy path (stubbed here: no file manager, no clipboard), and takes the marker away: the next start offers nothing.
# A marker of a game still running (this process) is not offered and stays. One whose log is gone says so, without the
# log's buttons.
#
#   ./run.sh --headless --script tests/launcher_unclean_smoke.gd

const WINDOW: String = "res://src/runtime/launcher/launcher.tscn"
## A process number no system gives (Linux's pid_max is at most 2^22).
const GONE_PID: int = 999999999

var failed: bool = false

func run() -> void:
	var marker_path: String = test_path("launcher-unclean.json")
	var log_path: String = ProjectSettings.globalize_path(test_path("launcher-unclean-game.log"))
	var install: String = ProjectSettings.globalize_path(test_path("launcher-unclean-install"))
	DirAccess.make_dir_recursive_absolute(install)
	var log_file := FileAccess.open(log_path, FileAccess.WRITE)
	log_file.store_string("2026-12-03T00:53:41.000 Watchdog: no frame for 30.0 s\n")
	log_file.close()
	write_marker(marker_path, GONE_PID, UncleanExit.STALLED, "no frame for 30.0 s (the last began as frame 9)", log_path)

	var shown: LauncherWindow = window(install, marker_path)
	var opened: Array[String] = []
	var copied: Array[String] = []
	shown.open_folder = func(folder: String) -> void: opened.append(folder)
	shown.copy_text = func(text: String) -> void: copied.append(text)
	check(shown.notice.visible, "a marker of a game gone shows the notice")
	check(shown.notice_text.text.contains("did not close cleanly"), "the notice says the game did not close cleanly: %s" % shown.notice_text.text)
	check(shown.notice_text.text.contains("froze and was stopped"), "the notice gives the marker's account")
	check(shown.notice_text.text.contains(log_path), "the notice names the log's path")
	check(shown.notice_folder_button.visible and shown.notice_copy_button.visible, "the log's buttons show")
	shown.notice_folder_button.pressed.emit()
	shown.notice_copy_button.pressed.emit()
	check_eq(opened, [log_path.get_base_dir()] as Array[String], "Open log folder opens the log's folder")
	check_eq(copied, [log_path] as Array[String], "Copy path copies the log's path")
	check(not FileAccess.file_exists(marker_path), "the marker is taken: offered once")
	shown.queue_free()
	var again: LauncherWindow = window(install, marker_path)
	check(not again.notice.visible, "the next start offers nothing")
	again.queue_free()

	write_marker(marker_path, OS.get_process_id(), UncleanExit.RUNNING, "", log_path)
	var running: LauncherWindow = window(install, marker_path)
	check(not running.notice.visible, "a game still running is not offered")
	check(FileAccess.file_exists(marker_path), "a running game's marker stays")
	running.queue_free()
	DirAccess.remove_absolute(marker_path)

	write_marker(marker_path, GONE_PID, UncleanExit.RUNNING, "", log_path + ".gone")
	var lost: LauncherWindow = window(install, marker_path)
	check(lost.notice.visible and lost.notice_text.text.contains("no longer there"), "a log gone is said: %s" % lost.notice_text.text)
	check(lost.notice_text.text.contains("ended without closing"), "a run that only began says it ended without closing")
	check(not lost.notice_folder_button.visible and not lost.notice_copy_button.visible, "no log, no log buttons")
	lost.queue_free()
	await settle()
	print("launcher_unclean_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

## A marker as the game writes it (UncleanExit's format), for process `pid`.
func write_marker(path: String, pid: int, state: String, why: String, log_path: String) -> void:
	var marker: Dictionary = {"schema": UncleanExit.SCHEMA, "pid": pid, "exe": "indemma.x86_64", "started": "2026-12-03T00:40:00",
		"time": "2026-12-03T00:53:41", "state": state, "why": why, "log": log_path}
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(marker))
	file.close()

func window(install: String, marker_path: String) -> LauncherWindow:
	var scene: PackedScene = load(WINDOW)
	var shown: LauncherWindow = scene.instantiate()
	shown.auto_start = false
	shown.run = LauncherRun.new(install, "linux.x86_64", false)
	shown.run.marker_path = marker_path
	shown.run.quit = func() -> void: pass
	root.add_child(shown)
	return shown
