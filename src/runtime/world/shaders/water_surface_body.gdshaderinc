render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://src/shared/world/shaders/water.gdshaderinc"
#include "res://src/runtime/world/shaders/water_waves.gdshaderinc"
#include "res://src/runtime/world/shaders/sea_noise.gdshaderinc"
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/shared/world/shaders/cover_icing.gdshaderinc"
#include "res://src/runtime/world/shaders/floor_where.gdshaderinc"
#ifdef WATER_SSR
#include "res://src/runtime/world/shaders/water_ssr.gdshaderinc"
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
#endif

uniform vec2 map_origin = vec2(0.0);
uniform vec2 room_scale = vec2(1.0);
uniform vec4 flow_north = vec4(0.0);
uniform vec4 flow_south = vec4(0.0);
global uniform vec3 water_sky;
global uniform float water_light;
uniform float open_sea = 0.0;
uniform float body = 0.0;
uniform vec3 sea_color : source_color = vec3(0.239, 0.353, 0.420);
global uniform vec3 focus_point;
uniform bool room_look = false;
uniform vec3 tint = vec3(0.19, 0.27, 0.28);
uniform vec2 wave_gain = vec2(0.16, 0.07);
uniform float shallow_share = 0.55;
uniform float depth_reach = 3.4;
uniform float rapids = 0.0;
uniform float peat = 0.0;
uniform float foam_gain = 0.0;
uniform float caustics = 0.0;
uniform float stillness = 0.0;
uniform vec4 cover = vec4(0.0);

const vec3 PEAT = vec3(0.22, 0.24, 0.213);
const vec3 FOAM = vec3(0.53, 0.57, 0.57);
const vec3 CAUSTIC = vec3(0.80, 0.80, 0.68);
const float SEAM_LOW = 0.60;
const float SEAM_HIGH = 0.76;

const vec3 STILL_FLAT = vec3(1.45, 1.27, 1.09);
const vec3 STILL_ABOVE = vec3(0.23, 0.45, 0.82);
const float STILL_LEAST = 0.35;

varying vec2 local_point;
varying vec3 world_point;

vec3 still_sky(float height) {
	vec3 sky = water_sky * mix(STILL_FLAT, STILL_ABOVE, sqrt(height));
	return COLOUR_SPACE_LINEAR ? sky : lit_encoded(sky);
}

void vertex() {
	local_point = VERTEX.xz;
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = map_origin + local_point * room_scale;
	float waves_level = wave_tile_level(p);
	float margin = 8.0;
	if (room_look) {
		margin = has_where ? where_at(local_point).a * 10.0 - 2.0 : 8.0;
	}
	float open = room_look ? smoothstep(-0.25, 0.15, margin) : 1.0;
	float icing = cover_icing(cover.z);
	vec2 flow_direction = water_flow_at(local_point, flow_north, flow_south);
	bool flowing_body = body > 0.5 && foam_gain > 0.0;
	float whitewater = flowing_body ? UV.y : rapids;
	float broken_water = flowing_body ? whitewater : 0.0;
	if (flowing_body) {
		flow_direction *= 1.0 + UV.x;
	}
	float pace = length(flow_direction);
	vec2 along = pace > 0.001 ? flow_direction / pace : vec2(0.0, 1.0);
	vec2 streak_at = vec2(dot(p, vec2(-along.y, along.x)) * 1.9, dot(p, along) * 0.38);
	float streak_level = wave_tile_level(streak_at);
	vec2 sea_grain = vec2(0.0);
	if (open_sea > 0.5) {
		sea_grain.x = sea_noise_at(world_point.xz / 23.0 + vec2(0.0, TIME * 0.01)).r;
		sea_grain.y = sea_noise_at(world_point.xz / 3.1).a;
	}
	if (open <= 0.0) {
		discard;
	}
	vec3 swell = vec3(0.5, 0.0, 0.0);
	vec3 chop = vec3(0.5, 0.0, 0.0);
	if (open_sea != 1.0 || !FRONT_FACING) {
		swell = carried_waves(p, flow_direction, 0.5, 2.8, TIME, waves_level);
	}
	vec2 slope = vec2(0.0);
	if (open_sea != 1.0) {
		chop = carried_waves(p + vec2(5.3, 1.9), flow_direction * 1.2, 1.6, 1.6, TIME + 0.4, waves_level);
		slope = (swell.yz * wave_gain.x + chop.yz * wave_gain.y) * (1.0 - open_sea) * (1.0 - icing);
		slope *= 1.0 + broken_water * 1.65;
	}
	vec3 lifted = normalize(vec3(-slope.x, 1.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(lifted, 0.0))).xyz);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, 5.0);
	vec3 base = mix(tint, PEAT, peat);
	float room_alpha = 0.0;
	if (room_look) {
		float depth = smoothstep(0.0, depth_reach, margin) * (1.0 - peat);
		float shallow_a = mix(shallow_share, 0.85, peat);
		room_alpha = 1.0 - (1.0 - shallow_a) * (1.0 - depth);
		base = (base * shallow_a * (1.0 - depth) + base * vec3(0.50, 0.58, 0.61) * depth) / room_alpha;
	}
	vec3 water = base * (0.94 + (swell.x - 0.5) * 0.2 * (1.0 - stillness));
	float foam = 0.0;
	if (room_look || flowing_body) {
		float still = 1.0 - smoothstep(0.12, 0.6, pace);
		float swift = smoothstep(1.05, 1.8, pace);
		float seam = foam_gain * mix(mix(0.15, 0.0, still) + 0.2 * swift, 1.0, peat);
		if (seam > 0.0 || whitewater > 0.0) {
			float lines = carried_waves(streak_at, vec2(0.0, pace * 0.38), 1.0, 2.4, TIME, streak_level).x;
			foam = smoothstep(SEAM_LOW - 0.065 * swift, SEAM_HIGH - 0.04 * swift, lines) * seam;
			foam = max(foam, smoothstep(0.62, 0.78, lines + (chop.x - 0.5) * 0.39) * 0.4 * swift * (1.0 - whitewater));
			if (whitewater > 0.001) {
				vec3 churn = carried_waves(p * 0.8 + vec2(11.0, 3.0), flow_direction * 1.1, 0.9, 1.1, TIME, waves_level + log2(0.8));
				float torn = smoothstep(0.50, 0.66, lines + (churn.x - 0.5) * 0.45);
				if (flowing_body) {
					vec2 front = vec2(streak_at.x * 0.12, streak_at.y * 3.0);
					float ridge = carried_waves(front, vec2(0.0, pace * 1.14), 0.84, 2.8, TIME, waves_level - 0.98).x;
					float breaker = smoothstep(0.52, 0.69, ridge + (churn.x - 0.5) * 0.42);
					foam = max(foam, max(breaker, torn) * whitewater);
				} else {
					float crest = smoothstep(0.6, 0.95, sin(dot(p, along) * 1.7 + churn.x * 6.0) * 0.5 + 0.5);
					foam = max(foam, torn * 0.8 * whitewater);
					foam = max(foam, crest * smoothstep(0.43, 0.64, churn.x) * 0.55 * whitewater);
				}
			}
		}
		float lap_offset = (margin - 0.35) * 3.0;
		float lap = exp(-(lap_offset * lap_offset)) * (0.3 + whitewater * 0.4) * (1.0 - peat);
		foam = clamp(max(foam, lap), 0.0, 1.0) * (1.0 - icing);
		water = mix(water, (FOAM + vec3(0.26 * broken_water)) * water_light, foam * (0.85 + broken_water * 0.15));
	}
	if (open_sea > 0.5) {
		water = srgb_in(sea_color) * mix(0.92, 1.06, sea_grain.x);
		water *= mix(0.94, 1.04, sea_grain.y);
		vec2 sea_wave = sea_waves(world_point.xz, TIME, SEA_CALM);
		water = mix(water * sea_wave.x, SEA_CAP, sea_wave.y * water_light);
	}
	float froth = flowing_body ? foam * whitewater : 0.0;
	float sky_share = mix(fresnel * 0.7, mix(STILL_LEAST, 1.0, pow(1.0 - facing, 2.0)), stillness) * (1.0 - open_sea) * (1.0 - froth);
#ifdef WATER_SSR
	vec4 mirrored = !FRONT_FACING || sky_share < 0.03 ? vec4(0.0)
		: water_reflection(scene_depth, VERTEX, NORMAL, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, mix(ssr_jitter(FRAGCOORD.xy), 0.5, stillness));
#else
	vec4 mirrored = vec4(0.0);
#endif
	float mirror = sky_share * mirrored.a;
	vec3 color = FRONT_FACING ? water * (1.0 - sky_share) + water_sky * (sky_share - mirror) * (1.0 - stillness)
		: mix(water * 1.15, vec3(0.42, 0.52, 0.52) * water_light, 0.35 + (swell.x - 0.5) * 0.3);
	float alpha = FRONT_FACING ? mix(0.38, 0.7, fresnel) : 0.3;
	if (room_look) {
		alpha = FRONT_FACING ? max(room_alpha, foam * 0.85) * open * (1.0 - icing) : 0.3 * open;
	}
	if (caustics > 0.0) {
		vec2 drift = flow_direction * 0.4 + vec2(0.35, 0.21);
		float c1 = max(1.0 - abs((wave_tile_at(p * 0.9 + drift * TIME, waves_level).x - 0.5) * 2.9), 0.0);
		float c2 = max(1.0 - abs((wave_tile_at(p * 1.3 - vec2(drift.y, -drift.x) * TIME + 7.0, waves_level).x - 0.5) * 2.9), 0.0);
		float light = (pow(c1, 9.0) * 0.6 + pow(c2, 9.0) * 0.45) * caustics;
		color = mix(color, CAUSTIC, light * 0.5);
		alpha = max(alpha, light * 0.4);
	}
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 towards = focus_point - eye;
	float t = clamp(dot(world_point - eye, towards) / max(dot(towards, towards), 0.0001), 0.0, 1.0);
	float off = length(world_point - (eye + towards * t));
	float under = smoothstep(0.2, 0.6, world_point.y - (focus_point.y - 0.8));
	alpha *= mix(1.0, mix(0.15, 1.0, smoothstep(2.5, 7.0, off)), under);
	if (body > 0.5) {
		alpha = FRONT_FACING ? mix(mix(0.9, 0.97, fresnel), 1.0, stillness) : 0.6;
	}
	ALBEDO = to_output(color);
	EMISSION = mirrored.rgb * mirror;
	if (stillness > 0.0 && FRONT_FACING) {
		EMISSION += still_sky(facing) * (sky_share - mirror) * stillness;
	}
	ALPHA = alpha;
	ROUGHNESS = mix(mix(0.2, 0.05, stillness), 0.95, max(open_sea, froth));
	SPECULAR = mix(mix(0.5, 0.25, stillness), 0.18, max(open_sea, froth));
}
