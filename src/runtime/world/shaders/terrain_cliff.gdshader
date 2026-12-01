shader_type spatial;
render_mode cull_back;

// The floor of a room with a cliff side (MapTerrain.lay_floor(); GroundEdges.cliff_sides()): the rooms' floor shader
// (terrain_body.gdshaderinc, as terrain.gdshader) with the cliff's cut and its rock and scree bands, which sit behind
// #ifdef CLIFF there. A variant of its own and no uniform gate: a floor with no cliff pays nothing for them.
#define CLIFF
// Only a floor of land has a cliff side (MapTerrain.lay_floor()): no river's own water (terrain_land.gdshader).
#define LAND_FLOOR
#include "res://src/runtime/world/shaders/terrain_body.gdshaderinc"
