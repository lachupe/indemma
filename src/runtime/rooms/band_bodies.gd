class_name BandBodies
extends RefCounted
## Which body a band gets, and on how many workers (the native-bands experiment, 2026-10-09; RoomPlans):
## - the C++ body (native/band_body/, NativeBands: RoomBands.band_body() and SideKindBands line for line, with the ground
##   they read, GroundHeight.room_ground_at() and drawn_height()), behind a switch: `INDEMMA_NATIVE_BANDS=0|1` or
##   `--native-bands`, else "fast rooms" (on by default). GDScript's band_body() stays the fallback: a band whose kit's table lacked a piece
##   on the main thread is made again by it (RoomPlans.now(), BandSite.native_body()). The library is loaded here, at runtime
##   (GDExtensionManager), so a checkout whose .godot never listed it works alike. On by default with "fast rooms"
##   (FastRooms, 2026-10-10), so where it does not load (no .so, another OS, a web export: only Linux x86_64 is built)
##   the game goes on with GDScript quietly, and FastRooms' start line is the one line that says why (native_missing()).
##   INDEMMA_NATIVE_LIBRARY=res://... names another .gdextension to load (a test hook: a path that is not there is the
##   missing library, tests/native_fallback_smoke.gd).
## - the number of RoomPlans' workers, 1 to 3: `INDEMMA_PLAN_WORKERS=N` or `--plan-workers=N` (2 with fast rooms, else 1). Each
##   takes a batch of rooms; what of a plan is GDScript's (the floor's arrays, every body without the switch) still runs
##   one at a time under RoomPlans.lane (godot#124010); the C++ body never takes it.
## Main thread only. What it found is kept in Engine's meta (NATIVE_META), as FrameBudget keeps its one, so the library is
## asked for and its warning given once a process.

const LIBRARY: String = "res://native/band_body.gdextension"
## Another .gdextension to load instead of LIBRARY (the test hook in the header).
const LIBRARY_ENV: String = "INDEMMA_NATIVE_LIBRARY"
const NATIVE_ENV: String = "INDEMMA_NATIVE_BANDS"
const NATIVE_FLAG: String = "--native-bands"
const WORKERS_ENV: String = "INDEMMA_PLAN_WORKERS"
const WORKERS_FLAG: String = "--plan-workers="
const WORKERS_MOST: int = 3
## The workers "fast rooms" asks for: two (the fastest in tools/band_body_probe.gd --mode=throughput, 2026-10-10).
const FAST_WORKERS: int = 2
## Engine's meta the loaded NativeBands is kept under (false where it would not load).
const NATIVE_META: StringName = &"MumeNativeBands"
## Engine's meta that keeps why it would not load (native_missing()).
const MISSING_META: StringName = &"MumeNativeBandsMissing"

## Whether the switch asks for the C++ body: its own, or "fast rooms" (FastRooms) where its own says nothing.
static func native_wanted() -> bool:
	return FastRooms.part_on(NATIVE_ENV, NATIVE_FLAG)

## How many workers RoomPlans keeps busy, 1 to WORKERS_MOST: its own switch, else FAST_WORKERS with "fast rooms", else 1.
static func workers_wanted() -> int:
	var asked: String = OS.get_environment(WORKERS_ENV)
	for argument: String in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if argument.begins_with(WORKERS_FLAG):
			asked = argument.trim_prefix(WORKERS_FLAG)
	if not asked.is_valid_int():
		return FAST_WORKERS if FastRooms.wanted() else 1
	return clampi(int(asked), 1, WORKERS_MOST)

## The C++ body where the switch asks for it and the library loads; null otherwise (GDScript's body).
static func native_if_wanted() -> Object:
	return BandBodies.native() if BandBodies.native_wanted() else null

## The C++ body, loaded once a process; null where the library will not load (why: native_missing()).
static func native() -> Object:
	if Engine.has_meta(NATIVE_META):
		var kept: Variant = Engine.get_meta(NATIVE_META)
		return kept as Object if kept is Object else null
	var body: Object = BandBodies.load_native()
	Engine.set_meta(NATIVE_META, body if body != null else false)
	# Engine's meta is cleared only when Engine itself is deleted, after the extension has been unloaded, so a body
	# still kept there is unreferenced through freed code: the release build's "double free or corruption" at exit
	# (FIX.118). The root leaves the tree after every node's _exit_tree (the plans' workers joined), before that.
	var tree := Engine.get_main_loop() as SceneTree
	if body != null and tree != null and tree.root != null:
		var forget := Callable(BandBodies, &"forget_native")
		if not tree.root.tree_exiting.is_connected(forget):
			tree.root.tree_exiting.connect(forget, CONNECT_ONE_SHOT)
	return body

## Why native() came back null, in a few words for the start line; "" where it loaded or was not asked for yet.
static func native_missing() -> String:
	return str(Engine.get_meta(MISSING_META, ""))

## Forgets what native() found, so the next call asks again (a test that hides the library and gives it back; the
## root leaving the tree at quit, so the body is let go while its extension is still loaded).
static func forget_native() -> void:
	if Engine.has_meta(NATIVE_META):
		Engine.remove_meta(NATIVE_META)
	if Engine.has_meta(MISSING_META):
		Engine.remove_meta(MISSING_META)

## The library, or null with the reason kept (MISSING_META) and nothing printed: the default must not warn where the
## library is simply not there.
static func load_native() -> Object:
	var why: String = NativeLoader.load_library(LIBRARY, &"NativeBands", LIBRARY_ENV)
	var body: Object = null
	if why.is_empty():
		body = ClassDB.instantiate(&"NativeBands")
		if body == null:
			why = "NativeBands could not be made"
	if body != null:
		# C++ holds no kit name: its lists come from the GDScript consts (NativeBandConfig), and its band numbers are checked.
		var unfit: String = str(body.call(&"configure", NativeBandConfig.spec()))
		if not unfit.is_empty():
			why = "the native library does not fit the GDScript bands (%s); tools/build_native.sh builds it anew" % unfit
			body = null
	if not why.is_empty():
		Engine.set_meta(MISSING_META, why)
		return null
	print("native bands: %s" % str(body.call(&"version")))
	return body
