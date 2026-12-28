# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var _noise := NativeNoise.new()

class NativeNoise extends Logger:
	var said: int = 0
	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if "native" in code or "native" in rationale or "gdextension" in code or "gdextension" in rationale:
			said += 1

func run() -> void:
	var names: PackedStringArray = [FastRooms.ENV, BandBodies.NATIVE_ENV, BandBodies.WORKERS_ENV, "INDEMMA_ROOM_DATA_CACHE",
		BandBodies.LIBRARY_ENV, RoomOccupantsFloor.NATIVE_ENV]
	var before: Dictionary[String, String] = {}
	for name: String in names:
		before[name] = OS.get_environment(name)
		OS.unset_environment(name)
	switches()
	hidden()
	clearance_fallback()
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
		check(not FastRooms.wanted() and not BandBodies.native_wanted() and BandBodies.workers_wanted() == 1,
			"INDEMMA_FAST_ROOMS=%s switches every part off" % word)
	OS.set_environment(BandBodies.NATIVE_ENV, "1")
	check(BandBodies.native_wanted(), "a part's own switch wins over the bundle's off")
	OS.unset_environment(BandBodies.NATIVE_ENV)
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
	check(BandBodies.native_wanted(), "the library is asked for by default")
	check(BandBodies.native_if_wanted() == null, "the hidden library leaves the unpacking to GDScript")
	check(BandBodies.native_missing().contains("not_built_here.gdextension is missing"),
		"and keeps why for the start line: %s" % BandBodies.native_missing())
	check(plans.workers == BandBodies.FAST_WORKERS, "the workers stay on")
	check(_noise.said == 0, "no warning or error about it: %d" % _noise.said)
	check(Engine.has_meta(FastRooms.SAID_META), "the start line was printed")
	check(BandBodies.native() == null, "asked again, it does not try again")

func clearance_fallback() -> void:
	OS.set_environment(BandBodies.LIBRARY_ENV, "res://native/not_built_here.gdextension")
	BandBodies.forget_native()
	var occ := RoomOccupants.new()
	occ.obstacles.append(Vector3(0, 0, 1))
	occ.doors = {"west": Vector3(6, 0, 0)}
	var points: Array[Vector3] = [Vector3.ZERO, Vector3(6, 0, 0), Vector3(3, 0, 0)]
	var unavailable := RoomOccupantsFloor.FloorPass.new(occ, points)
	check(not unavailable.filtered and unavailable.points == points, "unavailable library keeps script candidates")
	BandBodies.forget_native()
	Engine.set_meta(BandBodies.NATIVE_META, RefCounted.new())
	var older := RoomOccupantsFloor.FloorPass.new(occ, points)
	check(not older.filtered and older.points == points, "library without crowd filtering keeps script candidates")
	BandBodies.forget_native()
	OS.unset_environment(BandBodies.LIBRARY_ENV)
	OS.set_environment(RoomOccupantsFloor.NATIVE_ENV, "0")
	var disabled := RoomOccupantsFloor.FloorPass.new(occ, points)
	check(not disabled.filtered and disabled.points == points, "crowd filtering can be disabled independently")
	OS.unset_environment(RoomOccupantsFloor.NATIVE_ENV)
	var body: Object = BandBodies.native_if_wanted()
	if body != null and body.has_method(&"crowd_clearance"):
		var active := RoomOccupantsFloor.FloorPass.new(occ, points)
		check(active.filtered and active.points == [points[2]], "enabled by default on a capable library")
	for pass_here: RoomOccupantsFloor.FloorPass in [unavailable, older, disabled]:
		check(not RoomOccupantsFloor.clear_floor(occ, points[0], pass_here)
			and not RoomOccupantsFloor.clear_floor(occ, points[1], pass_here)
			and RoomOccupantsFloor.clear_floor(occ, points[2], pass_here), "fallback checks props and doors")
	occ.free()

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
