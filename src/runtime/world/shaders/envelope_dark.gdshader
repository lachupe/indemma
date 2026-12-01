// The one dark over a vast place whose ceiling is out of sight (PlaceEnvelope's canopy, TODO FEAT.29): black, unshaded,
// both faces, out of the fog (the fog's colour on its far parts showed bands).
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

void fragment() {
	ALBEDO = to_output(srgb_in(vec3(0.0)));
}
