shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// A pack mesh or a made one drawn from both of its faces (Palette.both()): a smial's stone front and
// its round door, which are the outside of the house from the lane and the way out from within, where
// only their backs face the room. The face turned away is lit as the one turned towards it.

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 face = cover_face(world, INV_VIEW_MATRIX[3].xyz);
	// Between the camera and the figure: left out (SightClear), after the face's slope, which needs every fragment.
	if (sight_cleared(world, FRAGCOORD.xy)) {
		discard;
	}
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	ALBEDO = to_output(dusting(surface_detail(palette_albedo(UV).rgb, world, face, eye), world, face));
	if (use_normal_map) {
		NORMAL_MAP = texture(normal_texture, UV).rgb;
		NORMAL_MAP_DEPTH = normal_depth;
	}
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
}
