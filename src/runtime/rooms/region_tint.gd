class_name RegionTint
extends RefCounted

static func of(region: String, room_id: String = "") -> Color:
	if region.is_empty():
		return Color.WHITE
	return Color(str(TreeSpecies.tone(NatureKit.trial_wood(room_id), region, "tint", "ffffff")))

static func own(region: String) -> bool:
	return of(region) != Color.WHITE
