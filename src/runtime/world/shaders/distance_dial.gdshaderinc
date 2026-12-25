// The distance dial (FEAT.294, docs/tasks/distance-dial/spec.md; DistanceDial is this on the CPU: change one, change the other).
// Included by palette.gdshaderinc (every palette material) and side_piece.gdshader (the sides' stand-ins, FEAT.296).
//
// A piece whose instance carries a class in INSTANCE_CUSTOM.g (a room's dressing, DialRanks; a side's piece, SideDial) shrinks with
// t from its size near the figure to INSTANCE_CUSTOM.b far off (dial_scale(), DistanceDial.size_at()); an extra rank
// (INSTANCE_CUSTOM.r, the t it starts at) grows in from nothing over dial_grow; a thinned piece (.r negative with .a 0, a many or
// littered cover's spare, PiecePlacer.thinning()) shrinks to nothing over dial_grow from the t -.r. Every batch and mesh without custom data reads 0
// there: off, untouched. Only ever smaller, so the CPU's bounds hold.
// A piece hung over the ground (a wood's crown, FEAT.295) carries in INSTANCE_CUSTOM.a how high its origin stands over the
// ground in its own units: it is sized about the foot it hangs from (dial_pivot(): the ground under it, or with INSTANCE_CUSTOM.r
// negative the foot of the trunk it is a crown of, FEAT.319), so a crown stays on its trunk, trunk and crown one piece sized together
// about the trunk's base, its t taken there (dial_anchor()); its batch's bounds reach down to that foot, WoodCrowns.
// A piece that stands in for a room's own wood beyond the detail window (the forest band's trees on a room's cell, MapFiller)
// carries .a = -1: it is at nothing inside the window's square, dial_window (min x, min z, max x, max z in the world), where
// the room's own trees stand, and on the dial outside it.
// A piece of class LINE (DIAL_LINE, DistanceDial.LINE: what stands on a line along a room's side, FEAT.296) only gets lower: its
// length and depth never change; what stands over its pivot (INSTANCE_CUSTOM.a: how far the piece's origin stands over the land
// under it, in its own units, negative where its foot is sunk) comes down towards the pivot by the size, what stands under it
// stays where it is (DistanceDial.lowered_at()). So a foot never moves, and a wall's stacked stones, each over the same land, stay
// stacked.
// A piece of class LINE_THIN (DIAL_LINE_THIN, DistanceDial.LINE_THIN: a hedge's, a thicket's or a rock line's, FEAT.296) gets lower
// as a LINE piece does and thinner across its side by the same size, about its own middle: INSTANCE_CUSTOM.r is the angle (radians,
// in its own x-z plane) of the side's across direction, so its length along the side never changes and the line has no gap. An
// upright piece (LINE, LINE_THIN) never grows in: .r is no start there.
// focus_point: where the figure stands; dial_zoom: t from the map camera's size; dial_reach: t's distances from the figure;
// dial_grow: all sent by DistanceDial from data/render/distance_dial.json.
#ifndef DISTANCE_DIAL_INCLUDED
#define DISTANCE_DIAL_INCLUDED

global uniform vec3 focus_point;
global uniform float dial_zoom;
global uniform vec2 dial_reach;
global uniform float dial_grow;
global uniform vec4 dial_window;

// DistanceDial.LINE and LINE_THIN.
const float DIAL_LINE = 6.0;
const float DIAL_LINE_THIN = 7.0;
// DistanceDial.COUNTED: what the words count (FEAT.319); palette_canopy.gdshader opens it from above only near the figure.
const float DIAL_COUNTED = 8.0;

bool dial_upright(vec4 custom) {
	return abs(custom.g - DIAL_LINE) < 0.5 || abs(custom.g - DIAL_LINE_THIN) < 0.5;
}

float dial_scale(vec3 anchor, vec4 custom) {
	if (custom.g < 0.5) {
		return 1.0;
	}
	if (custom.a < 0.0 && !dial_upright(custom) && anchor.x > dial_window.x && anchor.x < dial_window.z && anchor.z > dial_window.y
			&& anchor.z < dial_window.w) {
		return 0.0;
	}
	float t = max(clamp((distance(anchor.xz, focus_point.xz) - dial_reach.x) / max(dial_reach.y - dial_reach.x, 0.001), 0.0, 1.0),
		dial_zoom);
	float size = mix(1.0, custom.b, t);
	if (dial_upright(custom)) {
		return size;
	}
	if (custom.r > 0.0) {
		return size * smoothstep(custom.r, custom.r + dial_grow, t);
	}
	return custom.r < 0.0 && custom.a == 0.0 ? size * (1.0 - smoothstep(-custom.r, -custom.r + dial_grow, t)) : size;
}

// DistanceDial.PIVOT_STEP and PIVOT_SPAN: a hung piece's pivot across the ground, packed in its .r (DistanceDial.custom()).
const float DIAL_PIVOT_STEP = 64.0;
const float DIAL_PIVOT_SPAN = 2048.0;

// The point a piece carrying `custom` is sized about, in its own units (DistanceDial.pivot_of()): a hung piece's foot, else its origin.
vec3 dial_pivot(vec4 custom) {
	if (custom.a <= 0.0 || dial_upright(custom)) {
		return vec3(0.0);
	}
	vec2 across = vec2(0.0);
	if (custom.r < 0.0) {
		float v = -custom.r - 1.0;
		float qz = floor(v / DIAL_PIVOT_SPAN);
		across = (vec2(v - qz * DIAL_PIVOT_SPAN, qz) - DIAL_PIVOT_SPAN * 0.5) / DIAL_PIVOT_STEP;
	}
	return vec3(across.x, -custom.a, across.y);
}

// Where a piece posed `model` carrying `custom` takes its t (world): its pivot (dial_pivot()), its origin for all but a hung piece.
vec3 dial_anchor(mat4 model, vec4 custom) {
	return (model * vec4(dial_pivot(custom), 1.0)).xyz;
}

// `vertex` (the piece's own units) as the dial draws it, its t taken at `anchor` (world: dial_anchor()), carrying `custom`.
vec3 dial_vertex(vec3 vertex, vec3 anchor, vec4 custom) {
	float dial = dial_scale(anchor, custom);
	if (dial_upright(custom)) {
		vertex.y -= max(vertex.y + custom.a, 0.0) * (1.0 - dial);
		if (abs(custom.g - DIAL_LINE_THIN) < 0.5) {
			vec2 across = vec2(cos(custom.r), sin(custom.r));
			vertex.xz -= across * dot(vertex.xz, across) * (1.0 - dial);
		}
		return vertex;
	}
	vec3 pivot = dial_pivot(custom);
	return pivot + (vertex - pivot) * dial;
}

#endif
