#ifndef LAND_WAY_INCLUDED
#define LAND_WAY_INCLUDED

float road_row(int surface, int column) {
	return cover_table(COVER_ROAD_ROW, clamp(surface, 0, COVER_ROAD_SURFACE_COUNT - 1) * COVER_ROAD_WIDTH + column);
}

vec4 stones_noise(vec2 uv) {
	return textureLod(noise_map, uv, 0.0);
}

#include "res://src/shared/world/shaders/road_stones.gdshaderinc"
const int ROAD_STONES_GRAIN_LAYER = COVER_LAYER_GRANITE;
const float ROAD_STONES_GRAIN_SCALE = 2.2;
const float ROAD_STONES_GRAIN = 0.45;
const float GS_PAVING_JOINTS = 1.7;

int road_stones_kind(int surface, int condition) {
	return surface == COVER_ROAD_PAVED || surface == COVER_ROAD_COBBLES ? ROAD_STONES_FIELD
		: surface == COVER_ROAD_FLAGSTONES || surface == COVER_ROAD_BROKEN ? ROAD_STONES_STREET_FLAGS
		: surface == COVER_ROAD_DWARVEN_TILES ? ROAD_STONES_FLAGS
		: surface == COVER_ROAD_SETTS ? ROAD_STONES_COBBLES
		: surface == COVER_ROAD_GRAVEL ? ROAD_STONES_GRAVEL
		: surface == COVER_ROAD_STONY ? ROAD_STONES_ROCKS : ROAD_STONES_NONE;
}

vec3 road_stone_wear(int condition) {
	return condition == COVER_ROAD_KEPT ? vec3(0.08, 0.03, 0.0)
		: condition == COVER_ROAD_WORN ? vec3(0.35, 0.12, 0.025)
		: condition == COVER_ROAD_OVERGROWN ? vec3(0.85, 0.12, 0.05) : vec3(0.55, 0.3, 0.1);
}

vec3 road_surface_wear(int surface, int condition) {
	return (surface == COVER_ROAD_FLAGSTONES || surface == COVER_ROAD_SETTS || surface == COVER_ROAD_DWARVEN_TILES) && condition == COVER_ROAD_KEPT ? STREET_STONE_WEAR
		: road_stone_wear(condition);
}

vec4 road_stones(vec2 xz, int kind, int surface, int condition, float pixel, out vec2 slope) {
	return road_stones_look(xz, kind, road_surface_wear(surface, condition), pixel, slope);
}

vec2 road_stones_parallax(vec2 xz, int kind, int surface, int condition, float pixel, vec3 to_eye, int steps) {
	return road_stones_march(xz, kind, road_surface_wear(surface, condition), pixel, to_eye, steps);
}

float road_stones_blend(vec2 xz, int surface, int condition, int surface_b, int condition_b, float road_b, float pixel) {
	int ka = road_stones_kind(surface, condition);
	int kb = road_stones_kind(surface_b, condition_b);
	if (road_b <= 0.0 || (ka != ROAD_STONES_NONE) == (kb != ROAD_STONES_NONE)) {
		return road_b;
	}
	int kind = ka != ROAD_STONES_NONE ? ka : kb;
	float len;
	vec2 p;
	ivec2 id = road_stone_cell(xz, kind, len, p);
	float patch = textureLod(noise_map, (xz - p) / 2.3 + vec2(0.71, 0.13), 0.0).g;
	float lot = clamp(mix(cell_hash(id + ivec2(9001, 4513)), smoothstep(0.25, 0.75, patch), 0.88), 0.0, 1.0);
	float paved = ka != ROAD_STONES_NONE ? 1.0 - road_b : road_b;
	float laid = 1.0 - smoothstep(paved - 0.03, paved + 0.03, lot);
	laid = mix(paved, laid, 1.0 - smoothstep(road_stone_scale(kind) * 0.2, road_stone_scale(kind) * 0.6, pixel));
	return ka != ROAD_STONES_NONE ? 1.0 - laid : laid;
}

#endif
