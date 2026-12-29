shader_type spatial;
render_mode cull_back;

#define FLOOR_OVER
#include "res://src/runtime/world/shaders/sight_cone.gdshaderinc"
#include "res://src/runtime/world/shaders/terrain_floor.gdshaderinc"
