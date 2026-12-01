class_name Prof
extends RefCounted
## Tracy zones for the profiling runs (docs/manual/profiling.md). Off unless the process starts with INDEMMA_TRACY=1 and
## tools/build_tracy.sh built native/tracy/bin/libmume_tracy.so; off, each call is one check of a static int, and the
## library is never loaded. On, it loads MumeTracy (native/tracy/, a developer build: not in the game's export, not in
## the native cache) and marks a frame after each SceneTree frame.
##
## begin(name) ... end(name) nest per thread. end(name) closes the innermost open zone of that name and any zone left open
## inside it, and nothing where none of that name is open, so a function with early returns needs no end on each path.
## Zones come from FrameBudget's scopes (every per-frame owner), LayoutPipeline's load stages (the game's map load and the
## bake's Godot steps), StartupMonitor's steps (as messages) and the few places that call it directly.
##
## The library is loaded here, not through NativeLoader (src/runtime/core): this runs in the bake's steps as well, which
## may not name src/runtime/ (tests/test_folder_split.py), and it is a profiling tool, not a twin with a GDScript body.

const LIBRARY: String = "res://native/tracy/mume_tracy.gdextension"
const NATIVE_CLASS: StringName = &"MumeTracy"
const ENV: String = "INDEMMA_TRACY"

## 0 not decided yet, 1 on, -1 off.
static var _state: int = 0
static var _tracy: RefCounted = null
static var _lock := Mutex.new()

## Whether zones are recorded in this process (decided once, on the first call from any thread).
static func on() -> bool:
	if _state == 0:
		_start()
	return _state > 0

static func begin(name: String, text: String = "", source: String = "") -> void:
	if _state < 0 or (_state == 0 and not on()):
		return
	_tracy.call(&"zone_begin", name, source, text)

static func end(name: String = "") -> void:
	if _state > 0:
		_tracy.call(&"zone_end", name)

## A line on Tracy's timeline (a load step starting, a room id).
static func message(text: String) -> void:
	if _state < 0 or (_state == 0 and not on()):
		return
	_tracy.call(&"message", text)

## A value over time, as a plot named `name`.
static func plot(name: String, value: float) -> void:
	if _state < 0 or (_state == 0 and not on()):
		return
	_tracy.call(&"plot", name, value)

static func _start() -> void:
	_lock.lock()
	if _state != 0:
		_lock.unlock()
		return
	var wanted: String = OS.get_environment(ENV).to_lower()
	if wanted not in ["1", "on", "true", "yes"]:
		_state = -1
		_lock.unlock()
		return
	var why: String = _load()
	if not why.is_empty():
		_state = -1
		_lock.unlock()
		print("tracy: off (%s)" % why)
		return
	_tracy = ClassDB.instantiate(&"MumeTracy")   # a literal: the reach check reads it (tests/test_godot_reach.py)
	_state = 1
	_lock.unlock()
	print("tracy: on; connect tracy-capture or the viewer (port %s)" % (OS.get_environment("TRACY_PORT") if OS.has_environment("TRACY_PORT") else "8086"))
	_mark_frames()

static func _load() -> String:
	if not (OS.has_feature("linux") and OS.has_feature("x86_64")) or OS.has_feature("web"):
		return "the Tracy library is built for Linux x86_64 only"
	if ClassDB.class_exists(NATIVE_CLASS):
		return ""
	if not FileAccess.file_exists(LIBRARY) or not FileAccess.file_exists("res://native/tracy/bin/libmume_tracy.so"):
		return "native/tracy/bin/libmume_tracy.so is missing: tools/build_tracy.sh builds it"
	var status: GDExtensionManager.LoadStatus = GDExtensionManager.load_extension(LIBRARY)
	if status != GDExtensionManager.LOAD_STATUS_OK and status != GDExtensionManager.LOAD_STATUS_ALREADY_LOADED:
		return "%s did not load, status %d" % [LIBRARY, status]
	if not ClassDB.class_exists(NATIVE_CLASS):
		return "%s loaded without %s" % [LIBRARY, NATIVE_CLASS]
	return ""

## A frame mark after each frame of the main loop (headless runs too: the SceneTree's frame, not the renderer's draw).
static func _mark_frames() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and not tree.process_frame.is_connected(_frame):
		tree.process_frame.connect(_frame)

static func _frame() -> void:
	_tracy.call(&"frame_mark")
