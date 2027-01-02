shader_type spatial;
render_mode cull_back;

#define FLOOR_SHELL
#include "res://src/runtime/world/shaders/shell_open.gdshaderinc"
#include "res://src/runtime/world/shaders/terrain_floor.gdshaderinc"
