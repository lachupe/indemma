class_name LandMaterials
extends RefCounted

const PATH: String = "res://data/render/land_tiles.json"
const LOOK_PATH: String = "res://assets/floors/land_look.dds"
const SLOPE_PATH: String = "res://assets/floors/land_slope.dds"
const ROCK_TILE: int = 33

static func bind(materials: Array[ShaderMaterial]) -> void:
	var data: Dictionary = TypedRead.dict_of(JsonFile.cached(PATH))
	var bases: Array[Vector4] = _vectors(TypedRead.arr(data, "bases"))
	var flat: Array = TypedRead.arr(data, "flat")
	var slope_on: bool = RenderPath.method() != "gl_compatibility"
	KitLoad.late(LOOK_PATH, _bind_picture.bind(materials, &"land_look"))
	if slope_on:
		KitLoad.late(SLOPE_PATH, _bind_picture.bind(materials, &"land_slope"))
	var kerb: Array[Vector4] = [_row(bases, 4), _row(bases, 5)]
	var tile: Array[Vector4] = _vectors(TypedRead.arr(data, "tiles"))
	var mean: Array[Vector4] = _vectors(TypedRead.arr(data, "means"))
	var spot: Array[Vector4] = _vectors(TypedRead.arr(data, "spots"))
	var way: Array[Vector4] = _vectors(TypedRead.arr(data, "ways"))
	for material: ShaderMaterial in materials:
		material.set_shader_parameter(&"land_tile", tile)
		material.set_shader_parameter(&"land_mean", mean)
		material.set_shader_parameter(&"spot_row", spot)
		material.set_shader_parameter(&"way_row", way)
		material.set_shader_parameter(&"earth_base", _row(bases, 0))
		material.set_shader_parameter(&"leaf_base", _row(bases, 1))
		material.set_shader_parameter(&"mud_base", _row(bases, 2))
		material.set_shader_parameter(&"sand_base", _row(bases, 3))
		material.set_shader_parameter(&"kerb_base", kerb)
		material.set_shader_parameter(&"rock_tile", ROCK_TILE)
		material.set_shader_parameter(&"crowns_mean", TypedRead.num_of(flat[0]) if flat.size() > 0 else 0.0)
		material.set_shader_parameter(&"hollow_mean", TypedRead.num_of(flat[1]) if flat.size() > 1 else 0.0)

static func _bind_picture(picture: Resource, materials: Array[ShaderMaterial], parameter: StringName) -> void:
	for material: ShaderMaterial in materials:
		material.set_shader_parameter(parameter, picture as Texture2DArray)

static func pictures() -> PackedStringArray:
	var out: PackedStringArray = [LOOK_PATH]
	if RenderPath.method() != "gl_compatibility":
		out.append(SLOPE_PATH)
	return out

static func _row(rows: Array[Vector4], at: int) -> Vector4:
	return rows[at] if at < rows.size() else Vector4.ZERO

static func _vectors(rows: Array) -> Array[Vector4]:
	var out: Array[Vector4] = []
	for each: Variant in rows:
		var values: Array = TypedRead.arr_of(each)
		if values.size() < 4:
			out.append(Vector4.ZERO)
		else:
			out.append(Vector4(TypedRead.num_of(values[0]), TypedRead.num_of(values[1]), TypedRead.num_of(values[2]), TypedRead.num_of(values[3])))
	return out
