// The land cover as the bake decided it (FEAT.290; design land-cover-render-2026-11-15 sections 4-6): cover.bin, three texels a
// cell (base, accents, region: bake/cover_stage.py, bake/cover_codecs.py), read here and nowhere else. The shader decides no kind: each cell's base
// kinds A and B with A's share, its state and bloom bit, and up to four accents with their size are the bake's; here they are
// only drawn. Kinds are numbers, so the four nearest cells are read texel by texel (nearest) and their kinds' layers and tints
// blended, never the numbers. Natural grounds (FEAT.290 round 4): the cell's REGIONAL ground (the region texel: the bake's vote of the rooms
// round it) is the ground everywhere, blended smoothly between the cells; a room's own ground (the base texel), where it differs, shows only
// as a noise-edged patch round the room's middle, its size the region texel's patch class (COVER_PATCH_TABLE). All read at a point wandered
// by two turned sweeps of value noise (COVER_WARP); a side the bake marks sharp stays a step. From the travel camera the patches and the
// accents' tints fade toward the region (COVER_FADE_TABLE, by camera distance). The accents blend radially from the rooms' middles. Colour: the layer's picture carries the kind (its mean, muted:
// cover_layer_base()); a kind's tint, its state and its accents only nudge it near 1 (bake/cover_codecs.py caps them).
//
//   cover_read()     the point's mix: up to three ground layers (the 28-layer array's numbers) with weights and tints, the state's
//                    desaturation and char, the bloom share, the accents with their blended share; `hold` how much of the point
//                    a known kind covers (0 where the cover says nothing: the land's own grass there).
//                    A planted field draws rows (cover_ridge()): its crop's layer on the ridges, its tilled soil in the furrows, along the
//                    bake's row direction (the base texel's row step), straight across the field, box-filtered by the pixel's size.
//                    The road surface and condition of the wandered point's cell (the region texel's road bits, FEAT.248), for
//                    road_surface.gdshaderinc.
//   cover_flat()     the mix's colour with no picture (each layer's muted base, cover_layer_base(), by its tint): Compatibility, far.
//   cover_state()    the state (tint, desaturation, char) over the cover's own colour.
//   cover_accents()  the accents over the ground's colour (cover and land grass alike): each accent darkens or lightens its patch mask a little
//                    and grains it (marsh.py's method: a two-scale noise against the size's quantile, a seed per kind; `few`
//                    also a sure small blob in the room that names it), within the ground layers' light range (COVER_LIGHT_*),
//                    flowers at half strength outside the elf lands. The plants themselves are phase 5's.
//
// Every renderer (the sampler took the old classes' paint slot: net zero samplers on Compatibility, which draws the flat colours).
// Included by world_terrain.gdshader after its uniforms, srgb_in() and edge_wander.gdshaderinc (edge_noise()), before
// ground_surface.gdshaderinc.
#ifndef COVER_GROUND_INCLUDED
#define COVER_GROUND_INCLUDED

#include "res://src/runtime/world/shaders/cover_codecs.gdshaderinc"

uniform sampler2D world_cover : filter_nearest, repeat_disable;
uniform bool cover_on = false;

// The accent mask's noise spread, soft edge and a `few` accent's sure blob are the codecs' (COVER_NOISE_SD, COVER_MASK_EDGE, COVER_FEW_*):
// the client's near pieces (CoverPlan) draw the same mask.
const vec3 COVER_LUMA = vec3(0.2126, 0.7152, 0.0722);
// How far in from the cells' line (cells) a way still takes some of the next cell's road surface (CoverMix.road_b): about three units.
const float COVER_ROAD_BLEND = 0.2;

struct CoverMix {
	float hold;        // how much of the point a known kind covers, 0..1
	ivec3 layers;      // up to three layers of the ground array (-1 none), the heaviest first
	vec3 weights;      // their weights (summing to `hold`)
	vec3 tint0;        // their tints (the kinds' rows, by the kinds' weights)
	vec3 tint1;
	vec3 tint2;
	float bump;        // the kinds' bump strength
	vec3 state_mul;    // the state's tint, desaturation and char (STATE rows, by weight)
	float desat;
	float charred;
	float bloom;       // share of the point in an elf land
	ivec4 accents;     // up to four accent kinds (0 none)
	vec4 shares;       // their share of ground, blended over the cells (SIZE_SHARE by the cells' weights)
	vec4 few;          // 1 where the accent is a `few` named by the nearest cell (its sure blob)
	vec2 home;         // the nearest cell's middle (cell coordinates of the texture), for the blob
	float fade;        // how far the patches and accent tints have faded toward the region with camera distance (0 near)
	float litter;      // the forest floor's share and the stony grounds' share, for the ways (land_paint)
	float stony;
	float sandy;       // the sand's and the mud's shares, for how a road meets its land (road_surface.gdshaderinc)
	float muddy;
	float open;         // the share an open ground's grass takes at a wood's soft side (cover_edge_pull()): the land's own grass there,
	                    // the classes' wood and a wood room's tile giving way to it (world_terrain.gdshader)
	int road_surface;  // the road the bake says the point's cell carries (cover_codecs ROAD_SURFACES, 0 none) and its condition, read at
	int road_condition; // the wandered point's cell, so a change of surface along a way falls on a wandering line, never the cells' grid
	int road_surface_b; // the road of the cell beside it nearest across the cells' line, where it differs (0 none), its condition, and how
	int road_condition_b; // much of the point takes it (`road_b`: 0.5 on the line, 0 by COVER_ROAD_BLEND cells in): a paved stretch turns
	float road_b;       // to earth over a few units, never on a straight cut (the user, 2026-11-17, 117098)
};

bool cover_is_grass(int kind) {
	return kind <= 0 || kind >= COVER_BASE_KIND_COUNT || cover_table(COVER_BASE_ROW, kind * COVER_BASE_WIDTH + 9) > 0.5;
}

int cover_base_row(int kind, int column) {
	return int(cover_table(COVER_BASE_ROW, kind * COVER_BASE_WIDTH + column));
}

vec3 cover_base_tint(int kind) {
	int at = kind * COVER_BASE_WIDTH;
	return vec3(cover_table(COVER_BASE_ROW, at + 2), cover_table(COVER_BASE_ROW, at + 3), cover_table(COVER_BASE_ROW, at + 4));
}

// One layer's share of the mix: added to its slot, or to the first free one (a fourth layer is dropped: rare, a few percent).
void cover_add(inout CoverMix m, int layer, float w, vec3 tint) {
	if (w <= 0.0 || layer < 0) {
		return;
	}
	if (m.layers.x == layer || m.layers.x < 0) {
		m.layers.x = layer; m.weights.x += w; m.tint0 += tint * w;
	} else if (m.layers.y == layer || m.layers.y < 0) {
		m.layers.y = layer; m.weights.y += w; m.tint1 += tint * w;
	} else if (m.layers.z == layer || m.layers.z < 0) {
		m.layers.z = layer; m.weights.z += w; m.tint2 += tint * w;
	}
	m.hold += w;
	m.litter += (layer == 4 || layer == 5) ? w : 0.0;
	m.stony += (layer == 7 || layer == 11 || layer == 12 || layer == 13) ? w : 0.0;
	m.sandy += layer == 9 ? w : 0.0;
	m.muddy += layer == 8 ? w : 0.0;
}

void cover_add_accent(inout CoverMix m, int kind, float share, float few) {
	if (kind <= 0 || share <= 0.0) {
		return;
	}
	for (int k = 0; k < 4; k++) {
		if (m.accents[k] == kind || m.accents[k] == 0) {
			m.accents[k] = kind;
			m.shares[k] += share;
			m.few[k] = max(m.few[k], few);
			return;
		}
	}
}

// One kind's share: its layer A, and its layer B in patches of a noise the shader owns (`split`, 0..1). The cracked variant (the
// bake's, from the words: cracked, parched) lays its packed earth as the cracked earth picture.
void cover_add_kind(inout CoverMix m, int kind, float w, float split, int variant) {
	if (kind <= 0 || kind >= COVER_BASE_KIND_COUNT || w <= 0.0) {
		return;
	}
	int la = cover_base_row(kind, 0);
	int lb = cover_base_row(kind, 1);
	if (variant == COVER_VARIANT_CRACKED && la == 6) {
		la = 15;
	}
	vec3 tint = cover_base_tint(kind);
	vec3 tint_a = tint;
	if (variant == COVER_VARIANT_CRACKED && la == 15) {
		tint_a *= COVER_CRACKED_TINT;
	}
	float b_share = lb >= 0 ? 0.45 * split : 0.0;
	cover_add(m, la, w * (1.0 - b_share), tint_a);
	cover_add(m, lb, w * b_share, tint);
	m.bump += w * cover_table(COVER_BASE_ROW, kind * COVER_BASE_WIDTH + 6);
}

CoverMix cover_empty() {
	CoverMix m;
	m.hold = 0.0;
	m.layers = ivec3(-1);
	m.weights = vec3(0.0);
	m.tint0 = vec3(0.0);
	m.tint1 = vec3(0.0);
	m.tint2 = vec3(0.0);
	m.bump = 0.0;
	m.state_mul = vec3(0.0);
	m.desat = 0.0;
	m.charred = 0.0;
	m.bloom = 0.0;
	m.accents = ivec4(0);
	m.shares = vec4(0.0);
	m.few = vec4(0.0);
	m.home = vec2(0.0);
	m.fade = 0.0;
	m.litter = 0.0;
	m.stony = 0.0;
	m.sandy = 0.0;
	m.muddy = 0.0;
	m.open = 0.0;
	m.road_surface = 0;
	m.road_condition = 0;
	m.road_surface_b = 0;
	m.road_condition_b = 0;
	m.road_b = 0.0;
	return m;
}

// Where the cover is read for a point (world xz): the point moved by COVER_WARP's sweeps, each a value noise on a lattice turned its
// own way (an axis-aligned lattice would line its wander up with the cells).
vec2 cover_wander(vec2 xz) {
	vec2 w = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		int at = k * COVER_WARP_WIDTH;
		float amp = cover_table(COVER_WARP_ROW, at);
		float turn = cover_table(COVER_WARP_ROW, at + 2);
		vec2 p = vec2(cos(turn) * xz.x - sin(turn) * xz.y, sin(turn) * xz.x + cos(turn) * xz.y) / cover_table(COVER_WARP_ROW, at + 1);
		w += (vec2(edge_noise(p + vec2(3.1, 8.3)), edge_noise(p + vec2(41.9, 12.7))) - 0.5) * 2.0 * amp;
	}
	return w;
}

bool cover_is_crop(vec4 tx) {
	int k = cover_kind(tx.r);
	int variant = (cover_byte(tx.a) >> COVER_VARIANT_SHIFT) & COVER_VARIANT_MASK;
	return k >= COVER_CROP_FIRST && k <= COVER_CROP_LAST && variant != COVER_VARIANT_WILD;     // a wild crop is a natural ground (its edges wander)
}

vec4 cover_fetch_base(ivec2 c, ivec2 cells) {
	return (c.x < 0 || c.y < 0 || c.x >= cells.x || c.y >= cells.y) ? vec4(0.0) : texelFetch(world_cover, ivec2(c.x * COVER_TEXELS_PER_CELL, c.y), 0);
}

vec4 cover_fetch_region(ivec2 c, ivec2 cells) {
	return (c.x < 0 || c.y < 0 || c.x >= cells.x || c.y >= cells.y) ? vec4(0.0)
		: texelFetch(world_cover, ivec2(c.x * COVER_TEXELS_PER_CELL + COVER_REGION_TEXEL, c.y), 0);
}

// How far a point `dist` units from the camera has faded its patches and accent tints toward the region (bake/cover_codecs.py far_fade()).
float cover_far_fade(float dist) {
	float f = 0.0;
	for (int k = 0; k < COVER_FADE_STEPS; k++) {
		int at = k * COVER_FADE_WIDTH;
		f += cover_table(COVER_FADE_ROW, at + 2) * smoothstep(cover_table(COVER_FADE_ROW, at), cover_table(COVER_FADE_ROW, at + 1), dist);
	}
	return f;
}

// A drawn share `w` of a cell's state and bloom (its base texel's alpha `a`).
void cover_add_state(inout CoverMix m, float a, float w) {
	if (w <= 0.0) {
		return;
	}
	int b = cover_byte(a);
	int at = (b & COVER_STATE_MASK) * COVER_STATE_WIDTH;
	m.state_mul += w * vec3(cover_table(COVER_STATE_ROW, at), cover_table(COVER_STATE_ROW, at + 1), cover_table(COVER_STATE_ROW, at + 2));
	m.desat += w * cover_table(COVER_STATE_ROW, at + 3);
	m.charred += w * cover_table(COVER_STATE_ROW, at + 4);
	m.bloom += (b & COVER_BLOOM_BIT) != 0 ? w : 0.0;
}

// A cell's accents at weight `w` of the point (`home` the point's cell, for a `few` accent's sure blob).
void cover_add_accents(inout CoverMix m, ivec2 c, float w, ivec2 home) {
	if (c.x < 0 || c.y < 0 || w <= 0.0) {
		return;
	}
	vec4 acc = texelFetch(world_cover, ivec2(c.x * COVER_TEXELS_PER_CELL + 1, c.y), 0);
	for (int s = 0; s < 4; s++) {
		ivec3 one = cover_accent(cover_byte(acc[s]));
		if (one.x > 0) {
			cover_add_accent(m, one.x, w * COVER_SIZE_SHARE[one.y], (all(equal(c, home)) && one.y == 1 && one.z == 1) ? 1.0 : 0.0);
		}
	}
}

// One cell's share `w` of the mix: its kinds, state, bloom and accents (`tx` its base texel, or the headland's). `home` the cell of the point
// (its `few` blob). Returns w when something known was added.
float cover_add_cell(inout CoverMix m, ivec2 c, vec4 tx, float w, float split, ivec2 home, float ridge, float keep_a, float keep_b, float boost) {
	int ka = cover_kind(tx.r);
	int kb = cover_kind(tx.g);
	int a = cover_byte(tx.a);
	if (ka == 0 || w <= 0.0) {
		return 0.0;
	}
	// the grass family is the land's own grass: no patch, the cover holds back there (cover.json keeps the reading); the share a
	// kind of the family would have had is left to the land, so the neighbour's ground fades out into it
	// (a kind the point's top kinds left out, keep 0, gives its share to the kept ones: `boost`)
	float share_a = cover_is_grass(ka) ? 0.0 : tx.b * keep_a;
	float share_b = cover_is_grass(kb) ? 0.0 : (1.0 - tx.b) * keep_b;
	float drawn = share_a + share_b;
	if (drawn <= 0.0) {
		return 0.0;
	}
	w *= drawn * boost;
	int variant = (a >> COVER_VARIANT_SHIFT) & COVER_VARIANT_MASK;
	int state = a & COVER_STATE_MASK;
	float wa = w * share_a / drawn;
	if (ridge > 0.0 && ka >= COVER_CROP_FIRST && ka <= COVER_CROP_LAST) {
		// a field's rows: the ridges the crop's layer (straw where harvested), the furrows between them its tilled soil (kind's layer A)
		int at = (ka - COVER_CROP_FIRST) * COVER_CROP_ROW_WIDTH;
		bool cut = state == 1 || variant == COVER_VARIANT_STUBBLE;
		int layer = int(cover_table(COVER_CROP_ROW_ROW, at + (cut ? 6 : 2)));
		vec3 tint = cut ? vec3(cover_table(COVER_CROP_ROW_ROW, at + 7), cover_table(COVER_CROP_ROW_ROW, at + 8), cover_table(COVER_CROP_ROW_ROW, at + 9))
			: vec3(cover_table(COVER_CROP_ROW_ROW, at + 3), cover_table(COVER_CROP_ROW_ROW, at + 4), cover_table(COVER_CROP_ROW_ROW, at + 5));
		cover_add(m, layer, wa * ridge, tint);
		m.bump += wa * ridge * cover_table(COVER_BASE_ROW, ka * COVER_BASE_WIDTH + 6);
		wa *= 1.0 - ridge;
	}
	cover_add_kind(m, ka, wa, split, variant);
	cover_add_kind(m, kb, w * share_b / drawn, split, variant);
	int at = state * COVER_STATE_WIDTH;
	m.state_mul += w * vec3(cover_table(COVER_STATE_ROW, at), cover_table(COVER_STATE_ROW, at + 1), cover_table(COVER_STATE_ROW, at + 2));
	m.desat += w * cover_table(COVER_STATE_ROW, at + 3);
	m.charred += w * cover_table(COVER_STATE_ROW, at + 4);
	m.bloom += (a & COVER_BLOOM_BIT) != 0 ? w : 0.0;
	cover_add_accents(m, c, w, home);
	return w;
}

// The absolute world point of a window point (xz): what the accents' patches and the rows are laid on, so they stay put when the window's
// origin moves, and the client's near pieces (CoverPlan, in absolute units) find the same patches.
vec2 cover_abs(vec2 xz) {
	return vec2(xz.x + world_origin.x * 16.0, xz.y - world_origin.y * 16.0);
}

float cover_pulse(float x, float share) {
	return floor(x) * share + min(fract(x), share);
}

// How much of a pixel `px` units across at the point lies on a field's ridge (0 none, 1 all): the rows run along the cell's row direction
// (cover_row_dir()), a ridge each COVER_CROP_ROW spacing, its share of the row the table's; box-filtered over the pixel, so far off the
// stripes fade to their share and never shimmer. 0 for a kind with no stripes (an orchard).
float cover_ridge(vec4 tx, vec2 xz, float px) {
	int k = cover_kind(tx.r);
	if (k < COVER_CROP_FIRST || k > COVER_CROP_LAST) {
		return 0.0;
	}
	int at = (k - COVER_CROP_FIRST) * COVER_CROP_ROW_WIDTH;
	float share = cover_table(COVER_CROP_ROW_ROW, at + 1);
	if (share <= 0.0) {
		return 0.0;
	}
	float row_spacing = cover_table(COVER_CROP_ROW_ROW, at) * COVER_LAND_DETAIL_SCALE;
	vec2 d = cover_row_dir(tx);
	float across = dot(cover_abs(xz), vec2(-d.y, d.x)) / row_spacing;
	float w = max(px / row_spacing, 1e-3);
	return clamp((cover_pulse(across + 0.5 * w, share) - cover_pulse(across - 0.5 * w, share)) / w, 0.0, 1.0);
}

// The neighbour's effect at a side (FEAT.306 step A; bake/cover_codecs.py EDGE_*): a wood cell's soft sides (the bake's bits above its kinds,
// west, north, east, south), never a planted field's (its row step).
int cover_edges(vec4 tx) {
	if (cover_is_crop(tx)) {
		return 0;
	}
	return ((cover_byte(tx.r) >> COVER_EDGE_SHIFT) & 7) | (((cover_byte(tx.g) >> COVER_EDGE_SHIFT) & 1) << 3);
}

// The edge kind a cell shows across a soft side (step 5's pairs, COVER_EDGE_OPEN .. COVER_EDGE_WATER; SideFalloff.kind_of()): a planted
// field's is open (its row step).
int cover_edge_kind(vec4 tx) {
	if (cover_is_crop(tx)) {
		return COVER_EDGE_OPEN;
	}
	return (cover_byte(tx.g) >> COVER_EDGE_KIND_SHIFT) & COVER_EDGE_KIND_MASK;
}

// An edge kind's column of the EDGE table (bake/cover_codecs.py EDGE_ROWS).
float cover_edge_row(int kind, int column) {
	return cover_table(COVER_EDGE_ROW, kind * COVER_EDGE_WIDTH + column);
}

// The ONE falloff (SideFalloff.pull() is its port; the rooms' trees and the near pieces read the same): at texture point `r` (wandered as the
// cover is, cover_wander(), so the line meanders; a cell's middle at n + 0.5) and absolute point `pa`, how much the open ground across a soft side pulls the point's ground (0..1: 1 on the
// side's line, 0 by the edge kind's band (cover_edge_row(kind, 0), room sizes) into the soft cell, its band's width moved by a value noise, and by COVER_EDGE_OUT into the open
// ground), `toward` the across cell whose REGION the point takes (the open ground's own look, carried up to the line from both sides) and
// `kind` its edge kind (the band's depth is the kind's; the ground and the accent it turns to too, below). A bank (COVER_EDGE_WATER)
// follows the shore, not the meander: its depth is measured at the unwandered point `ru` (SideFalloff.pull()).
float cover_edge_pull(vec2 r, vec2 ru, vec2 pa, ivec2 cells, out ivec2 toward, out int kind) {
	ivec2 home = ivec2(floor(r));
	vec2 f = r - vec2(home) - 0.5;
	float depth[4] = float[4](0.5 + f.x, 0.5 + f.y, 0.5 - f.x, 0.5 - f.y);
	ivec2 step4[4] = ivec2[4](ivec2(-1, 0), ivec2(0, -1), ivec2(1, 0), ivec2(0, 1));
	int own = cover_edges(cover_fetch_base(home, cells));
	float grain = 1.0 + (edge_noise(pa / COVER_EDGE_GRAIN_SCALE) - 0.5) * 2.0 * COVER_EDGE_GRAIN_AMP;
	float best = 0.0;
	toward = home;
	kind = COVER_EDGE_OPEN;
	for (int s = 0; s < 4; s++) {
		ivec2 n = home + step4[s];
		float p = 0.0;
		ivec2 to = home;
		int k = COVER_EDGE_OPEN;
		if (((own >> s) & 1) != 0) {
			k = cover_edge_kind(cover_fetch_base(n, cells));
			if (k != COVER_EDGE_WATER) {
				p = 1.0 - smoothstep(0.0, cover_edge_row(k, 0) * grain, depth[s]);
				to = n;
			}
		} else if (((cover_edges(cover_fetch_base(n, cells)) >> ((s + 2) & 3)) & 1) != 0) {
			k = cover_edge_kind(cover_fetch_base(home, cells));
			if (k != COVER_EDGE_WATER) {      // the water itself takes no band
				p = 1.0 - smoothstep(0.0, COVER_EDGE_OUT, depth[s]);
			}
		}
		if (p > best) {
			best = p;
			toward = to;
			kind = k;
		}
	}
	// the bank: at the unwandered point, toward a water cell across a soft side
	ivec2 home_u = ivec2(floor(ru));
	vec2 fu = ru - vec2(home_u) - 0.5;
	float depth_u[4] = float[4](0.5 + fu.x, 0.5 + fu.y, 0.5 - fu.x, 0.5 - fu.y);
	int own_u = cover_edges(cover_fetch_base(home_u, cells));
	for (int s = 0; s < 4; s++) {
		if (((own_u >> s) & 1) == 0 || cover_edge_kind(cover_fetch_base(home_u + step4[s], cells)) != COVER_EDGE_WATER) {
			continue;
		}
		float p = 1.0 - smoothstep(0.0, cover_edge_row(COVER_EDGE_WATER, 0) * grain, depth_u[s]);
		if (p > best) {
			best = p;
			toward = home_u + step4[s];
			kind = COVER_EDGE_WATER;
		}
	}
	return best;
}

// The cover at a point (world xz), `cam` its distance from the camera (units). Natural grounds: the wandered point's four nearest cells (its own and
// the three on its side of it) give their REGION by smooth weights (each axis smoothstep of the point's way to the neighbour: 50/50 on the
// cells' line, continuous, no room squares); a cell across a sharp side (the bake's abrupt face, a wall) weighs 0. Over the region each cell's
// room lays its own ground (the base texel) as a patch: strength * (1 - smoothstep(inner, outer, d)) by its patch class, d the distance from
// the room's middle in room sizes plus the edge's grain (COVER_PATCH_NOISE_*), the home room's patch reaching a sharp side whole; the patches
// fade toward the region with `cam` (cover_far_fade()), and where they sum past 1 they share it. The kinds' weights summed over region and
// patches keep the top three, the rest given to those; the grass family weighs and draws nothing (the land's grass). The accents keep the
// rooms' radial weights (COVER_RADIAL_*: 1 - smoothstep(CORE, REACH, CORE + d - d_near), normalised). Planted fields (the crop kinds) are
// plots: read at the point itself (no wander), the field fills its room but a FIELD_MARGIN strip, straight, over a narrow
// COVER_FIELD_EDGE_BAND fade; the strip is the field cell's region (grass where it has none). Weights sum to 1.
CoverMix cover_read(vec2 xz, float cam) {
	CoverMix m = cover_empty();
	if (!cover_on) {
		return m;
	}
	ivec2 size = textureSize(world_cover, 0);
	ivec2 cells = ivec2(size.x / COVER_TEXELS_PER_CELL, size.y);
	float px = length(fwidth(xz));                 // a pixel's size in units (the rows' filter), taken outside the branches
	float split = smoothstep(0.3, 0.7, texture(noise_map, xz / 13.0 + vec2(0.61, 0.37)).b * 0.7 + texture(noise_map, xz / 4.1 + vec2(0.29, 0.13)).r * 0.3);
	vec2 pa = cover_abs(xz);
	float grain = (texture(noise_map, pa / COVER_PATCH_NOISE_SCALE + vec2(0.71, 0.23)).g - 0.5) * 2.0 * COVER_PATCH_NOISE_AMP;
	m.fade = cover_far_fade(cam);
	float total = 0.0;
	vec2 cell_u = vec2(xz.x / 16.0 + world_origin.x, -xz.y / 16.0 + world_origin.y);
	vec2 r_u = vec2(cell_u.x - world_box.x + 0.5, world_box.y + 0.5 - cell_u.y);
	ivec2 home_u = ivec2(floor(r_u));
	vec4 home_base = cover_fetch_base(home_u, cells);
	if (cover_is_crop(home_base)) {
		m.home = floor(r_u) + 0.5;
		vec2 f = r_u - m.home;                        // from the room's middle, -0.5..0.5
		vec2 over = abs(f) - (0.5 - COVER_FIELD_MARGIN);
		float d = max(over.x, over.y);                  // past the field's edge (its inset line), room widths
		float strip = smoothstep(-COVER_FIELD_EDGE_BAND, COVER_FIELD_EDGE_BAND, d);
		total = cover_add_cell(m, home_u, home_base, 1.0 - strip, split, home_u, cover_ridge(home_base, xz, px), 1.0, 1.0, 1.0);
		ivec2 road_here = cover_road(cover_fetch_region(home_u, cells));
		m.road_surface = road_here.x;
		m.road_condition = road_here.y;
		if (strip > 0.0) {
			// the headland: the land's regional ground round the field (grass where it has none), in the field's state
			vec4 reg = cover_fetch_region(home_u, cells);
			vec4 head = cover_kind(reg.r) == 0 ? vec4(1.0 / 255.0, 1.0 / 255.0, 1.0, home_base.a) : vec4(reg.rgb, home_base.a);
			total += cover_add_cell(m, ivec2(-1), head, strip, split, home_u, 0.0, 1.0, 1.0, 1.0);
		}
	} else {
		vec2 moved = xz + cover_wander(pa);     // wandered on the absolute point: stays put as the window moves (CoverPlan)
		vec2 cell = vec2(moved.x / 16.0 + world_origin.x, -moved.y / 16.0 + world_origin.y);
		vec2 r = vec2(cell.x - world_box.x + 0.5, world_box.y + 0.5 - cell.y);     // texture cells, a cell's middle at n + 0.5
		ivec2 home = ivec2(floor(r));
		ivec2 sgn = ivec2(r.x - float(home.x) >= 0.5 ? 1 : -1, r.y - float(home.y) >= 0.5 ? 1 : -1);
		ivec2 at4[4];
		vec4 base4[4];
		vec4 reg4[4];
		at4[0] = home;
		at4[1] = home + ivec2(sgn.x, 0);
		at4[2] = home + ivec2(0, sgn.y);
		at4[3] = home + sgn;
		for (int k = 0; k < 4; k++) {
			base4[k] = cover_fetch_base(at4[k], cells);
			reg4[k] = cover_fetch_region(at4[k], cells);
		}
		ivec2 road_here = cover_road(reg4[0]);
		m.road_surface = road_here.x;
		m.road_condition = road_here.y;
		// the road beside: of the two cells across the nearer lines (east or west, north or south), the nearer whose road differs
		vec2 to_line = 0.5 - abs(r - floor(r) - 0.5);       // cells to the lines toward at4[1] (x) and at4[2] (y)
		ivec2 road_x = cover_road(reg4[1]);
		ivec2 road_y = cover_road(reg4[2]);
		bool differs_x = road_x.x > 0 && road_here.x > 0 && road_x != road_here;
		bool differs_y = road_y.x > 0 && road_here.x > 0 && road_y != road_here;
		if (differs_x || differs_y) {
			bool take_x = differs_x && (!differs_y || to_line.x <= to_line.y);
			ivec2 beside = take_x ? road_x : road_y;
			m.road_surface_b = beside.x;
			m.road_condition_b = beside.y;
			m.road_b = 0.5 * (1.0 - smoothstep(0.0, COVER_ROAD_BLEND, take_x ? to_line.x : to_line.y));
		}
		// the rooms the point sees: none across a sharp side (the side's flag lies on the west / north room's texel)
		int fa0 = cover_byte(base4[0].a);
		int fa1 = cover_byte(base4[1].a);
		int fa2 = cover_byte(base4[2].a);
		int fa3 = cover_byte(base4[3].a);
		bool see1 = ((sgn.x > 0 ? fa0 : fa1) & COVER_SHARP_EAST) == 0;
		bool see2 = ((sgn.y > 0 ? fa0 : fa2) & COVER_SHARP_SOUTH) == 0;
		bool see3 = (see1 && ((sgn.y > 0 ? fa1 : fa3) & COVER_SHARP_SOUTH) == 0) || (see2 && ((sgn.x > 0 ? fa2 : fa3) & COVER_SHARP_EAST) == 0);
		bool see4[4] = bool[4](true, see1, see2, see3);
		m.home = floor(r) + 0.5;
		// the region's smooth weights: each axis the smoothstep of the point's way toward the neighbour (0.5 on the cells' line)
		vec2 o = abs(r - m.home);
		vec2 t = o * o * (3.0 - 2.0 * o);
		float rw4[4] = float[4]((1.0 - t.x) * (1.0 - t.y), t.x * (1.0 - t.y), (1.0 - t.x) * t.y, t.x * t.y);
		float rw_sum = 0.0;
		for (int k = 0; k < 4; k++) {
			rw4[k] = see4[k] ? rw4[k] : 0.0;
			rw_sum += rw4[k];
		}
		// the rooms' own patches over it
		float pw4[4];
		float p_sum = 0.0;
		for (int k = 0; k < 4; k++) {
			int cls = cover_byte(reg4[k].a) & COVER_PATCH_MASK;
			pw4[k] = 0.0;
			if (see4[k] && cls > 0 && cover_kind(base4[k].r) > 0 && !cover_is_crop(base4[k])) {
				vec2 dv = r - vec2(at4[k]) - 0.5;
				if (k == 0) {
					dv.x = see1 ? dv.x : 0.0;          // the home room's patch runs whole to a sharp side
					dv.y = see2 ? dv.y : 0.0;
				}
				int at = cls * COVER_PATCH_WIDTH;
				pw4[k] = cover_table(COVER_PATCH_ROW, at + 2) * (1.0 - smoothstep(cover_table(COVER_PATCH_ROW, at), cover_table(COVER_PATCH_ROW, at + 1), length(dv) + grain)) * (1.0 - m.fade);
				p_sum += pw4[k];
			}
		}
		float p_scale = p_sum > 1.0 ? 1.0 / p_sum : 1.0;
		float region_w = (1.0 - p_sum * p_scale) / max(rw_sum, 1e-4);
		// the open ground's pull at a wood's soft side (cover_edge_pull()): the region and the patches give way to the open cell's region
		// by it (below); its grass family is the land's own grass (m.open: the classes' wood and the wood room's tile give way to it,
		// world_terrain.gdshader)
		ivec2 toward;
		int edge_kind;
		float pull = cover_edge_pull(r, r_u, pa, cells, toward, edge_kind);
		region_w *= 1.0 - pull;
		p_scale *= 1.0 - pull;
		// the kinds: region A, B of the four cells (0..7), their own A, B (8..15); a cracked kind its own (kind + 32)
		int ek[16];
		float ew[16];
		float drawn = 0.0;
		for (int k = 0; k < 4; k++) {
			float w = rw4[k] * region_w;
			int ra = cover_kind(reg4[k].r);
			int rb = cover_kind(reg4[k].g);
			ek[2 * k] = ra;
			ek[2 * k + 1] = rb;
			ew[2 * k] = cover_is_grass(ra) ? 0.0 : w * reg4[k].b;
			ew[2 * k + 1] = cover_is_grass(rb) ? 0.0 : w * (1.0 - reg4[k].b);
			cover_add_state(m, base4[k].a, ew[2 * k] + ew[2 * k + 1]);
			float pw = pw4[k] * p_scale;
			int ka = cover_kind(base4[k].r);
			int kb = cover_kind(base4[k].g);
			int crack = ((cover_byte(base4[k].a) >> COVER_VARIANT_SHIFT) & COVER_VARIANT_MASK) == COVER_VARIANT_CRACKED ? 32 : 0;
			ek[8 + 2 * k] = ka + crack;
			ek[9 + 2 * k] = kb + crack;
			ew[8 + 2 * k] = cover_is_grass(ka) ? 0.0 : pw * base4[k].b;
			ew[9 + 2 * k] = cover_is_grass(kb) ? 0.0 : pw * (1.0 - base4[k].b);
			cover_add_state(m, base4[k].a, ew[8 + 2 * k] + ew[9 + 2 * k]);
		}
		for (int i = 0; i < 16; i++) {
			drawn += ew[i];
		}
		// one entry a kind
		for (int i = 1; i < 16; i++) {
			if (ew[i] <= 0.0) {
				continue;
			}
			for (int j = 0; j < i; j++) {
				if (ew[j] > 0.0 && ek[j] == ek[i]) {
					ew[j] += ew[i];
					ew[i] = 0.0;
					break;
				}
			}
		}
		// the top three kinds keep the drawn share
		int top0 = -1;
		int top1 = -1;
		int top2 = -1;
		for (int i = 0; i < 16; i++) {
			if (ew[i] <= 0.0) {
				continue;
			}
			if (top0 < 0 || ew[i] > ew[top0]) {
				top2 = top1; top1 = top0; top0 = i;
			} else if (top1 < 0 || ew[i] > ew[top1]) {
				top2 = top1; top1 = i;
			} else if (top2 < 0 || ew[i] > ew[top2]) {
				top2 = i;
			}
		}
		float kept = (top0 >= 0 ? ew[top0] : 0.0) + (top1 >= 0 ? ew[top1] : 0.0) + (top2 >= 0 ? ew[top2] : 0.0);
		float boost = kept > 0.0 ? drawn / kept : 0.0;
		int tops[3] = int[3](top0, top1, top2);
		for (int t3 = 0; t3 < 3; t3++) {
			int i = tops[t3];
			if (i >= 0) {
				cover_add_kind(m, ek[i] & COVER_KIND_MASK, ew[i] * boost, split, ek[i] >= 32 ? COVER_VARIANT_CRACKED : 0);
			}
		}
		total = drawn;
		if (pull > 0.0) {
			vec4 tb = cover_fetch_base(toward, cells);
			vec4 tr = cover_fetch_region(toward, cells);
			// the edge kind's ground (SideFalloff.ground()): the across cell's region (none: the land's grass), or the kind's own
			int ta = cover_kind(tr.r) == 0 ? 1 : cover_kind(tr.r);
			int tk = cover_kind(tr.g) == 0 ? ta : cover_kind(tr.g);
			float share = cover_kind(tr.r) == 0 ? 1.0 : tr.b;
			if (cover_edge_row(edge_kind, 3) >= 0.0) {
				ta = int(cover_edge_row(edge_kind, 3) + 0.5);
				tk = int(cover_edge_row(edge_kind, 4) + 0.5);
				share = cover_edge_row(edge_kind, 5);
			}
			float wa = pull * share;
			float wb = pull * (1.0 - share);
			m.open += (cover_is_grass(ta) ? wa : 0.0) + (cover_is_grass(tk) ? wb : 0.0);
			float drawn_t = (cover_is_grass(ta) ? 0.0 : wa) + (cover_is_grass(tk) ? 0.0 : wb);
			if (!cover_is_grass(ta)) {
				cover_add_kind(m, ta, wa, split, 0);
			}
			if (!cover_is_grass(tk)) {
				cover_add_kind(m, tk, wb, split, 0);
			}
			cover_add_state(m, tb.a, drawn_t);
			total += drawn_t;
		}
		// the accents: the rooms' radial weights (pure in a room's core, 50/50 at a side's middle)
		float near_d = 1e9;
		float dist4[4];
		for (int k = 0; k < 4; k++) {
			dist4[k] = length(r - vec2(at4[k]) - 0.5);
			if (see4[k] && !cover_is_crop(base4[k])) {
				near_d = min(near_d, dist4[k]);
			}
		}
		float raw4[4];
		float raw_sum = 0.0;
		for (int k = 0; k < 4; k++) {
			raw4[k] = (see4[k] && !cover_is_crop(base4[k])) ? 1.0 - smoothstep(COVER_RADIAL_CORE, COVER_RADIAL_REACH, COVER_RADIAL_CORE + dist4[k] - near_d) : 0.0;
			raw_sum += raw4[k];
		}
		for (int k = 0; k < 4; k++) {
			float w = raw_sum > 0.0 ? raw4[k] / raw_sum : 0.0;
			if (w >= 0.002 && cover_kind(base4[k].r) > 0) {
				cover_add_accents(m, at4[k], w, home);
			}
		}
		// the accent the edge kind's band brings in (SideFalloff.accent(): a verge's and a brush's bushes, a bank's reeds)
		int brought = int(cover_edge_row(edge_kind, 6) + 0.5);
		if (pull > 0.0 && brought > 0) {
			cover_add_accent(m, brought, pull * cover_edge_row(edge_kind, 7), 0.0);
		}
	}
	if (total > 0.0) {
		m.tint0 /= max(m.weights.x, 1e-4);
		m.tint1 /= max(m.weights.y, 1e-4);
		m.tint2 /= max(m.weights.z, 1e-4);
		m.bump /= total;
		m.state_mul /= total;
		m.desat /= total;
		m.charred /= total;
		m.bloom /= total;
	}
	// the heaviest layer first (the height blend lays the others over it)
	if (m.weights.y > m.weights.x) {
		m.layers.xy = m.layers.yx; m.weights.xy = m.weights.yx; vec3 t = m.tint0; m.tint0 = m.tint1; m.tint1 = t;
	}
	if (m.weights.z > m.weights.x) {
		m.layers.xz = m.layers.zx; m.weights.xz = m.weights.zx; vec3 t = m.tint0; m.tint0 = m.tint2; m.tint2 = t;
	}
	return m;
}

// A layer's picture's mean colour (sRGB as stored, the table's; ground_surface divides the picture by it).
vec3 cover_mean(int layer) {
	int at = clamp(layer, 0, COVER_LAYER_COUNT - 1) * COVER_LAYER_WIDTH;
	return vec3(cover_table(COVER_LAYER_ROW, at), cover_table(COVER_LAYER_ROW, at + 1), cover_table(COVER_LAYER_ROW, at + 2));
}

// A layer's cover colour (linear): the grass layers the land palette's grass (so the cover's grass meets the land's own), every other
// its picture's mean muted toward its grey (bake/cover_codecs.py layer_colour()): the picture carries the kind.
vec3 cover_layer_base(int layer) {
	vec3 grass = srgb_in(grass_color);
	if (layer == 0) return grass * vec3(1.04, 1.0, 0.88);
	if (layer == 1 || layer < 0 || layer >= COVER_LAYER_COUNT) return grass;
	if (layer == 2) return srgb_in(meadow_color) * vec3(0.9, 0.97, 0.9);
	vec3 mean = srgb_in(cover_mean(layer));
	float grey = dot(mean, COVER_LUMA);
	vec3 c = mix(vec3(grey), mean, cover_table(COVER_LAYER_ROW, layer * COVER_LAYER_WIDTH + 3));
	// the luminance held in the layer's band round the palette grass's (the picture's hue stays; a photo is far lighter than the stylised land)
	float g = dot(grass, COVER_LUMA);
	float l = dot(c, COVER_LUMA);
	float lo = cover_table(COVER_LAYER_ROW, layer * COVER_LAYER_WIDTH + 4);
	float hi = cover_table(COVER_LAYER_ROW, layer * COVER_LAYER_WIDTH + 5);
	return c * (clamp(l, lo * g, hi * g) / max(l, 1e-4));
}

// A colour held inside the ground layers' light range (bake/cover_codecs.py light_range()): an accent never darker than the darkest
// ground nor lighter than the lightest.
vec3 cover_in_light(vec3 c) {
	float l = dot(c, COVER_LUMA);
	return c * (clamp(l, COVER_LIGHT_MIN, COVER_LIGHT_MAX) / max(l, 1e-4));
}

// The mix's colour with no picture.
vec3 cover_flat(CoverMix m) {
	if (m.hold <= 0.0) {
		return vec3(0.0);
	}
	vec3 c = cover_layer_base(m.layers.x) * m.tint0 * m.weights.x;
	if (m.layers.y >= 0) c += cover_layer_base(m.layers.y) * m.tint1 * m.weights.y;
	if (m.layers.z >= 0) c += cover_layer_base(m.layers.z) * m.tint2 * m.weights.z;
	return c / m.hold;
}

// The quantile of the accent noise for a share of ground: where the noise is over it, the accent lies (an approximate inverse of
// its bell round 0.5).
float cover_cut(float share) {
	float p = clamp(1.0 - share, 0.02, 0.98);
	return 0.5 + COVER_NOISE_SD * log(p / (1.0 - p)) / 1.702;
}

// The state over a cover colour `c` (the cover's own grounds only).
vec3 cover_state(vec3 c, CoverMix m, vec2 xz) {
	if (m.hold <= 0.0) {
		return c;
	}
	c *= m.state_mul;
	float grey = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(c, vec3(grey), m.desat);
	float speck = texture(noise_map, xz / 1.3 + vec2(0.37, 0.91)).a;
	return mix(c, c * COVER_CHAR_DARK, m.charred * smoothstep(0.45, 0.65, speck));
}

// The accents' patches over a ground colour `c`: the cover's grounds and the land's own grass alike (FEAT.290 round 5: since the region
// round, much of a room with accents is the land's grass outside its own patch; the near pieces, CoverPlan, stand there all the same).
vec3 cover_accents(vec3 c, CoverMix m, vec2 xz) {
	if (m.accents.x <= 0) {
		return c;
	}
	// the point in the texture's cells, for the `few` blob
	vec2 cell = vec2(xz.x / 16.0 + world_origin.x, -xz.y / 16.0 + world_origin.y);
	vec2 r = vec2(cell.x - world_box.x + 0.5, world_box.y + 0.5 - cell.y);
	vec2 pa = cover_abs(xz);
	for (int k = 0; k < 4; k++) {
		int kind = m.accents[k];
		if (kind <= 0) {
			continue;
		}
		int at = kind * COVER_ACCENT_WIDTH;
		float scale = cover_table(COVER_ACCENT_ROW, at + 5) * COVER_LAND_DETAIL_SCALE;
		vec2 seed = vec2(float(kind) * 0.137, float(kind) * 0.291);
		// the patch mask, on the absolute point (CoverPlan.accent_mask() draws the same for the near pieces)
		float n = texture(noise_map, pa / (scale * 2.2) + seed).r * 0.62 + texture(noise_map, pa / (scale * 0.8) + seed.yx).r * 0.38;
		float cut = cover_cut(m.shares[k]);
		float mask = smoothstep(cut - COVER_MASK_EDGE, cut + COVER_MASK_EDGE, n);
		if (m.few[k] > 0.0) {
			// whole-number hashes of the cell (ValueHash.cell() on the CPU): the near pieces find the same blob
			ivec2 hc = ivec2(floor(m.home));
			float angle = cell_hash(hc + ivec2(kind * 7, kind * 13)) * 6.2831853;
			float away = mix(COVER_FEW_AWAY_NEAR, COVER_FEW_AWAY_FAR, cell_hash(hc.yx + ivec2(kind * 31, kind * 17))) * COVER_LAND_DETAIL_SCALE;
			vec2 blob = vec2(cos(angle), sin(angle)) * away / 16.0;
			float d = length((r - m.home - blob) * 16.0) + (texture(noise_map, pa / 1.7 + seed).g - 0.5) * 0.8;
			float radius = COVER_FEW_RADIUS * COVER_LAND_DETAIL_SCALE;
			mask = max(mask, 1.0 - smoothstep(radius * 0.75, radius * 1.15, d));
		}
		if (mask <= 0.0) {
			continue;
		}
		float strength = min(cover_table(COVER_ACCENT_ROW, at + 4) * COVER_ACCENT_GAIN, COVER_ACCENT_MOST) * (1.0 - m.fade);     // faded from afar
		vec3 tint = vec3(cover_table(COVER_ACCENT_ROW, at + 1), cover_table(COVER_ACCENT_ROW, at + 2), cover_table(COVER_ACCENT_ROW, at + 3));
		// the patch's own grain, so it reads as a different growth over the ground, not a flat stain
		float grain = 1.0 + (texture(noise_map, pa / 3.7 + seed.yx).r - 0.5) * 2.0 * COVER_ACCENT_GRAIN;
		vec3 target = c * tint * grain;
		if (kind == 1 || kind == 3) {
			// flowers: a speckle, at half strength outside the elf lands
			strength *= mix(COVER_BLOOM_STRENGTH[0], COVER_BLOOM_STRENGTH[1], m.bloom);
			mask *= smoothstep(0.42, 0.62, texture(noise_map, pa / 0.7 + seed).a);
		} else if (cover_table(COVER_ACCENT_ROW, at) >= 0.0) {
			// stones and boulders: the stony layer's colour at about the ground's own light, grained
			vec3 stone = cover_layer_base(int(cover_table(COVER_ACCENT_ROW, at)));
			target = stone * grain * clamp(dot(c, COVER_LUMA) / max(dot(stone, COVER_LUMA), 1e-4), 0.8, 1.2);
		} else {
			// plants: broken into clumps
			mask *= mix(0.55, 1.0, smoothstep(0.35, 0.65, texture(noise_map, pa / 1.6 + seed).g));
		}
		target = cover_in_light(target);
		c = mix(c, target, mask * strength);
	}
	return c;
}

#endif
