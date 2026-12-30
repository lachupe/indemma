class_name SideFinish
extends RefCounted

static func face_material(mesh: Mesh, path: String, stone: String, tint: Color, saturation: float) -> ShaderMaterial:
	if not stone.is_empty():
		return RockSkin.shared(Palette.drawn(Palette.mean_colour(mesh), tint, saturation), stone)
	return finish_of(mesh, path, tint, saturation)

static func look_colour(look: Array) -> Array:
	var patch: Dictionary = {}
	if look.size() > 0 and not str(look[0]).is_empty():
		patch["palette"] = str(look[0])
	if look.size() > 1 and float(look[1]) >= 0.0:
		patch["saturation"] = float(look[1])
	return Palette.for_room(patch)

static func tone_of(look: Array) -> Color:
	if look.size() > 3 and look[3] is Array and (look[3] as Array).size() >= 3:
		var rgb: Array = look[3]
		return Color(float(rgb[0]), float(rgb[1]), float(rgb[2]))
	return Color.WHITE

static func finish_of(mesh: Mesh, path: String, tint: Color, saturation: float) -> ShaderMaterial:
	var source := mesh.surface_get_material(0) as StandardMaterial3D
	for surface: int in range(mesh.get_surface_count()):
		var candidate := mesh.surface_get_material(surface) as StandardMaterial3D
		if candidate != null and candidate.resource_name in Palette.ROCK_MATERIALS:
			source = candidate
			break
	return WallSurfaces.dressed(Palette.shade(source, tint, saturation, 0.0, _bay_detail(path)))

static func coursed(path: String) -> bool:
	return _bay_detail(path) >= 0

static func _bay_detail(path: String) -> int:
	if path.get_base_dir() == "res://assets/house_parts/rivendell":
		match path.get_file():
			"bay-plain.glb", "bay-window.glb", "bay-half.glb":
				return Palette.DETAIL_ASHLAR
			"ruin-wall.glb", "ruin-wall-broken.glb", "ruin-wall-window.glb", "ruin-wall-half.glb", "ruin-gate.glb", "ruin-corner.glb":
				return Palette.DETAIL_RUIN_ASHLAR
	return -1
