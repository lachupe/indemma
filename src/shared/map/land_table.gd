class_name LandTable
extends RefCounted

const NEAR_FADE: float = 0.0
const FAR_FADE: float = 0.5
const BAKE_SET: Dictionary = {"split_on": false, "ring_half": 10000000.0, "skirt_depth": 0.0, "inner": Vector4(0.0, 0.0, 0.0, 0.0), "cutaway": 0.0}
const FAR_SET: Dictionary = {"world_on": 1.0, "world_focus": Vector2(0.0, 0.0), "world_focus_height": 0.0, "world_ramp_near": 0.0, "world_ramp_far": 0.0, "look_at": Vector3(0.0, 0.0, 0.0), "orthographic": 1.0, "ring_centre": Vector2(0.0, 0.0), "coarse": 1.0, "near_rect": Vector4(0.0, 0.0, 0.0, 0.0), "near_cuts_on": false, "ground_fine_on": true, "field_fade": 0.5}
const FAR_GLOBALS: Dictionary = {"water_level_rect": Vector4(0.0, 0.0, 0.0, 0.0), "water_detail": 0.0, "land_clock": 0.0}
const GROUND_MAPS: Dictionary[String, String] = {"gs_albedo_map": "res://assets/ground/ground_albedo_height.webp", "gs_normal_map": "res://assets/ground/ground_normals.webp"}

static func ground_picture(parameter: String) -> Texture:
	match parameter:
		"gs_albedo_map":
			return load("res://assets/ground/ground_albedo_height.webp") as Texture if ResourceLoader.exists("res://assets/ground/ground_albedo_height.webp") else null
		"gs_normal_map":
			return load("res://assets/ground/ground_normals.webp") as Texture if ResourceLoader.exists("res://assets/ground/ground_normals.webp") else null
	return null
