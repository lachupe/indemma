class_name HouseScans
extends RefCounted

const MATERIALS_PATH: String = "res://data/house_kit/materials.json"
const RELIEF_SHADER: Shader = preload("res://src/runtime/houses/shaders/house_relief.gdshader")
const BOARDS: Dictionary[String, Texture2D] = {"prancing_pony": preload("res://assets/house_parts/sign-prancing-pony.webp")}
const ALBEDO_PATH: String = "res://assets/house_materials/house_albedo_height.webp"
const NORMAL_PATH: String = "res://assets/house_materials/house_normal_rough.webp"
const PIECE_SLOTS: Array[String] = ["base", "outer", "frame"]


static func _as_float(v: Variant, fallback: float = 0.0) -> float:
	if v is float:
		var fv: float = v
		return fv
	if v is int:
		var iv: int = v
		return float(iv)
	return fallback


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


static func material_for(kind: String, painted: String = "", shader: Shader = RELIEF_SHADER) -> Material:
	var spec: Dictionary = spec_doc()
	var table_v: Variant = spec.get("materials")
	var entry: Dictionary = {}
	if table_v is Dictionary:
		var table: Dictionary = table_v
		var ev: Variant = table.get(kind)
		if ev is Dictionary:
			entry = ev
	var layer_name: String = str(entry.get("layer", ""))
	var layer_idx: int = _layer_index_of(spec, layer_name)
	if layer_idx >= 0:
		var albedo := MaterialLibrary.texture_layers(ALBEDO_PATH)
		var normals := MaterialLibrary.texture_layers(NORMAL_PATH)
		if albedo != null and normals != null:
			var mat: ShaderMaterial = MaterialLibrary.shaded(shader).duplicate() as ShaderMaterial
			mat.set_shader_parameter("albedo_height", albedo)
			mat.set_shader_parameter("normal_rough", normals)
			mat.set_shader_parameter("layer", float(layer_idx))
			mat.set_shader_parameter("metres", _as_float(entry.get("metres", 2.0), 2.0))
			var base_tint := Color(str(entry.get("tint", "ffffff")))
			var tint: Color = Color(painted) if not painted.is_empty() else base_tint
			tint *= TypedRead.num(entry, "gain", 1.0)
			mat.set_shader_parameter("tint", tint)
			mat.set_shader_parameter("rough", _as_float(entry.get("rough", 0.9), 0.9))
			mat.set_shader_parameter("bump", _as_float(entry.get("bump", 1.0), 1.0))
			mat.set_shader_parameter("painted_coat", _as_float(entry.get("coat")) if not painted.is_empty() else 0.0)
			return mat
	if BOARDS.has(kind):
		return MaterialLibrary.textured(kind, BOARDS[kind])
	var col_str: String = painted if not painted.is_empty() else str(entry.get("colour", entry.get("tint", "8a857c")))
	return MaterialLibrary.standard(Color(col_str), _as_float(entry.get("rough", 1.0), 1.0), 0, _as_float(entry.get("metal", 0.0)))


static func piece_finish(mesh: Mesh) -> Dictionary:
	var said: Material = mesh.surface_get_material(0) if mesh != null and mesh.get_surface_count() > 0 else null
	return TypedRead.dict(TypedRead.dict(spec_doc(), "pieces"), said.resource_name) if said != null else {}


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
		var grain := lerpf(mean.r * 0.299 + mean.g * 0.587 + mean.b * 0.114, 0.78, 0.5)
		mean = mean.lerp(Color(grain, grain, grain), TypedRead.num(entry, "coat"))
	return (mean * tint).linear_to_srgb()
