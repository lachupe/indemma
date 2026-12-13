shader_type spatial;
render_mode cull_back, diffuse_burley;

// The ordinary, opaque way a pack mesh is drawn. See palette.gdshaderinc. ALPHA is left
// alone on purpose: writing it at all would move every wall and tree into the transparent
// pass, and the walls only need to be see-through while one is between the camera and the
// room, which palette_fade.gdshader handles.

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"
#include "res://src/runtime/world/shaders/rock_parallax.gdshaderinc"

// A stone wall's relief (Palette.shade()): how deep its picture's hollows lie, in units; 0 on everything else. Off with Graphics > Fine ground.
uniform float relief = 0.0;
global uniform bool ground_fine;

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 face = cover_face(world, INV_VIEW_MATRIX[3].xyz);
	// Between the camera and the figure: left out (SightClear), after the face's slope, which needs every fragment.
	if (sight_cleared(world, FRAGCOORD.xy)) {
		discard;
	}
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	float away = length(eye - world);
	vec2 seen = relief > 0.0 && use_texture ? rock_relief_uv(UV, world, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), (eye - world) / max(away, 0.001), source_texture, relief,
		ground_fine ? rock_parallax_share(away) : 0.0, ground_fine ? rock_parallax_steps(away) : 0) : UV;
	vec3 lit_albedo = dusting(surface_detail(palette_albedo(seen).rgb, world, face, eye), world, face);
	float pbr_rough = 0.94;
	float pbr_spec = 0.15;
	float pbr_metal = 0.0;
	palette_pbr(lit_albedo, world, face, pbr_rough, pbr_spec, pbr_metal);
	ALBEDO = to_output(lit_albedo);
	NORMAL = mapped_normal(NORMAL, VERTEX, UV, seen);
	ROUGHNESS = pbr_rough;
	SPECULAR = pbr_spec;
	METALLIC = pbr_metal;
}
