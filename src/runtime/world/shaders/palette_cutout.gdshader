shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// A pack mesh of cut-out cards (Palette.shade() for a source material with an alpha scissor): the leaf cards of the
// Stylized Nature MegaKit's flowering bush, drawn from both faces, a texel under the cut-off left out. Alpha scissor
// stays in the opaque pass. The face turned away is lit as the one turned towards it.

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"

uniform float alpha_cut : hint_range(0.0, 1.0) = 0.5;
// Light through the leaf cards (FEAT.382 A): a little glow with the sun behind them (palette_canopy.gdshader's backlight).
uniform vec3 backlight : source_color = vec3(0.30, 0.32, 0.20);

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
	vec4 albedo = palette_albedo(UV);
	ALBEDO = to_output(dusting(surface_detail(albedo.rgb, world, face, eye), world, face));
	ALPHA = albedo.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	if (use_normal_map) {
		NORMAL_MAP = texture(normal_texture, UV).rgb;
		NORMAL_MAP_DEPTH = normal_depth;
	}
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
	BACKLIGHT = backlight;
}
