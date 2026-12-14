#include "res://src/runtime/world/shaders/hash_noise.gdshaderinc"
#ifndef GROUND_COVER_INCLUDED
#define GROUND_COVER_INCLUDED

#ifndef LAND_BAKE
global uniform sampler2D cover_land;
#endif
global uniform vec2 cover_origin;
global uniform float cover_cell;
global uniform float cover_level;
global uniform float cover_strength;

const float COVER_REACH = 64.0;

#ifndef LAND_BAKE
vec4 cover_land_at(ivec2 t, ivec2 size) {
	if (t.x < 0 || t.y < 0 || t.x >= size.x || t.y >= size.y) {
		return vec4(0.0);
	}
	return texelFetch(cover_land, t, 0);
}

vec4 land_cover(vec2 xz) {
	if (cover_strength <= 0.0 || cover_cell <= 0.0) {
		return vec4(0.0);
	}
	ivec2 size = textureSize(cover_land, 0);
	vec2 t = (xz - cover_origin) / cover_cell - 0.5;
	vec2 i = floor(t);
	vec2 f = smoothstep(0.3, 0.7, t - i);
	ivec2 c = ivec2(i);
	vec4 a = mix(cover_land_at(c, size), cover_land_at(c + ivec2(1, 0), size), f.x);
	vec4 b = mix(cover_land_at(c + ivec2(0, 1), size), cover_land_at(c + ivec2(1, 1), size), f.x);
	return mix(a, b, f.y) * cover_strength;
}
#endif

float cover_noise_at(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	ivec2 c = ivec2(i) + ivec2(7919, 4099);
	vec4 v = lattice_hash(c);
	return mix(mix(v.x, v.y, f.x), mix(v.z, v.w, f.x), f.y);
}

float cover_icing(float ice) {
	return smoothstep(0.0, 1.0, ice) * 0.85;
}
vec3 cover_ice(vec2 p, float ice) {
	float crack = 1.0 - smoothstep(0.0, 0.035, abs(cover_noise_at(p * 0.9) - 0.5));
	vec3 colour = mix(vec3(0.44, 0.53, 0.59), vec3(0.58, 0.64, 0.70), cover_noise_at(p * 0.35));
	return mix(colour, colour * 0.72, crack * smoothstep(0.4, 0.9, ice));
}

vec3 lay_cover(vec3 albedo, vec2 p, float snow, float frost, float wet, float open_water, float road,
		out float puddle, out float lying) {
	puddle = 0.0;
	lying = 0.0;
	if (wet > 0.001) {
		float low = cover_noise_at(p * 0.28) * 0.55 + cover_noise_at(p * 1.15) * 0.30 + cover_noise_at(p * 3.1) * 0.15;
		puddle = smoothstep(0.58, 0.67, low + road * 0.07) * smoothstep(0.32, 0.88, wet);
		albedo *= mix(1.0, 0.72, wet);
		float rim = smoothstep(0.53, 0.59, low + road * 0.07) * (1.0 - puddle);
		albedo *= 1.0 - rim * 0.24 * wet;
		albedo = mix(albedo, albedo * 0.42 + vec3(0.035, 0.045, 0.060), puddle * 0.85);
	}
	if (frost > 0.001) {
		float rime = smoothstep(0.35, 0.8, cover_noise_at(p * 3.1) * 0.6 + cover_noise_at(p * 5.0) * 0.4 + frost * 0.35);
		albedo = mix(albedo, vec3(0.62, 0.66, 0.70), rime * frost * mix(0.55, 0.25, open_water));
	}
	if (snow > 0.001) {
		float drift = cover_noise_at(p * 0.21) * 0.6 + cover_noise_at(p * 1.3) * 0.3 + cover_noise_at(p * 5.0) * 0.1;
		float edge = 1.0 - snow * 1.1;
		lying = smoothstep(edge, edge + 0.16, drift);
		lying *= mix(1.0, 0.6, road * (1.0 - snow * 0.55));
		vec3 snow_colour = vec3(0.60, 0.63, 0.68) * (0.9 + cover_noise_at(p * 4.0) * 0.1);
		albedo = mix(albedo, snow_colour, lying);
	}
	return albedo;
}

#endif
