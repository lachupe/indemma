extends RefCounted

const METRES := 24.0


static func stone(folder: String, name: String, roughness: float) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	if not folder.is_empty():
		var picture := Image.load_from_file("%s/%s.png" % [folder, name])
		picture.generate_mipmaps()
		made.albedo_texture = ImageTexture.create_from_image(picture)
	made.uv1_scale = Vector3.ONE / METRES
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	made.vertex_color_use_as_albedo = true
	made.roughness = roughness
	return made
