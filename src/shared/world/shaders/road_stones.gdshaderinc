// Stones with depth (FEAT.248 roads step 2): the one height field every made way's and street's stones are drawn from, on the land
// (road_surface.gdshaderinc: the bake's paved, broken, cobbled, gravel and stony ways) and on the rooms' own floors
// (the floor shader: a town's paved, cobbled and broken streets, tiles and marble). Two systems drew them before: the land
// a height field, the floors a flat pattern at a third of its contrast, which the user called "carpet, like a drawing on the floor".
//
//   the lays      flags and setts in courses (each course its own height and stones' length, the courses bending a little), long setts,
//                 irregular flags (each its own polygon), gravel bedded in packed earth and rocks embedded in a stony track: the
//                 kinds below. Each point is a RoadStone: its height (0 the joint's dirt, 1 the highest crown), how much of it is a
//                 stone's face, a crack across it, the stone's own lots and how far in from its arris it lies.
//   the look      road_stones_look(): the colour as a factor on the surface's own (about 1 on the mean) from the height: each stone its
//                 shade, cool or warm, its grain and lichen, worn crowns lighter, the joints' dirt and moss by the wear, their ambient
//                 occlusion and the shadows the stones cast under the relief's light (SLOPE_LIGHT_FROM), all in the colour, so a floor
//                 or a land texel without Fine ground has them too; and the normal's slope from the height's gradient.
//   the parallax  road_stones_march(): where the eye's ray meets the height under the crowns, for the near camera behind Fine ground.
//
// The includer defines `vec4 stones_noise(vec2 uv)` first: the world's noise texture at `uv` (tiled, its finest mip), which the land
// reads as noise_map and the rooms as the global sea_noise; cell_hash() (hash_noise.gdshaderinc) and SLOPE_LIGHT_FROM
// (slope_light.gdshaderinc) before it too. Coordinates are world units (the figure is 1.7 tall), x east and y south.
#ifndef ROAD_STONES_INCLUDED
#define ROAD_STONES_INCLUDED

const int ROAD_STONES_NONE = 0;
// flagstones in courses, about 0.45-0.85 units long in courses of about 0.46
const int ROAD_STONES_FLAGS = 1;
// cobble setts about 0.25 by 0.2
const int ROAD_STONES_COBBLES = 2;
// long setts, about 0.42 by 0.17: a street of dressed stone laid in long narrow courses
const int ROAD_STONES_LONG_SETTS = 3;
// irregular flags: each a polygon of its own size, joints every way
const int ROAD_STONES_RANDOM_FLAGS = 4;
// gravel: small stones bedded in packed earth, a few larger
const int ROAD_STONES_GRAVEL = 5;
// rocks embedded in the earth of a stony track
const int ROAD_STONES_ROCKS = 6;
// fieldstones, round cobbles: irregular rounded stones of mixed sizes, packed with earth and moss between, each domed (the user,
// 2026-11-17: "maybe we should try some more irregular round stones?"): an old road's, a country lane's cobbles
const int ROAD_STONES_FIELD = 7;
const int ROAD_STONES_STREET_FLAGS = 8;
const float STREET_FLAG_RATIO = 0.58;

// The stone of a town's street (sRGB): the one source both the rooms' street floors (the floor shader) and the land's way of
// cut stone beside them (road_surface.gdshaderinc, COVER_ROAD_FLAGSTONES and COVER_ROAD_SETTS) lay, with the same stones at the same size,
// so the floor and the land's street join as one (roads-3, the user 2026-11-18: "the same stone, colour and scale as the town floor").
// The flags' and the setts' mean as the floors drew them over a town's ground before.
const vec3 STREET_FLAGS_SRGB = vec3(0.455, 0.442, 0.41);
const vec3 STREET_SETTS_SRGB = vec3(0.45, 0.437, 0.405);
const float STREET_TONE_POWER = 2.2;
vec3 street_stone_srgb(int kind) {
	return kind == ROAD_STONES_COBBLES ? STREET_SETTS_SRGB : STREET_FLAGS_SRGB;
}
const float STREET_TONE_POWER = 2.2;
vec3 street_tone(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(STREET_TONE_POWER));
}
// The wear a town's kept street is laid with (x moss and grass in the joints, y a share cracked, z a share gone), floor and land alike.
const vec3 STREET_STONE_WEAR = vec3(0.18, 0.08, 0.008);
// The street's broad mottling (a factor about 1): the same function of the place on the floor and on the land.
float street_mottle(vec2 xz) {
	return 0.9 + stones_noise(xz / 9.0 + vec2(0.29, 0.61)).r * 0.2;
}

bool road_stones_flags(int kind) {
	return kind == ROAD_STONES_FLAGS || kind == ROAD_STONES_STREET_FLAGS;
}

float road_stone_unit(int kind) {
	return kind == ROAD_STONES_STREET_FLAGS ? STREET_FLAG_RATIO : 1.0;
}

bool road_stones_in_courses(int kind) {
	return road_stones_flags(kind) || kind == ROAD_STONES_COBBLES || kind == ROAD_STONES_LONG_SETTS;
}

bool road_stones_domed(int kind) {
	return kind == ROAD_STONES_COBBLES || kind == ROAD_STONES_LONG_SETTS || kind == ROAD_STONES_GRAVEL || kind == ROAD_STONES_ROCKS
		|| kind == ROAD_STONES_FIELD;
}

// Stones scattered in a bed of earth rather than laid edge to edge or in courses: their joints are the bed's packed earth.
bool road_stones_bedded(int kind) {
	return kind == ROAD_STONES_GRAVEL || kind == ROAD_STONES_ROCKS || kind == ROAD_STONES_FIELD;
}

// A course's height (units) and a stone's mean length along it; for the scattered kinds the lattice's cell, twice.
vec2 road_stone_size(int kind) {
	return kind == ROAD_STONES_COBBLES ? vec2(0.25, 0.2)
		: kind == ROAD_STONES_LONG_SETTS ? vec2(0.42, 0.17)
		: kind == ROAD_STONES_RANDOM_FLAGS ? vec2(0.52)
		: kind == ROAD_STONES_GRAVEL ? vec2(0.085)
		: kind == ROAD_STONES_ROCKS ? vec2(0.42)
		: kind == ROAD_STONES_FIELD ? vec2(0.27) : vec2(0.64, 0.46) * road_stone_unit(kind);
}

// The size a stone reads at: the course's height, the lattice's cell; the look fades to its mean past a pixel of about twice it.
float road_stone_scale(int kind) {
	return road_stone_size(kind).y;
}

// How deep the joints lie under the crowns (units, the figure 1.7 tall): the relief's and the parallax's depth. Deep enough to read
// as volume from the play camera too (the user, 2026-11-17: "still no volume feeling"): setts domed some 7 cm over their joints,
// fieldstones 9.
float road_stone_depth(int kind) {
	return kind == ROAD_STONES_COBBLES ? 0.072
		: kind == ROAD_STONES_LONG_SETTS ? 0.065
		: kind == ROAD_STONES_GRAVEL ? 0.03
		: kind == ROAD_STONES_ROCKS ? 0.12
		: kind == ROAD_STONES_FIELD ? 0.075 : 0.06 * road_stone_unit(kind);
}

float road_course_y(vec2 xz, float course) {
	vec2 grid = xz / (course * vec2(4.5, 1.0));
	vec2 f = fract(grid);
	vec4 corners = lattice_hash(ivec2(floor(grid)));
	vec2 offsets = mix(corners.xz, corners.yw, smoothstep(0.0, 1.0, f.x));
	return xz.y + course * 0.42 * (mix(offsets.x, offsets.y, f.y) - 0.5);
}

// The joint at the start of stone `col` of course `row`, in stones' lengths from the lattice's own: each joint shifted on its own, so
// a course's stones are of mixed lengths (half to one and a half the course's) and no column of joints lines up from course to course.
float road_joint_shift(int col, int row) {
	return (cell_hash(ivec2(col, row) + ivec2(3307, 811)) - 0.5) * 0.5;
}

// The stone `xz` lies in (its cell, joint included): its id, `len` its length and `p` the point from the cell's middle. The scattered
// kinds: the nearest of the lattice's jittered points, `len` the cell, and `edge` (out) how far the Voronoi edge to the next is.
ivec2 road_stone_scatter(vec2 xz, float cell, out vec2 p, out float edge) {
	vec2 g = xz / cell;
	vec2 cell0 = floor(g);
	vec2 f = g - cell0;
	ivec2 b = ivec2(cell0);
	float d1 = 1e9;
	float d2 = 1e9;
	ivec2 best = b;
	vec2 o1 = vec2(0.5);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			ivec2 c = b + ivec2(i, j);
			vec2 o = vec2(float(i), float(j)) + 0.12 + 0.76 * vec2(cell_hash(c + ivec2(17, 31)), cell_hash(c + ivec2(59, 7)));
			vec2 r = o - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				best = c;
				o1 = o;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	p = (f - o1) * cell;
	// (F2 - F1) / 2 of the distances: about the way to the edge between the two nearest, a little under it off the line between them
	edge = (sqrt(d2) - sqrt(d1)) * 0.5 * cell;
	return best;
}

// Fieldstones' point, bent by the place's noise so their sizes change from patch to patch (about 0.75 to 1.3 of the cell). The
// bend must stay gentle (its slope well under 1, each octave of the texture's fbm adding its own): bent harder, or by the cellular
// channel, the space folded and the lattice came out as crumpled foil of splinters, no stones.
vec2 road_field_point(vec2 xz) {
	return xz + (stones_noise(xz / 16.0 + vec2(0.43, 0.27)).rb - 0.5) * 0.14;
}

ivec2 road_stone_cell(vec2 xz, int kind, out float len, out vec2 p) {
	vec2 size = road_stone_size(kind);
	if (!road_stones_in_courses(kind)) {
		float edge;
		len = size.x;
		return road_stone_scatter(kind == ROAD_STONES_FIELD ? road_field_point(xz) : xz, size.x, p, edge);
	}
	float cy = road_course_y(xz, size.y);
	float row = floor(cy / size.y);
	float rh = cell_hash(ivec2(int(row), 7919));
	len = size.x * (road_stones_flags(kind) ? mix(0.72, 1.32, rh) : mix(0.82, 1.2, rh));
	float along = xz.x + cell_hash(ivec2(int(row), 104729)) * len;
	float col = floor(along / len);
	float f = along / len - col;
	if (f < road_joint_shift(int(col), int(row))) {
		col -= 1.0;
	} else if (f >= 1.0 + road_joint_shift(int(col) + 1, int(row))) {
		col += 1.0;
	}
	float from = col + road_joint_shift(int(col), int(row));
	float to = col + 1.0 + road_joint_shift(int(col) + 1, int(row));
	p = vec2(along - (from + to) * 0.5 * len, cy - (row + 0.5) * size.y);
	len *= to - from;
	return ivec2(int(col), int(row));
}

// The middle of the stone `xz` lies in (road_stone_cell()), for what is decided a whole stone at a time.
vec2 road_stone_middle(vec2 xz, int kind) {
	float len;
	vec2 p;
	road_stone_cell(xz, kind, len, p);
	return xz - p;
}

struct RoadStone {
	float h;        // the height there, 0 (the joint's dirt) to 1 (the highest crown)
	float stone;    // how much of the point is a stone's face (not a joint or a stone's hole)
	float crack;    // how much of it is a crack across the stone
	vec3 hash;      // the stone's own lots
	float edge;     // how far into the stone the point lies (0 at its arris, 1 past its rounding)
	float foot;     // how close outside a stone the point lies (1 at its foot, 0 some 5 cm off): the bed's occlusion there
};

// The stones as a height field (2026-11-17, the user at 12610 Road of the Smiths: "bad looking from almost all distances, nearly no
// character and no depth"; the paved kind everywhere): each stone its own height and a slight tilt, a worn domed top (setts more
// domed), rounded arrises, corners chipped, its outline a little ragged, some long flags split in two, deep joints filled with dirt and
// moss (more by the wear), some stones cracked and a few gone. `wear`: x moss and grass in the joints, y a share cracked, z a share
// gone. Gravel and rocks are domed stones in a bed of earth that stands a little higher than a paved joint.
RoadStone road_stone_at(vec2 xz, int lay, vec3 wear, float world_pixel) {
	RoadStone r;
	float unit = road_stone_unit(lay);
	int kind = lay == ROAD_STONES_STREET_FLAGS ? ROAD_STONES_FLAGS : lay;
	float pixel = world_pixel / unit;
	vec2 size = road_stone_size(kind);
	bool courses = road_stones_in_courses(kind);
	bool domed = road_stones_domed(kind);
	float joint = courses ? (kind == ROAD_STONES_FLAGS ? 0.021 : 0.016) : 0.03;
	float aa = max(pixel, 0.002) * 0.7;
	float sd;
	vec2 p;
	vec2 b;
	ivec2 id;
	float fill = 0.1;
	if (courses) {
		float len;
		id = road_stone_cell(xz, lay, len, p);
		p /= unit;
		len /= unit;
		float hs = cell_hash(id + ivec2(4049, 2711));
		if (kind == ROAD_STONES_FLAGS && len > size.y * 1.35 && hs < 0.4) {
			float cut = (fract(hs * 13.7) - 0.5) * (len - size.y);
			bool left = p.x < cut;
			float l2 = left ? (cut + len * 0.5) : (len * 0.5 - cut);
			p.x -= left ? (cut - l2 * 0.5) : (cut + l2 * 0.5);
			len = l2;
			id = ivec2(id.x * 2 + (left ? 0 : 1), id.y + 50000);
		}
		float h1c = cell_hash(id + ivec2(3571, 0));
		float h2c = cell_hash(id + ivec2(0, 6151));
		vec2 half_cell = vec2(len, size.y) * 0.5;
		vec2 fit = vec2(h1c, h2c);
		b = half_cell - joint * (0.55 + fit * 0.48);
		p -= joint * ((fit.yx - 0.5) * 0.58 + (fract(fit * 13.7) - 0.5) * 0.74 * p.yx / half_cell.yx);
		float round_r = min((kind == ROAD_STONES_FLAGS ? 0.048 : 0.055) * mix(0.6, 1.6, fract(hs * 7.31)), min(b.x, b.y) * 0.9);
		vec2 q = abs(p) - b + round_r;
		sd = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - round_r;
	} else {
		float edge;
		id = road_stone_scatter(kind == ROAD_STONES_FIELD ? road_field_point(xz) : xz, size.x, p, edge);
		float h0s = cell_hash(id + ivec2(811, 97));
		if (kind == ROAD_STONES_FIELD) {
			// a rounded stone filling most of its cell, its gap of earth wider or narrower by the stone
			sd = mix(0.035, 0.09, fract(h0s * 7.3)) * 0.5 - edge;
			// the stone's radius that way: from its middle out to its outline (the Voronoi edge less the gap)
			b = vec2(max(length(p) - sd, 0.01));
			fill = 0.12;
		} else if (kind == ROAD_STONES_RANDOM_FLAGS) {
			// a polygon each: the cell's Voronoi edge less half a joint
			sd = joint * 0.5 - edge;
			b = vec2(size.x * 0.45);
		} else {
			// a pebble or a rock: an ellipse at its own turn, clipped by its cell's edge so no two overlap; a rock blockier
			float a = h0s * 3.14159;
			vec2 u = vec2(cos(a), sin(a));
			vec2 pr = vec2(dot(p, u), dot(p, vec2(-u.y, u.x)));
			float rad = size.x * (kind == ROAD_STONES_ROCKS ? mix(0.2, 0.44, fract(h0s * 5.1)) : mix(0.26, 0.47, fract(h0s * 5.1)));
			b = rad * vec2(1.0, mix(0.6, 0.95, fract(h0s * 9.7)));
			vec2 pn0 = pr / b;
			float blocky = kind == ROAD_STONES_ROCKS ? 0.45 : 0.15;
			float shape = mix(length(pn0), max(abs(pn0.x), abs(pn0.y)) * 1.08, blocky);
			sd = max((shape - 1.0) * min(b.x, b.y), -edge + joint * 0.3);
			p = pr;
			// a rock lies only in some cells (earth and gravel between); a gravel cell always holds its stone
			if (kind == ROAD_STONES_ROCKS && fract(h0s * 3.3) > 0.55) {
				sd = 1.0;
			}
			fill = kind == ROAD_STONES_ROCKS ? 0.34 : 0.3;
		}
	}
	float h0 = cell_hash(id);
	float h1 = cell_hash(id + ivec2(3571, 0));
	float h2 = cell_hash(id + ivec2(0, 6151));
	r.hash = vec3(h0, h1, h2);
	// a chipped corner (one of the four, by the stone's lot): the corner cut off at a slant
	if (courses) {
		vec2 corner = vec2(fract(h1 * 5.3) < 0.5 ? -1.0 : 1.0, fract(h2 * 3.7) < 0.5 ? -1.0 : 1.0);
		if (fract(h0 * 11.3) < (kind == ROAD_STONES_FLAGS ? 0.45 : 0.25) && dot(sign(p + 1e-6), corner) > 1.5) {
			float chip = mix(0.04, 0.12, fract(h2 * 17.1)) * (kind == ROAD_STONES_FLAGS ? 1.0 : 0.6);
			sd = max(sd, (abs(p.x) + abs(p.y) - (b.x + b.y - chip)) * 0.7071);
		}
	}
	vec4 rubble = stones_noise(xz / 0.9 + vec2(0.31, 0.77));
	sd += (rubble.g - 0.5) * (kind == ROAD_STONES_GRAVEL ? 0.008 : (domed ? 0.018 : 0.026));
	float face = smoothstep(-aa, aa, -sd);
	// the top: worn down from a dome (setts, pebbles) or flat with a tilt (flags), each stone at its own height
	vec2 pn = p / max(b, vec2(0.01));
	float top = mix(0.72, 1.0, h2);
	if (kind == ROAD_STONES_FIELD) {
		// a round dome over the stone's own outline: by how far out from its middle the point lies towards its edge that way (the
		// edge's own distance made the dome a crease along every Voronoi line, which read as crumpled foil), a flatter worn crown
		float out_r = clamp(length(p) / b.x, 0.0, 1.0);
		top *= sqrt(max(1.0 - out_r * out_r * out_r, 0.0)) * 0.8 + 0.2;
	} else if (domed) {
		top *= 1.0 - (kind == ROAD_STONES_GRAVEL || kind == ROAD_STONES_ROCKS ? 0.45 : 0.42) * min(dot(pn, pn), 1.4);
	} else {
		top += dot(pn, vec2(h1, h0) - 0.5) * 0.18 - 0.08 * dot(pn, pn);
	}
	// the surface's own wear: hollows a few tenths of a unit across
	top -= stones_noise(xz / 1.3 + vec2(0.53, 0.19)).b * 0.12;
	float wear_r = (domed ? 0.07 : 0.05) * mix(0.7, 1.4, h1) * (kind == ROAD_STONES_GRAVEL ? 0.4 : (kind == ROAD_STONES_FIELD ? 1.3 : 1.0));
	if (courses) {
		wear_r *= mix(0.53, 0.92, h0);
	}
	r.edge = smoothstep(0.0, wear_r, -sd);
	fill += 0.08 * h1;
	// the bed between scattered stones: packed earth, uneven
	if (road_stones_bedded(kind)) {
		fill += (stones_noise(xz / 0.6 + vec2(0.17, 0.83)).r - 0.5) * 0.14;
	}
	float h = mix(fill, top, face * mix(0.35, 1.0, sqrt(r.edge)));
	// cracked (a line through the stone at its own angle) or gone (a hole of dirt and weeds): flags only crack, no pebble goes
	r.crack = 0.0;
	if (h1 < wear.y && (kind == ROAD_STONES_FLAGS || kind == ROAD_STONES_RANDOM_FLAGS)) {
		float a = h2 * 3.14159;
		vec2 n = vec2(cos(a), sin(a));
		float dl = abs(dot(p - (vec2(h0, h1) - 0.5) * b, n) + (stones_noise(xz / 0.5).r - 0.5) * 0.03);
		r.crack = (1.0 - smoothstep(0.005, 0.005 + aa * 1.5, dl)) * face * r.edge;
		h -= r.crack * 0.35;
	}
	if (kind != ROAD_STONES_GRAVEL && fract(h0 * 29.7) < wear.z * (kind == ROAD_STONES_FIELD ? 0.5 : 1.0)) {
		if (courses) {
			float detail = 1.0 - smoothstep(0.012, 0.06, pixel);
			vec2 fracture = vec2(h1 < 0.5 ? -1.0 : 1.0, h2 < 0.5 ? -1.0 : 1.0);
			float lip = smoothstep(0.16, 0.78, dot(pn, fracture) + (rubble.r - 0.5) * 1.6);
			float chips = mix(0.21, smoothstep(0.63, 0.82, rubble.a), detail);
			float silt = mix(0.5, rubble.b, detail);
			float fragments = r.edge * max(lip, chips * (0.52 + silt * 0.34));
			h = fill + r.edge * (0.06 + 0.11 * silt) + fragments * 0.41;
			face = fragments;
			r.crack = 0.0;
		} else {
			face = 0.0;
			h = fill * 0.8;
		}
	}
	r.foot = (1.0 - smoothstep(0.0, 0.05, sd)) * (1.0 - face);
	r.stone = face;
	r.h = h;
	return r;
}

// The heights road_stones_look() samples round a point: the gradient's two and the shadow's four (FIX.572: one loop of them).
const int ROAD_STONE_TAPS = 6;

float road_stone_height(vec2 xz, int kind, vec3 wear, float pixel) {
	return road_stone_at(xz, kind, wear, pixel).h;
}

// The stones' look at a point: rgb a factor on the surface's colour (about 1 on the mean), a the height (0.6 far off); `slope` the
// relief (x east, y south). Far off (a pixel past a stone and a half) they fade to their mean.
vec4 road_stones_look(vec2 xz, int kind, vec3 wear, float pixel, out vec2 slope) {
	slope = vec2(0.0);
	if (kind == ROAD_STONES_NONE) {
		return vec4(1.0, 1.0, 1.0, 0.5);
	}
	float scale = road_stone_scale(kind);
	// the stones fade to their mean only far off (a pixel past a course and a half): at the play and the orbit camera's middle distance
	// their courses still show; gravel's grain a little longer (its stones are small, the bed's tone shows them as a speckle)
	float fade = 1.0 - smoothstep(scale * (kind == ROAD_STONES_GRAVEL ? 1.0 : 0.7), scale * (kind == ROAD_STONES_GRAVEL ? 2.6 : 1.8), pixel);
	if (fade <= 0.0) {
		return vec4(1.0, 1.0, 1.0, 0.6);
	}
	RoadStone r = road_stone_at(xz, kind, wear, pixel);
	float depth = road_stone_depth(kind);
	// the normal from the height's gradient (a step of about a pixel, never under a hundredth of a unit; gravel's finer)
	float e = max(pixel, kind == ROAD_STONES_GRAVEL ? 0.004 : 0.008);
	// shadows the stones cast into their joints under the relief's light (north-west, lower than the hill shade's, about 30 degrees, so
	// a stone throws about twice its height): the height marched towards it in four steps, at the point the parallax moved, so near the
	// camera they are the parallax's self-shadowing, and in the colour, so the play camera and the land bake have them too
	vec2 to_light = normalize(SLOPE_LIGHT_FROM.xz);
	float climb = SLOPE_LIGHT_FROM.y / length(SLOPE_LIGHT_FROM.xz) * 0.6;
	float shade = 0.0;
	float shade_step = depth / climb * 0.3;
	// The six heights round the point (two for the gradient, four towards the light) in ONE loop the GPU's compiler cannot unroll (its
	// count is not known when it compiles): each road_stone_at() inlined is a whole stone, and six of them per look, many looks per
	// shader, made the compiled shader several times bigger (FIX.572: a smaller shader compiles sooner).
	float hx = r.h;
	float hz = r.h;
	int taps = ROAD_STONE_TAPS + int(min(pixel, 0.0));
	for (int i = 0; i < taps; i++) {
		vec2 at = i == 0 ? vec2(e, 0.0) : (i == 1 ? vec2(0.0, e) : to_light * (shade_step * float(i - 1)));
		float h = road_stone_height(xz + at, kind, wear, pixel);
		if (i == 0) {
			hx = h;
		} else if (i == 1) {
			hz = h;
		} else {
			float t = shade_step * float(i - 1);
			float above = (h - r.h) * depth - t * climb;
			// (a soft threshold: a narrow one drew the steps as contour stripes over the round domes)
			shade = max(shade, smoothstep(-depth * 0.05, depth * 0.4, above) * (1.0 - 0.12 * float(i - 2)));
		}
	}
	vec2 grad = vec2(hx - r.h, hz - r.h) / e * depth;
	slope = -grad * (1.0 - smoothstep(scale * 0.2, scale * 1.1, pixel)) * fade;
	shade *= 1.0 - smoothstep(scale * 0.15, scale * 0.7, pixel);
	// the colour: each stone its shade, cool or warm, some darker; its grain; lichen on some; worn crowns a little lighter
	vec3 hsh = r.hash;
	bool scattered = road_stones_bedded(kind);
	float tone = (scattered ? mix(0.82, 1.22, hsh.x) : mix(0.8, 1.16, hsh.x)) * (fract(hsh.y * 7.7) < 0.12 ? 0.82 : 1.0);
	vec3 face = (kind == ROAD_STONES_FIELD ? mix(vec3(0.98, 0.97, 0.98), vec3(1.07, 1.0, 0.91), hsh.y) : mix(vec3(0.93, 0.98, 1.06), vec3(1.07, 1.0, 0.91), hsh.y)) * tone;
	vec4 grain = stones_noise(xz / 0.35 + vec2(hsh.x, hsh.z));
	face *= mix(0.92, 1.07, grain.a);
	float lichen = smoothstep(0.62, 0.8, stones_noise(xz / 0.6 + hsh.zx * 3.0).r) * step(hsh.z, 0.35 + wear.x * 0.4)
		* (kind == ROAD_STONES_GRAVEL ? 0.0 : 1.0);
	face = mix(face, face * vec3(1.08, 1.06, 0.72), lichen * 0.7);
	// the stone's foot darker (the occlusion where it meets its joint or its bed), its worn crown lighter
	face *= mix(scattered ? 0.92 : 0.68, 1.04, r.edge) * mix(0.9, 1.08, clamp(r.h, 0.0, 1.0));
	// stones set in a bed of earth are stone, not earth: greyer and lighter than the way's own colour they are laid over
	// (fieldstones the land's own stone: an earthy grey-brown, warmer and lighter than the cool grey that read dark blue at 12610)
	if (scattered) {
		face *= kind == ROAD_STONES_GRAVEL ? vec3(1.06, 1.08, 1.14) : (kind == ROAD_STONES_FIELD ? vec3(1.24, 1.17, 1.06) : vec3(1.1, 1.14, 1.24));
	}
	face *= 1.0 - r.crack * 0.55;
	// the light on the stone's own slope (its domed top lit on the side towards the relief's light, dark on the far one), in the
	// colour, so the play camera and the land bake see the stones' volume too, not only the near normal
	vec2 rise = grad / max(1.0, length(grad));
	float facing = dot(-rise, normalize(SLOPE_LIGHT_FROM.xz)) * length(SLOPE_LIGHT_FROM.xz) / SLOPE_LIGHT_FROM.y;
	face *= clamp(1.0 + facing * (scattered ? 0.8 : 0.4), 0.6, 1.3);
	// the joints: dirt, with moss and grass in them by the wear, darkest deep down. A scattered lay's bed is the way's own earth
	// (the factor 1: what the bake laid there), stones set into it, its occlusion only close to their feet
	float moss = smoothstep(1.0 - wear.x, 1.0 - wear.x * 0.4, stones_noise(xz / 0.7 + vec2(0.13, 0.41)).g * 0.7 + hsh.z * 0.3);
	vec3 dirt = scattered ? vec3(1.0) * mix(0.92, 1.06, stones_noise(xz / 0.45 + vec2(0.61, 0.29)).a)
		: vec3(0.6, 0.53, 0.44);
	dirt = mix(dirt, dirt * vec3(0.85, 1.12, 0.7), moss * (kind == ROAD_STONES_FIELD ? 1.0 : (scattered ? 0.5 : 0.0)));
	if (!scattered) {
		dirt = mix(dirt, vec3(0.56, 0.68, 0.38), moss);
	}
	if (road_stones_in_courses(kind)) {
		float fines = grain.r;
		dirt *= mix(0.84, 1.28, fines);
		face = mix(face, dirt, (1.0 - r.edge) * (0.13 + 0.46 * fines));
	}
	vec3 c = mix(dirt, face, r.stone);
	// ambient occlusion: low places darker, the joints most (in a bed: only the ring at a stone's foot, where the bed meets it)
	float ao = scattered ? 1.0 - r.foot * 0.4 * (1.0 - r.stone) : mix(0.5, 1.0, smoothstep(0.05, 0.75, r.h));
	c *= ao * (1.0 - shade * 0.5);
	// over the mean of all that (measured as the faces' and joints' shares), so near the camera the way keeps the light it has far off
	// (in the land bake), and the stones only vary about it
	c /= kind == ROAD_STONES_COBBLES ? 0.8 : (kind == ROAD_STONES_LONG_SETTS ? 0.82 : (scattered ? 0.97 : 0.9));
	return vec4(mix(vec3(1.0), c, fade), mix(0.6, r.h, fade));
}

// Parallax near the camera (Fine ground's near detail): where the eye's ray, from `xz` on the ground towards the camera (`to_eye`,
// unit, world), meets the stones' height under the crowns, marched in `steps`. The point the stones are drawn at there.
vec2 road_stones_march(vec2 xz, int kind, vec3 wear, float pixel, vec3 to_eye, int steps) {
	if (kind == ROAD_STONES_NONE || steps <= 0) {
		return xz;
	}
	float depth = road_stone_depth(kind);
	vec2 dir = -to_eye.xz / max(to_eye.y, 0.2) * depth;
	float n = float(steps);
	float prev_gap = 0.0;
	float prev_t = 0.0;
	for (int i = 1; i <= steps; i++) {
		float t = float(i) / n;
		// how far under the crowns the ray is (t) against how far the stones are (1 - h)
		float gap = t - (1.0 - road_stone_height(xz + dir * t, kind, wear, pixel));
		if (gap >= 0.0) {
			float k = prev_gap / max(prev_gap - gap, 1e-5);
			return xz + dir * mix(prev_t, t, clamp(k, 0.0, 1.0));
		}
		prev_gap = gap;
		prev_t = t;
	}
	return xz + dir;
}

// How far from the camera (units) the parallax marches its full steps, and then half of them; none past.
const vec2 ROAD_STONES_PARALLAX_REACH = vec2(14.0, 30.0);

int road_stones_parallax_steps(float eye_away) {
	// (16 near: at 10 the round domes showed the steps as stripes)
	return eye_away < ROAD_STONES_PARALLAX_REACH.x ? 16 : (eye_away < ROAD_STONES_PARALLAX_REACH.y ? 8 : 0);
}

#endif
