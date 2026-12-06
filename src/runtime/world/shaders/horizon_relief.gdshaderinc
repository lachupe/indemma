#include "res://src/runtime/world/shaders/world_surface.gdshaderinc"
#include "res://src/runtime/world/shaders/slope_light.gdshaderinc"

uniform vec3 sky_tint = vec3(1.0);
uniform vec3 horizon_color : source_color = vec3(0.66, 0.75, 0.84);
uniform vec3 glow_color : source_color = vec3(1.0, 0.62, 0.40);
uniform float glow = 0.0;
uniform vec3 cloud_light : source_color = vec3(0.92, 0.93, 0.95);
uniform float cloud = 0.0;
uniform vec3 sun_direction = vec3(0.35, 0.8, 0.5);
uniform float daylight = 1.0;
uniform float fade = 1.0;
uniform vec2 window_center = vec2(0.0);
uniform float window_half = 136.0;
uniform float ramp_near = 200.0;
uniform float ramp_far = 600.0;
uniform float max_angle = 0.1396;
uniform float haze_distance = 2500.0;
uniform float haze_cap = 0.85;
uniform float shade = 0.66;
uniform float base = -0.35;

varying vec3 world;
varying vec3 world_normal;
varying float snow_share;
varying float relief;
varying float range_height;

float relief_hash(ivec2 c) {
	uint h = uint(c.x) * 374761393u + uint(c.y) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float(h ^ (h >> 16u)) / 4294967295.0;
}
float relief_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	ivec2 c = ivec2(i);
	return mix(mix(relief_hash(c), relief_hash(c + ivec2(1, 0)), f.x), mix(relief_hash(c + ivec2(0, 1)), relief_hash(c + ivec2(1, 1)), f.x), f.y);
}

const vec3 RELIEF_ROCK = vec3(0.384, 0.384, 0.369);
const vec3 RELIEF_HIGH_ROCK = vec3(0.514, 0.514, 0.490);
const vec3 RELIEF_SNOW = vec3(0.847, 0.851, 0.831);
const vec3 RELIEF_SNOW_SHADE = vec3(0.74, 0.78, 0.84);
vec3 relief_mountain(vec3 tile, vec3 n, float share, float snow_from, vec2 xz, float h) {
	float steep = 1.0 - clamp(n.y, 0.0, 1.0);
	float broad = relief_noise(xz / 90.0);
	float fine = relief_noise(xz / 23.0 + vec2(17.0, 5.0));
	float thick = mix(10.0, 24.0, smoothstep(0.25, 0.75, relief_noise(xz / 431.0 + vec2(3.0, 11.0))));
	float level = h + (broad - 0.5) * 16.0 + (fine - 0.5) * 5.0 + dot(xz, vec2(0.02, -0.012));
	float band = relief_hash(ivec2(int(floor(level / thick)), 3));
	float strata = mix(1.0, mix(0.8, 1.12, band), smoothstep(0.35, 0.6, steep));
	vec3 rock = mix(RELIEF_ROCK, RELIEF_HIGH_ROCK, smoothstep(0.35, 0.85, broad) * 0.6) * 1.08 * strata;
	rock *= mix(1.0, 0.82, smoothstep(0.35, 0.7, steep));
	float foot = 1.0 - smoothstep(0.12, 0.32, share + (broad - 0.5) * 0.18 + steep * 0.35);
	vec3 green = mix(vec3(0.36, 0.40, 0.29), vec3(0.45, 0.43, 0.33), fine);
	vec3 c = mix(rock * (tile / vec3(0.50)), green, foot);
	if (snow_from > 0.001) {
		float line = share + (broad - 0.5) * 0.16 + (fine - 0.5) * 0.08 - snow_from;
		float lies = smoothstep(-0.05, 0.05, line + 0.08 * (1.0 - smoothstep(0.0, 0.4, steep)));
		float hold = 1.0 - smoothstep(0.5, 0.8, steep + (fine - 0.5) * 0.3);
		vec3 snow = mix(RELIEF_SNOW, RELIEF_SNOW_SHADE, clamp(-n.z, 0.0, 1.0) * 0.55);
		c = mix(c, snow, lies * hold);
	}
	return c;
}

float capped(float h, float cap) {
	float x = h / max(cap, 0.001);
	float y = x < 0.6 ? x : 0.6 + 0.4 * (1.0 - exp(-(x - 0.6) / 0.4));
	return y * cap;
}

void vertex() {
	float kind = UV2.x;
	float full = max(UV2.y, 0.001);
	vec3 at = (MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 1.0)).xyz;
	float d = distance(at.xz, CAMERA_POSITION_WORLD.xz);
	float cap = d * tan(max_angle);
	float raw = VERTEX.y;
	snow_share = raw / full;
	relief = kind < 0.5 ? 1.0 : 0.0;
	range_height = raw;
	if (kind < 0.5) {
		float ramp = smoothstep(ramp_near, ramp_far, d);
		float ramped = max(full * ramp, 0.001);
		float h = min(raw * ramp * capped(ramped, cap) / ramped, cap) * fade;
		VERTEX.y = base + h;
		VERTEX.y += world_lift(at.xz) / max(MODEL_MATRIX[1][1], 0.001);
	} else {
		vec2 cell = (MODEL_MATRIX * vec4(UV.x, 0.0, UV.y, 1.0)).xz;
		vec2 off = abs(cell - window_center);
		bool inside = max(off.x, off.y) <= window_half || distance(cell, CAMERA_POSITION_WORLD.xz) < ramp_near;
		if (inside) {
			VERTEX = vec3(UV.x, base - 2.0, UV.y);
		} else {
			float scale = capped(full, cap) / full * fade;
			VERTEX.y = base + raw * scale;
			VERTEX.y += world_lift(cell) / max(MODEL_MATRIX[1][1], 0.001);
		}
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(NORMAL);
}

#ifdef WEDGE_CLIP
#include "res://src/runtime/world/shaders/wedge_clip.gdshaderinc"
#endif
void fragment() {
#ifdef WEDGE_CLIP
	if (outside_wedge(WEDGE_POINT)) {
		discard;
	}
#endif
	vec3 tile = COLOR.rgb;
	vec3 color = tile * shade * mix(0.82, 1.0, clamp(snow_share * 2.0, 0.0, 1.0));
	float snow = COLOR.a;
	if (relief > 0.5) {
		vec3 n = normalize(world_normal);
		color = relief_mountain(tile, n, snow_share, snow, world.xz, range_height) * shade * 1.15;
		color *= slope_light(n);
	} else if (snow > 0.001) {
		float broken = fract(sin(dot(floor(world.xz / 24.0), vec2(12.9898, 78.233))) * 43758.5453) * 0.08;
		float cover = smoothstep(snow - 0.04, snow + 0.06, snow_share + broken - 0.04);
		color = mix(color, vec3(0.86, 0.88, 0.91), cover);
	}
	vec3 sun = normalize(sun_direction + vec3(0.0, 0.0001, 0.0));
	color *= 1.0 + 0.12 * daylight * clamp(dot(normalize(world_normal), sun), -1.0, 1.0);
	color *= sky_tint;
	vec2 eye = normalize(world.xz - CAMERA_POSITION_WORLD.xz + vec2(0.00001, 0.0));
	vec2 flat_sun = normalize(sun.xz + vec2(0.00001, 0.0));
	vec3 sky = srgb_in(horizon_color) + srgb_in(glow_color) * glow * pow(max(dot(eye, flat_sun), 0.0), 3.0);
	sky = mix(sky, srgb_in(cloud_light), cloud * 0.5);
	float d = distance(world.xz, CAMERA_POSITION_WORLD.xz);
	float haze = min(1.0 - exp(-d * (1.0 + cloud) / haze_distance), mix(haze_cap, 0.93, cloud));
	color = mix(color, sky, haze);
	ALBEDO = to_output(mix(tile * sky_tint, color, fade));
}
