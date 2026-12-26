#include "res://bake/land_painter/land_vertex.gdshaderinc"
#include "res://src/shared/world/shaders/water.gdshaderinc"

uniform sampler2D world_classes : filter_linear_mipmap, repeat_disable;
uniform sampler2D world_sea_mask : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform sampler2DArray room_fields : filter_nearest, repeat_disable;
const int ROOM_GROUNDS_LAYER = 0;
const int ROOM_ROADS_LAYER = 1;
const int ROOM_OFFSETS_LAYER = 2;
const int ROOM_COVER_BASE_LAYER = 3;
const int ROOM_COVER_REGION_LAYER = 4;
uniform vec3 deep_sea_color : source_color = vec3(0.184, 0.325, 0.447);
global uniform float water_detail;
global uniform float land_clock;
uniform vec3 river_color : source_color = vec3(0.13, 0.18, 0.17);
uniform vec3 road_color : source_color = vec3(0.482, 0.435, 0.341);

#include "res://bake/land_painter/cover_ground.gdshaderinc"
#include "res://bake/land_painter/ground_surface.gdshaderinc"
#include "res://bake/land_painter/road_surface.gdshaderinc"
#include "res://bake/land_painter/land_foam.gdshaderinc"
#include "res://bake/land_painter/road_wear.gdshaderinc"

uniform int bake_pass = 0;
#ifdef LAND_TONE
uniform float crowns_flat = 0.0;
uniform float hollow_flat = -1.0;
const int TONE_PASS_TONE = 0;
const int TONE_PASS_OWNER = 1;
const int TONE_PASS_WORD = 2;
const int TONE_PASS_FACTS = 3;
const int TONE_PASS_CRAG = 4;
const int TONE_PASS_TOLD_A = 5;
const int TONE_PASS_TOLD_B = 6;
const int TONE_PASS_ACCENT_KINDS = 7;
const int TONE_PASS_ACCENT_SHARES = 8;
const int TONE_PASS_STATE = 9;
const int TONE_WORD_NONE = 127;
const float TONE_WORD_STEPS = 127.0;
#endif
#ifdef GROUND_SURFACE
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
#ifdef LAND_TONE
int land_row_way(vec2 xz) {
	vec2 r = cover_cell_of(xz);
	ivec2 home = ivec2(floor(r));
	vec2 past = fract(r) - 0.5;
	ivec2 side = ivec2(past.x >= 0.0 ? 1 : -1, past.y >= 0.0 ? 1 : -1);
	ivec2 near_x = ivec2(side.x, 0);
	ivec2 near_y = ivec2(0, side.y);
	bool x_first = abs(past.x) >= abs(past.y);
	ivec2 cells[4] = ivec2[4](home, home + (x_first ? near_x : near_y), home + (x_first ? near_y : near_x), home + side);
	for (int i = 0; i < 4; i++) {
		vec4 tx = cover_cell_texel(cells[i], ROOM_COVER_BASE_LAYER);
		int kind = cover_kind(tx.r);
		if (kind >= COVER_CROP_FIRST && kind <= COVER_CROP_LAST) {
			vec2 along = cover_row_dir(tx);
			return int(floor(atan(along.y, along.x) * float(COVER_ROW_WAYS) / PI + 0.5)) % COVER_ROW_WAYS;
		}
	}
	return 0;
}
vec3 land_tone_word(CoverMix cm, float wood_class, vec2 xz) {
	float wood = wood_class * (1.0 - cm.hold) * (1.0 - cm.open);
	int ids[6] = int[6](cm.layers.x, cm.layers.y, GS_GRASS_SHORT, GS_LITTER, -1, -1);
	float ws[6] = float[6](cm.weights.x, cm.weights.y, (1.0 - cm.hold) * (1.0 - wood), wood, 0.0, 0.0);
	int crop = 0;
	for (int k = 1; k < 5; k++) {
		crop = crop_of(cm, k) > crop_of(cm, crop) ? k : crop;
	}
	if (crop_of(cm, crop) > 0.0) {
		int kind = COVER_CROP_FIRST + crop;
		int made_a = cover_base_row(kind, 0);
		int made_b = cover_base_row(kind, 1);
		int made_c = int(cover_table(COVER_CROP_ROW_ROW, crop * COVER_CROP_ROW_WIDTH + 2));
		int made_d = int(cover_table(COVER_CROP_ROW_ROW, crop * COVER_CROP_ROW_WIDTH + 6));
		bool of_first = ids[0] >= 0 && (ids[0] == made_a || ids[0] == made_b || ids[0] == made_c || ids[0] == made_d);
		bool of_second = ids[1] >= 0 && (ids[1] == made_a || ids[1] == made_b || ids[1] == made_c || ids[1] == made_d);
		float have = (of_first ? ws[0] : 0.0) + (of_second ? ws[1] : 0.0);
		float moved = min(crop_of(cm, crop), have);
		float keep = 1.0 - moved / max(have, 1e-6);
		ws[0] *= of_first ? keep : 1.0;
		ws[1] *= of_second ? keep : 1.0;
		ids[4] = COVER_CROP_IDS[crop * COVER_ROW_WAYS + land_row_way(xz)];
		ws[4] = moved;
	}
	int top0 = -1;
	int top1 = -1;
	for (int i = 0; i < 6; i++) {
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
	int first = top0 >= 0 ? ids[top0] : TONE_WORD_NONE;
	int second = top1 >= 0 ? ids[top1] : TONE_WORD_NONE;
	float ratio = top1 < 0 ? 1.0 : ws[top0] / (ws[top0] + ws[top1]);
	return vec3(float(128 + first), float(128 + second), 128.0 + round(TONE_WORD_STEPS * ratio)) / 255.0;
}
#endif
#endif

#include "res://src/shared/world/shaders/land_finish.gdshaderinc"

const float ROOM_KIND_STEP = 28.0;
const float ROOM_MARSH_STEPS = 10.0;
const float RIVER_PULL = 2.0;
const float RIVER_PULL_FAR = 3.0;
const float ROAD_STEP = 16.0;
const float ROAD_OFFSET_STEP = 16.0;
const float ROAD_OFFSET_ZERO = 128.0;
vec4 room_ground(ivec2 t) {
	ivec2 size = textureSize(room_fields, 0).xy;
	if (t.x < 0 || t.y < 0 || t.x >= size.x || t.y >= size.y) {
		return vec4(0.0);
	}
	return texelFetch(room_fields, ivec3(t, ROOM_GROUNDS_LAYER), 0);
}
bool cell_built(ivec2 t) {
	int per = textureSize(room_mask, 0).x / int(world_box.z);
	return built_in_detail(t * per + ivec2(per / 2));
}
int room_kind(float a) {
	return int(floor(a * 255.0 / ROOM_KIND_STEP + 0.5)) - 1;
}
float room_marsh(float a) {
	return clamp((a * 255.0 - ROOM_KIND_STEP * float(room_kind(a) + 1)) / ROOM_MARSH_STEPS, 0.0, 1.0);
}
float room_open_water(int kind, float marsh, float texel) {
	return kind == 5 ? 1.0 - marsh : mix(RIVER_PULL, RIVER_PULL_FAR, smoothstep(8.0, 32.0, texel));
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
#ifdef LAND_TONE
	float hollow = hollow_flat >= 0.0 ? hollow_flat : smoothstep(0.38, 0.78, near.g * 0.65 + far.b * 0.35);
#else
	float hollow = smoothstep(0.38, 0.78, near.g * 0.65 + far.b * 0.35);
#endif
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
		c *= mix(0.93, 1.05, texture(noise_map, xz / 23.0 + vec2(0.0, land_clock * 0.01)).r);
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
const float CLASS_TEXEL = 8.0;
const float FAR_ROAD_TEXEL = 1.0;
const float FAR_ROAD_REACH = 4.0;
const float FAR_ROAD_WIDEST = 16.0;
float near_road(float here) {
	return smoothstep(0.3, 0.6, here);
}
float far_road(float here, float crest, float texel) {
	float cover = min(1.0, FAR_ROAD_WIDEST / texel);
	float low = 0.2 + 0.2 * cover;
	float line = smoothstep(low, 0.9, here / max(crest, 0.001));
	float strong = smoothstep(0.05, 0.15, here * max(1.0, texel / CLASS_TEXEL));
	return cover * line * strong;
}
float far_road_crest(vec2 at, vec2 dx, vec2 dy, float here, float texel) {
	float ring = max(FAR_ROAD_REACH, texel);
	float crest = here;
	for (int k = 0; k < 8; k++) {
		float turn = float(k) * PI * 0.25;
		vec2 beside = at + vec2(cos(turn), sin(turn)) * ring;
		crest = max(crest, textureGrad(world_classes, world_uv(beside), dx, dy).a);
	}
	return crest;
}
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

#include "res://bake/land_painter/land_paint.gdshaderinc"
#include "res://bake/land_painter/mountain_surface.gdshaderinc"

void fragment() {
	vec2 uv = world_uv(world_xz);
	float cut_rim;
	if (land_left_out(uv, CAMERA_POSITION_WORLD, CAMERA_DIRECTION_WORLD, FRAGCOORD.xy, cut_rim)) {
		discard;
	}
#ifdef LAND_TONE
	bool coloured = bake_pass == TONE_PASS_TONE || bake_pass == TONE_PASS_OWNER;
	bool painted = coloured || bake_pass == TONE_PASS_FACTS;
	bool grounded = painted || bake_pass == TONE_PASS_TOLD_A;
	bool rocks = grounded || bake_pass == TONE_PASS_CRAG;
#else
	const bool coloured = true;
	const bool painted = true;
	const bool grounded = true;
	const bool rocks = true;
#endif
	vec3 normal = normalize(slope_normal);
	float steep = 1.0 - normal.y;
	vec2 class_wander = (vec2(texture(noise_map, world_xz / 47.0 + vec2(0.13, 0.71)).r, texture(noise_map, world_xz / 47.0 + vec2(0.67, 0.29)).r) - 0.5) * 14.0
		+ (vec2(texture(noise_map, world_xz / 11.0 + vec2(0.41, 0.05)).g, texture(noise_map, world_xz / 11.0 + vec2(0.93, 0.57)).g) - 0.5) * 5.0;
	vec4 kind = texture(world_classes, world_uv(world_xz + class_wander));
	vec4 near = texture(noise_map, world_xz / 29.0);
	vec4 far = texture(noise_map, world_xz / 260.0);
	float h = ground;
	vec3 color = srgb_in(grass_color);
#ifdef LAND_TONE
	float crowns = crowns_flat > 0.0 ? crowns_flat : texture(noise_map, world_xz / 11.0).g;
#else
	float crowns = texture(noise_map, world_xz / 11.0).g;
#endif
	vec3 wood = srgb_in(forest_color) * mix(0.74, 1.12, smoothstep(0.25, 0.7, crowns));
	vec2 ground_dx = PIXEL_DX(world_xz);
	vec2 ground_dy = PIXEL_DY(world_xz);
	CoverMix cover = cover_read(world_xz);
	float cover_near = cover.hold * (1.0 - smoothstep(0.15, 0.6, PIXEL_WIDTH(world_xz)));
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
	mountain_on = mountain_surface_on && rocks;
#endif
	float stone_grain = texture(noise_map, world_xz / 17.0 + vec2(0.0, h * 0.02)).b;
	float mountain = 0.0;
	if (country_on) {
		float country = land_country(uv);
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
	GroundPoint gp = gs_plain(color, ground_dx, ground_dy);
	if (grounded) {
		gp = ground_point(world_xz, ground_dx, ground_dy, color, wood_share, cover,
			length(normal.xz) / max(normal.y, 0.001), marsh_share, shore_share, crowns, ground_shown, near, far);
	}
	if (gp.on) {
		color = gp.grass;
		wood = gp.wood_floor;
		wood_blend = gs_height_mix(wood_blend, gp.grass_h, gp.floor_h);
	}
	color = mix(color, wood, wood_blend);
	float reach_level = water_level_at(world_xz, world_origin);
	bool levels_here = water_level_rect.w > 0.5 && owned_on && land_owned(uv) > 0.5;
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
	if (!mountain_on && rocks) {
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
	float room_blue = 0.0;
	float room_open = 0.0;
	bool home_drawn = false;
	bool home_path = false;
#ifdef LAND_TONE
	int owner_byte = 0;
#endif
	vec3 drawn_facing = cross(dFdx(world_at), dFdy(world_at));
	float drawn_steep = 1.0 - abs(drawn_facing.y) / max(length(drawn_facing), 1e-7);
	float sheer = smoothstep(0.35, 0.6, max(steep, drawn_steep));
	if (rooms_drawn && grounded) {
		float cell_pixel = PIXEL_WIDTH(world_xz) / 16.0;
		float room_texel = max(length(ground_dx), length(ground_dy));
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
		float blue = 0.0;
		ivec2 home = ivec2(floor(vec2(cell.x - world_box.x + 0.5, world_box.y + 0.5 - cell.y)));
		vec4 home_ground = room_ground(home);
		home_drawn = home_ground.a >= 0.05 && !cell_built(home);
		home_path = home_ground.a > 0.002 && home_ground.a < 0.05;
#ifdef LAND_TONE
		float owner_weight = 0.0;
		ivec2 owner_cell = home;
#endif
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
#ifdef LAND_TONE
			if (w > owner_weight) {
				owner_weight = w;
				owner_cell = t;
			}
#endif
			blue += watery ? w * room_open_water(kind, room_marsh(g.a), room_texel) : 0.0;
		}
#ifdef LAND_TONE
		if (rooms > 0.0) {
			owner_byte = 1 + (owner_cell.x - home.x + 1) + 3 * (owner_cell.y - home.y + 1);
		}
#endif
		if (rooms > 0.0) {
			room_share = rooms / total;
			room_wet = wet / rooms;
			room_blue = min(blue / rooms, room_wet);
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
#ifdef LAND_TONE
	float surf = 0.0;
#endif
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
	if (coloured) {
		float mottle = mix(0.92, 1.06, texture(noise_map, world_xz / 23.0 + vec2(0.0, land_clock * 0.01)).r);
		vec2 sea_wave = sea_waves(world_xz, land_clock, SEA_STRONG);
		vec3 waves = mix(srgb_in(deep_sea_color) * mottle * sea_wave.x, SEA_CAP, sea_wave.y);
		if (ocean < 0.999) {
			vec2 lake_wave = sea_waves(world_xz, land_clock, SEA_CALM);
			waves = mix(mix(srgb_in(water_color) * mottle * lake_wave.x, SEA_CAP, lake_wave.y), waves, ocean);
		}
		color = mix(color, srgb_in(river_color), river);
		color = mix(color, waves, sea);
	}
	float sea_kind = smoothstep(LAND_READ_SEA, LAND_READ_SEA_FULL, kind.b) * (1.0 - room_share);
	float surf_near = 1.0 - smoothstep(0.25, 0.6, PIXEL_WIDTH(world_xz));
	if (water_detail > 0.5 && sea_kind > 0.001 && sea_kind < 0.999 && surf_near > 0.0) {
#ifdef LAND_TONE
		vec2 foam = foam_split(sea_surf(world_xz, 1.0 - sea_kind, land_clock, mix(SEA_CALM, SEA_STRONG, ocean)) * surf_near, ocean);
		surf = foam.x;
		color = mix(color, SEA_CAP, foam.y);
#else
		color = mix(color, SEA_CAP, sea_surf(world_xz, 1.0 - sea_kind, land_clock, mix(SEA_CALM, SEA_STRONG, ocean)) * surf_near);
#endif
	}
	float road_texel = max(length(ground_dx), length(ground_dy));
	float road_class = near_road(kind.a);
	if (road_texel > FAR_ROAD_TEXEL) {
		vec2 class_dx = ground_dx / (16.0 * world_box.zw);
		vec2 class_dy = ground_dy / (16.0 * world_box.zw);
		float road_mapped = textureGrad(world_classes, world_uv(world_xz + class_wander), class_dx, class_dy).a;
		road_class = far_road(road_mapped, far_road_crest(world_xz + class_wander, class_dx, class_dy, road_mapped, road_texel), road_texel);
	}
	float road_here = road_class * (1.0 - sea) * (1.0 - room_share);
	color = mix(color, srgb_in(road_color), road_here * 0.85);
	road_here = max(road_here, painted_way);
#ifndef LAND_TONE
	if ((room_share > 0.0 && home_drawn && paint_roads) || home_path) {
		float road_share = home_path ? 1.0 : room_share;
		vec2 cell = vec2(world_xz.x / 16.0 + world_origin.x, -world_xz.y / 16.0 + world_origin.y);
		vec2 whole = floor(cell + 0.5);
		ivec2 texel = ivec2(int(whole.x - world_box.x), int(world_box.y - whole.y));
		vec4 widths = texelFetch(room_fields, ivec3(texel, ROOM_ROADS_LAYER), 0) * 255.0 / ROAD_STEP;
		if (widths != vec4(0.0)) {
			vec2 point = vec2(cell.x - whole.x, whole.y - cell.y) * 16.0;
			vec2 middle = vec2(whole.x, -whole.y) * 16.0;
			vec4 offsets = (texelFetch(room_fields, ivec3(texel, ROOM_OFFSETS_LAYER), 0) * 255.0 - ROAD_OFFSET_ZERO) / ROAD_OFFSET_STEP;
			vec4 styles = vec4(road_line_style(widths.x), road_line_style(widths.y), road_line_style(widths.z), road_line_style(widths.w));
			vec4 edges = widths;
			ivec2 cells = textureSize(room_fields, 0).xy;
			for (int k = 0; k < 4; k++) {
				if (road_pick(widths, k) <= 0.0) continue;
				ivec2 beside = texel + (k == 0 ? ivec2(-1, 0) : k == 1 ? ivec2(0, -1) : k == 2 ? ivec2(1, 0) : ivec2(0, 1));
				if (beside.x < 0 || beside.y < 0 || beside.x >= cells.x || beside.y >= cells.y) continue;
				float theirs = road_pick(texelFetch(room_fields, ivec3(beside, ROOM_ROADS_LAYER), 0), (k + 2) % 4) * 255.0 / ROAD_STEP;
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
#endif
#ifdef GROUND_SURFACE
	if (gp.on) {
		vec3 ground_bump = mix(gp.grass_bump, gp.floor_bump, wood_blend);
		ground_bump = mix(ground_bump, gp.marsh_bump, marsh_share);
		ground_bump = mix(ground_bump, gp.sand_bump, shore_share * 0.8);
		float bare = (1.0 - rocky) * (1.0 - snowy) * (1.0 - max(sea, river)) * (1.0 - room_share * room_wet) * (1.0 - mountain_says.y);
		lit_bump = normalize(lit_bump + mix(ground_bump * bare, way_bump, painted_way));
	}
#endif
	float baked_water = max(max(sea, room_share * room_wet), road_pool);
	float hold_here = 1.0;
#ifdef MOUNTAIN_SURFACE
	if (mountain_on) {
		hold_here = cover_hold(normal, mp);
	}
#endif
	float open_water = max(max(max(sea, river), room_share * room_blue), road_pool);
	vec3 pass_2 = vec3(hold_here, road_here, max(max(sea, river), room_share * room_wet));
	vec3 near_ground = land_near_bytes(LAND_NEAR_NONE | (LAND_NEAR_NONE << 5));
	vec3 near_road = land_near_bytes(0);
#ifdef LAND_TONE
	vec3 word = vec3(1.0);
#ifdef GROUND_SURFACE
	word = land_tone_word(cover, smoothstep(0.25, 0.6, kind.r), world_xz);
#endif
	float ice = face_more.x / max(dot(face_kind, vec4(1.0)) + face_more.x, 1.0);
	vec3 crag_shown = crag;
#ifdef MOUNTAIN_SURFACE
	if (mountain_on) {
		crag_shown = mix(crag, mountain_snow_colour(world_xz, normal, mp), mountain_snow);
	}
#endif
	vec3 shown = color;
	float alpha = 1.0;
	if (bake_pass == TONE_PASS_OWNER) {
		alpha = float(owner_byte) / 255.0;
	} else if (bake_pass == TONE_PASS_WORD) {
		shown = word;
	} else if (bake_pass == TONE_PASS_FACTS) {
		shown = vec3(baked_water, pass_2.b, max(snowy, 0.65 * ice));
		alpha = mountain_says.x;
	} else if (bake_pass == TONE_PASS_CRAG) {
		shown = crag_shown;
		alpha = sheer;
	} else if (bake_pass == TONE_PASS_TOLD_A) {
		shown = vec3(gp.light, road_land.litter, road_land.sand);
		alpha = surf;
	} else if (bake_pass == TONE_PASS_TOLD_B) {
		shown = vec3(mountain, paint_owned(paint_cell(world_xz), world_xz), road_land.mud);
		alpha = cover.stony;
	} else if (bake_pass == TONE_PASS_ACCENT_KINDS) {
		shown = vec3(cover.accents.xyz) / 32.0;
		alpha = float(cover.accents.w) / 32.0;
	} else if (bake_pass == TONE_PASS_ACCENT_SHARES) {
		shown = cover.shares.xyz;
		alpha = cover.shares.w;
	} else if (bake_pass == TONE_PASS_STATE) {
		shown = vec3(1.0 - cover.fade, cover.bloom, 0.0);
	}
	ALBEDO = to_output(shown);
	ALPHA = alpha;
#else
#ifdef GROUND_SURFACE
	LandNear near_here = land_near_of(cover, smoothstep(0.25, 0.6, kind.r), road_here, marsh_share);
	near_ground = land_near_ground(near_here);
	near_road = land_near_road(near_here);
#endif
	ALBEDO = to_output(bake_pass == 0 ? color : (bake_pass == 1 ? vec3(lit_bump.x * 0.5 + 0.5, lit_bump.z * 0.5 + 0.5, baked_water)
		: (bake_pass == 2 ? pass_2 : (bake_pass == LAND_NEAR_GROUND_PASS ? near_ground : near_road))));
	ALPHA = bake_pass == 0 ? smoothstep(0.2, 0.6, kind.g) : (bake_pass == 1 ? (country_on ? land_country(uv) : 0.0) : (bake_pass == 2 ? open_water : 1.0));
#endif
}
