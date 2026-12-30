shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#define PALETTE_NO_DETAIL
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"

uniform float alpha_cut : hint_range(0.0, 1.0) = 0.5;
uniform vec3 backlight : source_color = vec3(0.30, 0.32, 0.20);

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 face = cover_face(world, INV_VIEW_MATRIX[3].xyz);
	if (sight_cleared(world, VERTEX, (VIEW_MATRIX * vec4(sight_figure, 1.0)).xyz, PROJECTION_MATRIX[3][3] > 0.5) || prop_thinned(world, FRAGCOORD.xy)) {
		discard;
	}
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec4 albedo = palette_albedo(UV);
	ALBEDO = to_output(dusting(albedo.rgb, world, face));
	ALPHA = albedo.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	NORMAL = mapped_normal(NORMAL, VERTEX, UV, UV);
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
	BACKLIGHT = backlight;
}
