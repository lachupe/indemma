shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
#define HELD
#include "res://src/runtime/world/shaders/rock_held.gdshaderinc"
#include "res://src/runtime/world/shaders/fire.gdshaderinc"
