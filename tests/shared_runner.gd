extends SceneTree

# The first script this one loads, so that it is the oldest one alive at exit (FIX.165; src/runtime/core/script_keeper.gd).
const ScriptKeeper = preload("res://src/runtime/core/script_keeper.gd")

# Runs many tests in one Godot (TODO T.13). A fast test spends most of its few seconds having the project's scripts
# compiled; here they are compiled once for all of them.
#
#   ./run.sh --headless --script tests/shared_runner.gd -- --tests=FILE [--map=...]
#
# FILE names one test a line (name_smoke). Each test's script is put on this SceneTree in turn (set_script), its
# _initialize() called, and the runner waits until the test calls end_test() (tests/test_support.gd), then calls its
# _finalize() and takes the verdict: failed where the test ended with a non-zero code or _finalize() found a failure.
# Between tests the root's children are freed, and what a Godot of its own starts with is put back (TODO T.15: drain(),
# reset_window(), reset_statics()): the timers run out, time, the frames' pacing, the window, the input, STATICS.
# Each test's output lies between two lines on stdout,
#
#   @@shared begin NAME
#   @@shared end NAME CODE SECONDS OBJECTS ERRORS LATE RSS
#
# (OBJECTS: the objects alive after it, less those alive before it; ERRORS: the engine's plain ERROR lines from its
# begin to its end, which fail nothing and are counted for the results line; LATE: the SCRIPT ERRORs logged after its
# verdict, below; RSS: the process's resident MB after it, and past SHARED_RSS_CAP_MB, or SHARED_TIME_CAP_S seconds since its start, the runner ends cleanly between two tests, for run_all.sh to start it again), which tests/run_all.sh splits into the test's log and its results line.
#
# A SCRIPT ERROR after the verdict fails the test (2026-10-08). The test's own count (tests/test_support.gd) stops at
# its _finalize(); what it left behind then still runs while the root's children are freed and the timers run out
# (drain()): a timer's or a tween's lambda calling a node freed meanwhile ("Attempt to call function '<anonymous
# lambda>' on a null instance"). skill_slots_smoke printed 13 of those on every run and passed. They are the test's,
# or the game's under it (a callback that outlives its node does so in play too, when a panel is freed with a timer
# pending), so the runner counts them from the verdict to the end line and turns a passing test's code to 1, saying so
# in the test's log. A test that calls quit() instead of end_test() ends this process: its end line is
# missing, and run_all.sh takes the process's exit code for it and starts the runner again for the tests after it. A
# test whose script does not load fails with code 1. A test still running after its deadline (TEST_DEADLINE seconds,
# 300 by default) is left as it is and fails with code 124 TIMEOUT; its coroutines may still wake later.

const META: StringName = &"indemma_shared_runner"
const WORLD_HOLDER: String = "res://tests/readonly_world.gd"
const DRAIN_SECONDS: float = 5.0
const DRAIN_SCALE: float = 50.0
const WARM_USER: PackedStringArray = ["cache", "shader_cache", "vulkan", "sync", "logs"]
## The project's static variables that are the process's memory or a switch a test may turn, put back between tests
## as the runner found them (T.15, second step): script -> its static vars. A Godot of its own starts each empty or at
## its default. Not the caches of meshes, materials and rules (made the same again, so harmless to keep, and what makes
## the shared Godot quick). KeeperRoles.known_roles is what MUME answered a keeper as: after place_trade_smoke's
## landlord answered a shop list, keeper_card_smoke's landlord was a shopkeeper and lost his inn's Price.
## tests/test_shared_statics.py holds that each names a static var its script declares (cache_dir and accent_look had
## moved to other scripts and mume_link's two were gone, so three were put back nowhere until 2026-11-05). ladybirds: a profile loaded sets it.
const STATICS: Dictionary = {
	"res://src/runtime/world/keeper_roles.gd": ["known_roles"],
	"res://src/runtime/rooms/map_room_view.gd": ["listed_openings"],
	"res://tools/found_gd/layout/space_rules_load.gd": ["cache_dir"],
	"res://src/runtime/session/spider_comfort.gd": ["ladybirds"],
	"res://src/runtime/world/instance_surround.gd": ["threaded"],
	"res://src/runtime/rooms/prop_tooltip.gd": ["show_scenery"],
	"res://src/runtime/rooms/rock_mass.gd": ["forced"],
	"res://src/runtime/world/exit_lines.gd": ["shown"],
	"res://src/runtime/rooms/prop_looks.gd": ["accent_look"],
	"res://tools/found_gd/ways/way_rules.gd": ["_rules", "shell_given", "shell_rooms"],
}

## Counts what the engine logs, from any thread, for the test that is running: the runner's own count, which goes on
## after the test's (test_support.gd's ScriptErrors) has stopped at its _finalize().
class Errors extends Logger:
	var script_errors: int = 0
	var plain_errors: int = 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			script_errors += 1
		elif error_type == ERROR_TYPE_ERROR:
			plain_errors += 1

class Driver extends RefCounted:
	var tree: SceneTree
	var errors: Errors = Errors.new()
	var names: PackedStringArray = []
	## The window as the runner found it, put back after every test: many tests set the root's size.
	var root_size: Vector2i
	var root_scale: float = 1.0
	var root_scale_size: Vector2i
	var root_scale_mode: Window.ContentScaleMode
	var root_scale_aspect: Window.ContentScaleAspect
	var root_metas: PackedStringArray = []
	var root_resized: Array[Callable] = []

	## The engine's pacing as the runner found it, put back after every test (T.15, second step). A headless Godot
	## sleeps OS.low_processor_usage_mode_sleep_usec (6900 by default) between frames, so its frames come at about
	## 145 a second; ground_model_fixture_smoke sets it to 0 for speed, and every test after it then ran its frames
	## unpaced, a millisecond or less each. A test that waits so many frames for something eased in real time saw it
	## only partly done: eye_height's camera still on its way up into the troll's head (1.874), unit_frame's hit
	## points barely drained (0.95).
	var sleep_usec: int
	var low_processor: bool
	var max_fps: int
	var physics_ticks: int
	var physics_steps: int
	var mouse_mode: Input.MouseMode

	func keep_window() -> void:
		sleep_usec = OS.low_processor_usage_mode_sleep_usec
		low_processor = OS.low_processor_usage_mode
		max_fps = Engine.max_fps
		physics_ticks = Engine.physics_ticks_per_second
		physics_steps = Engine.max_physics_steps_per_frame
		mouse_mode = Input.mouse_mode
		root_size = tree.root.size
		root_scale = tree.root.content_scale_factor
		root_scale_size = tree.root.content_scale_size
		root_scale_mode = tree.root.content_scale_mode
		root_scale_aspect = tree.root.content_scale_aspect
		root_metas = PackedStringArray(tree.root.get_meta_list().map(func(name: StringName) -> String: return String(name)))
		root_resized.assign(tree.root.get_signal_connection_list(&"size_changed").map(func(link: Dictionary) -> Callable: return link["callable"]))

	## The window and the input as a Godot of its own starts with them: the root's size and scale, no mouse button
	## or key held (a test that pressed one through Input.parse_input_event and never let go).
	func reset_window() -> void:
		OS.low_processor_usage_mode_sleep_usec = sleep_usec
		OS.low_processor_usage_mode = low_processor
		Engine.max_fps = max_fps
		Engine.physics_ticks_per_second = physics_ticks
		Engine.max_physics_steps_per_frame = physics_steps
		if Input.mouse_mode != mouse_mode:
			Input.mouse_mode = mouse_mode
		tree.paused = false
		for link: Dictionary in tree.root.get_signal_connection_list(&"size_changed"):
			if not root_resized.has(link["callable"]):
				tree.root.size_changed.disconnect(link["callable"])
		for name: StringName in tree.root.get_meta_list():
			if not String(name) in root_metas:
				tree.root.remove_meta(name)
		tree.root.size = root_size
		tree.root.content_scale_factor = root_scale
		tree.root.content_scale_size = root_scale_size
		tree.root.content_scale_mode = root_scale_mode
		tree.root.content_scale_aspect = root_scale_aspect
		# Every button the mask holds, the wheel's too: a test that turns the wheel with a press alone (room_card_smoke's
		# wheel_at()) leaves its bit in Input.get_mouse_button_mask(), and the hover card, which waits while a button
		# is held, then never came up in hover_card_smoke after it.
		for button: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_WHEEL_UP,
				MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT, MOUSE_BUTTON_XBUTTON1,
				MOUSE_BUTTON_XBUTTON2]:
			if Input.get_mouse_button_mask() & (1 << (button - 1)):
				var release := InputEventMouseButton.new()
				release.button_index = button
				release.pressed = false
				Input.parse_input_event(release)
		for action: StringName in InputMap.get_actions():
			if Input.is_action_pressed(action):
				Input.action_release(action)
		# The pointer back in the window's corner, where a Godot of its own has it: the last test's last motion left
		# the root's mouse position wherever that test pointed (over a figure, a card's row), and a test that hovers
		# or clicks without moving first found it there.
		var home := InputEventMouseMotion.new()
		home.position = Vector2.ZERO
		home.global_position = Vector2.ZERO
		Input.parse_input_event(home)
		Input.flush_buffered_events()
	## STATICS' values as the runner found them: [script, name, value].
	var statics: Array[Array] = []

	func keep_statics() -> void:
		for path: String in STATICS:
			var script: Script = load(path) as Script
			if script == null:
				printerr("shared_runner: %s does not load; its statics are not put back" % path)
				continue
			for name: String in STATICS[path]:
				var value: Variant = script.get(name)
				statics.append([script, name, value.duplicate(true) if value is Dictionary or value is Array else value])

	func reset_statics() -> void:
		for entry: Array in statics:
			var script: Script = entry[0]
			var value: Variant = entry[2]
			if script.get(entry[1]) != value:
				script.set(entry[1], value.duplicate(true) if value is Dictionary or value is Array else value)

	func reset_user() -> void:
		if OS.get_environment("INDEMMA_OWN_USER") != "1":
			return
		var top: DirAccess = DirAccess.open("user://")
		if top == null:
			return
		for name: String in top.get_files():
			top.remove(name)
		for name: String in top.get_directories():
			if name not in WARM_USER:
				remove_tree(top, name)

	static func remove_tree(parent: DirAccess, name: String) -> void:
		if parent.is_link(name):
			parent.remove(name)
			return
		var here: DirAccess = DirAccess.open(parent.get_current_dir().path_join(name))
		if here != null:
			for file: String in here.get_files():
				here.remove(file)
			for folder: String in here.get_directories():
				remove_tree(here, folder)
		parent.remove(name)

	var _ended: bool = false
	var _code: int = 0

	## Called by test_support.end_test(): the test asked to end. The first code a test gives stands, unless a later
	## one says it failed.
	func test_finished(code: int) -> void:
		if not _ended or code != 0:
			_code = code if not _ended else maxi(_code, code)
		_ended = true

	## What a test leaves running on the tree itself, which freeing the root's children does not end (TODO T.15): its
	## SceneTreeTimers and tree tweens fire later, in the next test, with arguments freed meanwhile ("Error calling
	## from signal 'timeout' ... corpse_gone", "Lambda capture at index 1 was freed"), and what it connected to the
	## tree's own signals goes on being called. The tree cannot list its timers, so time runs DRAIN_SCALE times as fast
	## until DRAIN_SECONDS of game time have passed (the game's timers are a few seconds: a corpse lingers 1.8 s); what
	## fires meanwhile is no test's, and its lines go to no test's log. Faster is worse: at 1000 times the frames'
	## deltas stayed large into the next test, whose timers then ran out at once (rooster_death, xp_floor). Then every
	## connection to the tree's signals is taken off but the runner's own. SHARED_RUNNER_SCALE and SHARED_RUNNER_DRAIN
	## override the two for a trial.
	func drain() -> void:
		var scale: float = DRAIN_SCALE
		if OS.get_environment("SHARED_RUNNER_SCALE").is_valid_float():
			scale = OS.get_environment("SHARED_RUNNER_SCALE").to_float()
		Engine.time_scale = scale
		var passed: float = 0.0
		var frames: int = 0
		var seconds: float = DRAIN_SECONDS
		if OS.get_environment("SHARED_RUNNER_DRAIN").is_valid_float():
			seconds = OS.get_environment("SHARED_RUNNER_DRAIN").to_float()
		while passed < seconds and frames < 20000:
			var before: int = Time.get_ticks_usec()
			await tree.process_frame
			passed += (Time.get_ticks_usec() - before) / 1000000.0 * scale
			frames += 1
		# As a Godot of its own starts: a test that ended inside the game's hit-stop (Engine.time_scale low until a
		# timer puts it back) would leave the next one's time crawling.
		Engine.time_scale = 1.0
		reset_window()
		reset_statics()
		reset_user()
		for entry: Dictionary in tree.get_signal_list():
			var signal_name: StringName = entry["name"]
			for connection: Dictionary in tree.get_signal_connection_list(signal_name):
				var callable: Callable = connection["callable"]
				if callable.get_object() == self:
					continue
				if tree.is_connected(signal_name, callable):
					tree.disconnect(signal_name, callable)
		# The frame in which time went back to 1 was stepped at DRAIN_SCALE: a test started in it saw its first
		# delta DRAIN_SCALE times as long (0.345 s for 0.007). The next test starts a frame later.
		await tree.process_frame
		await tree.process_frame

	func run_all() -> void:
		var deadline: float = 300.0
		var given: String = OS.get_environment("TEST_DEADLINE")
		if given.is_valid_float():
			deadline = given.to_float()
		var worst: int = 0
		var cap_mb: int = 0
		var cap_given: String = OS.get_environment("SHARED_RSS_CAP_MB")
		if cap_given.is_valid_int():
			cap_mb = cap_given.to_int()
		var time_cap_s: float = 0.0
		var time_given: String = OS.get_environment("SHARED_TIME_CAP_S")
		if time_given.is_valid_float():
			time_cap_s = time_given.to_float()
		var began_msec: int = Time.get_ticks_msec()
		var done: int = 0
		for name: String in names:
			var code: int = await run_one(name, deadline)
			worst = maxi(worst, 1 if code != 0 else 0)
			done += 1
			if done < names.size() and cap_mb > 0 and int(ProcessMemory.read()["rss_mb"]) > cap_mb:
				print("@@shared restart rss over %d MB after %s" % [cap_mb, name])
				worst = 0
				break
			if done < names.size() and time_cap_s > 0.0 and (Time.get_ticks_msec() - began_msec) / 1000.0 > time_cap_s:
				print("@@shared restart %d s passed after %s" % [int(time_cap_s), name])
				worst = 0
				break
		Engine.remove_meta(META)
		OS.remove_logger(errors)
		if ResourceLoader.has_cached(WORLD_HOLDER):
			(load(WORLD_HOLDER) as Script).call(&"release")
		ScriptKeeper.hold_loaded()
		tree.set_script(null)
		tree.quit(worst)

	func run_one(name: String, deadline: float) -> int:
		var started: int = Time.get_ticks_msec()
		var objects_before: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
		print("@@shared begin %s" % name)
		var plain_before: int = errors.plain_errors
		_ended = false
		_code = 0
		var code: int = 0
		var path: String = "res://tests/%s.gd" % name
		var script: Script = load(path) as Script if ResourceLoader.exists(path) else null
		if script == null or not script.can_instantiate():
			printerr("shared_runner: %s does not load" % path)
			code = 1
		else:
			tree.set_script(script)
			if tree.has_method(&"_initialize"):
				tree.call(&"_initialize")
			var limit: int = started + int(deadline * 1000.0)
			while not _ended and Time.get_ticks_msec() < limit:
				await tree.process_frame
			if not _ended:
				printerr("shared_runner: %s still running after %d s; left as it is" % [name, int(deadline)])
				code = 124
			else:
				# What a quit() would let happen before the process ended: the rest of this frame and the next.
				await tree.process_frame
				await tree.process_frame
				var asked: int = _code
				_ended = false
				_code = 0
				if tree.has_method(&"_finalize"):
					tree.call(&"_finalize")
				code = asked if asked != 0 else _code
		# From here on the test's own count has stopped (the header).
		var script_before: int = errors.script_errors
		# The root's children go first, the test's script after them, as when a Godot of its own quits: process_frame
		# comes before the nodes' _process, so a node queued to be freed runs one more frame, and a callable it was
		# given that is a lambda of the test (hud.bind_bars(..., func() -> bool: return playing)) is called in it. With
		# the script already off the tree that lambda's instance was gone: skill_slots_smoke's bars logged 13 "Attempt
		# to call function '<anonymous lambda>' on a null instance" a run (action_buttons.gd:312, target_bar.gd:651,
		# order_bar.gd:407), the runner's doing and not the game's.
		for child: Node in tree.root.get_children():
			child.queue_free()
		await tree.process_frame
		await tree.process_frame
		tree.set_script(null)
		await drain()
		var objects: int = int(Performance.get_monitor(Performance.OBJECT_COUNT)) - objects_before
		var late: int = errors.script_errors - script_before
		if late > 0:
			printerr("shared_runner: FAIL: %d SCRIPT ERROR(s) after %s's verdict, while the root was cleared and its timers ran out (above)"
				% [late, name])
			if code == 0:
				code = 1
		print("@@shared end %s %d %.1f %d %d %d %d" % [name, code, (Time.get_ticks_msec() - started) / 1000.0, objects,
			errors.plain_errors - plain_before, late, int(ProcessMemory.read()["rss_mb"])])
		return code

func _initialize() -> void:
	var file: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--tests="):
			file = argument.trim_prefix("--tests=")
	var driver := Driver.new()
	driver.tree = self
	if not file.is_empty() and FileAccess.file_exists(file):
		for line: String in FileAccess.get_file_as_string(file).split("\n", false):
			if not line.strip_edges().is_empty():
				driver.names.append(line.strip_edges())
	if driver.names.is_empty():
		printerr("shared_runner: no tests named (--tests=FILE, one name a line)")
		quit(2)
		return
	driver.keep_window()
	driver.keep_statics()
	OS.add_logger(driver.errors)
	Engine.set_meta(META, driver)
	driver.run_all.call_deferred()
