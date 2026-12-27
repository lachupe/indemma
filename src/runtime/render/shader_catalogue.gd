class_name ShaderCatalogue
extends RefCounted

const UNDER: String = "res://src"
const EXTENSION: String = "gdshader"
const TEXT_EXTENSIONS: Array[String] = ["gdshader", "gdshaderinc"]
const REMAP: String = ".remap"
const CODE_SETTINGS: Array[String] = [
	"xr/shaders/enabled",
	"rendering/shading/overrides/force_vertex_shading",
	"rendering/shading/overrides/force_lambert_over_burley",
	"rendering/reflections/specular_occlusion/enabled",
	"rendering/reflections/sky_reflections/roughness_layers",
	"rendering/reflections/sky_reflections/ggx_samples",
	"rendering/reflections/sky_reflections/texture_array_reflections",
	"rendering/reflections/sky_reflections/fast_filter_high_quality",
	"rendering/lights_and_shadows/use_physical_light_units",
	"rendering/lights_and_shadows/directional_shadow/16_bits",
	"rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality",
	"rendering/lights_and_shadows/positional_shadow/atlas_16_bits",
	"rendering/lights_and_shadows/positional_shadow/soft_shadow_filter_quality",
	"rendering/anti_aliasing/screen_space_roughness_limiter/enabled",
	"rendering/anti_aliasing/screen_space_roughness_limiter/amount",
	"rendering/anti_aliasing/screen_space_roughness_limiter/limit",
	"rendering/anti_aliasing/quality/msaa_2d",
	"rendering/anti_aliasing/quality/msaa_3d",
	"rendering/anti_aliasing/quality/use_debanding",
	"rendering/environment/fog/use_legacy_blending",
	"rendering/environment/glow/upscale_mode",
	"rendering/textures/decals/filter",
	"rendering/textures/light_projectors/filter",
	"rendering/textures/default_filters/use_nearest_mipmap_filter",
	"rendering/lightmapping/lightmap_gi/use_bicubic_filter",
	"rendering/driver/depth_prepass/enable",
	"rendering/driver/depth_prepass/disable_for_vendors",
	"rendering/limits/cluster_builder/max_clustered_elements",
	"rendering/limits/global_shader_variables/buffer_size",
	"rendering/viewport/hdr_2d",
]


static func files(under: String = UNDER) -> Array[String]:
	var found: Array[String] = []
	_gather(under, found)
	found.sort()
	return found


static func text_hash(under: String = UNDER) -> String:
	var paths: Array[String] = []
	_gather(under, paths, TEXT_EXTENSIONS)
	paths.sort()
	if paths.is_empty():
		return ""
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_SHA256)
	for path: String in paths:
		var text: PackedByteArray = FileAccess.get_file_as_bytes(path)
		if text.is_empty():
			return ""
		sum.update(("%s|%d\n" % [path.trim_prefix(under), text.size()]).to_utf8_buffer())
		sum.update(text)
	sum.update("\n".join(code_settings()).to_utf8_buffer())
	return sum.finish().hex_encode()


static func kind_hashes(under: String = UNDER) -> Dictionary:
	var settings: String = "\n".join(code_settings())
	var found: Dictionary = {"": settings.sha256_text()}
	for path: String in files(under):
		var text: String = expanded(path, PackedStringArray())
		if not text.is_empty():
			found[path] = (settings + "\n" + text).sha256_text()
	return found


static func expanded(path: String, seen: PackedStringArray) -> String:
	seen.append(path)
	var text: String = FileAccess.get_file_as_string(path)
	var whole: String = text
	for line: String in text.split("\n"):
		var stripped: String = line.strip_edges()
		if not stripped.begins_with("#include"):
			continue
		var target: String = stripped.get_slice("\"", 1)
		if not target.begins_with("res://"):
			target = path.get_base_dir().path_join(target).simplify_path()
		if target in seen:
			continue
		var inner: String = expanded(target, seen)
		if inner.is_empty():
			return ""
		whole += "\n" + inner
	return whole


static func code_settings() -> PackedStringArray:
	var said: PackedStringArray = []
	for name: String in CODE_SETTINGS:
		if ProjectSettings.has_setting(name):
			said.append("%s=%s" % [name, var_to_str(ProjectSettings.get_setting_with_override(name))])
	return said


static func _gather(folder: String, found: Array[String], extensions: Array[String] = [EXTENSION]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		var path: String = folder.path_join(file.trim_suffix(REMAP))
		if path.get_extension() in extensions and not found.has(path):
			found.append(path)
	for inner: String in DirAccess.get_directories_at(folder):
		_gather(folder.path_join(inner), found, extensions)


static func shader_of(path: String) -> Shader:
	return load(path) as Shader if ResourceLoader.exists(path) else null


static func mode_of(path: String) -> int:
	var shader: Shader = shader_of(path)
	return shader.get_mode() if shader != null else -1


static func of_mode(mode: Shader.Mode, under: String = UNDER) -> Array[String]:
	var found: Array[String] = []
	for path: String in files(under):
		if mode_of(path) == mode:
			found.append(path)
	return found


static func spatial(under: String = UNDER) -> Array[String]:
	return of_mode(Shader.MODE_SPATIAL, under)


static func not_spatial(under: String = UNDER) -> Array[String]:
	var found: Array[String] = []
	for path: String in files(under):
		if mode_of(path) != Shader.MODE_SPATIAL:
			found.append(path)
	return found
