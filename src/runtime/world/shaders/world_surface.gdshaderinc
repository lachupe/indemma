
#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform sampler2D world_height : filter_linear, repeat_disable;
uniform vec4 world_box = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 world_origin = vec2(0.0);
uniform vec2 world_focus = vec2(0.0);
uniform float world_focus_height = 0.0;
uniform float world_ramp_near = 200.0;
uniform float world_ramp_far = 600.0;
uniform float world_on = 0.0;

vec2 world_uv(vec2 xz) {
	vec2 cell = vec2(xz.x / 16.0 + world_origin.x, -xz.y / 16.0 + world_origin.y);
	return vec2((cell.x - world_box.x + 0.5) / world_box.z, (world_box.y - cell.y + 0.5) / world_box.w);
}

float world_height_at(vec2 xz) {
	return textureLod(world_height, world_uv(xz), 0.0).r;
}

float world_ramp(vec2 xz) {
	if (world_ramp_far <= world_ramp_near) {
		return 1.0;
	}
	return smoothstep(world_ramp_near, world_ramp_far, distance(xz, world_focus));
}

float world_shade(vec2 xz) {
	vec2 uv = world_uv(xz);
	vec2 texel = 1.0 / world_box.zw;
	float east = texture(world_height, uv + vec2(texel.x, 0.0)).r - texture(world_height, uv - vec2(texel.x, 0.0)).r;
	float south = texture(world_height, uv + vec2(0.0, texel.y)).r - texture(world_height, uv - vec2(0.0, texel.y)).r;
	return clamp(1.0 + 0.035 * (east + south), 0.72, 1.2);
}

float world_lift(vec2 xz) {
	if (world_on < 0.5) {
		return 0.0;
	}
	return (world_height_at(xz) - world_focus_height) * world_ramp(xz);
}

uniform vec3 lit_ambient = vec3(0.0);
uniform vec3 lit_sun = vec3(0.0);
uniform vec3 lit_sun_way = vec3(0.0, 1.0, 0.0);
uniform float lit_split = 1.0;
uniform float lit_share = 0.0;

vec3 lit_as_rooms(vec3 colour, vec3 normal) {
	vec3 albedo = lit_linear(colour);
	vec3 sun = lit_sun * max(dot(normal, lit_sun_way), 0.0);
	if (lit_split > 0.5) {
		return lit_encoded(albedo * lit_ambient) + lit_encoded(albedo * sun);
	}
	return lit_encoded(albedo * (lit_ambient + sun));
}

const float LAND_ROUGH_DRY = 0.95;
const float LAND_SPEC_DRY = 0.18;
const float LAND_ROUGH_MARSH = 0.62;
const float LAND_ROUGH_SNOW = 0.55;
const float LAND_SHEEN_FROM = 0.9;
const float LAND_SHEEN_WHOLE = 0.75;
const float LAND_SHEEN_MOST = 0.06;
const float LAND_WET_SKY = 0.12;

vec3 land_sheen(vec3 normal, vec3 to_eye, float rough, float spec) {
	float from = 1.0 - smoothstep(LAND_SHEEN_WHOLE, LAND_SHEEN_FROM, rough);
	float lit = dot(normal, lit_sun_way);
	if (from <= 0.0 || lit <= 0.0) {
		return vec3(0.0);
	}
	float a = max(rough * rough, 0.002);
	float a2 = a * a;
	vec3 half_way = normalize(lit_sun_way + to_eye);
	float nh = max(dot(normal, half_way), 0.0);
	float nv = max(dot(normal, to_eye), 1e-3);
	float d = a2 / (3.14159265 * pow(nh * nh * (a2 - 1.0) + 1.0, 2.0));
	float k = a * 0.5;
	float v = 0.25 / ((lit * (1.0 - k) + k) * (nv * (1.0 - k) + k));
	float f0 = 0.16 * spec * spec;
	float f = f0 + (1.0 - f0) * pow(1.0 - max(dot(half_way, to_eye), 0.0), 5.0);
	return lit_sun * min(d * v * f * lit, LAND_SHEEN_MOST) * from;
}

vec3 lit_as_rooms_sheen(vec3 colour, vec3 normal, vec3 sheen) {
	vec3 albedo = lit_linear(colour);
	vec3 sun = lit_sun * max(dot(normal, lit_sun_way), 0.0);
	if (lit_split > 0.5) {
		return lit_encoded(albedo * lit_ambient) + lit_encoded(albedo * sun + sheen);
	}
	return lit_encoded(albedo * (lit_ambient + sun) + sheen);
}
