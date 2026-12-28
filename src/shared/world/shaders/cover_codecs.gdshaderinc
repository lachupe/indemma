const int COVER_TEXELS_PER_CELL = 3;
const int COVER_REGION_TEXEL = 2;
const int COVER_PATCH_MASK = 7;
const int COVER_LITTERED_SHIFT = 5;
const int COVER_LITTERED_LAST_BIT = 7;
const int COVER_KIND_MASK = 31;
const int COVER_ROW_SHIFT = 5;
const int COVER_ROW_STEPS = 64;
const int COVER_BASE_KIND_COUNT = 31;
const int COVER_ACCENT_KIND_COUNT = 25;
const int COVER_LAYER_COUNT = 28;
const int COVER_STATE_MASK = 7;
const int COVER_BLOOM_BIT = 8;
const int COVER_SHARP_EAST = 64;
const int COVER_CROP_FIRST = 7;
const int COVER_CROP_LAST = 11;
const int COVER_SHARP_SOUTH = 128;
const int COVER_VARIANT_SHIFT = 4;
const int COVER_VARIANT_MASK = 3;
const int COVER_VARIANT_CRACKED = 1;
const int COVER_VARIANT_STUBBLE = 2;
const int COVER_VARIANT_WILD = 3;
const int COVER_ACCENT_KIND_MASK = 31;
const int COVER_ACCENT_SIZE_SHIFT = 5;
const int COVER_ACCENT_SIZE_MASK = 3;
const int COVER_ACCENT_SEEDED = 128;
const int COVER_ACCENT_SLOTS = 4;
const int COVER_ROAD_SURFACE_SHIFT = 4;
const int COVER_ROAD_SURFACE_MASK = 15;
const int COVER_ROAD_SURFACE_COUNT = 16;
const int COVER_ROAD_CONDITION_SHIFT = 5;
const int COVER_ROAD_CONDITION_MASK = 3;
const int COVER_EDGE_SHIFT = 5;
const int COVER_EDGE_KIND_SHIFT = 6;
const int COVER_EDGE_KIND_MASK = 3;
const int COVER_FIELD_PICTURES = 5;
const int COVER_FIELD_NEAR_PICTURES = 6;
const int COVER_FIELD_ALL_PICTURES = 7;
const int COVER_FIELD_ENTRIES = 4;
const int COVER_FIELD_GRASS_PICTURE = 5;
const int COVER_FIELD_GRASS_STATE_SHIFT = 5;
const int COVER_FIELD_KEYS_AT = 0;
const int COVER_FIELD_WEIGHTS_AT = 4;
const int COVER_FIELD_STATES_AT = 8;
const int COVER_FIELD_ACCENTS_AT = 12;
const int COVER_FIELD_ACCENT_SHARES_AT = 16;
const int COVER_FIELD_GRASS_AT = 20;
const int COVER_FIELD_PULL_AT = 24;
const int COVER_FIELD_VARIANT_SHIFT = 5;
const int COVER_FIELD_STATE_B_SHIFT = 3;
const int COVER_FIELD_FEW_BIT = 32;
const int COVER_GRASS_KIND = 1;
const int COVER_MEADOW_KIND = 2;
const int COVER_PASTURE_KIND = 12;
const int COVER_LOAM_KIND = 23;
const int COVER_STATE_GROWING = 0;
const int COVER_EDGE_OPEN = 0;
const int COVER_EDGE_ROAD = 1;
const int COVER_EDGE_BRUSH = 2;
const int COVER_EDGE_WATER = 3;
const int COVER_ROAD_UNKNOWN = 0;
const int COVER_ROAD_DIRT = 1;
const int COVER_ROAD_GRASSY = 2;
const int COVER_ROAD_PAVED = 3;
const int COVER_ROAD_COBBLES = 4;
const int COVER_ROAD_BROKEN = 5;
const int COVER_ROAD_WHITE_STONE = 6;
const int COVER_ROAD_STONY = 7;
const int COVER_ROAD_GRAVEL = 8;
const int COVER_ROAD_RUTTED = 9;
const int COVER_ROAD_SAND = 10;
const int COVER_ROAD_MUD = 11;
const int COVER_ROAD_FLAGSTONES = 12;
const int COVER_ROAD_SETTS = 13;
const int COVER_ROAD_DWARVEN_TILES = 14;
const int COVER_ROAD_DARK_SETTS = 15;
const int COVER_ROAD_KEPT = 0;
const int COVER_ROAD_WORN = 1;
const int COVER_ROAD_OVERGROWN = 2;
const int COVER_ROAD_RUINED = 3;
const int COVER_LAYER_GRASS_WILD = 0;
const int COVER_LAYER_GRASS_SHORT = 1;
const int COVER_LAYER_GRASS_LUSH = 2;
const int COVER_LAYER_WORN_GROUND = 3;
const int COVER_LAYER_FOREST_FLOOR = 4;
const int COVER_LAYER_LEAF_DRIFT = 5;
const int COVER_LAYER_PACKED_EARTH = 6;
const int COVER_LAYER_GRAVEL = 7;
const int COVER_LAYER_MUD = 8;
const int COVER_LAYER_SAND = 9;
const int COVER_LAYER_HEATH_MOSS = 10;
const int COVER_LAYER_STONY = 11;
const int COVER_LAYER_ROCK = 12;
const int COVER_LAYER_SCREE = 13;
const int COVER_LAYER_TILLED_SOIL = 14;
const int COVER_LAYER_CRACKED_EARTH = 15;
const int COVER_LAYER_GRANITE = 16;
const int COVER_LAYER_LAYERED_ROCK = 17;
const int COVER_LAYER_DARK_ROCK = 18;
const int COVER_LAYER_FLAGSTONES = 19;
const int COVER_LAYER_COBBLES = 20;
const int COVER_LAYER_TILES = 21;
const int COVER_LAYER_MARBLE = 22;
const int COVER_LAYER_PLANKS = 23;
const int COVER_LAYER_ELVEN_PAVING = 24;
const int COVER_LAYER_CAVE_ROCK = 25;
const int COVER_LAYER_STRAW = 26;
const int COVER_LAYER_SNOW = 27;
const int COVER_ELVEN_PAVING_LAYER = 24;
const float COVER_SIZE_SHARE[4] = float[4](0.0, 0.08, 0.3, 0.85);
const float COVER_BLOOM_STRENGTH[2] = float[2](0.5, 1.0);
const float COVER_ROAD_BANDS[3] = float[3](0.8, 1.3, 2.5);
const float COVER_RADIAL_CORE = 0.3;
const float COVER_RADIAL_REACH = 0.7;
const float COVER_RADIAL_KINDS = 3.0;
const float COVER_FIELD_MARGIN = 0.06;
const float COVER_FIELD_EDGE_BAND = 0.05;
const float COVER_CHAR_DARK = 0.7;
const float COVER_ACCENT_GAIN = 1.5;
const float COVER_ACCENT_MOST = 0.6;
const float COVER_ACCENT_GRAIN = 0.12;
const float COVER_LIGHT_MIN = 0.11213;
const float COVER_LIGHT_MAX = 0.19223;
const float COVER_LAND_DETAIL_SCALE = 1.0;
const float COVER_FEW_RADIUS = 1.6;
const float COVER_FEW_AWAY_NEAR = 3.5;
const float COVER_FEW_AWAY_FAR = 6.0;
const float COVER_NOISE_SD = 0.105;
const float COVER_MASK_EDGE = 0.035;
const float COVER_ROAD_SINK = 0.12;
const float COVER_ROAD_LIGHT_LO = 0.9;
const float COVER_ROAD_LIGHT_HI = 1.12;
const float COVER_ROAD_STONE_LIGHT_LO = 0.74;
const float COVER_ROAD_STONE_LIGHT_HI = 0.88;
const float COVER_PATCH_NOISE_SCALE = 9.0;
const float COVER_PATCH_NOISE_AMP = 0.14;
const float COVER_EDGE_OUT = 0.12;
const float COVER_EDGE_GRAIN_SCALE = 7.0;
const float COVER_EDGE_GRAIN_AMP = 0.35;
const vec3 COVER_CRACKED_TINT = vec3(0.97, 0.96, 0.97);
const vec3 COVER_LUSH_TINT = vec3(0.76, 1.18, 0.8);
#ifdef LAND_TONE
const int COVER_ROW_WAYS = 4;
const int COVER_CROP_IDS[20] = int[20](28, 52, 56, 60, 29, 53, 57, 61, 30, 30, 30, 30, 31, 54, 58, 62, 32, 55, 59, 63);
#endif
#ifndef LAND_NO_TABLES
#ifdef COVER_TABLES_HELD
uniform float cover_held_tables[376];
float cover_table(int row, int at) {
	return cover_held_tables[(row == 9 ? 208 : 0) + at];
}
#elif CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform vec4 cover_all_tables[308];
float cover_table(int row, int at) {
	int i = (row == 1 ? 310 : (row == 2 ? 352 : (row == 3 ? 527 : (row == 4 ? 735 : (row == 5 ? 751 : (row == 6 ? 821 : (row == 7 ? 875 : (row == 8 ? 935 : (row == 9 ? 959 : (row == 10 ? 1127 : (row == 11 ? 1133 : (row == 12 ? 1148 : (row == 13 ? 1198 : 0))))))))))))) + at;
	return cover_all_tables[i >> 2][i & 3];
}
#else
global uniform sampler2D cover_tables;
float cover_table(int row, int at) {
	return texelFetch(cover_tables, ivec2(at, row), 0).r;
}
#endif
#endif
const int COVER_BASE_ROW = 0;
const int COVER_BASE_WIDTH = 10;
const int COVER_STATE_ROW = 1;
const int COVER_STATE_WIDTH = 6;
const int COVER_ACCENT_ROW = 2;
const int COVER_ACCENT_WIDTH = 7;
const int COVER_ROAD_ROW = 3;
const int COVER_ROAD_WIDTH = 13;
const int COVER_ROAD_CONDITION_ROW = 4;
const int COVER_ROAD_CONDITION_WIDTH = 4;
const int COVER_FLOOR_ROW = 5;
const int COVER_FLOOR_WIDTH = 5;
const int COVER_PEOPLE_ROW = 6;
const int COVER_PEOPLE_WIDTH = 6;
const int COVER_ROCK_ROW = 7;
const int COVER_ROCK_WIDTH = 5;
const int COVER_ROCK_TINT_ROW = 8;
const int COVER_ROCK_TINT_WIDTH = 3;
const int COVER_LAYER_ROW = 9;
const int COVER_LAYER_WIDTH = 6;
const int COVER_WARP_ROW = 10;
const int COVER_WARP_WIDTH = 3;
const int COVER_PATCH_ROW = 11;
const int COVER_PATCH_WIDTH = 3;
const int COVER_CROP_ROW_ROW = 12;
const int COVER_CROP_ROW_WIDTH = 10;
const int COVER_EDGE_ROW = 13;
const int COVER_EDGE_WIDTH = 8;

int cover_byte(float v) {
	return int(floor(v * 255.0 + 0.5));
}
int cover_kind(float v) {
	return cover_byte(v) & COVER_KIND_MASK;
}
vec2 cover_row_dir(vec4 tx) {
	int step = ((cover_byte(tx.r) >> COVER_ROW_SHIFT) << 3) | (cover_byte(tx.g) >> COVER_ROW_SHIFT);
	float angle = float(step) * 3.14159265 / float(COVER_ROW_STEPS);
	return vec2(cos(angle), sin(angle));
}
ivec3 cover_accent(int v) {
	return ivec3(v & COVER_ACCENT_KIND_MASK, (v >> COVER_ACCENT_SIZE_SHIFT) & COVER_ACCENT_SIZE_MASK, (v & COVER_ACCENT_SEEDED) != 0 ? 1 : 0);
}
ivec2 cover_road(vec4 region) {
	return ivec2((cover_byte(region.a) >> COVER_ROAD_SURFACE_SHIFT) & COVER_ROAD_SURFACE_MASK, (cover_byte(region.r) >> COVER_ROAD_CONDITION_SHIFT) & COVER_ROAD_CONDITION_MASK);
}
