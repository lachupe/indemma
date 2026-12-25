class_name WaterLook
extends RefCounted

const SHALLOWS: int = 5
const RAPIDS: int = 6
const PEAT_FOAM: float = 0.25
const SHALLOW_SHARES: Dictionary = {FloorSlots.BED_CLEAR_KIND: 0.35, FloorSlots.BED_STREAM_KIND: 0.18}

static func sheet_inputs(params: Dictionary, terrain_type: int, floor_kind: int) -> Dictionary:
	var inputs: Dictionary = {}
	for key: StringName in [&"map_origin", &"room_scale", &"flow_north", &"flow_south", &"open_sea", &"sea_color", &"caustics"]:
		if params.has(key):
			inputs[key] = params[key]
	if terrain_type not in FloorSlots.WATER_TYPES:
		return inputs
	var pace: float = (params.get(&"flow_direction", Vector2.ZERO) as Vector2).length()
	var still: float = 1.0 - smoothstep(0.12, 0.6, pace)
	var calm: float = 1.0 - smoothstep(0.25, 0.9, pace)
	var swift: float = smoothstep(1.05, 1.8, pace)
	var rapids: float = 1.0 if terrain_type == RAPIDS else 0.0
	var peat: float = clampf(float(params.get(&"marsh", 0.0)), 0.0, 1.0)
	var strength: float = lerpf(0.07, 0.04, still) * lerpf(1.0, 0.7, calm) + swift * 0.03 + rapids * 0.12
	var own_bed: bool = floor_kind == FloorSlots.BED_CLEAR_KIND or floor_kind == FloorSlots.BED_STREAM_KIND
	inputs[&"room_look"] = true
	var ground: Color = params.get(&"ground_color", Color(0.19, 0.27, 0.28)) as Color
	inputs[&"tint"] = Vector3(ground.r, ground.g, ground.b)
	inputs[&"wave_gain"] = Vector2(strength, strength * 0.35)
	inputs[&"rapids"] = rapids
	inputs[&"peat"] = peat
	inputs[&"shallow_share"] = SHALLOW_SHARES.get(floor_kind, 0.55)
	inputs[&"depth_reach"] = 8.0 if own_bed else lerpf(3.4, 5.5, peat)
	inputs[&"foam_gain"] = PEAT_FOAM * (1.0 - peat) if terrain_type == SHALLOWS else 1.0
	return inputs

static func fit_sheet(material: ShaderMaterial, sheet: MeshInstance3D) -> void:
	var picture: FloorPicture = FloorPicture.of(material)
	var seen: Dictionary = FloorSlots.picture_inputs(picture)
	for name: StringName in [&"floor_where", &"where_uv", &"has_where"]:
		if seen.has(name):
			material.set_shader_parameter(name, seen[name])
	sheet.visible = true
