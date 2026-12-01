// The lowland's ground as pictures (POC, branch terrain/plains, 2026-10-22; the user: "our plains and some sparse forests
// rooms are quite lame - are there textures that could improve that? Different textures, tiling etc?", and on the first
// round's captures "absolutely, more of that!"): the land's grass, brush (heath), forest floor, marsh, shore sand, stony
// hill grass and the earth and gravel of the ways take their grain, relief and a little of their hue from CC0 pictures
// (ambientCG, assets/ground/README.md), the palette keeping the colour (each layer's mean is divided out).
//
// Grounds as data (docs/tasks/terrain-textures/SHADER-DESIGN.md): two Texture2DArrays, one sampler each, gs_albedo_map
// (rgb colour as authored, a height) and gs_normal_map (rg the normal's x, y; b ambient occlusion), one layer a ground
// (GS_* below, the order assets/ground/pack_ground.py packs them in), and a small table a layer: its mean colour, how
// much of its own hue stays, how hard its normal bends the light. A point samples only the grounds with weight there.
//
// Anti-tiling, the core of it:
//   - hex tiling (Mikkelsen 2022, "Practical Real-Time Hex-Tiling"): each point blends three taps of the picture, each
//     from a hexagon of its own turned and shifted at random (a hash of the hexagon), weighted by the point's place in
//     the triangle between their centres, sharpened by each tap's height, so no repeat and no seam shows;
//   - two scales (GS_TILE fine, GS_TILE_BROAD about four times broader), the fine one fading out by the pixel's size,
//     and the pictures' contrast and hue fading with it (no speckle from the orbit camera); over the baked land near the
//     camera what the bake's texels lost of them comes back live (gs_near_detail()), behind a quality flag;
//   - which ground lies where is the bake's cover map (cover_ground.gdshaderinc, FEAT.290): its kinds' layers and tints by
//     the room's words; the land's noise only varies a ground within its kind (broad brightness and hue patches, leaf
//     drifts) and, where the cover says nothing, wears the land's own grass in patches;
//   - between grounds a height blend (gs_height_mix()): the litter shows between the grass by the pictures' heights,
//     along the class's own wandering line, not as a fade.
// A wood seen from afar is its crowns' dark, dappled green again: the floor's picture gives way to the canopy's shade as
// the pixel grows. The normals bend the land's relief light (lit_bump in world_terrain.gdshader).
//
// Forward+ and Mobile only (the land is at Compatibility's sampler limit): there, or with ground_surface_on false (the
// "ground" pack not installed, MUME_GROUND_SURFACE=off), ground_point() says `on` false and the land draws its old
// colours. Included by world_terrain.gdshader after its palette uniforms, noise_map and srgb_in(), before land_paint.
#ifndef GROUND_SURFACE_INCLUDED
#define GROUND_SURFACE_INCLUDED

// What the ground surface works out for a point, for world_terrain.gdshader's fragment() and land_paint(). Colours are
// absolute (the palette's, pictured); a ground with no weight at the point keeps its plain palette colour.
struct GroundPoint {
	bool on;
	vec3 grass;        // the grass, from the palette grass handed in
	vec3 grass_ratio;  // grass / the palette grass handed in: for a room's own tile of grass
	vec3 wood_floor;   // forest floor near, the crowns' dappled shade far
	vec3 marsh;        // marsh: lush wet grass with mud (its pools are the callers')
	vec3 sand;         // the shore's sand
	float grass_h;     // the pictures' heights, 0..1, for the height blend between grounds
	float floor_h;
	vec3 grass_bump;   // what the pictures' normals add to the land's normal (world, y 0), each ground's own
	vec3 floor_bump;
	vec3 marsh_bump;
	vec3 sand_bump;
	vec2 dx;           // the derivatives of the point's xz, for gs_road() (the roads' grounds)
	vec2 dy;
	float fine;        // how much of the fine picture shows (by the pixel's size)
	float broad;
	float light;       // the luminance of the ground's flat colour there (the land's grass or the cover's grounds, no picture): what a road's
	                   // light is held against (road_layer_base())
};

// The litter's, the moss's and the earth's colours (muted, earthy).
const vec3 GS_LITTER_COLOUR = vec3(0.34, 0.31, 0.24);
const vec3 GS_MOSS_TINT = vec3(0.86, 0.98, 0.84);
const vec3 GS_EARTH = vec3(0.43, 0.38, 0.29);
const vec3 GS_MUD = vec3(0.31, 0.28, 0.22);
const vec3 GS_STONES = vec3(0.47, 0.45, 0.40);

// How sharply two grounds meet by their pictures' heights (smaller is sharper): the litter between the grass blades.
const float GS_BLEND_DEPTH = 0.18;

// Height blend: the share of `b` over `a` for a plain share `t`, by the two pictures' heights. Where t is 0 or 1 it stays.
float gs_height_mix(float t, float ha, float hb) {
	float a = ha + 1.0 - t;
	float b = hb + t;
	float top = max(a, b) - GS_BLEND_DEPTH;
	float wa = max(a - top, 0.0) * (1.0 - step(0.999, t));
	float wb = max(b - top, 0.0) * step(0.001, t);
	return wb / max(wa + wb, 1e-4);
}

vec3 gs_bump3(vec2 s) {
	return vec3(s.x, 0.0, s.y);
}

GroundPoint gs_plain(vec3 grass_palette, vec2 dx, vec2 dy) {
	GroundPoint gp;
	gp.on = false;
	gp.grass = grass_palette;
	gp.grass_ratio = vec3(1.0);
	gp.wood_floor = GS_LITTER_COLOUR;
	gp.marsh = srgb_in(marsh_color);
	gp.sand = srgb_in(shore_color);
	gp.grass_h = 0.4;
	gp.floor_h = 0.4;
	gp.grass_bump = vec3(0.0);
	gp.floor_bump = vec3(0.0);
	gp.marsh_bump = vec3(0.0);
	gp.sand_bump = vec3(0.0);
	gp.dx = dx;
	gp.dy = dy;
	gp.fine = 0.0;
	gp.broad = 0.0;
	gp.light = dot(grass_palette, COVER_LUMA);
	return gp;
}

// The luminance of the ground's flat colour at a point: the land's grass under the cover's grounds by their hold.
float gs_flat_light(vec3 grass_palette, CoverMix cm, vec2 xz) {
	vec3 flat_ground = cm.hold > 0.0 ? mix(grass_palette, cover_state(cover_flat(cm), cm, xz), cm.hold) : grass_palette;
	return dot(flat_ground, COVER_LUMA);
}

#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
#define GROUND_SURFACE

uniform bool ground_surface_on = false;
uniform sampler2DArray gs_albedo_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2DArray gs_normal_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;

// The layers (pack_ground.py's LAYERS), all ambientCG.
const int GS_GRASS_WILD = 0;   // Grass004: wild, drier meadow grass
const int GS_GRASS_SHORT = 1;  // Grass001: short grass with clover and small leaves
const int GS_GRASS_LUSH = 2;   // Grass003: dark lush grass (wet ground, hollows, marsh)
const int GS_WORN = 3;         // Ground037: thin grass, moss and bare earth in patches
const int GS_LITTER = 4;       // Ground023: soil with fallen leaves
const int GS_LEAVES = 5;       // ScatteredLeaves009: deep leaf litter
const int GS_PATH = 6;         // Ground103: packed earth with grit (trails, a road's dirt)
const int GS_GRAVEL = 7;       // Ground079S: fine gravel (a road's gravel, stony paths)
const int GS_MUD_LAYER = 8;    // Ground106: wet soil (marsh mud, wet paths)
const int GS_SAND = 9;         // Ground054: sand (the shore)
const int GS_HEATH = 10;       // Ground068: moss and red-brown earth (heath, brush)
const int GS_STONY = 11;       // Ground086: moss, earth and flat stones (stony hill ground)
// The table, a row a layer: how much of the picture's own hue stays (0 grey grain on the palette's colour, 1 the picture's);
// how hard its normal bends the light. Each picture's mean colour, which its grain is divided by, is cover_mean() (bake/cover_codecs.py
// LAYER_MEAN, pack_ground.py prints them).
// Layers 12-27 (FEAT.288's array; bake/cover_codecs.py LAYERS): rock, scree, tilled soil, cracked earth, granite, layered rock,
// dark rock, flagstones, cobbles, tiles, marble, planks, elven paving, cave rock, straw, spare.
const float GS_CHROMA[28] = float[](0.2, 0.3, 0.3, 0.3, 0.35, 0.2, 0.35, 0.3, 0.3, 0.4, 0.3, 0.3,
	0.55, 0.55, 0.65, 0.65, 0.55, 0.6, 0.55, 0.6, 0.6, 0.65, 0.55, 0.7, 0.65, 0.55, 0.7, 0.0);
const float GS_BUMP[28] = float[](0.55, 0.55, 0.55, 0.6, 0.8, 0.8, 0.7, 0.8, 0.6, 0.5, 0.6, 0.85,
	1.0, 1.0, 0.85, 0.95, 0.95, 0.95, 0.95, 0.85, 0.95, 0.75, 0.65, 0.85, 0.75, 0.95, 0.85, 0.0);
// How much of the broad picture shows under the fine one, near, a row a layer (the cover layers 12-26 keep more of their grain).
const float GS_BROAD[28] = float[](0.35, 0.35, 0.35, 0.35, 0.35, 0.35, 0.35, 0.35, 0.35, 0.35, 0.35, 0.35,
	0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.35);

// World units one picture covers: fine, and the broad scale under it.
const float GS_TILE = 3.2;
const float GS_TILE_BROAD = 13.7;
// The hexagons' blend: higher is sharper (fewer taps visibly mixed).
const float GS_HEX_SHARP = 6.0;

// A hex grid's three nearest centres for a point and its derivatives, each centre's random turn (cos, sin) and shift.
struct GsHex {
	vec2 uv0; vec2 uv1; vec2 uv2;
	vec2 t0; vec2 t1; vec2 t2;    // the turns (cos, sin)
	vec2 dx0; vec2 dy0; vec2 dx1; vec2 dy1; vec2 dx2; vec2 dy2;
	vec3 w;
};

uint gs_hash(ivec2 v) {
	uint h = uint(v.x) * 1597334677u ^ uint(v.y) * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	h ^= h >> 13u;
	return h * 3266489917u ^ (h >> 16u);
}

vec2 gs_turned(vec2 v, vec2 t) {
	return vec2(t.x * v.x - t.y * v.y, t.y * v.x + t.x * v.y);
}

// The turn and shift of hexagon `v`.
void gs_cell(ivec2 v, vec2 uv, vec2 dx, vec2 dy, out vec2 at, out vec2 turn, out vec2 ddx, out vec2 ddy) {
	uint h = gs_hash(v);
	float angle = float(h & 1023u) / 1024.0 * 6.2831853;
	turn = vec2(cos(angle), sin(angle));
	vec2 shift = vec2(float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) / 1024.0;
	at = gs_turned(uv, turn) + shift;
	ddx = gs_turned(dx, turn);
	ddy = gs_turned(dy, turn);
}

// The hexagons round `uv` (in pictures); dx, dy its derivatives; `square` no hexagons at all: the picture laid straight (paving: turned or
// shifted tiles broke its joints into blurry blocks, the user's "pixelated brick pattern" of 2026-11-17).
GsHex gs_hex_turned(vec2 uv, vec2 dx, vec2 dy, bool square) {
	GsHex g;
	if (square) {
		// paving: the picture laid straight, one tap (the three alike, the first weighing all): its joints run on unbroken
		g.uv0 = uv; g.uv1 = uv; g.uv2 = uv;
		g.t0 = vec2(1.0, 0.0); g.t1 = g.t0; g.t2 = g.t0;
		g.dx0 = dx; g.dy0 = dy; g.dx1 = dx; g.dy1 = dy; g.dx2 = dx; g.dy2 = dy;
		g.w = vec3(1.0, 0.0, 0.0);
		return g;
	}
	// Mikkelsen's TriangleGrid: the plane in equilateral triangles, the hexagons' centres at their corners.
	vec2 st = uv * 3.4641016;
	vec2 skewed = vec2(st.x, -0.57735027 * st.x + 1.15470054 * st.y);
	ivec2 corner_cell = ivec2(floor(skewed));
	vec3 f = vec3(fract(skewed), 0.0);
	f.z = 1.0 - f.x - f.y;
	float s = step(0.0, -f.z);
	float s2 = 2.0 * s - 1.0;
	g.w = vec3(-f.z * s2, s - f.y * s2, s - f.x * s2);
	ivec2 is = ivec2(int(s));
	gs_cell(corner_cell + is, uv, dx, dy, g.uv0, g.t0, g.dx0, g.dy0);
	gs_cell(corner_cell + ivec2(int(s), 1 - int(s)), uv, dx, dy, g.uv1, g.t1, g.dx1, g.dy1);
	gs_cell(corner_cell + ivec2(1 - int(s), int(s)), uv, dx, dy, g.uv2, g.t2, g.dx2, g.dy2);
	return g;
}

GsHex gs_hex(vec2 uv, vec2 dx, vec2 dy) {
	return gs_hex_turned(uv, dx, dy, false);
}

// The hexagons of a road's ground at `scale` units a picture (gs_road(), and gs_near_detail() on the very same ones): shifted apart
// from the grass's; paving (`square`) laid straight.
GsHex gs_road_hex(vec2 xz, vec2 dx, vec2 dy, float scale, bool square) {
	return gs_hex_turned(xz / scale + vec2(0.53, 0.19), dx / scale, dy / scale, square);
}

// A tap's normal (rg) as a vector along the picture's u and v, turned back into the hexagon's frame: x along +u (east),
// y along +v (south). NormalGL's green is up the picture, -v.
vec2 gs_slope(vec4 n, vec2 turn) {
	vec2 pic = vec2(n.r * 2.0 - 1.0, -(n.g * 2.0 - 1.0));
	// the inverse of gs_turned()
	return vec2(turn.x * pic.x + turn.y * pic.y, -turn.y * pic.x + turn.x * pic.y);
}

// One layer through the hexagons: rgb its colour over the layer's mean (about 1), a its height. With `bump` the slope
// along x east and y south (`slope`), else zero. Three taps (six with the normals).
vec4 gs_layer(GsHex g, int layer, bool bump, out vec2 slope) {
	slope = vec2(0.0);
	// A layer past the installed array (an older pack): its plain colour, never another layer's picture. WorldTerrain.ground_layers_problem()
	// says so loudly when the pack is bound.
	if (layer < 0 || layer >= textureSize(gs_albedo_map, 0).z) {
		return vec4(1.0, 1.0, 1.0, 0.4);
	}
	float l = float(layer);
	vec4 a0 = textureGrad(gs_albedo_map, vec3(g.uv0, l), g.dx0, g.dy0);
	vec4 a1 = textureGrad(gs_albedo_map, vec3(g.uv1, l), g.dx1, g.dy1);
	vec4 a2 = textureGrad(gs_albedo_map, vec3(g.uv2, l), g.dx2, g.dy2);
	vec3 w = pow(g.w, vec3(GS_HEX_SHARP)) * (vec3(a0.a, a1.a, a2.a) + 0.2);
	w /= max(w.x + w.y + w.z, 1e-5);
	vec4 c = a0 * w.x + a1 * w.y + a2 * w.z;
	if (bump) {
		slope = gs_slope(textureGrad(gs_normal_map, vec3(g.uv0, l), g.dx0, g.dy0), g.t0) * w.x
			+ gs_slope(textureGrad(gs_normal_map, vec3(g.uv1, l), g.dx1, g.dy1), g.t1) * w.y
			+ gs_slope(textureGrad(gs_normal_map, vec3(g.uv2, l), g.dx2, g.dy2), g.t2) * w.z;
		slope *= GS_BUMP[layer];
	}
	vec3 ratio = c.rgb / cover_mean(layer);
	float grey = dot(ratio, vec3(0.299, 0.587, 0.114));
	return vec4(mix(vec3(grey), ratio, GS_CHROMA[layer]), c.a);
}

// A layer at both scales, the fine one faded by `fine` and the broad by `broad` (each 0 skips its taps): rgb the ratio,
// a the height; `slope` from the fine scale only. Far off (the fine picture gone) the broad one keeps only part of its
// contrast and less of its hue, so a field from the orbit camera is not speckled.
vec4 gs_ground(GsHex fine_hex, GsHex broad_hex, int layer, float fine, float broad, out vec2 slope) {
	vec4 result = vec4(1.0, 1.0, 1.0, 0.4);
	slope = vec2(0.0);
	if (broad > 0.0) {
		vec2 unused;
		vec4 b = gs_layer(broad_hex, layer, false, unused);
		float grey = dot(b.rgb, vec3(0.299, 0.587, 0.114));
		b.rgb = mix(vec3(1.0), mix(vec3(grey), b.rgb, mix(0.5, 1.0, fine)), mix(0.55, 1.0, fine));
		result = mix(result, b, broad);
	}
	if (fine > 0.0) {
		vec4 f = gs_layer(fine_hex, layer, true, slope);
		result = mix(result, mix(f, result, GS_BROAD[clamp(layer, 0, 27)] * broad), fine);
		slope *= fine;
	}
	return result;
}

// Everything the ground surface says at a point (`shown` below: 1, or less where rock covers it). `grass_palette` is the land's grass there (its meadow and brush patches
// mixed in); the weights 0..1 of the grounds with pictures of their own: `wood`, `brush`, `stony`, `wet` (marsh or wet
// ground), `shore` (the sand band); `slope` the tangent of the ground's; `dx`, `dy` the derivatives of `xz` (taken
// outside any branch). The taps are taken only for the grounds with weight at the point, and only as near as a picture
// can show.
GroundPoint ground_point(vec2 xz, vec2 dx, vec2 dy, vec3 grass_palette, float wood, CoverMix cm, float slope,
		float wet, float shore, float crowns, float shown, vec4 near, vec4 far) {
	GroundPoint gp = gs_plain(grass_palette, dx, dy);
	gp.on = ground_surface_on;
	gp.light = gs_flat_light(grass_palette, cm, xz);
	if (!gp.on) {
		gp.grass = cover_accents(mix(grass_palette, cover_state(cover_flat(cm), cm, xz), cm.hold), cm, xz);
		gp.grass_ratio = gp.grass / max(grass_palette, vec3(0.02));
	}
	if (!gp.on) {
		return gp;
	}
	// How big a pixel is, in units: the fine picture is gone by about a third of a unit a pixel, the broad by two.
	float pixel = max(length(dx), length(dy));
	// `shown`: how much of the ground shows at all (0 under the mountain surface's full rock): its pictures fade with it.
	float fine = (1.0 - smoothstep(0.06, 0.3, pixel)) * shown;
	float broad = (1.0 - smoothstep(0.5, 2.2, pixel)) * shown;
	float afar = smoothstep(0.08, 0.6, pixel);
	gp.fine = fine;
	gp.broad = broad;
	GsHex fine_hex = gs_hex(xz / GS_TILE, dx / GS_TILE, dy / GS_TILE);
	GsHex broad_hex = gs_hex(xz / GS_TILE_BROAD + vec2(0.37, 0.71), dx / GS_TILE_BROAD, dy / GS_TILE_BROAD);
	// The land's noise varies a ground within its kind only (the cover map says which ground lies where, cover_ground.gdshaderinc).
	vec4 zone = texture(noise_map, xz / 173.0 + vec2(0.19, 0.61));
	vec4 spot = texture(noise_map, xz / 41.0 + vec2(0.83, 0.27));
	float grass_share = 1.0 - smoothstep(0.85, 1.0, wood);
	// Broad brightness and hue patches: sunnier swathes and darker, bluer-green ones.
	float swath = zone.a * 0.7 + spot.b * 0.3;
	vec3 tint = mix(vec3(0.95, 0.97, 0.97), vec3(1.03, 1.025, 0.97), smoothstep(0.3, 0.7, swath));
	tint *= mix(0.95, 1.04, near.a);
	// Where the cover says nothing: the land's own short grass, worn in patches and on slopes.
	float own = 1.0 - cm.hold;
	vec3 grass = vec3(1.0);
	vec3 bump = vec3(0.0);
	float gh = 0.4;
	vec3 grass_colour = grass_palette * tint;
	if (grass_share > 0.0 && own > 0.001) {
		vec2 s_short;
		vec4 g_short = gs_ground(fine_hex, broad_hex, GS_GRASS_SHORT, fine, broad, s_short);
		grass = g_short.rgb;
		gh = g_short.a;
		bump = gs_bump3(s_short);
		grass_colour = grass_palette * grass * tint;
		float worn_reach = spot.g * 0.7 + texture(noise_map, xz / 9.3 + vec2(0.41, 0.07)).b * 0.3 + slope * 0.6 - wet * 0.4;
		float worn = smoothstep(0.66, 0.82, worn_reach) * 0.7 * (1.0 - afar * 0.5);
		if (worn > 0.0) {
			vec2 s_worn;
			vec4 w_worn = gs_ground(fine_hex, broad_hex, GS_WORN, fine, broad, s_worn);
			vec3 earth = mix(grass_palette, GS_EARTH, 0.45) * w_worn.rgb * tint;
			float t = gs_height_mix(worn, gh, w_worn.a);
			grass_colour = mix(grass_colour, earth, t);
			bump = mix(bump, gs_bump3(s_worn), t);
			gh = mix(gh, w_worn.a, t);
		}
	}
	// The cover's grounds: up to three layers of the array, each its kind's muted colour by its tint, laid over one another by
	// their pictures' heights (gs_height_mix()), the heaviest first; then the state (cover_state()); the accents' patches over
	// the whole ground, the land's own grass too (cover_accents()).
	if (cm.hold > 0.0) {
		vec2 s0;
		vec4 g0 = gs_ground(fine_hex, broad_hex, cm.layers.x, fine, broad, s0);
		vec3 c = cover_layer_base(cm.layers.x) * cm.tint0 * g0.rgb;
		float h = g0.a;
		vec2 s = s0;
		float done = cm.weights.x;
		if (cm.layers.y >= 0 && cm.weights.y > 0.01) {
			vec2 s1;
			vec4 g1 = gs_ground(fine_hex, broad_hex, cm.layers.y, fine, broad, s1);
			float t = gs_height_mix(cm.weights.y / (done + cm.weights.y), h, g1.a);
			c = mix(c, cover_layer_base(cm.layers.y) * cm.tint1 * g1.rgb, t);
			h = mix(h, g1.a, t);
			s = mix(s, s1, t);
			done += cm.weights.y;
		}
		if (cm.layers.z >= 0 && cm.weights.z > 0.01) {
			vec2 s2;
			vec4 g2 = gs_ground(fine_hex, broad_hex, cm.layers.z, fine, broad, s2);
			float t = gs_height_mix(cm.weights.z / (done + cm.weights.z), h, g2.a);
			c = mix(c, cover_layer_base(cm.layers.z) * cm.tint2 * g2.rgb, t);
			h = mix(h, g2.a, t);
			s = mix(s, s2, t);
		}
		c = cover_state(c * tint, cm, xz);
		float t = gs_height_mix(cm.hold, gh, h);
		grass_colour = mix(grass_colour, c, t);
		gh = mix(gh, h, t);
		bump = mix(bump, gs_bump3(s) * (cm.bump / 0.6), t);
	}
	grass_colour = cover_accents(grass_colour, cm, xz);
	gp.grass = grass_colour;
	gp.grass_ratio = grass_colour / max(grass_palette, vec3(0.02));
	gp.grass_h = gh;
	gp.grass_bump = bump;
	vec4 g_lush = vec4(1.0, 1.0, 1.0, 0.4);
	vec2 s_lush = vec2(0.0);
	if (wet > 0.0) {
		g_lush = gs_ground(fine_hex, broad_hex, GS_GRASS_LUSH, fine, broad, s_lush);
	}
	// Marsh: lush wet grass with mud between, by height; the mud more in the wettest.
	if (wet > 0.0) {
		vec2 s_mud;
		vec4 mud = gs_ground(fine_hex, broad_hex, GS_MUD_LAYER, fine, broad, s_mud);
		vec3 marsh_palette = srgb_in(marsh_color);
		vec3 reeds = marsh_palette * g_lush.rgb * vec3(0.95, 1.0, 0.94) * tint;
		float mud_share = smoothstep(0.35, 0.75, spot.b * 0.6 + wet * 0.4);
		float t = gs_height_mix(mud_share * 0.8, g_lush.a, mud.a);
		gp.marsh = mix(reeds, mix(marsh_palette, GS_MUD, 0.6) * mud.rgb, t);
		gp.marsh_bump = mix(gs_bump3(s_lush), gs_bump3(s_mud), t);
	}
	// The shore's sand.
	if (shore > 0.0) {
		vec2 s_sand;
		vec4 sand = gs_ground(fine_hex, broad_hex, GS_SAND, fine, broad, s_sand);
		gp.sand = srgb_in(shore_color) * sand.rgb * mix(0.97, 1.03, near.a);
		gp.sand_bump = gs_bump3(s_sand);
	}
	// The forest floor: soil with fallen leaves, deep litter in drifts, moss in the damp, dappled by the crowns' shade;
	// from afar (and a little near) the crowns' dark dappled green over it, so a wood still reads as a wood from above
	// where its trees are few.
	vec3 canopy = srgb_in(forest_color) * mix(0.74, 1.12, smoothstep(0.25, 0.7, crowns));
	float canopy_share = mix(0.35, 0.92, smoothstep(0.02, 0.2, pixel));
	gp.wood_floor = canopy;
	if (wood > 0.0) {
		vec2 s_litter;
		vec4 litter = gs_ground(fine_hex, broad_hex, GS_LITTER, fine, broad, s_litter);
		vec3 floor_ratio = litter.rgb;
		float fh = litter.a;
		vec2 s = s_litter;
		float drift = smoothstep(0.45, 0.7, texture(noise_map, xz / 23.0 + vec2(0.07, 0.53)).r * 0.7 + far.b * 0.3);
		if (drift > 0.0) {
			vec2 s_leaves;
			vec4 leaves = gs_ground(fine_hex, broad_hex, GS_LEAVES, fine, broad, s_leaves);
			float t = gs_height_mix(drift, fh, leaves.a);
			floor_ratio = mix(floor_ratio, leaves.rgb * vec3(0.95, 0.93, 0.9), t);
			fh = mix(fh, leaves.a, t);
			s = mix(s, s_leaves, t);
		}
		// Moss and grass in the damp and the gaps: the wood's green over the litter, in patches.
		float moss = mix(0.3, 0.85, smoothstep(0.4, 0.7, spot.a * 0.6 + wet * 0.5 + (1.0 - crowns) * 0.3));
		vec3 litter_colour = GS_LITTER_COLOUR * floor_ratio;
		vec3 moss_colour = srgb_in(forest_color) * GS_MOSS_TINT * mix(vec3(1.0), floor_ratio, 0.6);
		vec3 floor_colour = mix(litter_colour, moss_colour, moss);
		floor_colour *= mix(0.82, 1.06, smoothstep(0.25, 0.7, crowns)) * mix(0.95, 1.04, near.a);
		float grain = dot(floor_ratio, vec3(0.299, 0.587, 0.114));
		gp.wood_floor = mix(floor_colour, canopy * mix(1.0, grain, 0.5), canopy_share);
		gp.floor_h = fh;
		gp.floor_bump = gs_bump3(s) * (1.0 - canopy_share * 0.5);
	}
	return gp;
}

// A road's ground at a point (road_surface.gdshaderinc): one layer of the array at `scale` units a picture (gs_road_hex(), paving
// `square`), and the broad scale under it only where the fine one fades: near, a broad picture four times the size laid the stones as
// big pale slabs over the real ones (2026-11-17). rgb its ratio over the layer's mean, a its height; `slope` its relief (x east, y
// south). Taken only on a way.
vec4 gs_road(GroundPoint gp, vec2 xz, int layer, float scale, bool square, out vec2 slope) {
	slope = vec2(0.0);
	if (!gp.on) {
		return vec4(1.0, 1.0, 1.0, 0.5);
	}
	GsHex fine_hex = gs_road_hex(xz, gp.dx, gp.dy, scale, square);
	float broad_scale = scale * 4.3;
	GsHex broad_hex = gs_hex_turned(xz / broad_scale + vec2(0.11, 0.87), gp.dx / broad_scale, gp.dy / broad_scale, square);
	return gs_ground(fine_hex, broad_hex, layer, gp.fine, gp.broad * mix(1.0, 0.2, gp.fine), slope);
}

// The ground's own detail over the baked land, near the camera (Graphics > Fine ground; FEAT.298 step 1, redone 2026-11-17 after
// the user's "the fine ground does not work", "covered by a smoothing second layer", "under the same muddy glass"): LandBake
// draws these pictures once into texels of 0.03-0.06 units (its finest level), at the mip of that texel, and ring 0 reads
// them back magnified; the play camera's pixel is 0.01-0.03 units and the first person's finer, so the pictures' grain is
// lost under a soft veil. Here each ground that lies at the point (gs_near_detail()'s `layers`: the cover's, the land's own
// grass, the forest floor, a way's earth; the heaviest two) is read twice on the very hexagons the bake read it on: at the
// pixel's size and at the bake texel's. Their ratio is what the bake lost (1 where the pixel is no finer than the texel), and
// the colour takes it whole, its relief the difference of the two slopes. So the near ground shows its real pictures, sharp,
// with their own contrast, and the far ground, already right in the bake, is not touched. Out to GS_NEAR_REACH from the
// camera (past the play camera's ground, its eye 30-40 units off). Up to 24 picture reads a pixel (two grounds, three taps
// each of colour and normal at two sizes), none past the reach. Graphics > Fine ground (GraphicsSettings.GROUND_FINE_KEY)
// sets ground_fine_on.
uniform bool ground_fine_on = true;
const vec2 GS_NEAR_REACH = vec2(60.0, 85.0);

// How much of the detail shows `eye_away` units from the camera (0 off).
float gs_detail_share(float eye_away) {
	if (!ground_surface_on || !ground_fine_on) {
		return 0.0;
	}
	return 1.0 - smoothstep(GS_NEAR_REACH.x, GS_NEAR_REACH.y, eye_away);
}

// How much of the finest scale shows for a pixel of `pixel` units, `eye_away` units from the camera (0 off): the roads' paving
// relief near the camera (road_surface.gdshaderinc).
const vec2 GS_NEAR_PIXEL = vec2(0.015, 0.075);
const vec2 GS_NEAR_CLOSE = vec2(24.0, 34.0);
float gs_near_share(float pixel, float eye_away) {
	if (!ground_surface_on || !ground_fine_on) {
		return 0.0;
	}
	return (1.0 - smoothstep(GS_NEAR_PIXEL.x, GS_NEAR_PIXEL.y, pixel)) * (1.0 - smoothstep(GS_NEAR_CLOSE.x, GS_NEAR_CLOSE.y, eye_away));
}

// What one layer lost in the bake on the hexagons `at_pixel` (the pixel's derivatives) and `at_texel` (the texel's): the colour's
// ratio, and `slope` the relief's difference.
vec3 gs_lost(GsHex at_pixel, GsHex at_texel, int layer, out vec2 slope) {
	vec2 s_fine;
	vec2 s_coarse;
	vec4 f = gs_layer(at_pixel, layer, true, s_fine);
	vec4 c = gs_layer(at_texel, layer, true, s_coarse);
	slope = s_fine - s_coarse;
	return clamp(f.rgb / max(c.rgb, vec3(0.05)), vec3(0.25), vec3(3.0));
}

// The detail the bake (texels of `texel` units) lost at `xz` (dx, dy its derivatives), at `share` (gs_detail_share()): the factor
// the colour takes, and `slope` what the relief adds to the normal (x east, z south). `layers` up to two grounds (-1 none) with
// their `weights`; a slot marked `way` is the road's ground, read on the hexagons gs_road() read it on (gs_road_hex(): `way_scale`,
// `way_square`; `way_lost` the power its lost detail is taken back at: more on paving whose joints are its picture's, less where
// the picture is only drawn stones' grain), the others on ground_point()'s. (It read every way as packed earth at 2.6 units, so
// paving near the camera took the earth's grain over its stones: the live ground no longer matched the baked one.)
vec3 gs_near_detail(vec2 xz, vec2 dx, vec2 dy, float texel, float share, ivec2 layers, vec2 weights, bvec2 way, float way_scale,
		bool way_square, float way_lost, out vec3 slope) {
	slope = vec3(0.0);
	if (share <= 0.0 || layers.x < 0) {
		return vec3(1.0);
	}
	// The bake read each picture as a pixel of `texel` units square: the pixel's own derivatives, each no shorter than that.
	vec2 cdx = dx * max(1.0, texel / max(length(dx), 1e-6));
	vec2 cdy = dy * max(1.0, texel / max(length(dy), 1e-6));
	vec3 factor = vec3(1.0);
	vec2 s_sum = vec2(0.0);
	float total = 0.0;
	for (int i = 0; i < 2; i++) {
		int layer = i == 0 ? layers.x : layers.y;
		float w = i == 0 ? weights.x : weights.y;
		if (layer < 0 || w <= 0.01) {
			continue;
		}
		// The hexagons the bake used for this ground (ground_point(); a way's: gs_road(), at its surface's scale and turns).
		bool on_way = i == 0 ? way.x : way.y;
		GsHex hex_pixel = on_way ? gs_road_hex(xz, dx, dy, way_scale, way_square) : gs_hex(xz / GS_TILE, dx / GS_TILE, dy / GS_TILE);
		GsHex hex_texel = on_way ? gs_road_hex(xz, cdx, cdy, way_scale, way_square) : gs_hex(xz / GS_TILE, cdx / GS_TILE, cdy / GS_TILE);
		vec2 s;
		vec3 lost = gs_lost(hex_pixel, hex_texel, layer, s);
		if (on_way) {
			lost = pow(lost, vec3(way_lost));
			s *= way_lost;
		}
		factor *= pow(lost, vec3(w));
		s_sum += s * w;
		total += w;
	}
	if (total <= 0.0) {
		return vec3(1.0);
	}
	// The weights' product above is a weighted geometric mean when they sum to 1; scaled so they do.
	factor = pow(factor, vec3(1.0 / total));
	slope = gs_bump3(s_sum / total) * share;
	return mix(vec3(1.0), factor, share);
}

#else

GroundPoint ground_point(vec2 xz, vec2 dx, vec2 dy, vec3 grass_palette, float wood, CoverMix cm, float slope,
		float wet, float shore, float crowns, float shown, vec4 near, vec4 far) {
	GroundPoint gp = gs_plain(grass_palette, dx, dy);
	gp.light = gs_flat_light(grass_palette, cm, xz);
	gp.grass = cover_accents(mix(grass_palette, cover_state(cover_flat(cm), cm, xz), cm.hold), cm, xz);
	gp.grass_ratio = gp.grass / max(grass_palette, vec3(0.02));
	return gp;
}

vec4 gs_road(GroundPoint gp, vec2 xz, int layer, float scale, bool square, out vec2 slope) {
	slope = vec2(0.0);
	return vec4(1.0, 1.0, 1.0, 0.5);
}

float gs_detail_share(float eye_away) {
	return 0.0;
}

float gs_near_share(float pixel, float eye_away) {
	return 0.0;
}

vec3 gs_near_detail(vec2 xz, vec2 dx, vec2 dy, float texel, float share, ivec2 layers, vec2 weights, bvec2 way, float way_scale,
		bool way_square, float way_lost, out vec3 slope) {
	slope = vec3(0.0);
	return vec3(1.0);
}

#endif
#endif
