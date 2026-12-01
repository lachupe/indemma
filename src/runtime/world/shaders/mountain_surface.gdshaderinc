// The mountains' surface (POC, branch poc/mountain-surface, 2026-10-21; the user: "pointy top, some green at the bottom, snow
// above, actual grey rocky colour and texture ... I would be happy to start with the snow, with the texture and surface"):
// on the land's mountain ground the rock is a texture (ambientCG Rock030, assets/mountain/README.md) sampled three ways
// (triplanar, so a steep face is not smeared) with its normal map lighting the land's relief shading, in strata that follow
// the height, broken by noise; scree (Gravel040) on the gentler slopes and below the faces; snow that holds on flats, north
// faces and hollows, and lets the rock show on ridges and steep faces, its edge eaten by the rock's own height map.
//
// Where it applies: `mountain_land()` -- the land round the mountains' rooms (world_country, WorldTerrain.country_image()),
// or high (rock_line), each line broken by the land's noise. Everywhere else the land is as before, except that any slope
// past what grass holds is the textured rock too.
//
// Forward+ and Mobile only: the land is at Compatibility's sampler limit (land_paint.gdshaderinc), so there the include
// declares nothing and MOUNTAIN_SURFACE stays undefined; world_terrain.gdshader draws the old rock and snow then.
// Included by world_terrain.gdshader after land_height() and the palette (rock_color, high_rock_color, scree_color,
// snow_color, noise_map, srgb_in()); reads its varying world_at (the drawn point), and mountain_point() only from the
// fragment stage (screen-space derivatives).
//
// The heights (FEAT.86 item 4): every height the surface reads -- `h`, the curvature's four land_height() reads -- is the
// land's: the height field holds its own detail (world.json height.detail_baked, required at load: BAKE.15) and
// land_height_far() adds no noise of its own, so the strata, the snow and the curvature follow the baked mountains. The
// near and far noise reads here are the surface's own breakups of its lines, not heights.
#ifndef MOUNTAIN_SURFACE_INCLUDED
#define MOUNTAIN_SURFACE_INCLUDED

#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
#define MOUNTAIN_SURFACE

#include "res://src/runtime/world/shaders/rock_parallax.gdshaderinc"

uniform bool mountain_surface_on = false;
// rgb the rock's colour as authored (sRGB, read as it is: every colour here is sRGB), a its height.
uniform sampler2D ms_rock_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D ms_scree_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
// The rock's normal (rg, x and y) and the scree's (ba); z rebuilt.
uniform sampler2D ms_normal_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
// The snow's normal (rg) and height (b).
uniform sampler2D ms_snow_map : filter_linear_mipmap, repeat_enable, hint_default_white;

// How many world units one picture of each covers (a room is 16).
const float MS_ROCK_TILE = 13.0;
// The rock's second, broader picture (the same one, larger and turned), blended over the first by a noise so the 13-unit
// repeat never reads as a grid.
const float MS_ROCK_TILE_BROAD = 29.0;
const float MS_SCREE_TILE = 4.5;
const float MS_SNOW_TILE = 6.0;
// How hard the pictures' normals bend the land's light (0 none, 1 the picture's own).
const float MS_ROCK_BUMP = 0.85;
const float MS_SCREE_BUMP = 0.5;
const float MS_SNOW_BUMP = 0.35;
// The slope (tangent) where rock takes over: on ordinary land as before (about 35-48 degrees), on mountain land far
// earlier (about 17-28), each moved by the noise and the rock's own height.
const vec2 MS_ROCK_SLOPE_LAND = vec2(0.7, 1.1);
const vec2 MS_ROCK_SLOPE_MOUNTAIN = vec2(0.30, 0.52);
// How far apart the height's sample points are for the curvature (units).
const float MS_CURVE_STEP = 8.0;
// The high range (FEAT.86 round 4b, the user: "bring some snow back on the high range"): how far the land must stand over
// its local valley floor (ms_valley_floor()) to count as the range, the most the snow line comes down there, and the
// height (over rock_line) from which it does, so a mid hill of mountain country (70 to 110 units, its floor 10 to 50
// below) stays bare while the range's peaks of 120 to 190 over the Redhorn take caps.
const vec2 MS_RANGE_PROMINENCE = vec2(55.0, 100.0);
const float MS_RANGE_DROP = 45.0;
const vec2 MS_RANGE_FROM = vec2(0.0, 30.0);
// The most the snow line moves for a point's own lie (north face, flat, hollow, sharp ridge), in units: the whole sum is held
// to this, so a middling hill's hollow never reaches the snow line (FEAT.86 item 1: the old 22-unit drop on mountain land plus
// flat 18, hollow 30 and north 14 put snow on hills 60 to 110 units below the line).
const float MS_SNOW_LIE_MOST = 16.0;
// How far under snow_line the snow can still lie: its noise (15 + 4), the lie (MS_SNOW_LIE_MOST), the range's drop and
// the edge (8), and a margin. Below it world_terrain.gdshader skips mountain_snow_share().
const float MS_SNOW_REACH = 15.0 + 4.0 + MS_SNOW_LIE_MOST + MS_RANGE_DROP + 8.0 + 7.0;
// Off mountain land the rock reaches its band (MS_ROCK_SLOPE_LAND.x, 0.7) only on a slope over 0.7 less the most the
// noise and the picture add (0.15 + 0.08 + 0.175): under this slope, with no face, mountain_point() reads no picture.
const float MS_ROCK_GATE = 0.25;
// Units of land a pixel over which the rock's bumps fade out (ms_rock_triplanar()'s `bump`): their normal reads stop past it.
const vec2 MS_BUMP_NEAR = vec2(0.5, 1.5);
// How deep the rock's hollows lie for its parallax (rock_parallax()), in units.
const float MS_ROCK_RELIEF = 0.85;

// What the surface works out for a point, handed between the steps in world_terrain.gdshader's fragment().
struct MountainPoint {
	float land;       // 0..1 how much this is mountain land
	float rock;       // 0..1 the rock's share
	float scree;      // 0..1 the scree's share (under the rock)
	float ridge;      // 0..1 convex: a crest, a spur
	float gully;      // 0..1 concave: a hollow, a gully
	float rock_height;// the rock picture's height here, 0..1
	float face;       // 0..1 where the drawn triangle faces otherwise than the land's smooth normal (a cut): ms_facing()
	vec3 facing;      // the normal the pictures are laid by and the slope is read from
	vec3 rock_colour;
	vec3 scree_colour;
	vec3 bumped;      // the normal the land is lit by, with the pictures' bumps
	vec2 dxz;         // the point's xz derivatives, taken before any branch, for the flat pictures' reads (textureGrad)
	vec2 dyz;
};

float ms_luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// A tangent-space normal from two stored channels.
vec3 ms_unpack(vec2 xy, float strength) {
	vec2 t = (xy * 2.0 - 1.0) * strength;
	return vec3(t, sqrt(max(1.0 - dot(t, t), 0.0)));
}

// The normal the surface lays its pictures by (FEAT.86 round 4, the stretched stripes on the cliffs of round 3's captures,
// door-8227-west): the land's normal (`normal`, world_terrain.gdshader's slope_normal) is the smooth field's, read a vertex
// apart from land_height(), but where ring 0 is cut (split_height(), ring0_snap()) or a vertex is let down (under a plate,
// along a footprint) the drawn triangles are a near-vertical face and flat shelves on either side of it, while the smooth
// normal leans like a ramp across all of them. The triplanar weights followed the smooth normal, so a face took a picture
// laid from above (and the `ground` height, which leaves the let-down out, did not change down it) and a shelf took one
// laid from the side: every texel drawn out across the face or the shelf, the stripes. Where the triangle (from the
// screen-space change of world_at) faces more than about 25 degrees otherwise than the smooth normal, its own facing takes
// over: a face gets the side projections and the rock, a shelf the projection from above; elsewhere, and past ring 0's
// pixels, the smooth normal stands (no facets). Out: `face` 0..1.
vec3 ms_facing(vec3 normal, out float face) {
	vec3 tri = cross(dFdx(world_at), dFdy(world_at));
	float size = length(tri);
	face = 0.0;
	if (size < 1e-7) {
		return normal;
	}
	tri /= size;
	tri *= dot(tri, normal) < 0.0 ? -1.0 : 1.0;
	// Near the camera only (a pixel under about a unit and a half of land): ring 0, where the cuts are; farther out the coarse
	// rings' triangles would light as facets.
	face = smoothstep(0.1, 0.25, 1.0 - dot(normal, tri)) * (1.0 - smoothstep(0.8, 1.6, length(fwidth(world_at.xz))));
	return normalize(mix(normal, tri, face));
}

// The normal the rock's pictures are laid by (FIX.264, the user at 8187: "the strange flat surfaces", sheer faces with the
// picture streaked down them): the drawn triangle's own facing wherever it stands steeper than the smooth normal says, in every
// ring. Past ring 0 the land is drawn a vertex every 4, 8 .. points, so a steep face is a few big triangles while the smooth
// normal, read from the fine heights, leans gently: the picture was laid from above and drawn out down the face. Only the
// pictures' projection takes it; the light keeps ms_facing()'s normal, so the far rings show no facets.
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

// How much of a point is mountain land: the country round the mountains' rooms, or high, never on a straight line.
float mountain_land(float country, float h, vec4 near, vec4 far) {
	float high = smoothstep(rock_line - 45.0, rock_line + 15.0, h + (far.g - 0.5) * 40.0 + (near.b - 0.5) * 12.0);
	return clamp(max(country, high), 0.0, 1.0);
}

// The land's curvature from its heights MS_CURVE_STEP apart: below 0 convex (a ridge), over 0 concave (a gully); about
// twice the slope on a sharp crest or a V. Four land_height() reads.
float ms_curvature(vec2 xz, float h) {
	float e = MS_CURVE_STEP;
	float sum = land_height(xz + vec2(e, 0.0)) + land_height(xz - vec2(e, 0.0))
		+ land_height(xz + vec2(0.0, e)) + land_height(xz - vec2(0.0, e));
	return (sum - 4.0 * h) / e;
}

// Strata: bands that follow the height, never a level line. Each region (a few hundred units) has its own dip, up to
// about 14 degrees, in its own direction, and its own band thickness (10 to 24 units); the bands are warped by the land's
// noise at three scales (up to about 12 units), each band eases into the next. Thin darker bedding lines, in stretches,
// and each band a ledge: its foot in the shadow of the band above, its top catching the light. Whole on cliffs (past about
// 48 degrees). On the 30-48 degree faces (FEAT.86 item 2) only in outcrops: patches of a few tens of units, more on a
// ridge, weaker, so no band runs round a hill -- whole, they drew rings like a contour map seen from above (the captures
// of 2026-10-21). About 0.7..1.15, multiplies the rock; `slope` the tangent of the ground's; `dip_scale` the region's strata_dip (FEAT.91 package 14: 1 as everywhere, 0 level,
// 2 twice as steep), from region_rock().
float ms_strata(vec2 xz, float h, float slope, float ridge, float dip_scale) {
	vec4 region = texture(noise_map, xz / 431.0 + vec2(0.29, 0.83));
	vec2 dip = (region.rg - 0.5) * 0.5 * dip_scale;
	float thick = mix(10.0, 24.0, smoothstep(0.25, 0.75, region.b));
	float warp = (texture(noise_map, xz / 137.0 + vec2(0.47, 0.19)).g - 0.5) * 16.0
		+ (texture(noise_map, xz / 71.0 + vec2(0.13, 0.57)).r - 0.5) * 9.0
		+ (texture(noise_map, xz / 19.0 + vec2(0.71, 0.29)).b - 0.5) * 2.6;
	float level = h + warp + dot(xz, dip);
	// Two band sets, a broad one (the region's thickness) and a fine one (a quarter of it), each band its own shade.
	float broad = level / thick;
	float fine = level / (thick * 0.27);
	float into_next = smoothstep(0.65, 1.0, fract(broad));
	float shade_broad = mix(textureLod(noise_map, vec2(floor(broad) * 0.137, 0.41), 0.0).g,
		textureLod(noise_map, vec2((floor(broad) + 1.0) * 0.137, 0.41), 0.0).g, into_next);
	float shade_fine = textureLod(noise_map, vec2(floor(fine) * 0.291, 0.77), 0.0).a;
	float edge = abs(fract(broad) - 0.5) * 2.0;           // 1 at a band's line
	// A bedding line only in stretches (two noises along it), its width wandering, so it is a broken crack, not a contour.
	float stretch = smoothstep(0.5, 0.72, texture(noise_map, xz / 23.0).g * 0.6 + texture(noise_map, xz / 6.3 + vec2(0.41, 0.17)).r * 0.4);
	float bedding = smoothstep(0.9 - 0.06 * stretch, 0.98, edge) * stretch;
	float ledge = mix(0.86, 1.04, smoothstep(0.0, 0.3, fract(broad)));
	// The fine bands, a few units apart up the face, only on the near-vertical (past about 70 degrees): on a steep hillside
	// seen from above they packed into a wood grain of rings.
	float fine_share = smoothstep(2.6, 4.0, slope);
	float s = mix(0.8, 1.12, shade_broad) * mix(1.0, mix(0.96, 1.03, shade_fine), fine_share) * (1.0 - 0.24 * bedding) * ledge;
	// Whole only on the steepest faces (about 58 to 69 degrees and over): from 48 the fine bands, a few units apart up the
	// face, still drew rings round the pass's steep hills seen from above (round 4's captures, pass-close).
	float cliff = smoothstep(1.6, 2.6, slope);
	// The 30-58 degree faces: only the bedding lines, in short broken stretches, within outcrop patches -- no band's shade
	// and no ledge, which drew a fingerprint of rings over the pass's hillsides from above (round 4's first try).
	float outcrop = smoothstep(0.5, 0.68, texture(noise_map, xz / 230.0 + vec2(0.37, 0.71)).r * 0.7
		+ texture(noise_map, xz / 61.0 + vec2(0.11, 0.89)).b * 0.3 + ridge * 0.2);
	float short_runs = smoothstep(0.55, 0.7, texture(noise_map, xz / 9.0 + vec2(0.83, 0.47)).r);
	float mid = smoothstep(0.55, 0.85, slope) * outcrop * (1.0 - cliff * 0.7);
	return mix(1.0, s, cliff) * (1.0 - 0.3 * bedding * short_runs * mid);
}

// One projection's bump in world space: the picture's slope (red along +u, green up the picture, -v) laid along the
// world directions `along_u` and `up_v` the projection gives +u and -v, the picture turned by `turn` (cos, sin) with them.
vec3 ms_bump(vec2 slope, vec3 along_u, vec3 up_v, vec2 turn) {
	vec3 u = turn.x * along_u + turn.y * up_v;
	vec3 g = -turn.y * along_u + turn.x * up_v;
	return slope.x * u + slope.y * g;
}

// The rock picture sampled the two ways the normal faces most and blended by it; its normals laid on the ground's (UDN
// blend). rgb colour, a height; `bumped` the world normal with its bumps. Four reads near, two where `bump` is 0. Each
// side's u runs with the face's own right hand (`side`, the sign of the normal), so no face shows the picture mirrored and
// every bump leans the right way; `turn` rotates the pictures (cos, sin) and `shift` offsets them (the broad scale).
// The weights are the old three-way ones less the least axis's (biplanar, the laptop's frame cost of 2026-10-23: two of the
// three reads of each picture), so an axis fades to nothing where it hands over to another and no seam shows. `dpdx`,
// `dpdy` the point's derivatives, taken where every pixel of a quad runs (textureGrad), as the axes change per pixel.
vec4 ms_rock_triplanar(vec3 p, vec3 n, vec3 proj, vec3 dpdx, vec3 dpdy, float tile, vec2 turn, vec2 shift, float bump, out vec3 bumped) {
	vec3 a = pow(abs(proj), vec3(4.0));
	float least = min(a.x, min(a.y, a.z));
	// An array, not a vector, indexed by the axes below (no vector indexed by a variable: OpVectorExtractDynamic).
	float w[3] = float[](a.x - least, a.y - least, a.z - least);
	// The two axes kept: the most and the middle one (the least one's weight is 0 now); the two never coincide.
	int first = a.x >= a.y && a.x >= a.z ? 0 : (a.y >= a.z ? 1 : 2);
	int last = a.x < a.y && a.x < a.z ? 0 : (a.y < a.z ? 1 : 2);
	int second = 3 - first - last;
	vec3 side = vec3(proj.x < 0.0 ? -1.0 : 1.0, proj.y < 0.0 ? -1.0 : 1.0, proj.z < 0.0 ? -1.0 : 1.0);
	mat2 r = mat2(vec2(turn.x, turn.y), vec2(-turn.y, turn.x));
	// Seen from outside, a face's right hand is -z for +x, +x for +z, +x from above (north up the picture).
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

// The rock's colour: the picture's, mostly greyed and pitched to the palette's rock, with the heights' paler rock in broad
// patches and the strata over it.
vec3 ms_rock_colour(vec3 picture, vec2 xz, float h, float slope, float ridge) {
	vec3 grey = mix(vec3(ms_luma(picture)), picture, 0.18);
	float patches = texture(noise_map, xz / 97.0).g;
	// the region's rock and its paler heights (FEAT.91 package 14: the Misty Mountains' grey granite, the Redhorn's red stone)
	vec4 own = region_rock(xz);
	vec3 tone = mix(own.rgb, region_high(own.rgb), smoothstep(0.35, 0.85, patches) * 0.6);
	// The picture's mean is about 0.30 (measured); the palette's rock, a touch lighter, is the mean it is pitched to.
	vec3 c = grey / 0.30 * tone * 1.08;
	return c * ms_strata(xz, h, slope, ridge, own.a);
}

// Everything but the snow: the mountain land's share, the rock and scree and their colours, the bumped normal.
// `country` is world_country's mountain share (0 without it).
// `face_hint` is the land's rock face there (rock_face()), which takes the rock's colour.
MountainPoint mountain_point(vec2 xz, float h, vec3 normal, float country, float face_hint, vec4 near, vec4 far, vec3 eye) {
	MountainPoint m;
	m.land = mountain_land(country, h, near, far);
	vec3 p = vec3(xz.x, h, xz.y);
	m.facing = ms_facing(normal, m.face);
	// On a face the pictures are laid by where the face really stands (world_at): the land's `ground` leaves out what lowers
	// a vertex under a plate, along a footprint or on a ring's skirt, which is what most faces are made of.
	p.y = mix(h, world_at.y, m.face);
	vec3 n = m.facing;
	float slope = length(n.xz) / max(n.y, 0.001);
	// The point's derivatives for the pictures' reads (before any branch), and how near it is: the rock's bumps fade out
	// from half a unit of land a pixel to one and a half, where a 13-unit picture's relief is a few texels a pixel.
	vec3 dpdx = dFdx(p);
	vec3 dpdy = dFdy(p);
	m.dxz = dpdx.xz;
	m.dyz = dpdy.xz;
	float bump_near = 1.0 - smoothstep(MS_BUMP_NEAR.x, MS_BUMP_NEAR.y, max(length(dpdx), length(dpdy)));
	// Gentle ground off mountain land with no face shows no rock, scree or stone: none of the pictures is read there
	// (MS_ROCK_GATE). The rock's colour is its mean pitched to the palette, for a cliff of a room laid in it.
	if (m.land <= 0.0 && slope < MS_ROCK_GATE && m.face <= 0.0 && face_hint <= 0.0) {
		m.rock = 0.0;
		m.scree = 0.0;
		m.ridge = 0.0;
		m.gully = 0.0;
		m.rock_height = 0.5;
		m.rock_colour = ms_rock_colour(vec3(0.30), xz, h, slope, 0.0);
		m.scree_colour = srgb_in(scree_color);
		m.bumped = n;
		return m;
	}
	float k = ms_curvature(xz, h);
	m.ridge = smoothstep(0.08, 0.5, -k);
	m.gully = smoothstep(0.08, 0.5, k);
	// Two scales of the rock: the fine one turned 25 degrees (Rock030's layers, level on every face, drew rings round each
	// hill like a contour map from above) and a broad one turned by a sixth of a turn and shifted, mixed by a noise of
	// about 90 units (the broad one 15 to 40 %: more, and at 57 units its layers swirled round the hills from above),
	// so neither picture's repeat lines up into a grid.
	vec3 fine_normal;
	vec3 broad_normal;
	vec3 proj = ms_projection(n);
	// Near the camera the pictures are read where the eye's ray meets the rock's height (not in the land's bake, seen from straight above).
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
	vec3 rock_normal = normalize(mix(fine_normal, broad_normal, scales * 0.6));
	m.rock_height = rock.a;
	m.rock_colour = ms_rock_colour(rock.rgb, xz, p.y, slope, m.ridge);
	// The rock's relief in its colour (the user, 2026-10-22: "more spikey ... more rocky feelings"): the picture's deepest
	// parts and the gullies in shadow, the crests a touch lit, and cracks -- the ridged noise's thin crests, broken by
	// another noise, wandering, never on a cell's line -- darker still. Not on a cut's face, where the noise would be
	// drawn out down the face.
	float crevice = 1.0 - smoothstep(0.1, 0.42, rock.a);
	vec4 crack_noise = texture(noise_map, xz / 43.0 + vec2(0.29, 0.61));
	float crack = smoothstep(0.86, 0.95, crack_noise.b) * smoothstep(0.35, 0.6, texture(noise_map, xz / 157.0 + vec2(0.71, 0.13)).r)
		* (1.0 - m.face);
	m.rock_colour *= (1.0 - 0.25 * crevice) * (1.0 - 0.16 * m.gully) * (1.0 + 0.06 * m.ridge) * (1.0 - 0.38 * crack);
	// the face's kind: earth, sandstone or ice where the bake says so (soft_face(), world_terrain.gdshader; FEAT.91 package 6)
	m.rock_colour = soft_face(m.rock_colour, xz, p.y, max(m.face, smoothstep(0.6, 1.0, slope)));
	// Scree, laid flat (one picture from above): grey-brown grit, a touch warmer than the rock, the palette's scree.
	vec2 scree_uv = xz / MS_SCREE_TILE;
	vec4 scree = textureGrad(ms_scree_map, scree_uv, m.dxz / MS_SCREE_TILE, m.dyz / MS_SCREE_TILE);
	vec3 scree_grey = mix(vec3(ms_luma(scree.rgb)), scree.rgb, 0.45);
	m.scree_colour = scree_grey / 0.39 * srgb_in(scree_color) * mix(0.9, 1.06, far.b);
	vec3 scree_bump = ms_unpack(textureGrad(ms_normal_map, scree_uv, m.dxz / MS_SCREE_TILE, m.dyz / MS_SCREE_TILE).ba, MS_SCREE_BUMP);
	// Where the rock takes over: the threshold by the land, moved by a broad and a fine noise, lower on a ridge, higher in
	// a gully; the picture's height breaks the edge into the rock's own shapes (crevices go last).
	vec2 band = mix(MS_ROCK_SLOPE_LAND, MS_ROCK_SLOPE_MOUNTAIN, m.land);
	float wander = (near.g - 0.5) * 0.3 + (texture(noise_map, xz / 9.0 + vec2(0.17, 0.63)).r - 0.5) * 0.16;
	float rock_reach = slope + wander + (rock.a - 0.5) * 0.35 + m.ridge * 0.22 * m.land - m.gully * 0.12;
	// High on a mountain the rock shows on gentler ground too, its line broken.
	float high = smoothstep(rock_line, rock_line + 50.0, h + (far.r - 0.5) * 40.0) * m.land;
	rock_reach += high * 0.25;
	m.rock = smoothstep(band.x, band.y, rock_reach);
	// Outcrops: on mountain land the rock breaks through the grass and the scree of the middling slopes too, in knots of a
	// few to a few tens of units (two noises), most on a crest or a spur, none in a hollow; the picture's height breaks
	// their edges into the rock's own shapes.
	float knots = texture(noise_map, xz / 110.0 + vec2(0.83, 0.29)).r * 0.55 + texture(noise_map, xz / 37.0 + vec2(0.07, 0.51)).b * 0.45;
	float outcrop = smoothstep(0.64, 0.74, knots + m.ridge * 0.2 + (rock.a - 0.5) * 0.3 - m.gully * 0.2)
		* smoothstep(0.18, 0.35, slope) * m.land;
	m.rock = max(m.rock, outcrop);
	// A cut's face is rock (the triangle standing steep where the smooth slope says less).
	m.rock = max(m.rock, m.face * smoothstep(1.0, 1.6, slope));
	// Scree: on mountain land's middling slopes, more in gullies and high up, under the rock; its edge from the grit's
	// own height and the noise. The lowest, flattest ground stays green ("some green at the bottom").
	float low = 1.0 - smoothstep(rock_line - 55.0, rock_line - 5.0, h + (far.g - 0.5) * 50.0);
	// Fans of scree below the faces: the hollows of the steeper ground (concave and middling steep) gather it.
	float fan = m.gully * smoothstep(0.2, 0.55, slope);
	float scree_reach = slope * 1.6 + m.gully * 0.35 + fan * 0.45 + high * 0.5 + (scree.a - 0.5) * 0.4 + (near.r - 0.5) * 0.45 - low * 0.45;
	m.scree = smoothstep(0.25, 0.55, scree_reach) * m.land * (1.0 - m.rock);
	m.scree_colour *= 1.0 - 0.18 * m.gully;
	// Boulders lying on the scree and the grass of mountain land, more in the fans: the cellular noise's cells (about 3 and 2
	// units apart), a stone where a cell's point is, with its shadow round it; in clusters (a broad noise), never on a face.
	vec2 stones = vec2(texture(noise_map, xz / 47.0 + vec2(0.19, 0.37)).g, texture(noise_map, xz / 31.0 + vec2(0.63, 0.81)).g);
	float stone_d = min(stones.x, stones.y + 0.04);
	float cluster = smoothstep(0.5, 0.75, texture(noise_map, xz / 113.0 + vec2(0.41, 0.23)).r + fan * 0.35 + m.scree * 0.15)
		* m.land * (1.0 - m.rock) * (1.0 - m.face);
	float stone = (1.0 - smoothstep(0.1, 0.16, stone_d)) * cluster;
	float stone_shadow = (1.0 - smoothstep(0.16, 0.26, stone_d)) * (1.0 - stone) * cluster;
	vec3 stone_colour = m.rock_colour * mix(0.85, 1.15, smoothstep(0.0, 0.12, 0.12 - stone_d));
	m.scree_colour = mix(m.scree_colour * (1.0 - 0.35 * stone_shadow), stone_colour, stone);
	// The stones show on the grass too: as scree there (the land lays m.scree over its grass).
	m.scree = max(m.scree, max(stone, stone_shadow * 0.6));
	// The light's normal: the rock's bumps on the rock, the scree's on the scree.
	vec3 scree_world = normalize(vec3(scree_bump.x, 0.0, -scree_bump.y) + n * scree_bump.z);
	m.bumped = normalize(mix(n, mix(scree_world, rock_normal, smoothstep(0.0, 0.6, m.rock)), max(m.rock, m.scree)));
	return m;
}

// The snow over the land: by height, held on flats, north faces and hollows, gone from ridges and steep faces, its edge
// eaten by the rock's height (snow lies in the cracks first, the knobs go bare). Out: its share; `bumped` takes the
// snow's own normal where it lies.
//
// The line (FEAT.86 item 1): the palette's snow_line, the height the high ranges' snowy rooms stand at, the same on mountain
// land as off it; a point's own lie moves it by at most MS_SNOW_LIE_MOST, so a mid hill of mountain country (its rooms below
// the snow) keeps no cap, and the land's noise breaks the line by up to about 15 units.
// The local valley floor: the lowest of the land's coarse heights (height.bin, world_height_at()) on two rings round the
// point, about 6 and 14 cells out, eased a third towards their mean, so one ravine does not make a hill a peak. Eight reads.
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
	// A sharp ridge (convex and steep-sided) blows bare; a broad summit (convex but gentle) keeps its cap.
	float sharp = m.ridge * smoothstep(0.45, 0.95, slope);
	float lie = clamp(8.0 * north + 7.0 * flat_ground + 12.0 * m.gully - 20.0 * sharp, -MS_SNOW_LIE_MOST, MS_SNOW_LIE_MOST);
	// The high range: high, and standing well over its valley floor -- the line comes down there.
	float range = smoothstep(MS_RANGE_PROMINENCE.x, MS_RANGE_PROMINENCE.y, h - ms_valley_floor(xz))
		* smoothstep(rock_line + MS_RANGE_FROM.x, rock_line + MS_RANGE_FROM.y, h + (far.g - 0.5) * 20.0) * m.land;
	float line = h + (far.r - 0.5) * 30.0 + (near.a - 0.5) * 8.0 + lie + MS_RANGE_DROP * range;
	float lies = smoothstep(snow_line - 8.0, snow_line + 8.0, line);
	// What a slope holds: steeper bare, the rock's height choosing which parts first; a gully (a couloir) holds snow far
	// steeper than open rock, a ledge (flat within the steep) holds it, and well above the line more holds everywhere.
	// The high ranges (FEAT.86 item 1: they keep their caps) hold it far steeper.
	float above = smoothstep(snow_line + 5.0, snow_line + 70.0, line);
	// On the range a gully is a couloir, white far up its steep sides, and the steep rock keeps patches on its ledges (a
	// broken noise of a few units, the rock picture's hollows first).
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

// The snow's colour: the palette's, a cold shade on north faces and in hollows, the snow picture's height a soft grain.
vec3 mountain_snow_colour(vec2 xz, vec3 normal, MountainPoint m) {
	float north = clamp(-normal.z, 0.0, 1.0);
	vec3 c = mix(srgb_in(snow_color), vec3(0.74, 0.78, 0.84), north * 0.55 + m.gully * 0.2);
	return c * mix(0.94, 1.03, textureGrad(ms_snow_map, xz / MS_SNOW_TILE, m.dxz / MS_SNOW_TILE, m.dyz / MS_SNOW_TILE).b);
}

#endif
#endif
