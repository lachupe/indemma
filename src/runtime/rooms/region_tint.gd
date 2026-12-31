class_name RegionTint
extends RefCounted
const LapSpy_region_tint = preload("res://tools/lap_spy.gd")

static func of(region: String, room_id: String = "") -> Color:
	LapSpy_region_tint.lap("region_tint:5")
	if region.is_empty():
		LapSpy_region_tint.lap("region_tint:6")
		return Color.WHITE
	LapSpy_region_tint.lap("region_tint:7")
	return Color(str(TreeSpecies.tone(NatureKit.trial_wood(room_id), region, "tint", "ffffff")))

static func shade_for(source: StandardMaterial3D, patch: Dictionary, region: String) -> ShaderMaterial:
	LapSpy_region_tint.lap("region_tint:10")
	var colours: Array = Palette.for_room(patch)
	LapSpy_region_tint.lap("region_tint:11")
	return Palette.shade(source, PlantColours.lean(source, colours[0], of(region)), float(colours[1]))

static func factor(patch: Dictionary, region: String) -> Color:
	LapSpy_region_tint.lap("region_tint:14")
	var colours: Array = Palette.for_room(patch)
	LapSpy_region_tint.lap("region_tint:15")
	return of(region) * Palette.relative(colours[0] as Color)

static func sameness(patch: Dictionary, region: String) -> String:
	LapSpy_region_tint.lap("region_tint:18")
	var colours: Array = Palette.for_room(patch)
	LapSpy_region_tint.lap("region_tint:19")
	var tint: Color = of(region)
	LapSpy_region_tint.lap("region_tint:20")
	if tint == Color.WHITE and colours[0] == Palette.COUNTRY and is_equal_approx(float(colours[1]), Palette.SATURATION):
		LapSpy_region_tint.lap("region_tint:21")
		return ""
	LapSpy_region_tint.lap("region_tint:22")
	return "%s|%s|%.3f" % [(colours[0] as Color).to_html(), tint.to_html(), float(colours[1])]
