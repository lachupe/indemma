render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;

#include "res://src/shared/world/shaders/world_surface.gdshaderinc"
#include "res://src/shared/world/shaders/water.gdshaderinc"
#include "res://src/runtime/world/shaders/land_triangle.gdshaderinc"
#include "res://src/runtime/world/shaders/water_waves.gdshaderinc"
#include "res://src/runtime/world/shaders/loose_stones.gdshaderinc"
#include "res://src/runtime/world/shaders/atlas_tones.gdshaderinc"
#ifdef WATER_SSR
#include "res://src/runtime/world/shaders/water_ssr.gdshaderinc"
#endif

uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2DArray world_near : filter_linear, repeat_disable;
uniform vec4 near_rect = vec4(0.0);
global uniform vec3 water_sky;
global uniform float water_sun;
global uniform float water_light;
global uniform float water_detail;
uniform vec3 shallow_color : source_color = vec3(0.29, 0.28, 0.21);
uniform vec3 deep_color : source_color = vec3(0.13, 0.18, 0.17);
uniform vec3 foam_color : source_color = vec3(0.58, 0.60, 0.55);
uniform float clarity = 6.0;
uniform float opacity = 0.94;
uniform vec3 marsh_shallow_color : source_color = vec3(0.33, 0.36, 0.24);
uniform vec3 marsh_deep_color : source_color = vec3(0.22, 0.29, 0.21);
uniform float marsh_clarity = 2.2;
uniform float marsh_opacity = 0.62;
uniform vec3 sea_color : source_color = vec3(0.239, 0.353, 0.420);
uniform float sea_clarity = 3.0;
uniform float sea_opacity = 0.9;
uniform vec3 deep_sea_color : source_color = vec3(0.184, 0.325, 0.447);
uniform float shore_foam_width = 0.6;
uniform float shore_foam_lake = 0.38;
uniform float shore_foam_river = 0.55;
uniform float shore_foam_sea = 0.6;
uniform vec3 caustic_color : source_color = vec3(0.80, 0.80, 0.68);
uniform float caustic_strength = 0.3;

varying vec3 world_point;
varying vec2 flow;
varying float running;
varying float marsh;
varying float gravel;
varying float sea;
varying float open_sea;
varying float deep_sea;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float level = VERTEX.y;
	world_point = vec3(at.x, level, at.z);
	VERTEX.y = world_on > 0.5 ? (level - world_focus_height) * world_ramp(at.xz) : level;
	flow = COLOR.rg * 2.0 - 1.0;
	running = COLOR.b;
	marsh = 1.0 - COLOR.a;
	sea = UV.x;
	open_sea = UV2.x;
	gravel = UV2.y;
	deep_sea = UV.y;
}

float land_under(vec2 xz, float level) {
	if (near_rect.w < 0.5) {
		return 1e6;
	}
	vec2 cell = vec2(xz.x / 16.0 + world_origin.x, -xz.y / 16.0 + world_origin.y);
	vec2 d = vec2(cell.x - near_rect.x, near_rect.y - cell.y);
	if (min(min(d.x, near_rect.z - d.x), min(d.y, near_rect.z - d.y)) < 2.0) {
		return 1e6;
	}
	vec2 q = (xz - 1.0) / 2.0;
	vec2 quad = floor(q);
	ivec2 last = textureSize(world_near, 0).xy - 1;
	ivec2 k = ivec2(floor((d - (q - quad) / 8.0) * 8.0));
	float h00 = texelFetch(world_near, ivec3(min(k, last), 0), 0).r;
	float h10 = texelFetch(world_near, ivec3(min(k + ivec2(1, 0), last), 0), 0).r;
	float h01 = texelFetch(world_near, ivec3(min(k + ivec2(0, 1), last), 0), 0).r;
	float h11 = texelFetch(world_near, ivec3(min(k + ivec2(1, 1), last), 0), 0).r;
	bool even = ((int(quad.x) + int(quad.y)) & 1) == 0;
	return level - tri_lerp(h00, h10, h01, h11, q - quad, even);
}

vec3 scene_behind(vec2 screen_uv, mat4 inv_projection) {
	float depth = textureLod(scene_depth, screen_uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(screen_uv, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(screen_uv * 2.0 - 1.0, depth);
#endif
	vec4 behind = inv_projection * vec4(ndc, 1.0);
	return behind.xyz / behind.w;
}

float caustics(vec2 bed, float time) {
	float a = 1.0 - abs(noise_d(bed * 0.9 + vec2(time * 0.11, time * 0.05)).x * 2.0 - 1.0);
	float b = 1.0 - abs(noise_d(bed * 1.3 + vec2(4.1, 7.7) - vec2(time * 0.06, time * 0.12)).x * 2.0 - 1.0);
	return pow(a * b, 4.0);
}

void fragment() {
	vec2 p = world_point.xz;
	float waves_level = wave_tile_level(p);
	vec2 way = flow * mix(0.25, 1.2, running);
	float far = length(VERTEX);
	float near_fade = 1.0 - smoothstep(18.0, 70.0, far);
	vec3 swell = vec3(0.5, 0.0, 0.0);
	vec3 chop = vec3(0.0);
	if (near_fade > 0.0) {
		swell = carried_waves(p * 0.4, way * 0.4, 0.25, 3.1, TIME, waves_level + log2(0.4));
		chop = carried_waves(p * 0.8 + vec2(5.3, 1.9), way * 0.8, 0.6, 1.7, TIME + 0.4, waves_level + log2(0.8));
	}
	vec2 slope = (swell.yz * 0.05 + chop.yz * mix(0.01, 0.025, running)) * near_fade;
	vec3 lifted = normalize(vec3(-slope.x, 1.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(lifted, 0.0)).xyz);
	vec3 up_view = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float down = clamp(dot(normalize(-VERTEX), up_view), 0.15, 1.0);
	float bed_pixel = max(length(fwidth(p)), 0.0005);
	float under = land_under(p, world_point.y);
	if (under <= 0.0) {
		discard;
	}
	vec3 behind = scene_behind(SCREEN_UV, INV_PROJECTION_MATRIX);
	float through = min(max(length(behind) - length(VERTEX), 0.0), under / down);
	float depth = through * down;
	float alpha = clamp(1.0 - exp(-mix(clarity, marsh_clarity, marsh) * through), 0.0, mix(opacity, marsh_opacity, marsh));
	vec3 shallow_here = mix(srgb_in(shallow_color), srgb_in(marsh_shallow_color), marsh);
	vec3 water = mix(shallow_here, mix(srgb_in(deep_color), srgb_in(marsh_deep_color), marsh), smoothstep(0.05, 0.7, depth));
	if (gravel > 0.0) {
		vec2 stones_at = p + vec2(world_origin.x, -world_origin.y) * 16.0 + slope * 0.3;
		vec3 bed_tone = mix(vec3(0.30, 0.25, 0.18), vec3(0.56, 0.49, 0.36), noise_d(stones_at * 0.83).x);
		if (bed_pixel < 0.24) {
			bed_tone = gravel_stones(stones_at, bed_tone, bed_pixel, true);
		}
		water = mix(water, bed_tone, gravel * mix(0.52, 0.78, near_fade));
	}
	water *= 0.97 + (swell.x - 0.5) * 0.05 * near_fade;
	float moving = running * (1.0 - sea) * (1.0 - marsh);
	float foam_here = 0.0;
	if (moving > 0.15 && near_fade > 0.0) {
		vec2 dir = length(flow) > 0.01 ? normalize(flow) : vec2(0.0, 1.0);
		vec2 frame = vec2(dot(p, vec2(-dir.y, dir.x)), dot(p, dir));
		float pace = mix(0.8, 4.5, moving);
		float lane = frame.x + (swell.x - 0.5) * 1.6;
		float lines = noise_d(vec2(lane * 1.8, (frame.y - TIME * pace) * 0.35)).x * 0.65
			+ noise_d(vec2(lane * 3.7 + 5.0, (frame.y - TIME * pace * 1.2) * 0.7)).x * 0.35;
		float streaks = smoothstep(0.6, 0.86, lines) * smoothstep(0.15, 0.6, moving);
		float churn = noise_d(vec2(lane * 2.4, frame.y * 2.4 - TIME * pace * 1.2) + chop.yz).x * 0.6
			+ noise_d(vec2(lane * 5.1 + 3.0, frame.y * 5.1 - TIME * pace * 2.0)).x * 0.4;
		float white = smoothstep(0.6, 1.0, moving) * smoothstep(0.62, 0.9, churn * 0.5 + lines * 0.3 + chop.x * 0.2);
		float thin = (1.0 - smoothstep(0.08, 0.45, depth)) * smoothstep(0.02, 0.12, through);
		float rocks = thin * smoothstep(0.3, 0.8, moving) * smoothstep(0.58, 0.85, churn);
		foam_here = clamp(streaks * 0.12 + white * 0.45 + rocks * 0.5, 0.0, 0.6) * near_fade;
		water = mix(water, srgb_in(foam_color) * (0.85 + 0.15 * churn) * water_light, foam_here);
	}
	if (sea > 0.0) {
		vec2 sea_wave = sea_waves(p, TIME, SEA_CALM);
		vec3 sea_here = mix(srgb_in(sea_color) * sea_wave.x, SEA_CAP, sea_wave.y);
		if (open_sea > 0.0) {
			vec2 open_wave = sea_waves(p, TIME, SEA_STRONG);
			sea_here = mix(sea_here, mix(srgb_in(deep_sea_color) * open_wave.x, SEA_CAP, open_wave.y), open_sea);
		}
		water = mix(water, sea_here, sea);
	}
	float caustic = 0.0;
	if (water_detail > 0.5 && near_fade > 0.0 && water_sun > 0.0 && depth > 0.02 && depth < 2.6 && open_sea * sea < 0.999) {
		vec3 bed = (INV_VIEW_MATRIX * vec4(behind, 1.0)).xyz;
		float shallow_bed = smoothstep(0.02, 0.1, depth) * (1.0 - smoothstep(1.2, 2.5, depth));
		caustic = caustics(bed.xz, TIME) * shallow_bed * caustic_strength * clamp(water_sun, 0.0, 1.0) * near_fade
			* (1.0 - open_sea * sea) * mix(1.0, 0.35, marsh);
	}
	float shore_foam = 0.0;
	if (water_detail > 0.5 && far < 120.0 && through < shore_foam_width * 1.25 && marsh < 0.999 && open_sea * sea < 0.999) {
		vec3 drift = carried_waves(p * 0.9 + vec2(2.7, 8.1), way * 0.9, 1.1, 2.3, TIME + 1.1, waves_level + log2(0.9));
		float lap = sin(TIME * 0.7 + dot(p, vec2(0.21, 0.13))) * 0.5 + 0.5;
		float sea_lap = sin(sea_phase(p, TIME, vec2(0.992, 0.124), 11.0, 0.0, 0.2)) * 0.5 + 0.5;
		lap = mix(lap, sea_lap, sea);
		float reach_in = 1.0 - through / (shore_foam_width * mix(0.85, 1.25, lap));
		float edge_noise = drift.x * 0.7 + noise_d(p * 0.33 + vec2(TIME * 0.03, 0.0)).x * 0.3;
		float shore = smoothstep(edge_noise - 0.1, edge_noise + 0.1, reach_in) * smoothstep(0.01, 0.04, through);
		float shore_most = mix(mix(shore_foam_lake, shore_foam_river, smoothstep(0.1, 0.5, running)), shore_foam_sea, sea);
		shore_foam = shore * shore_most * (1.0 - marsh) * (1.0 - open_sea * sea) * (1.0 - smoothstep(40.0, 120.0, far));
		water = mix(water, mix(srgb_in(foam_color), SEA_CAP, sea) * (0.9 + 0.1 * drift.x) * water_light, shore_foam);
	}
	alpha = mix(alpha, mix(clamp(1.0 - exp(-sea_clarity * through), 0.0, sea_opacity), 1.0, open_sea), sea);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = min(0.02 + 0.98 * pow(1.0 - facing, 5.0), 0.22);
#ifdef WATER_SSR
	vec4 mirrored = fresnel < 0.03 ? vec4(0.0) : water_reflection(scene_depth, VERTEX, NORMAL, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, ssr_jitter(FRAGCOORD.xy));
#else
	vec4 mirrored = vec4(0.0);
#endif
	float mirror = fresnel * mirrored.a;
	vec3 color = water * (1.0 - fresnel) + water_sky * (fresnel - mirror);
	color = mix(color, srgb_in(caustic_color), caustic * 0.5);
	float band = (1.0 - smoothstep(0.02, 0.22, through)) * (1.0 - sea);
	band *= 1.0 - clamp(shore_foam * 2.0, 0.0, 1.0);
	if (band != 0.0) {
		color = mix(color, shallow_here * 0.7, band * 0.5 * (0.75 + 0.25 * noise_d(p * 0.3).x));
	}
	color = mix(color, atlas_sheet(color, marsh), atlas_amount);
	alpha = max(alpha, band * 0.35);
	alpha = max(alpha, max(foam_here, shore_foam) * 0.85 * smoothstep(0.0, 0.05, through));
	alpha *= smoothstep(0.0, 0.05, through);
	alpha *= 1.0 - deep_sea * sea;
	float bed_light = caustic * (1.0 - deep_sea * sea) * (1.0 - alpha);
	float shown = alpha + bed_light;
	color = (color * alpha + srgb_in(caustic_color) * bed_light) / max(shown, 0.0001);
	float sheet_share = alpha / max(shown, 0.0001);
	alpha = shown;
	ALBEDO = to_output(color);
	EMISSION = mirrored.rgb * mirror * (1.0 - band * 0.5) * sheet_share;
	ALPHA = alpha;
	ROUGHNESS = 0.6;
	SPECULAR = 0.2;
}
