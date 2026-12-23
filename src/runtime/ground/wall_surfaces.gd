class_name WallSurfaces
extends RefCounted

const TABLE: String = "res://data/props/wall_surfaces.json"
const SHADER: Shader = preload("res://src/runtime/world/shaders/palette_scan.gdshader")
const CUT_SHADER: Shader = preload("res://src/runtime/world/shaders/palette_scan_cut.gdshader")
const KITS: String = "/wallkits/"
const PICTURE_END: String = "_Image_0."
const KINDS: Array[String] = ["stone", "dressed", "field"]

static func table() -> Dictionary:
	return TypedRead.dict_of(JsonFile.fixed(TABLE))

static func map_of(picture: String) -> String:
	if not KITS in picture:
		return ""
	var model: String = picture.get_slice(KITS, 1).get_slice(PICTURE_END, 0)
	var maps: Dictionary = TypedRead.dict(table(), "maps")
	for name: String in maps:
		if model in TypedRead.strings(TypedRead.dict(maps, name), "models"):
			return name
	return ""

static func scans(shader: Shader) -> bool:
	return shader == SHADER or shader == CUT_SHADER

static func lay(material: ShaderMaterial, picture: String) -> bool:
	var name: String = map_of(picture)
	if name.is_empty():
		return false
	var doc: Dictionary = table()
	var pack: Dictionary = TypedRead.dict(doc, "pack")
	var folder: String = "res://%s/" % TypedRead.text(pack, "folder")
	var albedo := _picture(folder + TypedRead.text(pack, "albedo")) as TextureLayered
	var normals := _picture(folder + TypedRead.text(pack, "normals")) as TextureLayered
	var mapped := _picture(folder + name + ".webp") as Texture2D
	if albedo == null or normals == null or mapped == null:
		return false
	var worn: Dictionary = TypedRead.dict(TypedRead.dict(doc, "wears"), TypedRead.text(TypedRead.dict(TypedRead.dict(doc, "maps"), name), "wears"))
	var layers := Vector3.ZERO
	var bumps := Vector3.ZERO
	var grains := Vector3.ZERO
	for index: int in range(KINDS.size()):
		var made: Dictionary = TypedRead.dict(TypedRead.dict(doc, "materials"), TypedRead.text(worn, KINDS[index]))
		layers[index] = float(layer_of(doc, TypedRead.text(made, "layer")))
		bumps[index] = TypedRead.num(made, "bump", 1.0)
		grains[index] = TypedRead.num(made, "grain", 1.0)
	material.shader = SHADER
	material.set_shader_parameter("scan_albedo_height", albedo)
	material.set_shader_parameter("scan_normal_rough", normals)
	material.set_shader_parameter("surface_map", mapped)
	material.set_shader_parameter("scan_layers", layers)
	material.set_shader_parameter("scan_bumps", bumps)
	material.set_shader_parameter("scan_grains", grains)
	return true

static func layer_of(doc: Dictionary, id: String) -> int:
	var layers: Array = TypedRead.arr(doc, "layers")
	for index: int in range(layers.size()):
		if TypedRead.text(TypedRead.dict_of(layers[index]), "id") == id:
			return index
	return -1

static func _picture(path: String) -> Texture:
	return load(path) as Texture if ResourceLoader.exists(path) else null
