#ifndef GROUND_PICTURES_INCLUDED
#define GROUND_PICTURES_INCLUDED

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"

const vec3 COVER_LUMA = vec3(0.2126, 0.7152, 0.0722);

vec3 cover_mean(int layer) {
	int at = clamp(layer, 0, COVER_LAYER_COUNT - 1) * COVER_LAYER_WIDTH;
	return vec3(cover_table(COVER_LAYER_ROW, at), cover_table(COVER_LAYER_ROW, at + 1), cover_table(COVER_LAYER_ROW, at + 2));
}

vec3 cover_mean_drawn(int layer) {
	return srgb_in(cover_mean(layer));
}

const float GS_BLEND_DEPTH = 0.18;

float gs_height_mix(float t, float ha, float hb) {
	float a = ha + 1.0 - t;
	float b = hb + t;
	float top = max(a, b) - GS_BLEND_DEPTH;
	float wa = max(a - top, 0.0) * (1.0 - step(0.999, t));
	float wb = max(b - top, 0.0) * step(0.001, t);
	return wb / max(wa + wb, 1e-4);
}

vec3 gs_bump3(vec2 s) {
	return vec3(s.x, 0.0, s.y);
}

#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
#define GROUND_SURFACE

uniform bool ground_surface_on = false;
uniform sampler2DArray gs_albedo_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2DArray gs_normal_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;

const int GS_GRASS_WILD = 0;
const int GS_GRASS_SHORT = 1;
const int GS_GRASS_LUSH = 2;
const int GS_WORN = 3;
const int GS_LITTER = 4;
const int GS_LEAVES = 5;
const int GS_PATH = 6;
const int GS_GRAVEL = 7;
const int GS_MUD_LAYER = 8;
const int GS_SAND = 9;
const int GS_HEATH = 10;
const int GS_STONY = 11;
const int GS_ROCK = 12;
const int GS_SCREE = 13;
const int GS_SNOW = 27;
const float GS_CHROMA[28] = float[](0.2, 0.3, 0.3, 0.3, 0.35, 0.2, 0.35, 0.3, 0.3, 0.4, 0.3, 0.3,
	0.55, 0.55, 0.65, 0.65, 0.55, 0.6, 0.55, 0.6, 0.6, 0.65, 0.55, 0.7, 0.65, 0.55, 0.7, 0.0);
const float GS_BUMP[28] = float[](0.55, 0.55, 0.55, 0.6, 0.8, 0.8, 0.7, 0.8, 0.6, 0.5, 0.6, 0.85,
	1.0, 1.0, 0.85, 0.95, 0.95, 0.95, 0.95, 0.85, 0.95, 0.75, 0.65, 0.85, 0.75, 0.95, 0.85, 0.0);
const float GS_BROAD[28] = float[](0.35, 0.35, 0.35, 0.35, 0.35, 0.35, 0.35, 0.35, 0.35, 0.35, 0.35, 0.35,
	0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.35);

const float GS_TILE = 3.2;
const float GS_TILE_BROAD = 13.7;
const float GS_HEX_SHARP = 6.0;

struct GsHex {
	vec2 uv0; vec2 uv1; vec2 uv2;
	vec2 t0; vec2 t1; vec2 t2;
	vec2 dx0; vec2 dy0; vec2 dx1; vec2 dy1; vec2 dx2; vec2 dy2;
	vec3 w;
};

uint gs_hash(ivec2 v) {
	uint h = uint(v.x) * 1597334677u ^ uint(v.y) * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	h ^= h >> 13u;
	return h * 3266489917u ^ (h >> 16u);
}

vec2 gs_turned(vec2 v, vec2 t) {
	return vec2(t.x * v.x - t.y * v.y, t.y * v.x + t.x * v.y);
}

void gs_cell(ivec2 v, vec2 uv, vec2 dx, vec2 dy, out vec2 at, out vec2 turn, out vec2 ddx, out vec2 ddy) {
	uint h = gs_hash(v);
	float angle = float(h & 1023u) / 1024.0 * 6.2831853;
	turn = vec2(cos(angle), sin(angle));
	vec2 shift = vec2(float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) / 1024.0;
	at = gs_turned(uv, turn) + shift;
	ddx = gs_turned(dx, turn);
	ddy = gs_turned(dy, turn);
}

GsHex gs_hex_turned(vec2 uv, vec2 dx, vec2 dy, bool square) {
	GsHex g;
	if (square) {
		g.uv0 = uv; g.uv1 = uv; g.uv2 = uv;
		g.t0 = vec2(1.0, 0.0); g.t1 = g.t0; g.t2 = g.t0;
		g.dx0 = dx; g.dy0 = dy; g.dx1 = dx; g.dy1 = dy; g.dx2 = dx; g.dy2 = dy;
		g.w = vec3(1.0, 0.0, 0.0);
		return g;
	}
	vec2 st = uv * 3.4641016;
	vec2 skewed = vec2(st.x, -0.57735027 * st.x + 1.15470054 * st.y);
	ivec2 corner_cell = ivec2(floor(skewed));
	vec3 f = vec3(fract(skewed), 0.0);
	f.z = 1.0 - f.x - f.y;
	float s = step(0.0, -f.z);
	float s2 = 2.0 * s - 1.0;
	g.w = vec3(-f.z * s2, s - f.y * s2, s - f.x * s2);
	ivec2 is = ivec2(int(s));
	gs_cell(corner_cell + is, uv, dx, dy, g.uv0, g.t0, g.dx0, g.dy0);
	gs_cell(corner_cell + ivec2(int(s), 1 - int(s)), uv, dx, dy, g.uv1, g.t1, g.dx1, g.dy1);
	gs_cell(corner_cell + ivec2(1 - int(s), int(s)), uv, dx, dy, g.uv2, g.t2, g.dx2, g.dy2);
	return g;
}

GsHex gs_hex(vec2 uv, vec2 dx, vec2 dy) {
	return gs_hex_turned(uv, dx, dy, false);
}

GsHex gs_road_hex(vec2 xz, vec2 dx, vec2 dy, float scale, bool square) {
	return gs_hex_turned(xz / scale + vec2(0.53, 0.19), dx / scale, dy / scale, square);
}

vec2 gs_slope(vec4 n, vec2 turn) {
	vec2 pic = vec2(n.r * 2.0 - 1.0, -(n.g * 2.0 - 1.0));
	return vec2(turn.x * pic.x + turn.y * pic.y, -turn.y * pic.x + turn.x * pic.y);
}

vec4 gs_layer(GsHex g, int layer, bool bump, out vec2 slope) {
	slope = vec2(0.0);
	if (layer < 0 || layer >= textureSize(gs_albedo_map, 0).z) {
		return vec4(1.0, 1.0, 1.0, 0.4);
	}
	float l = float(layer);
	vec4 a0 = textureGrad(gs_albedo_map, vec3(g.uv0, l), g.dx0, g.dy0);
	vec4 c;
	if (g.w.y == 0.0 && g.w.z == 0.0) {
		c = a0;
		if (bump) {
			slope = gs_slope(textureGrad(gs_normal_map, vec3(g.uv0, l), g.dx0, g.dy0), g.t0) * GS_BUMP[layer];
		}
	} else {
		vec4 a1 = textureGrad(gs_albedo_map, vec3(g.uv1, l), g.dx1, g.dy1);
		vec4 a2 = textureGrad(gs_albedo_map, vec3(g.uv2, l), g.dx2, g.dy2);
		vec3 w = pow(g.w, vec3(GS_HEX_SHARP)) * (vec3(a0.a, a1.a, a2.a) + 0.2);
		w /= max(w.x + w.y + w.z, 1e-5);
		c = a0 * w.x + a1 * w.y + a2 * w.z;
		if (bump) {
			slope = gs_slope(textureGrad(gs_normal_map, vec3(g.uv0, l), g.dx0, g.dy0), g.t0) * w.x
				+ gs_slope(textureGrad(gs_normal_map, vec3(g.uv1, l), g.dx1, g.dy1), g.t1) * w.y
				+ gs_slope(textureGrad(gs_normal_map, vec3(g.uv2, l), g.dx2, g.dy2), g.t2) * w.z;
			slope *= GS_BUMP[layer];
		}
	}
	vec3 ratio = c.rgb / cover_mean(layer);
	float grey = dot(ratio, vec3(0.299, 0.587, 0.114));
	return vec4(mix(vec3(grey), ratio, GS_CHROMA[layer]), c.a);
}

vec4 gs_ground(GsHex fine_hex, GsHex broad_hex, int layer, float fine, float broad, out vec2 slope) {
	vec4 result = vec4(1.0, 1.0, 1.0, 0.4);
	slope = vec2(0.0);
	if (broad > 0.0) {
		vec2 unused;
		vec4 b = gs_layer(broad_hex, layer, false, unused);
		float grey = dot(b.rgb, vec3(0.299, 0.587, 0.114));
		b.rgb = mix(vec3(1.0), mix(vec3(grey), b.rgb, mix(0.5, 1.0, fine)), mix(0.55, 1.0, fine));
		result = mix(result, b, broad);
	}
	if (fine > 0.0) {
		vec4 f = gs_layer(fine_hex, layer, true, slope);
		result = mix(result, mix(f, result, GS_BROAD[clamp(layer, 0, 27)] * broad), fine);
		slope *= fine;
	}
	return result;
}

uniform bool ground_fine_on = true;
const vec2 GS_NEAR_REACH = vec2(60.0, 85.0);

float gs_detail_share(float eye_away) {
	if (!ground_surface_on || !ground_fine_on) {
		return 0.0;
	}
	return 1.0 - smoothstep(GS_NEAR_REACH.x, GS_NEAR_REACH.y, eye_away);
}

const vec2 GS_NEAR_PIXEL = vec2(0.015, 0.075);
const vec2 GS_NEAR_CLOSE = vec2(24.0, 34.0);
float gs_near_share(float pixel, float eye_away) {
	if (!ground_surface_on || !ground_fine_on) {
		return 0.0;
	}
	return (1.0 - smoothstep(GS_NEAR_PIXEL.x, GS_NEAR_PIXEL.y, pixel)) * (1.0 - smoothstep(GS_NEAR_CLOSE.x, GS_NEAR_CLOSE.y, eye_away));
}

vec3 gs_lost(GsHex at_pixel, GsHex at_texel, int layer, out vec2 slope) {
	vec2 s_fine;
	vec2 s_coarse;
	vec4 f = gs_layer(at_pixel, layer, true, s_fine);
	vec4 c = gs_layer(at_texel, layer, true, s_coarse);
	slope = s_fine - s_coarse;
	return clamp(f.rgb / max(c.rgb, vec3(0.05)), vec3(0.25), vec3(3.0));
}

vec3 gs_near_detail(vec2 xz, vec2 dx, vec2 dy, float texel, float share, ivec2 layers, vec2 weights, bvec2 way, float way_scale,
		bool way_square, float way_lost, out vec3 slope) {
	slope = vec3(0.0);
	if (share <= 0.0 || layers.x < 0) {
		return vec3(1.0);
	}
	vec2 cdx = dx * max(1.0, texel / max(length(dx), 1e-6));
	vec2 cdy = dy * max(1.0, texel / max(length(dy), 1e-6));
	vec3 factor = vec3(1.0);
	vec2 s_sum = vec2(0.0);
	float total = 0.0;
	for (int i = 0; i < 2; i++) {
		int layer = i == 0 ? layers.x : layers.y;
		float w = i == 0 ? weights.x : weights.y;
		if (layer < 0 || w <= 0.01) {
			continue;
		}
		bool on_way = i == 0 ? way.x : way.y;
		GsHex hex_pixel = on_way ? gs_road_hex(xz, dx, dy, way_scale, way_square) : gs_hex(xz / GS_TILE, dx / GS_TILE, dy / GS_TILE);
		GsHex hex_texel = on_way ? gs_road_hex(xz, cdx, cdy, way_scale, way_square) : gs_hex(xz / GS_TILE, cdx / GS_TILE, cdy / GS_TILE);
		vec2 s;
		vec3 lost = gs_lost(hex_pixel, hex_texel, layer, s);
		if (on_way) {
			lost = pow(lost, vec3(way_lost));
			s *= way_lost;
		}
		factor *= pow(lost, vec3(w));
		s_sum += s * w;
		total += w;
	}
	if (total <= 0.0) {
		return vec3(1.0);
	}
	factor = pow(factor, vec3(1.0 / total));
	slope = gs_bump3(s_sum / total) * share;
	return mix(vec3(1.0), factor, share);
}

#else

float gs_detail_share(float eye_away) {
	return 0.0;
}

float gs_near_share(float pixel, float eye_away) {
	return 0.0;
}

vec3 gs_near_detail(vec2 xz, vec2 dx, vec2 dy, float texel, float share, ivec2 layers, vec2 weights, bvec2 way, float way_scale,
		bool way_square, float way_lost, out vec3 slope) {
	slope = vec3(0.0);
	return vec3(1.0);
}

#endif
#endif
