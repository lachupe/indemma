shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley;

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"

#include "res://src/runtime/houses/shaders/house_cutaway.gdshaderinc"

#include "res://src/runtime/houses/shaders/archet_view.gdshaderinc"

global uniform float night_glow;
uniform float house_dark = 0.0;
const float VIEW_FROM = 8.0;
const float VIEW_MIDDLE = 16.0;
varying vec3 pane_position;
varying vec3 pane_centre;
varying vec3 pane_outward;

varying vec4 pane_meta;

void vertex() {
	pane_meta = INSTANCE_CUSTOM;
	pane_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pane_centre = MODEL_MATRIX[3].xyz;
	pane_outward = MODEL_MATRIX[2].xyz;
}

vec3 view_beyond(vec3 eye, vec3 at, vec3 centre, vec3 outward, float middle, float night) {
	vec3 right = cross(outward, vec3(0.0, 1.0, 0.0));
	vec3 ray = normalize(at - eye);
	vec3 off = at - centre;
	float side = outward.z < -0.5 ? 0.0 : (outward.x > 0.0 ? 1.0 : -1.0);
	return archet_view(vec2(middle + dot(off, right), VIEW_EYE + off.y), vec3(dot(ray, right), ray.y, dot(ray, outward)), side, night);
}

void fragment() {
	if (house_blocking(pane_position, INV_VIEW_MATRIX[0].xyz, FRAGCOORD.xy) || house_thinned(pane_position, FRAGCOORD.xy)) {
		discard;
	}
	vec2 uv = UV;
	if (pane_meta.b > VIEW_FROM) {
		if (length(uv - vec2(0.5)) > 0.5) {
			discard;
		}
		ALBEDO = vec3(0.0);
		ROUGHNESS = 0.2;
		SPECULAR = 0.3;
		EMISSION = to_output(view_beyond(INV_VIEW_MATRIX[3].xyz, pane_position, pane_centre, normalize(pane_outward), pane_meta.b - VIEW_MIDDLE, night_glow));
	} else {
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
		float lit_flag = pane_meta.r;
		float warmth = pane_meta.g;
		float active = night_glow * lit_flag * (1.0 - house_dark);
		float radial = 1.0 - clamp(length((uv - vec2(0.5, 0.62)) * vec2(1.4, 1.25)), 0.0, 1.0);
		float hearth = mix(0.62, 1.22, smoothstep(0.0, 1.0, radial));
		vec3 glass_day = srgb_in(vec3(0.07, 0.09, 0.12));
		vec3 timber = srgb_in(vec3(0.15, 0.11, 0.08));
		vec3 lead_col = srgb_in(vec3(0.09, 0.08, 0.07));
		vec3 warm_a = srgb_in(vec3(1.0, 0.44, 0.09));
		vec3 warm_b = srgb_in(vec3(1.0, 0.62, 0.18));
		vec3 glow_colour = to_output(mix(warm_a, warm_b, warmth)) * hearth;
		vec3 surface = mix(glass_day, lead_col, lead);
		surface = mix(surface, timber, wood);
		ALBEDO = to_output(surface);
		ROUGHNESS = mix(mix(0.18, 0.55, lead), 0.88, wood);
		SPECULAR = mix(mix(0.72, 0.35, lead), 0.12, wood);
		float gain = OUTPUT_IS_SRGB ? 1.0 : 1.2;
		float pane_mask = (1.0 - wood) * (1.0 - lead * 0.82);
		EMISSION = glow_colour * (pane_mask * active * gain);
	}
}
