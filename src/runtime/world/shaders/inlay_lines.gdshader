shader_type spatial;
// The faint lines of a picture inlaid in a smooth rock face (InlayDoor, MAPEDIT.77 c: the West-gate of Moria): thin
// pale-grey strokes, barely there against the stone while `glow` is 0; at 1 they shine silver-white and give light,
// for the day the trigger is built (the word said in Sindarin, or moonlight on the face; FEAT record in the ticket).
render_mode blend_mix, cull_disabled, shadows_disabled, depth_draw_opaque;

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform vec4 line_colour : source_color = vec4(0.84, 0.85, 0.87, 1.0);
uniform vec4 glow_colour : source_color = vec4(0.82, 0.88, 1.0, 1.0);
// How lit the lines are: 0 the faint inlay (the default), 1 shining. Per instance (InlayDoor.set_glow()), so the
// material stays the one shared material of this shader (MaterialLibrary.shaded()).
instance uniform float glow : hint_range(0.0, 1.0) = 0.0;
// How much of the line shows while it is not lit.
uniform float faint : hint_range(0.0, 1.0) = 0.4;

void fragment() {
	vec3 colour = mix(srgb_in(line_colour.rgb), srgb_in(glow_colour.rgb), glow);
	ALBEDO = to_output(colour);
	ALPHA = mix(faint, 1.0, glow);
	EMISSION = to_output(srgb_in(glow_colour.rgb)) * glow * 2.5;
	ROUGHNESS = 0.55;
}
