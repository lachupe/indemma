shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley;

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

global uniform float night_glow;

varying vec4 pane_meta;

void vertex() {
	pane_meta = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 uv = UV;
	float frame_x = step(uv.x, 0.09) + step(0.91, uv.x);
	float frame_y = step(uv.y, 0.08) + step(0.92, uv.y);
	float bar_v = step(abs(uv.x - 0.5), 0.032);
	float bar_h = step(abs(uv.y - 0.5), 0.032);
	float wood = clamp(frame_x + frame_y + bar_v + bar_h, 0.0, 1.0);
	float lit_flag = pane_meta.r;
	float warmth = pane_meta.g;
	float active = night_glow * lit_flag;
	float hearth = smoothstep(0.05, 0.85, uv.y) * (1.0 - abs(uv.x - 0.5) * 0.7);
	vec3 glass_day = srgb_in(vec3(0.09, 0.11, 0.14));
	vec3 timber = srgb_in(vec3(0.16, 0.12, 0.09));
	vec3 warm_a = srgb_in(vec3(1.0, 0.42, 0.08));
	vec3 warm_b = srgb_in(vec3(1.0, 0.56, 0.14));
	vec3 glow_colour = mix(warm_a, warm_b, warmth) * mix(0.75, 1.15, hearth);
	vec3 surface = mix(glass_day, timber, wood);
	ALBEDO = to_output(surface);
	ROUGHNESS = mix(0.22, 0.88, wood);
	SPECULAR = mix(0.65, 0.12, wood);
	float gain = OUTPUT_IS_SRGB ? 1.0 : 1.75;
	EMISSION = glow_colour * ((1.0 - wood) * active * gain);
}
