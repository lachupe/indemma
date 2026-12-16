shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
#define MIST_EDGE_THIN
#include "res://src/runtime/world/shaders/mist.gdshaderinc"
