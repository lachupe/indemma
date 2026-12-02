shader_type spatial;
render_mode unshaded;
// The tiles stand on the world surface where one is loaded: each corner at its height over the
// character's room, eased in past the window (WorldTerrain).
#include "res://src/runtime/world/shaders/world_surface.gdshaderinc"
uniform bool grid_enabled = false;
// The grid's soft mode (FEAT.385): the same lines, fainter.
uniform bool grid_soft = false;
// How much of the level this sky swallows: nothing above ground, everything under rock.
uniform float darkness = 0.0;
// Where the character stands, in world XZ, and how far the eye reaches from there.
uniform vec2 focus = vec2(0.0);
uniform float reach = 400.0;
// What the open sky's light is doing to the country: night and cloud, as a colour to
// multiply by, since no light reaches this batch (MapLighting.tint()). Out in the world the tiles
// are lit as the rooms' ground is instead (lit_share, lit_as_rooms()).
uniform vec3 sky_tint = vec3(1.0);
varying vec2 point;
varying vec2 world_point;
varying vec4 widths;
varying vec4 tint;
void vertex() {
	point = VERTEX.xz;
	widths = INSTANCE_CUSTOM;
	tint = COLOR;
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += world_lift(world_point);
}
void fragment() {
	float road = 0.0;
	for (int side = 0; side < 4; side++) {
		// Explicit selects, not widths[side]: a vector indexed by a variable is OpVectorExtractDynamic, which some drivers'
		// shader translation does not support (road_pick() in road_line.gdshaderinc says more).
		float width = side == 0 ? widths.x : (side == 1 ? widths.y : (side == 2 ? widths.z : widths.w));
		if (width <= 0.0) continue;
		float along = side == 0 ? -point.x : side == 1 ? -point.y : side == 2 ? point.x : point.y;
		float across = mod(float(side), 2.0) == 0.0 ? point.y : point.x;
		float distance = max(abs(across) - width * 0.5, -along - width * 0.5);
		float aa = max(fwidth(distance), 0.08);
		road = max(road, 1.0 - smoothstep(-aa, aa, distance));
	}
	vec3 color = mix(tint.rgb, vec3(0.37, 0.34, 0.28), road * 0.9);
	// Standing on the world surface, a tile is shaded as the land around it, as far as it is lifted.
	if (world_on > 0.5) {
		color *= mix(1.0, world_shade(world_point), world_ramp(world_point));
	}
	if (grid_enabled) {
		float edge = min(8.0 - abs(point.x), 8.0 - abs(point.y));
		float pixel = max(fwidth(edge), 0.02);
		// About a pixel and a half wide, fading out only where the cells shrink under ~6 px (the user: barely visible).
		float line = (1.0 - smoothstep(pixel * 0.75, pixel * 1.75, edge)) * (1.0 - smoothstep(1.2, 2.8, pixel));
		color = mix(color, vec3(0.86, 0.87, 0.78), line * (grid_soft ? 0.26 : 0.55));
	}
	// Underground the far cells are rock rather than country, and no light of ours reaches
	// them: this batch is unshaded, so the sky has to take them away here. Near cells keep
	// half their colour, which is what leaves the plan of the place readable; past `reach`
	// they go out into the rock's backdrop (CaveLight.backdrop(), under a roof and under rock, the
	// same) as it comes out on screen -- not into black, which is what the old near-black
	// (0.020, 0.020, 0.026) was beside it (TODO 5.2). The value is sRGB as every colour here (to_output()),
	// matched to the backdrop by eye in an off-screen capture, not taken from the Color.
	// Zooming out widens the reach, so the whole-map view still shows a map -- a dark one.
	float away = smoothstep(reach * 0.35, reach, distance(world_point, focus));
	// Out in the world the tiles are lit as the rooms and the land round them are (lit_as_rooms());
	// underground they keep their colour, for the plan of the place to read.
	color = mix(color * sky_tint, lit_as_rooms(color, vec3(0.0, 1.0, 0.0)), lit_share);
	color = mix(color, vec3(0.025, 0.026, 0.028), darkness * mix(0.5, 1.0, away));
	ALBEDO = to_output(color);
}
