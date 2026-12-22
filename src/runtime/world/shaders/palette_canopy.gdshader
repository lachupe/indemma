shader_type spatial;
render_mode cull_back, diffuse_burley;

// The crowns of a dark wood (TerrainDressing.dress_deep_forest()): drawn as any pack mesh is
// (palette.gdshaderinc), and opened up when the camera looks down on them. In first person they are
// the roof the wood is dark under; seen from above they close over the rooms like a lid, and a lid
// over the character must not cost the map (the readability rule). So above head height the crowns
// are dissolved, most near the character and less further off, where the wood should still read as a
// wood: a screen-door pattern of pixels left out, which keeps them in the opaque pass -- a crown drawn
// see-through would have to be sorted with every other, and the palette's ALPHA would put every tree
// in the world in the transparent pass (see palette.gdshader).

#define PALETTE_CROWN
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"
#include "res://src/runtime/world/shaders/sight_cone.gdshaderinc"

// Light through the leaves (FEAT.382 A): thin leaves glow a little when the sun is behind them (Godot's BACKLIGHT, which
// diffuse_burley takes). Muted and greenish; only on a leaf surface (crown.w above 0, Palette.crowned()), never on bark.
uniform vec3 backlight : source_color = vec3(0.30, 0.32, 0.20);

// How far the crowns open, 0 in first person to 1 with the camera looking straight down; set every
// frame by MapExplorer from how the camera looks.
global uniform float canopy_open;
// Where the character is (palette.gdshaderinc's focus_point), round which the crowns open most.

// Whether the crowns open from above (canopy_open: a dark wood's roof, Palette.canopy()); off for any other tree or
// leaves (Palette.foliage()), which open only where they stand in front of the body's room (below).
uniform bool from_above = true;
uniform float in_the_way : hint_range(0.0, 1.0) = 0.0;

// How much is left out near the character and far from it, at full opening.
const float OPEN_NEAR = 0.9;
const float OPEN_FAR = 0.45;

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Worked out before anything is left out: the slope of the face needs every fragment of a quad.
	vec3 face = cover_face(world, INV_VIEW_MATRIX[3].xyz);
	if (from_above && canopy_open > 0.001) {
		float high = smoothstep(focus_point.y + 1.2, focus_point.y + 3.2, world.y);
		float near = 1.0 - smoothstep(14.0, 34.0, distance(world.xz, focus_point.xz));
		// A counted piece (the tree a room is named for and its crowns, FEAT.319) opens only near the figure: far off it stays one
		// whole landmark; every other crown keeps its far opening.
		float far_open = abs(dial_class - DIAL_COUNTED) < 0.5 ? 0.0 : OPEN_FAR;
		if (canopy_open * high * mix(far_open, OPEN_NEAR, near) > bayer4(FRAGCOORD.xy)) {
			discard;
		}
	}
	if (sight_cleared(world, FRAGCOORD.xy) || foliage_amount(world) * (1.0 - in_the_way) > bayer4(FRAGCOORD.xy)) {
		discard;
	}
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	ALBEDO = to_output(dusting(surface_detail(palette_albedo(UV).rgb, world, face, eye), world, face));
	NORMAL = mapped_normal(NORMAL, VERTEX, UV, UV);
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
	if (crown.w > 0.0) {
		BACKLIGHT = backlight;
	}
}
