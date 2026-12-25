#ifndef WAVE_TILE_INCLUDED
#define WAVE_TILE_INCLUDED
uniform sampler2D wave_tile : filter_linear_mipmap, repeat_enable;
const float WAVE_TILE_UNITS = 32.0;
const float WAVE_TILE_TEXELS = 16.0;
const float WAVE_TILE_SLOPE = 4.0;
float wave_tile_level(vec2 at) {
	vec2 across = dFdx(at) * WAVE_TILE_TEXELS;
	vec2 down = dFdy(at) * WAVE_TILE_TEXELS;
	return 0.5 * log2(max(abs(across.x * down.y - across.y * down.x), 0.000001));
}
vec3 wave_tile_at(vec2 at, float level) {
	vec3 wave = textureLod(wave_tile, at / WAVE_TILE_UNITS, max(level, 0.0)).rgb;
	return vec3(wave.r, (wave.gb - 0.5) * WAVE_TILE_SLOPE);
}
#endif
