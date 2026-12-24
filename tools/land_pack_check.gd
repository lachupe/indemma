extends SceneTree

const PATHS: Array[String] = ["res://assets/floors/land_look.dds", "res://assets/floors/land_slope.dds", "res://data/render/land_tiles.json"]
const LAYERS: int = 37
const SHADER: String = """shader_type spatial;
uniform sampler2DArray land_look;
uniform sampler2DArray land_slope;
uniform vec4 land_tile[64];
uniform vec4 land_mean[64];
uniform vec4 spot_row[75];
uniform vec4 way_row[360];
uniform vec4 earth_base;
uniform vec4 leaf_base;
uniform vec4 mud_base;
uniform vec4 sand_base;
uniform vec4 kerb_base[2];
uniform int rock_tile;
uniform float crowns_mean;
uniform float hollow_mean;
"""

func _initialize() -> void:
	var failures: PackedStringArray = []
	for path: String in PATHS:
		if not FileAccess.file_exists(path):
			failures.append("%s is not in the pack" % path)
	for path: String in PATHS.slice(0, 2):
		var array: Texture2DArray = load(path) as Texture2DArray if ResourceLoader.exists(path) else null
		if array == null:
			failures.append("%s does not load as a Texture2DArray" % path)
			continue
		var first: Image = array.get_layer_data(0)
		if first == null:
			failures.append("%s: layer 0 has no image (%d layers)" % [path, array.get_layers()])
			continue
		var wanted: int = int(log(float(first.get_width())) / log(2.0) + 0.5)
		print("land_pack_check: %s layers %d size %dx%d mips %d (full chain %d) format %d" % [path, array.get_layers(), first.get_width(), first.get_height(), first.get_mipmap_count(), wanted, first.get_format()])
		if array.get_layers() != LAYERS:
			failures.append("%s has %d layers, not %d" % [path, array.get_layers(), LAYERS])
		if not first.has_mipmaps() or first.get_mipmap_count() != wanted:
			failures.append("%s has %d mips beyond the base, the full chain is %d" % [path, first.get_mipmap_count(), wanted])
		var last: Image = array.get_layer_data(LAYERS - 1)
		if last.get_mipmap_count() != first.get_mipmap_count():
			failures.append("%s: the last layer has other mips than the first" % path)
	failures.append_array(_bound())
	for line: String in failures:
		printerr("land_pack_check: FAIL " + line)
	print("land_pack_check: %s" % ("FAIL" if not failures.is_empty() else "ok"))
	quit(1 if not failures.is_empty() else 0)

func _bound() -> PackedStringArray:
	var failures: PackedStringArray = []
	var shader := Shader.new()
	shader.code = SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	var materials: Array[ShaderMaterial] = [material]
	LandMaterials.bind(materials)
	var sizes: Dictionary[StringName, int] = {&"land_tile": 64, &"land_mean": 64, &"spot_row": 75, &"way_row": 360, &"kerb_base": 2}
	for key: StringName in sizes:
		var rows: Array = material.get_shader_parameter(key)
		if rows.size() != sizes[key]:
			failures.append("LandMaterials.bind: %s has %d rows, not %d" % [key, rows.size(), sizes[key]])
	if not material.get_shader_parameter(&"land_look") is Texture2DArray:
		failures.append("LandMaterials.bind: land_look is not a Texture2DArray")
	var row: Vector4 = material.get_shader_parameter(&"land_tile")[LandMaterials.ROCK_TILE]
	print("land_pack_check: land_tile[%d] %s rock_tile %s crowns_mean %s hollow_mean %s earth_base %s" % [LandMaterials.ROCK_TILE, row, material.get_shader_parameter(&"rock_tile"), material.get_shader_parameter(&"crowns_mean"), material.get_shader_parameter(&"hollow_mean"), material.get_shader_parameter(&"earth_base")])
	return failures
