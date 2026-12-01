// Parallax occlusion with offset limiting for rock (the user, 2026-11-24): the cave shell's rock, the mountains' faces and stone walls. The ray from the eye is
// marched through the picture's height, near the camera only, and every read of the picture is taken where it lands. Offset limiting: the shift is the view's
// slant along the surface, not divided by how steeply the surface is seen, so at a grazing look it stays short and the picture does not swim or smear.
// No silhouettes: the outline is the real geometry's. The same march as the roads' (road_stones_march()).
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

// World point `p` moved to where the eye's ray meets the height in `map`'s alpha, along the surface of normal `n`; `to_eye` a unit vector, `depth` in units.
vec3 rock_parallax(vec3 p, vec3 n, vec3 to_eye, sampler2D map, float tile, float depth, vec2 turn, bool turned, float share, int steps) {
	float lod = clamp(log2(max(length(fwidth(p)), 1e-4) / tile * 1024.0), 0.0, 8.0);
	if (steps <= 0 || share <= 0.0) {
		return p;
	}
	vec3 a = abs(n);
	int axis = a.x >= a.y && a.x >= a.z ? 0 : (a.y >= a.z ? 1 : 2);
	vec3 side = vec3(n.x < 0.0 ? -1.0 : 1.0, n.y < 0.0 ? -1.0 : 1.0, n.z < 0.0 ? -1.0 : 1.0);
	// Weaker where two projections hand over, so that no seam shows.
	float most = max(a.x, max(a.y, a.z));
	vec3 shift = -(to_eye - n * dot(to_eye, n)) * depth * share * smoothstep(0.6, 0.8, most);
	float count = float(steps);
	float last_gap = 0.0;
	float last_t = 0.0;
	for (int i = 1; i <= steps; i++) {
		float t = float(i) / count;
		float height = textureLod(map, rock_parallax_uv(p + shift * t, axis, side, tile, turn, turned), lod).a;
		float gap = t - (1.0 - height);
		if (gap >= 0.0) {
			return p + shift * mix(last_t, t, clamp(last_gap / min(last_gap - gap, -1e-5) * -1.0, 0.0, 1.0));
		}
		last_gap = gap;
		last_t = t;
	}
	return p + shift;
}

// rock_parallax() on the plain projection of the shell (not turned), its height in slice `layer` of a texture array (the cave shell's
// surfaces, FEAT.453).
vec3 rock_parallax_layer(vec3 p, vec3 n, vec3 to_eye, sampler2DArray map, float layer, float tile, float depth, float share, int steps) {
	float lod = clamp(log2(max(length(fwidth(p)), 1e-4) / tile * 1024.0), 0.0, 8.0);
	if (steps <= 0 || share <= 0.0) {
		return p;
	}
	vec3 a = abs(n);
	int axis = a.x >= a.y && a.x >= a.z ? 0 : (a.y >= a.z ? 1 : 2);
	float most = max(a.x, max(a.y, a.z));
	vec3 shift = -(to_eye - n * dot(to_eye, n)) * depth * share * smoothstep(0.6, 0.8, most);
	float count = float(steps);
	float last_gap = 0.0;
	float last_t = 0.0;
	for (int i = 1; i <= steps; i++) {
		float t = float(i) / count;
		float height = textureLod(map, vec3(rock_parallax_uv(p + shift * t, axis, vec3(1.0), tile, vec2(1.0, 0.0), false), layer), lod).a;
		float gap = t - (1.0 - height);
		if (gap >= 0.0) {
			return p + shift * mix(last_t, t, clamp(last_gap / min(last_gap - gap, -1e-5) * -1.0, 0.0, 1.0));
		}
		last_gap = gap;
		last_t = t;
	}
	return p + shift;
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
	float last_gap = 0.0;
	float last_t = 0.0;
	for (int i = 1; i <= steps; i++) {
		float t = float(i) / count;
		float height = clamp(dot(textureLod(map, uv + shift * t, lod).rgb, vec3(0.2126, 0.7152, 0.0722)) * 1.6, 0.0, 1.0);
		float gap = t - (1.0 - height);
		if (gap >= 0.0) {
			return uv + shift * mix(last_t, t, clamp(last_gap / min(last_gap - gap, -1e-5) * -1.0, 0.0, 1.0));
		}
		last_gap = gap;
		last_t = t;
	}
	return uv + shift;
}

#endif
