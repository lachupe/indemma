// Parallax occlusion with offset limiting for rock (the user, 2026-11-24): the cave shell's rock, the mountains' faces and stone walls. The ray from the eye is
// marched through the picture's height, near the camera only, and every read of the picture is taken where it lands. Offset limiting: the shift is the view's
// slant along the surface, not divided by how steeply the surface is seen, so at a grazing look it stays short and the picture does not swim or smear.
// No silhouettes: the outline is the real geometry's.
#ifndef ROCK_PARALLAX_INCLUDED
#define ROCK_PARALLAX_INCLUDED

// How far from the camera it marches its full steps, and where it has faded out.
const vec2 ROCK_PARALLAX_REACH = vec2(10.0, 26.0);

float rock_parallax_share(float away) {
	return 1.0 - smoothstep(ROCK_PARALLAX_REACH.x, ROCK_PARALLAX_REACH.y, away);
}

int rock_parallax_steps(float away) {
	return away < ROCK_PARALLAX_REACH.x ? 14 : (away < ROCK_PARALLAX_REACH.y ? 8 : 0);
}

// The picture's uv of world point `q` on the projection `axis` (0 x, 1 y, 2 z). `turned`: the mountains' (ms_rock_triplanar()), else the plain one of the shell.
vec2 rock_parallax_uv(vec3 q, int axis, vec3 side, float tile, vec2 turn, bool turned) {
	if (!turned) {
		return axis == 0 ? q.zy / tile : (axis == 1 ? q.xz / tile : q.xy / tile);
	}
	mat2 r = mat2(vec2(turn.x, turn.y), vec2(-turn.y, turn.x));
	if (axis == 0) {
		return r * (vec2(-q.z * side.x, -q.y) / tile);
	}
	return axis == 1 ? r * (vec2(q.x * side.y, q.z) / tile) + vec2(0.37, 0.11) : r * (vec2(q.x * side.z, -q.y) / tile) + vec2(0.61, 0.23);
}

// Where between two march samples the ray meets the height: the gap below is negative before the hit and not after it.
float rock_parallax_hit(float last_t, float t, float last_gap, float gap) {
	return mix(last_t, t, last_gap / (last_gap - gap));
}

struct RockMarch {
	vec3 shift;
	vec3 side;
	int first;
	int second;
	float part;
	float lod;
};

// One march for all three projections: the height is that of the two that weigh most, so nothing jumps where one hands over to the next.
// The picture's mip is no finer than two march steps apart, or the straight line between two samples misses what lies between.
RockMarch rock_parallax_march(vec3 p, vec3 n, vec3 to_eye, float tile, float depth, float share, int steps) {
	vec3 a = pow(abs(n), vec3(4.0));
	float least = min(a.x, min(a.y, a.z));
	int first = a.x >= a.y && a.x >= a.z ? 0 : (a.y >= a.z ? 1 : 2);
	int last = a.x < a.y && a.x < a.z ? 0 : (a.y < a.z ? 1 : 2);
	int second = 3 - first - last;
	float heavy = a[first] - least;
	float other = a[second] - least;
	RockMarch m;
	m.shift = -(to_eye - n * dot(to_eye, n)) * depth * share;
	m.side = vec3(n.x < 0.0 ? -1.0 : 1.0, n.y < 0.0 ? -1.0 : 1.0, n.z < 0.0 ? -1.0 : 1.0);
	m.first = first;
	m.second = second;
	m.part = other / max(heavy + other, 0.000001);
	float apart = length(m.shift) / float(max(steps, 1));
	m.lod = clamp(log2(max(max(length(fwidth(p)), apart * 2.0), 0.0001) / tile * 1024.0), 0.0, 8.0);
	return m;
}

// World point `p` moved to where the eye's ray meets the height in `map`'s alpha, along the surface of normal `n`; `to_eye` a unit vector, `depth` in units.
float rock_parallax_height(sampler2D map, vec3 q, RockMarch m, float tile, vec2 turn, bool turned) {
	float height = textureLod(map, rock_parallax_uv(q, m.first, m.side, tile, turn, turned), m.lod).a;
	if (m.part > 0.0) {
		height = mix(height, textureLod(map, rock_parallax_uv(q, m.second, m.side, tile, turn, turned), m.lod).a, m.part);
	}
	return height;
}

vec3 rock_parallax(vec3 p, vec3 n, vec3 to_eye, sampler2D map, float tile, float depth, vec2 turn, bool turned, float share, int steps) {
	RockMarch m = rock_parallax_march(p, n, to_eye, tile, depth, share, steps);
	if (steps <= 0 || share <= 0.0) {
		return p;
	}
	float count = float(steps);
	float last_gap = rock_parallax_height(map, p, m, tile, turn, turned) - 1.0;
	float last_t = 0.0;
	if (last_gap >= 0.0) {
		return p;
	}
	for (int i = 1; i <= steps; i++) {
		float t = float(i) / count;
		float gap = t - (1.0 - rock_parallax_height(map, p + m.shift * t, m, tile, turn, turned));
		if (gap >= 0.0) {
			return p + m.shift * rock_parallax_hit(last_t, t, last_gap, gap);
		}
		last_gap = gap;
		last_t = t;
	}
	return p + m.shift;
}

float rock_parallax_layer_height(sampler2DArray map, float layer, vec3 q, RockMarch m, float tile, vec2 turn, bool turned) {
	float height = textureLod(map, vec3(rock_parallax_uv(q, m.first, m.side, tile, turn, turned), layer), m.lod).a;
	if (m.part > 0.0) {
		height = mix(height, textureLod(map, vec3(rock_parallax_uv(q, m.second, m.side, tile, turn, turned), layer), m.lod).a, m.part);
	}
	return height;
}

vec3 rock_parallax_layer(vec3 p, vec3 n, vec3 to_eye, sampler2DArray map, float layer, float tile, float depth, vec2 turn, bool turned, float share, int steps) {
	RockMarch m = rock_parallax_march(p, n, to_eye, tile, depth, share, steps);
	if (steps <= 0 || share <= 0.0) {
		return p;
	}
	float count = float(steps);
	float last_gap = rock_parallax_layer_height(map, layer, p, m, tile, turn, turned) - 1.0;
	float last_t = 0.0;
	if (last_gap >= 0.0) {
		return p;
	}
	for (int i = 1; i <= steps; i++) {
		float t = float(i) / count;
		float gap = t - (1.0 - rock_parallax_layer_height(map, layer, p + m.shift * t, m, tile, turn, turned));
		if (gap >= 0.0) {
			return p + m.shift * rock_parallax_hit(last_t, t, last_gap, gap);
		}
		last_gap = gap;
		last_t = t;
	}
	return p + m.shift;
}

// The bent normal `bent` of a bump on the surface of normal `surface`, so turned that its mirror of `to_eye` stays above that surface: a grain then
// faces the lantern at the eye wherever the surface under it does, and no black fleck shows. A normal that already does is left as it is.
vec3 rock_normal_seen(vec3 bent, vec3 surface, vec3 to_eye) {
	vec3 mirrored = 2.0 * max(dot(bent, to_eye), 0.0) * bent - to_eye;
	float under = dot(mirrored, surface);
	if (under >= 0.0 || dot(surface, to_eye) <= 0.0) {
		return bent;
	}
	return normalize(to_eye + normalize(mirrored - surface * under));
}

float rock_relief_height(sampler2D map, vec2 uv, float lod) {
	return clamp(dot(textureLod(map, uv, lod).rgb, vec3(0.2126, 0.7152, 0.0722)) * 1.6, 0.0, 1.0);
}

// The same on a piece's own uv, for a stone wall whose picture has no height: its brightness stands for it. `n` the world normal, `world` the point.
vec2 rock_relief_uv(vec2 uv, vec3 world, vec3 n, vec3 to_eye, sampler2D map, float depth, float share, int steps) {
	vec3 dp1 = dFdx(world);
	vec3 dp2 = dFdy(world);
	vec2 duv1 = dFdx(uv);
	vec2 duv2 = dFdy(uv);
	float lod = clamp(log2(max(max(length(duv1), length(duv2)), 1e-5) * 1024.0), 0.0, 8.0);
	if (steps <= 0 || share <= 0.0 || depth <= 0.0) {
		return uv;
	}
	vec3 perp2 = cross(dp2, n);
	vec3 perp1 = cross(n, dp1);
	float det = dot(dp1, perp2);
	if (abs(det) < 1e-9) {
		return uv;
	}
	vec3 along_u = (perp2 * duv1.x + perp1 * duv2.x) / det;
	vec3 along_v = (perp2 * duv1.y + perp1 * duv2.y) / det;
	vec3 slant = -(to_eye - n * dot(to_eye, n)) * depth * share;
	vec2 shift = vec2(dot(slant, along_u), dot(slant, along_v));
	float count = float(steps);
	float last_gap = rock_relief_height(map, uv, lod) - 1.0;
	float last_t = 0.0;
	if (last_gap >= 0.0) {
		return uv;
	}
	for (int i = 1; i <= steps; i++) {
		float t = float(i) / count;
		float gap = t - (1.0 - rock_relief_height(map, uv + shift * t, lod));
		if (gap >= 0.0) {
			return uv + shift * rock_parallax_hit(last_t, t, last_gap, gap);
		}
		last_gap = gap;
		last_t = t;
	}
	return uv + shift;
}

#endif
