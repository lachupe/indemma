class_name LauncherRun
extends RefCounted

# The launcher's steps (FEAT.424), apart from its window so that tests/launcher_run_smoke.gd drives them headless:
#
#   CHECKING    the remote manifests are read and the plan made (LauncherInstaller)
#   FETCHING    file N of M is downloading; bytes so far of the plan's total (the growing part is measured live)
#   VERIFYING   a file's sha256 is being checked (`verifying_file`)
#   RETRYING    a download broke, or a host did not answer while nothing whole is installed: one automatic try more
#               after `retry_after_s`, then FAILED waits for a click (no endless retry: a player who is offline sees it
#               at once)
#   SWITCHING   every file arrived and checked; the verified files are switched in
#   AVAILABLE   "Update automatically" is off and the (signed) remote release has files to download: Update fetches
#               them (update()), Play starts the installed release; nothing is downloaded without that click
#   READY       the release is installed: Play starts the game. Also when the update server cannot be reached (no DNS,
#               no connection, no answer within LauncherHttpSource.ANSWER_MS, a server error; not a 404 delta) and a
#               whole install is there: `offline`, the installed release starts, nothing fetched or switched, no
#               automatic retry (the user, 2026-12-01: "the launcher should start without updates server being
#               available!"); check() again is one click ("Check again")
#   RESTARTING  the engine or the launcher itself changed: the new launcher is started and this one quits
#   STARTING    the game was started (in the install folder, as its working directory) and the launcher quits
#   FAILED      the install did not go through (`problem` says why): Retry; and Offline start when a whole earlier
#               install is there (`can_start_offline`): a download broke (also when the retry then found the remote
#               gone), a sum or signature was refused. `offline` with nothing installed: the remote unreachable
#
# While the release before the last switch is kept (.previous/, until the game started on the new one), Go back
# switches to it (installer.previous_release(), go_back()); the newer release is then held back until another is
# published.
#
# The game is the installed engine's executable, which loads the code pack named as itself (as play.sh runs it); its
# renderer is chosen as it is today (the graphics check is a later slice). The launcher is the same executable under
# the launcher pack's name (launcher.x86_64 loads launcher.pck: release templates refuse --main-pack), on the
# Compatibility renderer. Starting a process and quitting are Callables, so a test stubs them.

enum Step { CHECKING, FETCHING, VERIFYING, RETRYING, SWITCHING, AVAILABLE, READY, RESTARTING, SAVING, STARTING, FAILED }

## Set in the launcher it restarts, so that a second restart in a row is never asked (READY instead).
const RESTARTED_ENV: String = "INDEMMA_LAUNCHER_RESTARTED"
const CODE: String = "code"
const LAUNCHER_RENDERER: String = "gl_compatibility"
## The launcher's own settings beside the install (not the game's user folder, not in the manifest: they survive
## updates): [update] automatic.
const SETTINGS: String = "launcher-settings.cfg"
const MACOS_PLATFORM: String = "macos.universal"

const SAVING_POLL_S: float = 0.2

signal changed

var step: Step = Step.CHECKING
var root: String = ""
var platform: String = ""
var windows: bool = false
var config: LauncherConfig = null
var installer: LauncherInstaller = null
## (path: String, arguments: PackedStringArray, folder: String) -> int, the process id or -1: starts the program
## with `folder` as its working directory (start_in()).
var start_process: Callable = start_in
## Seconds before the one automatic retry.
var retry_after_s: float = 5.0
## () -> void: the launcher ends.
var quit: Callable = func() -> void: pass
## Why the last check failed.
var problem: String = ""
## The remote could not be reached in the last check (READY on the installed release, or FAILED with nothing installed).
var offline: bool = false
## The release installed (or being installed).
var release: String = ""
var fetch_index: int = 0
var fetch_count: int = 0
var bytes_total: int = 0
var bytes_before: int = 0
var current_part: String = ""
var current_bytes: int = 0
var disk_bytes_total: int = 0
var disk_bytes_before: int = 0
var current_disk_bytes: int = 0
## The program and arguments last started (the game or the launcher).
var started: PackedStringArray = []
## The file whose sha256 is being checked (VERIFYING).
var verifying_file: String = ""
## "Update automatically" (the user, 2026-12-01): on, a check installs what changed at once; off, it offers it
## (AVAILABLE). Saved in SETTINGS; on by default.
var automatic: bool = true
## What AVAILABLE offers: the release and its download size.
var available_release: String = ""
var available_bytes: int = 0
## The "What's new" text of the release on offer, being installed, or just installed (simple markdown); "" when the
## release carries none or nothing was fetched.
var notes: String = ""
var graphics: LauncherGraphics = null
var profile_gpu: bool = false
## The running check installs because "Update automatically" is on (not because Update was clicked).
var _automatic_run: bool = false
var checking: bool = false
var marker_path: String = UncleanExit.PATH
var unclean: Dictionary = {}
var pipeline_cache_dir: String = QuitExit.PIPELINE_CACHE_DIR
var saving_dir: String = SavingMark.DIR
var saving_most_s: float = SavingMark.WAIT_MOST_S


func _init(install_root: String, run_platform: String = this_platform(), on_windows: bool = OS.has_feature("windows")) -> void:
	root = install_root
	platform = run_platform
	windows = on_windows
	installer = LauncherInstaller.new(root)
	installer.fetching.connect(_on_fetching)
	installer.downloading.connect(_on_downloading)
	installer.switching.connect(_on_switching)
	installer.verifying.connect(_on_verifying)
	automatic = read_automatic(root)


func notice_unclean(alive: Callable = LauncherInstaller.process_named) -> Dictionary:
	unclean = UncleanExit.take(alive, marker_path)
	return unclean


func unclean_log() -> String:
	var path: String = str(unclean.get("log", ""))
	return path if not path.is_empty() and FileAccess.file_exists(path) else ""


static func this_platform() -> String:
	if OS.has_feature("macos"):
		return MACOS_PLATFORM
	return "%s.%s" % [OS.get_name().to_lower(), Engine.get_architecture_name()]


## Reads the configuration, brings the install up to the remote release and says what comes next.
func check() -> void:
	await _check(automatic, false)


## Downloads and installs the update AVAILABLE offered (the Update button).
func update() -> void:
	await _check(true, true)


## Whether updates install at once, as saved beside the install (on when nothing is saved).
static func read_automatic(install_root: String) -> bool:
	var settings := ConfigFile.new()
	if settings.load(install_root.path_join(SETTINGS)) != OK:
		return true
	return settings.get_value("update", "automatic", true) == true


## Sets and saves "Update automatically".
## Turned off while an automatic check downloads, it holds the update back at once: no further file, no switch;
## AVAILABLE then (the user: "Automatic updating should be togglable. right away on start"; the 2026-12-01 review, F7).
## An Update the player clicked goes on.
func set_automatic(on: bool) -> void:
	automatic = on
	installer.hold_back = not on and _automatic_run
	var settings := ConfigFile.new()
	settings.load(root.path_join(SETTINGS))
	settings.set_value("update", "automatic", on)
	DirAccess.make_dir_recursive_absolute(root)
	var err: Error = AtomicFile.write_text(root.path_join(SETTINGS), settings.encode_to_text())
	if err != OK:
		push_warning("launcher: %s could not be saved (%s)" % [SETTINGS, error_string(err)])


func _check(fetch_files: bool, clicked: bool) -> void:
	if checking:
		return
	checking = true
	await _run_check(fetch_files, clicked)
	_automatic_run = false
	checking = false


func _run_check(fetch_files: bool, clicked: bool) -> void:
	_automatic_run = fetch_files and not clicked
	installer.hold_back = false
	problem = ""
	offline = false
	fetch_index = 0
	fetch_count = 0
	bytes_total = 0
	bytes_before = 0
	current_part = ""
	current_bytes = 0
	disk_bytes_total = 0
	disk_bytes_before = 0
	current_disk_bytes = 0
	_go(Step.CHECKING)
	config = LauncherConfig.read(root)
	if not config.problem.is_empty():
		_fail(config.problem)
		return
	var whole: bool = can_start_offline()
	var result: LauncherInstaller.Result = await installer.install(config.base_source(), config.delta_source(),
		platform, windows, fetch_files, whole)
	if result.unreachable and whole:
		_ready_offline("; ".join(result.refused))
		return
	if not result.ok and result.broken:
		problem = "; ".join(result.refused)
		_go(Step.RETRYING)
		await _wait(retry_after_s)
		result = await installer.install(config.base_source(), config.delta_source(), platform, windows, fetch_files,
			can_start_offline())
	if result.plan != null and result.plan.held:
		var kept: ReleaseManifest = ReleaseManifest.read(root)
		notes = kept.notes if kept != null else ""
	elif result.plan != null:
		notes = result.plan.release_notes
	else:
		notes = ""
	if result.pending:
		available_release = str(result.plan.manifest.get("release", ""))
		available_bytes = result.plan.download_bytes()
		var installed_now: ReleaseManifest = ReleaseManifest.read(root)
		release = installed_now.release if installed_now != null else ""
		_go(Step.AVAILABLE)
		return
	if result.plan != null and result.plan.manifest.has("release"):
		release = str(result.plan.manifest["release"])
	if result.plan != null and result.plan.held:
		var installed: ReleaseManifest = ReleaseManifest.read(root)
		release = installed.release if installed != null else release
	if result.unreachable:
		offline = true
		_fail("the update server could not be reached: " + "; ".join(result.refused))
		return
	if not result.ok:
		_fail("; ".join(result.refused) if not result.refused.is_empty() else "the update did not go through")
		return
	if result.plan.restart and OS.get_environment(RESTARTED_ENV) != "1":
		restart()
		return
	_go(Step.READY)


func _ready_offline(why: String) -> void:
	offline = true
	problem = why
	var installed: ReleaseManifest = ReleaseManifest.read(root)
	release = installed.release if installed != null else ""
	notes = installed.notes if installed != null else ""
	_go(Step.READY)


func go_back() -> void:
	if checking:
		return
	var back: String = installer.go_back()
	if not back.is_empty():
		_fail(back)
		return
	var installed: ReleaseManifest = ReleaseManifest.read(root)
	release = installed.release if installed != null else ""
	notes = installed.notes if installed != null else ""
	if installer.went_back_restart and OS.get_environment(RESTARTED_ENV) != "1":
		restart()
		return
	_go(Step.READY)


## Starts `path` with `folder` as its working directory; the process id or -1. Godot's create_process keeps the
## launcher's own, so off Windows a shell changes it first; on Windows the launcher runs in its folder already (it is
## started by a double click there, or by the launcher it replaced).
static func start_in(path: String, arguments: PackedStringArray, folder: String) -> int:
	if OS.has_feature("windows"):
		return OS.create_process(path, arguments)
	# FIX.826: the game started from here writes no core dump, so a crash closes its window at once (the log keeps the
	# backtrace); INDEMMA_CORE_DUMPS=1 keeps the system's setting.
	var dumps: String = "" if OS.get_environment("INDEMMA_CORE_DUMPS") == "1" else "ulimit -c 0 2>/dev/null; "
	var through := PackedStringArray(["-c", dumps + "cd \"$0\" && exec \"$@\"", folder, path])
	through.append_array(arguments)
	return OS.create_process("/bin/sh", through)


## A whole install is there to start without the remote: an installed manifest naming this platform's engine and the
## code pack, and no switch broken half way.
func can_start_offline() -> bool:
	return not game_command().is_empty() and not FileAccess.file_exists(
		root.path_join(LauncherInstaller.WORK).path_join(LauncherInstaller.JOURNAL))


func bytes_done() -> int:
	if step not in [Step.FETCHING, Step.VERIFYING] or current_part.is_empty():
		return bytes_before
	return bytes_before + maxi(0, mini(installer.progress_in_file(), current_bytes))


func disk_bytes_done() -> int:
	if step not in [Step.FETCHING, Step.VERIFYING] or current_part.is_empty():
		return disk_bytes_before
	return disk_bytes_before + maxi(0, mini(installer.disk_progress_in_file(), current_disk_bytes))


func supports_display_choice() -> bool:
	return platform.begins_with("linux.")
func game_command() -> PackedStringArray:
	var installed: ReleaseManifest = ReleaseManifest.read(root)
	var code: ReleaseManifest.Entry = installed.entry(CODE) if installed != null else null
	if code == null:
		return PackedStringArray()
	var program: String = runner_of(_engine_file(installed), code.file)
	if not _installed(program, code.file):
		return PackedStringArray()
	var command := PackedStringArray([root.path_join(program)])
	if supports_display_choice() and graphics != null and graphics.display_driver != "auto":
		command.append_array(["--display-driver", graphics.display_driver])
	return command


## The installed launcher's command, on the Compatibility renderer: the engine's executable named after the launcher's
## pack (launcher.x86_64 for launcher.pck), an engine file. Empty when the install does not have it whole.
func launcher_command() -> PackedStringArray:
	var installed: ReleaseManifest = ReleaseManifest.read(root)
	var launcher: ReleaseManifest.Entry = installed.entry(LauncherPlan.LAUNCHER) if installed != null else null
	if launcher == null:
		return PackedStringArray()
	var program: String = runner_of(_engine_file(installed), launcher.file)
	if not _installed(program, launcher.file):
		return PackedStringArray()
	return PackedStringArray([root.path_join(program), "--rendering-method", LAUNCHER_RENDERER])


## The executable that runs `pack`: the engine's executable `engine` named as the pack (Godot loads the pack named as
## its executable): "indemma.x86_64" and "launcher.pck" give "launcher.x86_64". "" without an engine.
static func runner_of(engine: String, pack: String) -> String:
	if engine.is_empty() or pack.is_empty():
		return ""
	var named: String = pack.get_file().get_basename()
	var extension: String = engine.get_extension()
	return engine.get_base_dir().path_join(named + ("." + extension if not extension.is_empty() else ""))


func _installed(program: String, pack: String) -> bool:
	return not program.is_empty() and FileAccess.file_exists(root.path_join(program)) \
		and FileAccess.file_exists(root.path_join(pack))


func play() -> bool:
	if checking or step == Step.SAVING:
		return false
	if SavingMark.saving(saving_dir) > 0:
		_play_when_saved()
		return false
	return _play_now()


func _play_when_saved() -> void:
	var before: Step = step
	_go(Step.SAVING)
	var until: int = Time.get_ticks_msec() + int(saving_most_s * 1000.0)
	while SavingMark.saving(saving_dir) > 0 and Time.get_ticks_msec() < until:
		await _wait(SAVING_POLL_S)
	if step != Step.SAVING:
		return
	_go(before)
	_play_now()


func _play_now() -> bool:
	OS.unset_environment(RESTARTED_ENV)
	OS.unset_environment(LauncherGraphics.PREVIEW_ENV)
	OS.unset_environment(LauncherGraphics.AUTO_SKIP)
	if graphics != null:
		var unwritten: PackedStringArray = graphics.apply()
		if not graphics.skipped().is_empty():
			OS.set_environment(LauncherGraphics.AUTO_SKIP, graphics.skipped())
		if not unwritten.is_empty():
			installer.said.append("graphics settings not written: " + ", ".join(unwritten))
		elif not graphics.first_auto.is_empty():
			OS.set_environment(LauncherGraphics.PREVIEW_ENV, graphics.first_auto)
	var command: PackedStringArray = game_command()
	if profile_gpu and not command.is_empty():
		command.append_array(["--gpu-profile", "--", "--gpu-telemetry"])
	if not command.is_empty():
		_wait_for_pipeline_caches()
	if not _start(command, Step.STARTING, "the game"):
		return false
	quit.call()
	return true


func _wait_for_pipeline_caches() -> void:
	var writing: PackedStringArray = QuitExit.caches_being_written(pipeline_cache_dir)
	if writing.is_empty():
		return
	print("launcher: waiting for pipeline cache (%s)" % ", ".join(writing))
	var left: PackedStringArray = QuitExit.wait_for_pipeline_caches(
		writing, QuitExit.CACHE_WAIT_MOST_MS, QuitExit.CACHE_STILL_MS)
	if not left.is_empty():
		print("launcher: pipeline cache still not whole (%s)" % ", ".join(left))


func start_from_app(arguments: PackedStringArray) -> bool:
	if not LauncherInstaller.in_app_bundle():
		return false
	var problem_now: String = take_app_config(LauncherInstaller.app_resources())
	if not problem_now.is_empty():
		_fail(problem_now)
		return true
	var command: PackedStringArray = launcher_command()
	if command.is_empty():
		return false
	command.append_array(arguments)
	if not _start(command, Step.RESTARTING, "the installed launcher"):
		return true
	quit.call()
	return true


func take_app_config(resources: String) -> String:
	var bundled: String = resources.path_join(LauncherConfig.FILE)
	if not FileAccess.file_exists(bundled):
		return ""
	var text: String = FileAccess.get_file_as_string(bundled)
	var placed: String = root.path_join(LauncherConfig.FILE)
	if FileAccess.file_exists(placed) and FileAccess.get_file_as_string(placed) == text:
		return ""
	DirAccess.make_dir_recursive_absolute(root)
	var err: Error = AtomicFile.write_text(placed, text)
	if err != OK:
		return "%s could not be written (%s)" % [placed, error_string(err)]
	return ""


## Starts the newly installed launcher and ends this one.
func restart() -> bool:
	OS.set_environment(RESTARTED_ENV, "1")
	if not _start(launcher_command(), Step.RESTARTING, "the new launcher"):
		return false
	quit.call()
	return true


func _start(command: PackedStringArray, next: Step, what: String) -> bool:
	if command.is_empty():
		_fail("%s is not installed" % what)
		return false
	var pid: int = start_process.call(command[0], command.slice(1), root)
	if pid < 0:
		_fail("%s did not start (%s)" % [what, command[0]])
		return false
	started = command
	_go(next)
	return true


func _engine_file(installed: ReleaseManifest) -> String:
	for entry: ReleaseManifest.Entry in installed.entries:
		if entry.name != LauncherPlan.LAUNCHER and LauncherPlan.is_running_program(entry.name) \
				and LauncherPlan.is_for(entry.name, installed.platform, platform) and not entry.parts.is_empty():
			return entry.parts[0].file
	return ""


func _on_fetching(index: int, fetch: LauncherPlan.Fetch, part: String) -> void:
	bytes_before = 0 if index == 0 else bytes_before + current_bytes
	disk_bytes_before = 0 if index == 0 else disk_bytes_before + current_disk_bytes
	current_part = part
	current_bytes = fetch.download_size()
	current_disk_bytes = fetch.disk_size()
	fetch_index = index
	fetch_count = installer.current_plan.fetches.size()
	bytes_total = installer.current_plan.download_bytes()
	disk_bytes_total = installer.current_plan.disk_bytes()
	notes = installer.current_plan.release_notes
	_go(Step.FETCHING)


func _on_downloading() -> void:
	_go(Step.FETCHING)


func _on_verifying(file: String) -> void:
	verifying_file = file
	_go(Step.VERIFYING)


func _wait(seconds: float) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and seconds > 0.0:
		await tree.create_timer(seconds).timeout
	else:
		await LauncherSource.next_frame()


func _on_switching() -> void:
	bytes_before += current_bytes
	disk_bytes_before += current_disk_bytes
	current_part = ""
	_go(Step.SWITCHING)


func _fail(why: String) -> void:
	problem = why
	_go(Step.FAILED)


func _go(next: Step) -> void:
	if next != step:
		print("launcher: step %s" % Step.keys()[next])
	step = next
	changed.emit()
