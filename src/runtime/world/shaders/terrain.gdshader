shader_type spatial;
render_mode cull_back;

// The rooms' floors. The whole of it is terrain_body.gdshaderinc, which terrain_cliff.gdshader includes too with CLIFF
// defined, for the floors beside a cliff: this one compiles none of the cliff's code.
#include "res://src/runtime/world/shaders/terrain_body.gdshaderinc"
