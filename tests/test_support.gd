extends SceneTree

# The first script this one loads, so that it is the oldest one alive at exit (FIX.165; src/runtime/core/script_keeper.gd).
const ScriptKeeper = preload("res://src/runtime/core/script_keeper.gd")

# The base of every test script: a test starts with `extends "res://tests/test_support.gd"` where it
# would say `extends SceneTree`, and its check() counts itself (`checks_run += 1`, its first line).
#
# A test fails, and the process exits 1, when at exit any of these holds:
#   - its `failed` member is true (the usual `check()` sets it),
#   - its `failures` member is non-zero or non-empty,
#   - a SCRIPT ERROR was logged while it ran, which includes a failed assert() and a runtime
#     load() of a script that does not parse,
#   - no check ran (`checks_run` is 0): a run() that returned early, or never ran; a test with nothing to
#     check on purpose (a pack not installed) calls skip(),
#   - a wait through await_until() ran out, or the watchdog's deadline passed (below),
#   - a node under the root (the explorer) holds an overlay read from the user's live data/world_overlay.json
#     (_live_overlay_held(), looked for between frames: the root is gone by _finalize()). The tests read the shipped layers, or a fixture
#     under tests/fixtures/ over them (tests/map_source.gd): the live file changes as the user edits the map, and a
#     number frozen against it drifts (the user's decision, 2026-10-01).
# _finalize() applies this after everything else, so no later quit(0) can undo a failure (quit()
# does not stop a SceneTree script, and the last quit() of a frame sets the exit code). A plain
# ERROR (push_error) does not fail a test by itself, since code under test may report errors on
# purpose; a check that fails must set `failed`. A test script that does not parse, or preloads
# one that does not, exits 1 without running.
#
# Nothing here waits for ever:
#   - A test without an _initialize() of its own has its run() called (the default _initialize() below):
#     a probe without one sat idle for 83 minutes.
#   - The watchdog: once `deadline_seconds` of real time have passed since the process started, the test
#     fails and quits. It defaults to a little under run.sh's timeout (INDEMMA_TIMEOUT), so a test left
#     idle -- a coroutine it awaits ended by a SCRIPT ERROR, a signal that never comes -- says so and exits
#     through _finalize() instead of being killed without a word; a test may set it lower in its
#     _initialize(). It is checked between frames (this script's _process(): a test overriding _process()
#     must call super()), so a main thread blocked for good, or an exit that hangs joining a thread, is left
#     to run.sh's timeout, which stays.
#   - await_until() waits for a condition for at most so many seconds.
#
# A test ends by end_test(code), not quit(code). Run alone the two are the same. Under tests/shared_runner.gd, which
# runs many fast tests in one Godot (TODO T.13: the project's scripts compile once instead of once a test), end_test()
# ends this test only: the runner calls _finalize() itself, takes the verdict, clears the root and puts the next
# test's script on the same SceneTree. A test that calls quit() still works there, but ends the runner's process,
# and tests/run_all.sh starts it again for the tests after it.

## The user's live overlay, which no test reads (the header). OverlaySchema.GAME_OVERLAY is the one definition; it is read
## here once more as LIVE_OVERLAY, the name the guard checks.
const LIVE_OVERLAY: String = OverlaySchema.GAME_OVERLAY

## How many checks ran: the first line of every test's check() counts it here.
var checks_run: int = 0
## The real seconds, from the process's start, the test may run before the watchdog fails it and quits; 0 or less
## for none.
var deadline_seconds: float = _default_deadline()
var _script_errors: ScriptErrors = _watch_script_errors()
## Set by a test to fail on an engine "Error calling from signal" too (ScriptErrors.signal_errors), which is a plain
## ERROR and would otherwise pass.
var fail_on_signal_errors: bool = false
## What test_support itself found wrong: a wait run out, the deadline passed.
var _support_failures: PackedStringArray = []
var _skipped: bool = false
var _deadline_passed: bool = false
var _ended_by_script_error: bool = false
var _live_overlay_found: bool = false
## When this test began, by Time.get_ticks_msec(): the process's start when run alone, later under the shared runner.
var _started_msec: int = Time.get_ticks_msec()
## The engine meta the shared runner (tests/shared_runner.gd) is under while it runs tests; absent when a test runs
## alone.
const RUNNER_META: StringName = &"indemma_shared_runner"
## No test runs the system's ping to MUME (FEAT.465, LinkQuality.NO_PING_ENV): set as the test is made, before any
## _initialize() of its own.
var _no_ping: bool = _keep_ping_off()

func _keep_ping_off() -> bool:
	OS.set_environment("INDEMMA_NO_PING", "1")
	return true

## Counts SCRIPT ERRORs, from any thread, while the test runs.
class ScriptErrors extends Logger:
	var count: int = 0
	## Engine errors of a signal's call that failed ("Error calling from signal ..."): a connection to a callable
	## that no longer fits, always a bug. Counted apart; a test that sets fail_on_signal_errors fails on them.
	var signal_errors: int = 0

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			count += 1
		elif code.begins_with("Error calling from signal") or rationale.begins_with("Error calling from signal"):
			signal_errors += 1
		# A failed check of a test, whichever copy of check() it is (push_error("FAIL: " + message)): one plain line,
		# `FAILED CHECK: <message>`, that ./run.sh --quiet and tools/quick_gate.sh show (T2; push_error stays).
		for text: String in [rationale, code]:
			if text.begins_with("FAIL: "):
				print("FAILED CHECK: " + text.substr(6))
				break

func _watch_script_errors() -> ScriptErrors:
	var errors := ScriptErrors.new()
	OS.add_logger(errors)
	return errors

## Which bake of the world the test reads, "release" (data/world) or "quick" (docs/tasks/archive/height-field/tests.md: the
## height-field invariant checks run on both). `-- --bake=quick` points MUME_WORLD_FINE at the quick bake that
## tools/height_quick_world.sh keeps (quick_world_dir()): every bake file is read from that folder (BakeFolder: a bake
## is one folder, its story too). Set before the test's own _initialize(), since a member's initializer runs first. A
## MUME_WORLD_FINE given from outside names its bake's mode.
var bake_mode: String = _choose_bake()
## Why the bake asked for cannot be read: the quick bake missing, or not current (FIX.373: a quick bake left from older
## code, whose plates still said `r` for `rim`, was read when its remake had failed, and the test stopped on a KeyError
## deep in the shape checks). "" when it can. A test fails on it at exit whatever it did; bake_ready() ends it at once.
var bake_refused: String = _refuse_stale_bake()

func _choose_bake() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--bake=quick":
			OS.set_environment(BakeFolder.WORLD_FINE_ENV, quick_world_dir())
	if BakeFolder.trial().is_empty():
		return "release"
	var info: Variant = BakeFolder.read_world()
	var surface: Variant = (info as Dictionary).get("surface", {}) if info is Dictionary else {}
	return str((surface as Dictionary).get("mode", "release")) if surface is Dictionary else "release"

func _refuse_stale_bake() -> String:
	if not OS.get_cmdline_user_args().has("--bake=quick"):
		return ""
	var dir: String = quick_world_dir()
	var why: String = ""
	if not FileAccess.file_exists(dir.path_join("world.json")):
		why = "no quick bake in %s (tools/height_quick_world.sh makes it)" % dir
	elif not quick_world_current():
		why = "the quick bake in %s is not current: it was made by other bake code or from another map (tools/height_quick_world.sh makes it again)" % dir
	if not why.is_empty():
		_support_failures.append("--bake=quick: " + why)
		printerr("test_support: FAILED: --bake=quick: " + why)
	return why

## The quick bake's folder: $MUME_QUICK_WORLD, else the common git directory's height-quick-world/ (shared by every
## worktree; tools/height_quick_world.sh's default).
static func quick_world_dir() -> String:
	var dir: String = OS.get_environment("MUME_QUICK_WORLD")
	if dir.is_empty():
		var output: Array = []
		OS.execute("git", ["rev-parse", "--path-format=absolute", "--git-common-dir"], output)
		dir = (str(output[0]) if not output.is_empty() else "").strip_edges().path_join("height-quick-world")
	return dir

## Whether the quick bake is current: its stamp is the one this tree's bake code and map would make
## (tools/height_quick_world.sh --check, about 5 s).
static func quick_world_current() -> bool:
	return OS.execute("bash", [ProjectSettings.globalize_path("res://tools/height_quick_world.sh"), "--check"], []) == 0

## For a test that reads a bake: false, and the test ended (end_test(1)), when the bake asked for cannot be read
## (bake_refused); the caller returns. Its first step, so that nothing is measured on a stale bake.
func bake_ready() -> bool:
	if bake_refused.is_empty():
		return true
	end_test(1)
	return false

## A little under run.sh's own timeout (INDEMMA_TIMEOUT, 900 s by default; 0 for none), so that the watchdog speaks
## first: 30 s less, or a tenth less for a short one.
static func _default_deadline() -> float:
	var given: String = OS.get_environment("INDEMMA_TIMEOUT")
	var limit: float = given.to_float() if given.is_valid_float() else 900.0
	if limit <= 0.0:
		return 0.0
	return maxf(limit - 30.0, limit * 0.9)

## A test without an _initialize() of its own runs its run(), so that it cannot sit idle.
func _initialize() -> void:
	# A test run parses each map once for the process (LayoutPipeline.shared_parse()).
	OS.set_environment("INDEMMA_SHARE_PARSE", "1")
	if has_method("run"):
		call_deferred("run")

## The watchdog (the header).
func _process(_delta: float) -> bool:
	if deadline_seconds > 0.0 and not _deadline_passed and Time.get_ticks_msec() - _started_msec > deadline_seconds * 1000.0:
		_deadline_passed = true
		_support_failures.append("the watchdog's deadline of %d s passed" % int(deadline_seconds))
		printerr("test_support: FAILED: the test was still running after %d s (deadline_seconds); it is stopped"
			% int(deadline_seconds))
		end_test(1)
	if _script_errors.count > 0 and not _ended_by_script_error:
		_ended_by_script_error = true
		printerr("test_support: FAILED: a SCRIPT ERROR (above) ended the test")
		end_test(1)
	_refuse_live_overlay()
	return false

## The file a node under the root read its overlay from where that is the user's live one, by any spelling of its
## path; "" where none did. Such a node is the explorer (`overlay`, a MapOverlay, whose `sources` are the files it
## was read from), found by its members so that this script names no class of the game.
func _live_overlay_held() -> String:
	if root == null:
		return ""
	var live: String = ProjectSettings.globalize_path(LIVE_OVERLAY).simplify_path()
	for node: Node in root.get_children():
		var held: Variant = node.get("overlay")
		if not held is Object or not is_instance_valid(held):
			continue
		var sources: Variant = (held as Object).get("sources")
		if not sources is Array:
			continue
		for source: Variant in sources:
			var path: String = str(source)
			if path.is_relative_path():
				path = "res://" + path.trim_prefix("./")
			if ProjectSettings.globalize_path(path).simplify_path() == live:
				return str(source)
	return ""

## Fails the test, once, where its explorer read the user's live overlay.
func _refuse_live_overlay() -> void:
	if _live_overlay_found:
		return
	var found: String = _live_overlay_held()
	if found.is_empty():
		return
	_live_overlay_found = true
	_support_failures.append("the test loaded the user's live overlay (%s)" % found)
	printerr("test_support: FAILED: the test loaded the user's live overlay (%s). A test reads the shipped layers (MapSource.OVERLAY, MapSource.layers()) or a fixture over them (MapSource.fixture())." % found)

## Awaits frames until `condition` holds, for at most `seconds` of real time, and says whether it held. When the time
## runs out first the test fails (at exit, naming `what`) and quit(1) is asked: the caller returns.
func await_until(condition: Callable, seconds: float, what: String = "a wait") -> bool:
	var limit: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() >= limit:
			_support_failures.append("%s did not end within %s s" % [what, seconds])
			printerr("test_support: FAILED: %s did not end within %s s" % [what, seconds])
			end_test(1)
			return false
		await process_frame
	return true

## Waits, by the clock, until `condition` holds, a frame at a time, and says whether it came to hold within `seconds`;
## unlike await_until() it does not end the test. For a wait on the window's rooms (MapWindow.drawn_whole()): a count
## of frames is no bound for it, since a room built in steps waits for a worker thread (RoomPlans) and headless frames
## pass a thousand a second.
func await_frames_until(condition: Callable, seconds: float = 120.0) -> bool:
	var limit: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() >= limit:
			return false
		await process_frame
	return true

## An OfflineLink that plays a session not attached: is_open() and is_driving() answer false, as a bare MumeLink does
## (the smokes that only feed a reader or the app by link.receive() and want no session behind it).
static func detached_link() -> OfflineLink:
	var link := OfflineLink.new()
	link.attached = false
	link.driving = false
	return link

## The shared check of a test (T4; it replaces the copies each smoke carried): counts itself, and on a failed condition
## sets the test's `failed` (the member its script declares; a test without one still fails, through the support's own
## list) and push_errors "FAIL: <message>", which the plain `FAILED CHECK: <message>` line of the log comes from (T2).
## Nothing is printed for a check that holds.
## The space that holds `room` itself (FEAT.83, docs/tasks/archive/space-model/DESIGN.md 3.3: a test names a space by a room
## of it, never by its id; docs/tasks/archive/space-model/rekey-map.tsv's `room` column names one for every space laid out):
## `room` a key (`mume:<id>`, `fp:<fingerprint>`) or a map id; &"" where no space holds it.
static func space_holding(layout: MapLayout, room: String) -> StringName:
	var id: String = room
	if not layout.rooms.has(id):
		id = SpaceNesting.resolve_key(layout, room)
		if id.is_empty() and layout._catalogue_ref != null and layout._catalogue_ref.get_ref() != null:
			id = (layout._catalogue_ref.get_ref() as MapCatalogue).room_of_key(room)
	return layout.space_of(id) if layout.rooms.has(id) else &""

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		if "failed" in self:
			set(&"failed", true)
		else:
			_support_failures.append("a check failed: " + message)
		push_error("FAIL: " + message)

## check(), for two values that should be equal (==, so 1 and 1.0 are); a failure names both.
func check_eq(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s (got %s, expected %s)" % [message, var_to_str(actual), var_to_str(expected)])

## Waits `frames` process frames (3 by default); a test that needs another count passes it.
func settle(frames: int = 3) -> void:
	for i: int in range(frames):
		await process_frame

const _MAP_SOURCE = preload("res://tests/map_source.gd")

## The map the smokes read, `-- --map=PATH` (MapSource.require()); "" where none was given or it is not there, and
## then the test has failed and ended (check, end_test(1)): the caller returns on "".
func real_map_path() -> String:
	var path: String = _MAP_SOURCE.require()
	if path.is_empty():
		check(false, "A map is needed: -- --map=/path/to/arda.xml")
		end_test(1)
	return path

## The real map read into a MapCatalogue, or null where none was given or it did not read (the test has then failed and
## ended, as real_map_path()): the caller returns on null.
func load_real_map() -> MapCatalogue:
	var path: String = real_map_path()
	if path.is_empty():
		return null
	var map := MapCatalogue.new()
	if not map.load_map(path):
		check(false, "The map reads: " + map.error)
		end_test(1)
		return null
	return map

## A MapCatalogue of made-up rooms: `rooms` maps a room id (a string of digits) to {"cell": Vector3i, "terrain": String
## ("FIELD"), "name": String ("Room <id>"), "exits": {direction: target id}}. Each exit is a plain open one, as the
## smokes' own add_room() and link() made them.
func made_up_catalogue(rooms: Dictionary) -> MapCatalogue:
	var map := MapCatalogue.new()
	for id: String in rooms:
		var given: Dictionary = rooms[id]
		var cell: Vector3i = given.get("cell", Vector3i.ZERO)
		map.index_room({"room_id": id, "server_id": str(1000 + int(id)), "name": str(given.get("name", "Room " + id)),
			"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [str(given.get("terrain", "FIELD"))]}, "exits": {}})
	for id: String in rooms:
		var exits: Dictionary = (rooms[id] as Dictionary).get("exits", {})
		for direction: String in exits:
			map.rooms[id]["exits"][direction] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [str(exits[direction])]}
	return map

## MMapper.Map.Position for room `id` of `map`, as the core backend sends it: the room's MUME id (`serverId`), which alone
## places the body (ADR 0169). A room the map gives no MUME id (958 in the store's 2026-11-25 export) gets a stand-in id the test
## registers in the map's lookup (MapCatalogue.server_ids) only, never in the room itself, so no key of the room changes.
static func position_at(map: MapCatalogue, id: String, name: String = "test") -> Dictionary:
	var server: String = str(map.rooms[id].get("server_id", "")) if map != null and map.rooms.has(id) else ""
	if server.is_empty() and map != null and map.rooms.has(id):
		server = str(STAND_IN_SERVER_ID + int(id))
		map.server_ids[server] = id
	return {"serverId": int(server), "name": name} if not server.is_empty() else {"name": name}

## Where position_at()'s stand-in ids start: above any id MUME gives a room of the export.
const STAND_IN_SERVER_ID: int = 4200000000

## The machine's load over the last minute (Linux: /proc/loadavg's first number), or -1 where it cannot be read (off
## Linux). The LINE is read: /proc reports no length, so FileAccess.get_as_text() gives "" for it, and
## reach_preload_smoke's copy read -1 on every machine until 2026-10-08. A test whose budget is by the wall clock
## reads this to stretch it, or to say what it was measured under.
static func machine_load() -> float:
	var file := FileAccess.open("/proc/loadavg", FileAccess.READ)
	if file == null:
		return -1.0
	var minute: String = file.get_line().get_slice(" ", 0)
	file.close()
	return minute.to_float() if minute.is_valid_float() else -1.0

## The 1-minute load at or under which the machine counts as idle for a check by the clock (machine_busy()), this test's own
## threads included: INDEMMA_IDLE_LOAD in the environment, else 5 (the ThinkPad sat at 2-3.5 with one test running and
## nothing else, 2026-10-15). tests/run_all.sh waits for the same before it starts a test whose tiers.txt line says
## `idle`.
const IDLE_LOAD: float = 5.0
static func idle_load() -> float:
	var given: String = OS.get_environment("INDEMMA_IDLE_LOAD")
	return given.to_float() if given.is_valid_float() else IDLE_LOAD

## Why the machine is too busy for a check by the clock, or "" when it is idle (FEAT.37, the user, 2026-10-15: timing
## tests must not run under high load; they run nightly on an idle machine): the 1-minute load over idle_load(), or
## another Godot running (a process whose name begins with "godot", any case, but this one and tools/godot_slot.sh,
## which only waits: another session's test, an import, the user's game). Where the load cannot be read (off Linux)
## only the Godots count.
static func machine_busy() -> String:
	var why: PackedStringArray = []
	var load: float = machine_load()
	if load > idle_load():
		why.append("load %.1f, over %.1f" % [load, idle_load()])
	var others: int = 0
	var own: String = str(OS.get_process_id())
	for pid: String in DirAccess.get_directories_at("/proc"):
		if pid == own or not pid.is_valid_int():
			continue
		var file := FileAccess.open("/proc/%s/comm" % pid, FileAccess.READ)
		if file != null:
			var name: String = file.get_line().to_lower()
			others += int(name.begins_with("godot") and not name.begins_with("godot_slot"))
			file.close()
	if others > 0:
		why.append("%d other Godot process%s" % [others, "" if others == 1 else "es"])
	return ", ".join(why)

## A check by the clock: never a failure (the user, 2026-10-21: "a timing/load check prints a warning"). Over its limit it
## prints "WARNING: slow: <message>", or "SKIPPED: machine busy (load X, ...): <message>" on a busy machine (machine_busy());
## within it, "  timing ok: <message>". A failure of a test is a rule broken, not a slow machine.
var timings_skipped: int = 0
var timings_slow: int = 0
func timing_check(condition: bool, message: String) -> void:
	var why: String = machine_busy()
	if not why.is_empty():
		timings_skipped += 1
		print("  SKIPPED: machine busy (%s): %s" % [why, message])
		return
	if condition:
		print("  timing ok: " + message)
	else:
		timings_slow += 1
		print("  WARNING: slow: " + message)

## Ends the test with `code`: quit(code) when it runs alone; under the shared runner, the end of this test only (the
## runner then calls _finalize()). As quit(), it does not stop the caller, which returns.
func mem(stage: String) -> void:
	ProcessMemory.ledger("test." + stage)

func end_test(code: int = 0) -> void:
	mem("end")
	if Engine.has_meta(RUNNER_META):
		(Engine.get_meta(RUNNER_META) as Object).call(&"test_finished", code)
	else:
		quit(code)

## "Fast rooms" (FastRooms: the C++ band body, two plan workers, the room data cache) is on by default, in the game and
## in every test, the data-heavy ones above all (the user, 2026-10-10). A test that needs GDScript's path -- one that
## pins its behaviour, or times itself against budgets set without fast rooms -- calls this first in its run(), before
## it builds anything: INDEMMA_FAST_ROOMS=0 for the rest of the test, put back as it was at _finalize() (the shared
## runner's next test gets the default again). A part's own switch in the environment still wins, as in the game.
func fast_rooms_off() -> void:
	if _fast_rooms_before == null:
		_fast_rooms_before = OS.get_environment("INDEMMA_FAST_ROOMS")
	OS.set_environment("INDEMMA_FAST_ROOMS", "0")

var _fast_rooms_before: Variant = null

## Ends a test that has nothing to check here on purpose (a pack not installed): it passes with no check run. Quits
## 0; the caller returns.
func skip(reason: String) -> void:
	_skipped = true
	print("skipped: " + reason)
	end_test(0)

## The binary twin (WorldPack, FEAT.519) of a world-pack JSON file a test wrote at `path` (NAME.json or NAME.json.gz): the file the
## game's readers read in its place. The game's twins are bake/godot_variant.py's; a test's made-up file gets Godot's own encoding of
## what the JSON parses to, which tests/world_pack_twins_smoke.gd holds to the same bytes. Returns the twin's path (beside `path`: a
## test_path() folder removes it with the rest).
static func shipped_include(name: String) -> InputProfile:
	var layer := InputProfile.new()
	layer.name = "include:" + name
	layer.read_text(FileAccess.get_file_as_string(ConfigTree.new().include_path(name)), name + ".txt")
	return layer

static func write_twin(path: String) -> String:
	var twin: String = WorldPack.twin_of(path)
	var file := FileAccess.open_compressed(twin, FileAccess.WRITE, FileAccess.COMPRESSION_DEFLATE)
	file.store_var(JsonFile.read(path))
	file.close()
	WorldPack.forget()
	return twin

## A path under user:// that is this run's alone: "name.ext" becomes "user://name-<pid>.ext". Every test run shares
## one user:// (run.sh: ~/.local/share/indemma-tests), and several sessions run the suite at once, so a test that
## writes a fixed path there shares it with another copy of itself: one wipes or overwrites what the other reads
## (key_layers_smoke, 2026-10-01). A test names every file or folder it writes through this, or with
## OS.get_process_id() in the name; tests/test_user_paths.py fails a fixed one. What is named here is removed when
## the test ends, a folder with everything in it.
func test_path(name: String) -> String:
	var extension: String = name.get_extension()
	var path: String = "user://%s-%d%s" % [name.get_basename() if not extension.is_empty() else name, OS.get_process_id(),
		"." + extension if not extension.is_empty() else ""]
	if path not in _test_paths:
		_test_paths.append(path)
	return path

var _test_paths: PackedStringArray = []

static func _remove_path(path: String) -> void:
	if DirAccess.dir_exists_absolute(path):
		for name: String in DirAccess.get_directories_at(path):
			_remove_path(path.path_join(name))
		for name: String in DirAccess.get_files_at(path):
			DirAccess.remove_absolute(path.path_join(name))
		DirAccess.remove_absolute(path)
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func _finalize() -> void:
	OS.remove_logger(_script_errors)
	# What MaterialLibrary holds for good in play (twins, a material per shader, the figures' scenes) is let go of, as
	# the game does leaving (MapExplorer._exit_tree()): run_all.sh's count of what is alive at exit is of leaks only.
	MaterialLibrary.clear()
	# Every loaded script held until the engine's exit has cleared them all (FIX.165: Godot 4.7.2's walk over the scripts
	# at exit stops early when it frees a script's base that was loaded just before it, and leaves every older one with
	# its static caches).
	# Not in the shared runner, which calls this after each test and holds them itself as it ends.
	if not Engine.has_meta(RUNNER_META):
		ScriptKeeper.hold_loaded()
	if _fast_rooms_before != null:
		if str(_fast_rooms_before).is_empty():
			OS.unset_environment("INDEMMA_FAST_ROOMS")
		else:
			OS.set_environment("INDEMMA_FAST_ROOMS", str(_fast_rooms_before))
	for path: String in _test_paths:
		_remove_path(path)
	var reasons: PackedStringArray = []
	if get("failed"):
		reasons.append("failed is set")
	if get("failures"):
		reasons.append("failures: %s" % str(get("failures")))
	if _script_errors.count > 0:
		reasons.append("%d SCRIPT ERROR(s)" % _script_errors.count)
	if fail_on_signal_errors and _script_errors.signal_errors > 0:
		reasons.append("%d error(s) calling from a signal" % _script_errors.signal_errors)
	reasons.append_array(_support_failures)
	if checks_run == 0 and not _skipped:
		reasons.append("no check ran")
	if not reasons.is_empty():
		printerr("test_support: FAIL, exit 1 (%s; %d checks ran)" % [", ".join(reasons), checks_run])
		end_test(1)
	else:
		# How many checks a passing test ran, so that a run can be held against an earlier one: a test whose input
		# changed may pass on fewer checks than it did.
		print("test_support: ok, %d checks ran" % checks_run)
