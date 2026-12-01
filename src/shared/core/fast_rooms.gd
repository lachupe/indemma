class_name FastRooms
extends RefCounted
## "Fast rooms" (the user, 2026-10-10): one switch for the C++ band body (BandBodies, native/README.md), two plan workers
## (RoomPlans; cpp2 was the fastest in tools/band_body_probe.gd --mode=throughput) and the room data cache
## (RoomDataCache, MapLayout.data_cache) together. On by default since 2026-10-10 (the user: "make fast rooms on by
## default, also use in tests where lots of data loading is being done"): `--no-fast-rooms` or INDEMMA_FAST_ROOMS=0
## switches it off (`--fast-rooms` / INDEMMA_FAST_ROOMS=1 still say on). Each part keeps its own switch, and an explicit
## one wins over the bundle (INDEMMA_NATIVE_BANDS=0 keeps GDScript's bodies with the rest on). Where the native library
## does not load (no .so, another OS, a web export) the bodies stay GDScript's and the start line says why.
## A leaf of the core layer: it only reads the command line and the environment.

const ENV: String = "INDEMMA_FAST_ROOMS"
const FLAG: String = "--fast-rooms"
const OFF_FLAG: String = "--no-fast-rooms"
## Engine's meta that says the start line was printed.
const SAID_META: StringName = &"MumeFastRoomsSaid"

## Whether the bundle is on: yes unless `--no-fast-rooms` or INDEMMA_FAST_ROOMS=0|off|false says no (`--fast-rooms` wins
## over the environment).
static func wanted() -> bool:
	if FastRooms.has_flag(FLAG):
		return true
	if FastRooms.has_flag(OFF_FLAG):
		return false
	return not OS.get_environment(ENV).to_lower() in ["0", "off", "false", "no"]

static func has_flag(flag: String) -> bool:
	return flag in OS.get_cmdline_args() or flag in OS.get_cmdline_user_args()

## A part's own switch: true or false where its environment variable or its flag says so, else null (the bundle decides).
static func explicit(env: String, flag: String) -> Variant:
	if FastRooms.has_flag(flag):
		return true
	var value: String = OS.get_environment(env)
	if value.is_empty():
		return null
	return value in ["1", "on", "true"]

## Whether a part is on: its own switch where given, else the bundle.
static func part_on(env: String, flag: String) -> bool:
	var own: Variant = FastRooms.explicit(env, flag)
	if own == null:
		return FastRooms.wanted()
	var on: bool = own
	return on

## The one start line, printed once a process: what is on, and where the library did not load, why the bands stay
## GDScript's (`why`, BandBodies.native_missing()). The only line a missing library gives.
static func announce(native_on: bool, native_asked: bool, workers: int, cache_on: bool, why: String = "") -> void:
	if Engine.has_meta(SAID_META):
		return
	Engine.set_meta(SAID_META, true)
	var bands: String = "C++" if native_on else ("GDScript (%s)" % (why if not why.is_empty() else "the native library did not load")
		if native_asked else "GDScript")
	print("fast rooms %s: band bodies %s, plan workers %d, room data cache %s" % ["on" if FastRooms.wanted() else "off",
		bands, workers, "on" if cache_on else "off"])
