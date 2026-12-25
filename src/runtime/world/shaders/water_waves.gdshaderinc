#ifndef WATER_WAVES_INCLUDED
#define WATER_WAVES_INCLUDED
#include "res://src/runtime/world/shaders/wave_tile.gdshaderinc"
const mat2 WAVES_TURN = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
vec3 carried_waves(vec2 p, vec2 flow, float scale, float cycle, float time, float level) {
	float t0 = fract(time / cycle);
	float t1 = fract(time / cycle + 0.5);
	float read_level = level + log2(scale);
	vec3 a = wave_tile_at((p - flow * t0 * cycle) * scale, read_level);
	vec3 b = wave_tile_at(WAVES_TURN * ((p - flow * t1 * cycle) * scale) + vec2(19.7, 7.3), read_level);
	b.yz = b.yz * WAVES_TURN;
	vec3 r = mix(a, b, abs(0.5 - t0) * 2.0);
	return vec3(r.x, r.yz * scale);
}
#endif
