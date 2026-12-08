#include "res://src/runtime/world/shaders/land_vertex.gdshaderinc"
#include "res://src/runtime/world/shaders/water.gdshaderinc"

uniform sampler2D world_sea_mask : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform sampler2D room_grounds : filter_nearest, repeat_disable;
uniform sampler2D room_roads : filter_nearest, repeat_disable;
uniform sampler2D room_offsets : filter_nearest, repeat_disable;
uniform vec3 deep_sea_color : source_color = vec3(0.184, 0.325, 0.447);
global uniform float water_detail;
uniform vec3 river_color : source_color = vec3(0.13, 0.18, 0.17);
uniform vec3 road_color : source_color = vec3(0.482, 0.435, 0.341);

#include "res://src/runtime/world/shaders/cover_ground.gdshaderinc"
#include "res://src/runtime/world/shaders/ground_surface.gdshaderinc"
#include "res://src/runtime/world/shaders/road_surface.gdshaderinc"
#include "res://src/runtime/world/shaders/road_wear.gdshaderinc"

#ifdef LAND_BAKE
uniform int bake_pass = 0;
#endif
#if defined(LAND_BAKE) && defined(GROUND_SURFACE)
LandNear land_near_of(CoverMix cm, float wood_class, float road, float marsh) {
	float wood = wood_class * (1.0 - cm.hold) * (1.0 - cm.open);
	float rest = 1.0 - road;
	int way_surface = cm.road_surface > 0 ? cm.road_surface : COVER_ROAD_DIRT;
	int way_condition = cm.road_surface > 0 ? cm.road_condition : COVER_ROAD_WORN;
	bool way_stones = road_stones_kind(way_surface, way_condition) != ROAD_STONES_NONE;
	int ids[5] = int[5](cm.layers.x, cm.layers.y, GS_GRASS_SHORT, GS_LITTER,
		way_stones ? ROAD_STONES_GRAIN_LAYER : int(road_row(way_surface, 0)));
	float ws[5] = float[5](cm.weights.x * rest, cm.weights.y * rest, (1.0 - cm.hold) * (1.0 - wood) * rest, wood * rest, road);
	int top0 = -1;
	int top1 = -1;
	for (int i = 0; i < 5; i++) {
		if (ids[i] < 0 || ws[i] <= 0.01) {
			continue;
		}
		if (top0 < 0 || ws[i] > ws[top0]) {
			top1 = top0;
			top0 = i;
		} else if (top1 < 0 || ws[i] > ws[top1]) {
			top1 = i;
		}
	}
	LandNear n;
	n.layers = ivec2(top0 >= 0 ? ids[top0] : -1, top1 >= 0 ? ids[top1] : -1);
	n.weights = vec2(top0 >= 0 ? ws[top0] : 0.0, top1 >= 0 ? ws[top1] : 0.0);
	n.way = bvec2(top0 == 4, top1 == 4);
	n.road_surface = cm.road_surface;
	n.road_condition = cm.road_condition;
	n.road_surface_b = cm.road_surface_b;
	n.road_condition_b = cm.road_condition_b;
	n.road_b = cm.road_b;
	n.marsh = marsh;
	return n;
}
#endif

#ifdef LAND_SAMPLED
uniform sampler2DArray bake_near_levels : filter_linear, repeat_enable;
uniform sampler2DArray bake_far_levels : filter_linear, repeat_enable;
uniform vec4 bake_rect[3];
uniform int bake_far[3];
uniform int bake_layer[3];
uniform int bake_row[3];
uniform int bake_chunks[3];
uniform int bake_held[192];
#endif

#include "res://src/runtime/world/shaders/land_finish.gdshaderinc"

const float ROOM_KIND_STEP = 28.0;
const float ROAD_STEP = 16.0;
const float ROAD_OFFSET_STEP = 16.0;
const float ROAD_OFFSET_ZERO = 128.0;
vec4 room_ground(ivec2 t) {
	ivec2 size = textureSize(room_grounds, 0);
	if (t.x < 0 || t.y < 0 || t.x >= size.x || t.y >= size.y) {
		return vec4(0.0);
	}
	return texelFetch(room_grounds, t, 0);
}
bool cell_built(ivec2 t) {
	int per = textureSize(room_mask, 0).x / int(world_box.z);
	return built_in_detail(t * per + ivec2(per / 2));
}
int room_kind(float a) {
	return int(floor(a * 255.0 / ROOM_KIND_STEP + 0.5)) - 1;
}

vec3 mountain_rock(vec2 xz, float h, float grain) {
	float patches = texture(noise_map, xz / 97.0).g;
	float strata = texture(noise_map, vec2(xz.x + xz.y * 0.6, h * 7.0) / 53.0).r;
	vec3 own = region_rock(xz).rgb;
	vec3 c = mix(own, region_high(own), smoothstep(0.35, 0.85, patches) * 0.5);
	c *= mix(0.78, 1.1, strata);
	return c * mix(0.84, 1.06, grain);
}
vec3 scree_ground(float grain) {
	return srgb_in(scree_color) * mix(0.88, 1.08, grain);
}
vec3 stony_ground(vec2 xz, float h, float grain, float patch) {
	return mix(mountain_rock(xz, h, grain), scree_ground(grain), smoothstep(0.45, 0.68, patch) * 0.75);
}

vec3 marsh_wet(vec3 marsh, vec4 near, vec4 far, float crowns) {
	float reeds = smoothstep(0.3, 0.75, crowns * 0.55 + near.r * 0.45);
	float hollow = smoothstep(0.38, 0.78, near.g * 0.65 + far.b * 0.35);
	vec3 c = marsh * mix(0.84, 0.94, far.r);
	c = mix(c, c * vec3(1.12, 1.0, 0.68), reeds * 0.6);
	return mix(c, c * vec3(0.64, 0.71, 0.72), hollow * 0.8);
}

vec3 room_colour(vec4 g, vec2 xz, vec4 near, vec4 far, float crowns, GroundPoint gp, float cover_hold) {
	int kind = room_kind(g.a);
	vec3 c = g.rgb;

	if (kind == 1 && gp.on) {
		c = gp.wood_floor * c / max(srgb_in(forest_color), vec3(0.02));
	} else if (kind == 0 && gp.on) {
		c *= gp.grass_ratio;
	} else if (kind == 1) {
		c *= mix(0.8, 1.1, smoothstep(0.25, 0.7, crowns));
	} else if (kind == 0) {
		c = mix(c, c * vec3(1.03, 1.0, 0.94), smoothstep(0.35, 0.65, far.r) * 0.5);
		c *= mix(0.95, 1.04, near.r);
	} else if (kind == 2) {
		vec3 stony = stony_ground(xz, 0.0, texture(noise_map, xz / 17.0).b, near.b);
		c *= stony / max(srgb_in(rock_color), vec3(0.02));
	} else if (kind == 5) {
		c = marsh_wet(gp.marsh, near, far, crowns);
	} else if (kind >= 4 && kind <= 6) {
		c *= mix(0.93, 1.05, texture(noise_map, xz / 23.0 + vec2(0.0, TIME * 0.01)).r);
	}
	if (kind >= 0 && kind <= 2) {
		c = mix(c, gp.grass, cover_hold);
	}
	return c;
}

const float ABRUPT_STEEP_LOW = 0.1;
const float ABRUPT_STEEP_HIGH = 0.25;
float abrupt_rock_at(float steep) {
	return clamp(face_more.z, 0.0, 1.0) * smoothstep(ABRUPT_STEEP_LOW, ABRUPT_STEEP_HIGH, steep);
}

const float CLIFF_DROP_LOW = 10.0;
const float CLIFF_DROP_HIGH = 15.0;
const float CLIFF_DROP_WANDER = 5.0;
const float CLIFF_ROOM_SHARE = 0.1;
float cliff_at(vec2 uv, float ridges, float grain) {
	vec2 texel = 1.0 / vec2(textureSize(world_height, 0));
	float east = textureLod(world_height, uv + vec2(texel.x, 0.0), 0.0).r - textureLod(world_height, uv - vec2(texel.x, 0.0), 0.0).r;
	float south = textureLod(world_height, uv + vec2(0.0, texel.y), 0.0).r - textureLod(world_height, uv - vec2(0.0, texel.y), 0.0).r;
	float drop = length(vec2(east, south));
	float wander = ((ridges - 0.5) * 0.7 + (grain - 0.5) * 0.3) * CLIFF_DROP_WANDER;
	return smoothstep(CLIFF_DROP_LOW, CLIFF_DROP_HIGH, drop + wander);
}

const float FACE_DROP_LOW = 8.0;
const float FACE_DROP_HIGH = 12.0;
const float FACE_REACH_LEAST = 0.45;
const float FACE_REACH_MOST = 1.6;
const float FACE_LIP = 0.4;
float rock_face(vec2 uv, vec2 xz) {
	vec2 texel = 1.0 / vec2(textureSize(world_height, 0));
	float here = textureLod(world_height, uv, 0.0).r;
	float east = textureLod(world_height, uv + vec2(texel.x, 0.0), 0.0).r;
	float west = textureLod(world_height, uv - vec2(texel.x, 0.0), 0.0).r;
	float south = textureLod(world_height, uv + vec2(0.0, texel.y), 0.0).r;
	float north = textureLod(world_height, uv - vec2(0.0, texel.y), 0.0).r;
	float drop = length(vec2(east - west, south - north));
	float top = max(max(east, west), max(north, south));
	float low = min(min(east, west), min(north, south));
	float up = clamp((here - low) / max(top - low, 0.001), 0.0, 1.0);
	float wander = texture(noise_map, xz / 13.0).r * 0.65 + texture(noise_map, xz / 41.0 + vec2(0.31, 0.57)).b * 0.35;
	float face = smoothstep(FACE_DROP_LOW, FACE_DROP_HIGH, drop * mix(FACE_REACH_LEAST, FACE_REACH_MOST, wander));
	float lip = FACE_LIP * smoothstep(0.42, 0.8, texture(noise_map, xz / 9.0 + vec2(0.71, 0.13)).g);
	return face * (1.0 - smoothstep(1.0 - lip, 1.0 - lip + 0.06, up) * step(0.02, lip));
}

vec3 face_rock(vec2 xz, float h, float grain) {
	float patches = texture(noise_map, xz / 97.0).g;
	float strata = texture(noise_map, vec2(xz.x + xz.y, h * 9.0) / 61.0).r;
	float cracks = texture(noise_map, xz / 6.0 + vec2(h * 0.013, 0.0)).b;
	vec3 own = region_rock(xz).rgb;
	vec3 c = mix(own, region_high(own), smoothstep(0.3, 0.8, patches) * 0.5);
	c *= mix(0.74, 1.08, strata);
	c *= mix(0.66, 1.0, smoothstep(0.22, 0.55, cracks));
	return soft_face(c * mix(0.9, 1.04, grain), xz, h, 1.0);
}

#include "res://src/runtime/world/shaders/land_paint.gdshaderinc"
#include "res://src/runtime/world/shaders/mountain_surface.gdshaderinc"

#ifdef LAND_SAMPLED
vec4 bake_read(int slot, int pass_index, vec2 xz) {
	vec3 at = vec3(xz / bake_rect[slot].z, float(bake_layer[slot] + pass_index));
	if (bake_far[slot] > 0) {
		return texture(bake_far_levels, at);
	}
	return texture(bake_near_levels, at);
}

float bake_use(int slot, vec2 xz, float pixel) {
	vec4 rect = bake_rect[slot];
	vec2 inside = (xz - rect.xy) / rect.z;
	vec2 edge = min(inside, 1.0 - inside);
	int chunks = max(bake_chunks[slot], 1);
	ivec2 chunk = clamp(ivec2(floor(fract(xz / rect.z) * float(chunks))), ivec2(0), ivec2(chunks - 1));
	float held = float((bake_held[bake_row[slot] + chunk.y] >> chunk.x) & 1);
	return smoothstep(0.0, 0.04, min(edge.x, edge.y)) * held * (1.0 - smoothstep(1.5, 3.0, pixel * rect.w / rect.z));
}

void land_stand_in(vec2 xz, out vec3 colour, out vec3 b, out vec3 cover) {
	vec2 uv = world_uv(xz);
	vec4 kind = texture(world_classes, uv);
	float water = smoothstep(LAND_READ_SEA, LAND_READ_SEA_FULL, kind.b);
	float mountain = country_on ? smoothstep(0.3, 0.56, texture(world_country, uv).r) : 0.0;
	colour = srgb_in(grass_color);
	colour = mix(colour, srgb_in(marsh_color), smoothstep(0.2, 0.6, kind.g));
	colour = mix(colour, srgb_in(forest_color), smoothstep(0.25, 0.6, kind.r));
	colour = mix(colour, srgb_in(rock_color), mountain);
	colour = mix(colour, srgb_in(water_color), water);
	b = vec3(0.5, 0.5, water);
	cover = vec3(1.0, 0.0, water);
}

void land_baked(vec2 xz, out vec3 colour, out vec3 bump, out float water, out vec3 cover) {
	float pixel = length(fwidth(xz));
	vec3 b;
	land_stand_in(xz, colour, b, cover);
	for (int slot = 2; slot >= 0; slot--) {
		float use = bake_use(slot, xz, slot == 2 ? 0.0 : pixel);
		colour = mix(colour, bake_read(slot, 0, xz).rgb, use);
		b = mix(b, bake_read(slot, 1, xz).rgb, use);
		cover = mix(cover, bake_read(slot, 2, xz).rgb, use);
	}
	vec2 n = b.rg * 2.0 - 1.0;
	bump = vec3(n.x, sqrt(max(1.0 - dot(n, n), 0.0)), n.y);
	water = b.b;
}

#ifdef GROUND_SURFACE
float bake_texel_at(vec2 xz, float pixel) {
	float t = bake_rect[2].z / bake_rect[2].w;
	t = mix(t, bake_rect[1].z / bake_rect[1].w, bake_use(1, xz, pixel));
	return mix(t, bake_rect[0].z / bake_rect[0].w, bake_use(0, xz, pixel));
}

bool land_near_at(vec2 xz, float pixel, out LandNear n) {
	int slot = -1;
	for (int k = 2; k >= 0; k--) {
		if (bake_far[k] == 0 && bake_use(k, xz, pixel) >= 0.5) {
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

vec3 land_near_detail(vec2 xz, float road, float eye_away, vec3 to_eye, float share, out vec3 slope) {
	vec2 dx = dFdx(xz);
	vec2 dy = dFdy(xz);
	float texel = bake_texel_at(xz, length(fwidth(xz)));
	LandNear cm;
	if (!land_near_at(xz, length(fwidth(xz)), cm) || cm.layers.x < 0) {
		slope = vec3(0.0);
		return vec3(1.0);
	}
	float mountain = country_on ? smoothstep(0.3, 0.56, texture(world_country, world_uv(xz)).r) : 0.0;
	share *= 1.0 - mountain;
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
#endif

void fragment() {
	vec2 uv = world_uv(world_xz);
	float cut_rim;
	if (land_left_out(uv, CAMERA_POSITION_WORLD, CAMERA_DIRECTION_WORLD, FRAGCOORD.xy, cut_rim)) {
		discard;
	}
#ifdef LAND_SAMPLED
	vec3 normal = normalize(slope_normal);
	vec2 class_wander = (vec2(texture(noise_map, world_xz / 47.0 + vec2(0.13, 0.71)).r, texture(noise_map, world_xz / 47.0 + vec2(0.67, 0.29)).r) - 0.5) * 14.0
		+ (vec2(texture(noise_map, world_xz / 11.0 + vec2(0.41, 0.05)).g, texture(noise_map, world_xz / 11.0 + vec2(0.93, 0.57)).g) - 0.5) * 5.0;
	vec3 color;
	vec3 lit_bump;
	float sea;
	vec3 baked_cover;
	land_baked(world_xz, color, lit_bump, sea, baked_cover);
	float baked_hold = baked_cover.r;
	vec4 near = texture(noise_map, world_xz / 29.0);
	vec4 far = texture(noise_map, world_xz / 260.0);
#ifdef MOUNTAIN_SURFACE
	float live_face;
	ms_facing(normal, live_face);
	vec3 drawn_facing = cross(dFdx(world_at), dFdy(world_at));
	float drawn_steep = 1.0 - abs(drawn_facing.y) / max(length(drawn_facing), 1e-7);
	live_face = max(live_face, smoothstep(0.35, 0.6, max(1.0 - normal.y, drawn_steep)));
	if (mountain_surface_on && (live_face > 0.001 || fwidth(live_face) > 0.0)) {
		float country = country_on ? texture(world_country, world_uv(world_xz)).r : 0.0;
		float mountain = smoothstep(0.3, 0.56, country + (near.g - 0.5) * 0.3 + (far.b - 0.5) * 0.24);
		MountainPoint fp = mountain_point(world_xz, ground, normal, mountain, 0.0, near, far, CAMERA_POSITION_WORLD);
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
	float room_share = 0.0;
	float room_wet = 0.0;
	float road_here = baked_cover.g;
	float road_pool = sea * smoothstep(0.4, 0.8, road_here);
	bool mountain_on = false;
#ifdef MOUNTAIN_SURFACE
	MountainPoint mp;
#endif
	float marsh_here = smoothstep(0.2, 0.6, texture(world_classes, world_uv(world_xz + class_wander)).g);
#ifdef GROUND_SURFACE
	LandNear marsh_near;
	if (land_near_at(world_xz, length(fwidth(world_xz)), marsh_near)) {
		marsh_here = marsh_near.marsh;
	}
#endif
#else
	vec3 normal = normalize(slope_normal);
	float steep = 1.0 - normal.y;
	vec2 class_wander = (vec2(texture(noise_map, world_xz / 47.0 + vec2(0.13, 0.71)).r, texture(noise_map, world_xz / 47.0 + vec2(0.67, 0.29)).r) - 0.5) * 14.0
		+ (vec2(texture(noise_map, world_xz / 11.0 + vec2(0.41, 0.05)).g, texture(noise_map, world_xz / 11.0 + vec2(0.93, 0.57)).g) - 0.5) * 5.0;
	vec4 kind = texture(world_classes, world_uv(world_xz + class_wander));
	vec4 near = texture(noise_map, world_xz / 29.0);
	vec4 far = texture(noise_map, world_xz / 260.0);
	float h = ground;
	vec3 color = srgb_in(grass_color);
	float crowns = texture(noise_map, world_xz / 11.0).g;
	vec3 wood = srgb_in(forest_color) * mix(0.74, 1.12, smoothstep(0.25, 0.7, crowns));
	vec2 ground_dx = dFdx(world_xz);
	vec2 ground_dy = dFdy(world_xz);
#ifdef LAND_BAKE
	CoverMix cover = cover_read(world_xz, distance(world_xz, focus));
#else
	CoverMix cover = cover_read(world_xz, length(CAMERA_POSITION_WORLD - world_at));
#endif
	float cover_near = cover.hold * (1.0 - smoothstep(0.15, 0.6, length(fwidth(world_xz))));
	float wood_blend = smoothstep(0.25, 0.6, kind.r) * (1.0 - cover_near) * (1.0 - cover.open);
	float wood_share = wood_blend;
	float marsh_share = smoothstep(0.2, 0.6, kind.g) * (1.0 - cover.hold);
	float ocean = texture(world_sea_mask, uv).r;
	float coast = smoothstep(0.08, 0.5, kind.b) * (1.0 - smoothstep(LAND_READ_SEA, LAND_READ_SEA_FULL, kind.b)) * smoothstep(0.0, 0.3, ocean)
		* (1.0 - smoothstep(3.0, 7.0, h));
	float sea_near = smoothstep(0.25, 0.6, textureLod(world_sea_mask, uv, 1.0).r);
	float shore_share = max(smoothstep(1.4, 0.3, h) * sea_near, coast);
	float face_share = rock_face(uv, world_xz);
	float abrupt_rock = abrupt_rock_at(steep);
	face_share = max(face_share, abrupt_rock);
	bool mountain_on = false;
#ifdef MOUNTAIN_SURFACE
	mountain_on = mountain_surface_on;
#endif
	float stone_grain = texture(noise_map, world_xz / 17.0 + vec2(0.0, h * 0.02)).b;
	float mountain = 0.0;
	if (country_on) {
		float country = texture(world_country, uv).r;
		mountain = smoothstep(0.3, 0.56, country + (near.g - 0.5) * 0.3 + (far.b - 0.5) * 0.24);
	}
	float ground_shown = 1.0;
#ifdef MOUNTAIN_SURFACE
	MountainPoint mp;
	if (mountain_on) {
		mp = mountain_point(world_xz, h, normal, mountain, face_share, near, far, CAMERA_POSITION_WORLD);
		ground_shown = 1.0 - smoothstep(0.9, 1.0, max(mp.rock, face_share));
	}
#endif
	GroundPoint gp = ground_point(world_xz, ground_dx, ground_dy, color, wood_share, cover,
		length(normal.xz) / max(normal.y, 0.001), marsh_share, shore_share, crowns, ground_shown, near, far);
	if (gp.on) {
		color = gp.grass;
		wood = gp.wood_floor;
		wood_blend = gs_height_mix(wood_blend, gp.grass_h, gp.floor_h);
	}
	color = mix(color, wood, wood_blend);
	float reach_level = water_level_at(world_xz, world_origin);
	bool levels_here = water_level_rect.w > 0.5 && owned_on && textureLod(world_owned, uv, 0.0).r > 0.5;
	bool under_water = reach_level > WATER_DRY + 1.0 && h < reach_level + 0.02;
	vec3 wet = marsh_wet(gp.marsh, near, far, crowns);
	vec3 marsh_ground = wet;
	color = mix(color, wet, smoothstep(0.25, 0.6, kind.g) * (1.0 - cover.hold));
	vec3 lowland = color;
	if (country_on && !mountain_on) {
		vec3 bare = stony_ground(world_xz, h, stone_grain, near.b);
		bare = mix(bare, color, smoothstep(0.58, 0.8, near.r * 0.6 + far.r * 0.4) * 0.4);
		color = mix(color, bare, mountain * (1.0 - 0.65 * smoothstep(0.25, 0.6, kind.r)) * (1.0 - smoothstep(0.25, 0.6, kind.g)));
	}
	float alpine = smoothstep(rock_line - 25.0, rock_line + 25.0, h + (far.g - 0.5) * 40.0);
	float rocky = 0.0;
	vec3 crag = vec3(0.0);
	float snowy = 0.0;
	if (!mountain_on) {
		color = mix(color, scree_ground(stone_grain), alpine * 0.7 * (1.0 - mountain));
		rocky = max(smoothstep(0.3, 0.55, steep), alpine * smoothstep(0.12, 0.32, steep));
		vec3 stone = soft_face(mountain_rock(world_xz, h, stone_grain), world_xz, h, 1.0);
		color = mix(color, stone, rocky);
		crag = face_rock(world_xz, h, stone_grain);
		color = mix(color, crag, face_share);
		snowy = smoothstep(snow_line - 12.0, snow_line + 12.0, h + (far.r - 0.5) * 50.0) * (1.0 - smoothstep(0.45, 0.7, steep));
		color = mix(color, srgb_in(snow_color), snowy);
	}
	vec3 lit_bump = normal;
	vec3 mountain_says = vec3(0.0);
	float mountain_snow = 0.0;
#ifdef MOUNTAIN_SURFACE
	if (mountain_on) {
		float wood_here = smoothstep(0.25, 0.6, kind.r);
		float marsh_here = smoothstep(0.25, 0.6, kind.g);
		float upland = mp.land * smoothstep(rock_line - 50.0, rock_line + 20.0, h + (far.g - 0.5) * 40.0);
		vec3 c = mix(lowland, lowland * vec3(1.04, 0.98, 0.86) * 0.96, upland * 0.7 * (1.0 - wood_here));
		c = mix(c, mp.scree_colour, mp.scree * (1.0 - 0.6 * wood_here) * (1.0 - marsh_here));
		float face = face_share;
		float rock_here = max(mp.rock, face);
		c = mix(c, mp.rock_colour * mix(1.0, 0.92, face), rock_here);
		color = c;
		crag = mp.rock_colour * 0.92;
		rocky = rock_here;
		lit_bump = mp.bumped;
		if (h > snow_line - MS_SNOW_REACH) {
			mountain_snow = mountain_snow_share(world_xz, h, normal, mp, near, far, lit_bump);
		}
		snowy = mountain_snow;
		mountain_says = vec3(rock_here, mp.land, 1.0);
	}
#endif
	vec3 land_ground = color;
	float room_share = 0.0;
	float room_wet = 0.0;
	float room_open = 0.0;
	bool home_drawn = false;
	bool home_path = false;
	vec3 drawn_facing = cross(dFdx(world_at), dFdy(world_at));
	float drawn_steep = 1.0 - abs(drawn_facing.y) / max(length(drawn_facing), 1e-7);
	float sheer = smoothstep(0.35, 0.6, max(steep, drawn_steep));
	if (rooms_drawn) {
		float cell_pixel = length(fwidth(world_xz)) / 16.0;
		vec2 bend = (vec2(texture(noise_map, world_xz / 131.0).r, texture(noise_map, world_xz / 131.0 + vec2(0.43, 0.29)).r) - 0.5) * 0.7
			+ (vec2(texture(noise_map, world_xz / 37.0).r, texture(noise_map, world_xz / 37.0 + vec2(0.17, 0.71)).r) - 0.5) * 0.3
			+ (vec2(texture(noise_map, world_xz / 7.3 + vec2(0.41, 0.19)).g, texture(noise_map, world_xz / 7.3 + vec2(0.07, 0.63)).g) - 0.5) * 0.3;
		bend *= 1.0 - smoothstep(0.12, 0.5, cell_pixel);
		vec2 cell = vec2(world_xz.x / 16.0 + world_origin.x, -world_xz.y / 16.0 + world_origin.y);
		vec2 r = vec2(cell.x - world_box.x + 0.5, world_box.y + 0.5 - cell.y) + vec2(bend.x, -bend.y);
		vec2 corner = floor(r + 0.5);
		vec2 off = r - corner;
		float soft = 0.08 + cell_pixel * 1.5;
		float corner_reach[4];
		float nearest = 1e4;
		for (int k = 0; k < 4; k++) {
			vec2 side = vec2(k % 2 == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0);
			corner_reach[k] = length(max(-side * off, vec2(0.0)));
			nearest = min(nearest, corner_reach[k]);
		}
		vec3 sum = vec3(0.0);
		float rooms = 0.0;
		float total = 0.0;
		float wet = 0.0;
		ivec2 home = ivec2(floor(vec2(cell.x - world_box.x + 0.5, world_box.y + 0.5 - cell.y)));
		vec4 home_ground = room_ground(home);
		home_drawn = home_ground.a >= 0.05 && !cell_built(home);
		home_path = home_ground.a > 0.002 && home_ground.a < 0.05;
		for (int k = 0; k < 4; k++) {
			float w = 1.0 / (1.0 + pow((corner_reach[k] - nearest) / soft, 4.0));
			if (w < 0.002) continue;
			vec2 side = vec2(k % 2 == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0);
			ivec2 t = ivec2(floor(corner + side * 0.5));
			vec4 g = room_ground(t);
			total += w;
			if (g.a < 0.05 || (!home_drawn && cell_built(t))) continue;
			int kind = room_kind(g.a);
			bool watery = kind >= 4 && kind <= 6;
			room_open += (kind == 0 || kind == 5) ? w : 0.0;
			if (levels_here && watery && !under_water) {
				sum += (kind == 5 ? marsh_ground : land_ground) * w;
				rooms += w;
				continue;
			}
			sum += room_colour(g, world_xz, near, far, crowns, gp, min(cover.hold + cover.open, 1.0)) * w;
			rooms += w;
			wet += watery ? w : 0.0;
		}
		if (rooms > 0.0) {
			room_share = rooms / total;
			room_wet = wet / rooms;
			room_open /= rooms;
			float cliff = cliff_at(uv, near.b, stone_grain);
			color = mix(color, crag, cliff);
			float hold = mix(1.0 - 0.45 * max(rocky, snowy), CLIFF_ROOM_SHARE, max(max(cliff, sheer), abrupt_rock));
			color = mix(color, sum / rooms, room_share * mix(hold, 1.0, room_wet * (1.0 - sheer)));
		}
	}
	bool paint_roads = true;
	float painted_way;
	vec3 way_bump;
	float road_pool;
	mountain_says.x = max(mountain_says.x, abrupt_rock);
	RoadLand road_land;
	road_land.litter = max(cover.litter, wood_blend);
	road_land.sand = max(cover.sandy, shore_share);
	road_land.mud = max(cover.muddy, marsh_share);
	road_land.near = gs_near_share(max(length(ground_dx), length(ground_dy)), length(CAMERA_POSITION_WORLD - world_at));
	color = land_paint(color, land_ground, world_xz, h, normal, near, far, crowns, mountain_says, gp, cover, road_land, paint_roads,
		painted_way, way_bump, road_pool);
#ifdef MOUNTAIN_SURFACE
	if (mountain_on) {
		color = mix(color, mountain_snow_colour(world_xz, normal, mp), mountain_snow * (1.0 - painted_way * 0.4));
	}
#endif
	float sea = smoothstep(LAND_READ_SEA, LAND_READ_SEA_FULL, kind.b) * (1.0 - room_share);
	float mask_hold = levels_here && !under_water ? 0.0 : 1.0;
	sea *= levels_here ? max(ocean, mask_hold) : 1.0;
	float river = smoothstep(LAND_READ_RIVER, LAND_READ_RIVER_FULL, kind.b) * (1.0 - sea) * (1.0 - smoothstep(0.22, 0.42, steep)) * (1.0 - room_share) * mask_hold;
	float sand_patches = mix(0.45, 0.9, smoothstep(0.35, 0.65, near.b * 0.7 + crowns * 0.3));
	float shore_sand = sand_patches * mix(shore_share, coast * room_open, room_share);
	color = mix(color, gp.sand, shore_sand * (1.0 - sea));
	float mottle = mix(0.92, 1.06, texture(noise_map, world_xz / 23.0 + vec2(0.0, TIME * 0.01)).r);
	vec2 sea_wave = sea_waves(world_xz, TIME, SEA_STRONG);
	vec3 waves = mix(srgb_in(deep_sea_color) * mottle * sea_wave.x, SEA_CAP, sea_wave.y);
	if (ocean < 0.999) {
		vec2 lake_wave = sea_waves(world_xz, TIME, SEA_CALM);
		waves = mix(mix(srgb_in(water_color) * mottle * lake_wave.x, SEA_CAP, lake_wave.y), waves, ocean);
	}
	color = mix(color, srgb_in(river_color), river);
	color = mix(color, waves, sea);
	float sea_kind = smoothstep(LAND_READ_SEA, LAND_READ_SEA_FULL, kind.b) * (1.0 - room_share);
	float surf_near = 1.0 - smoothstep(0.25, 0.6, length(fwidth(world_xz)));
	if (water_detail > 0.5 && sea_kind > 0.001 && sea_kind < 0.999 && surf_near > 0.0) {
		color = mix(color, SEA_CAP, sea_surf(world_xz, 1.0 - sea_kind, TIME, mix(SEA_CALM, SEA_STRONG, ocean)) * surf_near);
	}
	float road_here = smoothstep(0.3, 0.6, kind.a) * (1.0 - sea) * (1.0 - room_share);
	color = mix(color, srgb_in(road_color), road_here * 0.85);
	road_here = max(road_here, painted_way);
	if ((room_share > 0.0 && home_drawn && paint_roads) || home_path) {
		float road_share = home_path ? 1.0 : room_share;
		vec2 cell = vec2(world_xz.x / 16.0 + world_origin.x, -world_xz.y / 16.0 + world_origin.y);
		vec2 whole = floor(cell + 0.5);
		ivec2 texel = ivec2(int(whole.x - world_box.x), int(world_box.y - whole.y));
		vec4 widths = texelFetch(room_roads, texel, 0) * 255.0 / ROAD_STEP;
		if (widths != vec4(0.0)) {
			vec2 point = vec2(cell.x - whole.x, whole.y - cell.y) * 16.0;
			vec2 middle = vec2(whole.x, -whole.y) * 16.0;
			vec4 offsets = (texelFetch(room_offsets, texel, 0) * 255.0 - ROAD_OFFSET_ZERO) / ROAD_OFFSET_STEP;
			vec4 styles = vec4(road_line_style(widths.x), road_line_style(widths.y), road_line_style(widths.z), road_line_style(widths.w));
			vec4 edges = widths;
			ivec2 cells = textureSize(room_roads, 0);
			for (int k = 0; k < 4; k++) {
				if (road_pick(widths, k) <= 0.0) continue;
				ivec2 beside = texel + (k == 0 ? ivec2(-1, 0) : k == 1 ? ivec2(0, -1) : k == 2 ? ivec2(1, 0) : ivec2(0, 1));
				if (beside.x < 0 || beside.y < 0 || beside.x >= cells.x || beside.y >= cells.y) continue;
				float theirs = road_pick(texelFetch(room_roads, beside, 0), (k + 2) % 4) * 255.0 / ROAD_STEP;
				if (theirs > 0.0) {
					edges = road_set4(edges, k, (road_pick(widths, k) + theirs) * 0.5);
				}
			}
			float across;
			float width;
			float style;
			float ruts;
			float distance = road_line_field(point, middle + point, middle, vec2(8.0), widths, edges, styles, offsets,
				max(length(fwidth(world_xz)), 0.0005), across, width, style, ruts);
			float aa = max(fwidth(distance), 0.08);
			float road = 1.0 - smoothstep(-aa, aa, distance);
			float half_width = max(width * 0.5, 0.3);
			vec3 road_bump;
			vec2 road_away = road_across(abs(across), world_xz);
			vec4 laid = road_paint(color, world_xz, max(distance + half_width, 0.0), abs(across), half_width, ruts, road_away,
				cover, road_fallback(style > 2.5, style > 1.5 && style < 2.5), gp, road_land,
				max(length(fwidth(world_xz)), 0.0005), road_bump);
			float road_pixel = max(length(fwidth(world_xz)), 0.0005);
			int road_fall = road_fallback(style > 2.5, style > 1.5 && style < 2.5);
			vec3 dip_bump;
			vec2 pools = road_pools(world_xz, max(distance + half_width, 0.0), abs(across), half_width, ruts, cover, road_fall,
				road_land.mud, road_pixel, dip_bump);
			road_bump += dip_bump;
			laid.rgb = road_pools_lay(laid.rgb, pools, gp.light);
			vec3 kerb_bump;
			vec4 kerb = road_kerb(world_xz, max(distance + half_width, 0.0), half_width,
				road_across(distance, world_xz), cover, color, gp.light, road_pixel, kerb_bump);
			laid.rgb = mix(laid.rgb, kerb.rgb, kerb.a);
			road_bump = road_bump * (1.0 - kerb.a) + kerb_bump;
			color = mix(color, laid.rgb, laid.a * 0.95 * road_share);
			road_pool = max(road_pool, pools.x * laid.a * road_share);
			road_here = max(road_here, road * road_share);
			way_bump += road_bump * road_share;
			painted_way = max(painted_way, road * road_share);
		}
	}
#ifdef GROUND_SURFACE
	if (gp.on) {
		vec3 ground_bump = mix(gp.grass_bump, gp.floor_bump, wood_blend);
		ground_bump = mix(ground_bump, gp.marsh_bump, marsh_share);
		ground_bump = mix(ground_bump, gp.sand_bump, shore_share * 0.8);
		float bare = (1.0 - rocky) * (1.0 - snowy) * (1.0 - max(sea, river)) * (1.0 - room_share * room_wet) * (1.0 - mountain_says.y);
		lit_bump = normalize(lit_bump + mix(ground_bump * bare, way_bump, painted_way));
	}
#endif
	float marsh_here = marsh_share;
#ifdef LAND_BAKE
	float baked_water = max(max(sea, room_share * room_wet), road_pool);
	float hold_here = 1.0;
#ifdef MOUNTAIN_SURFACE
	if (mountain_on) {
		hold_here = cover_hold(normal, mp);
	}
#endif
	vec3 pass_2 = vec3(hold_here, road_here, max(max(sea, river), room_share * room_wet));
	vec3 near_ground = land_near_bytes(LAND_NEAR_NONE | (LAND_NEAR_NONE << 5));
	vec3 near_road = land_near_bytes(0);
#ifdef GROUND_SURFACE
	LandNear near_here = land_near_of(cover, smoothstep(0.25, 0.6, kind.r), road_here, marsh_share);
	near_ground = land_near_ground(near_here);
	near_road = land_near_road(near_here);
#endif
	ALBEDO = to_output(bake_pass == 0 ? color : (bake_pass == 1 ? vec3(lit_bump.x * 0.5 + 0.5, lit_bump.z * 0.5 + 0.5, baked_water)
		: (bake_pass == 2 ? pass_2 : (bake_pass == LAND_NEAR_GROUND_PASS ? near_ground : near_road))));
#endif
#endif
#ifndef LAND_BAKE
	float snow_hold = 1.0;
#ifdef MOUNTAIN_SURFACE
	if (mountain_on) {
		snow_hold = cover_hold(normal, mp);
	}
#endif
#ifdef LAND_SAMPLED
	snow_hold *= baked_hold;
#endif
	LandWeather weather;
	color = land_marks(color, uv, class_wander, max(max(sea, river), room_share * room_wet), snow_hold, road_here, weather);
#if defined(GROUND_SURFACE) && defined(LAND_SAMPLED)
	float near_away = length(CAMERA_POSITION_WORLD - world_at);
	float near_share = gs_detail_share(near_away) * (1.0 - max(max(sea, river), room_share * room_wet));
	if (near_share > 0.001 || fwidth(near_share) > 0.0) {
		vec3 near_slope;
		color *= land_near_detail(world_xz, road_here, near_away, normalize(CAMERA_POSITION_WORLD - world_at), near_share, near_slope);
		lit_bump = normalize(lit_bump + near_slope);
	}
#endif
	LandLook look = land_light(color, lit_bump, max(max(sea, room_share * room_wet), road_pool), road_pool, marsh_here, weather, cut_rim,
		CAMERA_POSITION_WORLD);
	ALBEDO = to_output(look.colour);
#ifdef LAND_LIT
	NORMAL = normalize((VIEW_MATRIX * vec4(look.normal, 0.0)).xyz);
	ROUGHNESS = look.rough;
	SPECULAR = look.spec;
#endif
#endif
}
