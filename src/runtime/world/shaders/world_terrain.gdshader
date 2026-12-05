shader_type spatial;
// The land and the sea between and around MUME's rooms (WorldTerrain), made here rather than
// painted: each ring of a clipmap, a grid a level finer near the camera than the ring round it,
// raised to the world surface's heights (the bake's, its own detail baked in), and coloured by what the
// land is (the baked classes: forest, marsh, water, roads), how high it stands and how steep it is --
// grass, forest floor, marsh, scree, rock, snow, shore, water and tracks -- in the world's muted
// palette. Unshaded, as the distant map's tiles it meets are, and lit here as the renderer lights the
// rooms' ground (lit_as_rooms(), MapLighting.flat_light()), so that a colour of the land comes out as the
// same colour on a room beside it: the hour and the weather arrive through the rooms' own light, slopes
// are lit from the north-west as on a relief map and by the sun as a room's slope is (slope_light.gdshaderinc),
// and underground the far land goes dark with the rest.
// Graphics > Land light, Natural (FEAT.382 C; LAND_LIT, a variant LandBake.variant() makes): the renderer lights the land as it
// lights a room -- the sun with its shadows, the ambient (the sky's share of it in Natural: MapLighting.apply_land_light()),
// fog, SSAO, SSIL, SDFGI -- from the colour, normal, roughness and specular worked out below; the relief map's light stays only
// as the camera reads the map (relief_share). Map, the default, is the unshaded land as it always was.
#ifdef LAND_LIT
render_mode cull_back, diffuse_burley;
#else
render_mode unshaded, cull_back, shadows_disabled;
#endif

#include "res://src/runtime/world/shaders/world_surface.gdshaderinc"
#include "res://src/runtime/world/shaders/slope_light.gdshaderinc"
#include "res://src/runtime/world/shaders/edge_wander.gdshaderinc"
#include "res://src/runtime/world/shaders/road_line.gdshaderinc"
#include "res://src/runtime/world/shaders/water.gdshaderinc"
#include "res://src/runtime/world/shaders/water_level.gdshaderinc"
#include "res://src/runtime/world/shaders/ground_cover.gdshaderinc"
#include "res://src/runtime/world/shaders/land_codecs.gdshaderinc"

// What the land is, two texels a cell: forest in red, marsh in green, water in blue (the sea and
// lakes LAND_WATER_SEA, rivers LAND_WATER_RIVER), roads in alpha (land_codecs.gdshaderinc).
uniform sampler2D world_classes : filter_linear_mipmap, repeat_disable;
// The sea apart from the lakes (FEAT.54, the bake's sea mask): 1 on the sea's water, 0 on lakes and land; white, all the
// water the sea, where the surface has no mask.
uniform sampler2D world_sea_mask : hint_default_white, filter_linear_mipmap, repeat_disable;
// How much of the mountains' ground a cell is, one texel a cell (WorldTerrain.country_image(), TODO FIX.82): a room of
// the mountains and the land round it, fading out over a few cells.
uniform sampler2D world_country : filter_linear, repeat_disable;
uniform bool country_on = false;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
// The regions' rock (FEAT.91 package 14, WorldTerrain.region_rock_image()), one texel a cell: rgb the rock's colour (sRGB), a the
// strata's dip over 2. Forward+ and Mobile only (Compatibility is at its sampler limit; its rock stays the palette's).
uniform sampler2D world_region_rock : filter_linear, repeat_disable;
uniform bool region_rock_on = false;
#endif
// A few texels a cell of the box (WorldTerrain.MASK_TEXELS each way, read here from the mask's own size),
// set inside the rectangle of a room of the level drawn: its tile or its view is there, and the land gives
// way to it; the rooms seen from the eyes come apart (sight_mask). Its mipmaps say how near rooms are, which calms the
// detail.
uniform sampler2D room_mask : filter_linear_mipmap, repeat_disable;
// Tiling noise made once (WorldTerrain.noise_image()): mottling in red, cells in green, ridges in
// blue, grain in alpha.
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
// The rooms of level 0 not built in detail, which the land draws as ground in their colours (WorldTerrain, FIX.22):
// one texel a cell of the box, the colour the room's tile has in rgb and its ground's kind in a (ROOM_KIND_STEP
// * (terrain_type + 1) / 255; 0 where no room is drawn), and the widths of its roads, west, north, east, south,
// ROAD_STEP to a unit. Off (rooms_drawn) where the land draws no rooms: on a storey with no ground floor under it.
uniform bool rooms_drawn = false;
uniform sampler2D room_grounds : filter_nearest, repeat_disable;
uniform sampler2D room_roads : filter_nearest, repeat_disable;
// Where each of those roads crosses into the room beside it, along its side from the side's middle (the room's floor's
// road_offsets, MapTerrain.road_leaves()): ROAD_OFFSET_STEP to a unit about ROAD_OFFSET_ZERO, x for a north or south
// side and y (south) for a west or east one. Set with room_roads, always.
uniform sampler2D room_offsets : filter_nearest, repeat_disable;
// The texels of the mask round the character that rooms built in detail cover (WorldTerrain.update_detail()), and
// where that box lies in the mask's texels (x, y) and its size (z, w): the land gives way to those rooms only.
uniform sampler2D detail_mask : filter_nearest, repeat_disable;
uniform ivec4 detail_box = ivec4(0);
// The rooms seen from the character's eyes that were not entered (WorldTerrain.update_sight()), kept out of room_mask:
// over a box of its texels (x, y where it lies, z, w its size), in r the mark room_mask takes with them where they
// change it (0 elsewhere), and in g by how much. Off
// (sight_on) while none is seen.
uniform sampler2D sight_mask : filter_linear_mipmap, repeat_disable;
uniform ivec4 sight_box = ivec4(0);
uniform bool sight_on = false;
// The grid over the rooms the land draws, as the tiles drew it (MapHorizon.set_grid()).
uniform bool room_grid = false;
// The grid's soft mode (FEAT.385): lines only over cells that hold a room (room_mask at the cell's middle), and fainter.
uniform bool room_grid_soft = false;
// This ring: the spacing of its vertices, and the square the next finer ring covers, which this
// one leaves to it (xy its lowest corner, zw its highest; empty for the finest).
uniform float spacing = 2.0;
uniform vec4 inner = vec4(0.0);
uniform float ring_half = 96.0;
// The ring's middle in world XZ (WorldTerrain.follow_point()): ring 0 drawn as tiles (Ring0Tiles) is many nodes on one square.
uniform vec2 ring_centre = vec2(0.0);
// The spacing of the ring outside this one, which its outer band eases to (WorldTerrain.ring_coarse()), and how far the
// skirt round its edge hangs (WorldTerrain.SKIRT_FINE): vertex colour red is 1 on the skirt's vertices.
uniform float coarse = 8.0;
uniform float skirt_depth = 2.0;
// Where the land is flat it lies this far below the rooms' floors, so the tiles win where they meet.
uniform float base = -0.3;
// The cells whose ground is the solved surface's and has no plate over it (WorldTerrain.show_owned(), R2): one texel a cell
// of the box, 255 there. The land lies at its heights there (no `base`), and draws the ground itself.
uniform sampler2D world_owned : filter_nearest, repeat_disable;
uniform bool owned_on = false;
// The land dissolves over this many cells towards the box's edge instead of ending in a line.
uniform float edge_cells = 48.0;
// As for the distant map (MapHorizon.set_darkness, set_tint).
uniform float darkness = 0.0;
uniform vec2 focus = vec2(0.0);
uniform float reach = 400.0;
uniform vec3 sky_tint = vec3(1.0);
// The palette, from MapRoomView.COLORS and data/world/bake.json, in sRGB as every colour here (to_output()).
uniform vec3 grass_color : source_color = vec3(0.416, 0.451, 0.341);
uniform vec3 meadow_color : source_color = vec3(0.435, 0.463, 0.349);
uniform vec3 brush_color : source_color = vec3(0.392, 0.424, 0.333);
uniform vec3 forest_color : source_color = vec3(0.282, 0.361, 0.271);
uniform vec3 marsh_color : source_color = vec3(0.365, 0.404, 0.322);
// The mountains' rock, scree and snow (E26b, 2026-10-18: darker rock, the three apart in tone; WorldTerrain.PALETTE).
uniform vec3 rock_color : source_color = vec3(0.384, 0.384, 0.369);
// The paler rock of the heights, in broad patches of a rock face and of the mountains' ground (mountain_rock()).
uniform vec3 high_rock_color : source_color = vec3(0.514, 0.514, 0.490);
uniform vec3 scree_color : source_color = vec3(0.522, 0.502, 0.431);
uniform vec3 snow_color : source_color = vec3(0.847, 0.851, 0.831);
uniform vec3 shore_color : source_color = vec3(0.537, 0.522, 0.451);
uniform vec3 water_color : source_color = vec3(0.243, 0.310, 0.341);
// The deep sea where no room stands, which cannot be entered (SeaLevel.DEEP_SEA_COLOUR, FEAT.54): deep blue, its waves
// strong; the rooms of the sea, which can, are lighter and calm (terrain_body.gdshaderinc). water_color is the lakes'
// (world_sea_mask 0: the grey they always had, with a calm swell) and the marsh's wet ground's.
uniform vec3 deep_sea_color : source_color = vec3(0.184, 0.325, 0.447);
global uniform float water_detail;
// A river the land paints (a far river, FIX.372) is the colour of the water's sheet (water_reach.gdshader's deep_color): a course and the
// river it runs on into are one water to the eye (the user, 2026-11-05: "the river and its continuation" in one colour).
uniform vec3 river_color : source_color = vec3(0.13, 0.18, 0.17);
uniform vec3 road_color : source_color = vec3(0.482, 0.435, 0.341);
// Where the character stands, in world space, and whether the land between it and the eye opens up
// for it: the land along the line of sight is left out -- a cone widening towards the eye in
// perspective, a column along the view when the view is orthographic -- so a ridge never stands
// between the eye and the character (readability over atmosphere). Off in the first-person view and
// until the character is placed (WorldTerrain.look()).
// Since 2026-10-08 the cut is the last resort and narrow: the map camera keeps its own line to the character clear
// of the land (OrbitRig.keep_out()), so `cutaway` is 0 while it does and rises to 1 (eased: it scales the radius) only
// while it does not -- the camera panned or drawn off the character, the character under the land -- and the cone is
// the character's own width (CUT_RADIUS, CUT_WIDENS), not the 20 + 0.3 a unit it was: that wide it took the land
// BESIDE a line that was already clear and opened wedges onto the background, three of its four limits planes.
uniform vec3 look_at = vec3(0.0);
uniform float cutaway = 0.0;
uniform vec3 cut_color : source_color = vec3(0.275, 0.243, 0.204);
const float CUT_RADIUS = 4.0;
const float CUT_WIDENS = 0.06;
// How far under the line the land is still cut (its soft edge), and from how far off the character the cut starts and
// is whole: the high view's; third person sends its own (ThirdPersonCamera.CUT_UNDER, CUT_FROM, CUT_FULL: its low line
// lies near the ground, which the high view's soft edge took, and a crest just behind the character is in it).
uniform float cut_under = 1.6;
uniform vec2 cut_away = vec2(4.0, 10.0);
uniform float orthographic = 0.0;
// Where rock takes over and the snow starts, in world units above the sea.
// The map's areas from far out (the user, 2026-10-11: "Can we somehow make the existing areas stand out more on the map?",
// "Tint + outline areas", "only from far distance", "up from 1/3 of full map distance"): the cells near rooms -- those
// room_mask holds, the discovered ones only in Discovery mode -- take a soft warm tint and a thin parchment line at their
// edge, like a region's border on a map. area_amount is 0 at every play distance and rises with the camera's size from
// a third of the whole-map view's to all of it (CameraController.area_amount()); nothing is drawn at 0.
uniform float area_amount = 0.0;
uniform vec3 area_tint : source_color = vec3(0.780, 0.640, 0.430);
uniform vec3 area_line : source_color = vec3(0.914, 0.875, 0.780);
// The Zones over that tint (FEAT.6 b-e, CONTEXT.md "Zone"): the Zone of each cell, one byte a cell of the surface's box
// (ZoneMap: the nearest room's Zone as far as the tint reaches, 0 for none), and the Zone under the pointer (its
// number, 0 for none). Off (zones_on) until a map is handed over; drawn only where area_amount is, so never at a play
// distance. Every Zone gets a faint parchment border where it meets another, smooth along the land (zone_vote(): the
// cells round a point vote, weighed by their distance, so the border never follows the cells' sides); the hovered one
// lifts a touch and its border strengthens. Nothing darkens.
uniform sampler2D zone_map : filter_nearest, repeat_disable;
uniform bool zones_on = false;
uniform int zone_hover = 0;
uniform float rock_line = 95.0;
uniform float snow_line = 150.0;
// The land cover the bake decided (cover.bin, FEAT.290): which ground lies where, every renderer.
#include "res://src/runtime/world/shaders/cover_ground.gdshaderinc"
// The lowland's grounds as pictures (POC; Forward+ and Mobile: GROUND_SURFACE).
#include "res://src/runtime/world/shaders/ground_surface.gdshaderinc"
// The roads' surfaces (FEAT.248): what a way is made of, how it meets its land.
#include "res://src/runtime/world/shaders/road_surface.gdshaderinc"
// What lies on and along a road (roads step 2): its pools and its kerb.
#include "res://src/runtime/world/shaders/road_wear.gdshaderinc"

#ifdef LAND_BAKE
uniform int bake_pass = 0;
#endif
#ifdef LAND_LIT
// How much of the relief map's light the lit land keeps: 0 at the play zooms, where the sun shapes the slopes, 1 once the camera
// reads the map, where the mountains are read by it (WorldTerrain.set_light(), from MapLighting.closeness()).
uniform float relief_share = 0.0;
#endif
#ifdef LAND_SAMPLED
// The bake's three levels (LandBake): squares round the camera that wrap (a world point's texel is its position over the
// level's size, mod 1: `repeat_enable`), no mipmaps; colour (rgb), the normal's x, z and the flat water, the reported
// snow's hold, the road and the open water; `bake_valid_N` which of a level's chunks hold theirs (nearest, wraps alike);
// `bake_rect_N` (x0, z0 of the square, size in units, texels across). Level 0 the finest, near; level 2 round ring 0.
uniform sampler2D bake_colour_0 : filter_linear, repeat_enable;
uniform sampler2D bake_bump_0 : filter_linear, repeat_enable;
uniform sampler2D bake_cover_0 : filter_linear, repeat_enable;
uniform sampler2D bake_valid_0 : filter_nearest, repeat_enable;
uniform sampler2D bake_colour_1 : filter_linear, repeat_enable;
uniform sampler2D bake_bump_1 : filter_linear, repeat_enable;
uniform sampler2D bake_cover_1 : filter_linear, repeat_enable;
uniform sampler2D bake_valid_1 : filter_nearest, repeat_enable;
uniform sampler2D bake_colour_2 : filter_linear, repeat_enable;
uniform sampler2D bake_bump_2 : filter_linear, repeat_enable;
uniform sampler2D bake_cover_2 : filter_linear, repeat_enable;
uniform sampler2D bake_valid_2 : filter_nearest, repeat_enable;
uniform vec4 bake_rect_0 = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 bake_rect_1 = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 bake_rect_2 = vec4(0.0, 0.0, 1.0, 1.0);
#endif
// The land's cuts (WorldTerrain.set_cuts(), the one owner; ADR 0247): rectangles in the world (min x, min z, max x, max z), the
// land discarded inside. `land_cut_round` per cut: 0 a sharp rectangle (a room's plate drawn off its cells), else the share of
// the rectangle's smaller half its corners are rounded by, its edge wandering inward by the noise (a way down's opening: no
// straight lines in nature), never past the rectangle, so the well's lining under it is all that shows.
uniform vec4 land_cuts[16];
uniform float land_cut_round[16];
uniform int land_cut_count = 0;

bool in_land_cut(vec2 p) {
	for (int i = 0; i < land_cut_count; i++) {
		vec4 r = land_cuts[i];
		if (p.x <= r.x || p.y <= r.y || p.x >= r.z || p.y >= r.w) {
			continue;
		}
		float round_by = land_cut_round[i];
		if (round_by <= 0.0) {
			return true;
		}
		vec2 half_size = (r.zw - r.xy) * 0.5;
		float small = min(half_size.x, half_size.y);
		float radius = round_by * small;
		vec2 q = abs(p - (r.xy + r.zw) * 0.5) - half_size + radius;
		float inside = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
		float wander = textureLod(noise_map, p / 1.7, 0.0).a * 0.18 * small;
		if (inside + wander < 0.0) {
			return true;
		}
	}
	return false;
}

varying vec2 world_xz;
varying vec3 world_at;
varying float ground;
varying vec3 slope_normal;
// The face families' shares at the vertex (face_kind_at(): clay, sandstone, cut bank, chalk; all 0 the rock), the ice's
// share, the face's variant and the abrupt faces' share (face_more), and the land's highest and lowest height round it (the slope's four reads), so a
// face's pixel knows how far up the face it stands (soft_face()).
varying vec4 face_kind;
varying vec3 face_more;
varying vec2 face_span;
// 1 where the land at the vertex sank under a portal's footprint's ground (footprint_sunk()).
varying float sunk;

// The mask's value under a portal's footprint (WorldTerrain.FOOTPRINT_MARK, 254 of 255) is under this; a room's is 1.
const float FOOTPRINT_TOP = 254.5 / 255.0;

// Whether a texel of the mask is a room's built in detail, which the land gives way to (FIX.22). Where the land draws
// no rooms, every room of the mask is.
bool built_in_detail(ivec2 texel) {
	if (!rooms_drawn) {
		return true;
	}
	ivec2 d = texel - detail_box.xy;
	if (d.x < 0 || d.y < 0 || d.x >= detail_box.z || d.y >= detail_box.w) {
		return false;
	}
	return texelFetch(detail_mask, d, 0).r > 0.5;
}

// A texel's mark as the land takes it: room_mask's, or where the rooms seen from the eyes change it theirs (sight_mask).
float mark_at(ivec2 texel) {
	if (sight_on) {
		ivec2 s = texel - sight_box.xy;
		if (s.x >= 0 && s.y >= 0 && s.x < sight_box.z && s.y < sight_box.w) {
			float seen = texelFetch(sight_mask, s, 0).r;
			if (seen > 0.0) {
				return seen;
			}
		}
	}
	return texelFetch(room_mask, texel, 0).r;
}

const float ROOM_KIND_STEP = 28.0;
const float ROAD_STEP = 16.0;
const float ROAD_OFFSET_STEP = 16.0;
const float ROAD_OFFSET_ZERO = 128.0;
// A cell of room_grounds, (0) outside the box.
vec4 room_ground(ivec2 t) {
	ivec2 size = textureSize(room_grounds, 0);
	if (t.x < 0 || t.y < 0 || t.x >= size.x || t.y >= size.y) {
		return vec4(0.0);
	}
	return texelFetch(room_grounds, t, 0);
}
// Whether the room of a cell of room_grounds is built in detail (built_in_detail(), at the cell's middle texel).
bool cell_built(ivec2 t) {
	int per = textureSize(room_mask, 0).x / int(world_box.z);
	return built_in_detail(t * per + ivec2(per / 2));
}
int room_kind(float a) {
	return int(floor(a * 255.0 / ROOM_KIND_STEP + 0.5)) - 1;
}
// The mountains' rock as the land paints it, wherever it is rock -- a mountain room's ground, the land round the mountains'
// rooms, a steep slope, a face (E26b, the user 2026-10-18: "the colour does not really represent the mountains that much,
// may be grey needs to be a bit darker?"): the rock (the mountains' ground, now a darker grey) in strata that follow the
// height, with broad patches of the heights' paler rock; the scree a lighter, warmer grit lying between in patches; the
// snow whiter. Rock, scree and snow stand apart in tone, and every change is the land's noise, never a cell's.
// The rock of the region a point lies in (FEAT.91 package 14): rgb its colour, a its strata's dip (1 as everywhere), read
// in sRGB (as every colour here), with a wobble of up to 11 units so no edge runs along a cell's line; the palette's rock where none says, and in
// Compatibility. Its paler heights: region_high().
vec4 region_rock(vec2 xz) {
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	if (region_rock_on) {
		vec2 wobble = (texture(noise_map, xz / 71.0 + vec2(0.23, 0.61)).rg - 0.5) * 22.0;
		vec4 r = texture(world_region_rock, world_uv(xz + wobble));
		// a colour texture without source_color comes as authored, sRGB, as this shader works (colour_space.gdshaderinc)
		return vec4(r.rgb, r.a * 2.0);
	}
#endif
	return vec4(srgb_in(rock_color), 1.0);
}
// The heights' paler rock of a region whose rock is `rock`: the palette's paler rock in the same proportion to its rock.
vec3 region_high(vec3 rock) {
	return rock * srgb_in(high_rock_color) / max(srgb_in(rock_color), vec3(0.001));
}
vec3 mountain_rock(vec2 xz, float h, float grain) {
	float patches = texture(noise_map, xz / 97.0).g;
	float strata = texture(noise_map, vec2(xz.x + xz.y * 0.6, h * 7.0) / 53.0).r;
	vec3 own = region_rock(xz).rgb;
	vec3 c = mix(own, region_high(own), smoothstep(0.35, 0.85, patches) * 0.5);
	c *= mix(0.78, 1.1, strata);
	return c * mix(0.84, 1.06, grain);
}
vec3 scree_ground(float grain) {
	return srgb_in(scree_color) * mix(0.88, 1.08, grain);
}
// Stony ground: the rock with the scree in patches where `patch` (a broad noise) is high.
vec3 stony_ground(vec2 xz, float h, float grain, float patch) {
	return mix(mountain_rock(xz, h, grain), scree_ground(grain), smoothstep(0.45, 0.68, patch) * 0.75);
}

// A marsh's wet ground (FIX.262 item 6, the census at 2396: "plain meadow green, nothing wet about it"): `marsh` (the ground
// surface's reeds and mud, or marsh_color) darker than the meadow, in the reeds' olive and brown and darker soaked hollows,
// mottled by the land's noise already read (`near` 29 units, `far` 260, `crowns` 11), every change a wide smoothstep, never
// a cell's line. No pools of its own: it was 70 % of water_color past a step of near.g (0.6..0.72), broad flat grey-green
// sheets in the Midgewater close views; open water in a marsh is the water sheet's, where FEAT.93's mask has it.
vec3 marsh_wet(vec3 marsh, vec4 near, vec4 far, float crowns) {
	float reeds = smoothstep(0.3, 0.75, crowns * 0.55 + near.r * 0.45);
	float hollow = smoothstep(0.38, 0.78, near.g * 0.65 + far.b * 0.35);
	vec3 c = marsh * mix(0.84, 0.94, far.r);
	c = mix(c, c * vec3(1.12, 1.0, 0.68), reeds * 0.6);
	return mix(c, c * vec3(0.64, 0.71, 0.72), hollow * 0.8);
}

// A room's ground as the land draws it: its tile's colour with the land's own grain on it by its kind -- crowns
// in a wood, drier swathes in grass, broken stone on rocky ground, ripples on water.
// With the ground surface on (`gp`, ground_surface.gdshaderinc) a wood's tile is the forest floor in the tile's tint and a
// field's the grass pictures over its own colour.
vec3 room_colour(vec4 g, vec2 xz, vec4 near, vec4 far, float crowns, GroundPoint gp, float cover_hold) {
	int kind = room_kind(g.a);
	vec3 c = g.rgb;

	if (kind == 1 && gp.on) {
		c = gp.wood_floor * c / max(srgb_in(forest_color), vec3(0.02));
	} else if (kind == 0 && gp.on) {
		c *= gp.grass_ratio;
	} else if (kind == 1) {
		c *= mix(0.8, 1.1, smoothstep(0.25, 0.7, crowns));
	} else if (kind == 0) {
		c = mix(c, c * vec3(1.03, 1.0, 0.94), smoothstep(0.35, 0.65, far.r) * 0.5);
		c *= mix(0.95, 1.04, near.r);
	} else if (kind == 2) {
		// A mountain room's ground is the mountains' rock with its strata and scree (mountain_rock()), in the room's own tint.
		vec3 stony = stony_ground(xz, 0.0, texture(noise_map, xz / 17.0).b, near.b);
		c *= stony / max(srgb_in(rock_color), vec3(0.02));
	} else if (kind == 5) {
		// A marsh room (shallows): the marsh's wet ground, not its tile's flat colour (FIX.262 item 6).
		c = marsh_wet(gp.marsh, near, far, crowns);
	} else if (kind >= 4 && kind <= 6) {
		c *= mix(0.93, 1.05, texture(noise_map, xz / 23.0 + vec2(0.0, TIME * 0.01)).r);
	}
	// A field's, a wood's and a mountain's room is its cover's ground where the cover map holds (the bake's, by its words).
	if (kind >= 0 && kind <= 2) {
		c = mix(c, gp.grass, cover_hold);
	}
	return c;
}


// A cell's Zone in zone_map (the cell's x and y as MMapper numbers them, north up), 0 outside it.
int zone_cell(ivec2 c) {
	ivec2 t = ivec2(c.x - int(world_box.x), int(world_box.y) - c.y);
	ivec2 size = textureSize(zone_map, 0);
	if (t.x < 0 || t.y < 0 || t.x >= size.x || t.y >= size.y) {
		return 0;
	}
	return int(texelFetch(zone_map, t, 0).r * 255.0 + 0.5);
}

// The Zones' vote at a point of the map, in cells (ZoneMap.vote(), the same rule): the four by four cells round it,
// each weighed by a Gaussian of its distance (ZoneMap.VOTE_SIGMA, 0.7), and per Zone (no Zone too) its share of the
// weight. x the winner's share less the runner-up's, 0 on the border between them; y the winner, z the runner-up; w the
// hovered Zone's share.
vec4 zone_vote(vec2 p) {
	ivec2 b = ivec2(floor(p));
	int ids[16];
	float weights[16];
	float total = 0.0;
	for (int k = 0; k < 16; k++) {
		ivec2 c = b + ivec2(k % 4 - 1, k / 4 - 1);
		ids[k] = zone_cell(c);
		vec2 d = vec2(c) - p;
		weights[k] = exp(-dot(d, d) / 0.98);
		total += weights[k];
	}
	float best = 0.0;
	float next = 0.0;
	int best_id = 0;
	int next_id = 0;
	float hovered = 0.0;
	for (int i = 0; i < 16; i++) {
		bool counted = false;
		for (int j = 0; j < i; j++) {
			if (ids[j] == ids[i]) {
				counted = true;
			}
		}
		if (counted) {
			continue;
		}
		float share = 0.0;
		for (int j = i; j < 16; j++) {
			if (ids[j] == ids[i]) {
				share += weights[j];
			}
		}
		share /= total;
		if (zone_hover > 0 && ids[i] == zone_hover) {
			hovered = share;
		}
		if (share > best) {
			next = best;
			next_id = best_id;
			best = share;
			best_id = ids[i];
		} else if (share > next) {
			next = share;
			next_id = ids[i];
		}
	}
	return vec4(best - next, float(best_id), float(next_id), hovered);
}

// The land's height at a point outside the near texture: the surface's, as baked. The bake's land holds its own detail
// (world.json height.detail_baked, which WorldSurface.load_file() requires: BAKE.15), so nothing is added to it here.
float land_height_far(vec2 xz) {
	return textureLod(world_height, world_uv(xz), 0.0).r;
}

// The near texture (GroundHeight, docs/tasks/archive/height-field/SPEC.md section 1): the fine grid's points round the camera,
// 8 to a cell, NEAR_CELLS = 96 cells square. Inside its window the land is these heights as they are; over the window's
// last NEAR_BLEND cells it eases to the coarse heights (land_height_far()); outside it is those.
// near_rect is (west edge, north edge, size in cells, on) in cell coordinates -- the same arithmetic as world_uv() --;
// LandHeight.near_weight() and near_height() are the CPU copies.
uniform sampler2D world_near : filter_linear, repeat_disable;
uniform vec4 near_rect = vec4(0.0);
const float NEAR_BLEND = 2.0;
float land_height(vec2 xz) {
	vec2 cell = vec2(xz.x / 16.0 + world_origin.x, -xz.y / 16.0 + world_origin.y);
	float weight = 0.0;
	vec2 near_uv = vec2(0.0);
	if (near_rect.w > 0.5) {
		vec2 d = vec2(cell.x - near_rect.x, near_rect.y - cell.y);
		float inside = min(min(d.x, near_rect.z - d.x), min(d.y, near_rect.z - d.y));
		weight = smoothstep(0.0, NEAR_BLEND, inside);
		near_uv = d / near_rect.z;
	}
	if (weight >= 1.0) {
		return textureLod(world_near, near_uv, 0.0).r;
	}
	float far = land_height_far(xz);
	if (weight <= 0.0) {
		return far;
	}
	return mix(far, textureLod(world_near, near_uv, 0.0).r, weight);
}
// A coarse ring's vertex beside water (FIX.372): where the rings 8 and 16 units a vertex met the water's sheet, their quads, not the
// shore, decided where the water showed: the shore ran in steps of half a cell and a cell along every course, where a bank lay a
// shelf just over the water. So a vertex of a ring coarser than the fine grid (`step` its spacing) stands COARSE_DIP under the lowest
// water within half its step each way (water_level_at(): the sheets round the focus), where its land lies less than COARSE_DIP_MOST
// over that water (a cliff keeps its shape), and the sheet draws its own shore from the fine land (water_reach.gdshader's
// land_under()). Ring 0, the fine grid itself, is as it was; the seams read this too, so the rings still meet without a crack.
const float COARSE_DIP = 0.12;
const float COARSE_DIP_MOST = 1.0;
const float FINEST_SPACING = 2.0;
float ring_height(vec2 xz, float step) {
	float h = land_height(xz);
	if (step <= FINEST_SPACING) {
		return h;
	}
	float low = 1e9;
	for (int dy = -1; dy <= 1; dy++) {
		for (int dx = -1; dx <= 1; dx++) {
			float level = water_level_at(xz + vec2(float(dx), float(dy)) * step * 0.5, world_origin);
			low = level > WATER_DRY + 1.0 ? min(low, level) : low;
		}
	}
	return low < 1e8 && h > low - COARSE_DIP && h < low + COARSE_DIP_MOST ? low - COARSE_DIP : h;
}

// The cliffs (GroundHeight's near cuts: the bake's cuts.bin round the camera, bit 0 a cut to the east, bit 1 to the south, bits 2-4
// and 5-7 where along those edges the cut crosses): ring 0's quads are cut finer (WorldTerrain.ring0_arrays()) and each of its
// vertices stands on its side of the cut line (split_height()), so a cliff is a face along the cut's own curve (root C, review
// 2026-10-18 points 5 and 26). `split_on` is ring 0's.
uniform sampler2D world_near_cuts : filter_nearest, repeat_disable;
uniform bool near_cuts_on = false;
uniform bool split_on = false;
int near_cut_bits(vec2 xz) {
	vec2 cell = vec2(xz.x / 16.0 + world_origin.x, -xz.y / 16.0 + world_origin.y);
	vec2 d = vec2(cell.x - near_rect.x, near_rect.y - cell.y) * 8.0;
	ivec2 t = ivec2(floor(d));
	ivec2 size = textureSize(world_near_cuts, 0);
	if (t.x < 0 || t.y < 0 || t.x >= size.x || t.y >= size.y) {
		return 0;
	}
	return int(texelFetch(world_near_cuts, t, 0).r * 255.0 + 0.5);
}
// The faces' families (FEAT.91 packages 6 and 8, bake/face_kinds.py, WorldSurface.faces_texture): two texels a cell,
// R the share of soft faces among the faces there, G its family and variant (FACE_FAMILY_STEP * family + FACE_VARIANT_STEP *
// variant + FACE_BIAS; the families are land_codecs.gdshaderinc's FACE_CLAY.. by number); none, the grey rock. Read texel by texel
// (face_kind_at()): a family is a number, which a filtered read would blend into another family's.
uniform sampler2D world_faces : filter_nearest, repeat_disable;
uniform bool faces_on = false;
const float FACE_KIND_WANDER = 7.0;
// One texel's soft share, weighed `w`, into its family's slot; the variant of the texel weighing most; its weight into `abrupt`
// where an abrupt face lies in it (G's FACE_ABRUPT bit, bake/abrupt_face.py).
void face_texel(ivec2 t, ivec2 size, float w, inout vec4 kinds, inout float ice, inout float best, inout float variant, inout float abrupt) {
	vec2 rg = texelFetch(world_faces, clamp(t, ivec2(0), size - ivec2(1)), 0).rg;
	float g = floor(rg.g * 255.0 + 0.5);
	abrupt += mod(g, 2.0 * FACE_ABRUPT) >= FACE_ABRUPT ? w : 0.0;
	float family = floor(g / FACE_FAMILY_STEP);
	float share = rg.r * w;
	kinds += share * vec4(family == FACE_CLAY ? 1.0 : 0.0, family == FACE_SANDSTONE ? 1.0 : 0.0, family == FACE_BANK ? 1.0 : 0.0, family == FACE_CHALK ? 1.0 : 0.0);
	ice += family == FACE_ICE ? share : 0.0;
	if (share > best) {
		best = share;
		variant = floor(mod(g, FACE_FAMILY_STEP) / FACE_VARIANT_STEP);
	}
}
// A vertex's shares of clay, sandstone, cut bank and chalk (`kinds`), and of ice, its variant and the abrupt faces (`more`), read where a noise
// moves it by up to FACE_KIND_WANDER units, so a change of family wanders and never follows the map's texels; the four texels
// round the point weighed as a filter would, each into its own family. Once a vertex, on every ring and in the land's bake.
void face_kind_at(vec2 xz, out vec4 kinds, out vec3 more) {
	kinds = vec4(0.0);
	more = vec3(0.0);
	if (!faces_on) {
		return;
	}
	vec2 wobble = (textureLod(noise_map, xz / 23.0 + vec2(0.61, 0.17), 0.0).rg - 0.5) * 2.0 * FACE_KIND_WANDER;
	ivec2 size = textureSize(world_faces, 0);
	vec2 p = world_uv(xz + wobble) * vec2(size) - 0.5;
	ivec2 t = ivec2(floor(p));
	vec2 f = fract(p);
	float ice = 0.0;
	float best = 0.0;
	float variant = 0.0;
	float abrupt = 0.0;
	face_texel(t, size, (1.0 - f.x) * (1.0 - f.y), kinds, ice, best, variant, abrupt);
	face_texel(t + ivec2(1, 0), size, f.x * (1.0 - f.y), kinds, ice, best, variant, abrupt);
	face_texel(t + ivec2(0, 1), size, (1.0 - f.x) * f.y, kinds, ice, best, variant, abrupt);
	face_texel(t + ivec2(1, 1), size, f.x * f.y, kinds, ice, best, variant, abrupt);
	more = vec3(ice, variant, abrupt);
}
// How much of a point is an abrupt face's rock (FEAT.226 round 6, bake/abrupt_face.py): the abrupt faces' share at the vertex
// (face_more.z) where the land stands steeper than ABRUPT_STEEP_LOW (about 26 degrees), whole from ABRUPT_STEEP_HIGH (about 41); open
// land turns rock only from 0.3-0.55 (about 45-63 degrees). Gentle slopes and the walks beside a face stay grass.
const float ABRUPT_STEEP_LOW = 0.1;
const float ABRUPT_STEEP_HIGH = 0.25;
float abrupt_rock_at(float steep) {
	return clamp(face_more.z, 0.0, 1.0) * smoothstep(ABRUPT_STEEP_LOW, ABRUPT_STEEP_HIGH, steep);
}
// The height of a lattice quad's triangles at (t.x, t.y) of it: corners 00 north-west, 10 north-east, 01 south-west, 11
// south-east, cut 00-11 where `even` and 10-01 where not, as the rings' meshes are cut (WorldTerrain.ring_arrays()) and
// GroundHeight.land_at_point() reads them.
float tri_lerp(float h00, float h10, float h01, float h11, vec2 t, bool even) {
	if (even) {
		return t.x >= t.y ? h00 + t.x * (h10 - h00) + t.y * (h11 - h10) : h00 + t.y * (h01 - h00) + t.x * (h11 - h01);
	}
	return t.x + t.y <= 1.0 ? h00 + t.x * (h10 - h00) + t.y * (h01 - h00)
		: h11 + (1.0 - t.x) * (h01 - h11) + (1.0 - t.y) * (h10 - h11);
}

// Whether `f` lies on the same side of the line a-b as `c` (on the line: with c).
bool same_side(vec2 f, vec2 a, vec2 b, vec2 c) {
	vec2 d = b - a;
	float sf = d.x * (f.y - a.y) - d.y * (f.x - a.x);
	float sc = d.x * (c.y - a.y) - d.y * (c.x - a.x);
	return sf * sc >= 0.0;
}
// The ground at `t` (0..1 east, 0..1 south) of a lattice quad whose corners stand at h (0 north-west, 1 north-east, 2 south-west,
// 3 south-east) and whose edges the bits b00, b10, b01 (cuts.bin of its north-west, north-east and south-west points) may cut, each
// cut edge crossed at its own place along it (bits 2-4 the east edge's, 5-7 the south edge's: (q + 0.5) / 8). The corners joined by
// uncut edges are groups; the cut line runs from crossing to crossing (a corner both of whose edges are cut is cut off by the line
// between their crossings; two opposite cut edges by the line across), and a point stands on its side's group: the mean of that
// group's corners weighted as the quad's bilinear weights, so the face is the cut line itself, at its sub-point place, and the
// land meets the next quad along every edge (review 2026-10-18 point 26: a cut line is a smooth curve, not the lattice's
// staircase). Unsplit, the quad's triangles (tri_lerp()). GroundHeight.split_height() is the same rule.
float split_height(float h[4], int b00, int b10, int b01, vec2 t, bool even) {
	bool top = (b00 & CUT_EAST) != 0;
	bool bottom = (b01 & CUT_EAST) != 0;
	bool left = (b00 & CUT_SOUTH) != 0;
	bool right = (b10 & CUT_SOUTH) != 0;
	if (!(top || bottom || left || right)) {
		return tri_lerp(h[0], h[1], h[2], h[3], t, even);
	}
	int g[4];
	g[0] = 0; g[1] = 1; g[2] = 2; g[3] = 3;
	for (int round_n = 0; round_n < 2; round_n++) {
		if (!top) { int m = min(g[0], g[1]); g[0] = m; g[1] = m; }
		if (!bottom) { int m = min(g[2], g[3]); g[2] = m; g[3] = m; }
		if (!left) { int m = min(g[0], g[2]); g[0] = m; g[2] = m; }
		if (!right) { int m = min(g[1], g[3]); g[1] = m; g[3] = m; }
	}
	if (g[0] == g[1] && g[1] == g[2] && g[2] == g[3]) {
		return tri_lerp(h[0], h[1], h[2], h[3], t, even);
	}
	vec2 ct = vec2(cut_east_crossing(b00), 0.0);
	vec2 cb = vec2(cut_east_crossing(b01), 1.0);
	vec2 cl = vec2(0.0, cut_south_crossing(b00));
	vec2 cr = vec2(1.0, cut_south_crossing(b10));
	int region = -1;
	if (top && left && same_side(t, ct, cl, vec2(0.0, 0.0))) {
		region = g[0];
	} else if (top && right && same_side(t, ct, cr, vec2(1.0, 0.0))) {
		region = g[1];
	} else if (left && bottom && same_side(t, cl, cb, vec2(0.0, 1.0))) {
		region = g[2];
	} else if (right && bottom && same_side(t, cr, cb, vec2(1.0, 1.0))) {
		region = g[3];
	} else if (top && bottom && !left && !right) {
		region = same_side(t, ct, cb, vec2(0.0, 0.0)) ? g[0] : g[1];
	} else if (left && right && !top && !bottom) {
		region = same_side(t, cl, cr, vec2(0.0, 0.0)) ? g[0] : g[2];
	} else {
		bool iso[4];
		iso[0] = top && left; iso[1] = top && right; iso[2] = left && bottom; iso[3] = right && bottom;
		float lowest = 1e9;
		for (int c = 0; c < 4; c++) {
			if (!iso[c]) { region = g[c]; }
		}
		if (region < 0) {
			for (int c = 0; c < 4; c++) {
				if (h[c] < lowest) { lowest = h[c]; region = g[c]; }
			}
		}
	}
	float w[4];
	w[0] = (1.0 - t.x) * (1.0 - t.y); w[1] = t.x * (1.0 - t.y); w[2] = (1.0 - t.x) * t.y; w[3] = t.x * t.y;
	float total = 0.0;
	float sum = 0.0;
	for (int c = 0; c < 4; c++) {
		if (g[c] == region) { total += w[c]; sum += w[c] * h[c]; }
	}
	if (total < 1e-6) {
		for (int c = 0; c < 4; c++) {
			if (g[c] == region) { return h[c]; }
		}
	}
	return sum / total;
}
// Ring 0's ground at a vertex: its mesh is the lattice quads cut in RING0_SUB x RING0_SUB (WorldTerrain.ring0_arrays()), each
// vertex at the quad's own height there (split_height()), the land's triangles where no cut crosses.
// The heights at a ring 0 lattice quad's corners (its north-west point p0): inside the near window, where land_height() is the near
// texture's texel there (ring 0's lattice points are its texels' middles), the four in one gather; else land_height() at each.
void corner_heights(vec2 p0, out float h[4]) {
	vec2 cell = vec2(p0.x / 16.0 + world_origin.x, -p0.y / 16.0 + world_origin.y);
	vec2 d = vec2(cell.x - near_rect.x, near_rect.y - cell.y);
	float far_side = spacing / 16.0;
	if (near_rect.w > 0.5 && spacing == 2.0 && min(min(d.x, near_rect.z - d.x - far_side), min(d.y, near_rect.z - d.y - far_side)) >= NEAR_BLEND) {
		vec2 size = vec2(textureSize(world_near, 0));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		// GLSL ES 3.0 has no textureGather (FIX.317): the same four texels, fetched one by one (the window's margin keeps
		// them inside; the clamp is a guard).
		ivec2 k = ivec2(floor(d / near_rect.z * size));
		ivec2 last = ivec2(size) - 1;
		h[0] = texelFetch(world_near, min(k, last), 0).r;
		h[1] = texelFetch(world_near, min(k + ivec2(1, 0), last), 0).r;
		h[2] = texelFetch(world_near, min(k + ivec2(0, 1), last), 0).r;
		h[3] = texelFetch(world_near, min(k + ivec2(1, 1), last), 0).r;
#else
		vec4 g = textureGather(world_near, (floor(d / near_rect.z * size) + 1.0) / size, 0);
		h[0] = g.w; h[1] = g.z; h[2] = g.x; h[3] = g.y;
#endif
		return;
	}
	h[0] = land_height(p0);
	h[1] = land_height(p0 + vec2(spacing, 0.0));
	h[2] = land_height(p0 + vec2(0.0, spacing));
	h[3] = land_height(p0 + vec2(spacing, spacing));
}
// `known_cell`'s cut bits are `known` (ring0_snap()'s of its vertex's quad, read once): taken where xz is in that quad.
float ring0_height_known(vec2 xz, vec2 known_cell, ivec3 known) {
	vec2 q = (xz - 1.0) / spacing;
	vec2 cell = floor(q + 1e-4);
	vec2 t = clamp(q - cell, 0.0, 1.0);
	vec2 p0 = cell * spacing + 1.0;
	float h[4];
	corner_heights(p0, h);
	bool even = ((int(cell.x) + int(cell.y)) & 1) == 0;
	if (!(near_cuts_on && near_rect.w > 0.5)) {
		return tri_lerp(h[0], h[1], h[2], h[3], t, even);
	}
	ivec3 bits = cell == known_cell ? known
		: ivec3(near_cut_bits(p0), near_cut_bits(p0 + vec2(spacing, 0.0)), near_cut_bits(p0 + vec2(0.0, spacing)));
	return split_height(h, bits.x, bits.y, bits.z, t, even);
}
float ring0_height(vec2 xz) {
	return ring0_height_known(xz, vec2(-1e9), ivec3(0));
}

// Ring 0's cliffs stand vertical (2026-10-19, cause B of "Why things float"): its vertices are RING0_STEP apart and a cut's line
// crosses a lattice edge at (q + 0.5) / 8 of it, never on a vertex, so a vertex left where it was made joined the two sides across
// the small quad the line crosses, a slope half a unit wide, while GroundHeight.at() steps on the line. The cut lines with a step
// that cross a small quad round a vertex take it onto them: one line, its nearest point; more, the end they share (a polyline's joint
// on a lattice edge), else the nearest; its height its own side's, read just off the line. Every small quad a line crosses then has
// its corners on the line. GroundHeight.ring0_vertex() is the same rule (tests/float_smoke.gd).
// RING0_STEP is ring0_step, Graphics > Land mesh's (WorldTerrain.ring0_cut_frame()): 0.5 at the 4x4 cut, 1 and 2 at the coarser.
uniform float ring0_step = 0.5;
#define RING0_STEP ring0_step
#define RING0_REACH (ring0_step * 1.4144)
const float SIDE_READ = 0.005;
vec2 closest_on(vec2 v, vec2 a, vec2 b) {
	vec2 d = b - a;
	float l = dot(d, d);
	float k = l > 1e-12 ? clamp(dot(v - a, d) / l, 0.0, 1.0) : 0.0;
	return a + d * k;
}
bool segment_meets_rect(vec2 a, vec2 b, vec2 low, vec2 high) {
	float t0 = 0.0;
	float t1 = 1.0;
	vec2 d = b - a;
	for (int axis = 0; axis < 2; axis++) {
		float start = axis == 0 ? a.x : a.y;
		float step_d = axis == 0 ? d.x : d.y;
		float lo = (axis == 0 ? low.x : low.y) - 1e-4;
		float hi = (axis == 0 ? high.x : high.y) + 1e-4;
		if (abs(step_d) < 1e-9) {
			if (start < lo || start > hi) { return false; }
			continue;
		}
		float ta = (lo - start) / step_d;
		float tb = (hi - start) / step_d;
		t0 = max(t0, min(ta, tb));
		t1 = min(t1, max(ta, tb));
		if (t0 > t1) { return false; }
	}
	return true;
}
// One cut line (a-b in the quad's own 0..1) of the lattice quad at p0, if it has a step and meets the small quads round `v` in it.
void snap_line(vec2 v, vec2 p0, vec2 a, vec2 b, float h[4], int b00, int b10, int b01, bool even, inout int count, inout vec2 e0,
		inout vec2 e1, inout bool k0, inout bool k1, inout float best, inout vec2 nearest) {
	vec2 mid = (a + b) * 0.5;
	vec2 n = normalize(vec2(-(b - a).y, (b - a).x)) * SIDE_READ;
	float one = split_height(h, b00, b10, b01, clamp(mid + n, vec2(0.0), vec2(1.0)), even);
	float other = split_height(h, b00, b10, b01, clamp(mid - n, vec2(0.0), vec2(1.0)), even);
	if (abs(one - other) <= 0.01) {
		return;
	}
	vec2 wa = p0 + a * spacing;
	vec2 wb = p0 + b * spacing;
	vec2 low = max(v - RING0_STEP, p0);
	vec2 high = min(v + RING0_STEP, p0 + spacing);
	if (!segment_meets_rect(wa, wb, low, high)) {
		return;
	}
	if (count == 0) {
		e0 = wa; e1 = wb;
	} else {
		k0 = k0 && (distance(e0, wa) < 1e-3 || distance(e0, wb) < 1e-3);
		k1 = k1 && (distance(e1, wa) < 1e-3 || distance(e1, wb) < 1e-3);
	}
	count += 1;
	vec2 p = closest_on(v, wa, wb);
	if (distance(v, p) < best) {
		best = distance(v, p);
		nearest = p;
	}
}
// The cut bits of the lattice quad `cell` (cuts.bin at its north-west, north-east and south-west points).
ivec3 quad_bits(vec2 cell) {
	vec2 p0 = cell * spacing + 1.0;
	return ivec3(near_cut_bits(p0), near_cut_bits(p0 + vec2(spacing, 0.0)), near_cut_bits(p0 + vec2(0.0, spacing)));
}
void snap_quad(vec2 v, vec2 cell, ivec3 bits, inout int count, inout vec2 e0, inout vec2 e1, inout bool k0, inout bool k1,
		inout float best, inout vec2 nearest) {
	vec2 p0 = cell * spacing + 1.0;
	int b00 = bits.x;
	int b10 = bits.y;
	int b01 = bits.z;
	bool top = (b00 & CUT_EAST) != 0;
	bool bottom = (b01 & CUT_EAST) != 0;
	bool left = (b00 & CUT_SOUTH) != 0;
	bool right = (b10 & CUT_SOUTH) != 0;
	if (!(top || bottom || left || right)) {
		return;
	}
	float h[4];
	corner_heights(p0, h);
	bool even = ((int(cell.x) + int(cell.y)) & 1) == 0;
	vec2 ct = vec2(cut_east_crossing(b00), 0.0);
	vec2 cb = vec2(cut_east_crossing(b01), 1.0);
	vec2 cl = vec2(0.0, cut_south_crossing(b00));
	vec2 cr = vec2(1.0, cut_south_crossing(b10));
	bool corner = false;
	if (top && left) { snap_line(v, p0, ct, cl, h, b00, b10, b01, even, count, e0, e1, k0, k1, best, nearest); corner = true; }
	if (top && right) { snap_line(v, p0, ct, cr, h, b00, b10, b01, even, count, e0, e1, k0, k1, best, nearest); corner = true; }
	if (left && bottom) { snap_line(v, p0, cl, cb, h, b00, b10, b01, even, count, e0, e1, k0, k1, best, nearest); corner = true; }
	if (right && bottom) { snap_line(v, p0, cr, cb, h, b00, b10, b01, even, count, e0, e1, k0, k1, best, nearest); corner = true; }
	if (!corner && top && bottom) { snap_line(v, p0, ct, cb, h, b00, b10, b01, even, count, e0, e1, k0, k1, best, nearest); corner = true; }
	if (!corner && left && right) { snap_line(v, p0, cl, cr, h, b00, b10, b01, even, count, e0, e1, k0, k1, best, nearest); }
}
// Where ring 0 stands its vertex made at `v` (this node's XZ); `read` is where its height is read: just off the line on the vertex's
// own side. `cell` and `bits` are its own lattice quad's (quad_bits(), for ring0_height_known()).
vec2 ring0_snap(vec2 v, out vec2 read, out vec2 cell, out ivec3 bits) {
	read = v;
	vec2 q = (v - 1.0) / spacing;
	cell = floor(q + 1e-4);
	bits = ivec3(0);
	if (!(near_cuts_on && near_rect.w > 0.5)) {
		return v;
	}
	bits = quad_bits(cell);
	bool on_x = abs(q.x - round(q.x)) < 1e-4;
	bool on_y = abs(q.y - round(q.y)) < 1e-4;
	int count = 0;
	vec2 e0 = v;
	vec2 e1 = v;
	bool k0 = true;
	bool k1 = true;
	float best = 1e9;
	vec2 nearest = v;
	snap_quad(v, cell, bits, count, e0, e1, k0, k1, best, nearest);
	if (on_x) { snap_quad(v, cell - vec2(1.0, 0.0), quad_bits(cell - vec2(1.0, 0.0)), count, e0, e1, k0, k1, best, nearest); }
	if (on_y) { snap_quad(v, cell - vec2(0.0, 1.0), quad_bits(cell - vec2(0.0, 1.0)), count, e0, e1, k0, k1, best, nearest); }
	if (on_x && on_y) { snap_quad(v, cell - vec2(1.0, 1.0), quad_bits(cell - vec2(1.0, 1.0)), count, e0, e1, k0, k1, best, nearest); }
	if (count == 0) {
		return v;
	}
	vec2 on = nearest;
	if (count > 1 && k0 && distance(v, e0) <= RING0_REACH) {
		on = e0;
	} else if (count > 1 && k1 && distance(v, e1) <= RING0_REACH) {
		on = e1;
	}
	read = distance(v, on) > 1e-5 ? on + normalize(v - on) * 1e-3 : v;
	return on;
}

// Far rock (docs/relief/cliff-second-route.md, sections 4 and 7, S5): where the surface falls a climb between rooms --
// 16 or more across the 8-unit ramp the land draws between two texels a climb apart, the slope at which the finest
// ring's steep reaches 0.55 -- the land is rock and a room the land draws keeps CLIFF_ROOM_SHARE of its colour there
// (0.55 elsewhere on rock), so a cliff past the rooms built in detail reads as the rock its face is near, not as a
// green ramp. Only under the rooms the land draws: there the surface is level but for those steps, while the land's
// own slopes keep the steep's rock (this measure, read on a long slope, turned land of 35 degrees to rock). Measured
// on the surface itself, a texel either way (the drop across the ramp, whole at every point of it, falling off to
// nothing a texel beyond its knees), not on the ring's normal: the coarser rings, a vertex 8 or more apart, flatten
// the ramp under the 0.55, and the far cliffs would have stayed green. The measure's fall-off past the
// knees is where the rock's edge wanders, with the noise's ridges and the rock's own grain, so its line is not the
// ramp's straight one. Arithmetic only, read inside the rooms' branch (whole cells, not neighbouring pixels).
const float CLIFF_DROP_LOW = 10.0;
const float CLIFF_DROP_HIGH = 15.0;
// (CLIFF_DROP_WANDER, not CLIFF_WANDER: edge_wander.gdshaderinc, included here, has a CLIFF_WANDER of its own since
// round 9's S2 -- how far a cliff cuts a room's floor back --, and the two in one shader did not compile.)
const float CLIFF_DROP_WANDER = 5.0;
const float CLIFF_ROOM_SHARE = 0.1;
float cliff_at(vec2 uv, float ridges, float grain) {
	vec2 texel = 1.0 / vec2(textureSize(world_height, 0));
	float east = textureLod(world_height, uv + vec2(texel.x, 0.0), 0.0).r - textureLod(world_height, uv - vec2(texel.x, 0.0), 0.0).r;
	float south = textureLod(world_height, uv + vec2(0.0, texel.y), 0.0).r - textureLod(world_height, uv - vec2(0.0, texel.y), 0.0).r;
	float drop = length(vec2(east, south));
	float wander = ((ridges - 0.5) * 0.7 + (grain - 0.5) * 0.3) * CLIFF_DROP_WANDER;
	return smoothstep(CLIFF_DROP_LOW, CLIFF_DROP_HIGH, drop + wander);
}

// Rock faces on steep land (FIX.36 (2), the user's choice of 2026-10-03, R.3 P1b): where the surface drops 30-60 within
// a texel, as at the mountain block's edge, the land keeps its drop -- no smoothing, no terraces -- and is drawn as rock
// with an uneven top line rather than as a tall flat sheet of grass. Measured on the surface a texel either way, as
// cliff_at() does: the drop across the ramp the land draws between two texels, whole along it and falling off to
// nothing a texel past its knees. Its share is that drop against FACE_DROP_LOW..HIGH scaled by a wandering factor
// (FACE_REACH_LEAST..MOST), so the rock reaches over the crest and past the foot by an amount that wanders along the
// face; and where the turf's noise says so the plateau's ground hangs down over the crest by up to FACE_LIP of the
// face's height, so the top line runs down into the rock in tongues and up over the crest between them, never along the
// texels' straight row. Whole in the land's own ground; the rooms the land draws take it as their cliff's rock.
const float FACE_DROP_LOW = 8.0;
const float FACE_DROP_HIGH = 12.0;
const float FACE_REACH_LEAST = 0.45;
const float FACE_REACH_MOST = 1.6;
const float FACE_LIP = 0.4;
float rock_face(vec2 uv, vec2 xz) {
	vec2 texel = 1.0 / vec2(textureSize(world_height, 0));
	float here = textureLod(world_height, uv, 0.0).r;
	float east = textureLod(world_height, uv + vec2(texel.x, 0.0), 0.0).r;
	float west = textureLod(world_height, uv - vec2(texel.x, 0.0), 0.0).r;
	float south = textureLod(world_height, uv + vec2(0.0, texel.y), 0.0).r;
	float north = textureLod(world_height, uv - vec2(0.0, texel.y), 0.0).r;
	float drop = length(vec2(east - west, south - north));
	// Where along the face the point stands: 0 at its foot, 1 at its crest and over it.
	float top = max(max(east, west), max(north, south));
	float low = min(min(east, west), min(north, south));
	float up = clamp((here - low) / max(top - low, 0.001), 0.0, 1.0);
	float wander = texture(noise_map, xz / 13.0).r * 0.65 + texture(noise_map, xz / 41.0 + vec2(0.31, 0.57)).b * 0.35;
	float face = smoothstep(FACE_DROP_LOW, FACE_DROP_HIGH, drop * mix(FACE_REACH_LEAST, FACE_REACH_MOST, wander));
	float lip = FACE_LIP * smoothstep(0.42, 0.8, texture(noise_map, xz / 9.0 + vec2(0.71, 0.13)).g);
	return face * (1.0 - smoothstep(1.0 - lip, 1.0 - lip + 0.06, up) * step(0.02, lip));
}

// The face's own family (FEAT.91 packages 6 and 8; the user, 2026-10-23: hills as a barrier "more of a cliff", a steep
// earth/soft-rock cliff, orange to ochre, horizontal strata, a grass and root lip; grey rock only for hard words and the
// mountains; 2026-10-25, with two photos: "more forms and textures", "Hollows, undercuts, hanging roots and scree"): `rock`,
// the grey rock's colour at a point of height `y`, becomes the bake's families (face_kind, face_more; bake/face_kinds.py)
// by their shares, each with its own pattern and its variant (face_more.y, 0..3: strata thickness, root density, groove
// spacing, tint):
//   clay      brown loam, weak layers, rain gullies down it, grass tufts and a slumped, grassed foot;
//   sandstone ochre to red, strong strata level in the world (tilted a little, thin dark seams), hollows and small caves in
//             the layers, the undercut's shadow at the foot;
//   cut bank  dark soil, roots hanging from the lip in strands of uneven length, a wide grass overhang, the undercut at the
//             water dark and wet;
//   chalk     white, vertical grooves, thin flint bands, a green top, a pale shingle foot in a little mist;
//   ice       blue-white, as package 6 drew it.
// The turf and its roots hang 0.3 to 1.6 units over the crest in tongues (wider on a cut bank and chalk). Only where a
// share is (faces beside rooms): elsewhere the rock, as before. `facing`: how much the pixel is a face. Two noise reads (as
// package 6), the rest arithmetic (face_hash()): no new texture read; each family's pattern behind a branch on its share.
const vec3 EARTH_OCHRE = vec3(0.64, 0.41, 0.22);
const vec3 EARTH_PALE = vec3(0.74, 0.57, 0.37);
const vec3 EARTH_DARK = vec3(0.45, 0.28, 0.16);
const vec3 CLAY_DARK = vec3(0.33, 0.27, 0.20);
const vec3 CLAY_MID = vec3(0.47, 0.38, 0.28);
const vec3 CLAY_PALE = vec3(0.56, 0.48, 0.37);
const vec3 SAND_ORANGE = vec3(0.72, 0.41, 0.20);
const vec3 SAND_PALE = vec3(0.80, 0.58, 0.36);
const vec3 SAND_DARK = vec3(0.55, 0.29, 0.15);
const vec3 SAND_RED = vec3(0.62, 0.28, 0.15);
const vec3 BANK_DARK = vec3(0.17, 0.13, 0.10);
const vec3 BANK_SOIL = vec3(0.31, 0.23, 0.16);
const vec3 BANK_ROOT = vec3(0.50, 0.40, 0.29);
const vec3 CHALK_WHITE = vec3(0.86, 0.85, 0.80);
const vec3 CHALK_GREY = vec3(0.67, 0.67, 0.63);
const vec3 CHALK_SHINGLE = vec3(0.71, 0.69, 0.63);
const vec3 CHALK_MIST = vec3(0.84, 0.86, 0.88);
const vec3 ICE_FACE = vec3(0.74, 0.82, 0.87);
const vec3 ROOT_BROWN = vec3(0.30, 0.24, 0.15);
const float STRATUM = 1.3;          // units between two seams (sandstone: 0.8 to 1.7 of it by the variant)
// A hash and a value noise of arithmetic only (no texture read), for the patterns along a face.
float face_hash(float n) {
	n = fract(n * 0.1031);
	n *= n + 33.33;
	n *= n + n;
	return fract(n);
}
float face_noise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(face_hash(i), face_hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}
float face_noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n = i.x + i.y * 57.0;
	return mix(mix(face_hash(n), face_hash(n + 1.0), f.x), mix(face_hash(n + 57.0), face_hash(n + 58.0), f.x), f.y);
}
// The families' colours (weighted by their shares `w`, not yet divided) and their lips' reach (w), at `along`: where along the
// face the point stands (a world axis: soft_face() reads the face's patterns on x and on z and blends them by the face's
// facing, as a biplanar picture is read, never on one turning axis, whose value far from the world's middle swings with
// the slightest turn of the face and broke the patterns into specks).
vec4 face_families(float along, vec4 w, float yy, vec4 layer, vec4 broad, float tone, float grain, float up, float variant) {
	float v01 = variant / 3.0;
	vec3 c = vec3(0.0);
	float lip_most = 0.0;
	if (w.x > 0.001) {
		// clay: grey-brown loam, barely layered, rain gullies down it, tufts of grass, the foot slumped and grassed
		vec3 clay = mix(mix(srgb_in(CLAY_DARK), srgb_in(CLAY_MID), smoothstep(0.0, 0.5, tone)), srgb_in(CLAY_PALE), smoothstep(0.5, 1.0, tone));
		float seam = 1.0 - smoothstep(0.0, 0.12, fract(yy / (STRATUM * 1.6) + layer.g * 0.8));
		float gully = smoothstep(0.6, 0.85, face_noise(along / mix(1.8, 3.2, v01) + yy * 0.09)) * smoothstep(0.06, 0.3, up);
		float tuft = smoothstep(0.78, 0.9, face_noise2(vec2(along / 1.3, yy / 0.8)));
		float slump = (1.0 - smoothstep(0.12, 0.45, up)) * smoothstep(0.35, 0.7, face_noise2(vec2(along / 2.1, yy / 1.7) + 7.0));
		clay *= (1.0 - 0.07 * seam) * (1.0 - 0.36 * gully) * (1.0 + 0.1 * (smoothstep(0.45, 0.6, face_noise(along / mix(1.8, 3.2, v01) + yy * 0.09)) - gully)) * mix(1.0, grain, 0.35);
		clay = mix(clay, srgb_in(grass_color) * 0.78, max(tuft * 0.55, slump * mix(0.45, 0.8, v01)));
		c += clay * w.x;
		lip_most += mix(0.3, 1.0, v01) * w.x;
	}
	if (w.y > 0.001) {
		// sandstone: strata level in the world, parted by thin dark seams, the layers' hollows and small caves, the undercut
		float stratum = STRATUM * mix(0.8, 1.7, v01);
		float seam = 1.0 - smoothstep(0.0, 0.09, fract(yy / stratum + layer.g * 0.35));
		float ledge = smoothstep(0.85, 1.0, fract(yy / stratum + layer.g * 0.35));
		vec3 sand = mix(mix(srgb_in(SAND_DARK), srgb_in(SAND_ORANGE), smoothstep(0.0, 0.5, tone)), srgb_in(SAND_PALE), smoothstep(0.5, 1.0, tone));
		vec3 ochre = mix(mix(srgb_in(EARTH_DARK), srgb_in(EARTH_OCHRE), smoothstep(0.0, 0.5, tone)), srgb_in(EARTH_PALE), smoothstep(0.5, 1.0, tone));
		sand = mix(ochre, sand, smoothstep(0.2, 0.8, broad.a));
		sand = mix(sand, srgb_in(SAND_RED) * mix(0.9, 1.1, tone), 0.45 * v01);
		sand *= (1.0 - 0.36 * seam) * (1.0 + 0.08 * ledge) * mix(1.0, grain, 0.35);
		// hollows: small, wider than high, in the softer middle of a layer (between its seams), darker inside, a pale rim
		float in_layer = fract(yy / stratum + layer.g * 0.35);
		float soft_layer = smoothstep(0.15, 0.35, in_layer) * (1.0 - smoothstep(0.65, 0.85, in_layer));
		float h = face_noise2(vec2(along / 1.2, yy / 0.55) + variant * 13.0) * soft_layer;
		float band = smoothstep(0.12, 0.25, up) * (1.0 - smoothstep(0.8, 0.92, up));
		float hollow = smoothstep(0.66, 0.84, h) * band;
		float rim = (smoothstep(0.58, 0.66, h) - smoothstep(0.66, 0.74, h)) * band;
		sand *= (1.0 - 0.55 * hollow) * (1.0 + 0.1 * rim);
		float under = 1.0 - smoothstep(0.05, 0.16 + 0.06 * face_noise(along / 3.1), up);
		sand *= 1.0 - 0.45 * under;
		c += sand * w.y;
		lip_most += 1.2 * w.y;
	}
	if (w.z > 0.001) {
		// cut bank: dark soil, roots hanging from the lip in strands of uneven length, the undercut at the water dark and wet
		vec3 soil = mix(srgb_in(BANK_DARK), srgb_in(BANK_SOIL), smoothstep(0.1, 0.9, tone)) * mix(1.0, grain, 0.25);
		soil *= 1.0 - 0.12 * (1.0 - smoothstep(0.0, 0.1, fract(yy / 0.9 + layer.g * 0.6)));
		float strands = along * mix(2.2, 4.6, v01) + sin(yy * 2.7 + along * 0.7) * 0.18;
		float slot = floor(strands);
		float off = abs(fract(strands) - 0.5 - (face_hash(slot) - 0.5) * 0.5);
		float hangs = mix(0.25, 0.95, face_hash(slot + 7.3)) * step(0.3, face_hash(slot + 3.1));
		float root = (1.0 - smoothstep(0.05, 0.16, off)) * smoothstep(1.0 - hangs, 1.0 - hangs + 0.12, up);
		soil = mix(soil, srgb_in(BANK_ROOT) * mix(0.75, 1.05, face_hash(slot + 1.7)), root * 0.85);
		float under = 1.0 - smoothstep(0.12, 0.3 + 0.08 * face_noise(along / 2.3), up);
		soil = mix(soil, srgb_in(BANK_DARK) * vec3(0.55, 0.6, 0.7), under * 0.8);
		c += soil * w.z;
		lip_most += mix(0.6, 1.5, layer.a) * w.z;
	}
	if (w.w > 0.001) {
		// chalk: white in vertical grooves, thin flint bands, a pale shingle foot, a little mist at it
		vec3 chalk = mix(srgb_in(CHALK_GREY), srgb_in(CHALK_WHITE), smoothstep(0.1, 0.7, tone));
		float groove = abs(fract(along / mix(1.1, 2.6, v01) + face_noise(yy * 0.13 + along * 0.05) * 0.8) - 0.5) * 2.0;
		chalk *= (1.0 - 0.26 * smoothstep(0.62, 1.0, groove)) * (1.0 + 0.05 * (1.0 - groove));
		chalk *= 1.0 - 0.08 * face_noise(along / 0.7);
		chalk *= 1.0 - 0.22 * (1.0 - smoothstep(0.0, 0.05, fract(yy / 3.2 + layer.g * 0.2)));
		float foot = 1.0 - smoothstep(0.06, 0.16 + 0.05 * face_noise(along / 2.7), up);
		float pebble = face_noise2(vec2(along * 3.1, yy * 3.1));
		chalk = mix(chalk, srgb_in(CHALK_SHINGLE) * mix(0.85, 1.08, pebble), foot);
		chalk = mix(chalk, srgb_in(CHALK_MIST), 0.3 * (1.0 - smoothstep(0.0, 0.4, up)));
		c += chalk * w.w;
		lip_most += mix(0.4, 1.6, layer.a) * w.w;
	}
	return vec4(c, lip_most);
}
vec3 soft_face(vec3 rock, vec2 xz, float y, float facing) {
	vec4 w = face_kind;
	float ice = face_more.x;
	float soft = w.x + w.y + w.z + w.w + ice;
	if (soft * facing < 0.002) {
		return rock;
	}
	// (textureLod: the reads sit in a branch, where a pixel's neighbours may not run them)
	vec4 broad = textureLod(noise_map, xz / 181.0 + vec2(0.37, 0.11), 0.0);
	float yy = y + (broad.r - 0.5) * 1.6 + (broad.g - 0.5) * 0.6;
	// a layer's tone holds along it (the read moves with the height, barely along the ground)
	vec4 layer = textureLod(noise_map, vec2(yy / 6.7, 0.29) + xz * 0.0009, 0.0);
	float tone = smoothstep(0.25, 0.8, layer.r * 0.6 + layer.b * 0.4);
	// the picture's grain under the colour (the grey rock's light and dark, softened)
	float grain = clamp(dot(rock, vec3(0.2126, 0.7152, 0.0722)) / max(dot(srgb_in(rock_color), vec3(0.2126, 0.7152, 0.0722)), 0.01), 0.75, 1.25);
	// how far up the face: 0 at its foot, 1 at its crest (the land round the vertex, face_span)
	float span = max(face_span.x - face_span.y, 0.001);
	float up = clamp((ground - face_span.y) / span, 0.0, 1.0);
	float variant = floor(face_more.y + 0.5);
	// the patterns along the face on x where it faces north or south, on z where it faces east or west, both blended between
	vec2 fall = slope_normal.xz;
	float on_z = smoothstep(0.3, 0.7, fall.x * fall.x / max(dot(fall, fall), 1e-6));
	float wobble = broad.b * 9.0;
	vec4 f;
	if (on_z < 0.01) {
		f = face_families(xz.x + wobble, w, yy, layer, broad, tone, grain, up, variant);
	} else if (on_z > 0.99) {
		f = face_families(xz.y + wobble, w, yy, layer, broad, tone, grain, up, variant);
	} else {
		f = mix(face_families(xz.x + wobble, w, yy, layer, broad, tone, grain, up, variant),
			face_families(xz.y + wobble, w, yy, layer, broad, tone, grain, up, variant), on_z);
	}
	vec3 c = (f.rgb + srgb_in(ICE_FACE) * mix(1.0, grain, 0.35) * ice) / soft;
	// the lip: the turf and its roots 0.3 to 1.6 units down from the crest, in tongues (none on ice)
	float earthy = 1.0 - ice / soft;
	float lip = mix(0.3, max(f.a / max(soft - ice, 0.001), 0.3), smoothstep(0.3, 0.8, layer.a)) * step(1.2, span);
	float hang = smoothstep(face_span.x - lip - 0.2, face_span.x - lip + 0.2, ground) * earthy;
	vec3 turf = mix(srgb_in(ROOT_BROWN), srgb_in(grass_color) * 0.8, smoothstep(0.4, 1.0, (ground - face_span.x + lip) / max(lip, 0.01)));
	// chalk's top is green to the edge: no root band
	turf = mix(turf, srgb_in(grass_color) * 0.8, w.w / soft);
	c = mix(c, turf, hang);
	return mix(rock, c, min(soft, 1.0) * facing);
}

// A rock face's colour: the rock and, in broad patches, the paler rock of the heights, in bands that follow the height
// as strata do and broken by darker cracks; muted, never one flat grey.
vec3 face_rock(vec2 xz, float h, float grain) {
	float patches = texture(noise_map, xz / 97.0).g;
	float strata = texture(noise_map, vec2(xz.x + xz.y, h * 9.0) / 61.0).r;
	float cracks = texture(noise_map, xz / 6.0 + vec2(h * 0.013, 0.0)).b;
	vec3 own = region_rock(xz).rgb;
	vec3 c = mix(own, region_high(own), smoothstep(0.3, 0.8, patches) * 0.5);
	c *= mix(0.74, 1.08, strata);
	c *= mix(0.66, 1.0, smoothstep(0.22, 0.55, cracks));
	return soft_face(c * mix(0.9, 1.04, grain), xz, h, 1.0);
}

// How far a point of height `h` is lifted: its height over the character's, eased in with the distance (world_lift()).
float lift_of(vec2 xz, float h) {
	return world_on > 0.5 ? (h - world_focus_height) * world_ramp(xz) : 0.0;
}


// R6: the ground's paint (land_paint.gdshaderinc), reading the uniforms and helpers above.
#include "res://src/runtime/world/shaders/land_paint.gdshaderinc"
// The mountains' textured rock, scree and snow (POC; Forward+ and Mobile: MOUNTAIN_SURFACE).
#include "res://src/runtime/world/shaders/mountain_surface.gdshaderinc"

// Whether the land lies at a point `xz` of a portal's footprint's texel (WorldTerrain.FOOTPRINT_MARK, a shade under a room's
// mark): along a side the land lies across, on in as far as the footprint's ground gives way (footprint_reach(), under a
// texel), and round the corner of its hole where it lies across both sides, a texel's radius (LocalSpaceRoot.from_land(),
// terrain.gdshader's land_round), so the hole is no square.
bool footprint_keeps(ivec2 texel, vec2 xz) {
	ivec2 mask_size = textureSize(room_mask, 0);
	float per_cell = float(mask_size.x) / world_box.z;
	vec2 p = vec2(xz.x + world_origin.x * 16.0, xz.y - world_origin.y * 16.0);
	vec2 middle = vec2((world_box.x - 0.5 + (float(texel.x) + 0.5) / per_cell) * 16.0,
		-(world_box.y + 0.5 - (float(texel.y) + 0.5) / per_cell) * 16.0);
	vec2 local = p - middle;
	float half_texel = 8.0 / per_cell;
	float wander = footprint_reach(p);
	ivec2 last = mask_size - 1;
	bool open_west = texel.x > 0 && mark_at(texel + ivec2(-1, 0)) < 0.5;
	bool open_east = texel.x < last.x && mark_at(texel + ivec2(1, 0)) < 0.5;
	bool open_north = texel.y > 0 && mark_at(texel + ivec2(0, -1)) < 0.5;
	bool open_south = texel.y < last.y && mark_at(texel + ivec2(0, 1)) < 0.5;
	bool west = open_west && local.x + half_texel < wander;
	bool east = open_east && half_texel - local.x < wander;
	bool north = open_north && local.y + half_texel < wander;
	bool south = open_south && half_texel - local.y < wander;
	bool rounded = false;
	float radius = 2.0 * half_texel;
	vec4 from_side = vec4(local.x + half_texel, local.y + half_texel, half_texel - local.x, half_texel - local.y);
	bvec4 open = bvec4(open_west, open_north, open_east, open_south);
	for (int k = 0; k < 4; k++) {
		int sx = (k == 1 || k == 2) ? 2 : 0;
		int sy = k < 2 ? 1 : 3;
		if (road_pickb(open, sx) && road_pickb(open, sy) && road_pick(from_side, sx) < radius && road_pick(from_side, sy) < radius) {
			vec2 inside = vec2(radius) - vec2(road_pick(from_side, sx), road_pick(from_side, sy));
			rounded = rounded || radius - length(inside) < wander;
		}
	}
	return west || east || north || south || rounded;
}

// How far the land sinks at a vertex inside a portal's footprint built in detail, past the line it lies across to
// (footprint_keeps()): FOOTPRINT_SINK where the four points a quarter of a unit round it all lie past the line,
// FOOTPRINT_SKIM where some do (the dive's brow), else 0. The land gave way there and the footprint's ground (LocalSpaceRoot.build_ground())
// met it along the line at the land's height, with no margin; wherever the two did not meet -- a cut's face, the rim's
// coarser squares -- the sky showed through the slit (2026-10-18, High Ledge 8604: "some see through are still there").
// Sunk, the land closes every such slit from below, under the footprint's ground: deeper than the most its level stands off
// the land (LocalSpaceRoot.SEAT_LIMIT, a storey: past it the ground is seated on the land), so it never stands through it.
const float FOOTPRINT_SINK = 6.0;
// A vertex with some but not all of the four points past the line (the last row the land keeps before it dives) skims under
// the ground by this much, and the triangles round it are drawn whole: the land then runs on under the footprint's ground
// as far as the dive's brow, a hair under the rim, which wins the depth test there. Cut at the line instead, the land left
// pinholes along the brow wherever the rim's squares (a room unit) and the line did not meet exactly (8604, 2026-10-18).
const float FOOTPRINT_SKIM = 0.12;
float footprint_sunk(vec2 xz) {
	ivec2 mask_size = textureSize(room_mask, 0);
	// The four points' texels; where they are one texel that is no footprint's, none sinks (most of the land: one mask read).
	ivec2 first = clamp(ivec2(floor(world_uv(xz - 0.25) * vec2(mask_size))), ivec2(0), mask_size - 1);
	ivec2 last = clamp(ivec2(floor(world_uv(xz + 0.25) * vec2(mask_size))), ivec2(0), mask_size - 1);
	if (first == last) {
		float marked = mark_at(first);
		if (!(marked > 0.5 && marked < FOOTPRINT_TOP)) {
			return 0.0;
		}
	}
	int past = 0;
	for (int k = 0; k < 4; k++) {
		vec2 q = xz + vec2(k % 2 == 0 ? -0.25 : 0.25, k < 2 ? -0.25 : 0.25);
		ivec2 texel = clamp(ivec2(floor(world_uv(q) * vec2(mask_size))), ivec2(0), mask_size - 1);
		float marked = mark_at(texel);
		if (marked > 0.5 && marked < FOOTPRINT_TOP && built_in_detail(texel) && !footprint_keeps(texel, q)) {
			past += 1;
		}
	}
	return past == 4 ? FOOTPRINT_SINK : past > 0 ? FOOTPRINT_SKIM : 0.0;
}

#ifdef LAND_SAMPLED
// How much of level `rect` stands at `xz` (seen by a pixel `pixel` units wide): inside its square, its chunk there held
// (`valid`), and its texels not much finer than the pixel (no mipmaps: a coarser level takes the distance).
float bake_use(vec4 rect, sampler2D valid, vec2 xz, float pixel) {
	vec2 inside = (xz - rect.xy) / rect.z;
	vec2 edge = min(inside, 1.0 - inside);
	float held = texture(valid, xz / rect.z).r;
	return smoothstep(0.0, 0.04, min(edge.x, edge.y)) * step(0.5, held) * (1.0 - smoothstep(1.5, 3.0, pixel * rect.w / rect.z));
}

// The stand-in where no level holds the point yet (FIX.580: right after a jump, the way out of an instance, the levels
// baking round a new place): the classes' flat colours, as the bake's textures hold them (colour, the bump's texel of a
// flat normal and the flat water, the cover's), a few reads; the bake's texels take over chunk by chunk.
void land_stand_in(vec2 xz, out vec3 colour, out vec3 b, out vec3 cover) {
	vec2 uv = world_uv(xz);
	vec4 kind = texture(world_classes, uv);
	float water = smoothstep(LAND_READ_SEA, LAND_READ_SEA_FULL, kind.b);
	float mountain = country_on ? smoothstep(0.3, 0.56, texture(world_country, uv).r) : 0.0;
	colour = srgb_in(grass_color);
	colour = mix(colour, srgb_in(marsh_color), smoothstep(0.2, 0.6, kind.g));
	colour = mix(colour, srgb_in(forest_color), smoothstep(0.25, 0.6, kind.r));
	colour = mix(colour, srgb_in(rock_color), mountain);
	colour = mix(colour, srgb_in(water_color), water);
	b = vec3(0.5, 0.5, water);
	cover = vec3(1.0, 0.0, water);
}

// The baked colour, normal and flat water at `xz`, and what the cover reads (`cover`): each finer level over the coarser
// where it stands, the coarsest over the stand-in (land_stand_in()) where it holds the point (every level read always,
// for their derivatives).
void land_baked(vec2 xz, out vec3 colour, out vec3 bump, out float water, out vec3 cover) {
	float pixel = length(fwidth(xz));
	vec2 uv0 = xz / bake_rect_0.z;
	vec2 uv1 = xz / bake_rect_1.z;
	vec2 uv2 = xz / bake_rect_2.z;
	vec3 b;
	land_stand_in(xz, colour, b, cover);
	float use2 = bake_use(bake_rect_2, bake_valid_2, xz, 0.0);
	colour = mix(colour, texture(bake_colour_2, uv2).rgb, use2);
	b = mix(b, texture(bake_bump_2, uv2).rgb, use2);
	cover = mix(cover, texture(bake_cover_2, uv2).rgb, use2);
	float use1 = bake_use(bake_rect_1, bake_valid_1, xz, pixel);
	colour = mix(colour, texture(bake_colour_1, uv1).rgb, use1);
	b = mix(b, texture(bake_bump_1, uv1).rgb, use1);
	cover = mix(cover, texture(bake_cover_1, uv1).rgb, use1);
	float use0 = bake_use(bake_rect_0, bake_valid_0, xz, pixel);
	colour = mix(colour, texture(bake_colour_0, uv0).rgb, use0);
	b = mix(b, texture(bake_bump_0, uv0).rgb, use0);
	cover = mix(cover, texture(bake_cover_0, uv0).rgb, use0);
	vec2 n = b.rg * 2.0 - 1.0;
	bump = vec3(n.x, sqrt(max(1.0 - dot(n, n), 0.0)), n.y);
	water = b.b;
}

#ifdef GROUND_SURFACE
// The bake's texel (units) where it is read at `xz` by a pixel `pixel` units wide: the finest level that stands there.
float bake_texel_at(vec2 xz, float pixel) {
	float t = bake_rect_2.z / bake_rect_2.w;
	t = mix(t, bake_rect_1.z / bake_rect_1.w, bake_use(bake_rect_1, bake_valid_1, xz, pixel));
	return mix(t, bake_rect_0.z / bake_rect_0.w, bake_use(bake_rect_0, bake_valid_0, xz, pixel));
}

// The detail the bake lost at `xz` (gs_near_detail()), from the grounds there as ground_point() and land_paint() lay them: the
// cover's two heaviest layers, the land's own short grass where the cover says nothing, the forest floor (the classes' wood)
// and the way's ground (`road`, the bake's road; its surface's layer), the heaviest two of them. `slope` what the relief adds to the normal.
vec3 land_near_detail(vec2 xz, vec2 class_wander, float road, float eye_away, vec3 to_eye, float share, out vec3 slope) {
	vec2 dx = dFdx(xz);
	vec2 dy = dFdy(xz);
	float texel = bake_texel_at(xz, length(fwidth(xz)));
	CoverMix cm = cover_read(xz, eye_away);
	float wood = smoothstep(0.25, 0.6, texture(world_classes, world_uv(xz + class_wander)).r) * (1.0 - cm.hold) * (1.0 - cm.open);
	float mountain = country_on ? smoothstep(0.3, 0.56, texture(world_country, world_uv(xz)).r) : 0.0;
	share *= 1.0 - mountain;
	float rest = 1.0 - road;
	// the way's ground: its surface's layer, scale and turns as road_paint() laid it (a way the bake gave no surface: earth)
	int way_surface = cm.road_surface > 0 ? cm.road_surface : COVER_ROAD_DIRT;
	// (drawn stones' grain: road_paint_one() reads granite there, ROAD_STONES_GRAIN_*)
	int way_condition = cm.road_surface > 0 ? cm.road_condition : COVER_ROAD_WORN;
	bool way_stones = road_stones_kind(way_surface, way_condition) != ROAD_STONES_NONE;
	int ids[5] = int[5](cm.layers.x, cm.layers.y, GS_GRASS_SHORT, GS_LITTER,
		way_stones ? ROAD_STONES_GRAIN_LAYER : int(road_row(way_surface, 0)));
	float ws[5] = float[5](cm.weights.x * rest, cm.weights.y * rest, (1.0 - cm.hold) * (1.0 - wood) * rest, wood * rest, road);
	int top0 = -1;
	int top1 = -1;
	for (int i = 0; i < 5; i++) {
		if (ids[i] < 0 || ws[i] <= 0.01) {
			continue;
		}
		if (top0 < 0 || ws[i] > ws[top0]) {
			top1 = top0;
			top0 = i;
		} else if (top1 < 0 || ws[i] > ws[top1]) {
			top1 = i;
		}
	}
	if (top0 < 0) {
		slope = vec3(0.0);
		return vec3(1.0);
	}
	ivec2 layers = ivec2(ids[top0], top1 >= 0 ? ids[top1] : -1);
	vec2 weights = vec2(ws[top0], top1 >= 0 ? ws[top1] : 0.0);
	// a way of drawn stones (road_stones()): its picture only their grain, the stones themselves taken back here, at the pixel's
	// size over the texel's, by the way's share; other paving's joints are its picture's, taken back more (GS_PAVING_JOINTS)
	int stones_kind = road_stones_kind(way_surface, way_condition);
	// how much of the way there is drawn stones: where the cell beside has another road (cover.road_b), stone by stone as road_paint()
	float t_b = road_stones_blend(xz, cm.road_surface, cm.road_condition, cm.road_surface_b, cm.road_condition_b, cm.road_b,
		length(fwidth(xz)));
	float stones_share = stones_kind != ROAD_STONES_NONE ? 1.0 - t_b : 0.0;
	int stones_b = road_stones_kind(cm.road_surface_b, cm.road_condition_b);
	if (cm.road_b > 0.0 && stones_b != ROAD_STONES_NONE) {
		stones_share += t_b;
		stones_kind = stones_kind != ROAD_STONES_NONE ? stones_kind : stones_b;
	}
	bool paved = road_row(way_surface, 12) > 0.5;
	float way_lost = way_stones ? ROAD_STONES_GRAIN : (paved ? GS_PAVING_JOINTS : 1.0);
	vec3 factor = gs_near_detail(xz, dx, dy, texel, share, layers, weights, bvec2(top0 == 4, top1 == 4),
		way_stones ? ROAD_STONES_GRAIN_SCALE : road_row(way_surface, 7), paved, way_lost, slope);
	if (stones_kind != ROAD_STONES_NONE && road * share * stones_share > 0.001) {
		vec2 s_pixel = vec2(0.0);
		vec2 s_texel = vec2(0.0);
		bool own_stones = road_stones_kind(cm.road_surface, cm.road_condition) != ROAD_STONES_NONE;
		int stones_cond = own_stones ? cm.road_condition : cm.road_condition_b;
		int stones_surface = own_stones ? cm.road_surface : cm.road_surface_b;
		float pixel = length(fwidth(xz));
		// parallax near (road_stones_parallax()): the joints sink and the stones stand up seen at a slant; fewer steps further off
		int steps = road_stones_parallax_steps(eye_away);
		vec2 seen = road_stones_parallax(xz, stones_kind, stones_surface, stones_cond, pixel, to_eye, steps);
		// the stones at the pixel's size (where the parallax moved the point) and at the texel's, in ONE loop the GPU's compiler cannot
		// unroll: two calls were two whole looks in the compiled shader (FIX.572)
		vec3 at_pixel = vec3(1.0);
		vec3 at_texel = vec3(1.0);
		int looks = 2 + int(min(pixel, 0.0));
		for (int i = 0; i < looks; i++) {
			vec2 s_one;
			vec3 one = road_stones(i == 0 ? seen : xz, stones_kind, stones_surface, stones_cond, i == 0 ? pixel : texel, s_one).rgb;
			if (i == 0) {
				at_pixel = one;
				s_pixel = s_one;
			} else {
				at_texel = one;
				s_texel = s_one;
			}
		}
		float w = road * share * stones_share;
		factor *= mix(vec3(1.0), clamp(at_pixel / max(at_texel, vec3(0.05)), vec3(0.25), vec3(3.0)), w);
		slope += gs_bump3(s_pixel - s_texel) * w;
	}
	return factor;
}
#endif
#endif

#ifdef MOUNTAIN_SURFACE
// How much of the reported snow holds at a point of the mountain surface: on flats and gentle slopes, the steep rock and
// the ridges bare, the rock's own height choosing which parts first (no white sheet down a face).
float cover_hold(vec3 normal, MountainPoint m) {
	float cover_slope = length(normal.xz) / max(normal.y, 0.001);
	return 1.0 - smoothstep(0.5, 0.95, cover_slope + (m.rock_height - 0.45) * 0.6 * m.rock + m.ridge * 0.2 - m.gully * 0.2);
}
#endif

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 made = at.xz;
	vec2 read = at.xz;
	vec2 own_cell = vec2(-1e9);
	ivec3 own_bits = ivec3(0);
	if (split_on) {
		// Ring 0's vertex on a cut line where one is near (ring0_snap()); the rings move only by translation, so the shift is the model's.
		vec2 on = ring0_snap(at.xz, read, own_cell, own_bits);
		VERTEX.xz += on - at.xz;
		at.xz = on;
	}
	world_xz = at.xz;
	float h = split_on ? ring0_height_known(read, own_cell, own_bits) : ring_height(at.xz, spacing);
#ifdef LAND_BAKE
	// Ring 0's own heights, its cuts' steps among them, so the bake's slope and faces are ring 0's.
	h = ring0_height(at.xz);
#endif
	float lifted = lift_of(at.xz, h);
	// The outer band of a ring runs into the next coarser ring's surface, so the two meet without a crack: its height
	// eases to the triangles of the coarser ring's lattice round it (the coarse ring is cut as ring 0 is: the lattice's
	// points stand at 1 + n * coarse, the quad cut by the parity of its index), and the lift is eased with it: each
	// corner is lifted at its own place, as that ring's own vertices are (the ramp is not linear), and the ease is
	// between lifted heights.
	vec2 local = at.xz - ring_centre;
	float band = smoothstep(0.8, 0.97, max(abs(local.x), abs(local.y)) / ring_half);
	if (band > 0.0) {
		vec2 lattice = (at.xz - 1.0) / coarse;
		vec2 cell = floor(lattice);
		vec2 t = lattice - cell;
		vec2 p00 = cell * coarse + 1.0;
		vec2 p10 = p00 + vec2(coarse, 0.0);
		vec2 p01 = p00 + vec2(0.0, coarse);
		vec2 p11 = p00 + vec2(coarse);
		float h00 = ring_height(p00, coarse);
		float h10 = ring_height(p10, coarse);
		float h01 = ring_height(p01, coarse);
		float h11 = ring_height(p11, coarse);
		bool even = ((int(cell.x) + int(cell.y)) & 1) == 0;
		float coarse_h = tri_lerp(h00, h10, h01, h11, t, even);
		float coarse_lift = tri_lerp(lift_of(p00, h00), lift_of(p10, h10), lift_of(p01, h01), lift_of(p11, h11), t, even);
		h = mix(h, coarse_h, band);
		lifted = mix(lifted, coarse_lift, band);
	}
	// The slope from the heights a vertex apart, for the rock, the snow and the light; over the outer band the step
	// widens to the next coarser ring's, as its heights ease to that ring's, so the two light their seam alike. At a
	// ring's own step to the edge, the light and the rock changed along a straight line at every ring's edge, 384 and
	// 768 units out (the review of 2026-09-30, T5d).
	float e = mix(spacing, coarse, band);
	float h_east = land_height(at.xz + vec2(e, 0.0));
	float h_west = land_height(at.xz - vec2(e, 0.0));
	float h_south = land_height(at.xz + vec2(0.0, e));
	float h_north = land_height(at.xz - vec2(0.0, e));
	float hx = h_east - h_west;
	float hz = h_south - h_north;
	slope_normal = normalize(vec3(-hx, 2.0 * e, -hz));
	vec4 kinds_here;
	vec3 more_here;
	face_kind_at(at.xz, kinds_here, more_here);
	face_kind = kinds_here;
	face_more = more_here;
	face_span = vec2(max(max(max(h_east, h_west), max(h_south, h_north)), h), min(min(min(h_east, h_west), min(h_south, h_north)), h));
	ground = h;
	// The skirt hangs below the ring's edge (its vertices' colour is red); a tile's (Ring0Tiles) only on the square's own
	// edge, elsewhere it lies on its edge, of no area.
	vec2 from_centre = abs(made - ring_centre);
	bool on_edge = abs(max(from_centre.x, from_centre.y) - ring_half) < 0.01;
	float drop = COLOR.r > 0.5 && on_edge ? skirt_depth : 0.0;
	// Under a plate the land lies `base` below it; where the surface owns the ground there is none.
	float under = base;
	if (owned_on) {
		under *= 1.0 - textureLod(world_owned, world_uv(at.xz), 0.0).r;
	}
	float footprint_drop = footprint_sunk(at.xz);
	sunk = footprint_drop > 0.0 ? 1.0 : 0.0;
	VERTEX.y += lifted + under - drop - footprint_drop;
	world_at = vec3(at.x, at.y + lifted + under - drop - footprint_drop, at.z);
}

void fragment() {
	// The next finer ring draws its own square.
	if (inner.z > inner.x && world_xz.x > inner.x && world_xz.x < inner.z && world_xz.y > inner.y && world_xz.y < inner.w) {
		discard;
	}
#ifndef LAND_BAKE
	if (land_cut_count > 0 && in_land_cut(world_xz)) {
		discard;
	}
#endif
	vec2 uv = world_uv(world_xz);
	// The land gives way to the rooms' rectangles exactly: the point's own texel of the mask, unfiltered -- the rooms
	// built in detail (built_in_detail()); the others it draws, as ground in their colours (FIX.22).
	// Read filtered, the mask rounded every corner, and in a cell with no room between rooms the land was
	// cut back to a lens, the sky showing in its corners.
	ivec2 mask_size = textureSize(room_mask, 0);
	float per_cell = float(mask_size.x) / world_box.z;
	ivec2 texel = clamp(ivec2(floor(uv * vec2(mask_size))), ivec2(0), mask_size - 1);
	float marked = mark_at(texel);
#ifndef LAND_BAKE
	if (marked > 0.5 && built_in_detail(texel)) {
		// A room's plate (a built or dug floor, a deck: one ground, 2026-10-17 part D): the bake lays the land at the
		// plate's floor over its whole rectangle, so the land gives way to the rectangle exactly, with no wandering edge.
		if (marked >= FOOTPRINT_TOP) {
			discard;
		}
		// A portal's footprint (WorldTerrain.FOOTPRINT_MARK): the land lies across it as far as its wandering line
		// (footprint_keeps()); past the line it gives way only on a triangle none of whose vertices sank (`sunk` 0): the land
		// diving under the footprint's ground (footprint_sunk()) is drawn whole, its very top too (a band of it left out showed
		// as a crack along the dive's brow), so
		// whatever the ground's rim leaves open along the line, or along a straight side towards a room, shows the land's
		// own face below it, not the sky (the slit along 8659's side of space:mume:2628455 at High Ledge, 2026-10-18).
		if (!footprint_keeps(texel, world_xz) && sunk <= 0.0) {
			discard;
		}
	}
#endif
	// How near the edge of the cut along the line of sight this point of the land stands (0 to 1): tinted as cut earth.
	float cut_rim = 0.0;
	// Read outside the branch (a texture read in a branch has no slope to choose its detail by).
	float cut_wander = textureLod(noise_map, world_xz / 23.0, 0.0).a;
	float cut_grain = textureLod(noise_map, world_xz / 5.0, 0.0).a;
	if (cutaway > 0.001) {
		vec3 to_eye = CAMERA_POSITION_WORLD - look_at;
		vec3 axis = orthographic > 0.5 ? -CAMERA_DIRECTION_WORLD : to_eye / max(length(to_eye), 0.001);
		float eye_distance = dot(to_eye, axis);
		vec3 offset = world_at - look_at;
		float along = dot(offset, axis);
		if (along > cut_away.x * 0.5 && along < eye_distance) {
			// Only land rising over the line of sight can hide the character: the ground before it, under
			// the line, stays, or a hole opened in front of the character that grew and shrank with the zoom.
			// No limit of the cut is a plane (nothing natural stands on a straight line): how much of the land is
			// taken is the product of three soft limits -- round the line, over it, away from the character -- two of
			// them moved by the land's own noise, and the cut is where that is more than a threshold of the same
			// noise, finer, with a little of a screen pattern for the last pixels of its edge.
			vec3 on_line = look_at + axis * along;
			float radius = (orthographic > 0.5 ? CUT_RADIUS * 2.0 : CUT_RADIUS + along * CUT_WIDENS) * cutaway;
			float off = length(offset - axis * along);
			float round_line = 1.0 - smoothstep(radius * 0.4, radius, off);
			float over_line = smoothstep(-cut_under, 0.4, world_at.y - on_line.y + (cut_wander - 0.5) * cut_under);
			float away = smoothstep(cut_away.x, cut_away.y, along + (cut_wander - 0.5) * (cut_away.y - cut_away.x) * 0.8333);
			float amount = round_line * over_line * away;
			float pattern = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
			float threshold = 0.06 + 0.88 * mix(cut_grain, pattern, 0.2);
			if (amount > threshold) {
				discard;
			}
			cut_rim = smoothstep(threshold - 0.4, threshold, amount);
		}
	}
	vec2 inside = vec2(min(uv.x, 1.0 - uv.x) * world_box.z, min(uv.y, 1.0 - uv.y) * world_box.w);
#ifndef LAND_BAKE
	if (texture(noise_map, world_xz / 37.0).a > smoothstep(0.0, edge_cells, min(inside.x, inside.y))) {
		discard;
	}
#endif
#ifdef LAND_SAMPLED
	// The baked land (LandBake, the laptop's frame cost of 2026-10-23): the colour and the bumped normal from the bake's
	// levels; the cover, the grain and the light below stay live.
	vec3 normal = normalize(slope_normal);
	vec2 class_wander = (vec2(texture(noise_map, world_xz / 47.0 + vec2(0.13, 0.71)).r, texture(noise_map, world_xz / 47.0 + vec2(0.67, 0.29)).r) - 0.5) * 14.0
		+ (vec2(texture(noise_map, world_xz / 11.0 + vec2(0.41, 0.05)).g, texture(noise_map, world_xz / 11.0 + vec2(0.93, 0.57)).g) - 0.5) * 5.0;
	vec3 color;
	vec3 lit_bump;
	float sea;
	vec3 baked_cover;
	land_baked(world_xz, color, lit_bump, sea, baked_cover);
	float baked_hold = baked_cover.r;
	vec4 near = texture(noise_map, world_xz / 29.0);
	vec4 far = texture(noise_map, world_xz / 260.0);
#ifdef MOUNTAIN_SURFACE
	// A cut's face (a drawn triangle standing steeper than the smooth land: ms_facing()) has no texels in a bake seen from
	// above: its rock, bump and snow stay live there, as the full shader lays them (mountain_point(), the snow's hold). The
	// branch takes in every pixel of a quad that has one (fwidth), so the reads inside keep their derivatives.
	float live_face;
	ms_facing(normal, live_face);
	// A steep face too (FIX.264, the user at 8187: "the strange flat surfaces"): the bake's texels, a square of land seen from
	// above, are drawn out down a face standing steeper than about 30 degrees (the smooth normal's or the drawn triangle's),
	// in streaks whose outline is a chunk's or a level's straight edge; its rock is laid live as a cut's face is.
	vec3 drawn_facing = cross(dFdx(world_at), dFdy(world_at));
	float drawn_steep = 1.0 - abs(drawn_facing.y) / max(length(drawn_facing), 1e-7);
	live_face = max(live_face, smoothstep(0.35, 0.6, max(1.0 - normal.y, drawn_steep)));
	if (mountain_surface_on && (live_face > 0.001 || fwidth(live_face) > 0.0)) {
		float country = country_on ? texture(world_country, world_uv(world_xz)).r : 0.0;
		float mountain = smoothstep(0.3, 0.56, country + (near.g - 0.5) * 0.3 + (far.b - 0.5) * 0.24);
		MountainPoint fp = mountain_point(world_xz, ground, normal, mountain, 0.0, near, far, CAMERA_POSITION_WORLD);
		vec3 face_bump = fp.bumped;
		vec3 face_colour = mix(color, fp.rock_colour * 0.92, fp.rock);
		float face_snow = ground > snow_line - MS_SNOW_REACH ? mountain_snow_share(world_xz, ground, normal, fp, near, far, face_bump) : 0.0;
		face_colour = mix(face_colour, mountain_snow_colour(world_xz, normal, fp), face_snow);
		color = mix(color, face_colour, live_face);
		lit_bump = normalize(mix(lit_bump, face_bump, live_face));
		baked_hold = mix(baked_hold, cover_hold(normal, fp), live_face);
	}
#endif
	// The open water and the road as baked (pass 2; `sea` is the flat water, pass 1); the reported snow's hold is
	// baked_hold, the mountain surface's rule below off.
	float river = baked_cover.b;
	float room_share = 0.0;
	float room_wet = 0.0;
	float road_here = baked_cover.g;
	// a road's pools: the bake's flat water where its road is (pass 1 b carries both; no sea lies on a road)
	float road_pool = sea * smoothstep(0.4, 0.8, road_here);
	bool mountain_on = false;
#ifdef MOUNTAIN_SURFACE
	MountainPoint mp;
#endif
	// The marsh, for the land's sheen (FEAT.382 B): not in the bake's passes, one read of the classes here (the full shader's
	// marsh_share, without the cover's hold).
	float marsh_here = smoothstep(0.2, 0.6, texture(world_classes, world_uv(world_xz + class_wander)).g);
#else
	vec3 normal = normalize(slope_normal);
	float steep = 1.0 - normal.y;
	// The land's classes (wood, marsh, water) read through a wander of the land's noise, two scales (up to about 7 units and
	// 2.5), so a class never ends on the straight line its texels blend along (the user, 2026-10-18 at 7492 High Moors: the dark
	// water and the marsh "have straight cut edges against the grass").
	vec2 class_wander = (vec2(texture(noise_map, world_xz / 47.0 + vec2(0.13, 0.71)).r, texture(noise_map, world_xz / 47.0 + vec2(0.67, 0.29)).r) - 0.5) * 14.0
		+ (vec2(texture(noise_map, world_xz / 11.0 + vec2(0.41, 0.05)).g, texture(noise_map, world_xz / 11.0 + vec2(0.93, 0.57)).g) - 0.5) * 5.0;
	vec4 kind = texture(world_classes, world_uv(world_xz + class_wander));
	vec4 near = texture(noise_map, world_xz / 29.0);
	vec4 far = texture(noise_map, world_xz / 260.0);
	float h = ground;
	// The land's own grass where the cover map says nothing (the cover's grounds: ground_point()).
	vec3 color = srgb_in(grass_color);
	// Forest: crowns, and the dark between them.
	float crowns = texture(noise_map, world_xz / 11.0).g;
	vec3 wood = srgb_in(forest_color) * mix(0.74, 1.12, smoothstep(0.25, 0.7, crowns));
	// The ground surface (ground_surface.gdshaderinc): the grass and the forest floor as pictures, for the land's own
	// ground here and for the paint's classes (land_paint()), which are read once, here. Off, `gp` hands the old colours on.
	vec2 ground_dx = dFdx(world_xz);
	vec2 ground_dy = dFdy(world_xz);
	// The cover map (cover_ground.gdshaderinc): the rooms' grounds by their words. Where it holds, the classes' wood and marsh
	// (classes.bin, the land beyond the rooms) give way to it near; from afar a wood keeps its crowns' shade.
#ifdef LAND_BAKE
	// The bake's camera hangs 2000 units up: the cover's far fade by the distance from the character instead (its texels are
	// drawn round it), or the baked land had its patches and accents' tints half faded, washed out against the live land.
	CoverMix cover = cover_read(world_xz, distance(world_xz, focus));
#else
	CoverMix cover = cover_read(world_xz, length(CAMERA_POSITION_WORLD - world_at));
#endif
	float cover_near = cover.hold * (1.0 - smoothstep(0.15, 0.6, length(fwidth(world_xz))));
	float wood_blend = smoothstep(0.25, 0.6, kind.r) * (1.0 - cover_near) * (1.0 - cover.open);     // (an open ground's grass at a wood's soft side)
	float wood_share = wood_blend;
	float marsh_share = smoothstep(0.2, 0.6, kind.g) * (1.0 - cover.hold);
	// The shore (FIX.262 item 7, the census at 110563: "the sand-and-grass band reads as plain grass"): the low band by height
	// as before, and a band along the sea's own edge, where the classes' blue (wandered, so no texel's line) fades out beside
	// the sea (the sea mask, read here once for the waves below too), whatever the land's height there, under a few units;
	// grass through it in patches (shore_sand below).
	float ocean = texture(world_sea_mask, uv).r;
	float coast = smoothstep(0.08, 0.5, kind.b) * (1.0 - smoothstep(LAND_READ_SEA, LAND_READ_SEA_FULL, kind.b)) * smoothstep(0.0, 0.3, ocean)
		* (1.0 - smoothstep(3.0, 7.0, h));
	// The low band by height is the sea coast's, not every valley's (FIX.368: the Lhun's valley past the mapped rooms lies at
	// 0..1.4 units, under the sea's level in places, and its sand read as a dried-out white river): it needs the sea near.
	// The mask's mip 1 (2 texels square, about a cell) says how much sea lies round the point; with less than a quarter there the low
	// land is the land's own ground. No mask (all white) is all sea near, as before. FIX.368 (2026-12-04): mip 3 (a 4-cell block, filtered
	// between blocks) with sand from 12 % sea laid the band four to eight cells up the Lhun's valley from its mouth (104303); the sea's own
	// beach is the classes' coast (`coast`, above), which this never narrows.
	float sea_near = smoothstep(0.25, 0.6, textureLod(world_sea_mask, uv, 1.0).r);
	float shore_share = max(smoothstep(1.4, 0.3, h) * sea_near, coast);
	// The mountain surface is worked out first (it reads none of the ground's), so the ground's pictures are not read where
	// its rock covers them whole (the review of 2026-10-23; at 7014 most of the view is mountain land). The face is read
	// once for both paths.
	float face_share = rock_face(uv, world_xz);
	// An abrupt face (a hill's closed side to other land, bake/abrupt_face.py; faces.bin's FACE_ABRUPT) is rock from a lower slope
	// than open land (abrupt_rock()): a 45-degree hill face read as a grassy step under the open land's rule (489, FEAT.226 round 6).
	float abrupt_rock = abrupt_rock_at(steep);
	face_share = max(face_share, abrupt_rock);
	bool mountain_on = false;
#ifdef MOUNTAIN_SURFACE
	mountain_on = mountain_surface_on;
#endif
	float stone_grain = texture(noise_map, world_xz / 17.0 + vec2(0.0, h * 0.02)).b;
	// Round the mountains' rooms the land is the mountains' ground, whatever its height (world_country, TODO FIX.82: the
	// land round the Redhorn's trail was grass, "an open green valley instead of a mountainside"): the rooms' own rock,
	// scree in patches and what grows there showing through in a few, to a line the land's noise breaks, so that it
	// follows no cell's edge. A wood keeps most of its floor, a marsh all of it.
	float mountain = 0.0;
	if (country_on) {
		float country = texture(world_country, uv).r;
		mountain = smoothstep(0.3, 0.56, country + (near.g - 0.5) * 0.3 + (far.b - 0.5) * 0.24);
	}
	float ground_shown = 1.0;
#ifdef MOUNTAIN_SURFACE
	MountainPoint mp;
	if (mountain_on) {
		mp = mountain_point(world_xz, h, normal, mountain, face_share, near, far, CAMERA_POSITION_WORLD);
		ground_shown = 1.0 - smoothstep(0.9, 1.0, max(mp.rock, face_share));
	}
#endif
	GroundPoint gp = ground_point(world_xz, ground_dx, ground_dy, color, wood_share, cover,
		length(normal.xz) / max(normal.y, 0.001), marsh_share, shore_share, crowns, ground_shown, near, far);
	if (gp.on) {
		color = gp.grass;
		wood = gp.wood_floor;
		// The litter between the grass by the pictures' heights, along the class's own wandering line.
		wood_blend = gs_height_mix(wood_blend, gp.grass_h, gp.floor_h);
	}
	color = mix(color, wood, wood_blend);
	// The water by the user's rule (2026-10-18): in a cell the surface owns, where the bake's water mask is known round the camera
	// (water_level_near), water is painted only inside the mask AND under its level; a room of water lends its water colour nowhere
	// else (its cell's square), and the classes' blue does not run up the banks and cliffs. Marsh is ground paint (wet ground, its
	// pools), never a sheet.
	float reach_level = water_level_at(world_xz, world_origin);
	bool levels_here = water_level_rect.w > 0.5 && owned_on && textureLod(world_owned, uv, 0.0).r > 0.5;
	bool under_water = reach_level > WATER_DRY + 1.0 && h < reach_level + 0.02;
	// Marsh: wet ground (marsh_wet()); its pools are the water sheet's.
	vec3 wet = marsh_wet(gp.marsh, near, far, crowns);
	vec3 marsh_ground = wet;
	color = mix(color, wet, smoothstep(0.25, 0.6, kind.g) * (1.0 - cover.hold));
	// The land before the mountains' ground, high ground and steep (the mountain surface starts from it); the bare ground
	// only where the mountain surface is off (it lays its own over `lowland`).
	vec3 lowland = color;
	if (country_on && !mountain_on) {
		vec3 bare = stony_ground(world_xz, h, stone_grain, near.b);
		bare = mix(bare, color, smoothstep(0.58, 0.8, near.r * 0.6 + far.r * 0.4) * 0.4);
		color = mix(color, bare, mountain * (1.0 - 0.65 * smoothstep(0.25, 0.6, kind.r)) * (1.0 - smoothstep(0.25, 0.6, kind.g)));
	}
	// High and steep: scree, then rock, then snow, their lines broken.
	float alpine = smoothstep(rock_line - 25.0, rock_line + 25.0, h + (far.g - 0.5) * 40.0);
	// Not over the mountains' own ground, which has its scree already: the scree's olive over it was the green valley
	// again from 95 up (the off-screen captures of 2026-10-07 at 15257, 114).
	// The flat rock, scree and snow only where the mountain surface is off: it lays its own from `lowland` over all of
	// them (the laptop's frame cost of 2026-10-23: both were paid for every pixel).
	float rocky = 0.0;
	vec3 crag = vec3(0.0);
	float snowy = 0.0;
	if (!mountain_on) {
		color = mix(color, scree_ground(stone_grain), alpine * 0.7 * (1.0 - mountain));
		rocky = max(smoothstep(0.3, 0.55, steep), alpine * smoothstep(0.12, 0.32, steep));
		vec3 stone = soft_face(mountain_rock(world_xz, h, stone_grain), world_xz, h, 1.0);
		color = mix(color, stone, rocky);
		// Steep land is a rock face with an uneven top (rock_face()).
		crag = face_rock(world_xz, h, stone_grain);
		color = mix(color, crag, face_share);
		snowy = smoothstep(snow_line - 12.0, snow_line + 12.0, h + (far.r - 0.5) * 50.0) * (1.0 - smoothstep(0.45, 0.7, steep));
		color = mix(color, srgb_in(snow_color), snowy);
	}
	// The mountain surface in place of the flat rock, scree and snow above (mountain_surface.gdshaderinc): the mountain
	// land's grass, then the scree and the textured rock in strata; a rock face is that rock; the snow is laid after the
	// paint (below), its share known now for the rooms' blend.
	vec3 lit_bump = normal;
	vec3 mountain_says = vec3(0.0);
	float mountain_snow = 0.0;
#ifdef MOUNTAIN_SURFACE
	if (mountain_on) {
		float wood_here = smoothstep(0.25, 0.6, kind.r);
		float marsh_here = smoothstep(0.25, 0.6, kind.g);
		// Mountain grass higher up: drier, thinner, a little browner.
		float upland = mp.land * smoothstep(rock_line - 50.0, rock_line + 20.0, h + (far.g - 0.5) * 40.0);
		vec3 c = mix(lowland, lowland * vec3(1.04, 0.98, 0.86) * 0.96, upland * 0.7 * (1.0 - wood_here));
		c = mix(c, mp.scree_colour, mp.scree * (1.0 - 0.6 * wood_here) * (1.0 - marsh_here));
		float face = face_share;
		float rock_here = max(mp.rock, face);
		c = mix(c, mp.rock_colour * mix(1.0, 0.92, face), rock_here);
		color = c;
		crag = mp.rock_colour * 0.92;
		rocky = rock_here;
		lit_bump = mp.bumped;
		// Far under the snow line (by more than the most it moves: its noise, a point's lie, the high range's drop) no snow
		// lies, and its eight height reads for the valley floor are skipped.
		if (h > snow_line - MS_SNOW_REACH) {
			mountain_snow = mountain_snow_share(world_xz, h, normal, mp, near, far, lit_bump);
		}
		snowy = mountain_snow;
		mountain_says = vec3(rock_here, mp.land, 1.0);
	}
#endif
	// The rooms not built in detail (FIX.22): each cell takes the ground of the cell its bent point falls in, blended
	// over a width that grows with the pixel with the cells round the nearest corner, as the rooms' own grounds blend
	// (terrain.gdshader's land_blend()); a cell with no room drawn is the land's own. The bend fades out as a cell
	// shrinks to a few pixels, so far off the cells meet on soft straight lines rather than crawling ones. Rock and
	// snow keep a little of their say over a room, the land's rivers, shore and roads none: the room's own roads are
	// drawn below.
	// R6 hook: the land's own colour before the rooms' grounds, for land_paint().
	vec3 land_ground = color;
	float room_share = 0.0;
	float room_wet = 0.0;
	// How much of the rooms' share is open land (a field's, a marsh's), which the shore's sand runs on over.
	float room_open = 0.0;
	bool home_drawn = false;
	// The cell is a trodden path's free cell (GroundRaster.PATH_MARK: no room, a path; docs/current/ground-and-ways.md, "Trodden paths"): the
	// land's own ground, and its path drawn below as a room's road is.
	bool home_path = false;
	// How sheer the drawn land stands (FIX.264, the user at 8187: "the strange flat surfaces"): the steeper of the smooth normal
	// and the drawn triangle's own facing (past ring 0 a face is a few big triangles under a gently leaning normal). A room's
	// ground is laid from above (room_colour(), its pictures by world_xz), so on a sheer face inside the room's cell it was drawn
	// out down the face in streaks, the cell's outline a straight edge across the rock; there the room keeps CLIFF_ROOM_SHARE.
	// Taken here, outside the rooms' branch, so every pixel of a quad has the derivatives.
	vec3 drawn_facing = cross(dFdx(world_at), dFdy(world_at));
	float drawn_steep = 1.0 - abs(drawn_facing.y) / max(length(drawn_facing), 1e-7);
	float sheer = smoothstep(0.35, 0.6, max(steep, drawn_steep));
	if (rooms_drawn) {
		float cell_pixel = length(fwidth(world_xz)) / 16.0;
		vec2 bend = (vec2(texture(noise_map, world_xz / 131.0).r, texture(noise_map, world_xz / 131.0 + vec2(0.43, 0.29)).r) - 0.5) * 0.7
			+ (vec2(texture(noise_map, world_xz / 37.0).r, texture(noise_map, world_xz / 37.0 + vec2(0.17, 0.71)).r) - 0.5) * 0.3
			// a fine wander too (a few units over 7): a room's ground tint never meets the next along a straight cell line (708's square field)
			+ (vec2(texture(noise_map, world_xz / 7.3 + vec2(0.41, 0.19)).g, texture(noise_map, world_xz / 7.3 + vec2(0.07, 0.63)).g) - 0.5) * 0.3;
		bend *= 1.0 - smoothstep(0.12, 0.5, cell_pixel);
		// In cells of the box, x east and y south, each cell from n to n + 1.
		vec2 cell = vec2(world_xz.x / 16.0 + world_origin.x, -world_xz.y / 16.0 + world_origin.y);
		vec2 r = vec2(cell.x - world_box.x + 0.5, world_box.y + 0.5 - cell.y) + vec2(bend.x, -bend.y);
		vec2 corner = floor(r + 0.5);
		vec2 off = r - corner;
		float soft = 0.08 + cell_pixel * 1.5;
		float corner_reach[4];
		float nearest = 1e4;
		for (int k = 0; k < 4; k++) {
			vec2 side = vec2(k % 2 == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0);
			corner_reach[k] = length(max(-side * off, vec2(0.0)));
			nearest = min(nearest, corner_reach[k]);
		}
		vec3 sum = vec3(0.0);
		float rooms = 0.0;
		float total = 0.0;
		float wet = 0.0;
		// A room built in detail lends its ground only to a room the land draws beside it, whose blend runs on to its
		// side: the land between the rooms and the land reaching into a room's side are the land's own there, or a
		// river's colour lay over the land beside it in pools.
		ivec2 home = ivec2(floor(vec2(cell.x - world_box.x + 0.5, world_box.y + 0.5 - cell.y)));
		vec4 home_ground = room_ground(home);
		home_drawn = home_ground.a >= 0.05 && !cell_built(home);
		home_path = home_ground.a > 0.002 && home_ground.a < 0.05;
		for (int k = 0; k < 4; k++) {
			float w = 1.0 / (1.0 + pow((corner_reach[k] - nearest) / soft, 4.0));
			if (w < 0.002) continue;
			vec2 side = vec2(k % 2 == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0);
			ivec2 t = ivec2(floor(corner + side * 0.5));
			vec4 g = room_ground(t);
			total += w;
			if (g.a < 0.05 || (!home_drawn && cell_built(t))) continue;
			int kind = room_kind(g.a);
			bool watery = kind >= 4 && kind <= 6;
			room_open += (kind == 0 || kind == 5) ? w : 0.0;
			if (levels_here && watery && !under_water) {
				// out of the mask or over the level: the bank's ground (a river's, a lake's), a marsh's wet ground (shallows)
				sum += (kind == 5 ? marsh_ground : land_ground) * w;
				rooms += w;
				continue;
			}
			sum += room_colour(g, world_xz, near, far, crowns, gp, min(cover.hold + cover.open, 1.0)) * w;
			rooms += w;
			wet += watery ? w : 0.0;
		}
		if (rooms > 0.0) {
			room_share = rooms / total;
			room_wet = wet / rooms;
			room_open /= rooms;
			// On a cliff (cliff_at()) the ground under the room is rock and the room keeps a tenth of its colour, so a
			// step between rooms a climb apart reads as rock from far, as its face does near, not as a green ramp; a
			// room of water keeps all of it, as it lies flat.
			float cliff = cliff_at(uv, near.b, stone_grain);
			color = mix(color, crag, cliff);
			float hold = mix(1.0 - 0.45 * max(rocky, snowy), CLIFF_ROOM_SHARE, max(max(cliff, sheer), abrupt_rock));
			// A room of water keeps all of its colour where it lies flat; on a sheer face it is the bank's wall, rock as any.
			color = mix(color, sum / rooms, room_share * mix(hold, 1.0, room_wet * (1.0 - sheer)));
		}
	}
	// R6 hook: the paint over the owned cells (land_paint.gdshaderinc; nothing without paint_on).
	bool paint_roads = true;
	float painted_way;
	vec3 way_bump;
	float road_pool;
	mountain_says.x = max(mountain_says.x, abrupt_rock);       // (the paint keeps an abrupt face's rock under its classes, as the mountains')
	// The land round the ways, for how a road meets it (road_surface.gdshaderinc): a wood's floor, the sand, a marsh's mud.
	RoadLand road_land;
	road_land.litter = max(cover.litter, wood_blend);
	road_land.sand = max(cover.sandy, shore_share);
	road_land.mud = max(cover.muddy, marsh_share);
	road_land.near = gs_near_share(max(length(ground_dx), length(ground_dy)), length(CAMERA_POSITION_WORLD - world_at));
	color = land_paint(color, land_ground, world_xz, h, normal, near, far, crowns, mountain_says, gp, cover, road_land, paint_roads,
		painted_way, way_bump, road_pool);
#ifdef MOUNTAIN_SURFACE
	// The mountains' snow over everything the land has drawn, a trodden way showing through a little.
	if (mountain_on) {
		color = mix(color, mountain_snow_colour(world_xz, normal, mp), mountain_snow * (1.0 - painted_way * 0.4));
	}
#endif
	// The shore, the water, rivers and roads.
	float sea = smoothstep(LAND_READ_SEA, LAND_READ_SEA_FULL, kind.b) * (1.0 - room_share);
	// Where the water mask holds (an owned cell round the camera), the lakes and rivers of the classes only under the level.
	float mask_hold = levels_here && !under_water ? 0.0 : 1.0;
	sea *= levels_here ? max(ocean, mask_hold) : 1.0;
	// A river painted from Arda's lies in a bed; on a steep mountainside, where the fit laid one across
	// the slope, it would read as a river standing over its banks, so it fades there.
	float river = smoothstep(LAND_READ_RIVER, LAND_READ_RIVER_FULL, kind.b) * (1.0 - sea) * (1.0 - smoothstep(0.22, 0.42, steep)) * (1.0 - room_share) * mask_hold;
	// The sand and grass band: the sand in patches of the land's noise, the grass between; along the sea over a field's or a
	// marsh's room too (it was the land's only, and the coast's rooms drew plain grass to the water), not over a town's.
	// Over the rooms the sea's edge only, not the low band (a field near the sea's level would be sand whole).
	float sand_patches = mix(0.45, 0.9, smoothstep(0.35, 0.65, near.b * 0.7 + crowns * 0.3));
	float shore_sand = sand_patches * mix(shore_share, coast * room_open, room_share);
	color = mix(color, gp.sand, shore_sand * (1.0 - sea));
	float mottle = mix(0.92, 1.06, texture(noise_map, world_xz / 23.0 + vec2(0.0, TIME * 0.01)).r);
	// The deep sea's strong waves (water.gdshaderinc's sea_waves()), at the world position; a lake keeps its grey and
	// a calm swell (world_sea_mask): the open ocean's look on Evendim was a regression.
	vec2 sea_wave = sea_waves(world_xz, TIME, SEA_STRONG);
	vec3 waves = mix(srgb_in(deep_sea_color) * mottle * sea_wave.x, SEA_CAP, sea_wave.y);
	if (ocean < 0.999) {
		vec2 lake_wave = sea_waves(world_xz, TIME, SEA_CALM);
		waves = mix(mix(srgb_in(water_color) * mottle * lake_wave.x, SEA_CAP, lake_wave.y), waves, ocean);
	}
	color = mix(color, srgb_in(river_color), river);
	color = mix(color, waves, sea);
	// Surf where the sea meets the land (FEAT.376, not on Graphics > Water Plain: the global water_detail, water.gdshaderinc's sea_surf()): a broken line of pale foam that comes up the
	// shore on each swell, on the classes' coast only (never where the world's sea meets the rooms' sea, which runs on as one
	// water), and only while a unit of the land is more than a couple of pixels, so the far map does not shimmer with it.
	float sea_kind = smoothstep(LAND_READ_SEA, LAND_READ_SEA_FULL, kind.b) * (1.0 - room_share);
	float surf_near = 1.0 - smoothstep(0.25, 0.6, length(fwidth(world_xz)));
	if (water_detail > 0.5 && sea_kind > 0.001 && sea_kind < 0.999 && surf_near > 0.0) {
		color = mix(color, SEA_CAP, sea_surf(world_xz, 1.0 - sea_kind, TIME, mix(SEA_CALM, SEA_STRONG, ocean)) * surf_near);
	}
	float road_here = smoothstep(0.3, 0.6, kind.a) * (1.0 - sea) * (1.0 - room_share);
	color = mix(color, srgb_in(road_color), road_here * 0.85);
	// The trodden way under the snow (lay_cover()): the classes' roads, the painted ways, the rooms' roads below.
	road_here = max(road_here, painted_way);
	// A room's roads, as its floor draws them (road_line.gdshaderinc): from where each crosses into the room beside it
	// (room_offsets), wandering between, round at a corner, their edges ragged as the floor's are, so that a road runs
	// on across the window's edge; crisp, since the roads are what a way is found by on the map. They were straight arms
	// from the cell's middle to the middles of its sides, and from above they stepped along the cells' grid.
	// A path's free cell draws its path whole (weight 1), not by the rooms' share: its ground is the land's own.
	if ((room_share > 0.0 && home_drawn && paint_roads) || home_path) {
		float road_share = home_path ? 1.0 : room_share;
		vec2 cell = vec2(world_xz.x / 16.0 + world_origin.x, -world_xz.y / 16.0 + world_origin.y);
		vec2 whole = floor(cell + 0.5);
		ivec2 texel = ivec2(int(whole.x - world_box.x), int(world_box.y - whole.y));
		vec4 widths = texelFetch(room_roads, texel, 0) * 255.0 / ROAD_STEP;
		if (widths != vec4(0.0)) {
			// In units from the cell's middle, x east and y south, as a tile's point; and the map position there, x east
			// and y south as the floor's own (terrain.gdshader's map_origin is (x, -y) * 16).
			vec2 point = vec2(cell.x - whole.x, whole.y - cell.y) * 16.0;
			vec2 middle = vec2(whole.x, -whole.y) * 16.0;
			vec4 offsets = (texelFetch(room_offsets, texel, 0) * 255.0 - ROAD_OFFSET_ZERO) / ROAD_OFFSET_STEP;
			vec4 styles = vec4(road_line_style(widths.x), road_line_style(widths.y), road_line_style(widths.z), road_line_style(widths.w));
			// Each road is as wide where it leaves as the mean of its width and the width the room across draws its end
			// of it (MapPresentation.roads()' edge_width, as a room's floor has it): a footpath met an earth road at
			// the cells' side at its own width, a step of a unit either side, and where the room across is built in
			// detail its floor's road, which narrows or widens to that mean, met the land's at another width (the review
			// of 2026-09-30, T8).
			vec4 edges = widths;
			ivec2 cells = textureSize(room_roads, 0);
			for (int k = 0; k < 4; k++) {
				if (road_pick(widths, k) <= 0.0) continue;
				ivec2 beside = texel + (k == 0 ? ivec2(-1, 0) : k == 1 ? ivec2(0, -1) : k == 2 ? ivec2(1, 0) : ivec2(0, 1));
				if (beside.x < 0 || beside.y < 0 || beside.x >= cells.x || beside.y >= cells.y) continue;
				float theirs = road_pick(texelFetch(room_roads, beside, 0), (k + 2) % 4) * 255.0 / ROAD_STEP;
				if (theirs > 0.0) {
					edges = road_set4(edges, k, (road_pick(widths, k) + theirs) * 0.5);
				}
			}
			float across;
			float width;
			float style;
			float ruts;
			float distance = road_line_field(point, middle + point, middle, vec2(8.0), widths, edges, styles, offsets,
				max(length(fwidth(world_xz)), 0.0005), across, width, style, ruts);
			float aa = max(fwidth(distance), 0.08);
			float road = 1.0 - smoothstep(-aa, aa, distance);
			// Drawn as its surface (road_surface.gdshaderinc): the bake's for the cell, else by its style (a street's cobbles, a stony
			// road's stones, earth). The band's distance is the joined roads' field (its corners and junctions), the ruts the nearest road's.
			float half_width = max(width * 0.5, 0.3);
			vec3 road_bump;
			// (out from the nearest road's middle line, for the tilt of its sunk core, its ruts' walls and its raised middle)
			vec2 road_away = road_across(abs(across), world_xz);
			vec4 laid = road_paint(color, world_xz, max(distance + half_width, 0.0), abs(across), half_width, ruts, road_away,
				cover, road_fallback(style > 2.5, style > 1.5 && style < 2.5), gp, road_land,
				max(length(fwidth(world_xz)), 0.0005), road_bump);
			// its pools and its kerb (road_wear.gdshaderinc)
			float road_pixel = max(length(fwidth(world_xz)), 0.0005);
			int road_fall = road_fallback(style > 2.5, style > 1.5 && style < 2.5);
			vec3 dip_bump;
			vec2 pools = road_pools(world_xz, max(distance + half_width, 0.0), abs(across), half_width, ruts, cover, road_fall,
				road_land.mud, road_pixel, dip_bump);
			road_bump += dip_bump;
			laid.rgb = road_pools_lay(laid.rgb, pools, gp.light);
			vec3 kerb_bump;
			vec4 kerb = road_kerb(world_xz, max(distance + half_width, 0.0), half_width,
				road_across(distance, world_xz), cover, color, gp.light, road_pixel, kerb_bump);
			laid.rgb = mix(laid.rgb, kerb.rgb, kerb.a);
			road_bump = road_bump * (1.0 - kerb.a) + kerb_bump;
			color = mix(color, laid.rgb, laid.a * 0.95 * road_share);
			road_pool = max(road_pool, pools.x * laid.a * road_share);
			road_here = max(road_here, road * road_share);
			way_bump += road_bump * road_share;
			painted_way = max(painted_way, road * road_share);
		}
	}
#ifdef GROUND_SURFACE
	// The ground pictures' relief on the grass and the forest floor, not on rock, snow, a way, water or a marsh.
	if (gp.on) {
		// Each ground's own relief by about its share (the classes' smoothsteps), the ways' over them.
		vec3 ground_bump = mix(gp.grass_bump, gp.floor_bump, wood_blend);
		ground_bump = mix(ground_bump, gp.marsh_bump, marsh_share);
		ground_bump = mix(ground_bump, gp.sand_bump, shore_share * 0.8);
		// Not on the mountains' land: its own surface lights it (mountain_surface.gdshaderinc), as before.
		float bare = (1.0 - rocky) * (1.0 - snowy) * (1.0 - max(sea, river)) * (1.0 - room_share * room_wet) * (1.0 - mountain_says.y);
		lit_bump = normalize(lit_bump + mix(ground_bump * bare, way_bump, painted_way));
	}
#endif
	float marsh_here = marsh_share;
#ifdef LAND_BAKE
	// The bake's two passes (LandBake): the colour before the cover, the weather and the light; then the bumped normal's
	// x and z and how much of the point is flat water. The live tail (cover, grain, light) runs on them in LAND_SAMPLED.
	// (a road's pools too: flat water the live tail shows the sky in, where the bake's road is: road_pool_sheen())
	float baked_water = max(max(sea, room_share * room_wet), road_pool);
	// Pass 2: what the live cover reads of the point: the reported snow's hold, the road, the open water.
	float hold_here = 1.0;
#ifdef MOUNTAIN_SURFACE
	if (mountain_on) {
		hold_here = cover_hold(normal, mp);
	}
#endif
	vec3 pass_2 = vec3(hold_here, road_here, max(max(sea, river), room_share * room_wet));
	ALBEDO = to_output(bake_pass == 0 ? color : (bake_pass == 1 ? vec3(lit_bump.x * 0.5 + 0.5, lit_bump.z * 0.5 + 0.5, baked_water)
		: pass_2));
#endif
#endif
#ifndef LAND_BAKE
	// What lies on the ground of a room the land holds (GroundHeight.land_holds()), as its floor laid it before the land
	// drew it (2026-10-17 part D): GroundCover's cover_land, one texel a room -- snow, frost, ice and wet from MUME's
	// reports round the body, the region's climate and season, the snow falling -- laid as a floor lays its `cover`
	// (ground_cover.gdshaderinc), in patches that run on from the floors beside. Only the rooms GroundCover covers
	// (built, under the open sky) have any; the land between them and past them keeps only its snow line.
	vec4 lies = land_cover(world_xz + class_wander * 0.25);
	// What the cover leaves for the land's sheen (FEAT.382 B): wet, standing water, frost, snow lying, ice on water.
	float sheen_wet = 0.0;
	float sheen_puddle = 0.0;
	float sheen_lying = 0.0;
	float sheen_ice = 0.0;
	if (dot(lies, vec4(1.0)) > 0.001) {
		// In map units (x east, y south), as a floor's map_origin + its point.
		vec2 map_point = vec2(world_xz.x + world_origin.x * 16.0, world_xz.y - world_origin.y * 16.0);
		float open_water = max(max(sea, river), room_share * room_wet);
		color = mix(color, cover_ice(map_point, lies.z), cover_icing(lies.z) * open_water);
		float snow_on = lies.x * mix(1.0, smoothstep(0.7, 0.95, lies.z), open_water);
#ifdef MOUNTAIN_SURFACE
		// The mountain surface's rule for the reported snow too: it holds on flats and gentle slopes, the steep rock and
		// the ridges go bare, the rock's own height choosing which parts first (no white sheet down a face).
		if (mountain_on) {
			snow_on *= cover_hold(normal, mp);
		}
#endif
#ifdef LAND_SAMPLED
		snow_on *= baked_hold;
#endif
		float puddle;
		float lying;
		color = lay_cover(color, map_point, snow_on, lies.y, lies.w * (1.0 - open_water), open_water, road_here, puddle, lying);
		sheen_wet = lies.w * (1.0 - open_water);
		sheen_puddle = puddle;
		sheen_lying = lying;
		sheen_ice = cover_icing(lies.z) * open_water;
	}
	if (area_amount > 0.001) {
		// How much of the neighbourhood is rooms, blurred over about two cells by room_mask's mipmaps.
		float area_lod = 1.5 + log2(max(per_cell, 1.0));
		float area = textureLod(room_mask, uv, area_lod).r;
		float inside = smoothstep(0.06, 0.2, area);
		color = mix(color, color * 0.75 + area_tint * 0.25, inside * 0.55 * area_amount);
		// The line where the blurred mark crosses its threshold, about a pixel and a half wide whatever the zoom.
		float edge = abs(area - 0.12) / max(fwidth(area), 0.0001);
		float border = 1.0 - smoothstep(0.75, 1.75, edge);
		color = mix(color, area_line, border * 0.7 * area_amount);
	}
	if (zones_on && area_amount > 0.001) {
		// The point in cells, wandering a little (edge_noise()) so a border bends with the land rather than running
		// round the cells.
		vec2 zone_point = vec2(world_xz.x / 16.0 + world_origin.x, -world_xz.y / 16.0 + world_origin.y);
		zone_point += (vec2(edge_noise(zone_point * 0.6), edge_noise(zone_point * 0.6 + vec2(31.0, 7.0))) - 0.5) * 0.9; // ZoneMap.wander()
		vec4 vote = zone_vote(zone_point);
		int zone_here = int(vote.y + 0.5);
		int zone_other = int(vote.z + 0.5);
		// About a pixel and a half wide whatever the zoom, as the tint's own line.
		float gap = vote.x / max(fwidth(vote.x), 0.0001);
		float zone_line = 1.0 - smoothstep(0.5, 1.5, gap);
		bool hovered = zone_hover > 0 && (zone_here == zone_hover || zone_other == zone_hover);
		// The hovered Zone lifts a touch towards the parchment.
		color = mix(color, color * 0.85 + area_line * 0.15, smoothstep(0.35, 0.65, vote.w) * 0.6 * area_amount);
		// Between two Zones a faint line, stronger along the hovered one, which is lined at the tint's edge too.
		float strength = zone_here > 0 && zone_other > 0 ? (hovered ? 0.75 : 0.35) : (hovered ? 0.5 : 0.0);
		color = mix(color, area_line, zone_line * strength * area_amount);
	}
	// The developer's room grid (Developer > Room grid), live over the baked land too: the cells' edges about a pixel and a
	// half wide, fading only where the cells shrink under ~6 px (the user: the old line, a third of that and baked out, barely showed).
	if (room_grid) {
		vec2 grid_cell = vec2(world_xz.x / 16.0 + world_origin.x, -world_xz.y / 16.0 + world_origin.y);
		vec2 grid_point = (grid_cell - floor(grid_cell + 0.5)) * 16.0;
		float grid_edge = min(8.0 - abs(grid_point.x), 8.0 - abs(grid_point.y));
		float grid_pixel = max(fwidth(grid_edge), 0.02);
		float grid_line = (1.0 - smoothstep(grid_pixel * 0.75, grid_pixel * 1.75, grid_edge)) * (1.0 - smoothstep(1.2, 2.8, grid_pixel));
		float grid_strength = 0.55;
		if (room_grid_soft) {
			// The cell this pixel lies in: is a room drawn there? Its middle texel of room_mask says (any level, tile or view).
			ivec2 grid_home = ivec2(floor(vec2(grid_cell.x - world_box.x + 0.5, world_box.y + 0.5 - grid_cell.y)));
			ivec2 grid_size = textureSize(room_mask, 0);
			int grid_per = max(grid_size.x / max(int(world_box.z), 1), 1);
			ivec2 grid_texel = grid_home * grid_per + ivec2(grid_per / 2);
			bool grid_room = grid_texel.x >= 0 && grid_texel.y >= 0 && grid_texel.x < grid_size.x && grid_texel.y < grid_size.y
				&& texelFetch(room_mask, grid_texel, 0).r > 0.5;
			grid_strength = grid_room ? 0.26 : 0.0;
		}
		color = mix(color, vec3(0.86, 0.87, 0.78), grid_line * grid_strength);
	}
	// Grain, near.
	color *= mix(0.94, 1.04, texture(noise_map, world_xz / 3.1).a);
#if defined(GROUND_SURFACE) && defined(LAND_SAMPLED)
	// The ground's own detail the bake's texels lost, live near the camera (Graphics > Fine ground, gs_near_detail()); not on
	// water, nor on the mountains' land (its own surface). The branch takes in every pixel of a quad that has one (fwidth), so
	// the reads inside keep their derivatives.
	float near_away = length(CAMERA_POSITION_WORLD - world_at);
	float near_share = gs_detail_share(near_away) * (1.0 - max(max(sea, river), room_share * room_wet));
	if (near_share > 0.001 || fwidth(near_share) > 0.0) {
		vec3 near_slope;
		color *= land_near_detail(world_xz, class_wander, road_here, near_away, normalize(CAMERA_POSITION_WORLD - world_at), near_share, near_slope);
		lit_bump = normalize(lit_bump + near_slope);
	}
#endif
	// Lit from the north-west, as on a relief map (slope_light.gdshaderinc, which a room's shaped ground reads
	// too); the water lies flat. Level ground keeps its colour, and the light the rooms are lit by does the rest
	// (lit_as_rooms()), on the slope's own normal as the renderer lights a room's slope: with the sun on level
	// ground whatever the slope, a room's slope turned to or from the sun and the land beside it did not, a step
	// of up to a tenth along the wandering line (the review of 2026-09-30, T6). The slopes keep the relief map's
	// shading, which is what the mountains are read by.
	// A room of water lies flat as the sea does.
	float flat_water = max(max(sea, room_share * room_wet), road_pool);
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - world_at);
	// the sky in a road's pools, by the angle they are seen at (road_wear.gdshaderinc); a faint one on soaked ground and ice
	color = road_pool_sheen(color, road_pool, to_eye);
	color = road_pool_sheen(color, max(sheen_wet, sheen_ice) * LAND_WET_SKY, to_eye);
	// How rough the ground is, as a room's floor of that ground is (terrain_body.gdshaderinc: the same values), for its sheen.
	float land_rough = mix(LAND_ROUGH_DRY, LAND_ROUGH_MARSH, marsh_here);
	float land_spec = mix(LAND_SPEC_DRY, 0.3, marsh_here);
	// Snow above the snow line (the mountains' or the plain shader's, baked or live): bright ground up there.
	float high_snow = smoothstep(snow_line - 30.0, snow_line, ground) * smoothstep(0.55, 0.72, dot(color, COVER_LUMA));
	land_rough = mix(land_rough, LAND_ROUGH_SNOW, high_snow);
	land_spec = mix(land_spec, 0.35, high_snow);
	land_rough = mix(mix(land_rough, 0.45, sheen_wet), 0.05, sheen_puddle);
	land_spec = mix(land_spec, 0.6, sheen_puddle);
	land_rough = mix(land_rough, 0.7, lies.y * 0.5);
	land_rough = mix(land_rough, 0.85, sheen_lying);
	land_spec = mix(land_spec, 0.3, sheen_lying);
	land_rough = mix(land_rough, 0.15, sheen_ice);
	land_spec = mix(land_spec, 0.5, sheen_ice);
	land_rough = mix(land_rough, 0.08, road_pool);
	land_spec = mix(land_spec, 0.55, road_pool);
	vec3 shaded_normal = normalize(mix(lit_bump, vec3(0.0, 1.0, 0.0), flat_water));
	// The sun as far as a room's ground slopes, no further on a mountain's face (slope_sun_normal()).
	vec3 lit_normal = slope_sun_normal(shaded_normal);
	float level_light = SLOPE_LIGHT_FILL + SLOPE_LIGHT_GAIN * normalize(SLOPE_LIGHT_FROM).y;
	// The sun's highlight on smooth ground, faded out as the pixel grows (no glitter from the orbit camera, none at the map's zoom).
	float sheen_near = 1.0 - smoothstep(0.25, 1.2, max(length(dFdx(world_xz)), length(dFdy(world_xz))));
#ifdef LAND_LIT
	// Natural: the colour as authored, the relief map's light only as the map is read; the renderer does the rest.
	color *= mix(1.0, slope_light(shaded_normal) / level_light, relief_share * (1.0 - flat_water));
	float away = smoothstep(reach * 0.35, reach, distance(world_xz, focus));
	color = mix(color, vec3(0.025, 0.026, 0.028), darkness * mix(0.5, 1.0, away));
	color = mix(color, srgb_in(cut_color), cut_rim * 0.7);
	ALBEDO = to_output(color);
	NORMAL = normalize((VIEW_MATRIX * vec4(shaded_normal, 0.0)).xyz);
	ROUGHNESS = land_rough;
	SPECULAR = land_spec * sheen_near + LAND_SPEC_DRY * (1.0 - sheen_near);
#else
	vec3 sheen = land_sheen(lit_normal, to_eye, land_rough, land_spec) * sheen_near;
	color *= slope_light(shaded_normal);
	color = mix(color * mix(level_light, 1.0, flat_water) * sky_tint, lit_as_rooms_sheen(color, lit_normal, sheen), lit_share);
	float away = smoothstep(reach * 0.35, reach, distance(world_xz, focus));
	// Into the rock's backdrop as the distant map does (horizon.gdshader, TODO 5.2).
	color = mix(color, vec3(0.025, 0.026, 0.028), darkness * mix(0.5, 1.0, away));
	// The edge of the cut along the line of sight: cut earth, not a line drawn through the land's own colours.
	color = mix(color, srgb_in(cut_color), cut_rim * 0.7);
	ALBEDO = to_output(color);
#endif
#endif
}
