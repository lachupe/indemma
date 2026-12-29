shader_type spatial;

#include "res://src/runtime/world/shaders/sight_cone.gdshaderinc"
uniform float over_head = 1.0;

uniform sampler2DArray gs_albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray gs_normal_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float crowned = 0.0;
varying vec3 at;
varying vec3 way;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec4 round_about(sampler2DArray map, float layer, vec3 w) {
	return texture(map, vec3(at.zy / 2.6, layer)) * w.x + texture(map, vec3(at.xz / 3.2, layer)) * w.y + texture(map, vec3(at.xy / 2.6, layer)) * w.z;
}

void fragment() {
	if (over_head < 1.0 && sight_dither(FRAGCOORD.xy) >= over_head) {
		discard;
	}
	vec3 w = pow(abs(normalize(way)), vec3(3.0));
	w /= w.x + w.y + w.z;
	float patch_ = 0.5 + 0.25 * sin(at.x * 1.3 + sin(at.z * 0.9)) + 0.25 * sin(at.z * 1.1 + 2.0 * sin(at.x * 0.5));
	vec4 grass = mix(round_about(gs_albedo_map, 1.0, w), round_about(gs_albedo_map, 3.0, w), 0.15 + 0.35 * patch_);
	vec4 earth = round_about(gs_albedo_map, 6.0, w);
	float bare = smoothstep(0.62, 0.45, COLOR.g) * 0.8;
	vec2 lean = mix(round_about(gs_normal_map, 1.0, w), round_about(gs_normal_map, 6.0, w), bare).xy * 2.0 - 1.0;
	vec3 turf = mix(grass.rgb * vec3(0.82, 0.84, 0.72), earth.rgb * vec3(0.72, 0.69, 0.64), bare);
	vec3 hay = mix(round_about(gs_albedo_map, 3.0, w), earth, 0.25).rgb * vec3(1.3, 1.25, 1.15);
	ALBEDO = mix(turf, hay, crowned * (1.0 - COLOR.a)) * COLOR.rgb * (0.88 + 0.24 * patch_);
	ROUGHNESS = 0.96;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(normalize(way) + vec3(lean.x, lean.y * 0.4, -lean.y) * 0.6), 0.0)).xyz);
}
