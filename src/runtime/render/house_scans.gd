class_name HouseScans
extends RefCounted

const MATERIALS_PATH: String = "res://data/house_kit/materials.json"
const RELIEF_SHADER: Shader = preload("res://src/runtime/houses/shaders/house_relief.gdshader")
const BOARDS: Dictionary[String, Texture2D] = {
	"prancing_pony": preload("res://assets/house_parts/sign-prancing-pony.webp"),
	"oak_bark": preload("res://assets/house_parts/oak-bark.webp"),
}
const ALBEDO_PATH: String = "res://assets/house_materials/house_albedo_height.webp"
const NORMAL_PATH: String = "res://assets/house_materials/house_normal_rough.webp"
const PIECE_SLOTS: Array[String] = ["base", "outer", "frame"]


static func spec_doc() -> Dictionary:
	var raw: Variant = JsonFile.fixed(MATERIALS_PATH)
	if raw is Dictionary:
		var d: Dictionary = raw
		return d
	return {}


static func _layer_index_of(spec: Dictionary, layer_name: String) -> int:
	var layers_v: Variant = spec.get("layers")
	if layers_v is Array:
		var layers: Array = layers_v
		for i: int in range(layers.size()):
			var item: Variant = layers[i]
			if item is Dictionary:
				var d: Dictionary = item
				if str(d.get("id", "")) == layer_name:
					return i
	return -1


static func material_layer(kind: String) -> int:
	var spec := spec_doc()
	var entry := TypedRead.dict(TypedRead.dict(spec, "materials"), kind)
	return _layer_index_of(spec, TypedRead.text(entry, "layer"))


static func albedo_atlas() -> TextureLayered:
	return MaterialLibrary.texture_layers(ALBEDO_PATH)


static func scan_values(kind: String, painted: String = "") -> Dictionary:
	var spec: Dictionary = spec_doc()
	var entry: Dictionary = TypedRead.dict(TypedRead.dict(spec, "materials"), kind)
	var layer_idx: int = _layer_index_of(spec, TypedRead.text(entry, "layer"))
	if layer_idx < 0:
		return {}
	var albedo := MaterialLibrary.texture_layers(ALBEDO_PATH)
	var normals := MaterialLibrary.texture_layers(NORMAL_PATH)
	if albedo == null or normals == null:
		return {}
	var base_tint := Color(str(entry.get("tint", "ffffff")))
	var tint: Color = Color(painted) if not painted.is_empty() else base_tint
	tint *= TypedRead.num(entry, "gain", 1.0)
	return {"albedo_height": albedo, "normal_rough": normals, "layer": float(layer_idx),
		"metres": TypedRead.num_of(entry.get("metres", 2.0), 2.0), "tint": tint,
		"rough": TypedRead.num_of(entry.get("rough", 0.9), 0.9), "bump": TypedRead.num_of(entry.get("bump", 1.0), 1.0),
		"painted_coat": TypedRead.num_of(entry.get("coat")) if not painted.is_empty() else 0.0,
		"even": TypedRead.num(entry, "even"),
		"wear_foot": TypedRead.num(entry, "wear_foot"),
		"wear_moss": TypedRead.num(entry, "wear_moss"),
		"wear_soot": TypedRead.num(entry, "wear_soot")}


static func plain_for(kind: String, painted: String) -> Material:
	var entry: Dictionary = TypedRead.dict(TypedRead.dict(spec_doc(), "materials"), kind)
	if BOARDS.has(kind):
		return MaterialLibrary.textured(kind, BOARDS[kind])
	var col_str: String = painted if not painted.is_empty() else str(entry.get("colour", entry.get("tint", "8a857c")))
	var colour := Color(col_str)
	colour.a = TypedRead.num(entry, "alpha", 1.0)
	var flags: int = MaterialLibrary.ALPHA if colour.a < 1.0 else 0
	return MaterialLibrary.standard(colour, TypedRead.num_of(entry.get("rough", 1.0), 1.0), flags, TypedRead.num_of(entry.get("metal", 0.0)))


static func material_for(kind: String, painted: String = "", shader: Shader = RELIEF_SHADER) -> Material:
	var values := scan_values(kind, painted)
	if values.is_empty():
		return plain_for(kind, painted)
	var mat: ShaderMaterial = MaterialLibrary.shaded(shader).duplicate() as ShaderMaterial
	for field: String in values:
		mat.set_shader_parameter(field, values[field])
	return mat


static func shared_for(kind: String, painted: String = "", shader: Shader = RELIEF_SHADER) -> Material:
	var values := scan_values(kind, painted)
	return plain_for(kind, painted) if values.is_empty() else MaterialLibrary.shaded_with(shader, values)


static func piece_finish(mesh: Mesh) -> Dictionary:
	var said: Material = mesh.surface_get_material(0) if mesh != null and mesh.get_surface_count() > 0 else null
	return TypedRead.dict(TypedRead.dict(spec_doc(), "pieces"), said.resource_name) if said != null else {}


static func glass_material(mesh: Mesh) -> StandardMaterial3D:
	var said: Material = mesh.surface_get_material(0) if mesh != null and mesh.get_surface_count() > 0 else null
	var kind := TypedRead.text(TypedRead.dict(spec_doc(), "glass_pieces"), said.resource_name) if said != null else ""
	if kind.is_empty():
		return null
	var entry := TypedRead.dict(TypedRead.dict(spec_doc(), "materials"), kind)
	return MaterialLibrary.standard(Color.WHITE, TypedRead.num(entry, "rough", 1.0),
		MaterialLibrary.ALPHA | MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.CULL_OFF)


static func piece_material(mesh: Mesh, turns: bool = false) -> ShaderMaterial:
	var finish := piece_finish(mesh)
	if finish.is_empty():
		return null
	var values: Dictionary = {}
	for slot: String in PIECE_SLOTS:
		var worn := TypedRead.dict(finish, slot)
		if worn.is_empty():
			continue
		var scan := material_for(TypedRead.text(worn, "material"), TypedRead.text(worn, "colour"), Palette.HOUSE_WALL) as ShaderMaterial
		if scan == null:
			return null
		if values.is_empty():
			for field: String in ["albedo_height", "normal_rough", "layer", "metres", "tint", "rough", "bump", "painted_coat"]:
				values[field] = scan.get_shader_parameter(field)
			continue
		for field: String in ["layer", "metres", "bump", "rough", "tint"]:
			values["%s_%s" % [slot, field]] = scan.get_shader_parameter(field)
		values[slot + "_paint"] = scan.get_shader_parameter("painted_coat")
	var blocks := TypedRead.arr(finish, "blocks")
	if blocks.size() == 2:
		values["blocks"] = Vector2(TypedRead.num_of(blocks[0]), TypedRead.num_of(blocks[1]))
	values["piece"] = true
	values["piece_turns"] = turns
	return MaterialLibrary.shaded_with(Palette.HOUSE_WALL, values)


static func mean_tone(kind: String, painted: String = "") -> Color:
	var spec := spec_doc()
	var entry := TypedRead.dict(TypedRead.dict(spec, "materials"), kind)
	var layer := _layer_index_of(spec, TypedRead.text(entry, "layer"))
	if layer < 0:
		return Color(painted if not painted.is_empty() else TypedRead.text(entry, "colour", TypedRead.text(entry, "tint", "8a857c")))
	var tint := Color(painted if not painted.is_empty() else TypedRead.text(entry, "tint", "ffffff")).srgb_to_linear()
	var mean := Color(TypedRead.text(TypedRead.dict_of(TypedRead.arr(spec, "layers")[layer]), "mean")).srgb_to_linear()
	if not painted.is_empty():
		var grain := lerpf(mean.r * 0.299 + mean.g * 0.587 + mean.b * 0.114, 0.78, 0.5 + 0.5 * TypedRead.num(entry, "even"))
		mean = mean.lerp(Color(grain, grain, grain), TypedRead.num(entry, "coat"))
	return (mean * tint).linear_to_srgb()


static func warm_drawn() -> Array[Dictionary]:
	var on: Array[String] = [RELIEF_SHADER.resource_path]
	var relief: ShaderMaterial = MaterialLibrary.shaded(RELIEF_SHADER)
	return [{"material": Palette.faded(relief), "on": on}, {"material": Palette.shelled(relief), "on": on},
		{"material": Palette.faded(MaterialLibrary.shaded(Palette.HOUSE_WALL)), "on": [Palette.HOUSE_WALL.resource_path]}]
