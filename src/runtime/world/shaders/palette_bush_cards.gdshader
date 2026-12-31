shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#define PALETTE_LEAF_CARDS
#define PALETTE_BUSH_CARDS
#define PALETTE_NO_DETAIL
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"
#include "res://src/runtime/world/shaders/palette_bush_albedo.gdshaderinc"
#include "res://src/runtime/world/shaders/palette_canopy_body.gdshaderinc"
