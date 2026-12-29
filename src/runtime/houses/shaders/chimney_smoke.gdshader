shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, diffuse_lambert, skip_vertex_transform;

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"

const float LIFE = 8.0;
const float RISE = 9.0;
const float SMALL = 0.5;
const float WIDE = 2.6;
const vec2 WIND = vec2(3.6, 1.5);

instance uniform vec3 smoke_look = vec3(0.52, 0.74, 0.0);
varying float thick;

void vertex() {
	float own = UV2.y;
	float age = fract(TIME / LIFE + UV2.x + smoke_look.z);
	float gust = 0.75 + 0.35 * sin(TIME * 0.23 + smoke_look.z * 6.283);
	vec3 at = vec3(0.0, RISE * (1.0 - pow(1.0 - age, 1.5)), 0.0);
	at.xz += WIND * gust * age * age;
	at.x += sin(own * 6.283 + age * 4.0) * 0.45 * age;
	at.z += cos(own * 6.283 + age * 3.0) * 0.45 * age;
	float scale = length(MODEL_MATRIX[1].xyz);
	float across = mix(SMALL, WIDE * (0.7 + 0.3 * own), sqrt(age)) * (0.5 + smoke_look.x);
	float turn = own * 6.283 + age * (own - 0.5) * 2.0;
	vec2 corner = (UV - vec2(0.5)) * mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	vec4 seen = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + at * scale, 1.0);
	seen.xy += corner * across * scale;
	VERTEX = seen.xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	thick = smoke_look.x * smoothstep(0.0, 0.08, age) * pow(1.0 - age, 1.15);
}

void fragment() {
	vec2 off = (UV - vec2(0.5)) * 2.0;
	float ragged = 0.12 * sin(off.x * 5.0 + off.y * 3.0) * sin(off.y * 6.0 - off.x * 2.0);
	float soft = smoothstep(1.0, 0.05, length(off) + ragged);
	ALBEDO = to_output(vec3(smoke_look.y, smoke_look.y * 0.985, smoke_look.y * 0.96));
	ALPHA = thick * soft * (OUTPUT_IS_SRGB ? 1.0 : 0.8);
}
