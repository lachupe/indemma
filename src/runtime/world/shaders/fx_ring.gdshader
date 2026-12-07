shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform vec4 colour : source_color = vec4(0.8, 0.86, 0.95, 1.0);
uniform float strength = 1.0;
uniform float progress = 0.5;
uniform float width = 0.12;
uniform float facing = 1.0;

void vertex() {
	if (facing > 0.5) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_MATRIX[3].xyz += normalize(-MODELVIEW_MATRIX[3].xyz + vec3(0.0, 0.0, 0.00001)) * length(MODEL_MATRIX[0].xyz) * 0.5;
	}
}

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float band = max(width * (1.0 - progress * 0.5), 0.01);
	float ring = (1.0 - smoothstep(0.0, band, abs(r - progress)));
	ring += (1.0 - smoothstep(0.0, progress + 0.001, r)) * 0.18 * (1.0 - progress);
	vec3 lit = srgb_in(colour.rgb) * ring * clamp(strength, 0.0, 1.6) * step(r, 1.0);
	ALBEDO = to_output(lit);
	ALPHA = 1.0;
}
