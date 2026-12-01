shader_type spatial;
render_mode cull_back;

// The floor of a room of land, terrain_type 0 to 3 (MapTerrain.lay_floor()): the rooms' floor shader
// (terrain_body.gdshaderinc, as terrain.gdshader) without a river's or a room of shallows' own water, which LAND_FLOOR
// switches off there. Half the instructions and next to none of the register spills of the whole on an Intel GPU
// (TODO P.16); the same picture, since a room of land never took those branches.
#define LAND_FLOOR
#include "res://src/runtime/world/shaders/terrain_body.gdshaderinc"
