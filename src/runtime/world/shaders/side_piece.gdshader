shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_disabled;

// The sides' stand-ins on the distance dial (SideDraw, SideDial, FEAT.296): drawn as SideDraw.material() draws them (a white,
// matte StandardMaterial3D taking the instance colour as albedo, an sRGB colour, roughness 1), so a piece near the figure
// looks as it did, and lowered by the dial (distance_dial.gdshaderinc) far off.

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/distance_dial.gdshaderinc"

void vertex() {
	VERTEX = dial_vertex(VERTEX, MODEL_MATRIX[3].xyz, INSTANCE_CUSTOM);
}

void fragment() {
	ALBEDO = to_output(COLOR.rgb);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
