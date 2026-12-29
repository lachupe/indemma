shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"

uniform bool opens = false;
uniform float plate_top = -1.0e6;
global uniform bool ground_fine;

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 face = cover_face(world, INV_VIEW_MATRIX[3].xyz);
	if (opens && !FRONT_FACING && face.y > 0.5 && world.y < plate_top) {
		discard;
	}
	if ((opens && lens_reaches(world)) || lens_opens(world) || prop_opened(world)) {
		discard;
	}
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 lit_albedo = surface_detail(palette_albedo(UV).rgb, world, face, eye);
	float pbr_rough = 0.94;
	float pbr_spec = 0.15;
	float pbr_metal = 0.0;
	palette_pbr(lit_albedo, world, face, ground_fine, pbr_rough, pbr_spec, pbr_metal);
	ALBEDO = to_output(lit_albedo);
	NORMAL = mapped_normal(NORMAL, VERTEX, UV, UV);
	ROUGHNESS = pbr_rough;
	SPECULAR = pbr_spec;
	METALLIC = pbr_metal;
}
