#ifndef FBM_TILE_INCLUDED
#define FBM_TILE_INCLUDED
global uniform sampler2D fbm_tile : filter_linear_mipmap, repeat_enable;
const float FBM_TILE_UNITS = 16.0;
const float FBM_TILE_TEXELS = 32.0;
const float FBM_TILE_GRADIENT = 3.25;
const float FBM_TILE_BIAS = 0.75;
vec4 fbm_tile_at(vec2 at, float scale, float pixel) {
	return textureLod(fbm_tile, at / FBM_TILE_UNITS, max(log2(pixel * scale * FBM_TILE_TEXELS) + FBM_TILE_BIAS, 0.0));
}
vec2 fbm_tile_slope(vec4 read, mat2 turn, float scale) {
	return ((read.gb - 0.5) * FBM_TILE_GRADIENT) * turn * scale;
}
#endif
