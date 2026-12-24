// terrain_land.gdshader defines LAND_FLOOR: a floor of land (terrain_type 0 to 3,
// RoomFloor.lay()), which compiles none of a river's or a room of shallows' own water -- what the grounds
// round it blend in (a marsh across a side) it keeps. On the laptop's Intel GPU the whole shader is 40,348
// instructions with 223 register spills, the land's 22,207 with 3 (INTEL_DEBUG=fs, 2026-10-09, TODO P.16).

// Every colour here is authored in sRGB, and turned linear once where it is written, where the renderer wants
// it (colour_space.gdshaderinc, to_output()).
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/shared/world/shaders/hash_noise.gdshaderinc"
#include "res://src/shared/world/shaders/slope_light.gdshaderinc"
#include "res://src/shared/world/shaders/ground_cover.gdshaderinc"
// Moving water (and the global sea_noise, which the streets' stones read too): included here, before the floors' patterns.
#include "res://src/shared/world/shaders/water.gdshaderinc"
#include "res://src/runtime/world/shaders/sea_noise.gdshaderinc"
// A street's stones (FEAT.248 roads step 2): the land's own height field (road_stones.gdshaderinc), by the world's noise texture.
vec4 stones_noise(vec2 uv) {
	return textureLod(sea_noise, fract(uv), 0.0);
}
#include "res://src/shared/world/shaders/road_stones.gdshaderinc"
// Graphics > Fine ground (GraphicsSettings.hand_ground_fine()): the streets' parallax near the camera; off (the laptop's preset) they
// keep their height's normal and joint shading.
global uniform bool ground_fine;

// Whether the room's own ground is a river's water (4 open water, 6 rapids) or shallows (5): never on a LAND_FLOOR.
#ifdef LAND_FLOOR
#define OWN_RIVER false
#define OWN_SHALLOWS false
#define OWN_BED false
#else
#define OWN_RIVER (terrain_type == 4 || terrain_type == 6)
#define OWN_SHALLOWS (terrain_type == 5)
#define OWN_BED ((terrain_type == 4 || terrain_type == 5 || terrain_type == 6) && (floor_kind == 8 || floor_kind == 10))
#endif

uniform vec4 ground_color : source_color = vec4(0.32, 0.40, 0.23, 1.0);
uniform vec2 map_origin = vec2(0.0);
uniform int terrain_type = 0; // 0 grass, 1 forest, 2 rocky, 3 stone, 4 water, 5 shallow, 6 rapids, 7 underwater
uniform int floor_kind = 0;
// A people's paved floor (FEAT.313, one rule): a paved room of a culture the table has (CultureFloors.LOOKS, RoomMaterials.dress_culture_floor())
// lays that people's look in place of paving()'s flags: 1 the Elves' paving picture, 2 the dwarves' tiles (drawn here). One shared, small,
// mipmapped picture (assets/elven_floors), read as it is (sRGB, as the colours here are worked) and sampled only where the look is 1: a
// branch on a uniform, so every other room's floor costs nothing more. The picture is far paler than the flags (a mean of 0.71 against
// about 0.42), so it is pitched down to them; one tile is culture_floor_tile across, about six slabs.
uniform int culture_floor = 0;
uniform sampler2D culture_floor_picture : filter_linear_mipmap, repeat_enable, hint_default_white;
// The sides -- west, north, east, south -- a grand floor's room has a wall along (RoomMaterials.dress_culture_floor(), 1 closed, 0 an exit or
// none): the grand floor lays a border course of one slab along each (dwarven_grand()). All zero: no border, the field only.
uniform vec4 floor_walls = vec4(0.0);
#ifdef LAND_FLOOR
uniform bool has_frontage = false;
uniform vec4 wall_runs[4];
uniform vec4 wall_feet = vec4(0.0);
uniform vec4 entry_centres = vec4(0.0);
uniform vec4 entry_half_widths = vec4(0.0);
uniform vec4 street_widths = vec4(0.0);
#endif
uniform vec4 wall_grime_sides = vec4(0.0);
uniform bool weathered = false;
const int CULTURE_FLOOR_PICTURE = 1;
const int CULTURE_FLOOR_DWARVEN = 2;   // the common floor: straight courses of mixed rectangles (dwarven_tiles())
const int CULTURE_FLOOR_DWARVEN_GRAND = 3;   // the great halls: stack-bond slabs, inlay lines (dwarven_grand())
// How many metres one picture tile spans and how far its colours are pitched (CultureFloors' row `tile` and `level`; the elven
// paving's are the defaults; FEAT.420: the dwarven hall-kind pictures have their own slab size and brightness).
uniform float culture_floor_tile = 3.5;
uniform float culture_floor_level = 0.6;
uniform vec4 road_widths = vec4(0.0); // west, north, east, south; zero means absent
uniform vec4 edge_widths = vec4(0.0);
uniform vec4 road_styles = vec4(0.0); // trail, dirt, gravel, paved
// The style the room across each side draws its end of the same road in (MapPresentation.roads()' partner_style,
// RoomFloor.lay()); under 0 for the room's own. The road goes over to it towards the side, half and half of
// the two at the side itself (ROAD_STYLE_BLEND), as the room across does from its end: each room drew its own style
// up to the side, and the ruts, the stones and the colour changed on the line between the rooms, a dirt road into
// the hills turning to gravel there (the review of 2026-09-30, T8: 242 of the map's 3,879 pairs).
uniform vec4 road_partner_styles = vec4(-1.0);
// A room a hand drew over several cells (MapLayout.size_of()): how many it covers, east and north. Its ground
// is a room's stretched over them, and its grain and its roads are drawn at their own size all the same.
uniform vec2 room_scale = vec2(1.0);
// Where along its side each road leaves the room, west, north, east, south: from the side's middle, in room
// units, x for a north or south side and z for a west or east one -- at the crossing of the way into the room beside
// it (MapLayout.way_crossing()), which is off the middle between most rooms of one cell in open country too.
uniform vec4 road_offsets = vec4(0.0);
uniform vec4 water_edges = vec4(0.0);
// Which way the water runs and how fast, in world units a second, x east and y south (WaterFlow):
// the room's own, and at its four corners, the NW and NE corners in one, SW and SE in the other.
// The shader runs from corner to corner across the room, so ripples carry on across every side.
uniform vec2 flow_direction = vec2(0.0, 1.0);
uniform vec4 flow_north = vec4(0.0);
uniform vec4 flow_south = vec4(0.0);
// What lies across each side, west, north, east, south: 0 land, 1 shallows, 2 open water, 3 the
// bottom of the water (MapPresentation.water_kinds()).
uniform vec4 edge_kinds = vec4(0.0);
// How much of a room of shallow water is marsh -- pools among tussocks of sedge -- rather than a
// stream running through it in a channel, 0 to 1 (GroundEdges.marshiness()).
uniform float marsh = 0.0;
// How much light the open sky throws down through the water onto its bottom: 1 under the sky, a
// little under rock.
uniform float caustics = 1.0;
// The sky's colour, which the water shows at a glancing angle, set by MapLighting: the scene reflects no sky
// of its own. MapLighting turns it linear, and it is mixed in here among colours authored in sRGB, darker
// than the sky; that is the water's look, on every renderer alike.
global uniform vec3 water_sky;
// The light's share on the water (CaveLight.light_share(), MapLighting.apply_water_sky()): foam is lit, not self-bright (FIX.796 step 1).
global uniform float water_light;
// One sea (TODO FIX.112, the user's "the whole west edge should already be open sea"): a room of the sea's open water
// (MapTerrain.sea_look(): the world's sea in its cell, or a side of it read as a sea edge) is drawn as the world's sea
// is (world_terrain.gdshader: water_color, its slow mottle and grain, lit flat), not as a river's dark streaked water,
// so that it runs on into the world's sea beyond its open sides as one water. `open_sea` 1 for such a room; the eight
// cells round it in `sea_ring_a` (north-west, north, north-east, west) and `sea_ring_b` (east, south-west, south,
// south-east): -1 no room of water (land, or nobody: the world's sea or land), 0 a river's or a lake's water, 1 the
// sea's, 2 shallows, which draw their own water. Where the sea meets another water, its share eases between the cells'
// middles (sea_share()), the same function of the point in every room round, so it meets itself at every side and
// corner, along a line that wanders, never on a ruled one. `sea_color` is WorldTerrain's water_color and the global
// `sea_noise` its noise texture (WorldTerrain hands it once), read wrapped by sea_noise_at() (water.gdshaderinc).
uniform float open_sea = 0.0;
uniform vec4 sea_ring_a = vec4(-1.0);
uniform vec4 sea_ring_b = vec4(-1.0);
uniform vec3 sea_color : source_color = vec3(0.239, 0.353, 0.420);
// The grounds of the room and the eight round it, for blending a ground into the next where they
// meet (GroundEdges.cell_grounds()): row by row from the north-west, the room itself fifth, each its
// colour and in `a` its terrain_type + 1, 0 for a cell whose ground is not blended -- no room there,
// paving, water, a roof or rock. Off where nothing round the room is another ground. Colours as MapTerrain
// gives them, in sRGB as ground_color is, and turned linear only at the end (to_output()): turned linear by
// hand before they came here, they came out darker than every room beside them.
uniform bool cell_blend = false;
// A room not of whole cells (GroundEdges.world_grid()) blends on the world's own cells, not on its stretched
// rectangle: its nine grounds are its cell's and the eight round it, and grid_shift is its middle from its cell's
// middle in room units (x east, y south), so that two rooms sharing a cell draw the same wandering lines.
uniform bool world_grid = false;
uniform vec2 grid_shift = vec2(0.0);
uniform vec4 cell_grounds[9] : source_color;
// A room not of one whole cell, or with one round it (GroundEdges.ground_rects()), blends by the rooms' rectangles
// instead: rect_count of them, itself first, each (west, north, east, south) in units from its middle, x east and y
// south, with its ground as cell_grounds has one. Two rooms of different grounds sharing a cell met at a straight
// edge on the cells' grid, which has one ground a cell.
uniform int rect_count = 0;
uniform vec4 ground_rects[16];
uniform vec4 rect_grounds[16] : source_color;
// Whether any of those is water, for the shores and for a marsh's pools running into it (water_field()).
uniform bool water_near = false;
// How steeply the ground rises from a river's room across each side, west, north, east, south, where land
// or shallows lie across it (MapTerrain.bank_slopes()): the bank drawn in the river's room is lit as that
// slope going on down to the waterline, since its floor lies level at the water's height -- and it is as bare
// and as steep as that slope (`slope` below), the way the ground across draws itself at the side.
uniform vec4 bank_slopes = vec4(0.0);
// How that ground is shaded at the side (MapTerrain.bank_profile()): what its `relief` reads there -- its lift and
// how high it stands (MapTerrain.relief_mesh()) -- which the bank in the river's room takes on across the side
// as it takes the slope. The bank took its own, and where the land came up to a river standing higher than its
// own floor, the land was a shade lighter than its bank, a straight step along the side.
uniform vec4 bank_shades = vec4(0.0);
// Both at the ends of each side, the north or west end first: from the middle of the side to its ends they run as
// the lift of the ground across does (bank_along()), so that the banks two rooms of a river draw of two rooms of land
// meet at one slope and one shade where those meet.
uniform vec4 bank_slope_ends[2];
uniform vec4 bank_shade_ends[2];
// The corners of a river's room -- north-west, north-east, south-east, south-west -- past which, on the diagonal only,
// stands a room of ground that does not blend (a quay, a street, a room under a roof), with water across both sides
// there (RoomFloor.quay_corners()): the river keeps its edge round that corner as the rooms beside it keep theirs
// along the side they share with it. A river's room beside a dock kept its shallows along the dock to the corner and
// the room below it none, a straight seam across the water.
uniform vec4 quay_corners = vec4(0.0);
// A room of open water on a river's course (MapTerrain.course_sides()), what lies across each side it crosses -- west,
// north, east, south --: 1 the course's next room, 2 other water (shallows, a lake, a wide river); 0 a side it does not
// cross, all four 0 off a course. On its course the river is a channel of its own width (course_reach()), and the land
// across its other sides fills the rest of the cell as its bank: it filled the cell to two units from the land, a chain
// of square pools.
uniform vec4 course = vec4(0.0);
// A room of water with no water or shallows across any side (MapTerrain.pool_shape()): x 1 a rounded pool, 2 a creek's
// short run through the room, the way it runs in y and z (x east, y south); 0 for any other room. Its water was drawn to
// within two units of its sides all round, a square pool.
uniform vec4 pool = vec4(0.0);
// Which of the nine cells round a room of water are natural land (MapTerrain.land_cells()), bit k of the nine as
// cell_grounds orders them: the shore turns round them smoothly (water_shore()) whether or not their ground blends.
uniform int land_cells = 0;
// A room of shallows lit at its sides as the land across them slopes down to it (bank_slopes, RoomFloor.lay()):
// its floor is level and the land round a ford comes down to it, and the slope stopped at the side in a straight line.
uniform bool bank_lit = false;
// The sides -- west, north, east, south -- across which the land between the rooms lies, where the
// ground gives way to it along a wandering line (edge_wander.gdshaderinc, GroundEdges.land_sides()).
uniform vec4 land_sides = vec4(0.0);
// Where along each side the land lies across it (MapRoomView.land_spans_of()): two stretches a side, (from, to, from,
// to) in the room's own units along it, x on a north or south side and z on a west or east one; an empty one is
// (1, -1). A side a room half a cell deep meets on half of it gives way to the land on the other half only.
// Without land_spanned, the whole of every side land_sides names.
uniform bool land_spanned = false;
uniform vec4 land_spans[4];
// A footprint's ground (LocalSpaceRoot.ground_piece()): the radius, in room units, it rounds off a corner between two
// sides the land lies across by, as the land's mask draws the corner of a footprint's hole; 0 for a room's floor,
// whose corners stay as they were.
uniform float land_round = 0.0;
// What lies on the ground, each 0 to 1: snow, frost, ice on water, and the wet of rain.
// GroundCover sets it from what MUME says; all zero is the ground as it always was.
uniform vec4 cover = vec4(0.0);
// A raised room's ground, or the ground beside one (MapElevation), carries what shades it in UV2.x:
// its hills and a share of how high it stands, the same on both sides of a side the ground runs on
// across; its height over its own floor would change at every such side.
uniform bool relief_in_uv2 = false;
varying vec2 local_point;
// Shaped ground (MapTerrain.relief_mesh): how high this point stands above the room's floor, and
// how steep the ground is here, 0 level to 1 sheer. Both are zero on a level floor.
varying float relief;
varying float slope;
// What the uniforms alone decide, worked out per vertex rather than per pixel (2026-10-09, TODO P.16): which of the
// grounds round the room are the room's own (bit k of cell_grounds as cell_grounds[4], bit 9 + k of rect_grounds as
// rect_grounds[0]: the same kind and marsh share, and the colour within 0.002 in sRGB), for cells_reach(),
// rects_reach() and land_blend(); and ground_color and the room's own ground's colour in sRGB. Each turned its colours
// back to sRGB (srgb_in(), three pow()s each) at every pixel, up to 22 of them.
varying flat int same_grounds;
varying flat vec3 colour_srgb;
varying flat vec3 own_srgb;
#ifndef LAND_FLOOR
// Where the point lies in the world (x, z), which the world's sea reads its mottle by (sea_share(), open_sea).
varying vec2 sea_xz;
#endif

// The road's own noise, on a hash of whole numbers. The sine hash below is fed map positions in
// the thousands, where it loses its fractions and repeats in blocks, and a single octave of it
// at one scale was all a road had: magnified in first person it read as a coarse, blurred
// checkerboard, a texture far too small for the ground it covered.
// One component of a vector by a variable index, as explicit selects: v[i] with a variable i compiles to SPIR-V's
// OpVectorExtractDynamic, which some drivers' shader translation does not support yet ("OpVectorExtractDynamic is not
// supported yet" at the start, and a shader kind the shader warm-up could not make).
float body_pick4(vec4 v, int i) {
	return i == 0 ? v.x : (i == 1 ? v.y : (i == 2 ? v.z : v.w));
}
vec4 body_set4(vec4 v, int i, float x) {
	return vec4(i == 0 ? x : v.x, i == 1 ? x : v.y, i == 2 ? x : v.z, i == 3 ? x : v.w);
}
float body_pick3(vec3 v, int i) {
	return i == 0 ? v.x : (i == 1 ? v.y : v.z);
}

// The ground's grain (land()) hashes the corners of its lattice. The sine hash turns on the last bits of a
// sine of some hundred thousand radians, which differing compilations of this shader round differently.
// Under Forward+ the same corner hashed to other values in rooms side by side (measured off screen; most
// likely the rooms are drawn by different pipeline variants of it), so each room drew its own broad noise:
// room-sized squares on the plains by day, one room 5 % over its neighbour, the next 5 % under. The corners
// are hashed as whole numbers, which every compilation does alike, in every renderer: Compatibility kept the
// sine hash until the rivers package (2026-09-30), and with it a grain of its own that a GPU or a driver may
// round the same way into squares. Each corner is cell_hash() of the corner moved by (7919, 4099).
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	vec4 h = lattice_hash(ivec2(i) + ivec2(7919, 4099));
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}
float road_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = lattice_hash(ivec2(i));
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}
// Several octaves, each turned against the last so no lattice lines up, and each giving way to
// its mean once it is finer than a pixel: full grain underfoot, no shimmer from the map camera.
float road_fbm(vec2 p, float pixel) {
	float sum = 0.0;
	float weight = 0.5;
	float scale = 1.0;
	float total = 0.0;
	vec2 q = p;
	for (int octave = 0; octave < 5; octave++) {
		float keep = 1.0 - smoothstep(0.25, 0.7, scale * pixel);
		// An octave given way to its mean in full is not read: mix(0.5, n, 0.0) is 0.5 to the bit.
		sum += weight * (keep > 0.0 ? mix(0.5, road_noise(q + float(octave) * 17.3), keep) : 0.5);
		total += weight;
		weight *= 0.5;
		scale *= 2.03;
		q = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * q;
	}
	return sum / total;
}
#include "res://src/runtime/world/shaders/loose_stones.gdshaderinc"
// A road through open country, `style` 0 a footpath, 1 an earth road, 2 a stony one in the hills:
// a worn earth track, two wheel ruts where carts go, grass creeping in at the verges and along the
// crown between the ruts, loose stones, and patches of dust and damp. All of it follows the map
// position, so a stretch of road always looks the same and joins the next room's without a seam.
// `across` is the distance from the middle of the road, `edge` how far inside its edge this point
// is (negative inside), `ruts` how strongly the ruts show here. `water` comes back as how much
// standing water lies in the ruts.
vec3 track(vec2 p, float style, float width, float across, float edge, float ruts, vec3 turf, float pixel,
		out float water) {
	float stretch = road_noise(p * 0.06 + 3.7);
	float wear = road_fbm(p * 1.1, pixel);
	vec3 earth = style > 1.5
		? mix(vec3(0.30, 0.29, 0.26), vec3(0.43, 0.41, 0.36), wear)
		: mix(vec3(0.26, 0.23, 0.18), vec3(0.37, 0.33, 0.26), wear);
	earth *= 0.92 + stretch * 0.14;
	// Drier, dustier patches and darker, damper ones, a few units across.
	earth = mix(earth, earth * vec3(1.09, 1.07, 1.0), smoothstep(0.58, 0.8, road_noise(p * 0.33 + 5.1)) * 0.5);
	earth = mix(earth, earth * 0.8, smoothstep(0.62, 0.86, road_noise(p * 0.47 + 11.7)) * 0.45);
	earth *= 0.88 + road_fbm(p * 9.0 + 1.3, pixel) * 0.24;
	// Grit: crisp, irregular flecks of lighter and darker earth a few hundredths of a unit across,
	// which is what gives the ground a grain at the scale of the eye in first person. From two
	// turned lattices and sharpened, so that no square cell of either shows.
	vec2 turned = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p;
	float fleck = smoothstep(0.3, 0.7, road_noise(turned * 23.0)) - smoothstep(0.35, 0.75, road_noise(p.yx * 37.0 + 5.0));
	earth *= 1.0 + fleck * 0.1 * (1.0 - smoothstep(0.01, 0.03, pixel));
	water = 0.0;
	// A footpath is worn down the middle; a road has the two ruts of the carts that use it, each wandering a little
	// either way on its own, plain on some stretches and faint on others: ruts running true for a whole room read as
	// ruled lines from above.
	float wobble_left = (road_noise(p * 0.21 + 2.9) - 0.5) * 0.36;
	float wobble_right = (road_noise(p * 0.23 + vec2(13.7, 5.3)) - 0.5) * 0.36;
	float lane = abs(across + (wobble_left + wobble_right) * 0.5);
	ruts *= mix(0.4, 1.0, smoothstep(0.3, 0.7, road_noise(p * 0.15 + vec2(27.1, 3.9))));
	float rut = 0.0;
	float crown = 0.0;
	if (style < 0.5) {
		earth *= 1.0 - (1.0 - smoothstep(0.1, width * 0.35, lane)) * 0.1;
	} else {
		float gauge = min(0.72, width * 0.21);
		float rut_width = 0.2 + stretch * 0.08;
		float off_line = min(abs(across + wobble_left + gauge), abs(across + wobble_right - gauge));
		rut = (1.0 - smoothstep(rut_width * 0.35, rut_width, off_line)) * ruts * (style > 1.5 ? 0.55 : 1.0);
		float lip = smoothstep(rut_width * 0.9, rut_width * 1.4, off_line) * (1.0 - smoothstep(rut_width * 1.4, rut_width * 2.2, off_line));
		earth = mix(earth, earth * vec3(0.76, 0.74, 0.72), rut * 0.8);
		earth *= 1.0 + lip * ruts * 0.07;
		// Grass along the crown between the ruts, thicker on some stretches than others.
		float grown = smoothstep(0.25, 0.75, road_noise(p * 0.045 + 21.0)) * (style > 1.5 ? 0.5 : 1.0);
		crown = (1.0 - smoothstep(gauge * 0.35, gauge * 0.7, lane)) * ruts
			* smoothstep(0.3, 0.55, road_fbm(p * 1.7 + 9.0, pixel) + (grown - 0.5) * 0.6) * grown;
		water = rut * smoothstep(0.45, 0.7, road_noise(p * 0.4 + 40.0));
	}
	// Grass creeping in from the verges, in tufts rather than a clean line.
	float verge = smoothstep(-0.95, 0.0, edge) * smoothstep(0.32, 0.66, road_fbm(p * 2.3 + 1.7, pixel));
	vec3 grass = turf * (0.84 + road_fbm(p * 6.5 + 2.0, pixel) * 0.32);
	vec3 surface = mix(earth, grass, clamp(max(crown, verge), 0.0, 1.0));
	// Loose stones, more on a stony road and fewer where the wheels run; small ones and larger.
	float chance = style > 1.5 ? 0.42 : style > 0.5 ? 0.14 : 0.1;
	for (int layer = 0; layer < 2; layer++) {
		float cell = layer == 0 ? 0.45 : 0.19;
		vec3 stone = road_stones(p + float(layer) * 31.7, cell, chance * (layer == 0 ? 1.0 : 1.6), pixel);
		vec3 pebble = mix(vec3(0.25, 0.24, 0.21), vec3(0.4, 0.38, 0.34), stone.z) * (0.82 + stone.y * 0.34);
		surface = mix(surface, mix(earth, pebble, 0.8), stone.x * (1.0 - rut * 0.8));
	}
	return surface;
}
// A town's street (FEAT.248 roads step 2): its stones are the land's (road_stones.gdshaderinc), the same height field, so a street of
// flags or setts has the depth a paved way on the land has: each stone its own height and tilt, worn tops, chips and cracks, dirt and
// moss in deep joints, their shading in the colour and their slope for the normal. They were a flat pattern laid at a third of its
// contrast, which the user called "carpet, like a drawing on the floor". `sp` is the point the stones are drawn at (the parallax's,
// street_point(), else `p`), `relief` (out) the slope (x east, y south) and the height (z).
// The wear a street is laid with: x moss and grass in the joints, y a share cracked, z a share gone.
const vec3 STREET_WEAR = STREET_STONE_WEAR;
const vec3 TILE_WEAR = vec3(0.04, 0.02, 0.0);
const vec3 BROKEN_WEAR = vec3(0.55, 0.34, 0.12);
// The stones' own colour (sRGB): the flags' and the setts' mean as the patterns drew them.
const vec3 FLAG_COLOUR = vec3(0.42, 0.405, 0.355);
const vec3 SETT_COLOUR = vec3(0.37, 0.355, 0.315);
vec3 street_stones(vec2 p, vec2 sp, int kind, vec3 wear, vec3 colour, float pixel, out vec3 stones_out) {
	vec2 stones_slope;
	vec4 look = road_stones_look(sp, kind, wear, pixel, stones_slope);
	stones_out = vec3(stones_slope, look.a);
	float macro = noise(p * 0.13 + vec2(4.7, 11.3));
	float damp_patch = smoothstep(0.45, 0.82, noise(p * 0.31 + vec2(23.1, 7.9)));
	vec3 mineral = mix(vec3(0.95, 0.96, 1.02), vec3(1.05, 1.01, 0.94), macro);
	vec3 stone = colour * mineral * pow(max(look.rgb, vec3(0.0)), vec3(1.0 / 2.2)) * (0.94 + road_fbm(p * 3.0, pixel) * 0.12);
	float joint_moss = smoothstep(0.58, 0.84, noise(p * 0.24 + vec2(17.3, 9.1))) * (1.0 - smoothstep(0.28, 0.58, look.a));
	stone = mix(stone, stone * vec3(0.76, 0.88, 0.68), joint_moss * 0.42);
	stone *= mix(1.0, 0.88, damp_patch * 0.45);
	return stone;
}
// Setts in a town street (a floor of cobbles, a paved road over a paved room), fieldstones on a paved road through the country
// (a road of the paved style over any other ground): round, irregular, earth and moss between.
int road_cobbles_lay() {
	return terrain_type == 3 ? ROAD_STONES_COBBLES : ROAD_STONES_FIELD;
}
vec3 cobbles(vec2 p, vec2 sp, int lay, vec3 colour, float pixel, out vec3 stones_out) {
	return street_stones(p, sp, lay, STREET_WEAR, colour, pixel, stones_out);
}
// Flags on the floor of a town and indoors.
vec3 paving(vec2 p, vec2 sp, vec3 colour, float pixel, out vec3 stones_out) {
	return street_stones(p, sp, ROAD_STONES_STREET_FLAGS, STREET_WEAR, colour, pixel, stones_out);
}
// The dwarves' common floor (FEAT.313; ordinary towns, mines, outposts): cut slabs laid in courses of different heights (bands of DWARVEN_BAND units holding two, three or a tall and
// a short course), each course its own slab length and offset (running bond), so large slabs lie beside small ones. Warm grey, each slab its
// own tone with a faint mineral mottle; thin joints a little darker than the stone; the edges bevelled and chipped, the corners worn, the
// top dished towards the joints (the height and slope in `stones_out`, as street_stones()'s: slope x, y, height z). The detail fades with
// the distance (`pixel`), so far off it is a plain mottle and cannot alias.
const float DWARVEN_BAND = 4.8;
float dw_hash(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}
vec3 dwarven_tiles(vec2 p, float pixel, out vec3 stones_out) {
	float band = floor(p.y / DWARVEN_BAND);
	float fy = p.y - band * DWARVEN_BAND;
	float hb = dw_hash(vec2(band, 3.0));
	float y0, rh, rindex;
	if (hb < 0.34) {
		rindex = step(2.4, fy);
		y0 = rindex * 2.4;
		rh = 2.4;
	} else if (hb < 0.67) {
		rindex = floor(fy / 1.6);
		y0 = rindex * 1.6;
		rh = 1.6;
	} else if (fy < 3.2) {
		rindex = 0.0;
		y0 = 0.0;
		rh = 3.2;
	} else {
		rindex = 1.0;
		y0 = 3.2;
		rh = 1.6;
	}
	float row = band * 3.0 + rindex;
	float width = rh * mix(0.9, 1.9, dw_hash(vec2(row, 5.0)));
	float x = p.x + dw_hash(vec2(row, 7.0)) * width;
	float col = floor(x / width);
	vec2 id = vec2(col, row);
	float dx = min(x - col * width, (col + 1.0) * width - x);
	float dy = min(fy - y0, y0 + rh - fy);
	float far = smoothstep(0.04, 0.16, pixel);
	// joints are straight lines; the chips are in the corners only
	float corner = length(vec2(dx, dy));
	float chipped = step(0.55, dw_hash(id + 11.0)) * (1.0 - smoothstep(0.06, 0.3, corner));
	float edge = min(dx, dy) - chipped * 0.05;
	float joint = 1.0 - smoothstep(0.022, 0.045 + pixel * 0.7, edge);
	float bevel = (1.0 - smoothstep(0.03, 0.11, edge)) * (1.0 - far);
	float tone = 0.86 + dw_hash(id) * 0.31;
	float mottle = noise(p * 1.9 + id * 13.0) * 0.5 + noise(p * 7.0 + id) * 0.25;
	vec3 stone = vec3(0.40, 0.39, 0.37) * tone * mix(0.97, 0.9 + mottle * 0.2, 1.0 - far);
	float worn = smoothstep(0.45, 0.8, noise(p * 0.4) * 0.7 + noise(p * 2.1) * 0.3);
	stone = mix(stone, stone * vec3(1.12, 1.1, 1.06), worn * 0.4 * (1.0 - far));
	// the bevel catches light on its top and is worn paler; a chipped corner shows fresh darker stone
	stone *= 1.0 + bevel * 0.16 - chipped * 0.12 * (1.0 - far);
	float tilt = (dw_hash(id + 2.0) - 0.5) * 0.04;
	stones_out = vec3(tilt, (dw_hash(id + 4.0) - 0.5) * 0.04, 0.64 - bevel * 0.14 - joint * 0.16 - chipped * 0.06);
	return mix(stone, vec3(0.17, 0.165, 0.155), joint * 0.85);
}
// The dwarves' grand floor (FEAT.313; the great halls, the royal and prominent places): large squares of DWARVEN_GRAND_SLAB units in a strict
// stack bond (the joints run unbroken), a deep warm-grey stone polished a little (each slab its own faint sheen), fine joints a shade
// darker than the stone, and thin pale inlay lines along every fourth joint framing blocks of 4x4 slabs. Straight, no curves; the wear is
// faint dust in the joints and light scuffs. Along each walled side (floor_walls, FEAT.317) runs a border course one slab wide: long slabs
// laid lengthwise (two slabs and a half long, a square one in each corner, where the two courses meet square), a shade paler and warmer than
// the field, parted from it by a broader dark joint with a pale line beside it. Where a room has a wall the field's slabs are laid from the
// room's own corner, so that they meet the course whole. Open sides, and a room with no walls, have none.
const float DWARVEN_GRAND_SLAB = 1.6;
const float DWARVEN_GRAND_COURSE = 3.2;
vec3 dwarven_grand(vec2 p, float pixel, out vec3 stones_out) {
	vec2 extent = 8.0 * room_scale;
	vec2 real = local_point * room_scale;
	vec4 from_side = vec4(real.x + extent.x, real.y + extent.y, extent.x - real.x, extent.y - real.y);
	bool walled = floor_walls != vec4(0.0);
	vec2 q = walled ? real + extent : p;
	vec2 cell = floor(q / DWARVEN_GRAND_SLAB);
	vec2 inside = fract(q / DWARVEN_GRAND_SLAB);
	vec2 d = min(inside, 1.0 - inside) * DWARVEN_GRAND_SLAB;
	float far = smoothstep(0.04, 0.16, pixel);
	float edge = min(d.x, d.y);
	float joint = 1.0 - smoothstep(0.012, 0.026 + pixel * 0.7, edge);
	// every fourth joint, in both directions, carries a pale inlay line about 4 cm wide
	vec2 line_at = abs(q / DWARVEN_GRAND_SLAB - 4.0 * floor(q / (DWARVEN_GRAND_SLAB * 4.0) + 0.5)) * DWARVEN_GRAND_SLAB;
	float inlay = 1.0 - smoothstep(0.02, 0.04 + pixel * 0.7, min(line_at.x, line_at.y));
	float tone = 0.92 + dw_hash(cell) * 0.16;
	float sheen = smoothstep(0.0, 1.0, (inside.x + inside.y) * 0.5 + dw_hash(cell + 5.0) * 0.5 - 0.25) * 0.1 * (1.0 - far);
	float scuff = smoothstep(0.55, 0.8, noise(p * 1.1) * 0.6 + noise(p * 5.0 + cell) * 0.4) * 0.07 * (1.0 - far);
	vec3 stone = vec3(0.335, 0.34, 0.355) * tone * (1.0 + sheen - scuff);
	float dust = smoothstep(0.4, 0.8, noise(p * 3.0)) * 0.25 * (1.0 - far);
	vec3 mortar = stone * (0.74 + dust * 0.5);
	vec3 colour = mix(stone, mortar, joint * 0.9);
	colour = mix(colour, vec3(0.5, 0.48, 0.43), inlay * 0.7);
	stones_out = vec3(0.0, 0.0, 0.64 - joint * 0.1 + inlay * 0.02);
	if (walled) {
		// the nearest walled side decides the course; a point in a corner (within a slab of two walls) is one square slab
		float bdepth = 1e3;
		int side = -1;
		for (int i = 0; i < 4; i++) {
			float here = floor_walls[i] > 0.5 ? from_side[i] : 1e3;
			if (here < bdepth) {
				bdepth = here;
				side = i;
			}
		}
		if (side >= 0 && bdepth < DWARVEN_GRAND_SLAB) {
			float wall_len = side % 2 == 0 ? 2.0 * extent.y : 2.0 * extent.x;
			float balong = side % 2 == 0 ? from_side.y : from_side.x;
			// the slab run starts one slab in from each corner
			float brun = max(balong - DWARVEN_GRAND_SLAB, 0.0);
			float bslab = min(floor(brun / DWARVEN_GRAND_COURSE), max(floor((wall_len - 2.0 * DWARVEN_GRAND_SLAB) / DWARVEN_GRAND_COURSE) - 1.0, 0.0));
			bool corner_a = balong < DWARVEN_GRAND_SLAB;
			bool corner_b = balong > wall_len - DWARVEN_GRAND_SLAB;
			float id = (corner_a || corner_b) ? (corner_a ? -1.0 : 99.0) : bslab;
			float bstart = corner_a ? 0.0 : corner_b ? wall_len - DWARVEN_GRAND_SLAB : DWARVEN_GRAND_SLAB + bslab * DWARVEN_GRAND_COURSE;
			float bstop = corner_a ? DWARVEN_GRAND_SLAB : corner_b ? wall_len : (bslab >= max(floor((wall_len - 2.0 * DWARVEN_GRAND_SLAB) / DWARVEN_GRAND_COURSE) - 1.0, 0.0) ? wall_len - DWARVEN_GRAND_SLAB : bstart + DWARVEN_GRAND_COURSE);
			float bacross = min(balong - bstart, bstop - balong);
			float cut = min(bacross, DWARVEN_GRAND_SLAB - bdepth);
			float seam = 1.0 - smoothstep(0.012, 0.026 + pixel * 0.7, cut);
			// the broad joint to the field, and a pale line just inside it
			float to_field = DWARVEN_GRAND_SLAB - bdepth;
			float parting = 1.0 - smoothstep(0.045, 0.09 + pixel * 0.7, to_field);
			float pale = 1.0 - smoothstep(0.015, 0.03 + pixel * 0.7, abs(to_field - 0.14));
			float btone = 0.94 + dw_hash(vec2(id, float(side) + 17.0)) * 0.14;
			float bsheen = smoothstep(0.0, 1.0, (bacross / DWARVEN_GRAND_COURSE) + dw_hash(vec2(id, float(side) + 3.0)) * 0.5 - 0.1) * 0.08 * (1.0 - far);
			vec3 bcol = vec3(0.50, 0.46, 0.40) * btone * (1.0 + bsheen - scuff);
			vec3 bgap = bcol * (0.72 + dust * 0.5);
			vec3 border = mix(bcol, bgap, seam * 0.9);
			border = mix(border, vec3(0.5, 0.48, 0.43), pale * 0.6 * (1.0 - parting));
			border = mix(border, vec3(0.09, 0.085, 0.08), parting * 0.95);
			colour = border;
			stones_out = vec3(0.0, 0.0, 0.66 - seam * 0.1 - parting * 0.12);
		}
	}
	return colour;
}
// Trodden earth: brown, mottled, worn paler where it is walked, a stone here and there.
vec3 earth_floor(vec2 p, float pixel) {
	vec3 earth = mix(vec3(0.44, 0.38, 0.30), vec3(0.55, 0.49, 0.39), road_fbm(p * 1.3, pixel));
	earth = mix(earth, earth * vec3(1.06, 1.04, 1.0), smoothstep(0.55, 0.8, noise(p * 0.35)) * 0.5);
	vec3 stones = road_stones(p, 0.4, 0.08, pixel);
	return mix(earth, mix(vec3(0.42, 0.40, 0.36), vec3(0.54, 0.52, 0.47), stones.z), stones.x * 0.7);
}
// Broken paving (floor_kind 9, FIX.116): the flags of paving() with many cracked, a slab gone here and there, and wet mud
// in the holes and along the seams over broad patches -- Snake Alley (11549): "The paved street is quite broken and
// covered with mud and rubbish".
vec3 broken_paving(vec2 p, vec2 sp, vec3 colour, float pixel, out vec3 stones_out) {
	vec3 stone = street_stones(p, sp, ROAD_STONES_STREET_FLAGS, BROKEN_WEAR, colour, pixel, stones_out);
	vec3 mud = earth_floor(p * 1.4, pixel) * vec3(0.7, 0.67, 0.62);
	// Mud lies in broad patches, deepest where a slab is gone; at a patch's edge it fills the joints first, low places before high.
	float patch = smoothstep(0.42, 0.72, noise(p * 0.3 + 2.7) * 0.7 + noise(p * 1.1) * 0.3);
	float low = 1.0 - smoothstep(0.12, 0.45, stones_out.z);
	float wet = clamp(max(low * smoothstep(0.05, 0.4, patch + low * 0.3), patch * smoothstep(0.6, 0.9, patch)), 0.0, 1.0);
	stones_out.xy *= 1.0 - wet * 0.8;
	return mix(stone, mud, wet * 0.9);
}
float rock_plates(vec2 q, out float tone) {
	vec2 base = floor(q);
	vec2 frac = fract(q);
	float d1 = 8.0;
	float d2 = 8.0;
	ivec2 best = ivec2(0);
	for (int dy = -1; dy <= 1; dy++) {
		for (int dx = -1; dx <= 1; dx++) {
			ivec2 c = ivec2(base) + ivec2(dx, dy);
			vec2 o = vec2(cell_hash(c + ivec2(11, 3)), cell_hash(c + ivec2(29, 17))) * 0.78 + 0.11;
			vec2 r = vec2(float(dx), float(dy)) + o - frac;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				best = c;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	tone = cell_hash(best + ivec2(53, 71));
	return sqrt(d2) - sqrt(d1);
}
float rock_micro_height(vec2 p, float pixel) {
	float medium = road_fbm(p * 3.6 + vec2(11.7, 2.9), pixel * 3.6);
	float fine = road_fbm(p * 10.5 + vec2(1.3, 6.4), pixel * 10.5);
	return medium * 0.65 + fine * 0.35;
}
vec3 rock_floor(vec2 p, vec3 ground, float pixel, out vec3 stones_out) {
	float detail_fade = 1.0 - smoothstep(0.08, 0.28, pixel);
	vec2 warp = vec2(road_fbm(p * 1.1 + vec2(2.1, 7.3), pixel * 1.1), road_fbm(p * 1.1 + vec2(9.4, 3.8), pixel * 1.1)) - 0.5;
	vec2 q = p * 0.62 + warp * 0.32;
	float plate_tone = 0.5;
	float edge = rock_plates(q, plate_tone);
	float seam = (1.0 - smoothstep(0.015, 0.055 + pixel * 0.9, edge)) * detail_fade;
	float bevel = smoothstep(0.03, 0.14, edge);
	float broad = road_fbm(p * 0.45 + vec2(4.1, 9.3), pixel * 0.45);
	float strata = road_fbm(vec2(p.x * 1.3 + warp.x * 0.5, p.y * 2.4 + warp.y * 0.5) + vec2(3.7, 11.2), pixel * 1.8);
	float micro = rock_micro_height(p, pixel);
	float grit = road_fbm(p * 22.0 + vec2(6.2, 4.7), pixel * 22.0);
	float shade = 0.80 + broad * 0.18 + (plate_tone - 0.5) * 0.18 + (strata - 0.5) * 0.22 + (micro - 0.5) * 0.30 * detail_fade + (grit - 0.5) * 0.16 * detail_fade;
	vec3 tint = mix(vec3(0.95, 0.96, 0.99), vec3(1.06, 1.03, 0.98), plate_tone * 0.6 + strata * 0.4);
	vec3 rock = ground * tint * shade;
	rock = mix(rock, rock * 0.52, seam * 0.68);
	float eps = max(0.04, pixel * 1.1);
	float hx = rock_micro_height(p + vec2(eps, 0.0), pixel);
	float hz = rock_micro_height(p + vec2(0.0, eps), pixel);
	vec2 rock_slope = vec2(micro - hx, micro - hz) / eps * (0.22 * detail_fade);
	stones_out = vec3(rock_slope, clamp(0.45 + bevel * 0.28 + (micro - 0.5) * 0.25 - seam * 0.32, 0.12, 0.92));
	return rock;
}
float ground_mottle(vec2 p, bool steady) {
	return steady ? 0.98 : 0.82 + noise(p * 0.11) * 0.26 + noise(p * 5.0) * 0.06;
}
vec4 worn_noise(vec2 uv, float texel, float pixel) {
	return textureLod(sea_noise, fract(uv), clamp(log2(pixel * 0.6 / texel), 0.0, 5.0));
}
void worn_fields(vec2 p, float pixel, out vec4 broad, out vec4 tufts) {
	broad = worn_noise(p / 61.0 + vec2(0.17, 0.43), 0.238, pixel);
	tufts = worn_noise(vec2(p.x * 0.8 + p.y * 0.6, p.y * 0.8 - p.x * 0.6) / 17.3 + vec2(0.31, 0.77), 0.0676, pixel);
}
vec3 worn_ground(vec3 ground, int kind, vec4 broad, vec4 tufts, float wear) {
	vec3 fresh = ground;
	float fine = tufts.a;
	float crumb = 0.88 + fine * 0.24;
	if (kind == 0) {
		float part = smoothstep(0.38, 0.56, broad.g);
		float blades = mix(tufts.g, tufts.b * 0.82, part);
		float straw = smoothstep(0.30, 0.66, blades * 0.42 + broad.b * 0.24 + broad.a * 0.16 + fine * 0.18);
		float scuffed = smoothstep(0.56, 0.72, mix(tufts.b, tufts.r, part) * 0.55 + fine * 0.45);
		ground *= mix(vec3(0.94, 0.965, 0.82), vec3(1.075, 1.035, 0.90), straw);
		ground *= mix(vec3(0.955, 0.98, 0.94), vec3(1.035, 1.012, 1.0), smoothstep(0.22, 0.72, broad.r));
		ground = mix(ground, vec3(0.41, 0.365, 0.285) * crumb, scuffed * 0.3);
		return mix(fresh, ground * (0.935 + fine * 0.13), wear);
	}
	float dryness = broad.r * 0.62 + tufts.r * 0.38 + (fine - 0.5) * 0.10;
	float tread = tufts.r * 0.45 + (1.0 - broad.r) * 0.25 + broad.a * 0.12 + fine * 0.18;
	float dry = smoothstep(0.46, 0.72, dryness);
	float damp = 1.0 - smoothstep(0.28, 0.52, dryness);
	float worn = smoothstep(0.55, 0.70, tread);
	ground *= mix(vec3(1.0), vec3(1.10, 1.09, 1.06), dry) * mix(vec3(1.0), vec3(0.80, 0.785, 0.76), damp);
	ground = mix(ground, vec3(0.385, 0.385, 0.29) * crumb, worn * 0.5);
	return mix(fresh, ground * (0.935 + fine * 0.13), wear);
}
vec3 land(vec2 p, vec2 sp, vec3 color, int kind, float pixel, out vec3 stones_out) {
	stones_out = vec3(0.0, 0.0, 0.6);
	vec3 ground = color * ground_mottle(p, weathered && (kind == 0 || kind == 8 || kind == 9 || (kind == 3 && culture_floor == 0)));
	if (kind == 0 && !weathered) {
		ground = mix(ground, ground * vec3(1.03, 1.0, 0.94), noise(p * 0.055) * 0.55);
		ground = mix(ground, ground * vec3(0.84, 0.88, 0.82), smoothstep(0.62, 0.87, noise(p * 0.34)) * 0.35);
	} else if (kind == 1) {
		float litter = smoothstep(0.55, 0.85, noise(p * 1.3) * 0.7 + noise(p * 4.1) * 0.3);
		ground = mix(ground, vec3(0.085, 0.066, 0.042), litter * 0.14);
	} else if (kind == 2) {
		ground = rock_floor(p, ground, pixel, stones_out);
	} else if (kind == 3 && culture_floor == CULTURE_FLOOR_PICTURE) {
		ground = mix(ground, texture(culture_floor_picture, p / culture_floor_tile).rgb * culture_floor_level, 0.9);
	} else if (kind == 3 && culture_floor == CULTURE_FLOOR_DWARVEN) {
		ground = mix(ground, dwarven_tiles(p, pixel, stones_out), 0.85);
	} else if (kind == 3 && culture_floor == CULTURE_FLOOR_DWARVEN_GRAND) {
		ground = mix(ground, dwarven_grand(p, pixel, stones_out), 0.88);
	} else if (kind == 3) {
		ground = paving(p, sp, street_stone_srgb(ROAD_STONES_STREET_FLAGS) * street_mottle(p), pixel, stones_out);
	} else if (kind == 8) {
		ground = mix(ground, earth_floor(p, pixel), 0.55);
	} else if (kind == 9) {
		ground = mix(ground, mix(vec3(0.55, 0.51, 0.41), vec3(0.62, 0.58, 0.47), road_fbm(p * 2.5, pixel)), 0.5);
	}
	return ground;
}
vec3 open_land(vec2 p, vec2 sp, vec3 color, int kind, float pixel, vec4 broad, vec4 tufts, float wear, out vec3 stones_out) {
	vec3 ground = land(p, sp, color, kind, pixel, stones_out);
	return weathered && (kind == 0 || kind == 8 || kind == 9) ? worn_ground(ground, kind, broad, tufts, wear) : ground;
}
// A floor of boards along the room's east: each row of boards its own length and offset, each board its own tone, the
// grain along it, dark seams at its sides and ends.
vec3 planks(vec2 p, float pixel) {
	const float width = 0.32;
	float row = floor(p.y / width);
	float span = 2.4 + cell_hash(ivec2(int(row), 41)) * 1.6;
	float along = p.x / span + cell_hash(ivec2(int(row), 13));
	ivec2 c = ivec2(int(floor(along)), int(row));
	vec2 f = vec2(fract(along) * span, fract(p.y / width) * width);
	float soft = pixel + 0.008;
	float seam = 1.0 - smoothstep(0.012, 0.03 + soft, min(f.y, width - f.y));
	float butt = 1.0 - smoothstep(0.012, 0.03 + soft, min(f.x, span - f.x));
	float tone = cell_hash(c + ivec2(5, 3));
	vec3 wood = mix(vec3(0.44, 0.36, 0.27), vec3(0.56, 0.47, 0.36), tone);
	wood *= 0.9 + road_fbm(vec2(p.x * 0.6, p.y * 9.0) + vec2(c) * 3.1, pixel) * 0.2;
	float sharp = 1.0 - smoothstep(0.1, 0.3, pixel / width);
	return mix(wood, vec3(0.22, 0.18, 0.14), max(seam, butt) * 0.75 * sharp);
}
// Rushes strewn on earth: the earth under a straw cast, and stalks, thin and long, lying every way.
vec3 rushes(vec2 p, float pixel) {
	vec3 straw = mix(vec3(0.58, 0.52, 0.36), vec3(0.68, 0.61, 0.43), noise(p * 3.0));
	float strew = 0.0;
	for (int layer = 0; layer < 2; layer++) {
		vec2 q = p * (layer == 0 ? 2.2 : 3.4) + float(layer) * 7.7;
		ivec2 c = ivec2(floor(q));
		float angle = cell_hash(c + ivec2(17, 4)) * 3.14159;
		vec2 dir = vec2(cos(angle), sin(angle));
		vec2 f = fract(q) - 0.5;
		float across = abs(dot(f, vec2(-dir.y, dir.x)));
		float along = abs(dot(f, dir));
		float stalk = (1.0 - smoothstep(0.025, 0.05 + pixel * 2.0, across)) * (1.0 - smoothstep(0.38, 0.48, along));
		strew = max(strew, stalk * step(0.25, cell_hash(c + ivec2(3, 9))));
	}
	float fade = 1.0 - smoothstep(0.05, 0.2, pixel);
	return mix(mix(earth_floor(p, pixel), straw, 0.45), straw, strew * fade);
}
vec3 gravel_floor(vec2 p, vec3 ground, float pixel) {
	bool wet_bed = OWN_BED || terrain_type == 7;
	vec3 bed = mix(ground, mix(vec3(0.5, 0.48, 0.43), vec3(0.6, 0.57, 0.51), road_fbm(p * 3.0, pixel)), 0.55);
	return gravel_stones(p, bed, pixel, wet_bed);
}
const vec3 BED_SILT = vec3(0.285, 0.27, 0.21);
const vec3 BED_WET = vec3(0.78, 0.8, 0.8);
float bed_tint() {
	return floor_kind == 10 ? 0.18 : 0.35;
}
const float BED_CLEAR_REACH = 8.0;
vec3 floor_ground(vec2 p, vec3 color) {
	return color * ground_mottle(p, false);
}
vec3 loose_floor(vec2 p, vec3 ground, float pixel) {
	if (floor_kind == 10) {
		return gravel_floor(p, ground, pixel);
	}
	return mix(ground, mix(vec3(0.55, 0.51, 0.41), vec3(0.62, 0.58, 0.47), road_fbm(p * 2.5, pixel)), 0.5);
}
vec3 bed_floor(vec2 p, float pixel) {
	return loose_floor(p, floor_ground(p, BED_SILT), pixel) * BED_WET;
}
vec3 built_floor(vec2 p, vec2 sp, vec3 color, float pixel, out vec3 stones_out) {
	stones_out = vec3(0.0, 0.0, 0.6);
	vec3 ground = color * ground_mottle(p, weathered && terrain_type == 3 && (floor_kind == 2 || floor_kind == 8 || floor_kind == 10));
	if (floor_kind == 1) {
		return mix(ground, planks(p, pixel), 0.6);
	} else if (floor_kind == 2) {
		return mix(ground, earth_floor(p, pixel), 0.55);
	} else if (floor_kind == 3) {
		return mix(ground, rushes(p, pixel), 0.6);
	} else if (floor_kind == 4) {
		return cobbles(p, sp, ROAD_STONES_COBBLES, street_stone_srgb(ROAD_STONES_COBBLES) * street_mottle(p), pixel, stones_out);
	} else if (floor_kind == 5) {
		vec3 tiles = street_stones(p * 1.8, sp * 1.8, ROAD_STONES_FLAGS, TILE_WEAR, mix(ground, FLAG_COLOUR, 0.38), pixel * 1.8, stones_out);
		stones_out.xy *= 1.8;
		return tiles;
	} else if (floor_kind == 6) {
		vec3 marble_ground = mix(ground, mix(FLAG_COLOUR, vec3(0.66, 0.65, 0.62), 0.6), 0.45);
		vec3 marble = street_stones(p * 0.8, sp * 0.8, ROAD_STONES_FLAGS, TILE_WEAR, marble_ground, pixel * 0.8, stones_out);
		stones_out.xy *= 0.8 * 0.6;
		return mix(marble_ground, marble, 0.6);
	} else if (floor_kind == 7) {
		return rock_floor(p, ground, pixel, stones_out);
	} else if (floor_kind == 8 || floor_kind == 10) {
		return loose_floor(p, ground, pixel);
	} else if (floor_kind == 9) {
		return broken_paving(p, sp, mix(ground, FLAG_COLOUR, 0.45), pixel, stones_out);
	}
	return ground;
}
bool floor_is_built() {
	return floor_kind >= 1 && floor_kind <= 10;
}
// The grid of rooms bent by three octaves of noise read at the map position, up to 5.8 either way: where
// one ground meets the next is decided at the bent point (land_blend()), so the line between them wanders
// instead of running along the rooms' straight sides -- a broad sweep over a few rooms, bends three or
// four to a room's side, and a fraying at the scale of a stride. The water's edge takes SHORE_WARP of it
// (water_field()). With the bends a fifth of this, a line ran nearly straight wherever the broad sweep
// happened to be small, which along most sides it is.
// On the whole-number hash (road_noise()): the sine hash, fed the map's positions in the thousands,
// loses its fractions, and its finer octaves came out nearly flat, leaving only the broad sweep.
vec2 ground_warp(vec2 p) {
	return (vec2(road_noise(p * 0.07 + vec2(3.1, 7.7)), road_noise(p * 0.07 + vec2(11.3, 1.9))) - 0.5) * 5.0
		+ (vec2(road_noise(p * 0.23 + vec2(5.2, 0.4)), road_noise(p * 0.23 + vec2(17.8, 9.6))) - 0.5) * 5.0
		+ (vec2(road_noise(p * 0.8 + vec2(1.7, 4.4)), road_noise(p * 0.8 + vec2(8.3, 2.6))) - 0.5) * 1.6;
}
// At most 1.51 either way: less than the least a bank reaches past the cells' line (BANK_LEAST), so open
// water is drawn only in a room of water and never runs into the room of land beside it.
const float SHORE_WARP = 0.26;
const float BANK_LEAST = 1.55;
// How far from the cells' own line between land and water the shore takes its full bend (SHORE_WARP): none on the
// line itself, so that a river's room draws the ground across as its bank right up to their side, as that room
// draws itself, and its mud and its water begin only inside it. Bent in full everywhere, the shore came to within
// 0.14 of the side where the bend pushed it towards the land, and the mud began at the side, cut off along it in a
// straight line.
const float SHORE_EASE = 2.0;
// How fast a stream's channel run on into a river's room widens past the side between them (stream_margin()), for each
// unit in, squared: 0.35 is 3 units wider either way 3 units in and the river's whole width by about 6. The river's
// water met the shallows across its side ~1.65 inside it all across the room, and the stream's channel, a third of
// that wide, ran on into it: "the river does not match, there is straight cutoff", "It seems there are two terrain
// types that flow one into the other? We need to have a nice way to let them flow softer without hard edges" (the
// user from above at the Nen-i-Sul, the river under the bridge and the ford south of it, 2026-09-30).
const float STREAM_SPREAD = 0.35;
// Over how many units in from that side the river's water takes over from the stream's (STREAM_SPREAD): at the side
// the river's room draws the stream's water as the room of shallows does, so the two meet in one colour.
const float STREAM_BLEND = 3.0;
// Over how many units in from its side a course's mouth into wide water gives way to the course's own channel, and by how
// much of the wide water's margin by then (the mouth in fragment()): the wide water's shore 12 units in, past any room.
const float MOUTH_REACH = 7.0;
const float MOUTH_FADE = 12.0;
// A river's half width on its course (course_reach()), from the narrowest to the widest, read off the map's point, so that
// two rooms of it meet in one width: 7 to 9.4 of the room's 16, swinging a bend a room (meander_swing()). It was the whole
// cell but for two units or so either side, and a stream running into it a third as wide ("the river does not match").
const float RIVER_NARROW = 3.5;
const float RIVER_WIDE = 4.7;
// Over how many units from a side a stream runs in across the river narrows to the stream's width at the side.
const float COURSE_TAPER = 6.0;
// How much wider the river is at the middle of a bend, where the room's middle lies 3.3 off the arc it turns along.
const float TURN_WIDEN = 0.8;
// And how much narrower on the inside of the bend, which passes close by the corner of the land there.
const float TURN_NARROW = 0.6;
// The same for a stream's channel turning in a room of shallows, a third as wide.
const float STREAM_TURN_WIDEN = 0.3;
const float STREAM_TURN_NARROW = 0.2;
// How far the course swings to one side and the other of the straight line through a room, at its middle (meander_swing()).
const float COURSE_SWING_LEAST = 0.6;
const float COURSE_SWING_MOST = 1.4;
// How much further out than the arc about the corner a bend runs at its middle, and how much less it swings there
// (course_turn()): the room's middle lies 3.3 off the arc, and a body swimming there stood on the bank.
const float TURN_ROUND = 1.2;
const float TURN_STEADY = 0.5;
// How much narrower it runs as rapids: white water between closer banks, by the same blend as its colour (water_blend()).
const float RAPIDS_NARROW = 0.85;
// How narrow it runs at the end of its course into a marsh, short of its side, where the marsh's pools take over.
const float MARSH_END = 1.2;

// What the ground of a cell round the room is (cell_grounds): its terrain_type, or -1 where it is not
// blended -- no room, paving, a roof or rock, a deathtrap. `c` is -1, 0 or 1 each way from the room.
int cell_kind(vec2 c) {
	float a = cell_grounds[int(c.y + 1.0) * 3 + int(c.x + 1.0)].a;
	return a < 0.5 ? -1 : int(a + 0.5) - 1;
}
bool water_kind(int kind) {
	return kind == 4 || kind == 6;
}
// How far along the side `side` the point `local` lies past the nearest stretch of it the land lies across
// (land_spans), in room units: 0 beside one; far where there is none.
float land_past(int side, vec2 local) {
	if (!land_spanned) return 0.0;
	float along = side % 2 == 0 ? local.y : local.x;
	float scale = side % 2 == 0 ? room_scale.y : room_scale.x;
	vec4 spans = land_spans[side];
	float past = 1e4;
	if (spans.x <= spans.y) past = min(past, max(max(spans.x - along, along - spans.y), 0.0));
	if (spans.z <= spans.w) past = min(past, max(max(spans.z - along, along - spans.w), 0.0));
	return past * scale;
}
// How near the land's line a road on the floor gives way to it, as a share of the line's reach.
const float ROAD_FRAY = 0.35;
// A bank's value on the side `side` at the point `local` (the room's own units) from its value at the middle of the
// side and at its two ends, the north or west one first (bank_slopes, bank_slope_ends): from the middle's to each end's
// as the ground across runs along its side (MapElevation.piece_height(): a cubic, sloping at the middle as the side does
// from end to end and at each end as the line from the middle). It was level out to MapElevation's LIFT_FLAT (4.4) and
// rose as the square of the way from there, as the ground did.
float bank_along(int side, vec2 local, vec4 middle, vec4 first, vec4 second) {
	float along = side % 2 == 0 ? local.y : local.x;
	float t = clamp(abs(along) / 8.0, 0.0, 1.0);
	float m = body_pick4(middle, side);
	float end = along < 0.0 ? body_pick4(first, side) : body_pick4(second, side);
	float before = m - body_pick4(first, side);
	float after = body_pick4(second, side) - m;
	float at_middle = before * after <= 0.0 ? 0.0 : 2.0 * before * after / (before + after) * (along < 0.0 ? -1.0 : 1.0);
	float t2 = t * t;
	float t3 = t2 * t;
	return m * (1.0 - 3.0 * t2 + 2.0 * t3) + end * (3.0 * t2 - 2.0 * t3) + at_middle * (t - 2.0 * t2 + t3) + (end - m) * (t3 - t2);
}
// A cell of shallows carries a fifth of its marsh share over its terrain_type + 1 (GroundEdges.cell_grounds()).
float marsh_of(float a) {
	return clamp((a - 6.0) / 0.4, 0.0, 1.0);
}
// Up to how much of a marsh a room of shallows is a stream (MapTerrain.MARSH_STREAM), whose ground is the land round it
// (stream_ground()).
const float STREAM_SHARE = 0.6;
// Whether a cell's ground (cell_grounds' `a`) is a stream's shallows: the land round it with the stream's channel through
// it, and not a ground of its own. It was a marsh's, in the shallows' colour: a ford among fields was a square of paler
// green with straight edges, and between two rooms of a river a patchwork of pools ("Shallows cells still show square,
// lighter-green patches with straight edges", "blotchy dark blobs, not a channel", the user, 2026-09-30). The land's
// blends leave such a cell out as they leave water out (land_blend()), so the rooms round it and the room itself draw
// the same land across their side, and the room draws its channel over it.
bool stream_ground(float a) {
	return a >= 0.5 && int(a + 0.5) - 1 == 5 && marsh_of(a) <= STREAM_SHARE;
}

// Whether the cell `c` round a river's room is the cell across one of its sides whose stream runs on into it
// (`streams`, west, north, east, south): for water_field_through(), which counts it as water there, so that the
// river's own shore does not cut across that side but the stream's widening channel bounds it (stream_margin()).
bool stream_across(vec2 c, vec4 streams) {
	return (c.x == -1.0 && c.y == 0.0 && streams.x > 0.5) || (c.x == 0.0 && c.y == -1.0 && streams.y > 0.5)
		|| (c.x == 1.0 && c.y == 0.0 && streams.z > 0.5) || (c.x == 0.0 && c.y == 1.0 && streams.w > 0.5);
}
// How far `q`, a point in the room's own units, lies inside the water of the cells round the room, or
// outside it where negative: the distance to the nearest cell of other ground, or minus the distance to
// the nearest cell of water. A cell whose ground is not blended takes no part; where `q` falls in one, the
// room's own cell answers for it. The same on both sides of every side, since the cells that matter
// within a few units of it are in both rooms' nine.
float water_field_through(vec2 q, vec4 streams) {
	vec2 at = clamp(floor((q + 8.0) / 16.0), vec2(-1.0), vec2(1.0));
	int here = cell_kind(at);
	if (here < 0) {
		here = cell_kind(vec2(0.0));
	}
	bool inside = water_kind(here) || stream_across(at, streams);
	float best = 100.0;
	for (int k = 0; k < 9; k++) {
		vec2 c = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
		int kind = cell_kind(c);
		if (kind < 0 || (water_kind(kind) || stream_across(c, streams)) == inside) continue;
		vec2 d = abs(q - c * 16.0) - 8.0;
		best = min(best, length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0));
	}
	return inside ? best : -best;
}
float water_field(vec2 q) {
	return water_field_through(q, vec4(0.0));
}

// The weights of the cells -1, 0 and 1 along one axis at `u` (in cells from the room's middle) of the quadratic B-spline
// on the cells' grid, and in `change` how they change for each cell: each cell's weight reaches a cell and a half from its
// middle, so a point of the room and of the room beside it is weighed by cells both rooms have among their nine.
// One cell's weight at `t` cells from its middle, and how it changes (cell_spline()).
float cell_spline_weight(float t) {
	float a = abs(t);
	return a < 0.5 ? 0.75 - t * t : a < 1.5 ? 0.5 * (1.5 - a) * (1.5 - a) : 0.0;
}
float cell_spline_change(float t) {
	float a = abs(t);
	return a < 0.5 ? -2.0 * t : a < 1.5 ? -sign(t) * (1.5 - a) : 0.0;
}
// Built whole, not written component by component in a loop (weight[k] = ...), which is a vector indexed by a
// variable: body_pick4() says why.
vec3 cell_spline(float u, out vec3 change) {
	change = vec3(cell_spline_change(u + 1.0), cell_spline_change(u), cell_spline_change(u - 1.0));
	return vec3(cell_spline_weight(u + 1.0), cell_spline_weight(u), cell_spline_weight(u - 1.0));
}
// The level of water_shore()'s smoothed water the shore follows: 1.69 units off the side where water meets land along a
// straight side (less the offsets in fragment()); and over how many units the smooth shore gives way to the bank's width
// off the nearest cell of land (BANK_LEAST), round the end of a spit or a cell of land on the diagonal alone.
const float SHORE_LEVEL = 0.6;
const float SHORE_ROUND = 2.5;
// The water round the room smoothed (water_shore()): the cells of water (and of shallows whose stream runs on into it,
// `streams`, and those whose ground is not blended, where the room's own sides draw the shore) weighed by cell_spline()
// both ways; 1 deep in water, 0 deep in land, and at SHORE_LEVEL the smooth line the shore follows. The same function of
// the map's point in every room of the nine, and so the same at every side two of them share, and its slope as well.
// How far inside that line `q` lies, in units: the level over the slope, near enough near the line.
float water_shore(vec2 q, vec4 streams) {
	vec3 slope_x;
	vec3 slope_y;
	vec3 weight_x = cell_spline(q.x / 16.0, slope_x);
	vec3 weight_y = cell_spline(q.y / 16.0, slope_y);
	float level = 0.0;
	vec2 rise = vec2(0.0);
	for (int k = 0; k < 9; k++) {
		vec2 c = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
		int kind = cell_kind(c);
		// A cell whose ground does not blend is water here, the room's own sides drawing the shore against it, unless
		// it is natural land (land_cells): a wood under its canopy.
		bool natural = (land_cells & (1 << k)) != 0;
		if (!(k == 4 || (kind < 0 && !natural) || water_kind(kind) || stream_across(c, streams))) continue;
		int i = k % 3;
		int j = k / 3;
		float wx = body_pick3(weight_x, i);
		float wy = body_pick3(weight_y, j);
		level += wx * wy;
		rise += vec2(body_pick3(slope_x, i) * wy, wx * body_pick3(slope_y, j));
	}
	return clamp((level - SHORE_LEVEL) / max(length(rise) / 16.0, 0.004), -8.0, 8.0);
}
// Smooth minimum and maximum over about `k` units: where two bounds of the water cross, the shore turns round a curve.
float smooth_min(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}
float smooth_max(float a, float b, float k) {
	return -smooth_min(-a, -b, k);
}

// The middle of a room's side `side` (0 west, 1 north, 2 east, 3 south), in its own units, x east and y south.
vec2 side_middle(int side) {
	return side == 0 ? vec2(-8.0, 0.0) : side == 1 ? vec2(0.0, -8.0) : side == 2 ? vec2(8.0, 0.0) : vec2(0.0, 8.0);
}
// How far a stream's channel from the middle of the side `side` to the room's middle (stream_margin()) bends off the
// straight line at most, either way, at the map's point `p`: noise read along the line through the room's middle square
// to that side, one for a channel running east and west and one for north and south, so that the channel of a room and
// the next room's, from the side between them, are one sine across both and run on at one slope, and a river's course
// running on from a stream's channel (course_line()) takes the same. Read at the point itself, and a noise for each side,
// the channel's middle line moved with the point across it, its edges lumpy, and a room's channel from its east or its
// south side met the next room's at an angle.
vec2 along_axis(vec2 p, int side) {
	return side % 2 == 0 ? vec2(p.x, map_origin.y) : vec2(map_origin.x, p.y);
}
float course_bend(vec2 p, int side) {
	return (noise(along_axis(p, side) * 0.11 + float(side % 2) * 5.3) - 0.5) * 5.0;
}
// How far the point `at` (a room's own units) lies off the middle line of the channel from the side `side` to the room's
// middle: meandering between (course_bend()) and none at either end, where it meets the next room's channel and the
// others; past the side (t over 1) the bend mirrored, as the next room's own runs on.
float course_off(vec2 at, vec2 p, int side) {
	vec2 end_point = side_middle(side);
	float t = clamp(dot(at, end_point) / 64.0, 0.0, 2.0);
	vec2 perp = vec2(-end_point.y, end_point.x) / 8.0;
	float bend = course_bend(p, side) * sin(t * 3.14159);
	return length(at - end_point * t - perp * bend);
}
// A stream's half width at the map's point `p`, `kind` being what lies across the side its channel runs to (edge_kinds)
// and `share` how much of a marsh its room is.
float stream_half_width(vec2 p, float kind, float share) {
	return mix(1.1, 1.9, noise(p * 0.3 + 2.0)) * (kind > 1.5 ? 1.6 : 1.0) * mix(1.0, 0.5, share);
}
// How far inside the channel of stream_channel() the point `at` lies, in units, or outside it where negative: its half
// width there less how far the point is off its middle line. The same function of the map's point in the room of
// shallows and in the river's room its channel runs on into, so the two draw one channel across their side. Past the
// side into open water it widens as the square of how far in (STREAM_SPREAD): not at all at the side, where the room of
// shallows ends its channel at the width it has, nor its slope, so the channel runs on smooth and opens into the river.
float stream_margin(vec2 at, vec2 p, int side, float kind, float share) {
	float t = clamp(dot(at, side_middle(side)) / 64.0, 0.0, 2.0);
	float half_width = stream_half_width(p, kind, share);
	float past = kind > 1.5 ? max(t - 1.0, 0.0) * 8.0 : 0.0;
	half_width += past * past * STREAM_SPREAD * (0.8 + noise(p * 0.21 + 9.0) * 0.4);
	return half_width - course_off(at, p, side);
}
// How much of the point `at` -- in a room of shallows' own units from its middle -- the channel of its stream from its
// side `side` (0 west, 1 north, 2 east, 3 south) covers: from the middle of that side to the room's middle,
// meandering between and straight at either end, where it meets the next room's channel and the others. `kind` is
// what lies across that side (edge_kinds), `share` how much of a marsh the room is (GroundEdges.marshiness()). Past the
// side, where a river's room draws the room's ground as its bank (land_blend()), the channel runs on as it ran in,
// the bend mirrored, into the river's water: it stopped at the side in a straight line, the bank across it dry
// (the Ford over the Nen-i-Sul, 5002). Run on into open water (`kind` 2) it widens past the side (stream_margin()).
float stream_channel(vec2 at, vec2 p, int side, float kind, float share) {
	return 1.0 - smoothstep(-0.45, 0.35, -stream_margin(at, p, side, kind, share));
}
// How far a river's course swings off the straight line between the middles of two opposite sides at the room's middle,
// either way (course_line()): one bend a room, to one side in a room and to the other in the next along the same line
// (by whether its cell's number along the line is even), by COURSE_SWING_LEAST to COURSE_SWING_MOST read off the line,
// so that two rooms meet at their side at one slope. A sine through every side's middle and every room's middle was a
// wriggle of one period a room, the same in every room.
float meander_swing(vec2 p, int side) {
	vec2 cell = floor(map_origin / 16.0 + 0.5);
	float parity = mod(side % 2 == 0 ? cell.x : cell.y, 2.0) < 0.5 ? 1.0 : -1.0;
	float axis = float(side % 2);
	return parity * mix(COURSE_SWING_LEAST, COURSE_SWING_MOST, noise(along_axis(p, side) * 0.09 + 17.0 + axis * 3.1));
}
// The middle line of a river's course along the line through the room to the side `side` (course): x how far off the
// straight line it runs, at `a` along it from the room's middle (x east for a west or east side, y south for a north or
// south one) -- across it, y south or x east --, and y its slope there. The meander (meander_swing()), a bend a room.
// Across a side a stream runs in over (`stream`), it runs in as the stream's channel runs on past that side
// (stream_margin(): the stream's sine, course_bend()), turning into the meander over COURSE_TAPER.
vec2 course_line(float a, vec2 p, int side, bool stream) {
	float swing = meander_swing(p, side);
	float middle = swing * cos(a * 0.19635);
	float rise = -swing * 0.19635 * sin(a * 0.19635);
	if (stream) {
		float bend = course_bend(p, side) * (side % 2 == 0 ? 1.0 : -1.0);
		float taken = smoothstep(0.0, COURSE_TAPER, 8.0 - abs(a));
		middle = mix(bend * sin(a * 0.3927), middle, taken);
		rise = mix(bend * 0.3927 * cos(a * 0.3927), rise, taken);
	}
	return vec2(middle, rise);
}
// How far the point `q` (the room's own units) lies off a river's course from the side `side` to the room's middle
// (course_line()), square to it, and round the end of it at the middle: the two from opposite sides are one line through.
float course_arm(vec2 q, vec2 p, int side, bool stream) {
	float a = side % 2 == 0 ? q.x : q.y;
	float across = side % 2 == 0 ? q.y : q.x;
	float on = side < 2 ? clamp(a, -8.0, 0.0) : clamp(a, 0.0, 8.0);
	vec2 line = course_line(on, p, side, stream);
	return length(vec2(a - on, (across - line.x) / sqrt(1.0 + line.y * line.y)));
}
// A river's course turning from the side `first` to the next side round, `second` (course): x how far the point `q` (the
// room's own units) lies off its middle line, outwards positive; y how far round the bend it is, 0 at either side and 1
// half way. An arc about the corner between the two sides from the middle of one to the middle of the other, square to
// each, its radius off 8 by how far off the straight line the courses from those sides run at the point
// (course_line()), the first's giving way to the second's round the bend: it leaves each side where the next room's
// course reaches it and at its slope. Two straight halves meeting at the middle made a sharp inner corner, and a
// staircase of rooms down a river running on the diagonal, a zigzag.
vec2 course_turn(vec2 q, vec2 p, int first, int second, bool first_stream, bool second_stream) {
	vec2 e1 = side_middle(first);
	vec2 e2 = side_middle(second);
	vec2 v = q - (e1 + e2);
	float theta = clamp(atan(dot(v, -e1 / 8.0), dot(v, -e2 / 8.0)), 0.0, 1.5708);
	float round_on = smoothstep(0.0, 1.0, theta / 1.5708);
	// Each course's line at the point, and how the radius grows going in from its side.
	vec2 out1 = first % 2 == 0 ? vec2(0.0, 1.0) : vec2(1.0, 0.0);
	vec2 out2 = second % 2 == 0 ? vec2(0.0, 1.0) : vec2(1.0, 0.0);
	float towards1 = dot(out1, -e2 / 8.0);
	float towards2 = dot(out2, -e1 / 8.0);
	vec2 line1 = course_line(first % 2 == 0 ? q.x : q.y, p, first, first_stream);
	vec2 line2 = course_line(second % 2 == 0 ? q.x : q.y, p, second, second_stream);
	float half_way = sin(2.0 * theta);
	half_way *= half_way;
	// Rounder than the arc and swinging less at the middle of the bend, so that it keeps to the room's middle.
	float swinging = 1.0 - TURN_STEADY * half_way;
	float radius = 8.0 + TURN_ROUND * half_way + mix(line1.x * towards1, line2.x * towards2, round_on) * swinging;
	float grows = mix(-sign(e1.x + e1.y) * line1.y * towards1, sign(e2.x + e2.y) * line2.y * towards2, round_on) * swinging
		+ TURN_ROUND * sin(4.0 * theta) * 0.25;
	return vec2((length(v) - radius) / sqrt(1.0 + grows * grows), half_way);
}
// How far inside the water of a room alone (pool) the point `q` (the room's own units) lies, or outside it where negative.
// A pool: round, 4.3 to 5.9 from the middle as noise read round its rim says, clear of every side by more than a bank.
// A creek's run: a channel POOL_RUN either way along the way it runs, bending off the straight line by up to a unit and
// a half, 2.4 to 3.1 wide either side of its middle line, narrowing to its rounded ends, where it rises and sinks.
const float POOL_RUN = 5.2;
float pool_margin(vec2 q, vec2 p) {
	vec2 seed = map_origin * 0.013;
	if (pool.x < 1.5) {
		vec2 rim = q / max(length(q), 0.001);
		float radius = mix(4.3, 5.9, noise(seed + rim * 1.3 + 3.0) * 0.7 + noise(seed * 2.1 + rim * 3.1) * 0.3);
		return radius - length(q);
	}
	vec2 way = normalize(pool.yz);
	vec2 across = vec2(-way.y, way.x);
	float a = dot(q, way);
	float on = clamp(a, -POOL_RUN, POOL_RUN);
	float bend = (noise(seed + 11.0) - 0.5) * 3.0;
	float middle = bend * cos(on * 1.5708 / POOL_RUN);
	float rise = -bend * 1.5708 / POOL_RUN * sin(on * 1.5708 / POOL_RUN);
	float off = length(vec2(a - on, (dot(q, across) - middle) / sqrt(1.0 + rise * rise)));
	float half_width = mix(2.4, 3.1, noise(p * 0.3 + 2.0)) * (1.0 - 0.45 * (on / POOL_RUN) * (on / POOL_RUN));
	return half_width - off;
}


// The seams of the current -- lines of scum and bubbles along the way the water runs -- as noise
// smeared downstream, five samples along the way, carried along with it as the ripples are.
float streaks(vec2 p, vec2 flow, vec2 along, float time) {
	float cycle = 2.4;
	float t0 = fract(time / cycle);
	float t1 = fract(time / cycle + 0.5);
	float s0 = 0.0;
	float s1 = 0.0;
	for (int k = -2; k <= 2; k++) {
		vec2 step_along = along * float(k) * 0.55;
		s0 += road_noise((p - flow * t0 * cycle + step_along) * 1.9);
		s1 += road_noise((p - flow * t1 * cycle + step_along) * 1.9 + vec2(31.0, 17.0));
	}
	return mix(s0, s1, abs(0.5 - t0) * 2.0) / 5.0;
}

// A marsh's ground in `colour`, a room of shallows' own (RoomFloor.COLORS, SHALLOW): wet grass mottled
// as a field's is, sedge in tussocks a dull olive a shade lighter, dark wet earth where it is bare, and
// pools of standing water among it all -- more of them the more of a marsh the room is (`share`) and the
// nearer open water is (`soak`), where they run together. `channel` is how much of the point a stream's
// channel through the room covers, `ripple` the water's surface there (flowing()) and `lines` the seams of
// its current (streaks()): a room of shallows passes its own, the rooms round it none. `wet` comes back as
// how much of the point is open water. The pools are noise read at the map position, so they run on
// from one room of marsh into the next and into the rooms of land beside it -- on the whole-number hash
// (road_noise()), since the sine hash drifts at the map's positions and drowned some marshes in pools
// while it left others dry.
//
// It was mud and sedge in colours of its own, less than half as bright as the fields and the land round it,
// with pools near black: a marsh among fields was a patch of dark brown squares. It is the land's marsh
// now (world_terrain.gdshader's marsh_color is the room's colour turned by MARSH_TURN), and its mud and its
// water are darker shades of it.
const vec3 MARSH_TURN = vec3(1.08, 1.06, 0.89);
// Standing water over a bed of peat and silt, with a little of the sky on it, so that from above it reads
// as water rather than as a hole in the ground: a marsh's pools, and a river's shallows beside a marsh,
// which run together into them. `ripple` is the water's moving surface (flowing()).
vec3 peat_water(vec2 p, vec3 ripple) {
	vec3 bed = mix(vec3(0.24, 0.23, 0.18), vec3(0.29, 0.27, 0.21), road_noise(p * 1.7));
	vec3 sheet = mix(bed, vec3(0.19, 0.235, 0.225), 0.6) * (0.95 + (ripple.x - 0.5) * 0.12);
	return mix(sheet, water_sky * 0.55, 0.16);
}
vec3 stream_sheet(vec2 p, vec3 ripple, float lines, float share, float channel, float wet, float pixel) {
	vec3 sheet = peat_water(p, ripple);
#ifndef LAND_FLOOR
	if (OWN_BED) {
		sheet = mix(bed_floor(p, pixel), sheet, bed_tint());
	}
#endif
	vec3 pebble = road_stones(p, 0.34, 0.35 * (1.0 - share) * channel, pixel);
	sheet = mix(sheet, mix(vec3(0.25, 0.24, 0.21), vec3(0.36, 0.34, 0.30), pebble.z) * (0.8 + pebble.y * 0.3), pebble.x * 0.5);
	return mix(sheet, vec3(0.50, 0.53, 0.52), smoothstep(0.6, 0.7, lines) * (1.0 - share) * 0.25 * wet);
}
vec3 marsh_land(vec2 p, vec3 colour, float share, float soak, float channel, vec3 ripple, float lines,
		float pixel, out float wet) {
	vec3 base = colour * MARSH_TURN;
	float broad = road_noise(p * 0.11);
	float tussock = smoothstep(0.56, 0.76, road_noise(p * 2.3) * 0.55 + road_noise(p * 6.1) * 0.45);
	vec3 grass = base * (0.84 + broad * 0.24 + road_noise(p * 5.0) * 0.06);
	vec3 sedge = base * vec3(1.05, 1.04, 0.88) * (0.9 + road_noise(p * 4.1) * 0.18);
	vec3 mud = base * vec3(0.62, 0.58, 0.5) * (0.88 + road_noise(p * 1.7) * 0.24);
	float bare = smoothstep(0.55, 0.8, road_noise(p * 0.37 + 3.0) * 0.6 + road_noise(p * 1.9) * 0.4) * (0.35 + share * 0.35);
	vec3 ground = mix(mix(grass, mud, bare), sedge, tussock * (0.45 + share * 0.35));
	// A stream's shallows (little marsh) soak less near open water: a ford between two rooms of a river was a patchwork of
	// pools round its channel (A Shallow Part of the Nen Kalthar, 11068).
	float level = mix(0.7, 0.62, share) - soak * 0.22 * mix(0.35, 1.0, share);
	float pools = smoothstep(level - 0.04, level + 0.04, road_noise(p * 0.21) * 0.65 + road_noise(p * 0.63) * 0.35);
	float wet_mask = max(channel * (1.0 - tussock * share * 0.8), pools * (1.0 - tussock * mix(0.6, 0.2, soak)));
	wet = smoothstep(0.38, 0.62, wet_mask);
	// The rim of every pool is the wettest, darkest earth.
	ground = mix(ground, mud, smoothstep(0.18, 0.38, wet_mask) * (1.0 - wet) * 0.55);
	return mix(ground, stream_sheet(p, ripple, lines, share, channel, wet, pixel), wet);
}

// How far ground_warp() bends a point at most, either way on each axis: its three octaves' 2.5 + 2.5 + 0.8, and a
// little over for rounding. And past how many of land_blend()'s softnesses beyond the nearest ground's reach a ground
// counts for nothing there: its weight is under 0.002 past 4.73, and land_blend() leaves it out.
const float WARP_MOST = 5.81;
const float BLEND_FAR = 4.75;
// Whether a ground of the cells round the room other than its own (cell_grounds) can reach `q`, the room's point on the
// grounds' grid before ground_warp() bends it, in land_blend(): false where every such ground is too far away from the
// point however the warp bends it, and land_blend() would give the room's own ground. A ground counts as the room's own
// where land_blend() takes it for that. Where nothing differs, as along a street of paving between houses or in the middle
// of a field among fields, the warp and the blend are not worked out: a street's paving blends since R.2 L3b (62f1517),
// and the warp's six noises on every pixel of it cost an Intel Xe iGPU 7.3 ms a frame (archive: perf/igpu-2026-09-30.md (git tag docs-archive-2026-10-21)).
bool cells_reach(vec2 q, float soft) {
	vec4 mine = cell_grounds[4];
	int mine_kind = cell_kind(vec2(0.0));
	if (mine_kind < 0 || water_kind(mine_kind) || stream_ground(mine.a)) return true;
	// How far the bent point can lie from the room's own cell, which the nearest ground's reach is no more than.
	float own_most = length(max(abs(q) + WARP_MOST - 8.0, vec2(0.0)));
	for (int k = 0; k < 9; k++) {
		if (k == 4) continue;
		vec2 c = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
		int kind = cell_kind(c);
		vec4 ground = cell_grounds[k];
		if (kind < 0 || water_kind(kind) || stream_ground(ground.a)) continue;
		if ((same_grounds & (1 << k)) != 0) continue;
		vec2 out_of = abs(q - c * 16.0) - 8.0;
		if (max(max(out_of.x, out_of.y) - WARP_MOST, 0.0) - own_most <= BLEND_FAR * soft) return true;
	}
	return false;
}
// The same by the rooms' rectangles (ground_rects, land_blend() by_rects), `q` the room's own point in units from its middle.
bool rects_reach(vec2 q, float soft) {
	vec4 mine = rect_grounds[0];
	int mine_kind = mine.a < 0.5 ? -1 : int(mine.a + 0.5) - 1;
	if (mine_kind < 0 || water_kind(mine_kind) || stream_ground(mine.a)) return true;
	vec4 own_rect = ground_rects[0];
	float own_most = length(max(max(own_rect.xy - q, q - own_rect.zw) + WARP_MOST, vec2(0.0)));
	for (int k = 1; k < 16; k++) {
		if (k >= rect_count) break;
		vec4 ground = rect_grounds[k];
		int kind = ground.a < 0.5 ? -1 : int(ground.a + 0.5) - 1;
		if (kind < 0 || water_kind(kind) || stream_ground(ground.a)) continue;
		if ((same_grounds & (1 << (9 + k))) != 0) continue;
		vec4 r = ground_rects[k];
		vec2 out_of = max(r.xy - q, q - r.zw);
		if (max(max(out_of.x, out_of.y) - WARP_MOST, 0.0) - own_most <= BLEND_FAR * soft) return true;
	}
	return false;
}

int blend_cell(int k, vec2 corner) {
	vec2 cell = floor((corner + vec2(k % 2 == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0) * 8.0 + 8.0) / 16.0);
	return int(cell.y + 1.0) * 3 + int(cell.x + 1.0);
}
float blend_reach(int k, bool by_rects, vec2 q, vec2 corner, out vec4 ground, out bool self) {
	if (by_rects) {
		ground = rect_grounds[k];
		self = k == 0;
		int kind = ground.a < 0.5 ? -1 : int(ground.a + 0.5) - 1;
		if (kind < 0 || water_kind(kind) || stream_ground(ground.a)) return -1.0;
		vec4 r = ground_rects[k];
		return length(max(max(r.xy - q, q - r.zw), vec2(0.0)));
	}
	vec2 side = vec2(k % 2 == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0);
	vec2 cell = floor((corner + side * 8.0 + 8.0) / 16.0);
	self = cell.x == 0.0 && cell.y == 0.0;
	ground = vec4(0.0);
	if (abs(cell.x) > 1.0 || abs(cell.y) > 1.0) return -1.0;
	ground = cell_grounds[int(cell.y + 1.0) * 3 + int(cell.x + 1.0)];
	int kind = ground.a < 0.5 ? -1 : int(ground.a + 0.5) - 1;
	if (kind < 0 || water_kind(kind) || stream_ground(ground.a)) return -1.0;
	return length(max(-side * (q - corner), vec2(0.0)));
}
const float BROKEN_REACH = 1.8;
const float LAND_FADE = 4.0;
float ground_lean(int kind) {
	return kind == 3 ? 0.55 : kind == 2 ? 0.35 : kind == 9 ? 0.3 : kind == 8 ? -0.25 : kind == 0 ? -0.55 : 0.0;
}
vec3 land_blend(vec2 p, vec2 sp, bool blended, vec2 q, bool by_rects, int own_kind, vec3 own_ground, inout vec3 own, inout float own_wet,
		float soak, float channel, vec2 flow, vec2 along, float still, inout vec3 ripple, inout float lines, float pixel,
		vec4 broad, vec4 tufts, float wear, inout vec3 stones, inout vec3 bed, out float wet, out float rocky) {
	vec2 corner = (floor((q + 8.0) / 16.0 + 0.5) * 16.0) - 8.0;
	float soft = 0.3 + pixel * 1.5;
	int count = !blended ? 0 : by_rects ? min(rect_count, 16) : 4;
	float clump = clamp((broad.r - 0.5) * 2.0 + (tufts.r - 0.5) * 4.2 + (tufts.a - 0.5) * 3.0, -2.0, 2.0);
	vec4 ground;
	bool self;
	float nearest = 1e4;
	float second = 1e4;
	float peat = 1e4;
	float made = 1e4;
	int nearest_kind = -1;
	float top = -1e5;
	for (int k = 0; k < count; k++) {
		float reach = blend_reach(k, by_rects, q, corner, ground, self);
		if (reach < 0.0) continue;
		int kind = int(ground.a + 0.5) - 1;
		if (kind == 5) {
			peat = min(peat, reach);
		} else if (kind >= 3) {
			made = min(made, reach);
		}
		top = max(top, ground_lean(kind) * clump - 2.4 * reach / BROKEN_REACH - (kind == 3 ? 1.0 : 0.0));
		if (reach < nearest) {
			if (kind != nearest_kind) {
				second = nearest;
			}
			nearest = reach;
			nearest_kind = kind;
		} else if (kind != nearest_kind && reach < second) {
			second = reach;
		}
	}
	float crisp = weathered ? 1.0 - smoothstep(BROKEN_REACH, 2.0 * BROKEN_REACH, peat - nearest) : 1.0;
	bool broken = crisp < 1.0;
	float grit = 0.0;
	if (broken) {
		float join = (nearest_kind >= 3 ? second : made) - nearest;
		grit = (1.0 - smoothstep(0.0, BROKEN_REACH, join)) * smoothstep(0.38, 0.66, tufts.r * 0.6 + tufts.a * 0.4) * 0.5 * (1.0 - crisp);
	}
	vec3 own_stones = stones;
	vec3 own_bed = bed;
	vec3 sum = vec3(0.0);
	vec3 stones_sum = vec3(0.0);
	vec3 bed_sum = vec3(0.0);
	float total = 0.0;
	wet = 0.0;
	rocky = 0.0;
	bool moving = false;
	for (int k = own_kind < 0 ? 0 : -1; k < count; k++) {
		bool room = k < 0;
		int kind = own_kind;
		vec3 ground_rgb = own_ground;
		float share = marsh;
		float w = 1.0;
		float ragged = 0.0;
		bool same = false;
		if (!room) {
			float reach = blend_reach(k, by_rects, q, corner, ground, self);
			if (reach < 0.0) continue;
			kind = int(ground.a + 0.5) - 1;
			float past = reach - nearest;
			w = crisp > 0.0 ? 1.0 / (1.0 + pow(past / soft, 4.0)) : 0.0;
			if (broken) {
				float behind = top - ground_lean(kind) * clump + 2.4 * reach / BROKEN_REACH;
				if (past < BROKEN_REACH && behind <= (kind == 3 ? 3.8 : 2.6)) {
					ragged = exp2(-3.5 * behind) * (1.0 - smoothstep(0.6 * BROKEN_REACH, BROKEN_REACH, past));
				}
			}
			if (w * crisp < 0.002 && ragged <= 0.0) continue;
			same = self || (same_grounds & (1 << (by_rects ? 9 + k : blend_cell(k, corner)))) != 0;
			ground_rgb = srgb_in(ground.rgb);
			share = marsh_of(ground.a);
		}
		vec3 colour = own;
		vec3 cell_stones = own_stones;
		vec3 cell_bed = own_bed;
		float cell_wet = own_wet;
		if (!same) {
			cell_wet = 0.0;
			cell_stones = vec3(0.0, 0.0, 0.6);
			if (kind == 5) {
				if (!moving) {
					ripple = flowing(p, flow, 1.3, 1.8, TIME);
					lines = streaks(p, flow, along, TIME) * (1.0 - still);
					moving = true;
				}
				colour = marsh_land(p, ground_rgb, share, soak, channel * (1.0 - smoothstep(0.3, 0.9, share)), ripple, lines, pixel, cell_wet);
			} else {
				colour = open_land(p, room ? sp : p, ground_rgb, kind, pixel, broad, tufts, wear, cell_stones);
			}
			cell_bed = vec3(kind == 8 ? 1.0 : 0.0, kind == 9 ? 1.0 : 0.0, kind == 3 && culture_floor == 0 ? 1.0 : 0.0);
		}
		if (room) {
			own = colour;
			own_wet = cell_wet;
			own_stones = cell_stones;
			continue;
		}
		if (broken) {
			if (kind == 3) {
				ragged *= exp2((cell_stones.z - 0.6) * 10.5);
			} else {
				colour = mix(colour, vec3(0.345, 0.30, 0.225) * (0.85 + 0.3 * tufts.a), grit);
			}
			w = mix(ragged, w, crisp);
		}
		sum += colour * w;
		stones_sum += cell_stones * w;
		bed_sum += cell_bed * w;
		wet += cell_wet * w;
		rocky += kind == 2 ? w : 0.0;
		total += w;
	}
	stones = own_stones;
	if (total <= 0.0) {
		wet = own_wet;
		rocky = terrain_type == 2 ? 1.0 : 0.0;
		return own;
	}
	wet /= total;
	rocky /= total;
	if (broken) {
		stones = mix(stones_sum / total, own_stones, crisp);
		bed = mix(bed_sum / total, own_bed, crisp);
	}
	return sum / total;
}

// How much of the land nearest `q` is marsh, 0 to 1, for how a river's bank and shallows look beside it:
// every cell of land round the room counts, the nearer the more, so that it changes smoothly everywhere
// in the water. Read off the cells round the nearest corner, it changed at a stroke where the corner did,
// and the peaty shallows beside a marsh ended in a straight line across the river. Land further off than
// MARSH_FAR counts for as little as it weighs: taken as a share of the land round the room however far, a
// pond two cells off, in one room's nine and not in the next's, made half the water of one of them marsh
// water, a straight change of shade across the river at their side (the Nan Duin at 270 and 271, by the dock).
const float MARSH_FAR = 6.0;
float marsh_near(vec2 q) {
	float share = 0.0;
	float total = exp(-MARSH_FAR * 0.7);
	for (int k = 0; k < 9; k++) {
		vec2 c = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
		int kind = cell_kind(c);
		if (kind < 0 || water_kind(kind)) continue;
		vec2 d = abs(q - c * 16.0) - 8.0;
		float w = exp(-length(max(d, vec2(0.0))) * 0.7);
		share += kind == 5 && !stream_ground(cell_grounds[k].a) ? w : 0.0;
		total += w;
	}
	return total > 0.0 ? share / total : 0.0;
}

// The water at `q`, the room's own point bent as for land_blend(): the colour of the water of the cells round the
// nearest corner, each weighed as land_blend() weighs the land, over a wider softness, and in `rapids` how much of it is
// rapids -- so that where two rooms of water meet whose water differs, a region's colour (Lórien's, Mirkwood's) or
// white water running into a river, it changes along the grounds' bent line and not along the rooms' straight side.
// Each drew its own to its side, a straight change of colour, and foam, across the water. `own` is the room's own.
// No array of the reaches (land_blend()): worked out again in the second pass.
float water_reach(int k, vec2 corner, vec2 off) {
	vec2 side = vec2(k % 2 == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0);
	vec2 cell = floor((corner + side * 8.0 + 8.0) / 16.0);
	if (abs(cell.x) > 1.0 || abs(cell.y) > 1.0 || !water_kind(cell_kind(cell))) return -1.0;
	return length(max(-side * off, vec2(0.0)));
}
vec3 water_blend(vec2 q, vec3 own, out float rapids) {
	vec2 corner = (floor((q + 8.0) / 16.0 + 0.5) * 16.0) - 8.0;
	vec2 off = q - corner;
	const float soft = 1.6;
	float nearest = 1e4;
	for (int k = 0; k < 4; k++) {
		float reach = water_reach(k, corner, off);
		if (reach >= 0.0) {
			nearest = min(nearest, reach);
		}
	}
	vec3 sum = vec3(0.0);
	float total = 0.0;
	rapids = 0.0;
	for (int k = 0; k < 4; k++) {
		float reach = water_reach(k, corner, off);
		if (reach < 0.0) continue;
		float w = 1.0 / (1.0 + pow((reach - nearest) / soft, 4.0));
		vec2 side = vec2(k % 2 == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0);
		vec2 cell = floor((corner + side * 8.0 + 8.0) / 16.0);
		vec4 ground = cell_grounds[int(cell.y + 1.0) * 3 + int(cell.x + 1.0)];
		sum += srgb_in(ground.rgb) * w;
		rapids += cell_kind(cell) == 6 ? w : 0.0;
		total += w;
	}
	if (total <= 0.0) {
		rapids = terrain_type == 6 ? 1.0 : 0.0;
		return own;
	}
	rapids /= total;
	return sum / total;
}
#include "res://src/shared/world/shaders/edge_wander.gdshaderinc"
#include "res://src/shared/world/shaders/road_line.gdshaderinc"
// Over how many units in from a side a road goes over to the style the room across draws it in (road_partner_styles):
// as far as its width goes over to the width the two share (road_line.gdshaderinc).
const float ROAD_STYLE_BLEND = 4.5;
const float STREET_EDGE = 0.19;
const float STREET_EDGE_PIXELS = 1.5;
const float TRACK_FRINGE = 0.36;
const float TRACK_FRINGE_SWAY = 0.28;
const float WOBBLE_SHOULDER = 0.56;
const float WOBBLE_GRAIN = 0.19;
const float WOBBLE_REACH = 0.5 * (WOBBLE_SHOULDER + WOBBLE_GRAIN);

// The flow here, from the four corners' (flow_north, flow_south) across the room.
#ifndef LAND_FLOOR
// How far the line where the sea's look meets another water wanders off the cells' grid, in units either way.
const float SEA_WANDER = 5.0;
// The sea code of the cell `dx` east, `dy` south of the room's (sea_ring_a, sea_ring_b; the room's own is open_sea).
float sea_cell(int dx, int dy) {
	if (dx == 0 && dy == 0) return open_sea;
	int k = (dy + 1) * 3 + (dx + 1);
	return k == 0 ? sea_ring_a.x : k == 1 ? sea_ring_a.y : k == 2 ? sea_ring_a.z : k == 3 ? sea_ring_a.w
		: k == 5 ? sea_ring_b.x : k == 6 ? sea_ring_b.y : k == 7 ? sea_ring_b.z : sea_ring_b.w;
}
// How much of the point `real` (room units from the middle) of a room of open water is drawn as the world's sea, 0 to 1:
// eased between the middles of the four cells nearest the point (the room's, the two across the nearer sides and the
// one on that diagonal), the cells of no water left out; and nothing of it where shallows lie across, by the side.
// The point is moved first by a noise of the map position `p`, which every room reads alike, so the change wanders.
float sea_share(vec2 real, vec2 p) {
	if (room_scale != vec2(1.0)) return open_sea;
	vec2 q = real + (vec2(noise(p * 0.09), noise(p * 0.09 + vec2(5.2, 1.3))) - 0.5) * SEA_WANDER;
	ivec2 way = ivec2(q.x >= 0.0 ? 1 : -1, q.y >= 0.0 ? 1 : -1);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), clamp(abs(q) / 16.0, vec2(0.0), vec2(1.0)));
	float sea = 0.0;
	float known = 0.0;
	float shallow = 0.0;
	for (int k = 0; k < 4; k++) {
		ivec2 c = ivec2(k % 2 == 1 ? way.x : 0, k >= 2 ? way.y : 0);
		float w = (k % 2 == 1 ? t.x : 1.0 - t.x) * (k >= 2 ? t.y : 1.0 - t.y);
		float code = sea_cell(c.x, c.y);
		if (code < -0.5) continue;
		known += w;
		sea += code > 0.5 && code < 1.5 ? w : 0.0;
		shallow += code > 1.5 ? w : 0.0;
	}
	float share = known > 0.0001 ? sea / known : open_sea;
	return share * clamp(1.0 - 2.0 * shallow, 0.0, 1.0);
}
#endif
void vertex() {
	local_point = VERTEX.xz;
	relief = relief_in_uv2 ? UV2.x : VERTEX.y;
	slope = 1.0 - clamp(NORMAL.y, 0.0, 1.0);
	colour_srgb = srgb_in(ground_color.rgb);
	own_srgb = cell_blend && terrain_type != 7 ? srgb_in(cell_grounds[4].rgb) : colour_srgb;
	int same = 0;
	if (cell_blend) {
		vec4 mine = cell_grounds[4];
		vec3 mine_rgb = srgb_in(mine.rgb);
		int mine_kind = mine.a < 0.5 ? -1 : int(mine.a + 0.5) - 1;
		for (int k = 0; k < 9; k++) {
			vec4 ground = cell_grounds[k];
			int kind = ground.a < 0.5 ? -1 : int(ground.a + 0.5) - 1;
			if (k == 4 || (kind == mine_kind && abs(ground.a - mine.a) < 0.01
					&& all(lessThan(abs(srgb_in(ground.rgb) - mine_rgb), vec3(0.002))))) {
				same |= 1 << k;
			}
		}
	}
	if (rect_count > 0) {
		vec4 mine = rect_grounds[0];
		vec3 mine_rgb = srgb_in(mine.rgb);
		int mine_kind = mine.a < 0.5 ? -1 : int(mine.a + 0.5) - 1;
		for (int k = 0; k < min(rect_count, 16); k++) {
			vec4 ground = rect_grounds[k];
			int kind = ground.a < 0.5 ? -1 : int(ground.a + 0.5) - 1;
			if (k == 0 || (kind == mine_kind && abs(ground.a - mine.a) < 0.01
					&& all(lessThan(abs(srgb_in(ground.rgb) - mine_rgb), vec3(0.002))))) {
				same |= 1 << (9 + k);
			}
		}
	}
	same_grounds = same;
#ifndef LAND_FLOOR
	sea_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
#endif
}
// The stones the room's floor is laid in, for its parallax (street_at in fragment()): a street of flags or setts, tiles, marble,
// broken paving (built_floor(), land()), else a paved road's setts (road_styles); `scale` what the point is multiplied by for them.
// Whether the room's floor is itself a street laid in stone (flags, setts, tiles, marble, broken paving, a people's paving): a paved
// road through it draws nothing over it, the floor is the street (FEAT.248 roads-3, the user 2026-11-18: "two types of paved road,
// one layered above the other" -- a ribbon of setts over a flagged street). The bake gives the land's way there the floor's stone too
// (bake/road_surfaces.py street_look()).
bool floor_is_street() {
	return terrain_type == 3 && (culture_floor != 0 || floor_kind == 0 || floor_kind == 4 || floor_kind == 5 || floor_kind == 6 || floor_kind == 9);
}
int street_lay(out float scale, out vec3 wear) {
	scale = 1.0;
	wear = STREET_WEAR;
	if (terrain_type == 3 && culture_floor == 0) {
		if (floor_kind == 0) {
			return ROAD_STONES_STREET_FLAGS;
		} else if (floor_kind == 4) {
			return ROAD_STONES_COBBLES;
		} else if (floor_kind == 5 || floor_kind == 6) {
			scale = floor_kind == 5 ? 1.8 : 0.8;
			wear = TILE_WEAR;
			return ROAD_STONES_FLAGS;
		} else if (floor_kind == 9) {
			wear = BROKEN_WEAR;
			return ROAD_STONES_STREET_FLAGS;
		}
	}
	return !floor_is_street() && any(greaterThan(road_styles, vec4(2.5))) && road_widths != vec4(0.0) ? road_cobbles_lay() : ROAD_STONES_NONE;
}
vec3 road_material_weights(float style, vec3 bed) {
	if (style > 2.5) {
		return floor_is_street() ? bed : vec3(0.0, 0.0, 1.0);
	}
	return style > 1.5 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
}

vec3 floor_material_weights() {
	if (terrain_type != 3 || culture_floor != 0) {
		return vec3(0.0);
	}
	if (floor_kind == 2) {
		return vec3(1.0, 0.0, 0.0);
	}
	if (floor_kind == 8 || floor_kind == 10) {
		return vec3(0.0, 1.0, 0.0);
	}
	return vec3(0.0, 0.0, (floor_kind == 0 || floor_kind == 4 || floor_kind == 9) ? 1.0 : 0.0);
}

#if defined(LAND_FLOOR) && CURRENT_RENDERER != RENDERER_COMPATIBILITY
#define ROOM_GRAIN
uniform bool floor_grain_on = false;
uniform sampler2DArray gs_albedo_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2DArray gs_normal_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec4 earth_sample;
uniform vec4 yard_sample = vec4(0.0);
uniform vec4 gravel_sample;
uniform vec4 stone_sample;
uniform vec4 rock_sample;

void floor_picture(vec2 at, vec2 dx, vec2 dy, vec4 picture, float tile, float amount, inout vec3 colour, inout vec2 detail) {
	if (amount > 0.001) {
		vec3 coord = vec3(at / tile, picture.w);
		vec4 grain = textureGrad(gs_albedo_map, coord, dx / tile, dy / tile);
		vec3 packed_normal = textureGrad(gs_normal_map, coord, dx / tile, dy / tile).rgb;
		vec3 ratio = grain.rgb / picture.rgb;
		float value = dot(ratio, vec3(0.299, 0.587, 0.114));
		vec3 pigment = mix(vec3(value), ratio, 0.32);
		pigment *= mix(0.68, 1.03, packed_normal.b);
		colour *= mix(vec3(1.0), clamp(pigment, vec3(0.35), vec3(1.65)), amount);
		detail += (packed_normal.rg * 2.0 - 1.0) * vec2(1.0, -1.0) * amount;
	}
}
#endif

#ifdef LAND_FLOOR
float kerb_foot(int side, float along, vec2 extent) {
	float foot = body_pick4(wall_feet, side);
	if (foot <= 0.0 || street_widths.y <= 0.0 || side % 2 != int(street_widths.w)) return foot;
	float t = min(abs(along) / (side % 2 == 0 ? extent.y : extent.x), 1.0);
	float end = along < 0.0 ? street_widths.x : street_widths.z;
	float open_end = max(street_widths.y * 0.5, (side % 2 == 0 ? extent.x : extent.y) - 1.79);
	float edge = end > 0.0 ? mix(street_widths.y, end, t) * 0.5 : mix(street_widths.y * 0.5, open_end, smoothstep(0.0, 1.0, t));
	return foot - (edge - street_widths.y * 0.5);
}
vec3 trodden(vec2 point, vec4 broad, vec4 tufts) {
	vec2 extent = 8.0 * room_scale;
	vec4 depths = vec4(extent + point, extent - point);
	float fine = tufts.a - 0.5;
	float drift = tufts.r - 0.5;
	float reach = 0.5 + 2.6 * smoothstep(0.28, 0.68, broad.a * 0.3 + tufts.r * 0.7);
	float apron_reach = 1.4 + 3.6 * smoothstep(0.30, 0.66, broad.r * 0.45 + tufts.r * 0.55);
	float dirt = 0.0;
	float trail = 0.0;
	float apron = 0.0;
	for (int side = 0; side < 4; side++) {
		vec4 runs = wall_runs[side];
		float depth = body_pick4(depths, side);
		float width = body_pick4(entry_half_widths, side);
		bool stands = runs.y > runs.x;
		if (depth > 8.5 || !(stands || width > 0.0)) continue;
		float along = side % 2 == 0 ? point.y : point.x;
		float outside = min(max(runs.x - along, along - runs.y), runs.w > runs.z ? max(runs.z - along, along - runs.w) : 1e4);
		float foot = stands ? 1.0 - smoothstep(-0.9, 0.3, outside + drift * 2.4) : 0.0;
		float kerb = kerb_foot(side, along, extent);
		if (stands) {
			float beside = 1.0 - smoothstep(-1.8, 0.8, outside + drift * 2.0);
			apron = max(apron, beside * (1.0 - smoothstep(0.0, 1.0, (depth - kerb + fine * 1.6) / apron_reach)));
		}
		float inside = (side % 2 == 0 ? extent.y : extent.x) - abs(along);
		if (width != 0.0) {
			float across = abs(along - body_pick4(entry_centres, side));
			foot *= smoothstep(abs(width) - 0.2, abs(width) + 0.5, across + drift * 0.8);
			if (width > 0.0) {
				float fan = 1.15 - max(across / (width + 0.2 + 0.42 * depth), depth / 6.5) + drift + fine * 0.3;
				trail = max(trail, smoothstep(0.12, 0.75, fan) * (1.0 - smoothstep(5.5, 8.5, depth)) * mix(1.0, smoothstep(0.0, 1.2, inside - tufts.r), smoothstep(0.0, 1.0, depth)));
			}
		}
		dirt = max(dirt, foot * (1.0 - smoothstep(0.0, 1.0, (depth - kerb + fine * 0.6) / reach)));
	}
	return vec3(dirt, trail, apron);
}
#endif

void fragment() {
	// In room units from the room's middle, whatever it is stretched over.
	vec2 real = local_point * room_scale;
	vec2 p = map_origin + real;
	// Towards a side the land lies across, the ground gives way to the land, which is drawn on in
	// under it, along the line both read (edge_reach()). In a room of water its bank begins there.
	// A footprint's ground (land_round) gives way along the footprint's broader line (footprint_reach()), as the land
	// draws it into the footprint's hole.
	float wander = land_sides == vec4(0.0) ? 0.0 : land_round > 0.0 ? footprint_reach(p) : edge_reach(p);
	// How far the point is from the land across the sides, in room units: from the side, and round the end of a
	// stretch of it the land lies across (land_spans), as the land reaches round the corner of its texels
	// (world_terrain.gdshader). The floor gives way where it is nearer than the line; a road on it, only near
	// the side, so it frays into the land rather than ending in a ruled line, and does not vanish.
	float to_land = 1e4;
	if (land_sides != vec4(0.0)) {
		// In room units from the side: the land draws the same line in them (world_terrain.gdshader), whatever the
		// room is stretched over.
		vec2 from_west_north = (local_point + 8.0) * room_scale;
		vec2 from_east_south = (8.0 - local_point) * room_scale;
		vec4 from_side = vec4(from_west_north.x, from_west_north.y, from_east_south.x, from_east_south.y);
		for (int side = 0; side < 4; side++) {
			if (body_pick4(land_sides, side) > 0.5) {
				to_land = min(to_land, length(vec2(body_pick4(from_side, side), land_past(side, local_point))));
			}
		}
		// A footprint's ground rounds off a corner between two sides the land lies across (land_round), as the land
		// does round the corner texel of a footprint's hole (world_terrain.gdshader), LocalSpaceRoot.from_land().
		if (land_round > 0.0) {
			for (int k = 0; k < 4; k++) {
				int sx = (k == 1 || k == 2) ? 2 : 0;
				int sy = k < 2 ? 1 : 3;
				// Only inside the corner's square: past it the sides' own distances hold.
				if (body_pick4(land_sides, sx) > 0.5 && body_pick4(land_sides, sy) > 0.5 && body_pick4(from_side, sx) < land_round && body_pick4(from_side, sy) < land_round) {
					vec2 inside = vec2(land_round) - vec2(body_pick4(from_side, sx), body_pick4(from_side, sy));
					to_land = min(to_land, land_round - length(inside));
				}
			}
		}
		if (to_land < wander * ROAD_FRAY) {
			discard;
		}
	}
	// How much ground one pixel covers here, for the road's grain to give way to its mean.
	float pixel = max(length(fwidth(p)), 0.0005);
	bool river = OWN_RIVER;
	// A street's stones (street_stones()): the point they are drawn at, moved by the parallax near the camera behind Graphics > Fine
	// ground (road_stones_march(), as the land's paving), and their relief for the normal (street_relief, set by land() and
	// built_floor()). The lay marched is the room's own floor's, else a paved road's setts across it.
	vec2 street_at = p;
	vec3 street_relief = vec3(0.0, 0.0, 0.6);
	{
		float scale = 1.0;
		vec3 wear = STREET_WEAR;
		int lay = street_lay(scale, wear);
		if (ground_fine && lay != ROAD_STONES_NONE) {
			vec3 eye = CAMERA_POSITION_WORLD - (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
			int steps = road_stones_parallax_steps(length(eye));
			if (steps > 0) {
				street_at = road_stones_march(p * scale, lay, wear, pixel * scale, normalize(eye), steps) / scale;
			}
		}
	}
	// Where the grounds of the rooms round it blend into the room's own (GroundEdges.cell_grounds()): the
	// point bent for the lines between them (ground_warp()), and how far it lies into the water round the
	// room, where there is any (water_field()). A marsh is the wetter the nearer open water is. A street's paving blends
	// too (GroundEdges.blend_kind(), L3b), where nothing is built along its side (cell_grounds() leaves those out).
	bool blending = cell_blend && terrain_type != 7;
	// Where the point stands on the grid the grounds round the room are laid on.
	vec2 grid_point = world_grid ? real + grid_shift : local_point;
	// In a room of land -- not water, whose shore the warp bends, nor shallows, whose soak it does -- the warp and the land's
	// blend are worked out only where a ground other than the room's own can reach the point (cells_reach()); elsewhere
	// land_blend() would give the room's own ground.
	bool blend_here = blending;
	if (blending && !river && terrain_type != 5) {
		float soft = max(0.38, 0.3 + pixel * 1.5);
		blend_here = rect_count > 0 ? rects_reach(real, soft) : cells_reach(grid_point, soft);
	}
	vec2 warp = blend_here ? ground_warp(p) : vec2(0.0);
	float into_water = -100.0;
	float straight = 100.0;
	float soak = 0.0;
	if (blend_here && water_near) {
		straight = water_field(grid_point);
		into_water = water_field(grid_point + warp * SHORE_WARP * smoothstep(0.0, SHORE_EASE, abs(straight)));
		soak = smoothstep(-2.0, 1.8, into_water + (road_noise(p * 0.16 + 7.0) - 0.5) * 2.4);
	}
	vec4 broad = vec4(0.5);
	vec4 tufts = vec4(0.5);
	bool wearing = blend_here || terrain_type == 0 || terrain_type == 3;
#ifdef LAND_FLOOR
	wearing = wearing || has_frontage;
#endif
	if (weathered && wearing) {
		worn_fields(p, pixel, broad, tufts);
	}
	float wear = smoothstep(wander, wander + LAND_FADE, to_land);
	vec2 flow = water_flow_at(local_point, flow_north, flow_south);
	float pace = length(flow);
	vec2 along = pace > 0.001 ? flow / pace : vec2(0.0, 1.0);
	// Still water -- a lake, a marsh, water nothing says runs anywhere -- has no seams of current.
	float still = 1.0 - smoothstep(0.12, 0.6, pace);
	// How the pace shows (TODO Y.9: the readings' current is the room's pace, WaterFlow.give_paces()): slow and still water
	// lies calmer, smoother and more like a mirror; swift water past a river's own pace (WaterFlow.PACE, WATER 1.0) shows
	// more seams of current and breaks into flecks of white, far short of the white water of rapids.
	float calm = 1.0 - smoothstep(0.25, 0.9, pace);
#ifndef LAND_FLOOR
	float swift = smoothstep(1.05, 1.8, pace);
#endif
	// The room's own ground, in the colour it is given with the others where it blends into them, so that it
	// matches theirs exactly. A room of water's own is the turf of a bank no ground that blends is across: a
	// quay, a wall, a room under a roof.
	vec3 own_colour = own_srgb;
	float own_wet = 0.0;
	vec3 ripple = vec3(0.5, 0.0, 0.0);
	float lines = 0.0;
	// The channel of a stream at the point, before a marsh takes it (stream_channel()), for the shallows drawn here:
	// the room's own, or in a river's room the channels of the shallows across its sides run on into it.
	float channel = 0.0;
#ifndef LAND_FLOOR
	// In a river's room, the sides across which a stream runs on into it (1 each), how far inside the channels it opens
	// out of the point is (stream_margin(), 100 where none), and how much the river's own water shows there, none at
	// such a side.
	vec4 streams = vec4(0.0);
	float funnel = 100.0;
	float stream_fade = 1.0;
	// And how much of a marsh the shallows across each such side are; and whether the room is on a river's course
	// (course), its channel then bounding the water in place of the funnel.
	vec4 stream_shares = vec4(0.0);
#endif
	bool on_course = river && course != vec4(0.0) && blending && !world_grid && rect_count == 0;
#ifndef LAND_FLOOR
	// A pond of shallows alone (pool): how far inside its water the point lies, for the wet earth round it.
	float pond = -100.0;
#endif
	vec3 own = own_colour;
	int own_kind = -1;
#ifndef LAND_FLOOR
	if (OWN_SHALLOWS) {
		// The shallows: more ground than water. A marsh, the water standing in pools among the tussocks, or
		// a stream running through in a channel from each side with water across it to the middle,
		// meandering between, over a bed of silt and pebbles the water barely covers.
		int first = -1;
		int second = -1;
		int crossed = 0;
		for (int side = 0; side < 4; side++) {
			if (body_pick4(water_edges, side) <= 0.5) continue;
			crossed++;
			if (first < 0) {
				first = side;
			} else {
				second = side;
			}
		}
		if (crossed == 2 && (second - first) % 2 == 1) {
			// Turning from one side to the next round, the stream bends along an arc about the corner between them as a
			// river's course does (course_turn()), leaving each side where the stream's channel from the next room reaches
			// it and at its slope, its width going over from the one side's to the other's: two straight channels meeting at
			// the middle made a right angle, and a mountain stream a staircase (the Rushing Rivulet, 16275, 2026-09-30).
			// How far round the bend, 0 at the first side and 1 at the second, as course_turn() reads it: each side's width
			// is the channel's there, as the next room draws it.
			vec2 round_about = local_point - side_middle(first) - side_middle(second);
			float round_on = clamp(atan(dot(round_about, -side_middle(first) / 8.0), dot(round_about, -side_middle(second) / 8.0)), 0.0, 1.5708) / 1.5708;
			float half_width = mix(stream_half_width(p, body_pick4(edge_kinds, first), marsh), stream_half_width(p, body_pick4(edge_kinds, second), marsh), round_on);
			vec2 turn = course_turn(local_point, p, first, second, true, true);
			// A little wider round the outside of the bend and narrower on the inside, as a river's (TURN_WIDEN, TURN_NARROW).
			half_width += turn.y * (turn.x > 0.0 ? STREAM_TURN_WIDEN : -STREAM_TURN_NARROW);
			channel = 1.0 - smoothstep(-0.45, 0.35, abs(turn.x) - half_width);
		} else {
			for (int side = 0; side < 4; side++) {
				if (body_pick4(water_edges, side) <= 0.5) continue;
				channel = max(channel, stream_channel(local_point, p, side, body_pick4(edge_kinds, side), marsh));
			}
			// A small pool where the channels meet; a pond where none leaves. In a marsh the water finds no
			// channel of its own, and stands in its pools: a channel from each wet side to the middle of every
			// room drew the rooms' grid across the Midgewater Marshes in lines.
			channel = max(channel, 1.0 - smoothstep(1.4, 2.4, length(local_point) + (noise(p * 0.5) - 0.5) * 1.5));
		}
		// A pond alone among the land (pool): the pool or the run its words give it, as a room of open water draws them.
		if (pool.x > 0.5) {
			pond = pool_margin(local_point, p);
			channel = max(channel, 1.0 - smoothstep(-0.45, 0.35, -pond));
		}
		own_kind = 5;
	} else if (river) {
		own = mix(vec3(0.25, 0.29, 0.20), vec3(0.33, 0.35, 0.27), noise(p * 1.8));
		// The shallows across a side draw their stream's channel up to it, from its middle: in the bank the river
		// draws of them it runs on into the water. Where it is a stream's and not a marsh's, the river's water is
		// that channel at the side, widening into the river's whole width a few units in (stream_margin()), and the
		// river's own shore does not cross the side (water_field_through()); the stream's water turns into the
		// river's over STREAM_BLEND.
		if (blending && !world_grid && rect_count == 0) {
			for (int side = 0; side < 4; side++) {
				vec2 beyond = side == 0 ? vec2(-1.0, 0.0) : side == 1 ? vec2(0.0, -1.0) : side == 2 ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
				if (cell_kind(beyond) != 5) continue;
				float share = marsh_of(cell_grounds[int(beyond.y + 1.0) * 3 + int(beyond.x + 1.0)].a);
				vec2 over_side = local_point - beyond * 16.0;
				channel = max(channel, stream_channel(over_side, p, (side + 2) % 4, 2.0, share) * (1.0 - smoothstep(0.3, 0.9, share)));
				// Only a stream the river runs on into, with banks either side of its course rather than more water or
				// shallows: beside a river running past, or turning, or a lake among shallows, the channel narrowing the
				// water near that side would cut off the water coming in across the next side.
				vec2 left = vec2(-beyond.y, beyond.x);
				int left_kind = cell_kind(left);
				int right_kind = cell_kind(-left);
				// On a course every stream it crosses runs on into it, where it turns as well (course_reach()).
				if (1.0 - smoothstep(0.3, 0.9, share) < 0.5 || (!on_course && (water_kind(left_kind) || water_kind(right_kind)
						|| left_kind == 5 || right_kind == 5))) continue;
				streams = body_set4(streams, side, 1.0);
				stream_shares = body_set4(stream_shares, side, share);
				funnel = min(funnel, stream_margin(over_side, p, (side + 2) % 4, 2.0, share));
				float from_side = side == 0 ? local_point.x + 8.0 : side == 1 ? local_point.y + 8.0 : side == 2 ? 8.0 - local_point.x : 8.0 - local_point.y;
				stream_fade *= smoothstep(0.0, STREAM_BLEND, from_side);
			}
		}
	} else if (terrain_type == 7) {
		// The bottom of the water: silt and sand, stones and waterweed, under the light the surface
		// throws down, moving over everything.
		vec3 silt = mix(vec3(0.22, 0.22, 0.18), vec3(0.30, 0.29, 0.23), noise(p * 0.5) * 0.7 + noise(p * 2.1) * 0.3);
		float weed = smoothstep(0.58, 0.72, noise(p * 0.7 + 4.0) * 0.7 + noise(p * 2.9) * 0.3);
		silt = mix(silt, vec3(0.13, 0.17, 0.11), weed * 0.7);
		vec3 stones = road_stones(p, 0.55, 0.22, pixel);
		silt = mix(silt, mix(vec3(0.24, 0.24, 0.22), vec3(0.34, 0.33, 0.30), stones.z) * (0.8 + stones.y * 0.3), stones.x * 0.85);
		vec2 drift = flow * 0.4 + vec2(0.35, 0.21);
		float c1 = 1.0 - abs(noise(p * 0.9 + drift * TIME) * 2.0 - 1.0);
		float c2 = 1.0 - abs(noise(p * 1.3 - vec2(drift.y, -drift.x) * TIME + 7.0) * 2.0 - 1.0);
		float light = pow(c1, 9.0) * 0.6 + pow(c2, 9.0) * 0.45;
		// A floor built under the water (floor_kind, MAPEDIT.6: a sunken ship's planked hold): the floor under a skin of
		// the silt and weed.
		if (floor_kind > 0) {
			vec3 under_relief;
			silt = mix(built_floor(p, p, own_colour, pixel, under_relief) * vec3(0.62, 0.70, 0.62), silt, 0.25 + weed * 0.35);
		}
		own = silt * vec3(0.78, 0.92, 0.94) * (1.0 + light * caustics * 0.55);
	} else
#endif
	if (terrain_type == 3 && floor_is_built()) {
		own = built_floor(p, street_at, own_colour, pixel, street_relief);
		if (weathered && culture_floor == 0 && (floor_kind == 2 || floor_kind == 8 || floor_kind == 10)) {
			own = worn_ground(own, floor_kind == 2 ? 8 : 9, broad, tufts, wear);
		}
	} else {
		own_kind = terrain_type;
	}
	vec3 bed_weights = floor_material_weights();
	vec3 ground;
	// How much of the point is open water, how much of the land here is marsh, and how much is rocky ground.
	float pooled;
#ifndef LAND_FLOOR
	float marshy = OWN_SHALLOWS ? 1.0 : 0.0;
#endif
	float rocky;
	// A river's shore: how far inside the open water the point lies, from the nearest shore of each kind --
	// a side kept straight, with no ground that blends across it (a quay, a wall, a room under a roof); a
	// side the land between the rooms lies across, where the land's own line is the top of a strip of mud;
	// and the grounds round the room, whose land reaches in past the cells' bent line (water_field()) before
	// the mud. One distance, the same across every side the water runs on across, so the water's depth has
	// no edges of its own: a river's rooms drew their shallows each from its own sides, and every room of it
	// beside a marsh was a square with a pale frame.
	float margin = 100.0;
#ifndef LAND_FLOOR
	float wobble = river ? noise(p * 0.28) : 0.0;
	if (river) {
		for (int side = 0; side < 4; side++) {
			float distance = side == 0 ? local_point.x + 8.0 : side == 1 ? local_point.y + 8.0 : side == 2 ? 8.0 - local_point.x : 8.0 - local_point.y;
			vec2 beyond = side == 0 ? vec2(-1.0, 0.0) : side == 1 ? vec2(0.0, -1.0) : side == 2 ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
			if (body_pick4(land_sides, side) > 0.5) {
				// From the stretches of the side the land lies across and round their ends (land_spans), as the floor
				// gives way to the land: a corner the land meets only on the diagonal takes a bank round it, which runs
				// on into the banks of the rooms beside it (FIX.19). It was the whole side, and such a corner none.
				float past = land_past(side, local_point) / (side % 2 == 0 ? room_scale.y : room_scale.x);
				margin = min(margin, length(vec2(distance, past)) - wander - (0.55 + wobble * 0.6));
			} else if (body_pick4(water_edges, side) <= 0.5 && !(blending && cell_kind(beyond) >= 0)) {
				margin = min(margin, distance - (0.65 + wobble * 1.35));
			}
		}
		for (int k = 0; k < 4; k++) {
			if (body_pick4(quay_corners, k) > 0.5) {
				vec2 corner = vec2(k == 0 || k == 3 ? -8.0 : 8.0, k < 2 ? -8.0 : 8.0);
				margin = min(margin, length(local_point - corner) - (0.65 + wobble * 1.35));
			}
		}
	}
	// The shore, worked out before the land's blend below, which the water's reach decides on: it was after it, and where
	// only a stream's funnel bounded the water the bank was drawn as the river room's own turf.
	if (river && blending) {
		marshy = marsh_near(grid_point + warp * SHORE_WARP);
		// Across a side a stream runs on into the river from, its channel bounds the water (funnel), not the shore.
		// Bent as the plain field says (not counting the streams, which only the room beside such a side counts).
		vec2 bent = grid_point + warp * SHORE_WARP * smoothstep(0.0, SHORE_EASE, abs(straight));
		float shore = streams != vec4(0.0) ? water_field_through(bent, streams) : into_water;
		// The shore follows the water round the room smoothed (water_shore()), and keeps a bank's width off every cell of
		// land (`shore`, BANK_LEAST), turning round a curve where the two cross: the land's cell next to the water on the
		// diagonal alone, the end of a spit. It was that bank's width off the nearest cell of land alone, which runs
		// straight along each cell's side and turns square round each cell's corner: the Anduin, the Festering Lake, the
		// Withywindle, the Graceful Bend in the River were drawn in steps of whole cells ("way too square rocks and edges",
		// the user, 2026-09-30).
		// A room stretched over cells of its own keeps the bank's width off the nearest cell alone: the smoothing assumes
		// the cells' grid, which a room on the world's cells, or of one whole cell, has (grid_point).
		float shore_margin = shore - mix(1.65 + wobble * 1.35, BANK_LEAST + wobble * 0.5, marshy);
		if (world_grid || room_scale == vec2(1.0)) {
			float keep_off = shore - mix(1.65 + wobble * 0.5, BANK_LEAST + wobble * 0.3, marshy);
			shore_margin = smooth_min(water_shore(bent, streams) - mix(0.15 + wobble * 1.35, 0.1 + wobble * 0.5, marshy), keep_off, SHORE_ROUND);
		}
		if (pool.x > 0.5) {
			// A room of water alone: its pool or its creek's run (pool_margin()).
			margin = min(margin, pool_margin(local_point, p));
		} else if (!on_course) {
			margin = min(margin, shore_margin);
		}
		if (on_course) {
			// On a river's course (course): a channel from the middle of each side it crosses, of a width read off the map's
			// point (RIVER_NARROW, RIVER_WIDE), narrower as rapids, narrowing to a stream's width where one runs in
			// (COURSE_TAPER); an arc where it turns (course_turn()); a pool where it ends. Across a side into a lake, a wide
			// river or the sea it opens out into the water there as the funnel does, the shore that room draws at their
			// side, fading as the square of the way in. Against a marsh it stops short of the side, as the shore did; the
			// shore bounds it nowhere else: the course keeps clear of the land on its own, and the shore, cutting in where
			// it swung near a side, drew the bank in knobs.
			float rapids_here = 0.0;
			water_blend(grid_point + warp, ground_color.rgb, rapids_here);
			float half_width = mix(RIVER_NARROW, RIVER_WIDE, noise(p * 0.07 + 31.0)) * mix(1.0, RAPIDS_NARROW, rapids_here);
			vec4 from_side = vec4(local_point.x + 8.0, local_point.y + 8.0, 8.0 - local_point.x, 8.0 - local_point.y);
			int first = -1;
			int second = -1;
			int crossed = 0;
			for (int side = 0; side < 4; side++) {
				if (body_pick4(course, side) < 0.5) continue;
				crossed++;
				if (first < 0) {
					first = side;
				} else if (second < 0) {
					second = side;
				}
				if (body_pick4(streams, side) > 0.5) {
					half_width = mix(stream_half_width(p, 2.0, body_pick4(stream_shares, side)), half_width, smoothstep(0.0, COURSE_TAPER, body_pick4(from_side, side)));
				} else if (cell_kind(side_middle(side) / 8.0) == 5) {
					// Into a marsh it narrows, and ends short of the side (below) in a round end among its pools.
					half_width = mix(MARSH_END, half_width, smoothstep(0.0, COURSE_TAPER, body_pick4(from_side, side)));
				}
			}
			float reach = -100.0;
			if (crossed == 2 && (second - first) % 2 == 1) {
				vec2 turn = course_turn(local_point, p, first, second, body_pick4(streams, first) > 0.5, body_pick4(streams, second) > 0.5);
				reach = half_width + turn.y * (turn.x > 0.0 ? TURN_WIDEN : -TURN_NARROW) - abs(turn.x);
			} else {
				for (int side = 0; side < 4; side++) {
					if (body_pick4(course, side) > 0.5) {
						reach = max(reach, half_width - course_arm(local_point, p, side, body_pick4(streams, side) > 0.5));
					}
				}
				if (crossed == 1) {
					reach = max(reach, half_width + 1.0 - length(local_point));
				}
			}
			// The stream's water drawn in the bank (land_blend()) is the channel's, which runs on into the river's water.
			if (streams != vec4(0.0)) {
				channel = 1.0 - smoothstep(-0.45, 0.35, -reach);
			}
			for (int side = 0; side < 4; side++) {
				vec2 beyond = side == 0 ? vec2(-1.0, 0.0) : side == 1 ? vec2(0.0, -1.0) : side == 2 ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
				if (body_pick4(course, side) > 1.5 && water_kind(cell_kind(beyond))) {
					// Into wide water the course opens out to the shore that water draws at their side, giving way to its own
					// channel over MOUTH_REACH, rounded where the two meet (smooth_max(), none at the side itself, where the room
					// across draws that shore alone). It gave way as the square of the way in, its whole width gone 4 units in,
					// a step at the mouth.
					float mouth = shore_margin - MOUTH_FADE * smoothstep(0.0, MOUTH_REACH, body_pick4(from_side, side));
					reach = smooth_max(reach, mouth, 0.001 + 1.5 * smoothstep(0.0, 3.0, body_pick4(from_side, side)));
				} else if (body_pick4(course, side) > 1.5 && cell_kind(beyond) == 5 && body_pick4(streams, side) < 0.5) {
					// Rounded where it meets the line it stops at: cut straight, a river ended in a ruled edge.
					float cut = body_pick4(from_side, side) - mix(1.65 + wobble * 1.35, BANK_LEAST + wobble * 0.5, marshy);
					float soften = max(2.0 - abs(reach - cut), 0.0) * 0.5;
					reach = min(reach, cut) - soften * soften * 0.5;
				}
			}
			margin = min(margin, reach);
		} else {
			margin = min(margin, funnel);
		}
	}
	// A room of water whose ground does not blend -- under the Old Forest's canopy, or with nothing round it that blends --
	// has no grounds round it to bend its shore by, but the shore still turns round the natural land beside it
	// (land_cells), as the rooms round it that blend draw it. It stood a set width off each such side, straight.
	if (river && !blending && land_cells != 0 && !world_grid && room_scale == vec2(1.0)) {
		margin = min(margin, water_shore(local_point, vec4(0.0)) - (0.15 + wobble * 1.35));
	}
#endif
	// Deep in a river no land is near, and its blend is not worked out.
	ground = land_blend(p, street_at, blend_here && (!river || margin < 0.2 || into_water < 3.4), (rect_count > 0 ? real : grid_point) + warp,
		rect_count > 0, own_kind, own_colour, own, own_wet, soak, channel, flow, along, still, ripple, lines, pixel, broad, tufts, wear,
		street_relief, bed_weights, pooled, rocky);
	// A stream's shallows are the land round them (stream_ground()), with the stream's channel over it, as is the channel
	// run on into a river's room across a side: the same water on both sides of it.
#ifndef LAND_FLOOR
	bool own_stream = OWN_SHALLOWS && marsh <= STREAM_SHARE && blending;
	if (own_stream || (river && blending && channel > 0.001)) {
		float stream_wet = smoothstep(0.38, 0.62, channel);
		ground = mix(ground, ground * vec3(0.62, 0.58, 0.5), smoothstep(-1.8, -0.2, pond) * 0.55);
		float bed_cover = own_stream && OWN_BED && floor_kind == 10 ? smoothstep(0.06, 0.62, channel) : stream_wet;
		if (bed_cover > 0.001) {
			if (river) {
				ripple = flowing(p, flow, 1.3, 1.8, TIME);
				lines = streaks(p, flow, along, TIME) * (1.0 - still);
			}
			ground = mix(ground, stream_sheet(p, ripple, lines, own_stream ? marsh : 0.0, channel, stream_wet, pixel), bed_cover);
			pooled = max(pooled, stream_wet);
		}
		if (own_stream) {
			own_wet = stream_wet;
		}
	}
#endif
	// The normal the land is lit by: the floor's, and on a river's bank the slope of the land across it
	// going on down to the water, fading out over a few units, so the light runs on across the side. The bank is
	// as steep as that slope, and shaded as that ground is at the side (bank_shades), for its bare earth, its
	// broken stone and its paler tops: the river's floor is level, and its bank was drawn as level turf against
	// the bare slope across, a straight change of shade along every side (the wood north of 270).
	vec3 land_normal = NORMAL;
	float slope_here = slope;
	float relief_here = relief;
	// A room of shallows so lit too (bank_lit), from the land across it only.
	if ((river || bank_lit) && blending) {
		vec4 from_side = vec4(local_point.x + 8.0, local_point.y + 8.0, 8.0 - local_point.x, 8.0 - local_point.y);
		// Which sides have a bank: land or shallows across them; for shallows, land.
		vec4 banked = vec4(0.0);
		for (int side = 0; side < 4; side++) {
			vec2 beyond = side == 0 ? vec2(-1.0, 0.0) : side == 1 ? vec2(0.0, -1.0) : side == 2 ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
			int across = cell_kind(beyond);
			banked = body_set4(banked, side, across >= 0 && !water_kind(across) && (river || across != 5) ? 1.0 : 0.0);
		}
		// How much each bank has the point: all of it along its own side, fading over a few units into the water,
		// and none along the next side's bank, where that bank has it all. Summed as they stood, the slope of the
		// field west of a river's room tilted the bank it drew of the ford north of it, up to the ford's side, and
		// lit it steep and bare beside the ford's level ground.
		vec4 fade = (vec4(1.0) - smoothstep(vec4(0.0), vec4(3.2), from_side)) * banked;
		// On a river's course the bank is wider than that, the whole outer side of a bend: it keeps the slope everywhere
		// out of the water, which fades in at the waterline, or the slope ended in a crease in the middle of the bank.
		if (on_course) {
			fade = max(fade, vec4(1.0 - smoothstep(-1.5, 0.5, margin)) * banked);
		}
		vec4 share = fade;
		for (int side = 0; side < 4; side++) {
			for (int turn = 1; turn < 4; turn += 2) {
				int next = (side + turn) % 4;
				if (body_pick4(banked, next) > 0.5) {
					share = body_set4(share, side, body_pick4(share, side) * body_pick4(from_side, next) / max(body_pick4(from_side, next) + body_pick4(from_side, side), 0.0001));
				}
			}
		}
		vec4 rising = vec4(0.0);
		float shaded = 0.0;
		float taken = 0.0;
		for (int side = 0; side < 4; side++) {
			if (body_pick4(share, side) <= 0.0) continue;
			rising = body_set4(rising, side, bank_along(side, local_point, bank_slopes, bank_slope_ends[0], bank_slope_ends[1]) * body_pick4(share, side));
			shaded += bank_along(side, local_point, bank_shades, bank_shade_ends[0], bank_shade_ends[1]) * body_pick4(share, side);
			taken += body_pick4(share, side);
		}
		if (taken > 0.0) {
			relief_here = mix(relief, shaded / taken, min(taken, 1.0));
			vec3 tilted = normalize(vec3(rising.x - rising.z, 1.0, rising.y - rising.w));
			land_normal = normalize(mix(NORMAL, normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(tilted, 0.0))).xyz), min(taken, 1.0)));
			slope_here = max(slope, 1.0 - tilted.y);
		}
	}
	if (terrain_type <= 2 || OWN_SHALLOWS || river) {
		// On shaped ground the turf gives way to bare earth and stone where the slope is steep,
		// and the tops are a shade paler and drier than the hollows, which is most of what makes
		// a rise read as a hill from above. Kept earthy and dark (sRGB, as every colour here). Rocky ground
		// is broken stone there, wherever it is drawn.
		float steep = slope_here > 0.01 ? smoothstep(0.07, 0.36, slope_here + (noise(p * 0.9) - 0.5) * 0.12) : 0.0;
		vec3 bare = steep > 0.0 ? mix(vec3(0.115, 0.100, 0.078), vec3(0.150, 0.142, 0.122), noise(p * 1.6)) : vec3(0.0);
		ground = mix(ground, mix(bare, ground * 0.9, rocky), steep * 0.4);
		ground *= 1.0 + clamp(relief_here, 0.0, 4.0) * 0.05;
		ground = mix(ground, ground * vec3(1.03, 1.0, 0.94), smoothstep(0.8, 2.6, relief_here) * 0.5);
		// Hill shading, as on a map: slopes facing the north-west a shade lighter and those facing
		// away a shade darker, so that a rise reads from above even under a noon sun, when the
		// sun alone leaves hill country looking flat. Nothing changes on level ground.
		// The land's own shade (slope_light.gdshaderinc), so that the slope runs on into the land beside the room
		// at one shade (the review of 2026-09-30, T6).
		vec3 world_normal = normalize((INV_VIEW_MATRIX * vec4(land_normal, 0.0)).xyz);
		ground *= slope_light(world_normal);
	}
	// Water. How much of this point is the open surface of water -- a river, a marsh's pools, a stream's
	// channel -- the slope of that surface for its normal, and how much of it is foam: all nothing on land.
	float water_cover = terrain_type == 7 ? 0.0 : pooled;
	vec2 water_slope = vec2(0.0);
	float foam = 0.0;
	float icing = cover_icing(cover.z);
	// How much of the water here is the world's sea (open_sea, sea_share()): none off the sea.
	float sea = 0.0;
#ifndef LAND_FLOOR
	if (river) {
		// A river, a lake, rapids. The bed shows through near a bank and the water darkens over the
		// deep, rather than brightening in the shallows: that gave a lagoon, which no river in Eriador is.
		// Its colour and how much of it is white water run on across its sides with the water round it (water_blend()).
		float rapids = terrain_type == 6 ? 1.0 : 0.0;
		vec3 tint = blending ? water_blend(grid_point + warp, colour_srgb, rapids) : colour_srgb;
		vec3 swell = flowing(p, flow, 0.55, 2.6, TIME);
		vec3 chop = flowing(p + vec2(3.1, 8.7), flow * 1.25, 1.7, 1.5, TIME + 0.7);
		float clear = OWN_BED ? 1.0 : 0.0;
		float depth = smoothstep(0.0, mix(mix(3.4, 5.5, marshy), BED_CLEAR_REACH, clear), margin);
		vec3 bed = mix(vec3(0.25, 0.24, 0.185), vec3(0.32, 0.30, 0.235), noise(p * 0.62));
		if (OWN_BED) {
			bed = bed_floor(p, pixel);
		}
		vec3 deep = tint * vec3(0.50, 0.58, 0.61);
		vec3 shallow = mix(mix(bed, tint, mix(0.55, bed_tint(), clear)), peat_water(p, swell), marshy);
		if (open_sea > 0.5 || any(equal(sea_ring_a, vec4(1.0))) || any(equal(sea_ring_b, vec4(1.0)))) {
			sea = sea_share(real, p);
		}
		if (sea > 0.001) {
			// The world's sea, as world_terrain.gdshader draws it: its colour, its slow mottle drifting with the time,
			// and the land's grain over it, all read at the world position, so it runs on across the open side.
			vec3 sea_tone = srgb_in(sea_color) * mix(0.92, 1.06, sea_noise_at(sea_xz / 23.0 + vec2(0.0, TIME * 0.01)).r);
			sea_tone *= mix(0.94, 1.04, sea_noise_at(sea_xz / 3.1).a);
			// Its waves (water.gdshaderinc's sea_waves()): a calm swell and its caps, the same at every room of the sea, so
			// two rooms run on as one water; calmer and lighter than the deep sea where no room stands (world_terrain's),
			// which cannot be entered (FEAT.54).
			vec2 sea_wave = sea_waves(sea_xz, TIME, SEA_CALM);
			sea_tone = mix(sea_tone * sea_wave.x, SEA_CAP, sea_wave.y);
			deep = mix(deep, sea_tone, sea);
		}
		vec3 water = mix(shallow, deep, depth);
		// The swell lifts and drops the light a little: the troughs darker, the crests lighter. The sea's own mottle
		// does that for it.
		water *= mix(0.94 + (swell.x - 0.5) * 0.14 + (chop.x - 0.5) * 0.05, 1.0, sea);
		float seam = mix(0.15, 0.0, still) + 0.2 * swift;
		if (seam > 0.0 || rapids > 0.0) {
			lines = streaks(p, flow, along, TIME);
			foam = smoothstep(0.58 - 0.05 * swift, 0.7 - 0.03 * swift, lines) * seam;
			foam = max(foam, smoothstep(0.6, 0.72, lines + (chop.x - 0.5) * 0.3) * 0.4 * swift * (1.0 - rapids));
		}
		foam *= 1.0 - sea;
		if (rapids > 0.001) {
			// White water, torn into streaks along the current where it breaks over the stones, and
			// the standing waves across it. Round patches of it read as snow lying on the water.
			vec3 churn = flowing(p * 0.8 + vec2(11.0, 3.0), flow * 1.1, 0.9, 1.1, TIME);
			float torn = smoothstep(0.5, 0.62, lines + (churn.x - 0.5) * 0.35);
			float crest = smoothstep(0.6, 0.95, sin(dot(p, along) * 1.7 + churn.x * 6.0) * 0.5 + 0.5);
			foam = max(foam, torn * 0.8 * rapids);
			foam = max(foam, crest * smoothstep(0.4, 0.7, churn.x) * 0.55 * rapids);
		}
		// A line of foam where the water laps at a bank; none against a marsh, whose pools run into it.
		float lap = exp(-pow((margin - 0.35) * 3.0, 2.0)) * (0.3 + rapids * 0.4) * (1.0 - marshy);
		foam = clamp(max(foam, lap), 0.0, 1.0) * (1.0 - icing);
		water = mix(water, vec3(0.53, 0.57, 0.57) * water_light, foam * 0.85);
		vec3 mud = ground * vec3(0.58, 0.54, 0.47) * (0.9 + noise(p * 2.7) * 0.2);
		vec3 bank_color = mix(ground, mud, smoothstep(-1.1, -0.1, margin) * (1.0 - marshy * 0.85) * stream_fade);
		if (OWN_BED && floor_kind == 10) {
			float gravel_edge = smoothstep(-0.95, -0.12, margin) * stream_fade * (1.0 - marshy);
			bank_color = mix(bank_color, bed, gravel_edge);
		}
		float open = smoothstep(-0.25, 0.15, margin) * stream_fade;
		ground = mix(bank_color, water, open);
		water_cover = open + (1.0 - open) * pooled;
		float strength = mix(0.07, 0.04, still) * mix(1.0, 0.7, calm) + swift * 0.03 + rapids * 0.12;
		// The sea lies flat, as the world's does (lit on the level).
		water_slope = (swell.yz + chop.yz * 0.35) * strength * open * (1.0 - icing) * (1.0 - sea);
		// The water standing in the bank -- a marsh's pools, a stream's channel run on into it -- ripples as it does in
		// its own room (the shallows' below).
		if (pooled * (1.0 - open) > 0.001) {
			water_slope += flowing(p, flow, 1.3, 1.8, TIME).yz * 0.05 * (1.0 - open) * pooled * (1.0 - icing);
		}
	} else if (OWN_SHALLOWS) {
		foam = smoothstep(0.6, 0.7, lines) * (1.0 - marsh) * 0.25 * own_wet;
		water_slope = ripple.yz * 0.05 * own_wet * (1.0 - icing);
	} else
#endif
	if (pooled > 0.001) {
		// A marsh's pools where the line gives a field the marsh's ground.
		water_slope = flowing(p, flow, 1.3, 1.8, TIME).yz * 0.05 * pooled * (1.0 - icing);
	}
	if (icing * water_cover > 0.0) {
		ground = mix(ground, cover_ice(p, cover.z), icing * water_cover);
	}
	// The room's roads (road_line.gdshaderinc): how far the point lies outside their edge, and of the nearest how far
	// from its middle line, how wide, of what style, and how strongly its ruts show -- fully along a road, fading out
	// where it ends or meets another, so that the ruts of two roads do not cross in a grid. Each leaves its side where
	// the way crosses into the room beside it (road_offsets), square to the side, and wanders between; a road through
	// is one line from crossing to crossing, a road turning from one side to the next rounds the corner.
	float nearest = 100.0;
	float style = 0.0;
	float across = 0.0;
	float arm_width = 0.0;
	float ruts = 1.0;
	if (road_widths != vec4(0.0)) {
		nearest = road_line_field(real, p, map_origin, 8.0 * room_scale, road_widths, edge_widths, road_styles, road_offsets,
			pixel, across, arm_width, style, ruts);
	}
	float partner_style = style;
	float partner_share = 0.0;
	// Only a room with such a road at all works it out (the uniforms say): T8 (3c37d52) cost an Intel Xe iGPU 9.9 ms a
	// frame (archive: perf/igpu-2026-09-30.md (git tag docs-archive-2026-10-21), round 4).
	bool partners = false;
	for (int side = 0; side < 4; side++) {
		partners = partners || (body_pick4(road_widths, side) > 0.0 && body_pick4(road_partner_styles, side) >= -0.5 && body_pick4(road_partner_styles, side) != body_pick4(road_styles, side));
	}
	if (partners && nearest < 1.0) {
		vec2 extent = 8.0 * room_scale;
		vec4 from_side = vec4(real.x + extent.x, real.y + extent.y, extent.x - real.x, extent.y - real.y);
		float in_from = ROAD_STYLE_BLEND;
		for (int side = 0; side < 4; side++) {
			if (body_pick4(road_widths, side) <= 0.0 || body_pick4(road_partner_styles, side) < -0.5 || body_pick4(road_partner_styles, side) == body_pick4(road_styles, side)) {
				continue;
			}
			// On that road: within its breadth and its meander of its line before the meander (road_line_bend()).
			float side_extent = side % 2 == 0 ? extent.x : extent.y;
			float line = road_line_bend(body_pick4(road_offsets, side), side_extent, body_pick4(road_widths, side), side_extent - body_pick4(from_side, side));
			float off = abs((side % 2 == 0 ? real.y : real.x) - line);
			if (off < max(body_pick4(road_widths, side), body_pick4(edge_widths, side)) * 0.5 + 1.6 && body_pick4(from_side, side) < in_from) {
				in_from = body_pick4(from_side, side);
				partner_style = body_pick4(road_partner_styles, side);
			}
		}
		if ((style > 2.5) != (partner_style > 2.5)) {
			if (style > 2.5) {
				float lip = 0.35 + 1.45 * road_noise(p * 0.92);
				partner_share = 1.0 - smoothstep(0.0, lip + 0.85, in_from);
				nearest += (road_line_ragged(p, partner_style, pixel) - road_line_ragged(p, style, pixel)) * partner_share;
			}
		} else {
			partner_share = 0.5 * (1.0 - smoothstep(0.0, ROAD_STYLE_BLEND, in_from));
		}
	}
	bool grimy = terrain_type == 3 && !weathered && wall_grime_sides != vec4(0.0);
	bool ragged = grimy || nearest < max(STREET_EDGE + STREET_EDGE_PIXELS * pixel, TRACK_FRINGE + 0.5 * TRACK_FRINGE_SWAY + pixel) + WOBBLE_REACH;
#ifdef LAND_FLOOR
	ragged = ragged || street_widths.y > 0.0;
#endif
	float shoulder = 0.0;
	float edge_wobble = 0.0;
	if (ragged) {
		shoulder = road_fbm(p * 1.6, pixel) - 0.5;
		edge_wobble = shoulder * WOBBLE_SHOULDER + (noise(p * 4.2) - 0.5) * WOBBLE_GRAIN;
	}
	float street_edge = 1.0 - smoothstep(-0.2, STREET_EDGE + pixel * STREET_EDGE_PIXELS, nearest + edge_wobble);
	float fringe = TRACK_FRINGE + shoulder * TRACK_FRINGE_SWAY;
	float track_edge = 1.0 - smoothstep(-fringe, fringe + pixel, nearest + edge_wobble);
	float road = style > 2.5 ? street_edge : track_edge;
	if (partner_share > 0.0) {
		road = mix(road, partner_style > 2.5 ? street_edge : track_edge, partner_share);
	}
	// The ground gives way to the land along the whole line, the road on it only near the side (to_land above).
	if (to_land < wander && road < 0.5) {
		discard;
	}
	float road_water = 0.0;
	vec3 surface = vec3(0.0);
	vec3 road_relief = vec3(0.0, 0.0, 0.6);
	if (road > 0.0) {
		// The road in its own style, and where it goes over to the partner's (partner_share), the same road as the room
		// across draws it, at the same point of the map: everything of a track follows the map position, the road's width
		// and how far the point is from its middle, which the two rooms share at the side. One pass of a loop each, so that
		// the shader holds one copy of cobbles() and track(): written out twice (3c37d52), the shader carried a second
		// copy of both, registers and instructions every pixel pays for in a GPU that cannot skip them (not measured
		// apart from the rest of T8's 9.9 ms).
		int passes = partner_share > 0.0 ? 2 : 1;
		for (int pass = 0; pass < passes; pass++) {
			float pass_style = pass == 0 ? style : partner_style;
			float pass_water = 0.0;
			vec3 pass_relief = vec3(0.0, 0.0, 0.6);
			// a paved road over a street laid in stone is that street (floor_is_street()): its floor, its stones' relief
			bool on_street = pass_style > 2.5 && floor_is_street();
			if (on_street) {
				pass_relief = street_relief;
			}
			vec3 pass_surface = on_street ? ground
				: pass_style > 2.5 ? cobbles(p, street_at, road_cobbles_lay(), SETT_COLOUR, pixel, pass_relief)
				: track(p, pass_style, arm_width, across, nearest, ruts, ground, pixel, pass_water);
			if (pass == 0) {
				surface = pass_surface;
				road_water = pass_water;
				road_relief = pass_relief;
			} else {
				surface = mix(surface, pass_surface, partner_share);
				road_water = mix(road_water, pass_water, partner_share);
				road_relief = mix(road_relief, pass_relief, partner_share);
			}
		}
	}
	road_water *= smoothstep(0.3, 0.8, cover.w) * road;
	surface = mix(surface, surface * 0.42 + vec3(0.03, 0.04, 0.055), road_water * 0.82);
	vec3 albedo = mix(ground, surface, road);
	vec3 lane = road_material_weights(style, bed_weights);
	if (partner_share > 0.0) {
		lane = mix(lane, road_material_weights(partner_style, bed_weights), partner_share);
	}
	vec3 weights = mix(bed_weights, lane, road);
	float stone_height = mix(street_relief.z, road_relief.z, road);
#ifdef LAND_FLOOR
	vec3 tread = has_frontage && weathered ? trodden(real, broad, tufts) : vec3(0.0);
	float earth = 0.0;
	if (has_frontage && weathered && terrain_type == 0) {
		float used = max(tread.y, tread.z);
		used = max(used, 0.7 * smoothstep(0.0, 0.5, bed_weights.y + bed_weights.z));
		used *= (1.0 - road) * (1.0 - rocky) * (1.0 - water_cover) * wear;
		earth = smoothstep(0.42, 0.90, used + (tufts.r - 0.5) * 0.5 + (tufts.a - 0.5) * 0.4) * smoothstep(0.0, 0.2, used);
		albedo *= mix(vec3(1.0), vec3(1.08, 1.0, 0.84), used);
		albedo = mix(albedo, vec3(0.43, 0.375, 0.285) * (0.88 + tufts.a * 0.24), earth * 0.6);
	}
#endif
#ifdef ROOM_GRAIN
	vec2 floor_slope = vec2(0.0);
	if (ground_fine && floor_grain_on) {
		vec2 grain_dx = dFdx(p);
		vec2 grain_dy = dFdy(p);
		float grain_share = (1.0 - smoothstep(0.035, 0.11, pixel)) * (1.0 - water_cover) * (1.0 - road_water);
		vec3 grains = weights * grain_share;
		if (yard_sample.x > 0.0 && terrain_type == 0) {
			vec2 inward = 8.0 * room_scale - abs(real);
			float border = smoothstep(0.0, 1.2, min(inward.x, inward.y) - tufts.r * 1.8);
			float yard_dry = (1.0 - water_cover) * (1.0 - road_water) * (1.0 - road) * (1.0 - rocky);
			float yard = border * yard_dry * (1.0 - smoothstep(0.075, 0.21, pixel));
			floor_picture(p, grain_dx, grain_dy, yard_sample, 4.2, yard * (1.0 - earth), albedo, floor_slope);
			grains.x += yard * earth;
		}
		floor_picture(p, grain_dx, grain_dy, earth_sample, 3.2, grains.x * 0.88, albedo, floor_slope);
		floor_picture(p, grain_dx, grain_dy, gravel_sample, 2.6, grains.y * 0.88, albedo, floor_slope);
		floor_picture(street_at, grain_dx, grain_dy, stone_sample, 1.8, grains.z * smoothstep(0.12, 0.56, stone_height), albedo, floor_slope);
		float rock_bed = (terrain_type == 3 && culture_floor == 0 && floor_kind == 7) ? 1.0 : rocky;
		float rock_weight = rock_bed * grain_share * (1.0 - road) * 0.92;
		floor_picture(p, grain_dx, grain_dy, rock_sample, 2.4, rock_weight, albedo, floor_slope);
	}
#endif
#ifdef LAND_FLOOR
	// The worn carriageway opens into squares, while the sides collect
	// trampled soil and moss. Preserve the existing tracks and side ways.
	if (terrain_type == 3 && street_widths.y > 0.0) {
		bool east_west = street_widths.w > 0.5;
		float along_street = (east_west ? local_point.x : local_point.y) / 8.0;
		float across_street = abs(east_west ? real.y : real.x);
		float end_width = along_street < 0.0 ? street_widths.x : street_widths.z;
		float opening = end_width > 0.0 ? 0.0 : smoothstep(0.0, 1.0, abs(along_street));
		float width = mix(street_widths.y, end_width > 0.0 ? end_width : street_widths.y, abs(along_street));
		float verge = across_street - 0.5 * width - opening * 3.0 + edge_wobble;
		float spine = 1.0 - smoothstep(-0.15, 0.23 + pixel, verge);
		int edge = east_west ? (real.y < 0.0 ? 1 : 3) : (real.x < 0.0 ? 0 : 2);
		float gap = max(abs(entry_half_widths[edge]), 0.85 * (1.0 - wall_grime_sides[edge]));
		float distance_along = abs((east_west ? real.x : real.y) - entry_centres[edge]);
		float access = gap > 0.0 ? smoothstep(gap, gap + 0.85, distance_along) : 1.0;
		float fade = smoothstep(0.0, 0.8, (east_west ? room_scale.y : room_scale.x) * 8.0 - across_street);
		float margin = (1.0 - spine) * (1.0 - road) * (1.0 - opening) * access * fade;
		float growth = smoothstep(0.55, 2.8, verge) * smoothstep(0.27, 0.8, noise(p * 0.39) + shoulder);
		vec3 soil = mix(vec3(0.68, 0.56, 0.42), vec3(0.48, 0.58, 0.34), growth);
		albedo *= mix(vec3(1.0), soil, margin);
	}
#endif
	if (grimy) {
		vec2 wall_extent = 8.0 * room_scale;
		vec4 from_wall = vec4(real.x + wall_extent.x, real.y + wall_extent.y, wall_extent.x - real.x, wall_extent.y - real.y);
		float grime_wobble = (noise(p * 0.72 + vec2(3.1, 8.7)) - 0.5) * 0.45;
		float nearest_wall = 100.0;
		for (int side = 0; side < 4; side++) {
			if (body_pick4(wall_grime_sides, side) > 0.5) {
				nearest_wall = min(nearest_wall, body_pick4(from_wall, side));
			}
		}
		float wall_grime = 1.0 - smoothstep(0.05, 1.35, nearest_wall + grime_wobble);
		float silt = wall_grime * (0.32 + 0.4 * shoulder) * weights.z * (1.0 - smoothstep(0.18, 0.67, stone_height));
		albedo = mix(albedo, vec3(0.32, 0.265, 0.19), silt);
		albedo *= mix(vec3(1.0), vec3(0.76, 0.78, 0.73), wall_grime * 0.65);
	}
	// How much of this point is the open surface of water: glossy, holding no puddles, and snowed
	// on only once frozen hard.
	float open_water = water_cover * (1.0 - road);
	float roughness = mix(0.95, mix(mix(0.42, 0.32, calm), 0.62, foam), open_water);
	float specular = mix(0.18, 0.28, open_water);
	// The world's sea is lit as level ground is (lit_as_rooms()): the sea's share of this water takes the ground's
	// matt finish, so the two come out one colour under every light.
	roughness = mix(roughness, 0.95, sea * open_water);
	specular = mix(specular, 0.18, sea * open_water);
	roughness = mix(roughness, 0.08, road_water);
	specular = mix(specular, 0.55, road_water);
	float crowns = smoothstep(0.62, 0.94, stone_height) * (1.0 - open_water) * (1.0 - road_water);
	float polish = crowns * weights.z;
	roughness = mix(roughness, 0.67 - 0.19 * polish, crowns);
	specular = mix(specular, 0.34, crowns);
	float caked = 0.0;
#ifdef LAND_FLOOR
	if (has_frontage && weathered) {
		float bare = (1.0 - water_cover) * (1.0 - road_water) * (1.0 - rocky);
		float grit = smoothstep(-0.3, 0.3, tread.x * 1.3 - stone_height * 0.8) * smoothstep(0.0, 0.12, tread.x) * mix(0.56, 0.78, weights.z) * bare;
		float mud = smoothstep(-0.25, 0.3, tread.y * 1.15 - stone_height * 0.8) * smoothstep(0.0, 0.1, tread.y) * 0.75 * bare;
		vec3 dirt = mix(vec3(0.275, 0.238, 0.18), vec3(0.275, 0.285, 0.195), smoothstep(0.45, 0.65, broad.g) * 0.7);
		albedo = mix(albedo, dirt * (0.82 + 0.36 * tufts.a), grit);
		albedo = mix(albedo, vec3(0.42, 0.36, 0.27) * (0.84 + 0.32 * tufts.a), mud);
		caked = max(grit, mud);
		roughness = mix(roughness, 0.95, caked);
		specular = mix(specular, 0.18, caked);
	}
#endif
	float wet = cover.w * (1.0 - open_water);
	float frost = cover.y;
	float snow = cover.x * mix(1.0, smoothstep(0.7, 0.95, cover.z), open_water);
	float puddle;
	float lying;
	albedo = lay_cover(albedo, p, snow, frost, wet, open_water, road, puddle, lying);
	if (wet > 0.001) {
		if (terrain_type == 3 || (road > 0.2 && style > 2.5)) {
			float hollow = 1.0 - smoothstep(0.32, 0.68, stone_height);
			float hollow_pool = hollow * smoothstep(0.35, 0.85, wet) * smoothstep(0.32, 0.65, noise(p * 0.42 + vec2(5.3, 13.7))) * 0.38;
			puddle = clamp(puddle + hollow_pool, 0.0, 1.0);
		}
		float damp = 0.36 + dot(weights, vec3(0.23, 0.17, 0.13)) - 0.27 * polish;
		float wet_specular = 0.46 - dot(weights, vec3(0.16, 0.11, 0.1)) + 0.13 * polish;
		float standing_water = max(puddle, road_water);
		roughness = mix(mix(roughness, damp, wet), 0.04, standing_water);
		specular = mix(mix(specular, wet_specular, wet), 0.72, standing_water);
	}
	if (frost > 0.001) {
		roughness = mix(roughness, 0.7, frost * 0.5);
	}
	if (snow > 0.001) {
		roughness = mix(roughness, 0.85, lying);
		specular = mix(specular, 0.3, lying);
	}
	NORMAL = land_normal;
	vec2 stones_slope = mix(street_relief.xy, road_relief.xy, road) * (1.0 - open_water) * (1.0 - road_water) * (1.0 - lying) * (1.0 - puddle * 0.92) * (1.0 - caked * 0.8);
#ifdef ROOM_GRAIN
	stones_slope += floor_slope * 0.62 * (1.0 - lying) * (1.0 - puddle);
#endif
	if (dot(stones_slope, stones_slope) > 1e-8) {
		vec3 lifted = normalize((INV_VIEW_MATRIX * vec4(land_normal, 0.0)).xyz + vec3(stones_slope.x, 0.0, stones_slope.y));
		NORMAL = normalize((VIEW_MATRIX * vec4(lifted, 0.0)).xyz);
	}
	if (open_water > 0.001) {
		vec3 lifted = normalize(vec3(-water_slope.x, 1.0, -water_slope.y));
		vec3 turned = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(lifted, 0.0))).xyz);
		NORMAL = normalize(mix(NORMAL, turned, open_water));
		float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float fresnel = pow(1.0 - facing, 5.0);
		albedo = mix(albedo, water_sky * 0.9, clamp(fresnel * mix(0.75, 0.88, calm), 0.0, 0.8) * open_water * (1.0 - foam) * (1.0 - sea));
	}
	if (puddle > 0.001 && open_water < 0.99) {
		float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float fresnel = pow(1.0 - facing, 4.0);
		albedo = mix(albedo, water_sky * 0.50, clamp(fresnel * 0.38, 0.0, 0.38) * puddle * (1.0 - open_water));
	}
	ALBEDO = to_output(albedo);
	ROUGHNESS = roughness;
	SPECULAR = specular;
}
