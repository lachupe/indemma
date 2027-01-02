extends RefCounted

const PIECES: Array[String] = ["moria_chimney_stair", "moria_chimney_upper", "moria_chimney_arch"]
const TONE := Color(0.66, 0.72, 0.84)
const MAPS: Dictionary[StringName, String] = {
	&"scan_albedo_height": "res://assets/wall_surfaces/wall_albedo_height.webp",
	&"scan_normal_rough": "res://assets/wall_surfaces/wall_normal_rough.webp",
}
const HEWN_LAYER: float = 0.0
const BUMP: float = 1.3
const GRAIN: float = 0.75
const STONE_KIND_ALPHA: int = 36
const HELD: String = "chimney stone "

static func material(base: Color) -> ShaderMaterial:
	var key: String = HELD + base.to_html()
	var found: ShaderMaterial = MaterialLibrary.held(key) as ShaderMaterial
	if found != null:
		return found
	var tone := Color(base.r * TONE.r, base.g * TONE.g, base.b * TONE.b, base.a)
	var made: ShaderMaterial = Palette.shade(null, tone, 1.0, 0.0, Palette.DETAIL_ROCK).duplicate() as ShaderMaterial
	_lay_hewn(made)
	MaterialLibrary.hold(key, made)
	return made

static func dress(node: MeshInstance3D, piece: String, base: Color) -> void:
	if node == null or node.mesh == null or not piece in PIECES:
		return
	var stone: ShaderMaterial = material(base)
	for surface: int in range(node.mesh.get_surface_count()):
		node.set_surface_override_material(surface, stone)

static func _lay_hewn(made: ShaderMaterial) -> void:
	var read: Dictionary[StringName, TextureLayered] = {}
	for parameter: StringName in MAPS:
		var layers: TextureLayered = MaterialLibrary.texture_layers(MAPS[parameter])
		if layers == null:
			return
		read[parameter] = layers
	made.shader = Palette.SCAN_SHADER
	for parameter: StringName in read:
		made.set_shader_parameter(parameter, read[parameter])
	made.set_shader_parameter(&"surface_map", _all_stone())
	made.set_shader_parameter(&"scan_layers", Vector3(HEWN_LAYER, HEWN_LAYER, HEWN_LAYER))
	made.set_shader_parameter(&"scan_bumps", Vector3(BUMP, BUMP, BUMP))
	made.set_shader_parameter(&"scan_grains", Vector3(GRAIN, GRAIN, GRAIN))

static func _all_stone() -> Texture2D:
	var picture: Image = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	picture.fill(Color8(128, 128, 255, STONE_KIND_ALPHA))
	return ImageTexture.create_from_image(picture)
