render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://src/shared/world/shaders/water.gdshaderinc"
#include "res://src/runtime/world/shaders/water_waves.gdshaderinc"
#include "res://src/runtime/world/shaders/sea_noise.gdshaderinc"
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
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

varying vec2 local_point;
varying vec3 world_point;

void vertex() {
	local_point = VERTEX.xz;
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = map_origin + local_point * room_scale;
	float waves_level = wave_tile_level(p);
	vec2 flow_direction = water_flow_at(local_point, flow_north, flow_south);
	vec3 swell = vec3(0.5, 0.0, 0.0);
	if (open_sea != 1.0 || !FRONT_FACING) {
		swell = carried_waves(p, flow_direction, 0.5, 2.8, TIME, waves_level);
	}
	vec2 slope = vec2(0.0);
	if (open_sea != 1.0) {
		vec3 chop = carried_waves(p + vec2(5.3, 1.9), flow_direction * 1.2, 1.6, 1.6, TIME + 0.4, waves_level);
		slope = (swell.yz * 0.16 + chop.yz * 0.07) * (1.0 - open_sea);
	}
	vec3 lifted = normalize(vec3(-slope.x, 1.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(lifted, 0.0))).xyz);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, 5.0);
	vec3 water = vec3(0.19, 0.27, 0.28) * (0.94 + (swell.x - 0.5) * 0.2);
	if (open_sea > 0.5) {
		vec2 sea_uv = world_point.xz / 23.0 + vec2(0.0, TIME * 0.01);
		vec2 grain_uv = world_point.xz / 3.1;
		water = srgb_in(sea_color) * mix(0.92, 1.06, sea_noise_at(sea_uv).r);
		water *= mix(0.94, 1.04, sea_noise_at(grain_uv).a);
		vec2 sea_wave = sea_waves(world_point.xz, TIME, SEA_CALM);
		water = mix(water * sea_wave.x, SEA_CAP, sea_wave.y * water_light);
	}
	float sky_share = fresnel * 0.7 * (1.0 - open_sea);
#ifdef WATER_SSR
	vec4 mirrored = !FRONT_FACING || sky_share < 0.03 ? vec4(0.0)
		: water_reflection(scene_depth, VERTEX, NORMAL, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, ssr_jitter(FRAGCOORD.xy));
#else
	vec4 mirrored = vec4(0.0);
#endif
	float mirror = sky_share * mirrored.a;
	vec3 color = FRONT_FACING ? water * (1.0 - sky_share) + water_sky * (sky_share - mirror)
		: mix(water * 1.15, vec3(0.42, 0.52, 0.52) * water_light, 0.35 + (swell.x - 0.5) * 0.3);
	float alpha = FRONT_FACING ? mix(0.38, 0.7, fresnel) : 0.3;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 towards = focus_point - eye;
	float t = clamp(dot(world_point - eye, towards) / max(dot(towards, towards), 0.0001), 0.0, 1.0);
	float off = length(world_point - (eye + towards * t));
	alpha *= mix(0.15, 1.0, smoothstep(2.5, 7.0, off));
	if (body > 0.5) {
		alpha = FRONT_FACING ? mix(0.9, 0.97, fresnel) : 0.6;
	}
	ALBEDO = to_output(color);
	EMISSION = mirrored.rgb * mirror;
	ALPHA = alpha;
	ROUGHNESS = mix(0.2, 0.95, open_sea);
	SPECULAR = mix(0.5, 0.18, open_sea);
}
