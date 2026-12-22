#ifdef LAND_LIT
render_mode cull_back, diffuse_burley;
#elif defined(LAND_BAKE)
#include "res://src/shared/world/shaders/land_bake_blend.gdshaderinc"
#else
render_mode unshaded, cull_back, shadows_disabled;
#endif

#include "res://src/shared/world/shaders/world_surface.gdshaderinc"
#include "res://src/shared/world/shaders/slope_light.gdshaderinc"
#include "res://src/shared/world/shaders/edge_wander.gdshaderinc"
#include "res://src/shared/world/shaders/road_line.gdshaderinc"
#include "res://src/shared/world/shaders/water_level.gdshaderinc"
#include "res://src/shared/world/shaders/ground_cover.gdshaderinc"
#include "res://src/shared/world/shaders/land_codecs.gdshaderinc"
#include "res://src/shared/world/shaders/land_near_codec.gdshaderinc"

uniform sampler2DArray world_land : filter_linear, repeat_disable;
const int LAND_COUNTRY_LAYER = 0;
const int LAND_OWNED_LAYER = 1;
const int LAND_ROCK_LAYER = 2;
uniform bool country_on = false;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform bool region_rock_on = false;
#endif
uniform sampler2D room_mask : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform bool rooms_drawn = false;
uniform sampler2D land_window : filter_nearest, repeat_disable;
uniform ivec4 detail_box = ivec4(0);
uniform sampler2D sight_mask : filter_linear_mipmap, repeat_disable;
uniform ivec4 sight_box = ivec4(0);
uniform bool sight_on = false;
uniform bool room_grid = false;
uniform bool room_grid_soft = false;
uniform float spacing = 2.0;
uniform vec4 inner = vec4(0.0);
uniform float ring_half = 96.0;
uniform vec2 ring_centre = vec2(0.0);
uniform float coarse = 8.0;
uniform float skirt_depth = 2.0;
uniform float base = -0.3;
uniform bool owned_on = false;
uniform float edge_cells = 48.0;
uniform float darkness = 0.0;
uniform vec2 focus = vec2(0.0);
uniform float reach = 400.0;
uniform vec3 sky_tint = vec3(1.0);
uniform vec3 grass_color : source_color = vec3(0.416, 0.451, 0.341);
uniform vec3 meadow_color : source_color = vec3(0.435, 0.463, 0.349);
uniform vec3 brush_color : source_color = vec3(0.392, 0.424, 0.333);
uniform vec3 forest_color : source_color = vec3(0.282, 0.361, 0.271);
uniform vec3 marsh_color : source_color = vec3(0.365, 0.404, 0.322);
uniform vec3 rock_color : source_color = vec3(0.384, 0.384, 0.369);
uniform vec3 high_rock_color : source_color = vec3(0.514, 0.514, 0.490);
uniform vec3 scree_color : source_color = vec3(0.522, 0.502, 0.431);
uniform vec3 snow_color : source_color = vec3(0.847, 0.851, 0.831);
uniform vec3 shore_color : source_color = vec3(0.537, 0.522, 0.451);
uniform vec3 water_color : source_color = vec3(0.243, 0.310, 0.341);
uniform vec3 look_at = vec3(0.0);
uniform float cutaway = 0.0;
uniform vec3 cut_color : source_color = vec3(0.275, 0.243, 0.204);
const float CUT_RADIUS = 4.0;
const float CUT_WIDENS = 0.06;
uniform float cut_under = 1.6;
uniform vec2 cut_away = vec2(4.0, 10.0);
uniform float orthographic = 0.0;
uniform float area_amount = 0.0;
uniform vec3 area_tint : source_color = vec3(0.780, 0.640, 0.430);
uniform vec3 area_line : source_color = vec3(0.914, 0.875, 0.780);
#ifndef LAND_BAKE
uniform sampler2D zone_map : filter_nearest, repeat_disable;
#endif
uniform bool zones_on = false;
uniform int zone_hover = 0;
uniform float rock_line = 95.0;
uniform float snow_line = 150.0;

#ifdef LAND_LIT
uniform float relief_share = 0.0;
#endif

varying vec2 world_xz;
varying vec3 world_at;
varying float ground;
varying vec3 slope_normal;
varying vec4 face_kind;
varying vec3 face_more;
varying vec2 face_span;
varying float sunk;

const float FOOTPRINT_TOP = 254.5 / 255.0;

bool built_in_detail(ivec2 texel) {
	if (!rooms_drawn) {
		return true;
	}
	ivec2 d = texel - detail_box.xy;
	if (d.x < 0 || d.y < 0 || d.x >= detail_box.z || d.y >= detail_box.w) {
		return false;
	}
	return texelFetch(land_window, d, 0).r > 0.5;
}

float land_owned_cell(ivec2 cell) {
	ivec2 size = textureSize(world_land, 0).xy;
	return texelFetch(world_land, ivec3(clamp(cell, ivec2(0), size - 1), LAND_OWNED_LAYER), 0).r;
}

float land_owned(vec2 uv) {
	return land_owned_cell(ivec2(floor(uv * vec2(textureSize(world_land, 0).xy))));
}

float land_country(vec2 uv) {
	return texture(world_land, vec3(uv, float(LAND_COUNTRY_LAYER))).r;
}

float mark_at(ivec2 texel) {
	if (sight_on) {
		ivec2 s = texel - sight_box.xy;
		if (s.x >= 0 && s.y >= 0 && s.x < sight_box.z && s.y < sight_box.w) {
			float seen = texelFetch(sight_mask, s, 0).r;
			if (seen > 0.0) {
				return seen;
			}
		}
	}
	return texelFetch(room_mask, texel, 0).r;
}

float land_height_far(vec2 xz) {
	return textureLod(world_height, world_uv(xz), 0.0).r;
}

uniform sampler2DArray world_near : filter_linear, repeat_disable;
const float NEAR_HEIGHT_LAYER = 0.0;
const int NEAR_CUTS_LAYER = 1;
uniform vec4 near_rect = vec4(0.0);
const float NEAR_BLEND = 2.0;
float land_height(vec2 xz) {
	vec2 cell = vec2(xz.x / 16.0 + world_origin.x, -xz.y / 16.0 + world_origin.y);
	float weight = 0.0;
	vec2 near_uv = vec2(0.0);
	if (near_rect.w > 0.5) {
		vec2 d = vec2(cell.x - near_rect.x, near_rect.y - cell.y);
		float inside = min(min(d.x, near_rect.z - d.x), min(d.y, near_rect.z - d.y));
		weight = smoothstep(0.0, NEAR_BLEND, inside);
		near_uv = d / near_rect.z;
	}
	if (weight >= 1.0) {
		return textureLod(world_near, vec3(near_uv, NEAR_HEIGHT_LAYER), 0.0).r;
	}
	float far = land_height_far(xz);
	if (weight <= 0.0) {
		return far;
	}
	return mix(far, textureLod(world_near, vec3(near_uv, NEAR_HEIGHT_LAYER), 0.0).r, weight);
}

const float COARSE_DIP = 0.12;
const float COARSE_DIP_MOST = 1.0;
const float FINEST_SPACING = 2.0;
float ring_height(vec2 xz, float step) {
	float h = land_height(xz);
	if (step <= FINEST_SPACING) {
		return h;
	}
	float low = 1e9;
	for (int dy = -1; dy <= 1; dy++) {
		for (int dx = -1; dx <= 1; dx++) {
			float level = water_level_at(xz + vec2(float(dx), float(dy)) * step * 0.5, world_origin);
			low = level > WATER_DRY + 1.0 ? min(low, level) : low;
		}
	}
	return low < 1e8 && h > low - COARSE_DIP && h < low + COARSE_DIP_MOST ? low - COARSE_DIP : h;
}

uniform bool near_cuts_on = false;
uniform bool split_on = false;
int near_cut_bits(vec2 xz) {
	vec2 cell = vec2(xz.x / 16.0 + world_origin.x, -xz.y / 16.0 + world_origin.y);
	vec2 d = vec2(cell.x - near_rect.x, near_rect.y - cell.y) * 8.0;
	ivec2 t = ivec2(floor(d));
	ivec2 size = textureSize(world_near, 0).xy;
	if (t.x < 0 || t.y < 0 || t.x >= size.x || t.y >= size.y) {
		return 0;
	}
	return int(texelFetch(world_near, ivec3(t, NEAR_CUTS_LAYER), 0).r * 255.0 + 0.5);
}
uniform sampler2D world_faces : filter_nearest, repeat_disable;
uniform bool faces_on = false;
const float FACE_KIND_WANDER = 7.0;
void face_texel(ivec2 t, ivec2 size, float w, inout vec4 kinds, inout float ice, inout float best, inout float variant, inout float abrupt) {
	vec2 rg = texelFetch(world_faces, clamp(t, ivec2(0), size - ivec2(1)), 0).rg;
	float g = floor(rg.g * 255.0 + 0.5);
	abrupt += mod(g, 2.0 * FACE_ABRUPT) >= FACE_ABRUPT ? w : 0.0;
	float family = floor(g / FACE_FAMILY_STEP);
	float share = rg.r * w;
	kinds += share * vec4(family == FACE_CLAY ? 1.0 : 0.0, family == FACE_SANDSTONE ? 1.0 : 0.0, family == FACE_BANK ? 1.0 : 0.0, family == FACE_CHALK ? 1.0 : 0.0);
	ice += family == FACE_ICE ? share : 0.0;
	if (share > best) {
		best = share;
		variant = floor(mod(g, FACE_FAMILY_STEP) / FACE_VARIANT_STEP);
	}
}
void face_kind_at(vec2 xz, out vec4 kinds, out vec3 more) {
	kinds = vec4(0.0);
	more = vec3(0.0);
	if (!faces_on) {
		return;
	}
	vec2 wobble = (textureLod(noise_map, xz / 23.0 + vec2(0.61, 0.17), 0.0).rg - 0.5) * 2.0 * FACE_KIND_WANDER;
	ivec2 size = textureSize(world_faces, 0);
	vec2 p = world_uv(xz + wobble) * vec2(size) - 0.5;
	ivec2 t = ivec2(floor(p));
	vec2 f = fract(p);
	float ice = 0.0;
	float best = 0.0;
	float variant = 0.0;
	float abrupt = 0.0;
	face_texel(t, size, (1.0 - f.x) * (1.0 - f.y), kinds, ice, best, variant, abrupt);
	face_texel(t + ivec2(1, 0), size, f.x * (1.0 - f.y), kinds, ice, best, variant, abrupt);
	face_texel(t + ivec2(0, 1), size, (1.0 - f.x) * f.y, kinds, ice, best, variant, abrupt);
	face_texel(t + ivec2(1, 1), size, f.x * f.y, kinds, ice, best, variant, abrupt);
	more = vec3(ice, variant, abrupt);
}

float tri_lerp(float h00, float h10, float h01, float h11, vec2 t, bool even) {
	if (even) {
		return t.x >= t.y ? h00 + t.x * (h10 - h00) + t.y * (h11 - h10) : h00 + t.y * (h01 - h00) + t.x * (h11 - h01);
	}
	return t.x + t.y <= 1.0 ? h00 + t.x * (h10 - h00) + t.y * (h01 - h00)
		: h11 + (1.0 - t.x) * (h01 - h11) + (1.0 - t.y) * (h10 - h11);
}

bool same_side(vec2 f, vec2 a, vec2 b, vec2 c) {
	vec2 d = b - a;
	float sf = d.x * (f.y - a.y) - d.y * (f.x - a.x);
	float sc = d.x * (c.y - a.y) - d.y * (c.x - a.x);
	return sf * sc >= 0.0;
}
float split_height(float h[4], int b00, int b10, int b01, vec2 t, bool even) {
	bool top = (b00 & CUT_EAST) != 0;
	bool bottom = (b01 & CUT_EAST) != 0;
	bool left = (b00 & CUT_SOUTH) != 0;
	bool right = (b10 & CUT_SOUTH) != 0;
	if (!(top || bottom || left || right)) {
		return tri_lerp(h[0], h[1], h[2], h[3], t, even);
	}
	int g[4];
	g[0] = 0; g[1] = 1; g[2] = 2; g[3] = 3;
	for (int round_n = 0; round_n < 2; round_n++) {
		if (!top) { int m = min(g[0], g[1]); g[0] = m; g[1] = m; }
		if (!bottom) { int m = min(g[2], g[3]); g[2] = m; g[3] = m; }
		if (!left) { int m = min(g[0], g[2]); g[0] = m; g[2] = m; }
		if (!right) { int m = min(g[1], g[3]); g[1] = m; g[3] = m; }
	}
	if (g[0] == g[1] && g[1] == g[2] && g[2] == g[3]) {
		return tri_lerp(h[0], h[1], h[2], h[3], t, even);
	}
	vec2 ct = vec2(cut_east_crossing(b00), 0.0);
	vec2 cb = vec2(cut_east_crossing(b01), 1.0);
	vec2 cl = vec2(0.0, cut_south_crossing(b00));
	vec2 cr = vec2(1.0, cut_south_crossing(b10));
	int region = -1;
	if (top && left && same_side(t, ct, cl, vec2(0.0, 0.0))) {
		region = g[0];
	} else if (top && right && same_side(t, ct, cr, vec2(1.0, 0.0))) {
		region = g[1];
	} else if (left && bottom && same_side(t, cl, cb, vec2(0.0, 1.0))) {
		region = g[2];
	} else if (right && bottom && same_side(t, cr, cb, vec2(1.0, 1.0))) {
		region = g[3];
	} else if (top && bottom && !left && !right) {
		region = same_side(t, ct, cb, vec2(0.0, 0.0)) ? g[0] : g[1];
	} else if (left && right && !top && !bottom) {
		region = same_side(t, cl, cr, vec2(0.0, 0.0)) ? g[0] : g[2];
	} else {
		bool iso[4];
		iso[0] = top && left; iso[1] = top && right; iso[2] = left && bottom; iso[3] = right && bottom;
		float lowest = 1e9;
		for (int c = 0; c < 4; c++) {
			if (!iso[c]) { region = g[c]; }
		}
		if (region < 0) {
			for (int c = 0; c < 4; c++) {
				if (h[c] < lowest) { lowest = h[c]; region = g[c]; }
			}
		}
	}
	float w[4];
	w[0] = (1.0 - t.x) * (1.0 - t.y); w[1] = t.x * (1.0 - t.y); w[2] = (1.0 - t.x) * t.y; w[3] = t.x * t.y;
	float total = 0.0;
	float sum = 0.0;
	for (int c = 0; c < 4; c++) {
		if (g[c] == region) { total += w[c]; sum += w[c] * h[c]; }
	}
	if (total < 1e-6) {
		for (int c = 0; c < 4; c++) {
			if (g[c] == region) { return h[c]; }
		}
	}
	return sum / total;
}
void corner_heights(vec2 p0, out float h[4]) {
	vec2 cell = vec2(p0.x / 16.0 + world_origin.x, -p0.y / 16.0 + world_origin.y);
	vec2 d = vec2(cell.x - near_rect.x, near_rect.y - cell.y);
	float far_side = spacing / 16.0;
	if (near_rect.w > 0.5 && spacing == 2.0 && min(min(d.x, near_rect.z - d.x - far_side), min(d.y, near_rect.z - d.y - far_side)) >= NEAR_BLEND) {
		vec2 size = vec2(textureSize(world_near, 0).xy);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		ivec2 k = ivec2(floor(d / near_rect.z * size));
		ivec2 last = ivec2(size) - 1;
		h[0] = texelFetch(world_near, ivec3(min(k, last), 0), 0).r;
		h[1] = texelFetch(world_near, ivec3(min(k + ivec2(1, 0), last), 0), 0).r;
		h[2] = texelFetch(world_near, ivec3(min(k + ivec2(0, 1), last), 0), 0).r;
		h[3] = texelFetch(world_near, ivec3(min(k + ivec2(1, 1), last), 0), 0).r;
#else
		vec4 g = textureGather(world_near, vec3((floor(d / near_rect.z * size) + 1.0) / size, NEAR_HEIGHT_LAYER), 0);
		h[0] = g.w; h[1] = g.z; h[2] = g.x; h[3] = g.y;
#endif
		return;
	}
	h[0] = land_height(p0);
	h[1] = land_height(p0 + vec2(spacing, 0.0));
	h[2] = land_height(p0 + vec2(0.0, spacing));
	h[3] = land_height(p0 + vec2(spacing, spacing));
}
float ring0_height_known(vec2 xz, vec2 known_cell, ivec3 known) {
	vec2 q = (xz - 1.0) / spacing;
	vec2 cell = floor(q + 1e-4);
	vec2 t = clamp(q - cell, 0.0, 1.0);
	vec2 p0 = cell * spacing + 1.0;
	float h[4];
	corner_heights(p0, h);
	bool even = ((int(cell.x) + int(cell.y)) & 1) == 0;
	if (!(near_cuts_on && near_rect.w > 0.5)) {
		return tri_lerp(h[0], h[1], h[2], h[3], t, even);
	}
	ivec3 bits = cell == known_cell ? known
		: ivec3(near_cut_bits(p0), near_cut_bits(p0 + vec2(spacing, 0.0)), near_cut_bits(p0 + vec2(0.0, spacing)));
	return split_height(h, bits.x, bits.y, bits.z, t, even);
}
float ring0_height(vec2 xz) {
	return ring0_height_known(xz, vec2(-1e9), ivec3(0));
}

uniform float ring0_step = 0.5;
#ifndef LAND_BAKE
#define RING0_STEP ring0_step
#define RING0_REACH (ring0_step * 1.4144)
const float SIDE_READ = 0.005;
vec2 closest_on(vec2 v, vec2 a, vec2 b) {
	vec2 d = b - a;
	float l = dot(d, d);
	float k = l > 1e-12 ? clamp(dot(v - a, d) / l, 0.0, 1.0) : 0.0;
	return a + d * k;
}
bool segment_meets_rect(vec2 a, vec2 b, vec2 low, vec2 high) {
	float t0 = 0.0;
	float t1 = 1.0;
	vec2 d = b - a;
	for (int axis = 0; axis < 2; axis++) {
		float start = axis == 0 ? a.x : a.y;
		float step_d = axis == 0 ? d.x : d.y;
		float lo = (axis == 0 ? low.x : low.y) - 1e-4;
		float hi = (axis == 0 ? high.x : high.y) + 1e-4;
		if (abs(step_d) < 1e-9) {
			if (start < lo || start > hi) { return false; }
			continue;
		}
		float ta = (lo - start) / step_d;
		float tb = (hi - start) / step_d;
		t0 = max(t0, min(ta, tb));
		t1 = min(t1, max(ta, tb));
		if (t0 > t1) { return false; }
	}
	return true;
}
void snap_line(vec2 v, vec2 p0, vec2 a, vec2 b, float h[4], int b00, int b10, int b01, bool even, inout int count, inout vec2 e0,
		inout vec2 e1, inout bool k0, inout bool k1, inout float best, inout vec2 nearest) {
	vec2 mid = (a + b) * 0.5;
	vec2 n = normalize(vec2(-(b - a).y, (b - a).x)) * SIDE_READ;
	float one = split_height(h, b00, b10, b01, clamp(mid + n, vec2(0.0), vec2(1.0)), even);
	float other = split_height(h, b00, b10, b01, clamp(mid - n, vec2(0.0), vec2(1.0)), even);
	if (abs(one - other) <= 0.01) {
		return;
	}
	vec2 wa = p0 + a * spacing;
	vec2 wb = p0 + b * spacing;
	vec2 low = max(v - RING0_STEP, p0);
	vec2 high = min(v + RING0_STEP, p0 + spacing);
	if (!segment_meets_rect(wa, wb, low, high)) {
		return;
	}
	if (count == 0) {
		e0 = wa; e1 = wb;
	} else {
		k0 = k0 && (distance(e0, wa) < 1e-3 || distance(e0, wb) < 1e-3);
		k1 = k1 && (distance(e1, wa) < 1e-3 || distance(e1, wb) < 1e-3);
	}
	count += 1;
	vec2 p = closest_on(v, wa, wb);
	if (distance(v, p) < best) {
		best = distance(v, p);
		nearest = p;
	}
}
ivec3 quad_bits(vec2 cell) {
	vec2 p0 = cell * spacing + 1.0;
	return ivec3(near_cut_bits(p0), near_cut_bits(p0 + vec2(spacing, 0.0)), near_cut_bits(p0 + vec2(0.0, spacing)));
}
void snap_quad(vec2 v, vec2 cell, ivec3 bits, inout int count, inout vec2 e0, inout vec2 e1, inout bool k0, inout bool k1,
		inout float best, inout vec2 nearest) {
	vec2 p0 = cell * spacing + 1.0;
	int b00 = bits.x;
	int b10 = bits.y;
	int b01 = bits.z;
	bool top = (b00 & CUT_EAST) != 0;
	bool bottom = (b01 & CUT_EAST) != 0;
	bool left = (b00 & CUT_SOUTH) != 0;
	bool right = (b10 & CUT_SOUTH) != 0;
	if (!(top || bottom || left || right)) {
		return;
	}
	float h[4];
	corner_heights(p0, h);
	bool even = ((int(cell.x) + int(cell.y)) & 1) == 0;
	vec2 ct = vec2(cut_east_crossing(b00), 0.0);
	vec2 cb = vec2(cut_east_crossing(b01), 1.0);
	vec2 cl = vec2(0.0, cut_south_crossing(b00));
	vec2 cr = vec2(1.0, cut_south_crossing(b10));
	bool corner = false;
	if (top && left) { snap_line(v, p0, ct, cl, h, b00, b10, b01, even, count, e0, e1, k0, k1, best, nearest); corner = true; }
	if (top && right) { snap_line(v, p0, ct, cr, h, b00, b10, b01, even, count, e0, e1, k0, k1, best, nearest); corner = true; }
	if (left && bottom) { snap_line(v, p0, cl, cb, h, b00, b10, b01, even, count, e0, e1, k0, k1, best, nearest); corner = true; }
	if (right && bottom) { snap_line(v, p0, cr, cb, h, b00, b10, b01, even, count, e0, e1, k0, k1, best, nearest); corner = true; }
	if (!corner && top && bottom) { snap_line(v, p0, ct, cb, h, b00, b10, b01, even, count, e0, e1, k0, k1, best, nearest); corner = true; }
	if (!corner && left && right) { snap_line(v, p0, cl, cr, h, b00, b10, b01, even, count, e0, e1, k0, k1, best, nearest); }
}
vec2 ring0_snap(vec2 v, out vec2 read, out vec2 cell, out ivec3 bits) {
	read = v;
	vec2 q = (v - 1.0) / spacing;
	cell = floor(q + 1e-4);
	bits = ivec3(0);
	if (!(near_cuts_on && near_rect.w > 0.5)) {
		return v;
	}
	bits = quad_bits(cell);
	bool on_x = abs(q.x - round(q.x)) < 1e-4;
	bool on_y = abs(q.y - round(q.y)) < 1e-4;
	int count = 0;
	vec2 e0 = v;
	vec2 e1 = v;
	bool k0 = true;
	bool k1 = true;
	float best = 1e9;
	vec2 nearest = v;
	snap_quad(v, cell, bits, count, e0, e1, k0, k1, best, nearest);
	if (on_x) { snap_quad(v, cell - vec2(1.0, 0.0), quad_bits(cell - vec2(1.0, 0.0)), count, e0, e1, k0, k1, best, nearest); }
	if (on_y) { snap_quad(v, cell - vec2(0.0, 1.0), quad_bits(cell - vec2(0.0, 1.0)), count, e0, e1, k0, k1, best, nearest); }
	if (on_x && on_y) { snap_quad(v, cell - vec2(1.0, 1.0), quad_bits(cell - vec2(1.0, 1.0)), count, e0, e1, k0, k1, best, nearest); }
	if (count == 0) {
		return v;
	}
	vec2 on = nearest;
	if (count > 1 && k0 && distance(v, e0) <= RING0_REACH) {
		on = e0;
	} else if (count > 1 && k1 && distance(v, e1) <= RING0_REACH) {
		on = e1;
	}
	read = distance(v, on) > 1e-5 ? on + normalize(v - on) * 1e-3 : v;
	return on;
}
#endif

float lift_of(vec2 xz, float h) {
	return world_on > 0.5 ? (h - world_focus_height) * world_ramp(xz) : 0.0;
}

bool footprint_keeps(ivec2 texel, vec2 xz) {
	ivec2 mask_size = textureSize(room_mask, 0);
	float per_cell = float(mask_size.x) / world_box.z;
	vec2 p = vec2(xz.x + world_origin.x * 16.0, xz.y - world_origin.y * 16.0);
	vec2 middle = vec2((world_box.x - 0.5 + (float(texel.x) + 0.5) / per_cell) * 16.0,
		-(world_box.y + 0.5 - (float(texel.y) + 0.5) / per_cell) * 16.0);
	vec2 local = p - middle;
	float half_texel = 8.0 / per_cell;
	float wander = footprint_reach(p);
	ivec2 last = mask_size - 1;
	bool open_west = texel.x > 0 && mark_at(texel + ivec2(-1, 0)) < 0.5;
	bool open_east = texel.x < last.x && mark_at(texel + ivec2(1, 0)) < 0.5;
	bool open_north = texel.y > 0 && mark_at(texel + ivec2(0, -1)) < 0.5;
	bool open_south = texel.y < last.y && mark_at(texel + ivec2(0, 1)) < 0.5;
	bool west = open_west && local.x + half_texel < wander;
	bool east = open_east && half_texel - local.x < wander;
	bool north = open_north && local.y + half_texel < wander;
	bool south = open_south && half_texel - local.y < wander;
	bool rounded = false;
	float radius = 2.0 * half_texel;
	vec4 from_side = vec4(local.x + half_texel, local.y + half_texel, half_texel - local.x, half_texel - local.y);
	bvec4 open = bvec4(open_west, open_north, open_east, open_south);
	for (int k = 0; k < 4; k++) {
		int sx = (k == 1 || k == 2) ? 2 : 0;
		int sy = k < 2 ? 1 : 3;
		if (road_pickb(open, sx) && road_pickb(open, sy) && road_pick(from_side, sx) < radius && road_pick(from_side, sy) < radius) {
			vec2 inside = vec2(radius) - vec2(road_pick(from_side, sx), road_pick(from_side, sy));
			rounded = rounded || radius - length(inside) < wander;
		}
	}
	return west || east || north || south || rounded;
}

const float FOOTPRINT_SINK = 6.0;
const float FOOTPRINT_SKIM = 0.12;
float footprint_sunk(vec2 xz) {
	ivec2 mask_size = textureSize(room_mask, 0);
	ivec2 first = clamp(ivec2(floor(world_uv(xz - 0.25) * vec2(mask_size))), ivec2(0), mask_size - 1);
	ivec2 last = clamp(ivec2(floor(world_uv(xz + 0.25) * vec2(mask_size))), ivec2(0), mask_size - 1);
	if (first == last) {
		float marked = mark_at(first);
		if (!(marked > 0.5 && marked < FOOTPRINT_TOP)) {
			return 0.0;
		}
	}
	int past = 0;
	for (int k = 0; k < 4; k++) {
		vec2 q = xz + vec2(k % 2 == 0 ? -0.25 : 0.25, k < 2 ? -0.25 : 0.25);
		ivec2 texel = clamp(ivec2(floor(world_uv(q) * vec2(mask_size))), ivec2(0), mask_size - 1);
		float marked = mark_at(texel);
		if (marked > 0.5 && marked < FOOTPRINT_TOP && built_in_detail(texel) && !footprint_keeps(texel, q)) {
			past += 1;
		}
	}
	return past == 4 ? FOOTPRINT_SINK : past > 0 ? FOOTPRINT_SKIM : 0.0;
}

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 made = at.xz;
#ifdef LAND_BAKE
	world_xz = at.xz;
	float h = ring0_height(at.xz);
#else
	vec2 read = at.xz;
	vec2 own_cell = vec2(-1e9);
	ivec3 own_bits = ivec3(0);
	if (split_on) {
		vec2 on = ring0_snap(at.xz, read, own_cell, own_bits);
		VERTEX.xz += on - at.xz;
		at.xz = on;
	}
	world_xz = at.xz;
	float h = split_on ? ring0_height_known(read, own_cell, own_bits) : ring_height(at.xz, spacing);
#endif
	float lifted = lift_of(at.xz, h);
	vec2 local = at.xz - ring_centre;
	float band = smoothstep(0.8, 0.97, max(abs(local.x), abs(local.y)) / ring_half);
	if (band > 0.0) {
		vec2 lattice = (at.xz - 1.0) / coarse;
		vec2 cell = floor(lattice);
		vec2 t = lattice - cell;
		vec2 p00 = cell * coarse + 1.0;
		vec2 p10 = p00 + vec2(coarse, 0.0);
		vec2 p01 = p00 + vec2(0.0, coarse);
		vec2 p11 = p00 + vec2(coarse);
		float h00 = ring_height(p00, coarse);
		float h10 = ring_height(p10, coarse);
		float h01 = ring_height(p01, coarse);
		float h11 = ring_height(p11, coarse);
		bool even = ((int(cell.x) + int(cell.y)) & 1) == 0;
		float coarse_h = tri_lerp(h00, h10, h01, h11, t, even);
		float coarse_lift = tri_lerp(lift_of(p00, h00), lift_of(p10, h10), lift_of(p01, h01), lift_of(p11, h11), t, even);
		h = mix(h, coarse_h, band);
		lifted = mix(lifted, coarse_lift, band);
	}
	float e = mix(spacing, coarse, band);
	float h_east = land_height(at.xz + vec2(e, 0.0));
	float h_west = land_height(at.xz - vec2(e, 0.0));
	float h_south = land_height(at.xz + vec2(0.0, e));
	float h_north = land_height(at.xz - vec2(0.0, e));
	float hx = h_east - h_west;
	float hz = h_south - h_north;
	slope_normal = normalize(vec3(-hx, 2.0 * e, -hz));
	vec4 kinds_here;
	vec3 more_here;
	face_kind_at(at.xz, kinds_here, more_here);
	face_kind = kinds_here;
	face_more = more_here;
	face_span = vec2(max(max(max(h_east, h_west), max(h_south, h_north)), h), min(min(min(h_east, h_west), min(h_south, h_north)), h));
	ground = h;
	vec2 from_centre = abs(made - ring_centre);
	bool on_edge = abs(max(from_centre.x, from_centre.y) - ring_half) < 0.01;
	float drop = COLOR.r > 0.5 && on_edge ? skirt_depth : 0.0;
	float under = base;
	if (owned_on) {
		under *= 1.0 - land_owned(world_uv(at.xz));
	}
	float footprint_drop = footprint_sunk(at.xz);
	sunk = footprint_drop > 0.0 ? 1.0 : 0.0;
	VERTEX.y += lifted + under - drop - footprint_drop;
	world_at = vec3(at.x, at.y + lifted + under - drop - footprint_drop, at.z);
}
