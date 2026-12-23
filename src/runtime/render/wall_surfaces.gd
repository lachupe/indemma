class_name WallSurfaces
extends RefCounted

const TABLE: String = "res://data/props/wall_surfaces.json"
const PICTURES: String = "/" + WallKits.FOLDER
const PICTURE_END: String = "_Image_0."
const KINDS: Array[String] = ["stone", "dressed", "field"]
const ASKED: StringName = &"wall_surface"

static func table() -> Dictionary:
	return TypedRead.dict_of(JsonFile.fixed(TABLE))

static func map_of(picture: String) -> String:
	if not PICTURES in picture:
		return ""
	var model: String = picture.get_slice(PICTURES, 1).get_slice(PICTURE_END, 0)
	var maps: Dictionary = TypedRead.dict(table(), "maps")
	for name: String in maps:
		if model in TypedRead.strings(TypedRead.dict(maps, name), "models"):
			return name
	return ""

static func dressed(material: ShaderMaterial) -> ShaderMaterial:
	var picture := material.get_shader_parameter("source_texture") as Texture2D
	if material.shader != Palette.SHADER or picture == null or material.has_meta(ASKED):
		return material
	Palette.with_relief(material)
	var name: String = map_of(picture.resource_path)
	if name.is_empty():
		return material
	material.set_meta(ASKED, name)
	var pack: Dictionary = TypedRead.dict(table(), "pack")
	var folder: String = "res://%s/" % TypedRead.text(pack, "folder")
	var pictures: Dictionary[String, String] = {
		"scan_albedo_height": folder + TypedRead.text(pack, "albedo"),
		"scan_normal_rough": folder + TypedRead.text(pack, "normals"),
		"surface_map": folder + name + ".webp",
	}
	var values: Dictionary[String, Variant] = numbers(name)
	var whole: int = values.size() + pictures.size()
	for field: String in pictures:
		KitLoad.late(pictures[field], _arrived.bind(material, values, field, whole))
	return material

static func _arrived(picture: Resource, material: ShaderMaterial, values: Dictionary[String, Variant], field: String, whole: int) -> void:
	if picture == null:
		return
	values[field] = picture
	if values.size() == whole:
		Palette.lay_scan(material, values)

static func numbers(name: String) -> Dictionary[String, Variant]:
	var doc: Dictionary = table()
	var worn: Dictionary = TypedRead.dict(TypedRead.dict(doc, "wears"), TypedRead.text(TypedRead.dict(TypedRead.dict(doc, "maps"), name), "wears"))
	var layers := Vector3.ZERO
	var bumps := Vector3.ZERO
	var grains := Vector3.ZERO
	for index: int in range(KINDS.size()):
		var made: Dictionary = TypedRead.dict(TypedRead.dict(doc, "materials"), TypedRead.text(worn, KINDS[index]))
		layers[index] = float(layer_of(doc, TypedRead.text(made, "layer")))
		bumps[index] = TypedRead.num(made, "bump", 1.0)
		grains[index] = TypedRead.num(made, "grain", 1.0)
	return {"scan_layers": layers, "scan_bumps": bumps, "scan_grains": grains}

static func layer_of(doc: Dictionary, id: String) -> int:
	var layers: Array = TypedRead.arr(doc, "layers")
	for index: int in range(layers.size()):
		if TypedRead.text(TypedRead.dict_of(layers[index]), "id") == id:
			return index
	return -1
