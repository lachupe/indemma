class_name RoomPalette
extends RefCounted

const SATURATION: float = 0.2
const COUNTRY := Color("b0ac98")

static func for_room(patch: Dictionary) -> Array:
	var tint := COUNTRY
	if patch.has("palette"):
		tint = Color(str(patch["palette"]))
	var saturation: float = clampf(TypedRead.num(patch, "saturation", SATURATION), 0.0, 1.0)
	return [tint, saturation]
