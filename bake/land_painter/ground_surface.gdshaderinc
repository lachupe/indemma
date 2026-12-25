#ifndef GROUND_SURFACE_INCLUDED
#define GROUND_SURFACE_INCLUDED

#include "res://src/shared/world/shaders/ground_pictures.gdshaderinc"

struct GroundPoint {
	bool on;
	vec3 grass;
	vec3 grass_ratio;
	vec3 wood_floor;
	vec3 marsh;
	vec3 sand;
	float grass_h;
	float floor_h;
	vec3 grass_bump;
	vec3 floor_bump;
	vec3 marsh_bump;
	vec3 sand_bump;
	vec2 dx;
	vec2 dy;
	float fine;
	float broad;
	float light;
};

const vec3 GS_LITTER_COLOUR = vec3(0.34, 0.31, 0.24);
const vec3 GS_MOSS_TINT = vec3(0.86, 0.98, 0.84);
const vec3 GS_EARTH = vec3(0.43, 0.38, 0.29);
const vec3 GS_MUD = vec3(0.31, 0.28, 0.22);
const vec3 GS_STONES = vec3(0.47, 0.45, 0.40);
const vec3 GS_GRASS_DEEP = vec3(0.27, 0.37, 0.19);
const vec3 GS_GRASS_GREEN = vec3(0.34, 0.44, 0.21);
const vec3 GS_GRASS_OLIVE = vec3(0.42, 0.44, 0.22);
const vec3 GS_GRASS_WARM = vec3(0.50, 0.47, 0.25);

GroundPoint gs_plain(vec3 grass_palette, vec2 dx, vec2 dy) {
	GroundPoint gp;
	gp.on = false;
	gp.grass = grass_palette;
	gp.grass_ratio = vec3(1.0);
	gp.wood_floor = GS_LITTER_COLOUR;
	gp.marsh = srgb_in(marsh_color);
	gp.sand = srgb_in(shore_color);
	gp.grass_h = 0.4;
	gp.floor_h = 0.4;
	gp.grass_bump = vec3(0.0);
	gp.floor_bump = vec3(0.0);
	gp.marsh_bump = vec3(0.0);
	gp.sand_bump = vec3(0.0);
	gp.dx = dx;
	gp.dy = dy;
	gp.fine = 0.0;
	gp.broad = 0.0;
	gp.light = dot(grass_palette, COVER_LUMA);
	return gp;
}

float gs_flat_light(vec3 grass_palette, CoverMix cm, vec2 xz) {
	vec3 flat_ground = cm.hold > 0.0 ? mix(grass_palette, cover_state(cover_flat(cm), cm, xz), cm.hold) : grass_palette;
	return dot(flat_ground, COVER_LUMA);
}

#ifdef GROUND_SURFACE

float gs_cover_mix(CoverMix cm, float share, float under, float over) {
	float t = gs_height_mix(share, under, over);
#ifdef LAND_TONE
	t = mix(t, share, clamp((dot(cm.crop_a, vec4(1.0)) + cm.crop_e) / max(cm.hold, 1e-4), 0.0, 1.0));
#endif
	return t;
}

vec3 gs_grass_palette(float swath, vec4 zone, vec4 spot, vec4 near, vec4 far, float lush) {
	float broad = smoothstep(0.28, 0.72, swath + (zone.g - 0.5) * 0.16 + (far.b - 0.5) * 0.08);
	float fine = clamp(near.r * 0.52 + spot.r * 0.28 + far.g * 0.20, 0.0, 1.0);
	float lift = clamp(near.g * 0.45 + spot.g * 0.30 + far.r * 0.25, 0.0, 1.0);
	vec3 cool = mix(GS_GRASS_DEEP, GS_GRASS_GREEN, fine);
	vec3 warm = mix(GS_GRASS_OLIVE, GS_GRASS_WARM, lift);
	vec3 rich = mix(cool, warm, broad);
	rich = mix(rich, rich * vec3(0.9, 1.05, 0.88), lush * (1.0 - broad * 0.45));
	rich *= mix(0.89, 1.11, fine);
	return rich;
}

vec3 gs_grass_rich(vec3 texture_ratio, float swath, vec4 zone, vec4 spot, vec4 near, vec4 far, float lush) {
	vec3 rich = gs_grass_palette(swath, zone, spot, near, far, lush);
	return rich * max(mix(vec3(1.0), texture_ratio, 0.68), vec3(0.0));
}

GroundPoint ground_point(vec2 xz, vec2 dx, vec2 dy, vec3 grass_palette, float wood, CoverMix cm, float slope,
		float wet, float shore, float crowns, float shown, vec4 near, vec4 far) {
	GroundPoint gp = gs_plain(grass_palette, dx, dy);
	gp.on = ground_surface_on;
	gp.light = gs_flat_light(grass_palette, cm, xz);
	if (!gp.on) {
		gp.grass = cover_accents(mix(grass_palette, cover_state(cover_flat(cm), cm, xz), cm.hold), cm, xz);
		gp.grass_ratio = gp.grass / max(grass_palette, vec3(0.02));
	}
	if (!gp.on) {
		return gp;
	}
	float pixel = max(length(dx), length(dy));
	float fine = (1.0 - smoothstep(0.06, 0.3, pixel)) * shown;
	float broad = (1.0 - smoothstep(0.5, 2.2, pixel)) * shown;
	float afar = smoothstep(0.08, 0.6, pixel);
	gp.fine = fine;
	gp.broad = broad;
	GsHex fine_hex = gs_hex(xz / GS_TILE, dx / GS_TILE, dy / GS_TILE);
	GsHex broad_hex = gs_hex(xz / GS_TILE_BROAD + vec2(0.37, 0.71), dx / GS_TILE_BROAD, dy / GS_TILE_BROAD);
	vec4 zone = texture(noise_map, xz / 173.0 + vec2(0.19, 0.61));
	vec4 spot = texture(noise_map, xz / 41.0 + vec2(0.83, 0.27));
	float grass_share = 1.0 - smoothstep(0.85, 1.0, wood);
	float swath = zone.a * 0.7 + spot.b * 0.3;
	vec3 tint = mix(vec3(0.95, 0.97, 0.97), vec3(1.03, 1.025, 0.97), smoothstep(0.3, 0.7, swath));
	tint *= mix(0.95, 1.04, near.a);
	float own = 1.0 - cm.hold;
	vec3 grass = vec3(1.0);
	vec3 bump = vec3(0.0);
	float gh = 0.4;
	vec3 grass_colour = grass_palette * tint;
	if (grass_share > 0.0 && own > 0.001) {
		vec2 s_short;
		vec4 g_short = gs_ground(fine_hex, broad_hex, GS_GRASS_SHORT, fine, broad, s_short);
		grass = g_short.rgb;
		gh = g_short.a;
		bump = gs_bump3(s_short);
		vec2 swath_xz = cover_abs(xz);
		vec4 swath_zone = texture(noise_map, swath_xz / 173.0 + vec2(0.19, 0.61));
		vec4 swath_spot = texture(noise_map, swath_xz / 41.0 + vec2(0.83, 0.27));
		float grass_swath = swath_zone.a * 0.7 + swath_spot.b * 0.3;
		vec3 grass_tint = mix(vec3(0.94, 1.01, 0.97), vec3(1.05, 1.02, 0.86), smoothstep(0.3, 0.7, grass_swath));
		grass_tint *= mix(0.95, 1.04, near.a);
		grass_colour = grass_palette * grass * grass_tint;
		float meadow_rich = smoothstep(0.0, 0.35, cm.meadow);
		vec3 rich = gs_grass_rich(grass, grass_swath, swath_zone, swath_spot, near, far, 0.45 + 0.55 * meadow_rich);
		float grade = clamp((0.66 + 0.26 * meadow_rich) * mix(0.82, 1.0, smoothstep(0.2, 0.7, grass_swath)) * grass_share * own, 0.0, 0.92);
		grass_colour = mix(grass_colour, rich, grade);
		float worn_reach = spot.g * 0.7 + texture(noise_map, xz / 9.3 + vec2(0.41, 0.07)).b * 0.3 + slope * 0.6 - wet * 0.4;
		float worn = smoothstep(0.66, 0.82, worn_reach) * 0.7 * (1.0 - afar * 0.5);
		if (worn > 0.0) {
			vec2 s_worn;
			vec4 w_worn = gs_ground(fine_hex, broad_hex, GS_WORN, fine, broad, s_worn);
			vec3 earth = mix(grass_palette, GS_EARTH, 0.45) * w_worn.rgb * tint;
			float t = gs_height_mix(worn, gh, w_worn.a);
			grass_colour = mix(grass_colour, earth, t);
			bump = mix(bump, gs_bump3(s_worn), t);
			gh = mix(gh, w_worn.a, t);
		}
	}
	if (cm.hold > 0.0) {
		vec2 s0;
		vec4 g0 = gs_ground(fine_hex, broad_hex, cm.layers.x, fine, broad, s0);
		vec3 c = cover_layer_base(cm.layers.x) * cm.tint0 * g0.rgb;
		float h = g0.a;
		vec2 s = s0;
		float done = cm.weights.x;
		if (cm.layers.y >= 0 && cm.weights.y > 0.01) {
			vec2 s1;
			vec4 g1 = gs_ground(fine_hex, broad_hex, cm.layers.y, fine, broad, s1);
			float t = gs_cover_mix(cm, cm.weights.y / (done + cm.weights.y), h, g1.a);
			c = mix(c, cover_layer_base(cm.layers.y) * cm.tint1 * g1.rgb, t);
			h = mix(h, g1.a, t);
			s = mix(s, s1, t);
			done += cm.weights.y;
		}
		if (cm.layers.z >= 0 && cm.weights.z > 0.01) {
			vec2 s2;
			vec4 g2 = gs_ground(fine_hex, broad_hex, cm.layers.z, fine, broad, s2);
			float t = gs_cover_mix(cm, cm.weights.z / (done + cm.weights.z), h, g2.a);
			c = mix(c, cover_layer_base(cm.layers.z) * cm.tint2 * g2.rgb, t);
			h = mix(h, g2.a, t);
			s = mix(s, s2, t);
		}
		c = cover_state(c * tint, cm, xz);
		float t = gs_height_mix(cm.hold, gh, h);
		grass_colour = mix(grass_colour, c, t);
		gh = mix(gh, h, t);
		bump = mix(bump, gs_bump3(s) * (cm.bump / 0.6), t);
	}
	grass_colour = cover_accents(grass_colour, cm, xz);
	gp.grass = grass_colour;
	gp.grass_ratio = grass_colour / max(grass_palette, vec3(0.02));
	gp.grass_h = gh;
	gp.grass_bump = bump;
	vec4 g_lush = vec4(1.0, 1.0, 1.0, 0.4);
	vec2 s_lush = vec2(0.0);
	if (wet > 0.0) {
		g_lush = gs_ground(fine_hex, broad_hex, GS_GRASS_LUSH, fine, broad, s_lush);
	}
	if (wet > 0.0) {
		vec2 s_mud;
		vec4 mud = gs_ground(fine_hex, broad_hex, GS_MUD_LAYER, fine, broad, s_mud);
		vec3 marsh_palette = srgb_in(marsh_color);
		vec3 reeds = marsh_palette * g_lush.rgb * vec3(0.95, 1.0, 0.94) * tint;
		float mud_share = smoothstep(0.35, 0.75, spot.b * 0.6 + wet * 0.4);
		float t = gs_height_mix(mud_share * 0.8, g_lush.a, mud.a);
		gp.marsh = mix(reeds, mix(marsh_palette, GS_MUD, 0.6) * mud.rgb, t);
		gp.marsh_bump = mix(gs_bump3(s_lush), gs_bump3(s_mud), t);
	}
	if (shore > 0.0) {
		vec2 s_sand;
		vec4 sand = gs_ground(fine_hex, broad_hex, GS_SAND, fine, broad, s_sand);
		gp.sand = srgb_in(shore_color) * sand.rgb * mix(0.97, 1.03, near.a);
		gp.sand_bump = gs_bump3(s_sand);
	}
	vec3 canopy = srgb_in(forest_color) * mix(0.74, 1.12, smoothstep(0.25, 0.7, crowns));
	float canopy_share = mix(0.35, 0.92, smoothstep(0.02, 0.2, pixel));
	gp.wood_floor = canopy;
	if (wood > 0.0) {
		vec2 s_litter;
		vec4 litter = gs_ground(fine_hex, broad_hex, GS_LITTER, fine, broad, s_litter);
		vec3 floor_ratio = litter.rgb;
		float fh = litter.a;
		vec2 s = s_litter;
		float drift = smoothstep(0.45, 0.7, texture(noise_map, xz / 23.0 + vec2(0.07, 0.53)).r * 0.7 + far.b * 0.3);
		if (drift > 0.0) {
			vec2 s_leaves;
			vec4 leaves = gs_ground(fine_hex, broad_hex, GS_LEAVES, fine, broad, s_leaves);
			float t = gs_height_mix(drift, fh, leaves.a);
			floor_ratio = mix(floor_ratio, leaves.rgb * vec3(0.95, 0.93, 0.9), t);
			fh = mix(fh, leaves.a, t);
			s = mix(s, s_leaves, t);
		}
		float moss = mix(0.3, 0.85, smoothstep(0.4, 0.7, spot.a * 0.6 + wet * 0.5 + (1.0 - crowns) * 0.3));
		vec3 litter_colour = GS_LITTER_COLOUR * floor_ratio;
		vec3 moss_colour = srgb_in(forest_color) * GS_MOSS_TINT * mix(vec3(1.0), floor_ratio, 0.6);
		vec3 floor_colour = mix(litter_colour, moss_colour, moss);
		floor_colour *= mix(0.82, 1.06, smoothstep(0.25, 0.7, crowns)) * mix(0.95, 1.04, near.a);
		float grain = dot(floor_ratio, vec3(0.299, 0.587, 0.114));
		gp.wood_floor = mix(floor_colour, canopy * mix(1.0, grain, 0.5), canopy_share);
		gp.floor_h = fh;
		gp.floor_bump = gs_bump3(s) * (1.0 - canopy_share * 0.5);
	}
	return gp;
}

vec4 gs_road(GroundPoint gp, vec2 xz, int layer, float scale, bool square, out vec2 slope) {
	slope = vec2(0.0);
	if (!gp.on) {
		return vec4(1.0, 1.0, 1.0, 0.5);
	}
	GsHex fine_hex = gs_road_hex(xz, gp.dx, gp.dy, scale, square);
	float broad_scale = scale * 4.3;
	GsHex broad_hex = gs_hex_turned(xz / broad_scale + vec2(0.11, 0.87), gp.dx / broad_scale, gp.dy / broad_scale, square);
	return gs_ground(fine_hex, broad_hex, layer, gp.fine, gp.broad * mix(1.0, 0.2, gp.fine), slope);
}

#else

GroundPoint ground_point(vec2 xz, vec2 dx, vec2 dy, vec3 grass_palette, float wood, CoverMix cm, float slope,
		float wet, float shore, float crowns, float shown, vec4 near, vec4 far) {
	GroundPoint gp = gs_plain(grass_palette, dx, dy);
	gp.light = gs_flat_light(grass_palette, cm, xz);
	gp.grass = cover_accents(mix(grass_palette, cover_state(cover_flat(cm), cm, xz), cm.hold), cm, xz);
	gp.grass_ratio = gp.grass / max(grass_palette, vec3(0.02));
	return gp;
}

vec4 gs_road(GroundPoint gp, vec2 xz, int layer, float scale, bool square, out vec2 slope) {
	slope = vec2(0.0);
	return vec4(1.0, 1.0, 1.0, 0.5);
}

#endif
#endif
