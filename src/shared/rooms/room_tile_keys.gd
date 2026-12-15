class_name RoomTileKeys
extends RefCounted

const GROUND: int = 1
const PROPS: int = 8
const PROPS_SLOT: int = 3
const TREES: Dictionary[String, int] = {"full": 2, "light": 4}
const OVERLAY_BYTES: int = 8
const DIAL: String = "dial"

static func overlay_digest(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(var_to_bytes(overlay.resolve(catalogue, id) if overlay != null else {}))
	return context.finish().slice(0, OVERLAY_BYTES)

static func with_own(stamp: String, own: PackedByteArray) -> String:
	return stamp + own.hex_encode()

static func dial_digest(catalogue: MapCatalogue) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(var_to_bytes([DistanceDial.numbers(catalogue), NatureKit.tree_trial()]))
	return context.finish().hex_encode()
