class_name BandBodies
extends RefCounted
const LapSpy_band_bodies = preload("res://tools/lap_spy.gd")
## The native library (native/band_body/, NativeBands: the room tiles' mesh arrays unpacked in C++, RoomFill) and the
## number of RoomPlans' workers:
## - the library is behind a switch: `INDEMMA_NATIVE_BANDS=0|1` or `--native-bands`, else "fast rooms" (on by default).
##   GDScript unpacks the same arrays without it. It is loaded here, at runtime (GDExtensionManager), so a checkout whose
##   .godot never listed it works alike; where it does not load (no .so, another OS, a web export: only Linux x86_64 is
##   built) the game goes on with GDScript quietly, and FastRooms' start line is the one line that says why
##   (native_missing()). INDEMMA_NATIVE_LIBRARY=res://... names another .gdextension to load (a test hook: a path that is
##   not there is the missing library, tests/native_fallback_smoke.gd).
## - the workers, 1 to 3: `INDEMMA_PLAN_WORKERS=N` or `--plan-workers=N` (2 with fast rooms, else 1). Each takes a batch
##   of rooms; the laned jobs of a plan still run one at a time under RoomPlans.lane (godot#124010).
## Main thread only. What it found is kept in Engine's meta (NATIVE_META), as FrameBudget keeps its one, so the library is
## asked for and its warning given once a process.

const LIBRARY: String = NativeLoader.BANDS
## Another .gdextension to load instead of LIBRARY (the test hook in the header).
const LIBRARY_ENV: String = NativeLoader.BANDS_ENV
const NATIVE_ENV: String = "INDEMMA_NATIVE_BANDS"
const NATIVE_FLAG: String = "--native-bands"
const WORKERS_ENV: String = "INDEMMA_PLAN_WORKERS"
const WORKERS_FLAG: String = "--plan-workers="
const WORKERS_MOST: int = 3
## The workers "fast rooms" asks for: two (the fastest in the 2026-10-10 throughput probe).
const FAST_WORKERS: int = 2
## Engine's meta the loaded NativeBands is kept under (false where it would not load).
const NATIVE_META: StringName = &"MumeNativeBands"
## Engine's meta that keeps why it would not load (native_missing()).
const MISSING_META: StringName = &"MumeNativeBandsMissing"

## Whether the switch asks for the library: its own, or "fast rooms" (FastRooms) where its own says nothing.
static func native_wanted() -> bool:
	LapSpy_band_bodies.lap("band_bodies:33")
	return FastRooms.part_on(NATIVE_ENV, NATIVE_FLAG)

## How many workers RoomPlans keeps busy, 1 to WORKERS_MOST: its own switch, else FAST_WORKERS with "fast rooms", else 1.
static func workers_wanted() -> int:
	LapSpy_band_bodies.lap("band_bodies:37")
	var asked: String = OS.get_environment(WORKERS_ENV)
	LapSpy_band_bodies.lap("band_bodies:38")
	for argument: String in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		LapSpy_band_bodies.lap("band_bodies:39")
		if argument.begins_with(WORKERS_FLAG):
			LapSpy_band_bodies.lap("band_bodies:40")
			asked = argument.trim_prefix(WORKERS_FLAG)
	LapSpy_band_bodies.lap("band_bodies:41")
	if not asked.is_valid_int():
		LapSpy_band_bodies.lap("band_bodies:42")
		return FAST_WORKERS if FastRooms.wanted() else 1
	LapSpy_band_bodies.lap("band_bodies:43")
	return clampi(int(asked), 1, WORKERS_MOST)

## The library's NativeBands where the switch asks for it and it loads; null otherwise (GDScript unpacks).
static func native_if_wanted() -> Object:
	LapSpy_band_bodies.lap("band_bodies:47")
	return BandBodies.native() if BandBodies.native_wanted() else null

## The library's NativeBands, loaded once a process; null where the library will not load (why: native_missing()).
static func native() -> Object:
	LapSpy_band_bodies.lap("band_bodies:51")
	if Engine.has_meta(NATIVE_META):
		LapSpy_band_bodies.lap("band_bodies:52")
		var kept: Variant = Engine.get_meta(NATIVE_META)
		LapSpy_band_bodies.lap("band_bodies:53")
		return kept as Object if kept is Object else null
	LapSpy_band_bodies.lap("band_bodies:54")
	var body: Object = BandBodies.load_native()
	LapSpy_band_bodies.lap("band_bodies:55")
	Engine.set_meta(NATIVE_META, body if body != null else false)
	# Engine's meta is cleared only when Engine itself is deleted, after the extension has been unloaded, so a body
	# still kept there is unreferenced through freed code: the release build's "double free or corruption" at exit
	# (FIX.118). The root leaves the tree after every node's _exit_tree (the plans' workers joined), before that.
	LapSpy_band_bodies.lap("band_bodies:59")
	var tree := Engine.get_main_loop() as SceneTree
	LapSpy_band_bodies.lap("band_bodies:60")
	if body != null and tree != null and tree.root != null:
		LapSpy_band_bodies.lap("band_bodies:61")
		var forget := Callable(BandBodies, &"forget_native")
		LapSpy_band_bodies.lap("band_bodies:62")
		if not tree.root.tree_exiting.is_connected(forget):
			LapSpy_band_bodies.lap("band_bodies:63")
			tree.root.tree_exiting.connect(forget, CONNECT_ONE_SHOT)
	LapSpy_band_bodies.lap("band_bodies:64")
	return body

## Why native() came back null, in a few words for the start line; "" where it loaded or was not asked for yet.
static func native_missing() -> String:
	LapSpy_band_bodies.lap("band_bodies:68")
	return str(Engine.get_meta(MISSING_META, ""))

## Forgets what native() found, so the next call asks again (a test that hides the library and gives it back; the
## root leaving the tree at quit, so the body is let go while its extension is still loaded).
static func forget_native() -> void:
	LapSpy_band_bodies.lap("band_bodies:73")
	if Engine.has_meta(NATIVE_META):
		LapSpy_band_bodies.lap("band_bodies:74")
		Engine.remove_meta(NATIVE_META)
	LapSpy_band_bodies.lap("band_bodies:75")
	if Engine.has_meta(MISSING_META):
		LapSpy_band_bodies.lap("band_bodies:76")
		Engine.remove_meta(MISSING_META)

## The library, or null with the reason kept (MISSING_META) and nothing printed: the default must not warn where the
## library is simply not there.
static func load_native() -> Object:
	LapSpy_band_bodies.lap("band_bodies:81")
	var why: String = NativeLoader.load_library(LIBRARY, &"NativeBands", LIBRARY_ENV)
	LapSpy_band_bodies.lap("band_bodies:82")
	var body: Object = null
	LapSpy_band_bodies.lap("band_bodies:83")
	if why.is_empty():
		LapSpy_band_bodies.lap("band_bodies:84")
		body = ClassDB.instantiate(&"NativeBands")
		LapSpy_band_bodies.lap("band_bodies:85")
		if body == null:
			LapSpy_band_bodies.lap("band_bodies:86")
			why = "NativeBands could not be made"
	LapSpy_band_bodies.lap("band_bodies:87")
	if not why.is_empty():
		LapSpy_band_bodies.lap("band_bodies:88")
		Engine.set_meta(MISSING_META, why)
		LapSpy_band_bodies.lap("band_bodies:89")
		return null
	LapSpy_band_bodies.lap("band_bodies:90")
	print("native tiles: %s" % str(body.call(&"version")))
	LapSpy_band_bodies.lap("band_bodies:91")
	return body
