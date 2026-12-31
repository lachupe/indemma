class_name RoomTileKeys
extends RefCounted
const LapSpy_room_tile_keys = preload("res://tools/lap_spy.gd")

const GROUND: int = 1
const PROPS: int = 8
const PROPS_SLOT: int = 3
const DEMAND_SLOT: int = PROPS_SLOT + 1
const TREES: Dictionary[String, int] = {"full": 2, "light": 4}
const OVERLAY_BYTES: int = 8
const DIAL: String = "dial"

static func prop_demand(items: Array[Dictionary]) -> PackedStringArray:
	LapSpy_room_tile_keys.lap("room_tile_keys:13")
	var demand := PackedStringArray()
	LapSpy_room_tile_keys.lap("room_tile_keys:14")
	for item: Dictionary in items:
		LapSpy_room_tile_keys.lap("room_tile_keys:15")
		demand.append(str(item.get("prop", "")).get_slice("@", 0))
	LapSpy_room_tile_keys.lap("room_tile_keys:16")
	return demand

static func overlay_digest(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> PackedByteArray:
	LapSpy_room_tile_keys.lap("room_tile_keys:19")
	var context := HashingContext.new()
	LapSpy_room_tile_keys.lap("room_tile_keys:20")
	context.start(HashingContext.HASH_SHA256)
	LapSpy_room_tile_keys.lap("room_tile_keys:21")
	context.update(var_to_bytes(overlay.resolve(catalogue, id) if overlay != null else {}))
	LapSpy_room_tile_keys.lap("room_tile_keys:22")
	return context.finish().slice(0, OVERLAY_BYTES)

static func with_own(stamp: String, own: PackedByteArray) -> String:
	LapSpy_room_tile_keys.lap("room_tile_keys:25")
	return stamp + own.hex_encode()

static func dial_digest(catalogue: MapCatalogue) -> String:
	LapSpy_room_tile_keys.lap("room_tile_keys:28")
	var context := HashingContext.new()
	LapSpy_room_tile_keys.lap("room_tile_keys:29")
	context.start(HashingContext.HASH_SHA256)
	LapSpy_room_tile_keys.lap("room_tile_keys:30")
	context.update(var_to_bytes([DistanceDial.numbers(catalogue), NatureKit.tree_trial()]))
	LapSpy_room_tile_keys.lap("room_tile_keys:31")
	return context.finish().hex_encode()
