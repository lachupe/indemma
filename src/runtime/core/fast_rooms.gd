class_name FastRooms
extends RefCounted

const ENV: String = "INDEMMA_FAST_ROOMS"
const FLAG: String = "--fast-rooms"
const OFF_FLAG: String = "--no-fast-rooms"
const SAID_META: StringName = &"MumeFastRoomsSaid"

static func wanted() -> bool:
	if FastRooms.has_flag(FLAG):
		return true
	if FastRooms.has_flag(OFF_FLAG):
		return false
	return not OS.get_environment(ENV).to_lower() in ["0", "off", "false", "no"]

static func has_flag(flag: String) -> bool:
	return flag in OS.get_cmdline_args() or flag in OS.get_cmdline_user_args()

static func explicit(env: String, flag: String) -> Variant:
	if FastRooms.has_flag(flag):
		return true
	var value: String = OS.get_environment(env)
	if value.is_empty():
		return null
	return value in ["1", "on", "true"]

static func part_on(env: String, flag: String) -> bool:
	var own: Variant = FastRooms.explicit(env, flag)
	if own == null:
		return FastRooms.wanted()
	var on: bool = own
	return on

static func announce(native_on: bool, native_asked: bool, workers: int, why: String = "") -> void:
	if Engine.has_meta(SAID_META):
		return
	Engine.set_meta(SAID_META, true)
	var bands: String = "C++" if native_on else ("GDScript (%s)" % (why if not why.is_empty() else "the native library did not load")
		if native_asked else "GDScript")
	print("fast rooms %s: band bodies %s, plan workers %d" % ["on" if FastRooms.wanted() else "off", bands, workers])
