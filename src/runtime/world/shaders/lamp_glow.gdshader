shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley;

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"

global uniform float night_glow;
instance uniform vec3 glow_tint = vec3(1.0, 0.72, 0.32);
instance uniform float night_only = 0.0;
instance uniform float glow_strength = 1.0;

#include "res://src/runtime/world/shaders/rock_held.gdshaderinc"

void vertex() {
	if (held_gone(NODE_POSITION_WORLD, MAIN_CAM_INV_VIEW_MATRIX[3].xyz)) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float active = mix(1.0, night_glow, night_only);
	vec3 base = srgb_in(glow_tint);
	vec3 dark_glass = base * 0.16;
	ALBEDO = to_output(mix(dark_glass, base * 0.45, active));
	ROUGHNESS = mix(0.22, 0.35, active);
	SPECULAR = 0.5;
	float gain = OUTPUT_IS_SRGB ? 1.0 : 2.8;
	EMISSION = base * (active * glow_strength * gain);
}
