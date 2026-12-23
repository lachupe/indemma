#define COVER_TABLES_HELD
#include "res://src/shared/world/shaders/land_vertex.gdshaderinc"
#include "res://src/shared/world/shaders/cover_codecs.gdshaderinc"
#include "res://src/shared/world/shaders/ground_pictures.gdshaderinc"
#include "res://src/shared/world/shaders/land_way.gdshaderinc"
#include "res://src/shared/world/shaders/land_finish.gdshaderinc"
#include "res://src/shared/world/shaders/mountain_rock.gdshaderinc"
#include "res://src/runtime/world/shaders/atlas_tones.gdshaderinc"

#if CURRENT_RENDERER == RENDERER_MOBILE
#define LAND_SHARES_FROM_MAPS
#endif
#ifdef LAND_SHARES_FROM_MAPS
uniform sampler2D world_classes : filter_linear_mipmap, repeat_disable;
#endif
uniform sampler2DArray bake_near_levels : filter_linear, repeat_enable;
uniform vec4 bake_rect[3];
uniform int bake_layer[3];
uniform int bake_row[3];
uniform int bake_chunks[3];
uniform int bake_held[96];
uniform sampler2DArray far_levels : filter_linear_mipmap, repeat_disable;
uniform vec2 far_first[3];
uniform int far_held[3];
uniform int far_tiles[3];
uniform vec4 far_shape[3];
uniform float far_lod_last = 0.0;

const int FAR_LEVELS = 3;
const int FAR_PASSES = 3;

float bake_use(int slot, vec2 xz, float pixel) {
	vec4 rect = bake_rect[slot];
	if (rect.z <= 0.0) {
		return 0.0;
	}
	vec2 inside = (xz - rect.xy) / rect.z;
	vec2 edge = min(inside, 1.0 - inside);
	int chunks = max(bake_chunks[slot], 1);
	ivec2 chunk = clamp(ivec2(floor(fract(xz / rect.z) * float(chunks))), ivec2(0), ivec2(chunks - 1));
	float held = float((bake_held[bake_row[slot] + chunk.y] >> chunk.x) & 1);
	return smoothstep(0.0, 0.04, min(edge.x, edge.y)) * held * (1.0 - smoothstep(1.5, 3.0, pixel * rect.w / rect.z));
}

vec4 bake_read(int slot, int pass_index, vec2 xz) {
	return texture(bake_near_levels, vec3(xz / bake_rect[slot].z, float(bake_layer[slot] + pass_index)));
}

float far_use(int level, vec2 field, float pixel, out vec3 at, out float lod) {
	vec4 shape = far_shape[level];
	int ring = far_tiles[level];
	if (ring <= 0) {
		return 0.0;
	}
	float span = shape.x * shape.y;
	vec2 tile = floor(field / span);
	ivec2 rel = ivec2(tile - far_first[level]);
	if (rel.x < 0 || rel.y < 0 || rel.x >= ring || rel.y >= ring) {
		return 0.0;
	}
	ivec2 slot = ivec2(int(mod(tile.x, float(ring))), int(mod(tile.y, float(ring))));
	int index = slot.y * ring + slot.x;
	if (((far_held[level] >> index) & 1) == 0) {
		return 0.0;
	}
	float side = shape.y + 2.0 * shape.z;
	at = vec3(((field - tile * span) / shape.x + shape.z) / side, shape.w + float(index * FAR_PASSES));
	lod = clamp(log2(max(pixel / shape.x, 1.0)), 0.0, far_lod_last);
	vec2 inside = (field - far_first[level] * span) / (span * float(ring));
	vec2 edge = min(inside, 1.0 - inside);
	float last = level == FAR_LEVELS - 1 || far_tiles[min(level + 1, FAR_LEVELS - 1)] <= 0 ? 1.0 : 0.0;
	return max(last, smoothstep(0.0, 0.04, min(edge.x, edge.y)) * (1.0 - smoothstep(1.5, 3.0, pixel / shape.x)));
}

void land_baked(vec2 xz, vec2 class_wander, out vec3 colour, out vec3 bump, out float water, out vec3 cover, out float marsh, out float country) {
	float pixel = length(fwidth(xz));
	vec4 sums[3] = vec4[3](vec4(0.0), vec4(0.0), vec4(0.0));
	float left = 1.0;
	for (int slot = 0; slot < 3 && left > 0.001; slot++) {
		float use = bake_use(slot, xz, pixel) * left;
		if (use > 0.0) {
			for (int p = 0; p < FAR_PASSES; p++) {
				sums[p] += bake_read(slot, p, xz) * use;
			}
			left -= use;
		}
	}
	vec2 field = vec2(xz.x + world_origin.x * 16.0, xz.y - world_origin.y * 16.0);
	for (int level = 0; level < FAR_LEVELS && left > 0.001; level++) {
		vec3 at;
		float lod;
		float use = far_use(level, field, pixel, at, lod) * left;
		if (use > 0.0) {
			for (int p = 0; p < FAR_PASSES; p++) {
				sums[p] += textureLod(far_levels, vec3(at.xy, at.z + float(p)), lod) * use;
			}
			left -= use;
		}
	}
	sums[0] += vec4(srgb_in(water_color), 0.0) * left;
	sums[1] += vec4(0.5, 0.5, 1.0, 0.0) * left;
	sums[2] += vec4(1.0, 0.0, 1.0, 0.0) * left;
	colour = sums[0].rgb;
	marsh = sums[0].a;
	country = sums[1].a;
	vec2 n = sums[1].rg * 2.0 - 1.0;
	bump = vec3(n.x, sqrt(max(1.0 - dot(n, n), 0.0)), n.y);
	water = sums[1].b;
	cover = sums[2].rgb;
#ifdef LAND_SHARES_FROM_MAPS
	marsh = smoothstep(0.2, 0.6, texture(world_classes, world_uv(xz + class_wander)).g);
	country = country_on ? land_country(world_uv(xz)) : 0.0;
#endif
}

#ifdef GROUND_SURFACE
float bake_texel_at(vec2 xz, float pixel) {
	float t = bake_rect[2].w > 0.0 ? bake_rect[2].z / bake_rect[2].w : max(far_shape[0].x, 1.0);
	if (bake_rect[1].w > 0.0) {
		t = mix(t, bake_rect[1].z / bake_rect[1].w, bake_use(1, xz, pixel));
	}
	if (bake_rect[0].w > 0.0) {
		t = mix(t, bake_rect[0].z / bake_rect[0].w, bake_use(0, xz, pixel));
	}
	return t;
}

bool land_near_at(vec2 xz, float pixel, out LandNear n) {
	int slot = -1;
	for (int k = 2; k >= 0; k--) {
		if (bake_use(k, xz, pixel) >= 0.5) {
			slot = k;
		}
	}
	if (slot < 0) {
		n = land_near_read(vec4(1.0), vec4(0.0));
		return false;
	}
	vec4 rect = bake_rect[slot];
	ivec2 texel = clamp(ivec2(floor(fract(xz / rect.z) * rect.w)), ivec2(0), ivec2(int(rect.w) - 1));
	n = land_near_read(texelFetch(bake_near_levels, ivec3(texel, bake_layer[slot] + LAND_NEAR_GROUND_PASS), 0),
		texelFetch(bake_near_levels, ivec3(texel, bake_layer[slot] + LAND_NEAR_ROAD_PASS), 0));
	return true;
}

vec3 land_near_detail(vec2 xz, float road, float marsh, vec3 normal, float eye_away, vec3 to_eye, float share, float country, bool has_near, LandNear cm, out vec3 slope) {
	vec2 dx = dFdx(xz);
	vec2 dy = dFdy(xz);
	float texel = bake_texel_at(xz, length(fwidth(xz)));
	share *= 1.0 - smoothstep(0.3, 0.56, country);
	if (!has_near) {
		float fallback_texel = max(far_shape[0].x, 1.0);
		int fallback_layer = road > 0.35 ? GS_PATH : (marsh > 0.35 ? GS_MUD_LAYER : (country > 0.45 || normal.y < 0.78 ? GS_STONY : GS_GRASS_SHORT));
		return gs_near_detail(xz, dx, dy, fallback_texel, share, ivec2(fallback_layer, -1), vec2(1.0, 0.0),
			bvec2(false, false), 1.0, false, 1.0, slope);
	}
	if (cm.layers.x < 0) {
		slope = vec3(0.0);
		return vec3(1.0);
	}
	int way_surface = cm.road_surface > 0 ? cm.road_surface : COVER_ROAD_DIRT;
	int way_condition = cm.road_surface > 0 ? cm.road_condition : COVER_ROAD_WORN;
	bool way_stones = road_stones_kind(way_surface, way_condition) != ROAD_STONES_NONE;
	ivec2 layers = cm.layers;
	vec2 weights = cm.weights;
	int stones_kind = road_stones_kind(way_surface, way_condition);
	float t_b = road_stones_blend(xz, cm.road_surface, cm.road_condition, cm.road_surface_b, cm.road_condition_b, cm.road_b,
		length(fwidth(xz)));
	float stones_share = stones_kind != ROAD_STONES_NONE ? 1.0 - t_b : 0.0;
	int stones_b = road_stones_kind(cm.road_surface_b, cm.road_condition_b);
	if (cm.road_b > 0.0 && stones_b != ROAD_STONES_NONE) {
		stones_share += t_b;
		stones_kind = stones_kind != ROAD_STONES_NONE ? stones_kind : stones_b;
	}
	bool paved = road_row(way_surface, 12) > 0.5;
	float way_lost = way_stones ? ROAD_STONES_GRAIN : (paved ? GS_PAVING_JOINTS : 1.0);
	vec3 factor = gs_near_detail(xz, dx, dy, texel, share, layers, weights, cm.way,
		way_stones ? ROAD_STONES_GRAIN_SCALE : road_row(way_surface, 7), paved, way_lost, slope);
	if (stones_kind != ROAD_STONES_NONE && road * share * stones_share > 0.001) {
		vec2 s_pixel = vec2(0.0);
		vec2 s_texel = vec2(0.0);
		bool own_stones = road_stones_kind(cm.road_surface, cm.road_condition) != ROAD_STONES_NONE;
		int stones_cond = own_stones ? cm.road_condition : cm.road_condition_b;
		int stones_surface = own_stones ? cm.road_surface : cm.road_surface_b;
		float pixel = length(fwidth(xz));
		int steps = road_stones_parallax_steps(eye_away);
		vec2 seen = road_stones_parallax(xz, stones_kind, stones_surface, stones_cond, pixel, to_eye, steps);
		vec3 at_pixel = vec3(1.0);
		vec3 at_texel = vec3(1.0);
		int looks = 2 + int(min(pixel, 0.0));
		for (int i = 0; i < looks; i++) {
			vec2 s_one;
			vec3 one = road_stones(i == 0 ? seen : xz, stones_kind, stones_surface, stones_cond, i == 0 ? pixel : texel, s_one).rgb;
			if (i == 0) {
				at_pixel = one;
				s_pixel = s_one;
			} else {
				at_texel = one;
				s_texel = s_one;
			}
		}
		float w = road * share * stones_share;
		factor *= mix(vec3(1.0), clamp(at_pixel / max(at_texel, vec3(0.05)), vec3(0.25), vec3(3.0)), w);
		slope += gs_bump3(s_pixel - s_texel) * w;
	}
	return factor;
}
#endif

float atlas_fine(vec2 field, float pixel) {
	vec3 at;
	float lod;
	return far_use(0, field, pixel, at, lod);
}

float atlas_marshland(vec2 field) {
	vec3 at;
	float lod;
	float use = far_use(FAR_LEVELS - 1, field, 0.0, at, lod);
	return use > 0.0 ? textureLod(far_levels, at, far_lod_last).a * use : 0.0;
}

vec3 atlas_colour(vec3 atlas_base, vec3 atlas_slope, float atlas_road, float atlas_water, float atlas_marsh, float marshland, float fine) {
	float lightness = dot(atlas_base, COVER_LUMA);
	float yellow = atlas_base.g - atlas_base.b;
	float ruddy = atlas_base.r - atlas_base.g;
	float blueness = (2.0 * atlas_base.b - atlas_base.r - atlas_base.g) / max(lightness, 0.05) + 0.2 * (1.0 - atlas_water);
	float thin = 1.0 - smoothstep(0.5, 0.6, atlas_water);
	float marshy = fine * (0.03 + (0.1 + 0.6 * atlas_marsh) * thin);
	float open_water = 1.0 - (1.0 - smoothstep(-0.42, -0.28, blueness - marshy)) * smoothstep(0.05, 0.2, marshland);
	float covered = smoothstep(0.015, 0.6, atlas_water);
	float wet = covered * (1.0 - open_water);
	atlas_marsh = max(atlas_marsh * (1.0 - smoothstep(0.33, 0.43, lightness)), wet);
	float woods = smoothstep(0.0, 0.04, yellow) * (1.0 - smoothstep(-0.03, 0.01, ruddy)) * (1.0 - smoothstep(0.32, 0.4, lightness)) * (1.0 - atlas_marsh);
	float bright = smoothstep(0.46, 0.7, lightness);
	float field = max(smoothstep(0.02, 0.12, yellow), smoothstep(0.02, 0.06, ruddy)) * (1.0 - woods) * (1.0 - bright);
	vec3 pigment = max(vec3(0.0), mix(vec3(lightness), atlas_base, 1.35));
	vec3 land = mix(pigment, atlas_base, bright);
	land = mix(land, lightness * vec3(1.08, 1.17, 0.46), field * 0.6);
	land = mix(land, lightness * vec3(0.5, 0.86, 0.6), woods * 0.85);
	land = mix(land, atlas_wetland(lightness, wet * 0.2), atlas_marsh * 0.75);
	float facing = dot(atlas_slope.xz, normalize(SLOPE_LIGHT_FROM.xz));
	float rise = facing * 1.6 / (1.0 + abs(facing) * 1.2) * (1.0 - bright * 0.5);
	land *= vec3(1.0) + rise * (rise > 0.0 ? vec3(0.8, 0.74, 0.6) : vec3(0.68, 0.6, 0.44));
	vec3 russet = vec3(0.47, 0.235, 0.1) * (0.8 + lightness * 0.5);
	land = mix(land, russet, smoothstep(0.04, 0.34, atlas_road) * 0.8);
	return mix(land, atlas_open_water(atlas_base), covered * open_water);
}

void fragment() {
	vec2 uv = world_uv(world_xz);
	float cut_rim;
	if (land_left_out(uv, CAMERA_POSITION_WORLD, CAMERA_DIRECTION_WORLD, FRAGCOORD.xy, cut_rim)) {
		discard;
	}
	vec3 normal = normalize(slope_normal);
	vec2 class_wander = (vec2(texture(noise_map, world_xz / 47.0 + vec2(0.13, 0.71)).r, texture(noise_map, world_xz / 47.0 + vec2(0.67, 0.29)).r) - 0.5) * 14.0
		+ (vec2(texture(noise_map, world_xz / 11.0 + vec2(0.41, 0.05)).g, texture(noise_map, world_xz / 11.0 + vec2(0.93, 0.57)).g) - 0.5) * 5.0;
	vec3 color;
	vec3 lit_bump;
	float sea;
	vec3 baked_cover;
	float marsh_here;
	float country;
	land_baked(world_xz, class_wander, color, lit_bump, sea, baked_cover, marsh_here, country);
	float baked_hold = baked_cover.r;
#ifdef MOUNTAIN_SURFACE
	float live_face;
	ms_facing(normal, live_face);
	vec3 drawn_facing = cross(dFdx(world_at), dFdy(world_at));
	float drawn_steep = 1.0 - abs(drawn_facing.y) / max(length(drawn_facing), 1e-7);
	live_face = max(live_face, smoothstep(0.35, 0.6, max(1.0 - normal.y, drawn_steep)));
	if (mountain_surface_on && (live_face > 0.001 || fwidth(live_face) > 0.0)) {
		vec4 near = texture(noise_map, world_xz / 29.0);
		vec4 far = texture(noise_map, world_xz / 260.0);
		float mountain = smoothstep(0.3, 0.56, country + (near.g - 0.5) * 0.3 + (far.b - 0.5) * 0.24);
		bool pictured;
		vec3 rock_normal;
		MountainPoint fp = mountain_rock_point(world_xz, ground, normal, mountain, 0.0, near, far, CAMERA_POSITION_WORLD, pictured,
			rock_normal);
		vec3 face_bump = fp.bumped;
		vec3 face_colour = mix(color, fp.rock_colour * 0.92, fp.rock);
		float face_snow = ground > snow_line - MS_SNOW_REACH ? mountain_snow_share(world_xz, ground, normal, fp, near, far, face_bump) : 0.0;
		face_colour = mix(face_colour, mountain_snow_colour(world_xz, normal, fp), face_snow);
		color = mix(color, face_colour, live_face);
		lit_bump = normalize(mix(lit_bump, face_bump, live_face));
		baked_hold = mix(baked_hold, cover_hold(normal, fp), live_face);
	}
#endif
	float river = baked_cover.b;
	float road_here = baked_cover.g;
	float road_pool = sea * smoothstep(0.4, 0.8, road_here);
#ifdef GROUND_SURFACE
	LandNear marsh_near;
	bool has_near = land_near_at(world_xz, length(fwidth(world_xz)), marsh_near);
	if (has_near) {
		marsh_here = marsh_near.marsh;
	}
#endif
	if (atlas_amount > 0.0) {
		vec2 field = vec2(world_xz.x + world_origin.x * 16.0, world_xz.y - world_origin.y * 16.0);
		float fine = atlas_fine(field, length(fwidth(world_xz)));
		color = mix(color, atlas_colour(color, normal, road_here, max(sea, river), marsh_here, atlas_marshland(field), fine), atlas_amount);
		lit_bump = normalize(mix(lit_bump, normal, 0.88 * atlas_amount));
	}
	LandWeather weather;
	color = land_marks(color, uv, class_wander, max(sea, river), baked_hold, road_here, weather);
#ifdef GROUND_SURFACE
	float near_away = length(CAMERA_POSITION_WORLD - world_at);
	float near_share = gs_detail_share(near_away) * (1.0 - max(sea, river));
	if (near_share > 0.001 || fwidth(near_share) > 0.0) {
		vec3 near_slope;
		color *= land_near_detail(world_xz, road_here, marsh_here, normal, near_away, normalize(CAMERA_POSITION_WORLD - world_at), near_share, country, has_near, marsh_near, near_slope);
		lit_bump = normalize(lit_bump + near_slope);
	}
#endif
	LandLook look = land_light(color, lit_bump, max(sea, road_pool), road_pool, marsh_here, weather, cut_rim, CAMERA_POSITION_WORLD);
	ALBEDO = to_output(look.colour);
#ifdef LAND_LIT
	NORMAL = normalize((VIEW_MATRIX * vec4(look.normal, 0.0)).xyz);
	ROUGHNESS = look.rough;
	SPECULAR = look.spec;
#endif
}
