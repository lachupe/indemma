shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"

uniform vec4 rim_color : source_color = vec4(0.95, 0.78, 0.35, 1.0);
uniform float rim_power : hint_range(0.5, 6.0) = 2.2;
uniform float rim_strength : hint_range(0.0, 2.0) = 0.9;
uniform float rim_fill : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float f = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), rim_power);
	ALBEDO = to_output(srgb_in(rim_color.rgb));
	ALPHA = clamp(mix(f, 1.0, rim_fill) * rim_strength * rim_color.a, 0.0, 0.95);
}
