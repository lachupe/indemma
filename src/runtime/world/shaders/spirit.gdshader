shader_type spatial;
// A body that is not really there: the player seen travelling in spirit, whether because no
// session is attached, because MMapper has not said where the body is yet, or because Alt is
// holding a ghost away from it. Pale and see-through, brightest at the silhouette, so it reads
// as a figure without covering what is behind it. Unshaded: a spirit is not lit by the room.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.70, 0.90, 1.0, 1.0);
uniform float body_alpha = 0.16;
uniform float rim_alpha = 0.72;

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.2);
	ALBEDO = to_output(srgb_in(tint.rgb) * (0.8 + 0.4 * rim));
	ALPHA = clamp(body_alpha + rim * rim_alpha, 0.0, 1.0) * tint.a;
}
