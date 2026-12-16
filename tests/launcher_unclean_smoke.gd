# tier: fast
extends "res://tests/test_support.gd"

const WINDOW: String = "res://src/runtime/launcher/launcher.tscn"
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
	await keeps_an_unread_marker(marker_path, log_path, install)
	await settle()
	print("launcher_unclean_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func keeps_an_unread_marker(marker_path: String, log_path: String, install: String) -> void:
	write_marker(marker_path, GONE_PID, UncleanExit.CRASHED, "signal 11", log_path)
	UncleanExit.begin("", marker_path)
	var begun: Dictionary = UncleanExit.read(marker_path)
	check_eq(TypedRead.int_val(begun.get("pid", 0)), OS.get_process_id(), "a direct start writes its own marker")
	var earlier: Dictionary = TypedRead.dict_of(begun.get(UncleanExit.EARLIER, {}))
	check_eq(str(earlier.get("state", "")), UncleanExit.CRASHED, "a direct start keeps the unread crash as the earlier run")
	UncleanExit.begin("", marker_path)
	check_eq(str(TypedRead.dict_of(UncleanExit.read(marker_path).get(UncleanExit.EARLIER, {})).get("state", "")),
		UncleanExit.CRASHED, "a second direct start keeps it still")
	UncleanExit.clear(marker_path)
	var left: Dictionary = UncleanExit.read(marker_path)
	check_eq(TypedRead.int_val(left.get("pid", 0)), GONE_PID, "a clean quit leaves the unread crash for the launcher")
	check(not left.has(UncleanExit.EARLIER), "the crash written back carries no earlier of its own")
	var shown: LauncherWindow = window(install, marker_path)
	check(shown.notice.visible and shown.notice_text.text.contains("crashed: signal 11"), "the launcher shows the kept crash: %s" % shown.notice_text.text)
	shown.queue_free()

	write_marker(marker_path, GONE_PID, UncleanExit.STALLED, "no frame for 30.0 s", log_path)
	UncleanExit.begin("", marker_path)
	var own: Dictionary = UncleanExit.read(marker_path)
	own["pid"] = GONE_PID - 1
	var file := FileAccess.open(marker_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(own))
	file.close()
	var both: LauncherWindow = window(install, marker_path)
	check(both.notice_text.text.contains("An earlier run did not close cleanly either: it froze and was stopped"),
		"a run that died over a kept stall shows both: %s" % both.notice_text.text)
	both.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(marker_path))
	await settle()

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
	shown.run.graphics = LauncherGraphics.load_state("", StartPick.machine("", "", 0, "Linux"), test_path("launcher-unclean-renderer.cfg"),
		test_path("launcher-unclean-start-record.json"))
	shown.run.quit = func() -> void: pass
	root.add_child(shown)
	return shown
