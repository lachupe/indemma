shader_type spatial;
render_mode blend_mix, depth_draw_opaque, depth_prepass_alpha, cull_disabled, specular_disabled;
#define OPENING_FADE

#include "res://src/runtime/world/shaders/opening_dark_surface.gdshaderinc"
