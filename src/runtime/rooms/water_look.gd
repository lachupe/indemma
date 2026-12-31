class_name WaterLook
extends RefCounted
const LapSpy_water_look = preload("res://tools/lap_spy.gd")

const SHALLOWS: int = 5
const RAPIDS: int = 6
const PEAT_FOAM: float = 0.25
const SHALLOW_SHARES: Dictionary = {FloorSlots.BED_CLEAR_KIND: 0.35, FloorSlots.BED_STREAM_KIND: 0.18}

static func sheet_inputs(params: Dictionary, terrain_type: int, floor_kind: int) -> Dictionary:
	LapSpy_water_look.lap("water_look:10")
	var inputs: Dictionary = {}
	LapSpy_water_look.lap("water_look:11")
	for key: StringName in [&"map_origin", &"room_scale", &"flow_north", &"flow_south", &"open_sea", &"sea_color", &"caustics"]:
		LapSpy_water_look.lap("water_look:12")
		if params.has(key):
			LapSpy_water_look.lap("water_look:13")
			inputs[key] = params[key]
	LapSpy_water_look.lap("water_look:14")
	if terrain_type not in FloorSlots.WATER_TYPES:
		LapSpy_water_look.lap("water_look:15")
		return inputs
	LapSpy_water_look.lap("water_look:16")
	var pace: float = (params.get(&"flow_direction", Vector2.ZERO) as Vector2).length()
	LapSpy_water_look.lap("water_look:17")
	var still: float = 1.0 - smoothstep(0.12, 0.6, pace)
	LapSpy_water_look.lap("water_look:18")
	var calm: float = 1.0 - smoothstep(0.25, 0.9, pace)
	LapSpy_water_look.lap("water_look:19")
	var swift: float = smoothstep(1.05, 1.8, pace)
	LapSpy_water_look.lap("water_look:20")
	var rapids: float = 1.0 if terrain_type == RAPIDS else 0.0
	LapSpy_water_look.lap("water_look:21")
	var peat: float = clampf(float(params.get(&"marsh", 0.0)), 0.0, 1.0)
	LapSpy_water_look.lap("water_look:22")
	var strength: float = lerpf(0.07, 0.04, still) * lerpf(1.0, 0.7, calm) + swift * 0.03 + rapids * 0.12
	LapSpy_water_look.lap("water_look:23")
	var own_bed: bool = floor_kind == FloorSlots.BED_CLEAR_KIND or floor_kind == FloorSlots.BED_STREAM_KIND
	LapSpy_water_look.lap("water_look:24")
	inputs[&"room_look"] = true
	LapSpy_water_look.lap("water_look:25")
	var ground: Color = params.get(&"ground_color", Color(0.19, 0.27, 0.28)) as Color
	LapSpy_water_look.lap("water_look:26")
	inputs[&"tint"] = Vector3(ground.r, ground.g, ground.b)
	LapSpy_water_look.lap("water_look:27")
	inputs[&"wave_gain"] = Vector2(strength, strength * 0.35)
	LapSpy_water_look.lap("water_look:28")
	inputs[&"rapids"] = rapids
	LapSpy_water_look.lap("water_look:29")
	inputs[&"peat"] = peat
	LapSpy_water_look.lap("water_look:30")
	inputs[&"shallow_share"] = SHALLOW_SHARES.get(floor_kind, 0.55)
	LapSpy_water_look.lap("water_look:31")
	inputs[&"depth_reach"] = 8.0 if own_bed else lerpf(3.4, 5.5, peat)
	LapSpy_water_look.lap("water_look:32")
	inputs[&"foam_gain"] = PEAT_FOAM * (1.0 - peat) if terrain_type == SHALLOWS else 1.0
	LapSpy_water_look.lap("water_look:33")
	return inputs

static func fit_sheet(material: ShaderMaterial, sheet: MeshInstance3D) -> void:
	LapSpy_water_look.lap("water_look:36")
	var picture: FloorPicture = FloorPicture.of(material)
	LapSpy_water_look.lap("water_look:37")
	var seen: Dictionary = FloorSlots.picture_inputs(picture)
	LapSpy_water_look.lap("water_look:38")
	for name: StringName in [&"floor_where", &"where_uv", &"has_where"]:
		LapSpy_water_look.lap("water_look:39")
		if seen.has(name):
			LapSpy_water_look.lap("water_look:40")
			material.set_shader_parameter(name, seen[name])
	LapSpy_water_look.lap("water_look:41")
	sheet.visible = true
