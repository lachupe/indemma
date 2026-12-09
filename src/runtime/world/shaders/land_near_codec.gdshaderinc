#ifndef LAND_NEAR_CODEC_INCLUDED
#define LAND_NEAR_CODEC_INCLUDED

const int LAND_NEAR_GROUND_PASS = 3;
const int LAND_NEAR_ROAD_PASS = 4;
const int LAND_NEAR_NONE = 31;
const int LAND_NEAR_BITS = 7;
const int LAND_NEAR_FLOOR = 128;
const float LAND_NEAR_RATIO_STEPS = 31.0;
const float LAND_NEAR_SHARE_STEPS = 31.0;

struct LandNear {
	ivec2 layers;
	vec2 weights;
	bvec2 way;
	int road_surface;
	int road_condition;
	int road_surface_b;
	int road_condition_b;
	float road_b;
	float marsh;
};

vec3 land_near_bytes(int packed) {
	vec3 bytes;
	for (int i = 0; i < 3; i++) {
		bytes[i] = float(LAND_NEAR_FLOOR + ((packed >> (LAND_NEAR_BITS * i)) & 127)) / 255.0;
	}
	return bytes;
}

int land_near_word(vec4 texel) {
	int packed = 0;
	for (int i = 0; i < 3; i++) {
		packed |= clamp(int(round(texel[i] * 255.0)) - LAND_NEAR_FLOOR, 0, 127) << (LAND_NEAR_BITS * i);
	}
	return packed;
}

int land_near_level(float share) {
	return int(round(clamp(share, 0.0, 1.0) * LAND_NEAR_SHARE_STEPS));
}

vec3 land_near_ground(LandNear n) {
	int top0 = n.layers.x < 0 ? LAND_NEAR_NONE : n.layers.x;
	int top1 = n.layers.y < 0 ? LAND_NEAR_NONE : n.layers.y;
	float total = n.weights.x + n.weights.y;
	float ratio = top1 == LAND_NEAR_NONE || total <= 0.0 ? 1.0 : n.weights.x / total;
	int steps = int(round((ratio - 0.5) * 2.0 * LAND_NEAR_RATIO_STEPS));
	int way = n.way.x ? 1 : (n.way.y ? 2 : 0);
	return land_near_bytes(top0 | (top1 << 5) | (clamp(steps, 0, 31) << 10) | (way << 15) | (n.road_condition << 17));
}

vec3 land_near_road(LandNear n) {
	return land_near_bytes(n.road_surface | (n.road_surface_b << 4) | (n.road_condition_b << 8)
		| (land_near_level(n.road_b) << 10) | (land_near_level(n.marsh) << 15));
}

LandNear land_near_read(vec4 ground_texel, vec4 road_texel) {
	int g = land_near_word(ground_texel);
	int r = land_near_word(road_texel);
	LandNear n;
	int top0 = g & 31;
	int top1 = (g >> 5) & 31;
	float ratio = 0.5 + float((g >> 10) & 31) / (2.0 * LAND_NEAR_RATIO_STEPS);
	int way = (g >> 15) & 3;
	n.layers = ivec2(top0 == LAND_NEAR_NONE ? -1 : top0, top1 == LAND_NEAR_NONE ? -1 : top1);
	n.weights = top1 == LAND_NEAR_NONE ? vec2(1.0, 0.0) : vec2(ratio, 1.0 - ratio);
	n.way = bvec2(way == 1, way == 2);
	n.road_condition = (g >> 17) & 3;
	n.road_surface = r & 15;
	n.road_surface_b = (r >> 4) & 15;
	n.road_condition_b = (r >> 8) & 3;
	n.road_b = float((r >> 10) & 31) / LAND_NEAR_SHARE_STEPS;
	n.marsh = float((r >> 15) & 31) / LAND_NEAR_SHARE_STEPS;
	return n;
}

#endif
