class_name SideFinish
extends RefCounted
const LapSpy_side_finish = preload("res://tools/lap_spy.gd")

static func face_material(mesh: Mesh, path: String, stone: String, tint: Color, saturation: float) -> ShaderMaterial:
	LapSpy_side_finish.lap("side_finish:5")
	if not stone.is_empty():
		LapSpy_side_finish.lap("side_finish:6")
		return RockSkin.shared(Palette.drawn(Palette.mean_colour(mesh), tint, saturation), stone)
	LapSpy_side_finish.lap("side_finish:7")
	return finish_of(mesh, path, tint, saturation)

static func look_colour(look: Array) -> Array:
	LapSpy_side_finish.lap("side_finish:10")
	var patch: Dictionary = {}
	LapSpy_side_finish.lap("side_finish:11")
	if look.size() > 0 and not str(look[0]).is_empty():
		LapSpy_side_finish.lap("side_finish:12")
		patch["palette"] = str(look[0])
	LapSpy_side_finish.lap("side_finish:13")
	if look.size() > 1 and float(look[1]) >= 0.0:
		LapSpy_side_finish.lap("side_finish:14")
		patch["saturation"] = float(look[1])
	LapSpy_side_finish.lap("side_finish:15")
	return Palette.for_room(patch)

static func tone_of(look: Array) -> Color:
	LapSpy_side_finish.lap("side_finish:18")
	if look.size() > 3 and look[3] is Array and (look[3] as Array).size() >= 3:
		LapSpy_side_finish.lap("side_finish:19")
		var rgb: Array = look[3]
		LapSpy_side_finish.lap("side_finish:20")
		return Color(float(rgb[0]), float(rgb[1]), float(rgb[2]))
	LapSpy_side_finish.lap("side_finish:21")
	return Color.WHITE

static func finish_of(mesh: Mesh, path: String, tint: Color, saturation: float) -> ShaderMaterial:
	LapSpy_side_finish.lap("side_finish:24")
	var source := mesh.surface_get_material(0) as StandardMaterial3D
	LapSpy_side_finish.lap("side_finish:25")
	for surface: int in range(mesh.get_surface_count()):
		LapSpy_side_finish.lap("side_finish:26")
		var candidate := mesh.surface_get_material(surface) as StandardMaterial3D
		LapSpy_side_finish.lap("side_finish:27")
		if candidate != null and candidate.resource_name in Palette.ROCK_MATERIALS:
			LapSpy_side_finish.lap("side_finish:28")
			source = candidate
			LapSpy_side_finish.lap("side_finish:29")
			break
	LapSpy_side_finish.lap("side_finish:30")
	return WallSurfaces.dressed(Palette.shade(source, tint, saturation, 0.0, _bay_detail(path)))

static func coursed(path: String) -> bool:
	LapSpy_side_finish.lap("side_finish:33")
	return _bay_detail(path) >= 0

static func _bay_detail(path: String) -> int:
	LapSpy_side_finish.lap("side_finish:36")
	if path.get_base_dir() == "res://assets/house_parts/rivendell":
		LapSpy_side_finish.lap("side_finish:37")
		match path.get_file():
			"bay-plain.glb", "bay-window.glb", "bay-half.glb":
				LapSpy_side_finish.lap("side_finish:39")
				return Palette.DETAIL_ASHLAR
			"ruin-wall.glb", "ruin-wall-broken.glb", "ruin-wall-window.glb", "ruin-wall-half.glb", "ruin-gate.glb", "ruin-corner.glb":
				LapSpy_side_finish.lap("side_finish:41")
				return Palette.DETAIL_RUIN_ASHLAR
	LapSpy_side_finish.lap("side_finish:42")
	return -1
