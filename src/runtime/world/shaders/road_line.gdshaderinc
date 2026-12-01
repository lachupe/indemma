// Where a room's roads run and how far a point lies from them: the room's floor (terrain.gdshader) and the land
// drawing the rooms not built in detail (world_terrain.gdshader) read the same lines, so a road runs on across the
// window's edge without a step. "All roads normally are way too straight": every road ran as a straight arm from
// the middle of each side it left by to the room's middle and turned there at a right angle, so from above the
// roads were the cells' grid. MapTerrain.road_parts() and road_line() are the same lines without the meander, for
// what is planted clear of them and for the tests (docs/current/map-layout.md, "Rooms as rectangles").
//
// A road on through the room from one side to the opposite one is one line from crossing to crossing: it leaves each
// crossing square to the side and eases over to the room's middle line (the bend, MapTerrain.road_bend()), and over
// that it meanders -- a sway over about nine units and a wobble over three and a half, stronger on some stretches
// of three or four rooms than on others, and none at the crossings, where it runs out square so that the two rooms
// meet without a kink. A road that turns from one side to the next, those two its only roads, runs straight in from
// each crossing and round a quarter circle between, a little wider on the inside of the bend. A road ending in the
// room, or meeting a road through it, is an arm to the middle, or to that road's middle line; where roads meet, the
// corners between them are rounded. The edge is ragged at two scales, a town's street less so.
//
// Everything is read off the point `q`, in units from the room's middle (x east, y south), the map position `p`
// (x east, y south, sixteen units to a cell: terrain.gdshader's own; the land builds it as vec2(cell.x, -cell.y) * 16),
// and `middle`, the map position of the room's middle. Its own hash and noise: a file included cannot call what the
// file including it defines after the line that includes it. The same whole-number hash as terrain.gdshader's
// cell_hash(), so the ragged edge is the one the floor drew before.

// One component of `v` by a variable index, as explicit selects: indexing a vector by a variable (v[i]) compiles to
// SPIR-V's OpVectorExtractDynamic, which some drivers' shader translation does not support yet ("OpVectorExtractDynamic
// is not supported yet" at the start, and a shader kind the warm-up could not make).
float road_pick(vec4 v, int i) {
	return i == 0 ? v.x : (i == 1 ? v.y : (i == 2 ? v.z : v.w));
}
bool road_pickb(bvec4 v, int i) {
	return i == 0 ? v.x : (i == 1 ? v.y : (i == 2 ? v.z : v.w));
}
vec4 road_set4(vec4 v, int i, float x) {
	return vec4(i == 0 ? x : v.x, i == 1 ? x : v.y, i == 2 ? x : v.z, i == 3 ? x : v.w);
}

#include "res://src/runtime/world/shaders/hash_noise.gdshaderinc"

float road_line_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	ivec2 c = ivec2(i);
	return mix(mix(cell_hash(c), cell_hash(c + ivec2(1, 0)), f.x),
		mix(cell_hash(c + ivec2(0, 1)), cell_hash(c + ivec2(1, 1)), f.x), f.y);
}

// How far the meander grows in from a crossing, in units: none at the crossing, where both rooms' ends of the road
// meet square to their side, and all of it this far in.
const float ROAD_LINE_SETTLE = 3.0;
// Over how many units the corners between two roads that meet are rounded.
const float ROAD_LINE_JOIN = 1.2;
// The radius a road turns round from one side to the next; a footpath's, tighter; and how much wider it is on the
// inside of the bend, where carts cut the corner.
const float ROAD_LINE_CORNER = 4.0;
const float ROAD_LINE_TRAIL_CORNER = 3.0;
const float ROAD_LINE_WIDEN = 0.6;
// How much a road's width breathes along it, either way.
const float ROAD_LINE_BREATH = 0.12;
// How far past the furthest a road can reach a point lies before its distance is worked out only roughly, without the
// meander's noise: further than the corners between roads are rounded and the edge frays.
const float ROAD_LINE_FAR = 1.5;

// How far a road of `style` (0 a footpath, 1 an earth road, 2 a stony one, 3 a town's street) wanders from its line
// at most: a street keeps to it.
float road_line_amplitude(float style) {
	return style > 2.5 ? 0.0 : style > 1.5 ? 0.8 : style > 0.5 ? 1.1 : 0.6;
}

// The style of a road `width` wide (MapPresentation.ROAD_WIDTH: a footpath 1.6, a stony road 2.8, an earth road 3.6,
// a street 3.8): the land knows a room's roads by their widths alone.
float road_line_style(float width) {
	return width < 2.2 ? 0.0 : width < 3.2 ? 2.0 : width < 3.7 ? 1.0 : 3.0;
}

// How far a road's middle meanders off its line at `s` along it, from -1 to 1 before its amplitude: two octaves
// along it, times a gain from a quarter to one over stretches of three or four rooms, so that one stretch runs
// nearly straight and the next meanders. `row` is where the line lies across the axis it runs along, so that roads
// side by side wander apart.
float road_line_meander(float s, float row) {
	float sway = (road_line_noise(vec2(s / 9.0, row * 0.37 + 3.1)) - 0.5) * 2.0;
	float wobble = (road_line_noise(vec2(s / 3.5, row * 0.53 + 17.9)) - 0.5) * 2.0;
	float gain = mix(0.25, 1.0, smoothstep(0.3, 0.7, road_line_noise(vec2(s * 0.02 + 41.3, row * 0.02 + 7.7))));
	return clamp((sway * 0.72 + wobble * 0.28) * 1.35, -1.0, 1.0) * gain;
}

// How much wider or narrower than its width a road is at `s` along it.
float road_line_breath(float s, float row) {
	return 1.0 + (road_line_noise(vec2(s * 0.09 + 5.7, row * 0.09 + 23.5)) - 0.5) * 2.0 * ROAD_LINE_BREATH;
}

// The bend of a road leaving its side `offset` off the side's middle, `along` from the room's middle towards that
// side (MapTerrain.road_bend(), the same curve): square to the side at the crossing, `extent` from the middle, for half
// the road's width, and eased over to the middle line by the room's middle.
float road_line_bend(float offset, float extent, float width, float along) {
	float bend = max(extent - width * 0.5, extent * 0.5);
	float t = clamp(along / bend, 0.0, 1.0);
	return offset * t * t * (3.0 - 2.0 * t);
}

// Two roads' distances joined, their inner corners rounded over ROAD_LINE_JOIN.
float road_line_join(float a, float b) {
	float h = clamp(0.5 + 0.5 * (b - a) / ROAD_LINE_JOIN, 0.0, 1.0);
	return mix(b, a, h) - ROAD_LINE_JOIN * h * (1.0 - h);
}

// How far a road's edge frays in and out, at the map position `p`: a fine fraying, which gives way where a pixel
// covers more than it, and a slow sway of the verge; a town's street keeps a clean edge.
float road_line_ragged(vec2 p, float style, float pixel) {
	if (style > 2.5) {
		return (road_line_noise(p * 2.1) - 0.5) * 0.035;
	}
	return (road_line_noise(p * 2.1) - 0.5) * 0.28 * (1.0 - smoothstep(0.25, 0.7, pixel * 2.1))
		+ (road_line_noise(p * 0.4 + 8.0) - 0.5) * 0.6;
}

// The middle of a road on through the room along one axis, at `u` along it from the room's middle (`s` the map
// position there along the axis): the bend from the crossing on each half, and the meander over it.
float road_line_through(float u, float s, float row, float extent, float low_offset, float high_offset, float low_width,
		float high_width, float amplitude) {
	float line_base = u < 0.0 ? road_line_bend(low_offset, extent, low_width, -u) : road_line_bend(high_offset, extent, high_width, u);
	return line_base + amplitude * road_line_meander(s, row) * smoothstep(0.0, ROAD_LINE_SETTLE, extent - abs(u));
}

// A road on through the room from side `low` (west or north) to side `high` (east or south), `u` along its axis from
// the middle and `v` across it: how far the point lies outside its edge, and its middle line's place across the axis
// here (`centre`), for a road meeting it.
float road_line_through_field(float u, float v, float s, float row, float extent, int low, int high, vec4 widths, vec4 edges,
		vec4 styles, vec4 offsets, out float across, out float width, out float style, out float centre) {
	float amplitude = mix(road_line_amplitude(road_pick(styles, low)), road_line_amplitude(road_pick(styles, high)), smoothstep(-extent, extent, u));
	int near = u < 0.0 ? low : high;
	style = road_pick(styles, near);
	// Far off the road, how far at the least, without the meander's noise: most of a room is.
	float plain = u < 0.0 ? road_line_bend(road_pick(offsets, low), extent, road_pick(widths, low), -u) : road_line_bend(road_pick(offsets, high), extent, road_pick(widths, high), u);
	float outer = max(road_line_amplitude(road_pick(styles, low)), road_line_amplitude(road_pick(styles, high)))
		+ max(max(road_pick(widths, low), road_pick(widths, high)), max(road_pick(edges, low), road_pick(edges, high))) * 0.5 * (1.0 + ROAD_LINE_BREATH);
	if (abs(v - plain) > outer + ROAD_LINE_FAR) {
		centre = plain;
		across = v - plain;
		width = road_pick(widths, near);
		return abs(v - plain) - outer;
	}
	centre = road_line_through(u, s, row, extent, road_pick(offsets, low), road_pick(offsets, high), road_pick(widths, low), road_pick(widths, high), amplitude);
	float ahead = road_line_through(u + 0.25, s + 0.25, row, extent, road_pick(offsets, low), road_pick(offsets, high), road_pick(widths, low), road_pick(widths, high), amplitude);
	float rise = (ahead - centre) / 0.25;
	across = (v - centre) / sqrt(1.0 + rise * rise);
	float wide = mix(road_pick(widths, low), road_pick(widths, high), smoothstep(-2.0, 2.0, u)) * road_line_breath(s, row);
	width = mix(wide, road_pick(edges, near), smoothstep(extent - 4.5, extent, abs(u)));
	return abs(across) - width * 0.5;
}

// A road that turns from the west or east side `h` to the north or south side `v`, those two the room's only roads:
// straight in from each crossing and round a quarter circle between. Worked in a frame turned so the two sides are the
// west and the north.
float road_line_corner_field(vec2 q, vec2 middle, vec2 extent, int h, int v, vec4 widths, vec4 edges, vec4 styles,
		vec4 offsets, out float across, out float width, out float style) {
	vec2 turn = vec2(h == 0 ? 1.0 : -1.0, v == 1 ? 1.0 : -1.0);
	vec2 at = q * turn;
	// Where the two lines would meet: the north or south road's line across x, the west or east road's across y.
	vec2 corner = vec2(road_pick(offsets, v), road_pick(offsets, h)) * turn;
	float radius = road_pick(styles, h) < 0.5 && road_pick(styles, v) < 0.5 ? ROAD_LINE_TRAIL_CORNER : ROAD_LINE_CORNER;
	radius = clamp(min(corner.x + extent.x, corner.y + extent.y) - 1.0, 0.0, radius);
	vec2 hub = corner - vec2(radius);
	// How far the point lies off the line, outwards from the bend, and how far round from the one road to the other.
	float off;
	float round_to = 0.0;
	if (at.x > hub.x && at.y > hub.y) {
		vec2 d = at - hub;
		off = length(d) - radius;
		round_to = 1.0 - atan(max(d.y, 0.0), max(d.x, 1e-4)) / 1.5707963;
	} else if (at.y > hub.y || (at.x <= hub.x && abs(at.y - corner.y) <= abs(at.x - corner.x))) {
		off = at.y - corner.y;
	} else {
		off = at.x - corner.x;
		round_to = 1.0;
	}
	style = round_to < 0.5 ? road_pick(styles, h) : road_pick(styles, v);
	// Far off the road, how far at the least, without the meander's noise.
	float outer = max(road_line_amplitude(road_pick(styles, h)), road_line_amplitude(road_pick(styles, v))) + ROAD_LINE_WIDEN
		+ max(max(road_pick(widths, h), road_pick(widths, v)), max(road_pick(edges, h), road_pick(edges, v))) * 0.5 * (1.0 + ROAD_LINE_BREATH);
	if (abs(off) > outer + ROAD_LINE_FAR) {
		across = off;
		width = mix(road_pick(widths, h), road_pick(widths, v), round_to);
		return abs(off) - outer;
	}
	// The meander, along the way round (x - y grows from the one crossing to the other), none at either crossing.
	float s = at.x - at.y;
	float row = middle.x * 0.73 + middle.y * 1.37;
	float amplitude = mix(road_line_amplitude(road_pick(styles, h)), road_line_amplitude(road_pick(styles, v)), round_to);
	float settle = smoothstep(0.0, ROAD_LINE_SETTLE, min(at.x + extent.x, at.y + extent.y));
	across = off - amplitude * road_line_meander(s, row) * settle;
	float wide = mix(road_pick(widths, h), road_pick(widths, v), round_to) * road_line_breath(s, row);
	wide = mix(wide, road_pick(edges, h), smoothstep(extent.x - 4.5, extent.x, -at.x));
	width = mix(wide, road_pick(edges, v), smoothstep(extent.y - 4.5, extent.y, -at.y));
	// Wider on the inside of the bend, through it and a little before and after.
	float bent = (1.0 - smoothstep(0.0, 2.0, hub.x - at.x)) * (1.0 - smoothstep(0.0, 2.0, hub.y - at.y)) * step(0.01, radius);
	return across < 0.0 ? -across - width * 0.5 - ROAD_LINE_WIDEN * bent : across - width * 0.5;
}

// A road leaving side `k` that ends in the room, or meets a road on through it (`junction`, that road's middle line,
// how far along towards `k` it lies here; `capped` whether there is one): from its crossing to the middle, round at
// its end, or to that road's middle line.
float road_line_arm_field(vec2 q, vec2 p, vec2 middle, vec2 extent, int k, vec4 widths, vec4 edges, vec4 styles,
		vec4 offsets, bool capped, float junction, out float across, out float width, out float style, out float ruts) {
	bool west_east = k % 2 == 0;
	float toward = k < 2 ? -1.0 : 1.0;
	float u = (west_east ? q.x : q.y) * toward;
	float v = west_east ? q.y : q.x;
	float s = west_east ? p.x : p.y;
	float row = west_east ? middle.y : middle.x;
	float arm_extent = west_east ? extent.x : extent.y;
	float amplitude = road_line_amplitude(road_pick(styles, k));
	float start = capped ? junction : 0.0;
	style = road_pick(styles, k);
	// Far off the road, or well behind where it ends, how far at the least, without the meander's noise.
	float plain = road_line_bend(road_pick(offsets, k), arm_extent, road_pick(widths, k), u);
	float outer = amplitude + max(road_pick(widths, k), road_pick(edges, k)) * 0.5 * (1.0 + ROAD_LINE_BREATH);
	if (abs(v - plain) > outer + ROAD_LINE_FAR || u < start - outer - ROAD_LINE_FAR) {
		across = v - plain;
		width = road_pick(widths, k);
		ruts = 0.0;
		return max(abs(v - plain) - outer, start - u - outer);
	}
	float settle = smoothstep(0.0, ROAD_LINE_SETTLE, arm_extent - u);
	float line = road_line_bend(road_pick(offsets, k), arm_extent, road_pick(widths, k), u) + amplitude * road_line_meander(s, row) * settle;
	float ahead = road_line_bend(road_pick(offsets, k), arm_extent, road_pick(widths, k), u + 0.25)
		+ amplitude * road_line_meander(s + 0.25 * toward, row) * smoothstep(0.0, ROAD_LINE_SETTLE, arm_extent - u - 0.25);
	float rise = (ahead - line) / 0.25;
	across = (v - line) / sqrt(1.0 + rise * rise);
	float wide = road_pick(widths, k) * road_line_breath(s, row);
	width = mix(wide, road_pick(edges, k), smoothstep(arm_extent - 4.5, arm_extent, u));
	// The ruts fade out towards where it ends or meets the other road, so that they do not cross its own.
	ruts = smoothstep(-0.1 * width, 0.45 * width, u - start);
	if (capped) {
		return max(abs(across) - width * 0.5, start - u);
	}
	return length(vec2(max(-u, 0.0), across)) - width * 0.5;
}

// How far the point `q` lies outside the edge of a room's roads (negative inside), and, of the road nearest it, how
// far it lies from its middle line (`across`), how wide the road is there (`width`), its style (`style`) and how
// strongly its ruts show (`ruts`: fully along a road, fading out where a road ends or meets another). `extent` is how
// far the room's sides are from its middle, x and y; each side -- west, north, east, south -- has a road `widths`
// wide (none where 0), `edges` wide where it leaves, of `styles`, crossing into the next room at `offsets` along its
// side from the side's middle (x on a north or south side, y on a west or east one). `pixel` is how much ground a
// pixel covers here.
float road_line_field(vec2 q, vec2 p, vec2 middle, vec2 extent, vec4 widths, vec4 edges, vec4 styles, vec4 offsets,
		float pixel, out float across, out float width, out float style, out float ruts) {
	across = 0.0;
	width = 0.0;
	style = 0.0;
	ruts = 1.0;
	bool west = widths.x > 0.0;
	bool north = widths.y > 0.0;
	bool east = widths.z > 0.0;
	bool south = widths.w > 0.0;
	int count = int(west) + int(north) + int(east) + int(south);
	if (count == 0) {
		return 1e4;
	}
	float field = 1e4;
	float best = 1e4;
	float part_across;
	float part_width;
	float part_style;
	float part_ruts;
	bool west_east = west && east;
	bool north_south = north && south;
	// The middle lines of the roads through, across their axes here, for the roads that meet them.
	float centre_we = 0.0;
	float centre_ns = 0.0;
	if (west_east) {
		float d = road_line_through_field(q.x, q.y, p.x, middle.y, extent.x, 0, 2, widths, edges, styles, offsets,
			part_across, part_width, part_style, centre_we);
		field = road_line_join(field, d);
		if (d < best) {
			best = d;
			across = part_across;
			width = part_width;
			style = part_style;
			ruts = 1.0;
		}
	}
	if (north_south) {
		float d = road_line_through_field(q.y, q.x, p.y, middle.x, extent.y, 1, 3, widths, edges, styles, offsets,
			part_across, part_width, part_style, centre_ns);
		field = road_line_join(field, d);
		if (d < best) {
			best = d;
			across = part_across;
			width = part_width;
			style = part_style;
			ruts = 1.0;
		}
	}
	if (count == 2 && !west_east && !north_south) {
		int h = west ? 0 : 2;
		int v = north ? 1 : 3;
		field = road_line_corner_field(q, middle, extent, h, v, widths, edges, styles, offsets, across, width, style);
		ruts = 1.0;
	} else {
		for (int k = 0; k < 4; k++) {
			if (road_pick(widths, k) <= 0.0 || (k % 2 == 0 && west_east) || (k % 2 == 1 && north_south)) {
				continue;
			}
			// A west or east road meets the road through from north to south, a north or south one the road from west to
			// east: that road's middle line, in this road's own reckoning from the room's middle towards its side.
			bool capped = k % 2 == 0 ? north_south : west_east;
			float junction = (k % 2 == 0 ? centre_ns : centre_we) * (k < 2 ? -1.0 : 1.0);
			float d = road_line_arm_field(q, p, middle, extent, k, widths, edges, styles, offsets, capped, junction,
				part_across, part_width, part_style, part_ruts);
			field = road_line_join(field, d);
			if (d < best) {
				best = d;
				across = part_across;
				width = part_width;
				style = part_style;
				ruts = part_ruts;
			}
		}
	}
	// Well off every road the edge's fraying changes nothing.
	if (field > 1.0) {
		return field;
	}
	return field + road_line_ragged(p, style, pixel);
}
