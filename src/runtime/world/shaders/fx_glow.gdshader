shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/hash_noise.gdshaderinc"

uniform vec4 colour : source_color = vec4(0.8, 0.86, 0.95, 1.0);
uniform float strength = 1.0;
uniform float core = 0.35;
uniform float flicker = 0.0;
uniform float seed = 0.0;

float glow_noise(float t) {
	int i = int(floor(t));
	float f = fract(t);
	f = f * f * (3.0 - 2.0 * f);
	return mix(cell_hash(ivec2(i, int(seed * 97.0))), cell_hash(ivec2(i + 1, int(seed * 97.0))), f);
}

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX[3].xyz += normalize(-MODELVIEW_MATRIX[3].xyz + vec3(0.0, 0.0, 0.00001)) * length(MODEL_MATRIX[0].xyz) * 0.5;
}

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float halo = pow(clamp(1.0 - r, 0.0, 1.0), 2.0);
	float centre = (1.0 - smoothstep(0.0, core * 0.6 + 0.001, r)) * step(0.001, core);
	float wobble = 1.0 - flicker * glow_noise(TIME * 14.0) * 0.7;
	vec3 tint = srgb_in(colour.rgb);
	vec3 lit = (tint * halo * 0.85 + mix(tint, vec3(1.0), 0.6) * centre * 0.6) * clamp(strength, 0.0, 1.6) * wobble;
	ALBEDO = to_output(lit);
	ALPHA = 1.0;
}
