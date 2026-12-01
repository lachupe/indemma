// What lies on and along a road besides its surface (the land cover track's "roads and trails" step 2): water standing in a wet way's ruts
// and low spots, and a made road's kerb of edge stones. Drawn from the bits the bake already writes (cover.bin's region texel: the road's
// surface and condition, CoverMix.road_surface, road_condition; road_surface.gdshaderinc draws the surface itself), nothing new baked.
//
//   the pools   a mud road stands in puddles, a rutted or ruined one in a few, in the ruts first and in the low spots (fixed noise of the
//               place: they never move), with ragged edges; the earth round them darker and wet. A marsh's land and the paint's wet
//               (a room by the water) add some to any unpaved way. Drawn into the colour as dark still water (road_pools_lay()); the sky
//               it reflects is view-dependent and laid live (road_pool_sheen()): the land bake carries the pools' share as flat water
//               (its pass 1 b, with the sea's), read back where the bake's road is (world_terrain.gdshader).
//   the kerb    paving, setts and white stone that the bake calls kept or worn have a row of edge stones along both edges, a little
//               lighter dressed stone with dark joints, raised (a normal, no geometry); a ruined, overgrown or broken way's kerb has
//               stones missing and grass over it. Along the way by the field's own gradient (road_across()), so the joints stand across it.
// Both fade by the pixel's size, so far off a kerb is a pale line and the pools a few dark patches. Without Fine ground (the laptop's
// preset) both are the land bake's as drawn here; Compatibility has the same, its flat colours.
//
// Included by world_terrain.gdshader after road_surface.gdshaderinc (road_row(), road_layer_base(), RoadLand).
#ifndef ROAD_WEAR_INCLUDED
#define ROAD_WEAR_INCLUDED

// How much of a way stands in water (x: the share of its low spots, y: how much of it the ruts hold) and how wet its earth is (z), by its
// surface and condition. Only what the words say is wet (mud) stands in many; ruts and a ruined way's potholes hold a few.
vec3 road_wet_of(int surface, int condition) {
	vec3 w = vec3(0.0);
	if (surface == COVER_ROAD_MUD) {
		w = vec3(0.45, 0.6, 0.55);
	} else if (surface == COVER_ROAD_RUTTED) {
		w = vec3(0.0, 0.35, 0.3);
	} else if (surface == COVER_ROAD_DIRT || surface == COVER_ROAD_GRASSY) {
		w = vec3(0.0, 0.0, 0.0);
	} else if (surface == COVER_ROAD_BROKEN) {
		w = vec3(0.08, 0.0, 0.15);
	}
	if (condition == COVER_ROAD_RUINED && surface != COVER_ROAD_SAND) {
		// potholes
		w += vec3(0.12, 0.15, 0.15);
	} else if (condition == COVER_ROAD_KEPT) {
		w *= 0.5;
	}
	w.x = min(w.x, 0.5);
	return w;
}

// The pools of one road at a point: x how much of the point stands in water, y how wet its earth is. `u` the point's distance from the
// way's middle in half widths, `tu` from the middle of its own road (its ruts' gauge), `hw` the half width (units), `ruts_on` the ruts'
// strength there, `wet_more` what the land adds (a marsh's mud, the paint's wet).
vec2 road_pools_one(vec2 xz, float u, float tu, float hw, float ruts_on, int surface, int condition, float wet_more, float pixel,
		out vec2 dip) {
	dip = vec2(0.0);
	vec3 w = road_wet_of(surface, condition);
	bool paved = road_row(surface, 12) > 0.5;
	if (!paved && surface != COVER_ROAD_SAND) {
		w += vec3(0.2, 0.25, 0.4) * clamp(wet_more, 0.0, 1.0);
	}
	if (w.x + w.y <= 0.0 || u > 1.1) {
		return vec2(0.0, w.z * (1.0 - smoothstep(0.9, 1.4, u)));
	}
	vec4 nA = texture(noise_map, xz / 11.0);
	vec4 nB = texture(noise_map, xz / 3.3 + vec2(0.23, 0.57));
	vec4 nC = texture(noise_map, xz / 0.85 + vec2(0.61, 0.17));
	vec4 nE = texture(noise_map, xz / 0.37 + vec2(0.11, 0.83));
	// the low spots: patches of a unit or two, their edges ragged by the finer noise
	float low = nB.b * 0.62 + nA.r * 0.2 + nC.g * 0.13 + nE.r * 0.05;
	// the ruts as road_paint_one() lays them (the same gauge), holding water in stretches along them
	int ruts = int(road_row(surface, 9) + 0.5);
	float rut = 0.0;
	if (ruts > 0) {
		float gauge = 0.42 + (nA.g - 0.5) * 0.08;
		float rut_w = ruts == 2 ? 0.17 : 0.12;
		rut = (1.0 - smoothstep(rut_w * 0.3, rut_w * 0.9, abs(tu - gauge))) * ruts_on;
	}
	float in_road = 1.0 - smoothstep(0.75, 1.0, u + (nC.r - 0.5) * 0.2);
	// over the thresholds the shares give: the noises' quantiles (low: median 0.54, 0.61 a quarter above, 0.76 one in a hundred), so
	// a share of 0.5 stands about a quarter of the way in water, 0.25 a tenth
	float stand = max(w.x > 0.0 ? low - mix(0.76, 0.46, w.x) : -1.0,
		w.y > 0.0 ? (nB.a * 0.55 + nC.b * 0.3 + nE.g * 0.15) * rut - mix(0.74, 0.47, w.y) : -1.0);
	float edge = max(pixel * 1.5, 0.015);
	// (a pool is a unit or so: past a texel or pixel of a sixth of that it is left to the wet earth, no grey sheet from afar)
	float pool = smoothstep(-edge * 2.0, edge * 2.0, stand) * in_road * (1.0 - smoothstep(0.06, 0.18, pixel));
	// the wet earth round each pool and over a wet way
	float damp = max(smoothstep(-0.12, 0.0, stand) * 0.7, w.z * (1.0 - smoothstep(0.9, 1.4, u)));
	// the dip a low-spot pool lies in: its bank slopes down into it (the low noise's gradient, its two broad terms), the water itself level
	float bank = smoothstep(-0.16, -0.03, stand) * (1.0 - pool) * in_road * (1.0 - smoothstep(0.04, 0.2, pixel));
	if (w.x > 0.0 && bank > 0.001) {
		float e = 0.08;
		float lx = texture(noise_map, (xz + vec2(e, 0.0)) / 3.3 + vec2(0.23, 0.57)).b * 0.62 + texture(noise_map, (xz + vec2(e, 0.0)) / 11.0).r * 0.2;
		float lz = texture(noise_map, (xz + vec2(0.0, e)) / 3.3 + vec2(0.23, 0.57)).b * 0.62 + texture(noise_map, (xz + vec2(0.0, e)) / 11.0).r * 0.2;
		float l0 = nB.b * 0.62 + nA.r * 0.2;
		dip = vec2(lx - l0, lz - l0) / e * 0.35 * bank;
	}
	return vec2(pool, max(damp, pool));
}

// road_pools_one() with the cell beside's road blended in (cover.road_b), as road_paint() blends the surfaces; a way with no surface from the
// bake is `fallback` and worn.
vec2 road_pools(vec2 xz, float d, float track_d, float hw, float ruts_on, CoverMix cover, int fallback, float wet_more, float pixel,
		out vec3 dip_bump) {
	float half_width = max(hw, 0.3);
	float u = d / half_width;
	float tu = track_d / half_width;
	int s = cover.road_surface > 0 ? cover.road_surface : fallback;
	int c = cover.road_surface > 0 ? cover.road_condition : COVER_ROAD_WORN;
	vec2 dip;
	vec2 here = road_pools_one(xz, u, tu, half_width, ruts_on, s, c, wet_more, pixel, dip);
	if (cover.road_b > 0.001) {
		int sb = cover.road_surface_b > 0 ? cover.road_surface_b : fallback;
		int cb = cover.road_surface_b > 0 ? cover.road_condition_b : COVER_ROAD_WORN;
		vec2 dip_b;
		here = mix(here, road_pools_one(xz, u, tu, half_width, ruts_on, sb, cb, wet_more, pixel, dip_b), cover.road_b);
		dip = mix(dip, dip_b, cover.road_b);
	}
	dip_bump = vec3(dip.x, 0.0, dip.y);
	return here;
}

// The pools laid on a road's colour `c`: the wet earth darker and a little richer, the standing water dark and still (the sky it shows is
// road_pool_sheen()'s, live), its rim the darkest. `ref` the local ground's light (GroundPoint.light).
vec3 road_pools_lay(vec3 c, vec2 pools, float ref) {
	if (pools.y <= 0.0) {
		return c;
	}
	vec3 wet = c * vec3(0.8, 0.77, 0.74);
	c = mix(c, wet, pools.y * 0.75);
	vec3 water = vec3(0.13, 0.15, 0.18) * clamp(ref / 0.35, 0.7, 1.4);
	float rim = smoothstep(0.0, 0.3, pools.x) * (1.0 - smoothstep(0.3, 0.75, pools.x));
	c *= 1.0 - rim * 0.4;
	return mix(c, water, pools.x);
}

// The sky a pool shows, by the angle it is seen at (view-dependent, so live, after the bake): a pale grey-blue, more at a low angle.
// `pool` its share, `to_eye` the unit way to the camera.
const vec3 ROAD_POOL_SKY = vec3(0.6, 0.67, 0.76);
vec3 road_pool_sheen(vec3 c, float pool, vec3 to_eye) {
	if (pool <= 0.001) {
		return c;
	}
	float facing = clamp(to_eye.y, 0.0, 1.0);
	float fresnel = mix(0.5, 0.95, pow(1.0 - facing, 3.0));
	return mix(c, ROAD_POOL_SKY, pool * fresnel);
}

// The unit way across a road at a point (out from its middle line): the field `d`'s gradient over the ground, from the pixel's derivatives.
vec2 road_across(float d, vec2 xz) {
	vec2 dx = dFdx(xz);
	vec2 dy = dFdy(xz);
	float ddx = dFdx(d);
	float ddy = dFdy(d);
	float det = dx.x * dy.y - dx.y * dy.x;
	if (abs(det) < 1e-14) {
		return vec2(0.0);
	}
	vec2 g = vec2(ddx * dy.y - dx.y * ddy, dx.x * ddy - dy.x * ddx) / det;
	float l = length(g);
	return l > 1e-6 ? g / l : vec2(0.0);
}

// How much of a kerb a road has (0 none): a paved way's (COVER_ROAD_TABLE's paved column: flags, setts, fieldstones, white stone), more
// where kept, broken paving's patchy.
float road_kerb_of(int surface, int condition) {
	if (road_row(surface, 12) < 0.5) {
		return 0.0;
	}
	float k = condition == COVER_ROAD_KEPT ? 1.0 : (condition == COVER_ROAD_WORN ? 0.92 : (condition == COVER_ROAD_OVERGROWN ? 0.6 : 0.5));
	// broken paving: a kerb only where the way is kept or worn, half its stones gone
	return surface == COVER_ROAD_BROKEN ? (condition <= COVER_ROAD_WORN ? 0.5 : 0.0) : k;
}

// The kerb's width (units) and its stones' mean length; the narrowest way (half width, units) that has one.
const vec2 ROAD_KERB_SIZE = vec2(0.24, 0.62);
const float ROAD_KERB_MIN_HALF = 0.9;

// One road's kerb at a point: rgb its colour, a how much of the point it is. `d` from the way's middle (units), `hw` the half width,
// `across` the unit way out (road_across()), `ground` the land's colour there (for the grass over a neglected one), `ref` the local ground's
// light. `bump` what it adds to the land's normal (x east, z south).
vec4 road_kerb_one(vec2 xz, float d, float hw, vec2 across, int surface, int condition, vec3 ground, float ref, float pixel, out vec3 bump) {
	bump = vec3(0.0);
	float have = road_kerb_of(surface, condition);
	float half_width = max(hw, 0.3);
	float kw = ROAD_KERB_SIZE.x;
	// (a footpath-wide way has none)
	if (have <= 0.0 || hw < ROAD_KERB_MIN_HALF || d < half_width - kw || d > half_width + kw * 2.0 || pixel > kw * 2.5) {
		return vec4(0.0);
	}
	// the paving's own edge as road_paint_one() wanders it (the same noise), so the kerb runs along it
	vec4 nA = texture(noise_map, xz / 11.0);
	vec4 nB = texture(noise_map, xz / 3.3);
	vec4 nC = texture(noise_map, xz / 0.85);
	float wander = road_row(surface, 5) * road_condition_row(condition, 1);
	float edge_d = half_width * (1.0 - ((nB.r - 0.5) * 0.7 + (nA.g - 0.5) * 0.5) * wander);
	float v = (d - edge_d + 0.02) / kw;
	float aa = max(pixel / kw, 0.02);
	float band = smoothstep(-aa, aa, v) * (1.0 - smoothstep(1.0 - aa, 1.0 + aa, v));
	if (band <= 0.0) {
		return vec4(0.0);
	}
	// the stones along it: by the way along (across turned), from the 16-unit cell's middle so the numbers stay small
	vec2 along_dir = vec2(-across.y, across.x);
	vec2 cell = floor(xz / 16.0);
	vec2 r = xz - (cell + 0.5) * 16.0;
	float along = dot(r, along_dir);
	float side = sign(dot(r, across) + 1e-4);
	float row_h = cell_hash(ivec2(cell) * ivec2(3, 7) + ivec2(side > 0.0 ? 1 : 0, 0));
	float len = ROAD_KERB_SIZE.y * mix(0.85, 1.2, row_h);
	float k = floor(along / len);
	ivec2 id = ivec2(int(k) + int(cell.x) * 131, int(cell.y) * 71 + (side > 0.0 ? 17 : 0));
	float h0 = cell_hash(id);
	float h1 = cell_hash(id + ivec2(911, 37));
	float p = (along - (k + 0.5) * len) / len;      // -0.5..0.5 along the stone
	float joint_w = 0.025 / len;
	float joint = 1.0 - smoothstep(0.5 - joint_w - aa * kw / len, 0.5 - joint_w * 0.3, abs(p));
	// a stone missing (a ruined, overgrown or broken way's), and grass over some of the rest
	float missing = step(h1, 1.0 - have);
	float grass = (1.0 - have) * smoothstep(0.45, 0.7, nC.r * 0.6 + nB.a * 0.4);
	// the joints only where the way runs straight enough for them to stand across it (at a junction's inner corner the field's
	// gradient turns within a stone, and they fanned out as steps)
	float turn = length(fwidth(across)) / max(pixel, 1e-5);
	float stones_far = max(smoothstep(len * 0.3, len * 0.8, pixel), smoothstep(0.4, 1.2, turn));
	joint = mix(joint, 1.0, stones_far);
	missing = mix(missing, 1.0 - have, stones_far);
	// the stone: dressed, a little lighter than the paving, each its own shade; its arrises rounded (the top's light, the normal's slope)
	int layer = surface == COVER_ROAD_WHITE_STONE ? COVER_LAYER_ELVEN_PAVING : COVER_LAYER_GRANITE;
	vec3 stone = road_layer_base(layer, max(ref, 0.02), 0.84, 1.0) * mix(0.9, 1.1, h0) * mix(0.95, 1.04, nC.a);
	float top = smoothstep(0.0, 0.22, v) * (1.0 - smoothstep(0.78, 1.0, v));
	vec3 c = stone * mix(0.82, 1.04, top);
	c = mix(c * 0.55, c, joint);
	c = mix(c, ground * vec3(0.97, 1.0, 0.95), grass);
	float a = band * (1.0 - missing) * (1.0 - smoothstep(kw * 1.2, kw * 2.5, pixel)) * mix(1.0, 0.7, stones_far);
	// the relief: up from the road's side, down to the verge's, by the arris (units of rise over the kerb's width)
	float slope_v = (road_dsmooth(0.0, 0.22, v) - road_dsmooth(0.78, 1.0, v)) * 0.06 / kw;
	vec2 tilt = -across * slope_v * (1.0 - stones_far) * (1.0 - grass);
	bump = vec3(tilt.x, 0.0, tilt.y) * a;
	return vec4(c, a);
}

// A road's kerb as road_kerb_one() draws it, the cell beside's blended in (cover.road_b). A way with no surface from the bake has none.
vec4 road_kerb(vec2 xz, float d, float hw, vec2 across, CoverMix cover, vec3 ground, float ref, float pixel, out vec3 bump) {
	vec4 here = road_kerb_one(xz, d, hw, across, cover.road_surface, cover.road_condition, ground, ref, pixel, bump);
	if (cover.road_b > 0.001) {
		vec3 bump_b;
		vec4 beside = road_kerb_one(xz, d, hw, across, cover.road_surface_b, cover.road_condition_b, ground, ref, pixel, bump_b);
		here = mix(here, beside, cover.road_b);
		bump = mix(bump, bump_b, cover.road_b);
	}
	return here;
}

#endif
