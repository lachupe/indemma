#ifndef MOUNTAIN_ROCK_INCLUDED
#define MOUNTAIN_ROCK_INCLUDED

#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
#define MOUNTAIN_SURFACE

#include "res://src/runtime/world/shaders/rock_parallax.gdshaderinc"

uniform bool mountain_surface_on = false;
uniform sampler2D ms_rock_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D ms_normal_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D ms_snow_map : filter_linear_mipmap, repeat_enable, hint_default_white;

const float MS_ROCK_TILE = 13.0;
const float MS_ROCK_TILE_BROAD = 29.0;
const float MS_SNOW_TILE = 6.0;
const float MS_ROCK_BUMP = 0.85;
const float MS_SNOW_BUMP = 0.35;
const vec2 MS_ROCK_SLOPE_LAND = vec2(0.7, 1.1);
const vec2 MS_ROCK_SLOPE_MOUNTAIN = vec2(0.30, 0.52);
const float MS_CURVE_STEP = 8.0;
const vec2 MS_RANGE_PROMINENCE = vec2(55.0, 100.0);
const float MS_RANGE_DROP = 45.0;
const vec2 MS_RANGE_FROM = vec2(0.0, 30.0);
const float MS_SNOW_LIE_MOST = 16.0;
const float MS_SNOW_REACH = 15.0 + 4.0 + MS_SNOW_LIE_MOST + MS_RANGE_DROP + 8.0 + 7.0;
const float MS_ROCK_GATE = 0.25;
const vec2 MS_BUMP_NEAR = vec2(0.5, 1.5);
const float MS_ROCK_RELIEF = 0.85;

struct MountainPoint {
	float land;
	float rock;
	float scree;
	float ridge;
	float gully;
	float rock_height;
	float face;
	vec3 facing;
	vec3 rock_colour;
	vec3 scree_colour;
	vec3 bumped;
	vec2 dxz;
	vec2 dyz;
};

float ms_luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 ms_unpack(vec2 xy, float strength) {
	vec2 t = (xy * 2.0 - 1.0) * strength;
	return vec3(t, sqrt(max(1.0 - dot(t, t), 0.0)));
}

vec3 ms_facing(vec3 normal, out float face) {
	vec3 tri = cross(dFdx(world_at), dFdy(world_at));
	float size = length(tri);
	face = 0.0;
	if (size < 1e-7) {
		return normal;
	}
	tri /= size;
	tri *= dot(tri, normal) < 0.0 ? -1.0 : 1.0;
	face = smoothstep(0.1, 0.25, 1.0 - dot(normal, tri)) * (1.0 - smoothstep(0.8, 1.6, length(fwidth(world_at.xz))));
	return normalize(mix(normal, tri, face));
}

vec3 ms_projection(vec3 facing) {
	vec3 tri = cross(dFdx(world_at), dFdy(world_at));
	float size = length(tri);
	if (size < 1e-7) {
		return facing;
	}
	tri /= size;
	tri *= dot(tri, facing) < 0.0 ? -1.0 : 1.0;
	float steeper = smoothstep(0.05, 0.25, facing.y - tri.y);
	return normalize(mix(facing, tri, steeper));
}

float mountain_land(float country, float h, vec4 near, vec4 far) {
	float high = smoothstep(rock_line - 45.0, rock_line + 15.0, h + (far.g - 0.5) * 40.0 + (near.b - 0.5) * 12.0);
	return clamp(max(country, high), 0.0, 1.0);
}

float ms_curvature(vec2 xz, float h) {
	float e = MS_CURVE_STEP;
	float sum = land_height(xz + vec2(e, 0.0)) + land_height(xz - vec2(e, 0.0))
		+ land_height(xz + vec2(0.0, e)) + land_height(xz - vec2(0.0, e));
	return (sum - 4.0 * h) / e;
}

float ms_strata(vec2 xz, float h, float slope, float ridge, float dip_scale) {
	vec4 region = texture(noise_map, xz / 431.0 + vec2(0.29, 0.83));
	vec2 dip = (region.rg - 0.5) * 0.5 * dip_scale;
	float thick = mix(10.0, 24.0, smoothstep(0.25, 0.75, region.b));
	float warp = (texture(noise_map, xz / 137.0 + vec2(0.47, 0.19)).g - 0.5) * 16.0
		+ (texture(noise_map, xz / 71.0 + vec2(0.13, 0.57)).r - 0.5) * 9.0
		+ (texture(noise_map, xz / 19.0 + vec2(0.71, 0.29)).b - 0.5) * 2.6;
	float level = h + warp + dot(xz, dip);
	float broad = level / thick;
	float fine = level / (thick * 0.27);
	float into_next = smoothstep(0.65, 1.0, fract(broad));
	float shade_broad = mix(textureLod(noise_map, vec2(floor(broad) * 0.137, 0.41), 0.0).g,
		textureLod(noise_map, vec2((floor(broad) + 1.0) * 0.137, 0.41), 0.0).g, into_next);
	float shade_fine = textureLod(noise_map, vec2(floor(fine) * 0.291, 0.77), 0.0).a;
	float edge = abs(fract(broad) - 0.5) * 2.0;
	float stretch = smoothstep(0.5, 0.72, texture(noise_map, xz / 23.0).g * 0.6 + texture(noise_map, xz / 6.3 + vec2(0.41, 0.17)).r * 0.4);
	float bedding = smoothstep(0.9 - 0.06 * stretch, 0.98, edge) * stretch;
	float ledge = mix(0.86, 1.04, smoothstep(0.0, 0.3, fract(broad)));
	float fine_share = smoothstep(2.6, 4.0, slope);
	float s = mix(0.8, 1.12, shade_broad) * mix(1.0, mix(0.96, 1.03, shade_fine), fine_share) * (1.0 - 0.24 * bedding) * ledge;
	float cliff = smoothstep(1.6, 2.6, slope);
	float outcrop = smoothstep(0.5, 0.68, texture(noise_map, xz / 230.0 + vec2(0.37, 0.71)).r * 0.7
		+ texture(noise_map, xz / 61.0 + vec2(0.11, 0.89)).b * 0.3 + ridge * 0.2);
	float short_runs = smoothstep(0.55, 0.7, texture(noise_map, xz / 9.0 + vec2(0.83, 0.47)).r);
	float mid = smoothstep(0.55, 0.85, slope) * outcrop * (1.0 - cliff * 0.7);
	return mix(1.0, s, cliff) * (1.0 - 0.3 * bedding * short_runs * mid);
}

vec3 ms_bump(vec2 slope, vec3 along_u, vec3 up_v, vec2 turn) {
	vec3 u = turn.x * along_u + turn.y * up_v;
	vec3 g = -turn.y * along_u + turn.x * up_v;
	return slope.x * u + slope.y * g;
}

vec4 ms_rock_triplanar(vec3 p, vec3 n, vec3 proj, vec3 dpdx, vec3 dpdy, float tile, vec2 turn, vec2 shift, float bump, out vec3 bumped) {
	vec3 a = pow(abs(proj), vec3(4.0));
	float least = min(a.x, min(a.y, a.z));
	float w[3] = float[](a.x - least, a.y - least, a.z - least);
	int first = a.x >= a.y && a.x >= a.z ? 0 : (a.y >= a.z ? 1 : 2);
	int last = a.x < a.y && a.x < a.z ? 0 : (a.y < a.z ? 1 : 2);
	int second = 3 - first - last;
	vec3 side = vec3(proj.x < 0.0 ? -1.0 : 1.0, proj.y < 0.0 ? -1.0 : 1.0, proj.z < 0.0 ? -1.0 : 1.0);
	mat2 r = mat2(vec2(turn.x, turn.y), vec2(-turn.y, turn.x));
	vec2 uvs[3] = vec2[](r * (vec2(-p.z * side.x, -p.y) / tile) + shift,
		r * (vec2(p.x * side.y, p.z) / tile) + shift + vec2(0.37, 0.11),
		r * (vec2(p.x * side.z, -p.y) / tile) + shift + vec2(0.61, 0.23));
	vec2 dxs[3] = vec2[](r * (vec2(-dpdx.z * side.x, -dpdx.y) / tile), r * (vec2(dpdx.x * side.y, dpdx.z) / tile),
		r * (vec2(dpdx.x * side.z, -dpdx.y) / tile));
	vec2 dys[3] = vec2[](r * (vec2(-dpdy.z * side.x, -dpdy.y) / tile), r * (vec2(dpdy.x * side.y, dpdy.z) / tile),
		r * (vec2(dpdy.x * side.z, -dpdy.y) / tile));
	vec3 along_u[3] = vec3[](vec3(0.0, 0.0, -side.x), vec3(side.y, 0.0, 0.0), vec3(side.z, 0.0, 0.0));
	vec3 up_v[3] = vec3[](vec3(0.0, 1.0, 0.0), vec3(0.0, 0.0, -1.0), vec3(0.0, 1.0, 0.0));
	float w1 = w[first];
	float w2 = w[second];
	float sum = max(w1 + w2, 1e-6);
	w1 /= sum;
	w2 /= sum;
	vec4 c = textureGrad(ms_rock_map, uvs[first], dxs[first], dys[first]) * w1
		+ textureGrad(ms_rock_map, uvs[second], dxs[second], dys[second]) * w2;
	vec3 lean = vec3(0.0);
	if (bump > 0.0) {
		vec2 s1 = ms_unpack(textureGrad(ms_normal_map, uvs[first], dxs[first], dys[first]).rg, MS_ROCK_BUMP).xy;
		vec2 s2 = ms_unpack(textureGrad(ms_normal_map, uvs[second], dxs[second], dys[second]).rg, MS_ROCK_BUMP).xy;
		lean = (ms_bump(s1, along_u[first], up_v[first], turn) * w1 + ms_bump(s2, along_u[second], up_v[second], turn) * w2) * bump;
	}
	bumped = normalize(n + lean);
	return c;
}

vec3 ms_rock_colour(vec3 picture, vec2 xz, float h, float slope, float ridge) {
	vec3 grey = mix(vec3(ms_luma(picture)), picture, 0.18);
	float patches = texture(noise_map, xz / 97.0).g;
	vec4 own = region_rock(xz);
	vec3 tone = mix(own.rgb, region_high(own.rgb), smoothstep(0.35, 0.85, patches) * 0.6);
	vec3 c = grey / 0.30 * tone * 1.08;
	return c * ms_strata(xz, h, slope, ridge, own.a);
}

MountainPoint mountain_rock_point(vec2 xz, float h, vec3 normal, float country, float face_hint, vec4 near, vec4 far, vec3 eye,
		out bool pictured, out vec3 rock_normal) {
	MountainPoint m;
	m.land = mountain_land(country, h, near, far);
	vec3 p = vec3(xz.x, h, xz.y);
	m.facing = ms_facing(normal, m.face);
	p.y = mix(h, world_at.y, m.face);
	vec3 n = m.facing;
	float slope = length(n.xz) / max(n.y, 0.001);
	vec3 dpdx = dFdx(p);
	vec3 dpdy = dFdy(p);
	m.dxz = dpdx.xz;
	m.dyz = dpdy.xz;
	float bump_near = 1.0 - smoothstep(MS_BUMP_NEAR.x, MS_BUMP_NEAR.y, max(length(dpdx), length(dpdy)));
	if (m.land <= 0.0 && slope < MS_ROCK_GATE && m.face <= 0.0 && face_hint <= 0.0) {
		m.rock = 0.0;
		m.scree = 0.0;
		m.ridge = 0.0;
		m.gully = 0.0;
		m.rock_height = 0.5;
		m.rock_colour = ms_rock_colour(vec3(0.30), xz, h, slope, 0.0);
		m.scree_colour = srgb_in(scree_color);
		m.bumped = n;
		rock_normal = n;
		pictured = false;
		return m;
	}
	float k = ms_curvature(xz, h);
	m.ridge = smoothstep(0.08, 0.5, -k);
	m.gully = smoothstep(0.08, 0.5, k);
	vec3 fine_normal;
	vec3 broad_normal;
	vec3 proj = ms_projection(n);
	float rock_away = length(eye - world_at);
	bool relief_on = false;
#ifdef GROUND_SURFACE
#ifndef LAND_BAKE
	relief_on = ground_fine_on;
#endif
#endif
	vec3 seen = rock_parallax(p, proj, (eye - world_at) / max(rock_away, 0.001), ms_rock_map, MS_ROCK_TILE, MS_ROCK_RELIEF, vec2(0.906, 0.423), true,
		relief_on ? rock_parallax_share(rock_away) : 0.0, relief_on ? rock_parallax_steps(rock_away) : 0);
	vec4 rock_fine = ms_rock_triplanar(seen, n, proj, dpdx, dpdy, MS_ROCK_TILE, vec2(0.906, 0.423), vec2(0.0), bump_near, fine_normal);
	vec4 rock_broad = ms_rock_triplanar(seen, n, proj, dpdx, dpdy, MS_ROCK_TILE_BROAD, vec2(0.5, 0.866), vec2(0.31, 0.47), bump_near,
		broad_normal);
	float scales = mix(0.15, 0.4, smoothstep(0.2, 0.8, texture(noise_map, xz / 89.0 + vec2(0.53, 0.07)).r));
	vec4 rock = mix(rock_fine, rock_broad, scales);
	rock_normal = normalize(mix(fine_normal, broad_normal, scales * 0.6));
	m.rock_height = rock.a;
	m.rock_colour = ms_rock_colour(rock.rgb, xz, p.y, slope, m.ridge);
	float crevice = 1.0 - smoothstep(0.1, 0.42, rock.a);
	vec4 crack_noise = texture(noise_map, xz / 43.0 + vec2(0.29, 0.61));
	float crack = smoothstep(0.86, 0.95, crack_noise.b) * smoothstep(0.35, 0.6, texture(noise_map, xz / 157.0 + vec2(0.71, 0.13)).r)
		* (1.0 - m.face);
	m.rock_colour *= (1.0 - 0.25 * crevice) * (1.0 - 0.16 * m.gully) * (1.0 + 0.06 * m.ridge) * (1.0 - 0.38 * crack);
	m.rock_colour = soft_face(m.rock_colour, xz, p.y, max(m.face, smoothstep(0.6, 1.0, slope)));
	vec2 band = mix(MS_ROCK_SLOPE_LAND, MS_ROCK_SLOPE_MOUNTAIN, m.land);
	float wander = (near.g - 0.5) * 0.3 + (texture(noise_map, xz / 9.0 + vec2(0.17, 0.63)).r - 0.5) * 0.16;
	float rock_reach = slope + wander + (rock.a - 0.5) * 0.35 + m.ridge * 0.22 * m.land - m.gully * 0.12;
	float high = smoothstep(rock_line, rock_line + 50.0, h + (far.r - 0.5) * 40.0) * m.land;
	rock_reach += high * 0.25;
	m.rock = smoothstep(band.x, band.y, rock_reach);
	float knots = texture(noise_map, xz / 110.0 + vec2(0.83, 0.29)).r * 0.55 + texture(noise_map, xz / 37.0 + vec2(0.07, 0.51)).b * 0.45;
	float outcrop = smoothstep(0.64, 0.74, knots + m.ridge * 0.2 + (rock.a - 0.5) * 0.3 - m.gully * 0.2)
		* smoothstep(0.18, 0.35, slope) * m.land;
	m.rock = max(m.rock, outcrop);
	m.rock = max(m.rock, m.face * smoothstep(1.0, 1.6, slope));
	m.scree = 0.0;
	m.scree_colour = srgb_in(scree_color);
	m.bumped = normalize(mix(n, rock_normal, m.rock));
	pictured = true;
	return m;
}

float ms_valley_floor(vec2 xz) {
	float lowest = 1e6;
	float sum = 0.0;
	for (int k = 0; k < 4; k++) {
		float a = float(k) * 1.5708 + 0.39;
		vec2 d = vec2(cos(a), sin(a));
		float near_ring = world_height_at(xz + d * 100.0);
		float far_ring = world_height_at(xz + vec2(-d.y, d.x) * 0.92 * 230.0);
		lowest = min(lowest, min(near_ring, far_ring));
		sum += near_ring + far_ring;
	}
	return mix(lowest, sum / 8.0, 0.33);
}

float mountain_snow_share(vec2 xz, float h, vec3 normal_in, MountainPoint m, vec4 near, vec4 far, inout vec3 bumped) {
	vec3 normal = m.facing;
	float slope = length(normal.xz) / max(normal.y, 0.001);
	float north = clamp(-normal.z / max(length(normal.xz), 0.001), -1.0, 1.0) * min(slope / 0.3, 1.0);
	float flat_ground = 1.0 - smoothstep(0.05, 0.35, slope);
	float sharp = m.ridge * smoothstep(0.45, 0.95, slope);
	float lie = clamp(8.0 * north + 7.0 * flat_ground + 12.0 * m.gully - 20.0 * sharp, -MS_SNOW_LIE_MOST, MS_SNOW_LIE_MOST);
	float range = smoothstep(MS_RANGE_PROMINENCE.x, MS_RANGE_PROMINENCE.y, h - ms_valley_floor(xz))
		* smoothstep(rock_line + MS_RANGE_FROM.x, rock_line + MS_RANGE_FROM.y, h + (far.g - 0.5) * 20.0) * m.land;
	float line = h + (far.r - 0.5) * 30.0 + (near.a - 0.5) * 8.0 + lie + MS_RANGE_DROP * range;
	float lies = smoothstep(snow_line - 8.0, snow_line + 8.0, line);
	float above = smoothstep(snow_line + 5.0, snow_line + 70.0, line);
	float ledges = smoothstep(0.5, 0.68, texture(noise_map, xz / 21.0 + vec2(0.23, 0.67)).r * 0.6 + (1.0 - m.rock_height) * 0.4)
		* range * smoothstep(0.6, 1.0, slope);
	float steeper = 0.45 * above + 0.4 * range;
	float hold = 1.0 - smoothstep(0.6 + steeper, 1.1 + steeper,
		slope + (m.rock_height - 0.45) * 0.7 + sharp * 0.3 - m.gully * (0.45 + 0.8 * range) - ledges * 1.3);
	float snow = clamp(lies * hold * 1.6 - (m.rock_height - 0.5) * m.rock * 0.8, 0.0, 1.0);
	snow = smoothstep(0.15, 0.6, snow);
	vec3 t = ms_unpack(textureGrad(ms_snow_map, xz / MS_SNOW_TILE, m.dxz / MS_SNOW_TILE, m.dyz / MS_SNOW_TILE).rg, MS_SNOW_BUMP);
	vec3 snow_normal = normalize(vec3(t.x, 0.0, -t.y) + normal * t.z);
	bumped = normalize(mix(bumped, snow_normal, snow));
	return snow;
}

vec3 mountain_snow_colour(vec2 xz, vec3 normal, MountainPoint m) {
	float north = clamp(-normal.z, 0.0, 1.0);
	vec3 c = mix(srgb_in(snow_color), vec3(0.74, 0.78, 0.84), north * 0.55 + m.gully * 0.2);
	return c * mix(0.94, 1.03, textureGrad(ms_snow_map, xz / MS_SNOW_TILE, m.dxz / MS_SNOW_TILE, m.dyz / MS_SNOW_TILE).b);
}

float cover_hold(vec3 normal, MountainPoint m) {
	float cover_slope = length(normal.xz) / max(normal.y, 0.001);
	return 1.0 - smoothstep(0.5, 0.95, cover_slope + (m.rock_height - 0.45) * 0.6 * m.rock + m.ridge * 0.2 - m.gully * 0.2);
}

#endif
#endif
