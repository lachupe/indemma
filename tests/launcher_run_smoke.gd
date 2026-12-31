# tier: fast
extends "res://tests/test_support.gd"

# The launcher's window and steps (FEAT.424) against release folders on disk (no network, no window, no process: the
# start of a program is stubbed). A fresh install from a launcher-only folder fetches every file, says file N of M with
# the bytes, and restarts the new launcher (its engine and launcher came new); the restarted one finds nothing to fetch
# and offers Play, which starts the installed engine with the installed code pack and quits. With no update server at
# all (a closed port on 127.0.0.1, never an outside host) and a whole install there, the launcher is READY within a few
# seconds, no retry, saying "Update server not reachable - playing r1" with a Check again link, and Play starts the
# game (the user, 2026-12-01: "the launcher should start without updates server being available!"); the same with
# "Update automatically" off; with the base up but its delta down, READY on the installed release and nothing fetched
# although the base holds a newer one. With no install, an unreachable remote is tried once more by itself (RETRYING),
# then only Retry. A download that breaks mid-way is tried once more by itself, then Retry and Offline start. A download
# with the wrong sha256 fails with Retry, and Retry once the release is right installs it. A game that does not start
# is a failure, not a quit. A program starts in the install folder. The configuration is launcher.cfg in the install root; plain http there is refused.
# The releases are signed with a key made for the test. "Update automatically" (on by default) installs at once; off,
# a check offers the signed update (AVAILABLE: Update and Play) and downloads nothing until Update; the choice is
# saved beside the install.
#
#   ./run.sh --headless --script tests/launcher_run_smoke.gd

const PLATFORM: String = "linux.x86_64"
const WINDOW: String = "res://src/runtime/launcher/launcher.tscn"

var failed: bool = false
var starts: Array[PackedStringArray] = []
var quits: int = 0
var start_works: bool = true
var folders: Array[String] = []
var key: CryptoKey = null


func run() -> void:
	check_gpu_readings()
	key = Crypto.new().generate_rsa(2048)
	OS.unset_environment(LauncherRun.RESTARTED_ENV)
	var releases: String = test_path("launcher-run-releases")
	var install: String = test_path("launcher-run-install")
	var base: String = releases.path_join("r1")
	write_release(base, "r1", "", {"engine": "engine one", "launcher": "launcher one", "code": "code one",
		"props": "props one"}, "", "", "# Release r1")
	write_config(install, base, "")
	check_eq(LauncherRun.runner_of("indemma.exe", "launcher.pck"), "launcher.exe",
		"a pack's runner is the engine's executable named as the pack")
	check_eq(LauncherRun.runner_of("", "launcher.pck"), "", "none without an engine")
	await fresh_install(install)
	await offline(install, releases)
	await broken_download(install, base, releases)
	await failure_then_retry(install, base, releases)
	await updates_on_a_click(install, base, releases)
	waits_for_pipeline_cache(install)
	await waits_for_the_last_game(install)
	refuses_plain_http(releases)
	takes_app_config(releases)
	print("launcher_run_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func window(install: String) -> LauncherWindow:
	var scene: PackedScene = load(WINDOW)
	var shown: LauncherWindow = scene.instantiate()
	shown.auto_start = false
	shown.run = LauncherRun.new(install, PLATFORM, false)
	shown.run.marker_path = test_path("launcher-run-unclean.json")
	shown.run.graphics = LauncherGraphics.load_state("", StartPick.machine("", "", 0, "Linux"), test_path("launcher-run-renderer.cfg"),
		test_path("launcher-run-start-record.json"))
	shown.run.installer.keys = [key]
	shown.run.installer.signature_retry_s = 0.0
	shown.run.retry_after_s = 0.0
	root.add_child(shown)
	shown.run.start_process = func(path: String, arguments: PackedStringArray, folder: String) -> int:
		if not start_works:
			return -1
		var command := PackedStringArray([path])
		command.append_array(arguments)
		starts.append(command)
		folders.append(folder)
		return 4242
	shown.run.quit = func() -> void: quits += 1
	return shown


func fresh_install(install: String) -> void:
	var shown: LauncherWindow = window(install)
	var seen: Array[String] = []
	var verify_gaps: Array[float] = []
	shown.run.changed.connect(func() -> void:
		if shown.run.step == LauncherRun.Step.FETCHING:
			seen.append(shown.step_text())
		if shown.run.step == LauncherRun.Step.VERIFYING:
			verify_gaps.append(shown.progress() - shown.disk_progress()))
	check(shown.bar != null and shown.disk_bar != null, "the launcher shows separate download and disk bars")
	check_eq(shown.run.game_command(), PackedStringArray(), "nothing is installed before the first check")
	await shown.run.check()
	check_eq(seen.size(), 5, "each of the five files is said as it downloads")
	check(not seen.is_empty() and seen[0].begins_with("Downloading 1 of 5"), "file N of M: %s" % str(seen))
	check(verify_gaps.any(func(gap: float) -> bool: return gap > 0.0),
		"disk progress tracks checking behind download progress: %s" % str(verify_gaps))
	check_eq(shown.run.bytes_done(), shown.run.bytes_total, "every byte counted")
	check_eq(shown.run.disk_bytes_done(), shown.run.disk_bytes_total, "every disk byte counted")
	check(shown.run.disk_bytes_total > 0, "disk work total is recorded")
	check_eq(shown.bar.value, 1.0, "download bar finishes full")
	check_eq(shown.disk_bar.value, 1.0, "disk bar finishes full")
	check_eq(shown.run.step, LauncherRun.Step.RESTARTING, "a new engine and launcher restart the launcher")
	for program: String in ["indemma.x86_64", "launcher.x86_64"]:
		var mode: int = FileAccess.get_unix_permissions(ProjectSettings.globalize_path(install.path_join(program)))
		check(mode & FileAccess.UNIX_EXECUTE_OWNER != 0, "the installed %s is executable (mode %o)" % [program, mode])
	check_eq(FileAccess.get_unix_permissions(ProjectSettings.globalize_path(install.path_join("indemma.pck")))
		& FileAccess.UNIX_EXECUTE_OWNER, 0, "a pack is not")
	check_eq(starts.size(), 1, "one program started")
	check_eq(starts.back() if not starts.is_empty() else PackedStringArray(), PackedStringArray([
		install.path_join("launcher.x86_64"), "--rendering-method", "gl_compatibility"]),
		"the installed launcher (the executable named as its pack), on the Compatibility renderer")
	check_eq(quits, 1, "and this one quits")
	shown.queue_free()

	var again: LauncherWindow = window(install)
	await again.run.check()
	check_eq(again.run.step, LauncherRun.Step.READY, "the restarted launcher finds nothing to fetch")
	check(again.play_button.visible and not again.retry_button.visible and not again.offline_button.visible,
		"and offers Play alone")
	check_eq(again.run.release, "r1", "naming the release")
	check(not again.run.offline, "restarted launcher checks online, not offline")
	check_eq(again.run.notes, "# Release r1", "restarted launcher keeps the release notes")
	check(again.notes_view.visible and not again.notes_empty.visible, "and shows them in the panel")
	var game := PackedStringArray([install.path_join("indemma.x86_64")])
	check_eq(again.run.game_command(), game, "Auto leaves the command alone")
	again.fill_graphics()
	var picker: OptionButton = again.graphics_pickers["display_driver"]
	for driver: String in ["wayland", "x11"]:
		picker.item_selected.emit(LauncherGraphics.choices_of("display_driver").find(driver))
		check_eq(again.run.game_command(), game + PackedStringArray(["--display-driver", driver]), "Linux game uses " + driver)
	again.run.platform = "windows.x86_64"
	check(not again.run.supports_display_choice(), "other platforms hide display selection")
	again.run.platform = PLATFORM
	again.play_button.pressed.emit()
	check_eq(again.run.step, LauncherRun.Step.STARTING, "Play starts the game")
	check_eq(starts.back(), game + PackedStringArray(["--display-driver", "x11"]),
		"the installed engine, which loads the code pack named as itself")
	check_eq(quits, 2, "and the launcher quits")
	check_eq(folders.back(), install, "in the install folder")
	again.queue_free()
	OS.unset_environment(LauncherRun.RESTARTED_ENV)


func offline(install: String, releases: String) -> void:
	OS.set_environment(LauncherConfig.TEST_HTTP_ENV, "1")
	var nowhere: String = "http://127.0.0.1:%d/release" % closed_port()
	write_config(install, nowhere, nowhere + "/delta")
	var shown: LauncherWindow = window(install)
	shown.run.retry_after_s = 30.0
	var steps: Array[LauncherRun.Step] = []
	shown.run.changed.connect(func() -> void: steps.append(shown.run.step))
	var since: int = Time.get_ticks_msec()
	await shown.run.check()
	var took: int = Time.get_ticks_msec() - since
	check(shown.run.step == LauncherRun.Step.READY and shown.run.offline,
		"no update server and a whole install: READY (%s)" % shown.run.problem)
	timing_check(took < 3000, "within a few seconds (%d ms)" % took)
	check_eq(steps.count(LauncherRun.Step.RETRYING), 0, "no automatic retry")
	check_eq(steps.count(LauncherRun.Step.FAILED), 0, "no failure screen")
	check_eq(shown.step_text(), "Update server not reachable - playing r1", "a quiet line naming the installed release")
	check_eq(shown.run.notes, "# Release r1", "offline start keeps the installed release notes")
	check(shown.notes_view.visible and not shown.notes_empty.visible, "and shows them offline")
	check(shown.play_button.visible and shown.check_again_button.visible and not shown.retry_button.visible
		and not shown.offline_button.visible, "Play and Check again, no Retry or Offline start")
	var checks_before: int = steps.count(LauncherRun.Step.CHECKING)
	shown.check_again_button.pressed.emit()
	await await_until(settled.bind(shown.run), 10.0, "check again")
	check_eq(steps.count(LauncherRun.Step.CHECKING), checks_before + 1, "Check again checks once")
	check(shown.run.step == LauncherRun.Step.READY and shown.run.offline, "and settles READY again, no loop")
	var tools: PopupMenu = shown.tools_button.get_popup()
	var gpu_index: int = tools.get_item_index(LauncherWindow.TOOL_GPU)
	check(gpu_index >= 0 and not tools.is_item_checked(gpu_index), "GPU profiling starts off")
	tools.id_pressed.emit(LauncherWindow.TOOL_GPU)
	check(tools.is_item_checked(gpu_index), "GPU profile selected for next Play")
	shown.play_button.pressed.emit()
	check_eq(shown.run.step, LauncherRun.Step.STARTING, "Play starts the installed game")
	check_eq(starts.back(), PackedStringArray([install.path_join("indemma.x86_64"), "--gpu-profile", "--", "--gpu-telemetry"]),
		"the installed engine gets the profiler and the game gets the monitor")
	shown.queue_free()

	var manual: LauncherWindow = window(install)
	check(not manual.run.profile_gpu, "profiling is not persisted")
	manual.run.set_automatic(false)
	await manual.run.check()
	check(manual.run.step == LauncherRun.Step.READY and manual.run.offline,
		"the same with Update automatically off")
	manual.run.set_automatic(true)
	manual.queue_free()

	var newer: String = releases.path_join("r9")
	write_release(newer, "r9", "", {"engine": "engine one", "launcher": "launcher one", "code": "code nine",
		"props": "props nine"})
	write_config(install, newer, releases.path_join("unreachable"))
	var half: LauncherWindow = window(install)
	await half.run.check()
	check(half.run.step == LauncherRun.Step.READY and half.run.offline,
		"the base up but its delta down: READY on the installed release (%s)" % half.run.problem)
	check_eq(half.run.release, "r1", "naming the installed release")
	check_eq(FileAccess.get_file_as_string(install.path_join("indemma.pck")), "code one",
		"nothing fetched or switched although the base holds a newer release")
	check_eq(ReleaseManifest.read(install).release, "r1", "the install stays")
	half.queue_free()

	var empty: String = test_path("launcher-run-empty")
	write_config(empty, nowhere, "")
	var nothing: LauncherWindow = window(empty)
	var tries: Array[LauncherRun.Step] = []
	nothing.run.changed.connect(func() -> void: tries.append(nothing.run.step))
	await nothing.run.check()
	check(nothing.run.step == LauncherRun.Step.FAILED and nothing.run.offline,
		"no install and no update server: FAILED")
	check_eq(tries.count(LauncherRun.Step.RETRYING), 1, "after one try more by itself, no more")
	check(nothing.retry_button.visible and not nothing.offline_button.visible and not nothing.play_button.visible,
		"with only Retry: nothing to start")
	nothing.queue_free()
	OS.unset_environment(LauncherConfig.TEST_HTTP_ENV)


## A download that breaks mid-way (the release names more bytes than come) is the player's update: one try more by
## itself, then Retry and Offline start on the install that stays.
func broken_download(install: String, base: String, releases: String) -> void:
	var delta: String = releases.path_join("d-short")
	write_release(delta, "r5", "r1", {"props": "props five"}, "", "props")
	write_config(install, base, delta)
	var shown: LauncherWindow = window(install)
	var steps: Array[LauncherRun.Step] = []
	var challenged: Array[LauncherRun.Step] = []
	shown.run.changed.connect(func() -> void:
		var step: LauncherRun.Step = shown.run.step
		steps.append(step)
		if step not in [LauncherRun.Step.FETCHING, LauncherRun.Step.RETRYING] or step in challenged:
			return
		challenged.append(step)
		var popup: PopupMenu = shown.tools_button.get_popup()
		check(shown.run.checking and popup.get_item_index(LauncherWindow.TOOL_CHECK) < 0
			and popup.get_item_index(LauncherWindow.TOOL_RESET) < 0, "busy launcher offers no second check or reset")
		var config: LauncherConfig = shown.run.config
		var part: String = shown.run.current_part
		var problem: String = shown.run.problem
		shown.run.set_automatic(false)
		shown.run.check()
		shown.run.update()
		shown.ask_reset()
		check(shown.run.step == step and shown.run.config == config and shown.run.current_part == part
			and shown.run.problem == problem and shown.run.installer.hold_back and not shown.reset_dialog.visible,
			"a repeated request leaves the active check, progress and automatic toggle alone")
		shown.run.set_automatic(true))
	await shown.run.check()
	check_eq(steps.count(LauncherRun.Step.RETRYING), 1, "a broken download is tried once more by itself")
	check(shown.run.step == LauncherRun.Step.FAILED and not shown.run.offline, "then fails: %s" % shown.run.problem)
	check(shown.retry_button.visible and shown.offline_button.visible, "with Retry and Offline start")
	check_eq(challenged, [LauncherRun.Step.FETCHING, LauncherRun.Step.RETRYING], "fetch and retry both reject reentry")
	write_config(install, base, "")
	await shown.run.check()
	check(not shown.run.checking and shown.run.step == LauncherRun.Step.READY
		and shown.tools_button.get_popup().get_item_index(LauncherWindow.TOOL_CHECK) >= 0,
		"a fresh check succeeds after the failed retry and restores the check tool")
	shown.queue_free()


## A port on 127.0.0.1 nothing listens on: taken, then let go.
func closed_port() -> int:
	var probe := TCPServer.new()
	probe.listen(0, "127.0.0.1")
	var port: int = probe.get_local_port()
	probe.stop()
	return port


func failure_then_retry(install: String, base: String, releases: String) -> void:
	var delta: String = releases.path_join("d2")
	write_release(delta, "r2", "r1", {"props": "props two"}, "props")
	write_config(install, base, delta)
	var shown: LauncherWindow = window(install)
	await shown.run.check()
	check(shown.run.step == LauncherRun.Step.FAILED and not shown.run.offline and "sha256" in shown.run.problem,
		"a bad download fails: %s" % shown.run.problem)
	check(shown.retry_button.visible and shown.offline_button.visible and not shown.play_button.visible,
		"with Retry, and Offline start on the install that stays")
	write_release(delta, "r2", "r1", {"props": "props two"})
	shown.retry_button.pressed.emit()
	await await_until(settled.bind(shown.run), 10.0, "the retry")
	check_eq(shown.run.step, LauncherRun.Step.READY, "Retry installs the corrected release")
	check_eq(FileAccess.get_file_as_string(install.path_join("packs/props.pck")), "props two", "its pack in place")
	start_works = false
	var before: int = quits
	shown.play_button.pressed.emit()
	check(shown.run.step == LauncherRun.Step.FAILED and quits == before, "a game that does not start fails, no quit")
	start_works = true
	shown.queue_free()


func updates_on_a_click(install: String, base: String, releases: String) -> void:
	check(LauncherRun.read_automatic(test_path("launcher-run-nothing-saved")), "updates are automatic by default")
	var delta: String = releases.path_join("d3")
	write_release(delta, "r3", "r1", {"props": "props three"})
	write_config(install, base, delta)
	var shown: LauncherWindow = window(install)
	check(shown.automatic_box.visible and shown.automatic_box.button_pressed, "the checkbox shows from the start, on")
	shown.automatic_box.button_pressed = false
	check(not LauncherRun.read_automatic(install), "off is saved beside the install")
	shown.queue_free()
	var off: LauncherWindow = window(install)
	check(not off.run.automatic and not off.automatic_box.button_pressed, "and read by the next launcher")
	await off.run.check()
	check_eq(off.run.step, LauncherRun.Step.AVAILABLE, "off: a check offers the update")
	check_eq(off.step_text(), "Update available: r3, %s." % String.humanize_size("props three".length()),
		"naming the release and its size")
	check(off.update_button.visible and off.play_button.visible, "with Update and Play")
	check_eq(FileAccess.get_file_as_string(install.path_join("packs/props.pck")), "props two", "nothing downloaded")
	check_eq(off.run.release, "r2", "Play is the installed release")
	off.update_button.pressed.emit()
	await await_until(settled.bind(off.run), 10.0, "the update")
	check_eq(off.run.step, LauncherRun.Step.READY, "Update installs it")
	check_eq(FileAccess.get_file_as_string(install.path_join("packs/props.pck")), "props three", "its pack in place")
	var unsigned: String = releases.path_join("d4")
	write_release(unsigned, "r4", "r1", {"props": "props four"})
	DirAccess.remove_absolute(unsigned.path_join(LauncherPlan.delta_manifest(PLATFORM) + LauncherSignature.SUFFIX))
	write_config(install, base, unsigned)
	await off.run.check()
	check(off.run.step == LauncherRun.Step.FAILED and "not signed" in off.run.problem,
		"off: an unsigned update is refused, never offered")
	off.run.set_automatic(true)
	off.queue_free()


func waits_for_pipeline_cache(install: String) -> void:
	var caches: String = test_path("launcher-run-vulkan")
	DirAccess.make_dir_recursive_absolute(caches)
	var cache: String = caches.path_join("pipelines.test.cache")
	var file: FileAccess = FileAccess.open(cache, FileAccess.WRITE)
	file.store_32(QuitExit.CACHE_MAGIC)
	file.store_32(64)
	file.store_64(0x53e1df28)
	var initial := PackedByteArray()
	initial.resize(QuitExit.CACHE_HEADER_BYTES - 16 + 10)
	file.store_buffer(initial)
	file.close()
	check_eq(QuitExit.cache_state(cache), QuitExit.CacheState.SHORT, "cache starts short before Play")
	var shown: LauncherWindow = window(install)
	shown.run.pipeline_cache_dir = caches
	check(not shown.run.game_command().is_empty(), "an installed game is ready for the cache wait check")
	var seen_states: Array[QuitExit.CacheState] = []
	shown.run.start_process = func(_path: String, _arguments: PackedStringArray, _folder: String) -> int:
		seen_states.append(QuitExit.cache_state(cache))
		return 4242
	var writer: Thread = Workers.thread(func() -> void:
		for part: int in [20, 34]:
			OS.delay_msec(100)
			var chunk: FileAccess = FileAccess.open(cache, FileAccess.READ_WRITE)
			chunk.seek_end()
			var bytes := PackedByteArray()
			bytes.resize(part)
			chunk.store_buffer(bytes)
			chunk.close()
	)
	var started_ok: bool = shown.run.play()
	writer.wait_to_finish()
	check(started_ok and shown.run.step == LauncherRun.Step.STARTING, "Play starts the game after waiting")
	check(seen_states.size() == 1 and seen_states[0] == QuitExit.CacheState.WHOLE,
		"Play waits until the pipeline cache is whole before starting the game: %s" % [seen_states])
	shown.queue_free()


func waits_for_the_last_game(install: String) -> void:
	var marks: String = test_path("launcher-run-saving")
	var shown: LauncherWindow = window(install)
	shown.run.saving_dir = marks
	shown.run.pipeline_cache_dir = test_path("launcher-run-no-vulkan")
	root.add_child(shown)
	var starts: Array[bool] = []
	shown.run.start_process = func(_path: String, _arguments: PackedStringArray, _folder: String) -> int:
		starts.append(SavingMark.saving(marks) > 0)
		return 4242
	var last: SavingBeat = SavingBeat.new(marks)
	check(not shown.run.play(), "Play does not start a game beside one that is still saving")
	check_eq(shown.run.step, LauncherRun.Step.SAVING, "the launcher says that the last game is still saving")
	check(not shown.play_button.visible, "no second Play while it waits")
	check(not shown.run.play(), "a second press changes nothing")
	check(starts.is_empty(), "nothing started yet")
	last.finish()
	await await_until(func() -> bool: return not starts.is_empty(), 5.0, "the start after the save")
	check_eq(starts, [false] as Array[bool], "the game starts once, after the last one is done")
	check_eq(shown.run.step, LauncherRun.Step.STARTING, "and the launcher says that it starts")
	check_eq(OS.get_environment(SavingMark.WAITED_ENV), "0", "a wait that ended is not held against the game's own")
	var stuck: SavingBeat = SavingBeat.new(marks)
	shown.run.saving_most_s = 1.2
	check(not shown.run.play(), "Play waits for a save that does not end")
	await await_until(func() -> bool: return starts.size() == 2, 10.0, "the start after the longest wait")
	check(OS.get_environment(SavingMark.WAITED_ENV).to_int() >= 2, "the game is told how long the launcher waited")
	stuck.finish()
	OS.unset_environment(SavingMark.WAITED_ENV)
	shown.queue_free()


func refuses_plain_http(releases: String) -> void:
	var folder: String = releases.path_join("plain")
	write_config(folder, "http://127.0.0.1:9/release", "")
	check("plain http" in LauncherConfig.read(folder).problem, "launcher.cfg's plain http is refused")


func takes_app_config(releases: String) -> void:
	var resources: String = releases.path_join("Indemma.app/Contents/Resources")
	var root: String = releases.path_join("app-install")
	write_config(resources, "https://example.org/base", "")
	var launcher := LauncherRun.new(root, PLATFORM, false)
	check_eq(launcher.take_app_config(resources), "", "the app's launcher.cfg is placed in the install root")
	check_eq(LauncherConfig.read(root).base, "https://example.org/base", "the install root reads the app's sources")
	write_config(resources, "https://example.org/moved", "")
	check_eq(launcher.take_app_config(resources), "", "a changed app configuration replaces the placed one")
	check_eq(LauncherConfig.read(root).base, "https://example.org/moved", "the app's sources win")
	check_eq(launcher.take_app_config(releases.path_join("none")), "", "an app without launcher.cfg changes nothing")
	check_eq(LauncherConfig.read(root).base, "https://example.org/moved", "the placed one stays")
	check(not launcher.start_from_app(PackedStringArray()), "a launcher outside an app bundle runs in place")
	check_eq(LauncherWindow.handed_over(PackedStringArray(["--headless", LauncherWindow.WIPE_FLAG, "x"])),
		PackedStringArray([LauncherWindow.WIPE_FLAG]), "the installed launcher gets the wipe flags only")


func settled(launcher: LauncherRun) -> bool:
	return launcher.step not in [LauncherRun.Step.CHECKING, LauncherRun.Step.FETCHING, LauncherRun.Step.VERIFYING,
		LauncherRun.Step.RETRYING, LauncherRun.Step.SWITCHING]


func write_config(install: String, base: String, delta: String) -> void:
	DirAccess.make_dir_recursive_absolute(install)
	var config := ConfigFile.new()
	config.set_value(LauncherConfig.SECTION, "base", base)
	config.set_value(LauncherConfig.SECTION, "delta", delta)
	config.save(install.path_join(LauncherConfig.FILE))


func write_release(folder: String, release: String, base: String, files: Dictionary, lie_about: String = "",
		short_of: String = "", release_notes: String = "") -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var packs: Array[Dictionary] = []
	for name: String in files:
		var body: String = files[name]
		var file: String = {"engine": "indemma.x86_64", "launcher": "launcher.pck", "code": "indemma.pck"}.get(name,
			"packs/%s.pck" % name)
		var parts: Array[Dictionary] = [write_file(folder, file, body, name == lie_about)]
		if name == short_of:
			write_file(folder, file, body.left(body.length() / 2), false)
		if name == "engine":
			parts.append(write_file(folder, "launcher.x86_64", body, false))
		packs.append({"name": "engine-" + PLATFORM if name == "engine" else name, "version": "%s-%s" % [name, release],
			"file": file, "format": 1, "bytes": body.length(), "sha256": parts[0]["sha256"], "parts": parts})
	var data: Dictionary = {"schema": 1, "release": release, "platform": PLATFORM, "packs": packs}
	if not base.is_empty():
		data["base"] = base
	if not release_notes.is_empty():
		data["notes"] = release_notes
	var body: String = JSON.stringify(data)
	var name: String = LauncherPlan.MANIFEST if base.is_empty() else LauncherPlan.delta_manifest(PLATFORM)
	var text: FileAccess = FileAccess.open(folder.path_join(name), FileAccess.WRITE)
	text.store_string(body)
	text.close()
	var signature: FileAccess = FileAccess.open(folder.path_join(name + LauncherSignature.SUFFIX), FileAccess.WRITE)
	signature.store_buffer(LauncherSignature.sign(body.to_utf8_buffer(), key))
	signature.close()


## Writes one file of a release flat in `folder` and gives its part; `lie` writes other bytes than the sum names.
func write_file(folder: String, file: String, body: String, lie: bool) -> Dictionary:
	var path: String = folder.path_join(file.get_file())
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	out.store_string(body)
	out.close()
	var sha: String = LauncherInstaller.sha256_of(path)
	if lie:
		out = FileAccess.open(path, FileAccess.WRITE)
		out.store_string(body.reverse())
		out.close()
	return {"file": file, "bytes": body.length(), "sha256": sha}


func check_gpu_readings() -> void:
	const Monitor = preload("res://src/runtime/core/gpu_telemetry.gd")
	var sample: Dictionary = Monitor.reading("2026/12/20 12:00:01.000, 1, NVIDIA GPU, 1900, 9000, 95, 140.5, 65, 4096")
	check_eq(sample.get("index"), 1, "preserve GPU index")
	check_eq(sample.get("graphics_mhz"), 1900.0, "graphics clock")
	check_eq(sample.get("memory_mhz"), 9000.0, "memory clock")
	check_eq(sample.get("utilization_pct"), 95.0, "utilization")
	check_eq(sample.get("power_w"), 140.5, "power")
	check_eq(sample.get("temperature_c"), 65.0, "temperature")
	check_eq(sample.get("vram_mib"), 4096.0, "video memory")
	var partial: Dictionary = Monitor.reading("time, 0, GPU, 900, 600, 0, [N/A], 42, [N/A]")
	check(partial.has("power_w") and partial["power_w"] == null, "unsupported power remains unknown")
	check_eq(partial.get("utilization_pct"), 0.0, "zero utilization is valid")
	check(Monitor.reading("No devices were found").is_empty(), "ignore diagnostic lines")
