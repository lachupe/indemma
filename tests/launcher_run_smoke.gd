# tier: fast
extends "res://tests/test_support.gd"

# The launcher's window and steps (FEAT.424) against release folders on disk (no network, no window, no process: the
# start of a program is stubbed). A fresh install from a launcher-only folder fetches every file, says file N of M with
# the bytes, and restarts the new launcher (its engine and launcher came new); the restarted one finds nothing to fetch
# and offers Play, which starts the installed engine with the installed code pack and quits. With the remote out of
# reach and an install there, Offline start is offered and starts the game; with no install, only Retry. A download with
# the wrong sha256 fails with Retry, and Retry once the release is right installs it. A game that does not start is a
# failure, not a quit. An unreachable remote is tried once more by itself (RETRYING), then waits for a click. A program
# starts in the install folder. The configuration is launcher.cfg in the install root; plain http there is refused.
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
	key = Crypto.new().generate_rsa(2048)
	OS.unset_environment(LauncherRun.RESTARTED_ENV)
	var releases: String = test_path("launcher-run-releases")
	var install: String = test_path("launcher-run-install")
	var base: String = releases.path_join("r1")
	write_release(base, "r1", "", {"engine": "engine one", "launcher": "launcher one", "code": "code one",
		"props": "props one"})
	write_config(install, base, releases.path_join("no-delta"))
	check_eq(LauncherRun.runner_of("indemma.exe", "launcher.pck"), "launcher.exe",
		"a pack's runner is the engine's executable named as the pack")
	check_eq(LauncherRun.runner_of("", "launcher.pck"), "", "none without an engine")
	await fresh_install(install)
	await offline(install, releases)
	await failure_then_retry(install, base, releases)
	await updates_on_a_click(install, base, releases)
	refuses_plain_http(releases)
	print("launcher_run_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func window(install: String) -> LauncherWindow:
	var scene: PackedScene = load(WINDOW)
	var shown: LauncherWindow = scene.instantiate()
	shown.auto_start = false
	shown.run = LauncherRun.new(install, PLATFORM, false)
	shown.run.installer.keys = [key]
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
	shown.run.changed.connect(func() -> void:
		if shown.run.step == LauncherRun.Step.FETCHING:
			seen.append(shown.step_text()))
	check_eq(shown.run.game_command(), PackedStringArray(), "nothing is installed before the first check")
	await shown.run.check()
	check_eq(seen.size(), 5, "each of the five files is said as it downloads")
	check(not seen.is_empty() and seen[0].begins_with("Downloading 1 of 5"), "file N of M: %s" % str(seen))
	check_eq(shown.run.bytes_done(), shown.run.bytes_total, "every byte counted")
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
	again.play_button.pressed.emit()
	check_eq(again.run.step, LauncherRun.Step.STARTING, "Play starts the game")
	check_eq(starts.back(), PackedStringArray([install.path_join("indemma.x86_64")]),
		"the installed engine, which loads the code pack named as itself")
	check_eq(quits, 2, "and the launcher quits")
	check_eq(folders.back(), install, "in the install folder")
	again.queue_free()
	OS.unset_environment(LauncherRun.RESTARTED_ENV)


func offline(install: String, releases: String) -> void:
	write_config(install, releases.path_join("unreachable"), "")
	var shown: LauncherWindow = window(install)
	var steps: Array[LauncherRun.Step] = []
	shown.run.changed.connect(func() -> void: steps.append(shown.run.step))
	await shown.run.check()
	check(shown.run.step == LauncherRun.Step.FAILED and shown.run.offline, "an unreachable remote is said")
	check_eq(steps.count(LauncherRun.Step.RETRYING), 1, "after one try more by itself, no more")
	check(shown.offline_button.visible and shown.retry_button.visible and not shown.play_button.visible,
		"Offline start and Retry are offered when an install is there")
	shown.offline_button.pressed.emit()
	check_eq(shown.run.step, LauncherRun.Step.STARTING, "Offline start starts the installed game")
	check_eq(starts.back(), PackedStringArray([install.path_join("indemma.x86_64")]), "the same command as Play")
	shown.queue_free()

	var empty: String = test_path("launcher-run-empty")
	write_config(empty, releases.path_join("unreachable"), "")
	var nothing: LauncherWindow = window(empty)
	await nothing.run.check()
	check(nothing.run.offline and nothing.retry_button.visible and not nothing.offline_button.visible,
		"with no install only Retry is offered")
	nothing.queue_free()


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
	DirAccess.remove_absolute(unsigned.path_join(LauncherPlan.MANIFEST + LauncherSignature.SUFFIX))
	write_config(install, base, unsigned)
	await off.run.check()
	check(off.run.step == LauncherRun.Step.FAILED and "not signed" in off.run.problem,
		"off: an unsigned update is refused, never offered")
	off.run.set_automatic(true)
	off.queue_free()


func refuses_plain_http(releases: String) -> void:
	var folder: String = releases.path_join("plain")
	write_config(folder, "http://127.0.0.1:9/release", "")
	check("plain http" in LauncherConfig.read(folder).problem, "launcher.cfg's plain http is refused")


func settled(launcher: LauncherRun) -> bool:
	return launcher.step not in [LauncherRun.Step.CHECKING, LauncherRun.Step.FETCHING, LauncherRun.Step.VERIFYING,
		LauncherRun.Step.RETRYING, LauncherRun.Step.SWITCHING]


func write_config(install: String, base: String, delta: String) -> void:
	DirAccess.make_dir_recursive_absolute(install)
	var config := ConfigFile.new()
	config.set_value(LauncherConfig.SECTION, "base", base)
	config.set_value(LauncherConfig.SECTION, "delta", delta)
	config.save(install.path_join(LauncherConfig.FILE))


## A release folder: the files flat and the manifest; "engine" is this platform's executable and the launcher's copy
## of it, "launcher" the launcher's pack, "code" the code pack. `lie_about` names a pack whose file does not match its
## sha256.
func write_release(folder: String, release: String, base: String, files: Dictionary, lie_about: String = "") -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var packs: Array[Dictionary] = []
	for name: String in files:
		var body: String = files[name]
		var file: String = {"engine": "indemma.x86_64", "launcher": "launcher.pck", "code": "indemma.pck"}.get(name,
			"packs/%s.pck" % name)
		var parts: Array[Dictionary] = [write_file(folder, file, body, name == lie_about)]
		if name == "engine":
			parts.append(write_file(folder, "launcher.x86_64", body, false))
		packs.append({"name": "engine-" + PLATFORM if name == "engine" else name, "version": "%s-%s" % [name, release],
			"file": file, "format": 1, "bytes": body.length(), "sha256": parts[0]["sha256"], "parts": parts})
	var data: Dictionary = {"schema": 1, "release": release, "platform": PLATFORM, "packs": packs}
	if not base.is_empty():
		data["base"] = base
	var body: String = JSON.stringify(data)
	var text: FileAccess = FileAccess.open(folder.path_join(LauncherPlan.MANIFEST), FileAccess.WRITE)
	text.store_string(body)
	text.close()
	var signature: FileAccess = FileAccess.open(folder.path_join(LauncherPlan.MANIFEST + LauncherSignature.SUFFIX),
		FileAccess.WRITE)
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
