shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#define HELD
#include "res://src/runtime/world/shaders/rock_held.gdshaderinc"
#include "res://src/runtime/world/shaders/ice_coat.gdshaderinc"
