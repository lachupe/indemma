shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#define WEDGE_CLIP
#define WEDGE_POINT world.xz
#include "res://src/runtime/world/shaders/wedge_clip.gdshaderinc"
#include "res://src/runtime/world/shaders/horizon_relief.gdshaderinc"
