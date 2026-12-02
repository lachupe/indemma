shader_type spatial;
render_mode cull_back, diffuse_burley, blend_mix, depth_draw_opaque, depth_prepass_alpha;

// The same colours, see-through. A wall standing between the camera and the room the
// character is in fades to this rather than being hidden, so the room stays readable
// without the wall vanishing from the map. depth_prepass_alpha: only the nearest surface of a wall shows, not every layer of
// its rock behind it added up (a cave kit's wall is many lumps deep: at this opacity four layers read nearly solid).

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"

// How much of it shows: a wall's Palette.FADE_OPACITY, or the deck of a bridge over the
// character's river, MapWindow.DECK_OPACITY; each twin is given its own (Palette.faded()).
uniform float opacity : hint_range(0.0, 1.0) = 0.24;
// Over this height (world metres) nothing is drawn: an opened mountain's lid over the character (WindowRoofs.open_shell());
// far above anything else.
instance uniform float cut_y = 1.0e6;
// Under this height nothing is drawn: an opened mountain's base over the hall's floor; far below anything else.
instance uniform float cut_below = -1.0e6;

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (world.y > cut_y || world.y < cut_below) {
		discard;
	}
	vec4 albedo = palette_albedo(UV);
	vec3 face = cover_face(world, INV_VIEW_MATRIX[3].xyz);
	ALBEDO = to_output(dusting(surface_detail(albedo.rgb, world, face, INV_VIEW_MATRIX[3].xyz), world, face));
	ALPHA = albedo.a * opacity;
	// No NORMAL_MAP: writing it makes the renderer ask every mesh this twin lands on for tangents, and a fade swaps it
	// onto pieces whose own material never asked (a mound drawn in the ground's shader, a chamber piece of another
	// shader, a surface built without normals): "requires tangents with a mesh that doesn't contain tangents", in
	// bursts as walls and lids fade. A quarter-opaque wall shows nothing of its normal map.
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
}
