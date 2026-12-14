
const float EDGE_WANDER = 3.6;

#include "res://src/runtime/world/shaders/hash_noise.gdshaderinc"

float edge_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	ivec2 c = ivec2(i);
	return mix(mix(cell_hash(c), cell_hash(c + ivec2(1, 0)), f.x),
		mix(cell_hash(c + ivec2(0, 1)), cell_hash(c + ivec2(1, 1)), f.x), f.y);
}

float edge_reach(vec2 p) {
	float n = edge_noise(p * 0.19) * 0.7 + edge_noise(p * 0.71 + vec2(17.0, 5.0)) * 0.3;
	return EDGE_WANDER * smoothstep(0.18, 0.82, n);
}

const float CLIFF_WANDER = 4.5;
const float CLIFF_TAPER = 4.0;
const vec2 CLIFF_TOE = vec2(1.5, 5.0);
const float CLIFF_CLOSE = 2.0;

float cliff_noise(vec2 p) {
	return edge_noise(p * 0.045) * 0.35 + edge_noise(p * 0.27 + vec2(-11.0, 23.0)) * 0.40 + edge_noise(p * 0.55 + vec2(5.0, -17.0)) * 0.25;
}

float cliff_reach(vec2 p) {
	return CLIFF_WANDER * smoothstep(0.15, 0.85, cliff_noise(p));
}

float cut_reach(float land_reach, float own_reach, float inside) {
	return mix(land_reach, own_reach, smoothstep(0.0, CLIFF_TAPER, inside));
}

float toe_reach(vec2 p) {
	return mix(CLIFF_TOE.x, CLIFF_TOE.y, smoothstep(0.15, 0.85, cliff_noise(p + vec2(101.0, 37.0))));
}

const float FOOTPRINT_SWEEP = 4.0;

float footprint_reach(vec2 p) {
	return edge_reach(p) + FOOTPRINT_SWEEP * smoothstep(0.2, 0.8, edge_noise(p * 0.025 + vec2(-31.0, 11.0)));
}
