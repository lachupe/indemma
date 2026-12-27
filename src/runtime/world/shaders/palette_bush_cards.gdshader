shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#define PALETTE_LEAF_CARDS
#define PALETTE_BUSH_CARDS
#include "res://src/runtime/world/shaders/palette_canopy_body.gdshaderinc"
