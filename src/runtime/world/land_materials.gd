class_name LandMaterials
extends RefCounted

const GROUNDS: int = 0
const ROADS: int = 28
const FACES: int = 43
const ROWS: int = 49
const KEY: String = "land"
const WEAR_ROWS: int = 4

static func land() -> Dictionary:
	return TypedRead.dict(FloorSlots.table(), KEY)

static func bind(materials: Array[ShaderMaterial]) -> void:
	var shared: Dictionary[StringName, Variant] = uniforms()
	var arrays: Dictionary[StringName, Texture] = FloorSlots.arrays()
	var slope_on: bool = RenderPath.method() != "gl_compatibility"
	for material: ShaderMaterial in materials:
		material.set_shader_parameter(&"floor_look", arrays[&"floor_look"])
		if slope_on:
			material.set_shader_parameter(&"floor_slope", arrays[&"floor_slope"])
		for key: StringName in shared:
			material.set_shader_parameter(key, shared[key])

static func uniforms() -> Dictionary[StringName, Variant]:
	var data: Dictionary = land()
	var tile: Array[Vector4] = []
	var base: Array[Vector4] = []
	var tint: Array[Vector4] = []
	var mean: Array[Vector4] = []
	var way: Array[Vector4] = []
	tile.resize(ROWS)
	base.resize(ROWS)
	tint.resize(ROWS)
	mean.resize(ROWS)
	way.resize(FACES - ROADS)
	var grounds: Dictionary = TypedRead.dict(data, "grounds")
	for id: int in range(ROADS - GROUNDS):
		var row: Dictionary = TypedRead.dict(grounds, str(id))
		var at: int = GROUNDS + id
		tile[at] = _tile(row, TypedRead.num(row, "period", 8.0))
		base[at] = _with_w(TypedRead.arr(row, "base"), TypedRead.num(row, "litter"))
		tint[at] = _with_w(TypedRead.arr(row, "tint"), TypedRead.num(row, "crop"))
		mean[at] = _with_w(TypedRead.arr(row, "mean"), 0.0)
	var roads: Dictionary = TypedRead.dict(data, "roads")
	for id: int in range(FACES - ROADS):
		var row: Dictionary = TypedRead.dict(roads, str(id))
		var at: int = ROADS + id
		var light: Array = TypedRead.arr(row, "light")
		tile[at] = _tile(row, TypedRead.num(row, "period", 8.0))
		base[at] = _with_w(TypedRead.arr(row, "base"), TypedRead.num_of(light[0]) if light.size() > 1 else 0.0)
		tint[at] = _with_w(TypedRead.arr(row, "tint"), TypedRead.num_of(light[1]) if light.size() > 1 else 0.0)
		mean[at] = _with_w(TypedRead.arr(row, "mean"), 0.0)
		way[id] = Vector4(TypedRead.num(row, "soft"), TypedRead.num(row, "wander"), TypedRead.num(row, "rut"), TypedRead.num(row, "crown"))
	var faces: Dictionary = TypedRead.dict(data, "faces")
	for id: int in range(ROWS - FACES):
		var row: Dictionary = TypedRead.dict(faces, str(id))
		var at: int = FACES + id
		var period: Array = TypedRead.arr(row, "period")
		var along: float = TypedRead.num_of(period[0], 1.0) if period.size() > 1 else 1.0
		var up: float = TypedRead.num_of(period[1], 1.0) if period.size() > 1 else 1.0
		tile[at] = _tile(row, along)
		base[at] = _with_w(TypedRead.arr(row, "base"), 0.0)
		tint[at] = _with_w(TypedRead.arr(row, "tint"), 0.0)
		mean[at] = _with_w(TypedRead.arr(row, "mean"), 1.0 / maxf(up, 0.001))
	var wear: Array[Vector4] = []
	for each: Variant in TypedRead.arr(data, "wear"):
		wear.append(_vector4(TypedRead.arr_of(each)))
	wear.resize(WEAR_ROWS)
	var crop: Dictionary = TypedRead.dict(data, "crop")
	var colour: Vector4 = _with_w(TypedRead.arr(crop, "colour"), 0.0)
	var result: Dictionary[StringName, Variant] = {}
	result[&"land_tile"] = tile
	result[&"land_base"] = base
	result[&"land_tint"] = tint
	result[&"land_mean"] = mean
	result[&"land_way"] = way
	result[&"land_wear"] = wear
	result[&"land_crop"] = Vector3(colour.x, colour.y, colour.z)
	result[&"land_crop_spacing"] = TypedRead.num(crop, "spacing", 1.0)
	return result

static func _tile(row: Dictionary, period: float) -> Vector4:
	return Vector4(TypedRead.num(row, "layer"), 1.0 / maxf(period, 0.001), TypedRead.num(row, "slope_scale", 1.0), TypedRead.num(row, "turn"))

static func _with_w(values: Array, w: float) -> Vector4:
	if values.size() < 3:
		return Vector4(0.0, 0.0, 0.0, w)
	return Vector4(TypedRead.num_of(values[0]), TypedRead.num_of(values[1]), TypedRead.num_of(values[2]), w)

static func _vector4(values: Array) -> Vector4:
	if values.size() < 4:
		return Vector4.ZERO
	return Vector4(TypedRead.num_of(values[0]), TypedRead.num_of(values[1]), TypedRead.num_of(values[2]), TypedRead.num_of(values[3]))
