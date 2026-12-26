class_name RockSkin

const TONE := Color(0.62, 0.6, 0.6)
const MAPS: Dictionary[String, String] = {
	"rock_map": "res://assets/mountain/rock_albedo_height.png",
	"rock_normals": "res://assets/mountain/mountain_normals.png",
}
const STONE_MAPS: Dictionary[String, Dictionary] = {
	"ice": {"rock_map": "res://assets/mountain/ice_albedo_height.png", "rock_normals": "res://assets/mountain/ice_normals.png"},
	"hewn": {"rock_map": "res://assets/mountain/hewn_albedo_height.png", "rock_normals": "res://assets/mountain/hewn_normals.png"},
}
const SHARED: String = "rock skin "

static func country() -> ShaderMaterial:
	return shared(Palette.COUNTRY * TONE)

static func shared(base: Color, stone: String = "") -> ShaderMaterial:
	var key: String = SHARED + base.to_html() + (" " + stone if not stone.is_empty() else "")
	var found: ShaderMaterial = MaterialLibrary.held(key) as ShaderMaterial
	if found == null:
		found = material(base, stone)
		MaterialLibrary.hold(key, found)
	return found

static func material(base: Color, stone: String = "") -> ShaderMaterial:
	var palette: ShaderMaterial = Palette.shade(null, base, 1.0, 0.0, Palette.DETAIL_ROCK)
	var maps: Dictionary = maps_of(stone)
	if maps.is_empty() and not stone.is_empty():
		maps = maps_of("")
	var made: ShaderMaterial = palette.duplicate() as ShaderMaterial
	made.shader = Palette.ROCK_SHADER
	made.set_shader_parameter("rock_textured", not maps.is_empty())
	for parameter: String in maps:
		made.set_shader_parameter(parameter, maps[parameter])
	return made

static func pictures() -> PackedStringArray:
	var out := PackedStringArray(MAPS.values())
	for maps: Dictionary in STONE_MAPS.values():
		out.append_array(PackedStringArray(maps.values()))
	return out

static func maps_of(stone: String) -> Dictionary:
	var paths: Dictionary = STONE_MAPS.get(stone, {}) if not stone.is_empty() else MAPS
	var read: Dictionary = {}
	for parameter: String in paths:
		var texture: Texture2D = MaterialLibrary.texture(paths[parameter])
		if texture == null:
			return {}
		read[parameter] = texture
	return read
