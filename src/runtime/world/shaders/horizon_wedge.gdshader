shader_type spatial;
render_mode unshaded;
#define WEDGE_CLIP
#define WEDGE_POINT world_point
#include "res://src/runtime/world/shaders/wedge_clip.gdshaderinc"
#include "res://src/runtime/world/shaders/horizon.gdshaderinc"
