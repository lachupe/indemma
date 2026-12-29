class_name WallSurfaces
extends RefCounted

const TABLE: String = "res://data/props/wall_surfaces.json"
const PICTURES: String = "/" + WallKits.FOLDER
const PICTURE_END: String = "_Image_0."
const KINDS: Array[String] = ["stone", "dressed", "field"]
const ASKED: StringName = &"wall_surface"
const PACKED: Dictionary[String, String] = {"scan_albedo_height": "albedo", "scan_normal_rough": "normals"}
const MAP: String = "surface_map"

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
	if GraphicsSettings.live_ground_fine():
		_ask(material)
	return material

static func follow_ground_fine() -> void:
	var on: bool = GraphicsSettings.live_ground_fine()
	for material: ShaderMaterial in Palette.marked(ASKED):
		if on and material.shader == Palette.SHADER:
			_ask(material)
		elif not on and material.shader == Palette.SCAN_SHADER:
			Palette.lift_scan(material, PACKED.keys() + [MAP])

static func _ask(material: ShaderMaterial) -> void:
	var name: String = material.get_meta(ASKED)
	var pictures: Dictionary[String, String] = pictures_of(name)
	var values: Dictionary[String, Variant] = numbers(name)
	var whole: int = values.size() + pictures.size()
	for field: String in pictures:
		KitLoad.late(pictures[field], _arrived.bind(material, values, field, whole))

static func pictures_of(name: String) -> Dictionary[String, String]:
	var pack: Dictionary = TypedRead.dict(table(), "pack")
	var folder: String = "res://%s/" % TypedRead.text(pack, "folder")
	var out: Dictionary[String, String] = {MAP: folder + name + ".webp"}
	for field: String in PACKED:
		out[field] = folder + TypedRead.text(pack, PACKED[field])
	return out

static func pictures() -> PackedStringArray:
	var out := PackedStringArray()
	for name: String in TypedRead.dict(table(), "maps"):
		for path: String in pictures_of(name).values():
			if not path in out:
				out.append(path)
	return out

static func _arrived(picture: Resource, material: ShaderMaterial, values: Dictionary[String, Variant], field: String, whole: int) -> void:
	if picture == null:
		return
	values[field] = picture
	if values.size() == whole and GraphicsSettings.live_ground_fine():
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
