shader_type spatial;
render_mode cull_disabled, diffuse_burley, blend_mix, depth_draw_opaque, depth_prepass_alpha;

#define OPENED_SHELL
#include "res://src/runtime/world/shaders/palette_fade.gdshaderinc"
