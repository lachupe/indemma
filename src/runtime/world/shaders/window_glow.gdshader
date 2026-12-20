shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley;

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"

#include "res://src/runtime/houses/shaders/house_cutaway.gdshaderinc"

#include "res://src/runtime/houses/shaders/house_activity.gdshaderinc"
global uniform float night_glow;
varying vec3 pane_position;

varying vec4 pane_meta;

void vertex() {
	pane_meta = INSTANCE_CUSTOM;
	pane_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (house_blocking(pane_position, INV_VIEW_MATRIX[0].xyz, FRAGCOORD.xy)) {
		discard;
	}
	vec2 uv = UV;
	float round_flag = pane_meta.b;
	float wood = 0.0;
	float lead = 0.0;
	if (round_flag > 0.5) {
		vec2 d = uv - vec2(0.5);
		float r = length(d);
		if (r > 0.5) {
			discard;
		}
		float rim = step(0.41, r);
		float bar_v = step(abs(d.x), 0.036);
		float bar_h = step(abs(d.y), 0.036);
		wood = clamp(rim + bar_v + bar_h, 0.0, 1.0);
		float ring_in = step(abs(r - 0.24), 0.014);
		lead = clamp(ring_in, 0.0, 1.0) * (1.0 - wood);
	} else {
		float frame_x = step(uv.x, 0.09) + step(0.91, uv.x);
		float frame_y = step(uv.y, 0.08) + step(0.92, uv.y);
		float bar_v = step(abs(uv.x - 0.5), 0.032);
		float bar_h = step(abs(uv.y - 0.5), 0.032);
		wood = clamp(frame_x + frame_y + bar_v + bar_h, 0.0, 1.0);
		float sub_v = step(abs(uv.x - 0.295), 0.012) + step(abs(uv.x - 0.705), 0.012);
		float sub_h = step(abs(uv.y - 0.29), 0.012) + step(abs(uv.y - 0.71), 0.012);
		lead = clamp(sub_v + sub_h, 0.0, 1.0) * (1.0 - wood);
	}
	int profile = int(round(pane_meta.a * 4.0));
	float lit_flag = profile == 0 ? pane_meta.r : fire_light(profile, pane_meta.r);
	float warmth = pane_meta.g;
	float active = night_glow * lit_flag;
	float radial = 1.0 - clamp(length((uv - vec2(0.5, 0.62)) * vec2(1.4, 1.25)), 0.0, 1.0);
	float hearth = mix(0.62, 1.22, smoothstep(0.0, 1.0, radial));
	vec3 glass_day = srgb_in(vec3(0.07, 0.09, 0.12));
	vec3 timber = srgb_in(vec3(0.15, 0.11, 0.08));
	vec3 lead_col = srgb_in(vec3(0.09, 0.08, 0.07));
	vec3 warm_a = srgb_in(vec3(1.0, 0.44, 0.09));
	vec3 warm_b = srgb_in(vec3(1.0, 0.62, 0.18));
	vec3 glow_colour = mix(warm_a, warm_b, warmth) * hearth;
	vec3 surface = mix(glass_day, lead_col, lead);
	surface = mix(surface, timber, wood);
	ALBEDO = to_output(surface);
	ROUGHNESS = mix(mix(0.18, 0.55, lead), 0.88, wood);
	SPECULAR = mix(mix(0.72, 0.35, lead), 0.12, wood);
	float gain = OUTPUT_IS_SRGB ? 1.0 : 1.85;
	float pane_mask = (1.0 - wood) * (1.0 - lead * 0.82);
	EMISSION = glow_colour * (pane_mask * active * gain);
}
