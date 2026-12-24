class_name RegionTint
extends RefCounted

static func of(region: String, room_id: String = "") -> Color:
	if region.is_empty():
		return Color.WHITE
	return Color(str(TreeSpecies.tone(NatureKit.trial_wood(room_id), region, "tint", "ffffff")))

static func shade_for(source: StandardMaterial3D, patch: Dictionary, region: String) -> ShaderMaterial:
	var colours: Array = Palette.for_room(patch)
	return Palette.shade(source, PlantColours.lean(source, colours[0], of(region)), float(colours[1]))

static func factor(patch: Dictionary, region: String) -> Color:
	var colours: Array = Palette.for_room(patch)
	return of(region) * Palette.relative(colours[0] as Color)

static func sameness(patch: Dictionary, region: String) -> String:
	var colours: Array = Palette.for_room(patch)
	var tint: Color = of(region)
	if tint == Color.WHITE and colours[0] == Palette.COUNTRY and is_equal_approx(float(colours[1]), Palette.SATURATION):
		return ""
	return "%s|%s|%.3f" % [(colours[0] as Color).to_html(), tint.to_html(), float(colours[1])]
