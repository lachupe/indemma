class_name RoomTileKeys
extends RefCounted

const GROUND: int = 1
const TREES: Dictionary[String, int] = {"full": 2, "light": 4}
const OVERLAY_BYTES: int = 8
const DIAL: String = "dial"

static func overlay_digest(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(var_to_bytes(overlay.resolve(catalogue, id) if overlay != null else {}))
	return context.finish().slice(0, OVERLAY_BYTES)

## A family's stamp with the room's own overlay data (overlay_digest()): an edit of the room's overlay entries redoes its families, and an
## edit of another room's none (the overlay layers are per-room data, never the step's key).
static func with_own(stamp: String, own: PackedByteArray) -> String:
	return stamp + own.hex_encode()

static func dial_digest(catalogue: MapCatalogue) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(var_to_bytes([DistanceDial.numbers(catalogue), NatureKit.tree_trial()]))
	return context.finish().hex_encode()
