extends RefCounted

static func prop_radius(_camera: Camera3D, scale: float, _third: bool) -> float:
	return SightCone.Props.radius_for(scale, false)

static func cleared(shaded: ShaderMaterial, code: String, at: Vector3, eye: Vector3, feet: Vector3, scale: float, camera: Camera3D, third: bool) -> float:
	var figure: Vector3 = SightCone.figure(feet, scale)
	var width: float = prop_radius(camera, scale, third)
	if code.contains("palette_canopy_body"):
		var closes: float = 0.0
		var set_to: Variant = shaded.get_shader_parameter("in_the_way")
		if set_to is float:
			closes = set_to
		var leaves: float = SightCone.cone_amount(eye, figure, SightCone.radius(scale, false), at, 0.6)
		return maxf(SightCone.Props.amount(eye, figure, width, at), leaves) * (1.0 - closes)
	var on: Variant = shaded.get_shader_parameter(Palette.LENS_ON)
	if on is bool and TypedRead.flag_of(on) and SightCone.Lens.opens(eye, figure, SightCone.radius(scale, false), at):
		return 1.0
	var relief: bool = code.contains("house_relief.gdshaderinc")
	if relief and on is bool and TypedRead.flag_of(on):
		return 0.0
	var paletted: bool = code.contains("palette_opaque.gdshaderinc") or code.contains("prop_opened(")
	if paletted and (third or loose(shaded)):
		return 1.0 if SightCone.in_cone(eye, figure, width, at, SightCone.Props.SPARE) else 0.0
	if (paletted or relief) and SightCone.Props.opens(eye, figure, width, at):
		return 1.0
	return 0.0

static func loose(shaded: ShaderMaterial) -> bool:
	var stands: Variant = shaded.get_shader_parameter("stands_free")
	return stands is bool and TypedRead.flag_of(stands)
