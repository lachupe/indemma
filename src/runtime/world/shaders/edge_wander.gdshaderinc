// Where the land between the rooms meets a room's side that faces it: the room's ground
// (terrain.gdshader) gives way to the land along a line that wanders, and the land
// (world_terrain.gdshader) is drawn on into the room's cell as far, so that the two meet there rather
// than along the room's straight side. Both read the same line off the map position -- east, and
// south in the map's own units, 16 to a cell -- so they agree to the pixel. "The area is still very
// edgy, terrains do not mix well in a natural way, but rather keep straight lines everywhere."

// How far at most the land reaches in from the side.
const float EDGE_WANDER = 3.6;

// A hash of whole numbers, and value noise on it: the map's positions run into the thousands, where
// a sine hash loses its fractions and repeats in blocks.
#include "res://src/runtime/world/shaders/hash_noise.gdshaderinc"

float edge_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	ivec2 c = ivec2(i);
	return mix(mix(cell_hash(c), cell_hash(c + ivec2(1, 0)), f.x),
		mix(cell_hash(c + ivec2(0, 1)), cell_hash(c + ivec2(1, 1)), f.x), f.y);
}

// How far the land reaches in from a side facing it at the map position `p`: a broad sweep a few
// cells long, and a finer fraying over it.
float edge_reach(vec2 p) {
	float n = edge_noise(p * 0.19) * 0.7 + edge_noise(p * 0.71 + vec2(17.0, 5.0)) * 0.3;
	return EDGE_WANDER * smoothstep(0.18, 0.82, n);
}

// The cliff between two rooms (GroundEdges.cliff_side(); docs/relief/cliff-second-route.md). TerrainFacts has the
// same constants and functions, the same numbers to the bit (tests/cliff_face_smoke.gd holds the two together).
// How far at most the UPPER room's floor is cut back from the cliff's side; over how far from an end of the cliff's
// stretch the cut comes from the land's own reach to the cliff's; how far out on the LOWER room's floor the cliff's
// toe stands, least and most, and over how far from an end of the foot's stretch it comes in to the cell's line.
const float CLIFF_WANDER = 4.5;
const float CLIFF_TAPER = 4.0;
const vec2 CLIFF_TOE = vec2(1.5, 5.0);
const float CLIFF_CLOSE = 2.0;

// The cliff's own wandering, 0 to 1: three sweeps about 44, 7 and 3.6 units long (round 10: the two shorter ones
// weigh more, so that the line has no straight run of 6 units; TerrainFacts.cliff_noise()).
float cliff_noise(vec2 p) {
	return edge_noise(p * 0.045) * 0.35 + edge_noise(p * 0.27 + vec2(-11.0, 23.0)) * 0.40 + edge_noise(p * 0.55 + vec2(5.0, -17.0)) * 0.25;
}

// How far a cliff cuts the upper room's floor back at the map position `p`, away from the ends of its stretch.
float cliff_reach(vec2 p) {
	return CLIFF_WANDER * smoothstep(0.15, 0.85, cliff_noise(p));
}

// The cut at a point `inside` along the side from the nearer end of the cliff's stretch: from the land's reach there
// (edge_reach()) to the cliff's own (cliff_reach()), both worked out once a pixel by the caller.
float cut_reach(float land_reach, float own_reach, float inside) {
	return mix(land_reach, own_reach, smoothstep(0.0, CLIFF_TAPER, inside));
}

// How far out from the cell's line the cliff's toe stands on the lower room's floor at the map position `p`, away
// from the ends of the foot's stretch: the same wandering read further along.
float toe_reach(vec2 p) {
	return mix(CLIFF_TOE.x, CLIFF_TOE.y, smoothstep(0.15, 0.85, cliff_noise(p + vec2(101.0, 37.0))));
}

// How far a portal's footprint gives way to the land round it (LocalSpaceRoot.blends_with_land()): the same line
// over a broad sweep of its own, about three cells long, so that a footprint alone in open land does not read as
// a square with a frayed edge. The two together stay under a texel of the land's mask (8 units), which is all the
// land reaches into its hole by (world_terrain.gdshader); LocalSpaceRoot.RIM_REACH is the sum.
const float FOOTPRINT_SWEEP = 4.0;

float footprint_reach(vec2 p) {
	return edge_reach(p) + FOOTPRINT_SWEEP * smoothstep(0.2, 0.8, edge_noise(p * 0.025 + vec2(-31.0, 11.0)));
}
