// A road's surface on the land (FEAT.248, the land cover track's "roads and trails" step 1): a way is drawn as the ground its words say it
// is made of, meeting the land it runs through as such a road does. The bake decides the surface and the condition of each road room's cell
// (bake/road_surfaces.py, cover.bin's region texel: CoverMix.road_surface, road_condition); the way's line is the one the land drew before
// (the paint's routes, land_paint.gdshaderinc; a room's road_line roads, world_terrain.gdshader): only its look is here. The numbers are
// bake/cover_codecs.py's ROAD_ROWS and ROAD_CONDITION_ROWS (COVER_ROAD_TABLE, COVER_ROAD_CONDITION_TABLE).
//
//   the surface    its layer of the ground array at its own scale (gs_road()): packed earth (dirt, rutted, grassy), gravel, stony, sand,
//                  mud, flagstones (paved, broken), cobbles, elven paving (white stone); a wheel track's two ruts or deep ruts along the
//                  way; a grassy way's grass up the middle and beyond its tracks; broken paving's gaps of earth and weeds.
//                  An earth track (dirt, rutted, grassy) is its ruts in earth with grass up the middle and beyond them, never a sheet.
//                  Flagstones (paved, broken) and cobbles are drawn stone by stone at their real size (road_stones()), a picture only
//                  their grain; where such a way meets another surface its stones end one by one (road_stones_blend()).
//   the condition  kept clean; worn: a bare shoulder past the edge of a way with no grass of its own and a wandering edge; overgrown:
//                  grass up the middle and in from the edges; ruined: gaps of earth and weeds (in paving most) and a little bare shoulder.
//   the edge       soft on earth, sand and mud, narrow on paving; gravel and stones spill a little into the verge.
//   the land       every way wears a narrow trodden verge into the grass (paving's narrower); in sand the sand drifts over its edges, in
//                  a marsh mud lines them, in a wood leaf litter. Snow is the land's own, laid after (lay_cover()).
//   the light      held to the local ground's (GroundPoint.light): earth about as light (COVER_ROAD_LIGHT_*), stone a little darker
//                  (COVER_ROAD_STONE_LIGHT_*) with dark joints, the surface's own hue muted.
//   between cells  where the next cell's road differs (CoverMix.road_b) both are drawn and blended over a few units (road_paint()).
//   the relief     a slightly sunken core and the ruts' grooves as a normal (no geometry), the layer's own relief, stronger on paving
//                  near the camera (`near`: gs_near_share()), where the picture's height also darkens its joints.
// Compatibility has no pictures (gs_road() gives none): the same bands in the layers' flat colours.
//
// Included by world_terrain.gdshader after ground_surface.gdshaderinc (GroundPoint, gs_road()) and cover_ground.gdshaderinc (the tables,
// cover_layer_base()), before land_paint.gdshaderinc; reads its noise_map.
#ifndef ROAD_SURFACE_INCLUDED
#define ROAD_SURFACE_INCLUDED

// What the land round a road is, for how the road meets it: the forest floor's, the sand's and the mud's shares (the cover's and the
// classes'), and how much of the finest scale shows (gs_near_share()).
struct RoadLand {
	float litter;
	float sand;
	float mud;
	float near;
};

// The surface a way with no surface from the bake is drawn as, by its old kind: a town's setts, a hill path's stones, else earth.
int road_fallback(bool paving, bool stones) {
	return paving ? COVER_ROAD_SETTS : (stones ? COVER_ROAD_STONY : COVER_ROAD_DIRT);
}

float road_row(int surface, int column) {
	return cover_table(COVER_ROAD_ROW, clamp(surface, 0, COVER_ROAD_SURFACE_COUNT - 1) * COVER_ROAD_WIDTH + column);
}

float road_condition_row(int condition, int column) {
	return cover_table(COVER_ROAD_CONDITION_ROW, clamp(condition, 0, 3) * COVER_ROAD_CONDITION_WIDTH + column);
}

// A road layer's colour (linear): its picture's mean muted as the cover's grounds are (cover_layer_base()), its luminance held in a
// band (`lo`..`hi`) times `ref`, the local ground's (GroundPoint.light): earth about as light as the land round it, stone a little
// darker (COVER_ROAD_LIGHT_*, COVER_ROAD_STONE_LIGHT_*). Held to the palette grass's it drew grey paving as pale as dry ground.
vec3 road_layer_base(int layer, float ref, float lo, float hi) {
	vec3 mean = srgb_in(cover_mean(layer));
	float grey = dot(mean, COVER_LUMA);
	vec3 c = mix(vec3(grey), mean, cover_table(COVER_LAYER_ROW, clamp(layer, 0, COVER_LAYER_COUNT - 1) * COVER_LAYER_WIDTH + 3));
	float l = dot(c, COVER_LUMA);
	return c * (clamp(l, lo * ref, hi * ref) / max(l, 1e-4));
}

// The derivative of smoothstep(a, b, x) by x.
float road_dsmooth(float a, float b, float x) {
	float t = clamp((x - a) / (b - a), 0.0, 1.0);
	return 6.0 * t * (1.0 - t) / (b - a);
}

// Paving's stones, drawn rather than read from a picture (2026-11-17, the user's "big, soft, blurry blocks" at 117098 and "almost
// asphalt" at 1866): the pictures' stones were a unit long on flagstones and a tenth of one on cobbles, and the land bake's texel
// (0.03-0.06 units) blurred both. The stones are road_stones.gdshaderinc's height field (the rooms' streets draw the same), worked out
// at the point for the pixel's size (`pixel`, units), so the land bake draws them at its texel's softness and the near detail
// (gs_near_detail()) takes back exactly what that texel lost (road_stones() at the pixel over road_stones() at the texel), live and
// baked alike; without Fine ground the bake's are still stones, a little softer. Gravel and stony ways are stones too: gravel bedded in
// packed earth, rocks embedded in a stony track.
vec4 stones_noise(vec2 uv) {
	return textureLod(noise_map, uv, 0.0);
}
#include "res://src/runtime/world/shaders/road_stones.gdshaderinc"
// Drawn stones' grain: granite's picture (the flagstones' and cobbles' own pictures have stones of their own, which drew a second
// course of joints inside each stone) at this scale (units a picture), this much of it (gs_near_detail() takes back as much).
const int ROAD_STONES_GRAIN_LAYER = COVER_LAYER_GRANITE;
const float ROAD_STONES_GRAIN_SCALE = 2.2;
const float ROAD_STONES_GRAIN = 0.45;
// How much more of its lost detail other paving (its joints its picture's) takes back near (gs_near_detail()).
const float GS_PAVING_JOINTS = 1.7;

// The stones a way's surface is drawn in: round fieldstones for a paved or cobbled way (the user, 2026-11-18: "fieldstones on the
// country roads"), cut flags and setts in courses only where the bake says cut stone (COVER_ROAD_FLAGSTONES, COVER_ROAD_SETTS: a town's
// street by its floor, a way whose words name flags, setts or its builders' great road; bake/road_surfaces.py), broken paving its flags.
int road_stones_kind(int surface, int condition) {
	return surface == COVER_ROAD_PAVED || surface == COVER_ROAD_COBBLES ? ROAD_STONES_FIELD
		: surface == COVER_ROAD_FLAGSTONES || surface == COVER_ROAD_BROKEN || surface == COVER_ROAD_DWARVEN_TILES ? ROAD_STONES_FLAGS
		: surface == COVER_ROAD_SETTS ? ROAD_STONES_COBBLES
		: surface == COVER_ROAD_GRAVEL ? ROAD_STONES_GRAVEL
		: surface == COVER_ROAD_STONY ? ROAD_STONES_ROCKS : ROAD_STONES_NONE;
}

// What the condition does to the stones: x moss and grass in the joints, y a share cracked, z a share gone.
vec3 road_stone_wear(int condition) {
	return condition == COVER_ROAD_KEPT ? vec3(0.08, 0.03, 0.0)
		: condition == COVER_ROAD_WORN ? vec3(0.35, 0.12, 0.025)
		: condition == COVER_ROAD_OVERGROWN ? vec3(0.85, 0.12, 0.05) : vec3(0.55, 0.3, 0.1);
}

// A town's cut stone (COVER_ROAD_FLAGSTONES, COVER_ROAD_SETTS) where kept wears as the rooms' street floors do (STREET_STONE_WEAR).
vec3 road_surface_wear(int surface, int condition) {
	return (surface == COVER_ROAD_FLAGSTONES || surface == COVER_ROAD_SETTS || surface == COVER_ROAD_DWARVEN_TILES) && condition == COVER_ROAD_KEPT ? STREET_STONE_WEAR
		: road_stone_wear(condition);
}

vec4 road_stones(vec2 xz, int kind, int surface, int condition, float pixel, out vec2 slope) {
	return road_stones_look(xz, kind, road_surface_wear(surface, condition), pixel, slope);
}

// Parallax near the camera (road_stones_march()) by the way's condition.
vec2 road_stones_parallax(vec2 xz, int kind, int surface, int condition, float pixel, vec3 to_eye, int steps) {
	return road_stones_march(xz, kind, road_surface_wear(surface, condition), pixel, to_eye, steps);
}

// How much of a point takes the road of the cell beside (`road_b` of the cover, its surface `surface_b`; `surface` the cell's own) where
// one of the two is drawn stones and the other not: whole stones, not a ghost of paving over the earth. Each stone is laid or lifted by
// its own lot against the paving's share there, the same on both sides of the cells' line, so a paved stretch turns to earth over a few
// units stone by stone; far off (the stones gone, `pixel`) the plain blend. Otherwise `road_b` itself.
float road_stones_blend(vec2 xz, int surface, int condition, int surface_b, int condition_b, float road_b, float pixel) {
	int ka = road_stones_kind(surface, condition);
	int kb = road_stones_kind(surface_b, condition_b);
	if (road_b <= 0.0 || (ka != ROAD_STONES_NONE) == (kb != ROAD_STONES_NONE)) {
		return road_b;
	}
	int kind = ka != ROAD_STONES_NONE ? ka : kb;
	float len;
	vec2 p;
	ivec2 id = road_stone_cell(xz, kind, len, p);
	// each stone's lot, in ragged patches (the noise at its middle, about two units across) rather than salt and pepper: the patch
	// mostly, the stone's own lot a little, so the stones end in clusters with ragged edges, not as lone stones strewn over the earth
	// and its verge (roads-3, 117098: "dark stone shards beside the track")
	float patch = textureLod(noise_map, (xz - p) / 2.3 + vec2(0.71, 0.13), 0.0).g;
	float lot = clamp(mix(cell_hash(id + ivec2(9001, 4513)), smoothstep(0.25, 0.75, patch), 0.88), 0.0, 1.0);
	float paved = ka != ROAD_STONES_NONE ? 1.0 - road_b : road_b;
	float laid = 1.0 - smoothstep(paved - 0.03, paved + 0.03, lot);
	laid = mix(paved, laid, 1.0 - smoothstep(road_stone_scale(kind) * 0.2, road_stone_scale(kind) * 0.6, pixel));
	return ka != ROAD_STONES_NONE ? 1.0 - laid : laid;
}

// A road at a point: rgb the colour with the road and its verge laid over `ground` (the land's colour there), a how much of the point that
// colour takes (1 over the road and its verge, fading to 0 by the verge's end, where it is the ground's again). `d` is how far the point
// lies from the way's middle (units; the edge at `hw`, its half width), `track_d` how far from the middle of the road it lies on (ruts and
// the grass crown are laid by it; at a junction `d` is the joined roads'), `ruts_on` how strongly its ruts show there (0 where a road ends
// or meets another), `away` the unit way out from its middle line (0: no tilt to the core), `surface` and `condition` the bake's (0: none:
// `fallback`'s look), `gp` the ground surface's point, `pixel` a pixel's size (units). `bump` what it adds to the land's normal (x east,
// z south, world).
vec4 road_paint_one(vec3 ground, vec2 xz, float d, float track_d, float hw, float ruts_on, vec2 away, int surface, int condition,
		int fallback, GroundPoint gp, RoadLand land, float pixel, out vec3 bump) {
	bump = vec3(0.0);
	int s = surface > 0 ? surface : fallback;
	int cond = surface > 0 ? condition : COVER_ROAD_WORN;
	float half_width = max(hw, 0.3);
	float u = d / half_width;
	if (u > COVER_ROAD_BANDS[2] + 0.5) {
		return vec4(ground, 0.0);
	}
	int layer = int(road_row(s, 0));
	vec3 tint = vec3(road_row(s, 1), road_row(s, 2), road_row(s, 3));
	float edge = road_row(s, 4);
	float wander = road_row(s, 5);
	float spill = road_row(s, 6);
	float scale = road_row(s, 7);
	float relief = road_row(s, 8);
	int ruts = int(road_row(s, 9) + 0.5);
	float crown = road_row(s, 10);
	float gaps = road_row(s, 11);
	bool paved = road_row(s, 12) > 0.5;
	float shoulder = road_condition_row(cond, 0) * (paved ? 0.3 : 1.0);
	float wander_mul = road_condition_row(cond, 1);
	float creep = road_condition_row(cond, 2);
	float gaps_more = road_condition_row(cond, 3);
	vec4 nA = texture(noise_map, xz / 11.0);
	vec4 nB = texture(noise_map, xz / 3.3);
	vec4 nC = texture(noise_map, xz / 0.85);
	vec4 nD = texture(noise_map, xz / 1.7 + vec2(0.37, 0.61));
	// The edge, wandering (more on a worn way, less on a kept one) and soft by the surface's edge, never under a pixel.
	float ue = u + ((nB.r - 0.5) * 0.7 + (nA.g - 0.5) * 0.5) * wander * wander_mul;
	float soft = max(edge, pixel / half_width);
	float tu = track_d / half_width;
	// The surface: its layer's picture by its tint; paving's joints dark by the picture's height, more near.
	// paving's stones drawn (road_stones()): a picture only their grain
	int stones_kind = road_stones_kind(s, cond);
	// A paved way's last row ragged (roads-3): a stone here and there at the edge is gone to the verge, whole, so the edge steps
	// stone by stone rather than running as a ruled line (near only: far off the plain edge)
	float ragged = 0.0;
	if (paved && stones_kind != ROAD_STONES_NONE && ue > 0.7) {
		float len_r;
		vec2 p_r;
		ivec2 id_r = road_stone_cell(xz, stones_kind, len_r, p_r);
		ragged = step(0.55, cell_hash(id_r + ivec2(5113, 7027))) * road_stone_scale(stones_kind) / half_width
			* (1.0 - smoothstep(road_stone_scale(stones_kind) * 0.2, road_stone_scale(stones_kind) * 0.6, pixel));
	}
	float road_in = 1.0 - smoothstep(1.0 - soft, 1.0 + soft, ue + ragged);
	vec2 s_main;
	// (one call with its arguments chosen: each call is a whole copy of gs_road() in the compiled shader, FIX.572)
	bool grain = stones_kind != ROAD_STONES_NONE;
	vec4 pic = gs_road(gp, xz, grain ? ROAD_STONES_GRAIN_LAYER : layer, grain ? ROAD_STONES_GRAIN_SCALE : scale, paved, s_main);
	vec2 s_stones;
	vec4 stones = road_stones(xz, stones_kind, s, cond, pixel, s_stones);
	if (stones_kind != ROAD_STONES_NONE) {
		pic = vec4(mix(vec3(1.0), pic.rgb, ROAD_STONES_GRAIN) * stones.rgb, stones.a);
		s_main = s_main * ROAD_STONES_GRAIN;
	}
	float ref = max(gp.light, 0.02);
	bool stone = paved || s == COVER_ROAD_GRAVEL || s == COVER_ROAD_STONY;
	vec3 laid = road_layer_base(layer, ref, stone ? COVER_ROAD_STONE_LIGHT_LO : COVER_ROAD_LIGHT_LO,
		stone ? COVER_ROAD_STONE_LIGHT_HI : COVER_ROAD_LIGHT_HI) * tint * pic.rgb;
	if (s == COVER_ROAD_FLAGSTONES || s == COVER_ROAD_SETTS) {
		// a town's cut stone: the street floors' own stone and colour (street_stone_srgb(), linear here), no picture, so the land's
		// street and the rooms' floor beside it join as one
		laid = pow(street_stone_srgb(stones_kind), vec3(2.2)) * street_mottle(xz) * stones.rgb;
	} else if (s == COVER_ROAD_DWARVEN_TILES) {
		// the dwarves' road (FEAT.313): cut flags of a warm grey, paler than their indoor floors (dwarven_tiles(), terrain_body.gdshaderinc):
		// that floor's dark stone under open sky, with the flags' shaded joints, read as a black strip across the land (the user, 2026-11-23)
		laid = pow(vec3(0.60, 0.59, 0.57), vec3(2.2)) * street_mottle(xz) * mix(vec3(1.0), stones.rgb, 0.55);
	}
	if (paved && stones_kind == ROAD_STONES_NONE) {
		// the joints dark by the picture's height, plainer far off
		laid *= mix(1.0, mix(0.6, 1.08, pic.a), 0.45 + 0.5 * land.near);
	}
	vec3 earth = road_layer_base(COVER_LAYER_PACKED_EARTH, ref, COVER_ROAD_LIGHT_LO, COVER_ROAD_LIGHT_HI);
	vec3 c = laid;
	// a paved way's foot: the last stones darker with the dirt and wet the verge throws on them (roads-3)
	if (paved) {
		c *= 1.0 - 0.2 * smoothstep(0.78, 0.98, ue + ragged) * smoothstep(0.3, 0.6, nC.g * 0.6 + nB.r * 0.4 + 0.2);
	}
	// The ruts: a wheel track's two lines, or deep ruts, along the way at its gauge.
	float rut = 0.0;
	float gauge = 0.42 + (nA.g - 0.5) * 0.08;
	float rut_w = ruts == 2 ? 0.17 : 0.12;
	// (sunk into the way: the rut's floor darker, and its wall away from the relief's light in shade, so the laid colour carries the
	// depth without Fine ground; the normal below tilts its walls)
	float rut_deep = 0.0;
	if (ruts > 0) {
		rut_deep = mix(0.45, 1.0, smoothstep(0.3, 0.7, nA.b)) * ruts_on;
		rut = (1.0 - smoothstep(rut_w * 0.35, rut_w, abs(tu - gauge))) * rut_deep;
		c *= mix(vec3(1.0), ruts == 2 ? vec3(0.62, 0.6, 0.58) : vec3(0.8, 0.78, 0.76), rut);
		float wall = smoothstep(rut_w * 0.2, rut_w * 0.6, abs(tu - gauge)) * (1.0 - smoothstep(rut_w * 0.6, rut_w * 1.1, abs(tu - gauge)));
		float lit_side = dot(away * sign(tu - gauge), normalize(SLOPE_LIGHT_FROM.xz));
		c *= 1.0 - wall * rut_deep * (ruts == 2 ? 0.22 : 0.12) * smoothstep(-0.2, 0.6, -lit_side);
		// depth only (roads-3, 2026-11-18: the user likes these tracks): the rut's floor in its walls' shadow, the earth thrown up in a
		// lip outside it, and the middle between the ruts standing up -- its flanks lit towards the relief's light and shaded away, its
		// top catching the light
		float off = abs(tu - gauge);
		c *= 1.0 - (1.0 - smoothstep(0.0, rut_w * 0.45, off)) * rut_deep * (ruts == 2 ? 0.14 : 0.08);
		float lip = smoothstep(rut_w * 0.9, rut_w * 1.15, off) * (1.0 - smoothstep(rut_w * 1.3, rut_w * 2.0, off)) * step(gauge, tu);
		c *= 1.0 + lip * rut_deep * 0.07;
		float flank = smoothstep(gauge * 0.3, gauge - rut_w * 0.5, tu) * (1.0 - smoothstep(gauge - rut_w * 0.5, gauge - rut_w * 0.2, tu));
		float lit_mid = clamp(dot(away, normalize(SLOPE_LIGHT_FROM.xz)) * 1.5, -1.0, 1.0);
		c *= 1.0 + flank * ruts_on * lit_mid * (ruts == 2 ? 0.16 : 0.1);
		c *= 1.0 + (1.0 - smoothstep(0.0, gauge * 0.55, tu)) * ruts_on * (ruts == 2 ? 0.07 : 0.04);
	}
	// Gaps of earth and weeds: broken paving's own, and the ruined condition's.
	float gap_share = gaps + gaps_more * (paved ? 1.0 : 0.4);
	if (gap_share > 0.0) {
		float g = nD.r * 0.65 + nC.b * 0.35;
		if (stones_kind != ROAD_STONES_NONE) {
			// drawn stones go whole: the noise at the stone's middle (its mip 0: the middle jumps at the joints)
			vec2 m = road_stone_middle(xz, stones_kind);
			float g_stone = textureLod(noise_map, m / 1.7 + vec2(0.37, 0.61), 0.0).r * 0.65 + textureLod(noise_map, m / 0.85, 0.0).b * 0.35;
			g = mix(g, g_stone, 1.0 - smoothstep(0.05, 0.15, pixel));
		}
		float gap = smoothstep(1.0 - gap_share - 0.06, 1.0 - gap_share + 0.06, g);
		vec3 weeds = mix(earth * vec3(0.95, 0.92, 0.88) * mix(0.9, 1.1, nC.a), ground, smoothstep(0.4, 0.7, nC.g));
		c = mix(c, weeds, gap);
	}
	// Grass: up the middle (a grassy way's crown, an overgrown one's), beyond a grassy way's tracks, and in from the edges.
	float grass = 0.0;
	float crown_w = max(crown, creep * 0.7);
	if (crown_w > 0.0) {
		grass = (1.0 - smoothstep(crown_w * 0.55, crown_w, tu + (nC.r - 0.5) * 0.14))
			* smoothstep(0.3, 0.55, nC.r * 0.6 + nB.a * 0.4 + (crown > 0.0 ? 0.3 : 0.0));
	}
	if (crown > 0.0) {
		// beyond the tracks: a grassy way's whole, an earth track's broken by bare patches
		float beyond = smoothstep(gauge + rut_w * 1.5, gauge + rut_w * 2.8, tu + (nC.r - 0.5) * 0.16);
		grass = max(grass, beyond * (s == COVER_ROAD_GRASSY ? 1.0 : smoothstep(0.2, 0.5, nB.a * 0.6 + nC.g * 0.4)));
	}
	if (creep > 0.0) {
		grass = max(grass, smoothstep(1.0 - creep, 1.0 - creep * 0.3, ue + (nC.r - 0.5) * 0.3) * smoothstep(0.3, 0.6, nB.a * 0.5 + nC.r * 0.5));
	}
	// Far off (a pixel past about a fifth of a unit) the grass gives way to the earth, so a track still reads as a way from the orbit camera.
	grass *= 1.0 - 0.6 * smoothstep(0.12, 0.5, pixel);
	c = mix(c, ground * vec3(0.97, 1.0, 0.95), grass);
	// Outside the edge: a soft trodden verge into the grass beside an unpaved way, a worn way's bare shoulder, the stones a gravel or
	// stony way spills.
	float out_u = max(ue - 1.0, 0.0);
	vec3 trodden = mix(ground, earth, 0.5) * mix(0.94, 1.04, nC.a);
	vec3 outside = mix(ground, trodden, (1.0 - smoothstep(0.0, paved ? 0.15 : 0.35, out_u)) * (paved ? 0.35 : 0.3));
	if (shoulder > 0.0 && crown <= 0.0) {
		float bare = (1.0 - smoothstep(shoulder * 0.6, shoulder, out_u + (nC.r - 0.5) * 0.2)) * smoothstep(0.25, 0.5, nC.g * 0.5 + nB.g * 0.5);
		outside = mix(outside, trodden, bare);
	}
	// (loose stones past the edge where the stones are the picture's or scattered, gravel and rocks: drawn flags and setts would lie cut
	// by the spill's line)
	if (spill > 0.0 && !road_stones_in_courses(stones_kind)) {
		float lies = (1.0 - smoothstep(0.0, spill, out_u)) * smoothstep(0.55, 0.7, nC.g * 0.6 + nD.b * 0.4);
		outside = mix(outside, laid, lies);
	}
	vec3 colour = mix(outside, c, road_in);
	// The land at the edges: leaf litter in a wood, mud in a marsh, sand drifting over in the sand.
	float edges = smoothstep(0.7, 1.0, ue) * (1.0 - smoothstep(1.3, 1.9, ue));
	if (land.litter > 0.01) {
		float lt = edges * smoothstep(0.35, 0.65, nB.b * 0.6 + nC.a * 0.4) * clamp(land.litter, 0.0, 1.0);
		colour = mix(colour, cover_layer_base(COVER_LAYER_LEAF_DRIFT) * mix(0.85, 1.05, nC.r), lt * 0.8);
	}
	if (land.mud > 0.01) {
		float md = smoothstep(0.6, 0.95, ue) * (1.0 - smoothstep(1.3, 1.8, ue)) * smoothstep(0.3, 0.6, nB.g * 0.6 + nC.b * 0.4) * clamp(land.mud, 0.0, 1.0);
		colour = mix(colour, cover_layer_base(COVER_LAYER_MUD) * 0.85 * mix(0.9, 1.05, nC.a), md * 0.85);
	}
	if (land.sand > 0.01) {
		float sd = smoothstep(0.3, 0.95, ue + (nB.g - 0.5) * 0.7) * (1.0 - smoothstep(1.5, 2.2, ue)) * smoothstep(0.35, 0.6, nA.r * 0.5 + nB.b * 0.5)
			* clamp(land.sand, 0.0, 1.0);
		colour = mix(colour, road_layer_base(COVER_LAYER_SAND, ref, COVER_ROAD_LIGHT_LO, COVER_ROAD_LIGHT_HI) * 0.9 * mix(0.94, 1.04, nC.a), sd * 0.9);
	}
	// The relief: the sunken core (its rim's slope, out from the middle), the ruts' grooves, the layer's own (paving more near).
	float rise = COVER_ROAD_SINK * road_dsmooth(0.6, 1.1, ue) / half_width;
	if (ruts > 0) {
		// the ruts sink (deeper than the bake's first, which read flat), and between them the middle stands up, its grass most
		float depth = (ruts == 2 ? 0.11 : 0.06) * rut_deep;
		rise += depth * road_dsmooth(rut_w * 0.35, rut_w, abs(tu - gauge)) * sign(tu - gauge) / half_width;
		float hump = (ruts == 2 ? 0.06 : 0.035) * ruts_on * (crown > 0.0 ? 1.4 : 1.0);
		rise -= hump * road_dsmooth(gauge * 0.25, gauge - rut_w * 0.4, tu) / half_width;
	}
	vec2 tilt = -away * rise;
	float pic_relief = relief * (paved ? mix(1.0, 1.9, land.near) : 1.0) * (1.0 - grass);
	bump = (gs_bump3(s_main * pic_relief + s_stones * (1.0 - grass)) + vec3(tilt.x, 0.0, tilt.y)) * road_in;
	return vec4(colour, 1.0 - smoothstep(COVER_ROAD_BANDS[2] - 0.6, COVER_ROAD_BANDS[2], ue));
}

// A road at a point as road_paint_one() draws it, by the cover's surface and condition there (`cover`); where the cell beside carries
// another road (cover.road_b) that one's look is blended in, so a paved stretch turns to earth over a few units on a wandering line.
vec4 road_paint(vec3 ground, vec2 xz, float d, float track_d, float hw, float ruts_on, vec2 away, CoverMix cover, int fallback,
		GroundPoint gp, RoadLand land, float pixel, out vec3 bump) {
	// The road here and the one beside in ONE loop the GPU's compiler cannot unroll (its count is not known when it compiles): two calls
	// were two whole copies of road_paint_one() and its stones in the compiled shader (FIX.572: a smaller shader compiles sooner).
	vec4 here = vec4(ground, 0.0);
	bump = vec3(0.0);
	int sides = (cover.road_b > 0.001 ? 2 : 1) + int(min(pixel, 0.0));
	for (int i = 0; i < sides; i++) {
		vec3 bump_one;
		vec4 one = road_paint_one(ground, xz, d, track_d, hw, ruts_on, away, i == 0 ? cover.road_surface : cover.road_surface_b,
			i == 0 ? cover.road_condition : cover.road_condition_b, fallback, gp, land, pixel, bump_one);
		if (i == 0) {
			here = one;
			bump = bump_one;
		} else {
			float t = road_stones_blend(xz, cover.road_surface, cover.road_condition, cover.road_surface_b, cover.road_condition_b,
				cover.road_b, pixel);
			here = mix(here, one, t);
			bump = mix(bump, bump_one, t);
		}
	}
	return here;
}

#endif
