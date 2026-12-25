#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"

uniform float opacity : hint_range(0.0, 1.0) = 0.24;
instance uniform float cut_y = 1.0e6;
instance uniform float cut_below = -1.0e6;
#ifdef OPENED_SHELL
instance uniform vec2 shell_middle = vec2(0.0);
#endif

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (world.y > cut_y || world.y < cut_below) {
		discard;
	}
	vec4 albedo = palette_albedo(UV);
	vec3 face = cover_face(world, INV_VIEW_MATRIX[3].xyz);
#ifdef OPENED_SHELL
	vec3 authored = FRONT_FACING ? face : -face;
	if (dot(authored.xz, normalize(world.xz - shell_middle)) < -0.5) {
		discard;
	}
#endif
	ALBEDO = to_output(dusting(surface_detail(albedo.rgb, world, face, INV_VIEW_MATRIX[3].xyz), world, face));
	ALPHA = albedo.a * opacity;
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
}
