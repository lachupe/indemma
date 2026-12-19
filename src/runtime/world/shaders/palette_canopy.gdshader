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

// What leaves stand between the map camera and the room the figure is in, left out at every tilt (SightCone.*,
// whose rule this is, written out for the explorer and tests/foliage_clear_rules_smoke.gd: change one, change the other).
// The palette's sight rule (sight_cleared()) keeps the figure itself clear, and only at the landscape view's low tilt;
// looked down on, a crown of the bake's side, a tree room's leaves or a wood's tree stood over the room and hid it and
// everyone in it (MAPEDIT.877, 882-884). foliage_line.xyz is the eye, .w the cone's radius at the figure (0: off, in first
// person); sight_figure is the figure's middle. Nothing is spared short of the figure (no leaf is the figure's own), and the
// cone ends at the figure: nothing behind it or beside the line is left out (FIX.672).
global uniform vec4 foliage_line;
const float FOLIAGE_AT_EYE = 0.15;
const float FOLIAGE_CORE = 0.6;

float foliage_amount(vec3 world) {
	float radius = foliage_line.w;
	vec3 line = sight_figure - foliage_line.xyz;
	float len = length(line);
	if (radius <= 0.0 || len < 0.001) {
		return 0.0;
	}
	float along = dot(world - foliage_line.xyz, line) / len;
	if (along <= 0.0 || along >= len) {
		return 0.0;
	}
	float reach = radius * (FOLIAGE_AT_EYE + along / len);
	float off = length(world - (foliage_line.xyz + line * (along / len)));
	return 1.0 - smoothstep(FOLIAGE_CORE * reach, reach, off);
}

// How much is left out near the character and far from it, at full opening.
const float OPEN_NEAR = 0.9;
const float OPEN_FAR = 0.45;

float bayer4(vec2 at) {
	ivec2 p = ivec2(mod(at, 4.0));
	int index = p.x + p.y * 4;
	int pattern[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(pattern[index]) + 0.5) / 16.0;
}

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
	if (world.y > cut_y || sight_cleared(world, FRAGCOORD.xy) || foliage_amount(world) * (1.0 - in_the_way) > bayer4(FRAGCOORD.xy)) {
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
