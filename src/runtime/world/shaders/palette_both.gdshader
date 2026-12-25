shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"
#include "res://src/runtime/world/shaders/sight_cone.gdshaderinc"

uniform bool opens = false;
instance uniform float plate_top = -1.0e6;
global uniform bool ground_fine;

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 face = cover_face(world, INV_VIEW_MATRIX[3].xyz);
	vec2 lens = lens_point(VERTEX, (VIEW_MATRIX * vec4(sight_figure, 1.0)).xyz, PROJECTION_MATRIX[3][3] > 0.5);
	float lens_pixel = pixel_width(lens);
	if (opens && !FRONT_FACING && face.y > 0.5 && world.y < plate_top) {
		discard;
	}
	float opened = opens ? house_amount(world) : 0.0;
	if (leaves_out(max(sight_amount(world), opened), lens, lens_pixel)) {
		discard;
	}
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 lit_albedo = dusting(surface_detail(palette_albedo(UV).rgb, world, face, eye), world, face);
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
