shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded, shadows_disabled;

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform vec4 colour : source_color = vec4(0.94, 0.95, 0.98, 1.0);
uniform float strength = 0.5;
uniform float grow = 0.02;

void vertex() {
	VERTEX += NORMAL * grow;
}

void fragment() {
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	float shimmer = 0.85 + 0.15 * sin(TIME * 2.0 + VERTEX.y * 6.0);
	ALBEDO = to_output(srgb_in(colour.rgb) * (0.12 + rim) * strength * shimmer);
	ALPHA = 1.0;
}
