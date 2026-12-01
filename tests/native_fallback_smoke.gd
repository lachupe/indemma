# tier: fast
extends "res://tests/test_support.gd"

# Fast rooms on by default (FastRooms, 2026-10-10) where the native library is not there: the C++ band body falls back
# to GDScript's quietly -- no warning, no error, one start line that says why -- and the rest of fast rooms (two plan
# workers, the room data cache) stays on. The library is hidden through BandBodies' test hook (INDEMMA_NATIVE_LIBRARY
# naming a .gdextension that is not there), which takes the same path as a checkout without the .so. Also the bundle's
# switch: on with nothing said, off with INDEMMA_FAST_ROOMS=0, and a part's own switch winning over it. And where the
# library does load, that Engine's meta lets the body go when the root leaves the tree, while the extension is still
# loaded: kept there until Engine itself was deleted, it was unreferenced through freed code at exit, the release
# build's "double free or corruption" (FIX.118). No map.
#
#   ./run.sh --headless --script tests/native_fallback_smoke.gd

var failed: bool = false
var _noise := NativeNoise.new()

## Counts the warnings and errors that speak of the native library while it is hidden.
class NativeNoise extends Logger:
	var said: int = 0
	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if "native" in code or "native" in rationale or "gdextension" in code or "gdextension" in rationale:
			said += 1

func run() -> void:
	var names: PackedStringArray = [FastRooms.ENV, BandBodies.NATIVE_ENV, BandBodies.WORKERS_ENV, "INDEMMA_ROOM_DATA_CACHE",
		BandBodies.LIBRARY_ENV]
	var before: Dictionary[String, String] = {}
	for name: String in names:
		before[name] = OS.get_environment(name)
		OS.unset_environment(name)
	switches()
	hidden()
	let_go_at_quit()
	for name: String in names:
		if before[name].is_empty():
			OS.unset_environment(name)
		else:
			OS.set_environment(name, before[name])
	BandBodies.forget_native()
	print("native_fallback_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func switches() -> void:
	check(FastRooms.wanted() or FastRooms.has_flag(FastRooms.OFF_FLAG), "fast rooms is on with nothing said")
	for word: String in ["0", "off", "false"]:
		OS.set_environment(FastRooms.ENV, word)
		check(not FastRooms.wanted() and not BandBodies.native_wanted() and BandBodies.workers_wanted() == 1
			and not RoomDataCache.wanted(), "INDEMMA_FAST_ROOMS=%s switches every part off" % word)
	OS.set_environment(BandBodies.NATIVE_ENV, "1")
	check(BandBodies.native_wanted(), "a part's own switch wins over the bundle's off")
	OS.unset_environment(BandBodies.NATIVE_ENV)
	OS.set_environment(FastRooms.ENV, "1")
	OS.set_environment("INDEMMA_ROOM_DATA_CACHE", "0")
	check(FastRooms.wanted() and not RoomDataCache.wanted(), "and over the bundle's on")
	OS.unset_environment("INDEMMA_ROOM_DATA_CACHE")
	OS.unset_environment(FastRooms.ENV)

func hidden() -> void:
	if FastRooms.has_flag(FastRooms.OFF_FLAG):
		return
	OS.set_environment(BandBodies.LIBRARY_ENV, "res://native/not_built_here.gdextension")
	BandBodies.forget_native()
	Engine.remove_meta(FastRooms.SAID_META)
	OS.add_logger(_noise)
	var plans := RoomPlans.new()
	OS.remove_logger(_noise)
	check(BandBodies.native_wanted(), "the C++ body is asked for by default")
	check(plans.native == null, "the hidden library gives GDScript's body")
	check(BandBodies.native_missing().contains("not_built_here.gdextension is missing"),
		"and keeps why for the start line: %s" % BandBodies.native_missing())
	check(plans.workers == BandBodies.FAST_WORKERS and RoomDataCache.wanted(), "the workers and the cache stay on")
	check(_noise.said == 0, "no warning or error about it: %d" % _noise.said)
	check(Engine.has_meta(FastRooms.SAID_META), "the start line was printed")
	check(BandBodies.native() == null, "asked again, it does not try again")

## FIX.118: the loaded body is let go when the root leaves the tree (after every node's _exit_tree, before the
## extension is unloaded), not kept in Engine's meta until Engine is deleted. Skipped where the library is not built.
func let_go_at_quit() -> void:
	OS.unset_environment(BandBodies.LIBRARY_ENV)
	BandBodies.forget_native()
	var body: Object = BandBodies.native()
	if body == null:
		print("skipped: the native library did not load here (%s)" % BandBodies.native_missing())
		return
	var forget := Callable(BandBodies, &"forget_native")
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	check(root.tree_exiting.is_connected(forget), "the loaded body is let go when the root leaves the tree")
	var connections: int = root.tree_exiting.get_connections().filter(func(c: Dictionary) -> bool: return c["callable"] == forget).size()
	BandBodies.forget_native()
	BandBodies.native()
	check(root.tree_exiting.get_connections().filter(func(c: Dictionary) -> bool: return c["callable"] == forget).size() == connections,
		"asked for again, it is not connected twice")
	forget.call()
	check(not Engine.has_meta(BandBodies.NATIVE_META) and not Engine.has_meta(BandBodies.MISSING_META),
		"and then Engine's meta holds nothing of it")
