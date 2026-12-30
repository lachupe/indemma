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
	var paletted: bool = code.contains("palette_opaque.gdshaderinc") or code.contains("sight_cleared(") or code.contains("prop_amount(")
	if paletted and (third or loose(shaded)):
		return SightCone.Props.amount(eye, figure, width, at)
	return 0.0

static func thinned(piece: GeometryInstance3D, shaded: ShaderMaterial, code: String, at: Vector3, eye: Vector3, feet: Vector3, scale: float, third: bool) -> float:
	var paletted: bool = code.contains("palette_opaque.gdshaderinc") or code.contains("prop_thinned(")
	var relief: bool = code.contains("house_relief.gdshaderinc") and not code.contains("HOUSE_FADE") or code.contains("house_thinned(")
	if not (paletted and not third and not loose(shaded) or relief and house_stands(piece, shaded)):
		return 0.0
	return SightCone.Props.thinned_out(eye, SightCone.figure(feet, scale), SightCone.Props.radius_for(scale, false), at)

static func loose(shaded: ShaderMaterial) -> bool:
	var stands: Variant = shaded.get_shader_parameter("stands_free")
	return stands is bool and TypedRead.flag_of(stands)

static func house_stands(piece: GeometryInstance3D, shaded: ShaderMaterial) -> bool:
	var cutaway: Variant = piece.get_instance_shader_parameter("house_cutaway")
	if cutaway is bool and TypedRead.flag_of(cutaway):
		return false
	var lifted: Variant = shaded.get_shader_parameter("over_head")
	if lifted is float:
		var share: float = lifted
		return share >= 1.0
	return true
