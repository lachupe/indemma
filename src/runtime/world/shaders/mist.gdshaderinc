#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform vec4 colour : source_color = vec4(0.83, 0.86, 0.87, 1.0);
uniform float opacity = 0.5;
uniform float drift = 0.18;
uniform float overlap = 0.19;
uniform float near_from = 0.0;
uniform float near_to = 0.0;
uniform float near_least = 1.0;
uniform vec4 glint : source_color = vec4(0.83, 0.86, 0.87, 1.0);
uniform float shimmer = 0.0;

varying vec3 world;

#include "res://src/runtime/world/shaders/hash_noise.gdshaderinc"

float noise(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell_hash(i), cell_hash(i + ivec2(1, 0)), f.x), mix(cell_hash(i + ivec2(0, 1)), cell_hash(i + ivec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * drift;
	vec2 p = world.xz * 0.2 + vec2(0.0, world.y * 0.35);
	float n = noise(p + vec2(t, t * 0.6)) * 0.6 + noise(p * 2.3 - vec2(t * 1.3, -t * 0.7)) * 0.4;
	float breath = 0.85 + 0.15 * sin(TIME * 0.4 + world.x * 0.05);
	float rise = smoothstep(0.2, 0.55, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y));
	float ends = smoothstep(0.0, 1.0, (UV.x + overlap) / (2.0 * overlap))
		* smoothstep(0.0, 1.0, (1.0 + overlap - UV.x) / (2.0 * overlap));
	float wander = shimmer * smoothstep(0.3, 0.9, noise(p * 0.7 + vec2(-t * 2.1, t * 1.7)))
		* (0.6 + 0.4 * sin(TIME * 0.9 + world.z * 0.11));
	ALBEDO = to_output(srgb_in(mix(colour.rgb, glint.rgb, wander)));
	float near = near_to > near_from
		? mix(near_least, 1.0, smoothstep(near_from, near_to, distance(world, CAMERA_POSITION_WORLD))) : 1.0;
#ifdef MIST_EDGE_THIN
	float edge_on = smoothstep(0.08, 0.4, abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), VIEW)))
		* mix(1.0, 0.22, smoothstep(0.3, 0.8, normalize(CAMERA_POSITION_WORLD - world).y));
#else
	float edge_on = 1.0;
#endif
	ALPHA = clamp(edge_on * opacity * COLOR.a * rise * ends * breath * near * smoothstep(0.2, 0.75, n), 0.0, 1.0);
}
