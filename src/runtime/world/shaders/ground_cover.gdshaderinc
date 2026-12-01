#include "res://src/runtime/world/shaders/hash_noise.gdshaderinc"
// What lies on the ground -- snow, frost, ice on the water, the wet of rain -- as GroundCover publishes it, and how it
// is laid on a ground: one source and one look for the rooms' floors (terrain_body.gdshaderinc, by their `cover`), the
// land that draws the ground of the rooms it holds (world_terrain.gdshader, GroundHeight.land_holds(), by cover_land)
// and what stands in a room (palette.gdshaderinc's dusting(), by cover_map).
//
// GroundCover keeps two maps of the rooms round the body, one texel a room, laid alike (cover_origin is the corner of
// the first texel in world XZ, cover_cell a room's width):
// - cover_map: how much snow lies on a room's props in red, how high its floor stands against the body's in green
//   (within COVER_REACH of cover_level), in blue whether only its roof takes it, and in alpha the snow itself, a roof's
//   coat (palette.gdshaderinc).
// - cover_land: for a room the land holds, what its ground shows: snow, frost, ice and wet, as a floor's `cover`.
// With cover_strength at zero, as it is until GroundCover runs, nothing lies anywhere. Declared in project.godot.
#ifndef GROUND_COVER_INCLUDED
#define GROUND_COVER_INCLUDED

global uniform sampler2D cover_map;
global uniform sampler2D cover_land;
global uniform vec2 cover_origin;
global uniform float cover_cell;
global uniform float cover_level;
global uniform float cover_strength;

// GroundCover.COVER_REACH: the most a floor may stand above or below the body's on the map.
const float COVER_REACH = 64.0;

// The texel of the cover maps a point of the world falls in; false where the maps do not reach or say nothing.
bool cover_texel(vec2 xz, out ivec2 texel) {
	texel = ivec2(0);
	if (cover_strength <= 0.0 || cover_cell <= 0.0) {
		return false;
	}
	vec2 size = vec2(textureSize(cover_map, 0));
	vec2 uv = (xz - cover_origin) / (cover_cell * size);
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x >= 1.0 || uv.y >= 1.0) {
		return false;
	}
	texel = ivec2(uv * size);
	return true;
}

vec4 cover_land_at(ivec2 t, ivec2 size) {
	if (t.x < 0 || t.y < 0 || t.x >= size.x || t.y >= size.y) {
		return vec4(0.0);
	}
	return texelFetch(cover_land, t, 0);
}

// What lies on the land at `xz` (snow, frost, ice, wet), from cover_land: a room's own all across its middle, and
// between two rooms blended over the last few units either side of their side, so that more snow next door is not a
// straight line drawn along the cells (the caller wanders `xz` a little). Nothing where the map says nothing.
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

// Value noise on an integer lattice hash, which every compilation and renderer rounds alike at any distance from the
// origin (terrain_body.gdshaderinc's noise(), the same values: cell_hash() of the corner moved by (7919, 4099)).
float cover_noise_at(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	ivec2 c = ivec2(i) + ivec2(7919, 4099);
	vec4 v = lattice_hash(c);
	return mix(mix(v.x, v.y, f.x), mix(v.z, v.w, f.x), f.y);
}

// Ice on water, `ice` 0 to 1: how much of the water it stills, and its colour at map point `p` -- a film of it a pale
// sheen, thick ice white-blue and cracked.
float cover_icing(float ice) {
	return smoothstep(0.0, 1.0, ice) * 0.85;
}
vec3 cover_ice(vec2 p, float ice) {
	float crack = 1.0 - smoothstep(0.0, 0.035, abs(cover_noise_at(p * 0.9) - 0.5));
	vec3 colour = mix(vec3(0.44, 0.53, 0.59), vec3(0.58, 0.64, 0.70), cover_noise_at(p * 0.35));
	return mix(colour, colour * 0.72, crack * smoothstep(0.4, 0.9, ice));
}

// Lays wet, frost and snow on `albedo` (linear) at map point `p` (x east, y south, in world units: a floor's
// map_origin + its point, the land's world XZ moved by its origin, so the patches run on from floor to land). `snow`,
// `frost` and `wet` as the ground takes them (on water snow only once it is frozen hard, no wet: the caller's), how
// much of the point is open water and how much a road. Says how much of it stands in a puddle and how much lies under
// snow, for a lit ground's roughness.
vec3 lay_cover(vec3 albedo, vec2 p, float snow, float frost, float wet, float open_water, float road,
		out float puddle, out float lying) {
	puddle = 0.0;
	lying = 0.0;
	if (wet > 0.001) {
		// Soaked ground darkens and shines, and puddles stand in the low places and the ruts.
		float low = cover_noise_at(p * 0.45) * 0.7 + cover_noise_at(p * 1.7) * 0.3;
		puddle = smoothstep(0.60, 0.68, low + road * 0.08) * smoothstep(0.35, 0.9, wet);
		albedo *= mix(1.0, 0.70, wet);
		// Standing water shows the sky's grey-blue, not the mud under it; its rim is the darkest.
		float rim = smoothstep(0.56, 0.60, low + road * 0.08) * (1.0 - puddle);
		albedo *= 1.0 - rim * 0.25 * wet;
		albedo = mix(albedo, vec3(0.17, 0.20, 0.25), puddle * 0.8);
	}
	if (frost > 0.001) {
		// Rime picks out the grain of the ground before it covers it.
		float rime = smoothstep(0.35, 0.8, cover_noise_at(p * 3.1) * 0.6 + cover_noise_at(p * 5.0) * 0.4 + frost * 0.35);
		albedo = mix(albedo, vec3(0.62, 0.66, 0.70), rime * frost * mix(0.55, 0.25, open_water));
	}
	if (snow > 0.001) {
		// A little snow lies in drifts; more covers everything but the trodden way.
		float drift = cover_noise_at(p * 0.21) * 0.6 + cover_noise_at(p * 1.3) * 0.3 + cover_noise_at(p * 5.0) * 0.1;
		float edge = 1.0 - snow * 1.1;
		lying = smoothstep(edge, edge + 0.16, drift);
		lying *= mix(1.0, 0.6, road * (1.0 - snow * 0.55));
		// Kept grey: seen off-screen, 0.86 in full sun left nothing but white.
		vec3 snow_colour = vec3(0.60, 0.63, 0.68) * (0.9 + cover_noise_at(p * 4.0) * 0.1);
		albedo = mix(albedo, snow_colour, lying);
	}
	return albedo;
}

#endif
