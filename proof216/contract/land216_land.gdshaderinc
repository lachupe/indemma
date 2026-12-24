#ifndef WAYS
#define WAYS 2
#endif
// The near land from place pictures and material tiles: the proof's look (land_proof.gdshader @ d18560e011) with one copy of every repeated piece.
uniform sampler2DArray land_place : filter_linear, repeat_disable;
uniform vec2 place_first = vec2(0.0);
uniform int place_held = 0;
uniform vec4 place_shape = vec4(256.0, 4.0, 264.0, 14.0);
uniform ivec4 place_palette[27];
uniform ivec4 place_spots[27];
uniform sampler2DArray floor_look : filter_linear_mipmap_anisotropic, repeat_enable;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2DArray floor_slope : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform vec4 land_tile[64];
uniform vec4 land_mean[64];
uniform vec4 spot_row[75];
uniform vec4 way_row[360];
uniform vec4 earth_base;
uniform vec4 leaf_base;
uniform vec4 mud_base;
uniform vec4 sand_base;
uniform vec4 kerb_base[2];
uniform int rock_tile = 0;
uniform float crowns_mean = 0.5;
uniform float hollow_mean = 0.5;

// layers of a tile. 1 unit: 0-2 shares, 3 facts (sea or wet room or pool, any water, snow lies, bare rock), 4-6 tone near, far, cliff;
// 2 units, four quarters a layer: 7 spots (12 shares; reach near, reach far, bloom, surf), 8 way a, way b, marks a (light, litter, hollow, tree shade), marks b (country, paint ends, sand, mud)
const int P_SHARES = 0;
const int P_FACTS = 3;
const int P_TONE = 4;
const int P_SPOTS = 7;
const int P_WAYS = 8;
global uniform float water_detail;
const vec3 SEA_CAP = vec3(0.62, 0.68, 0.70);
const vec2 ROCK_LOW = vec2(0.7, 1.1);
const vec2 ROCK_HIGH = vec2(0.30, 0.52);
const float SEEP = 1.5;
const mat2 TURN = mat2(vec2(0.62, 0.48), vec2(-0.48, 0.62));

struct Ground {
	vec3 colour;
	vec2 slope;
	float height;
};

struct Eye {
	vec2 xz;
	vec2 dx;
	vec2 dy;
	float pixel;
};

vec4 grain(Eye e, float scale, vec2 seed) {
	float s = 1.0 / scale;
	return textureGrad(noise_map, e.xz * s + seed, e.dx * s, e.dy * s);
}

Ground material(int kind, vec2 xz, vec2 dx, vec2 dy) {
	vec4 tile = land_tile[kind];
	vec3 coord = vec3(xz * tile.y, tile.x);
	vec4 look = textureGrad(floor_look, coord, dx * tile.y, dy * tile.y);
	Ground g;
	g.colour = look.rgb * tile.z;
	g.height = look.a - tile.w;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	g.slope = (textureGrad(floor_slope, coord, dx * tile.y, dy * tile.y).rg - 0.5) * 6.4;
#else
	g.slope = vec2(0.0);
#endif
	return g;
}

void lay(inout Ground under, Ground over, float share) {
	float t = clamp(share + share * (1.0 - share) * SEEP * 2.0 * (over.height - under.height), 0.0, 1.0);
	under.colour = mix(under.colour, over.colour, t);
	under.slope = mix(under.slope, over.slope, t);
	under.height = mix(under.height, over.height, t);
}

vec3 in_light(vec4 base, float low, float high) {
	return base.rgb * clamp(base.a, low, high);
}

vec4 place(int layer, vec2 at) {
	return textureLod(land_place, vec3(at, float(layer)), 0.0);
}

// quarter q (0 to 3) of a 2-unit layer
vec4 quarter(int layer, vec2 at, int q) {
	return textureLod(land_place, vec3(at * 0.5 + vec2(float(q & 1), float(q >> 1)) * 0.5, float(layer)), 0.0);
}

float most_of(vec4 a, vec4 b, vec4 c) {
	vec4 m = max(max(a, b), c);
	return max(max(m.x, m.y), max(m.z, m.w));
}

// the three strongest grounds, over their own means
Ground grounds(int slot, vec2 at, int layer, Eye e, out vec3 ratio) {
	const vec4 STEP = vec4(0.0, 1.0, 2.0, 3.0);
	vec4 a = floor(place(layer, at) * 255.0 + 0.5) * 16.0 + STEP;
	vec4 b = floor(place(layer + 1, at) * 255.0 + 0.5) * 16.0 + STEP + 4.0;
	vec4 c = floor(place(layer + 2, at) * 255.0 + 0.5) * 16.0 + STEP + 8.0;
	Ground sum = Ground(vec3(0.0), vec2(0.0), 0.0);
	vec3 mean = vec3(0.0);
	float done = 0.0;
	for (int k = 0; k < 3 + KEEP_LOOP; k++) {
		float best = most_of(a, b, c);
		int key = int(best);
		float share = float(key >> 4) / 255.0;
		if (share <= 0.02) {
			break;
		}
		int kind = place_palette[slot * 3 + ((key & 15) >> 2)][key & 3];
		vec4 own = land_mean[kind];
		vec2 xz = e.xz;
		vec2 dx = e.dx;
		vec2 dy = e.dy;
		vec2 along = vec2(1.0, 0.0);
		if (own.a > 0.0) {
			// a crop: its tile lies along the rows of the cell's room
			vec2 r = e.xz / 16.0 + vec2(0.5 - world_box.x, world_box.y + 0.5);
			along = cover_row_dir(texelFetch(room_fields, ivec3(clamp(ivec2(floor(r)), ivec2(0), ivec2(world_box.zw) - 1), 1), 0));
			mat2 rows = mat2(vec2(along.x, -along.y), along.yx);
			xz = rows * xz;
			dx = rows * dx;
			dy = rows * dy;
		}
		Ground g = material(kind, xz, dx, dy);
		g.slope = g.slope.x * along + g.slope.y * vec2(-along.y, along.x);
		g.colour *= own.rgb;
		done += share;
		lay(sum, g, share / done);
		mean += own.rgb * share;
		a *= vec4(notEqual(a, vec4(best)));
		b *= vec4(notEqual(b, vec4(best)));
		c *= vec4(notEqual(c, vec4(best)));
	}
	ratio = done > 0.0 ? sum.colour / max(mean / done, vec3(0.02)) : vec3(1.0);
	return sum;
}

// steep rock: two sides, each read twice and turned
vec3 rock_ratio(vec3 n, vec3 dx, vec3 dy, out vec3 lean) {
	vec3 a = n * n;
	a *= a;
	bool east = a.x > a.z;
	float w = a.y / max(a.y + (east ? a.x : a.z), 1e-5);
	vec3 sum = vec3(0.0);
	lean = vec3(0.0);
	for (int k = 0; k < 4 + KEEP_LOOP; k++) {
		bool top = k > 1;
		float side = top ? w : 1.0 - w;
		if (side <= 0.02) {
			continue;
		}
		vec2 at = top ? world_at.xz : vec2(east ? world_at.z : world_at.x, -world_at.y);
		vec2 gx = top ? dx.xz : vec2(east ? dx.z : dx.x, -dx.y);
		vec2 gy = top ? dy.xz : vec2(east ? dy.z : dy.x, -dy.y);
		float turned = smoothstep(0.42, 0.58, textureLod(noise_map, at / 41.0, 0.0).g);
		float share = side;
		if ((k & 1) == 0) {
			share *= 1.0 - turned;
		} else {
			share *= turned;
			at = TURN * at + vec2(3.1, 7.7);
			gx = TURN * gx;
			gy = TURN * gy;
		}
		Ground g = material(rock_tile, at, gx, gy);
		float held = top ? 1.0 : 1.0 - smoothstep(0.25, 0.7, max(length(gx), length(gy)));
		sum += mix(vec3(1.0), g.colour, held) * share;
		g.slope *= share * held;
		lean += top ? vec3(g.slope.x, 0.0, g.slope.y) : (east ? vec3(0.0, -g.slope.y, g.slope.x) : vec3(g.slope.x, -g.slope.y, 0.0));
	}
	return sum;
}

vec3 face_bands(vec2 xz) {
	float pale = dot(face_kind, vec4(1.0));
	if (pale < 0.02) {
		return vec3(1.0);
	}
	vec4 broad = textureLod(noise_map, xz / 181.0 + vec2(0.37, 0.11), 0.0);
	float yy = world_at.y + (broad.r - 0.5) * 1.6 + (broad.g - 0.5) * 0.6;
	vec4 layer = textureLod(noise_map, vec2(yy / 6.7, 0.29) + xz * 0.0009, 0.0);
	float tone = smoothstep(0.25, 0.8, layer.r * 0.6 + layer.b * 0.4);
	vec4 kind = face_kind / pale;
	float light = dot(kind, mix(vec4(0.72, 0.66, 0.62, 0.86), vec4(1.28, 1.34, 1.38, 1.14), tone));
	float seam = 1.0 - smoothstep(0.0, 0.09, fract(yy / dot(kind, vec4(2.1, 1.6, 0.9, 3.2)) + layer.g * 0.35));
	light *= 1.0 - seam * dot(kind, vec4(0.07, 0.36, 0.12, 0.22));
	return vec3(mix(1.0, light, min(pale, 1.0)));
}

// flowers, stones, twigs: factor over the tone
vec3 spots(int slot, int layer, vec2 at, vec3 tone, Eye field_eye, vec4 told) {
	vec3 c = tone;
	float reach = mix(told.x, told.y, smoothstep(0.1, 0.25, field_eye.pixel));
	float bloom = told.z;
	for (int k = 0; k < 12 + KEEP_LOOP; k++) {
		int kind = place_spots[slot * 3 + (k >> 2)][k & 3];
		if (kind <= 0) {
			break;
		}
		float share = quarter(layer, at, k >> 2)[k & 3];
		if (share < 0.004) {
			continue;
		}
		vec4 size = spot_row[kind * 3];
		vec4 tint = spot_row[kind * 3 + 1];
		vec4 stone = spot_row[kind * 3 + 2];
		float n = grain(field_eye, size.x, size.zw).r * 0.62 + grain(field_eye, size.y, size.wz).r * 0.38;
		float open = clamp(1.0 - share, 0.02, 0.98);
		float cut = 0.5 + COVER_NOISE_SD * log(open / (1.0 - open)) / 1.702;
		float mask = smoothstep(cut - COVER_MASK_EDGE, cut + COVER_MASK_EDGE, n);
		if (mask <= 0.0) {
			continue;
		}
		float grainy = 1.0 + (grain(field_eye, 3.7, size.wz).r - 0.5) * 2.0 * COVER_ACCENT_GRAIN;
		bool flower = stone.a < 0.0;
		vec4 inner = grain(field_eye, flower ? 0.7 : 1.6, size.zw);
		vec3 target = c * tint.rgb * grainy;
		mask *= flower ? smoothstep(0.42, 0.62, inner.a) * mix(COVER_BLOOM_STRENGTH[0], COVER_BLOOM_STRENGTH[1], bloom) : (stone.a > 0.0 ? 1.0 : mix(0.55, 1.0, smoothstep(0.35, 0.65, inner.g)));
		if (stone.a > 0.0) {
			target = stone.rgb * grainy * clamp(dot(c, COVER_LUMA) / stone.a, 0.8, 1.2);
		}
		float light = dot(target, COVER_LUMA);
		target *= clamp(light, COVER_LIGHT_MIN, COVER_LIGHT_MAX) / max(light, 1e-4);
		c = mix(c, target, mask * tint.a * reach);
	}
	return c / max(tone, vec3(1e-3));
}

struct Bed {
	vec3 ground;
	float light;
	float litter;
	float sand;
	float mud;
	float pool;
	float d;
	float hw;
	vec2 across;
	float turn;
	vec4 nA;
	vec4 nB;
	vec4 nC;
};

// one way surface; row = (surface * 4 + condition) * 6
// 0: tile, soft, wander, ruts; 1: colour / its lightness, lightness; 2: lightest and darkest of the ground's, gaps, loose
// 3: crown, creep, shoulder, kerb held (0 none); 4: wet xyz, tile's strength; 5: paved, stone size, white kerb, grass all over
vec4 way_look(int row, Eye e, Bed b, out vec2 slope) {
	vec4 r0 = way_row[row];
	vec4 r1 = way_row[row + 1];
	vec4 r2 = way_row[row + 2];
	vec4 r5 = way_row[row + 5];
	float half_width = max(b.hw, 0.3);
	float u = b.d / half_width;
	float paved = r5.x;
	float ue = u + ((b.nB.r - 0.5) * 0.7 + (b.nA.g - 0.5) * 0.5) * r0.z;
	float soft = max(r0.y, e.pixel / half_width);
	float road_in = (1.0 - smoothstep(1.0 - soft, 1.0 + soft, ue)) * min(1.0, 2.0 * half_width / e.pixel);
	Ground pic = material(int(r0.x), e.xz, e.dx, e.dy);
	slope = pic.slope * road_in;
	float ref = max(b.light, 0.02);
	vec3 laid = in_light(r1, r2.x * ref, r2.y * ref) * pic.colour;
	vec3 earth = in_light(earth_base, COVER_ROAD_LIGHT_LO * ref, COVER_ROAD_LIGHT_HI * ref);
	vec3 look = laid;
	look *= 1.0 - paved * 0.2 * smoothstep(0.78, 0.98, ue) * smoothstep(0.3, 0.6, b.nC.g * 0.6 + b.nB.r * 0.4 + 0.2);
	float gauge = 0.42 + (b.nA.g - 0.5) * 0.08;
	float rut_w = r0.w > 1.5 ? 0.17 : 0.12;
	float off = abs(u - gauge);
#ifndef CUT_RUTS
	if (r0.w > 0.5) {
		float hard = r0.w - 1.0;
		float deep = mix(0.45, 1.0, smoothstep(0.3, 0.7, b.nA.b));
		float o = off / rut_w;
		float sun = dot(b.across, normalize(SLOPE_LIGHT_FROM.xz));
		look *= mix(vec3(1.0), mix(vec3(0.8, 0.78, 0.76), vec3(0.62, 0.6, 0.58), hard), (1.0 - smoothstep(0.35, 1.0, o)) * deep);
		float lit = smoothstep(0.2, 0.6, o) * (1.0 - smoothstep(0.6, 1.1, o)) * mix(0.12, 0.22, hard) * smoothstep(-0.2, 0.6, -sun * sign(u - gauge));
		lit += (1.0 - smoothstep(0.0, 0.45, o)) * mix(0.08, 0.14, hard);
		lit -= smoothstep(0.9, 1.15, o) * (1.0 - smoothstep(1.3, 2.0, o)) * step(gauge, u) * 0.07;
		look *= 1.0 - lit * deep;
		float mid = smoothstep(gauge * 0.3, gauge - rut_w * 0.5, u) * (1.0 - smoothstep(gauge - rut_w * 0.5, gauge - rut_w * 0.2, u)) * clamp(sun * 1.5, -1.0, 1.0) * mix(0.1, 0.16, hard);
		look *= 1.0 + mid + (1.0 - smoothstep(0.0, gauge * 0.55, u)) * mix(0.04, 0.07, hard);
	}
#endif
	vec4 nD = grain(e, 1.7, vec2(0.37, 0.61));
	float gap = smoothstep(-0.06, 0.06, nD.r * 0.65 + b.nC.b * 0.35 - 1.0 + r2.z) * step(0.001, r2.z);
	look = mix(look, mix(earth * vec3(0.95, 0.92, 0.88) * mix(0.9, 1.1, b.nC.a), b.ground, smoothstep(0.4, 0.7, b.nC.g)), gap);
	vec4 r3 = way_row[row + 3];
#ifndef CUT_GRASS
	float crown_w = max(max(r3.x, r3.y * 0.7), 0.001);
	float grass = (1.0 - smoothstep(crown_w * 0.55, crown_w, u + (b.nC.r - 0.5) * 0.14)) * smoothstep(0.3, 0.55, b.nC.r * 0.6 + b.nB.a * 0.4 + (r3.x > 0.0 ? 0.3 : 0.0)) * step(0.002, crown_w);
	if (r3.x > 0.0) {
		grass = max(grass, smoothstep(gauge + rut_w * 1.5, gauge + rut_w * 2.8, u + (b.nC.r - 0.5) * 0.16) * max(r5.w, smoothstep(0.2, 0.5, b.nB.a * 0.6 + b.nC.g * 0.4)));
	}
	grass = max(grass, smoothstep(1.0 - r3.y, 1.001 - r3.y * 0.3, ue + (b.nC.r - 0.5) * 0.3) * smoothstep(0.3, 0.6, b.nB.a * 0.5 + b.nC.r * 0.5) * step(0.001, r3.y));
	look = mix(look, b.ground * vec3(0.97, 1.0, 0.95), grass * (1.0 - 0.6 * smoothstep(0.12, 0.5, e.pixel)));
#endif
	float out_u = max(ue - 1.0, 0.0);
	vec3 trodden = mix(b.ground, earth, 0.5) * mix(0.94, 1.04, b.nC.a);
	float verge = (1.0 - smoothstep(0.0, mix(0.35, 0.15, paved), out_u)) * mix(0.3, 0.35, paved);
	verge = max(verge, (1.0 - smoothstep(r3.z * 0.6, r3.z + 0.001, out_u + (b.nC.r - 0.5) * 0.2)) * smoothstep(0.25, 0.5, b.nC.g * 0.5 + b.nB.g * 0.5) * step(0.001, r3.z));
	vec3 outside = mix(b.ground, trodden, verge);
	outside = mix(outside, laid, (1.0 - smoothstep(0.0, r2.w + 0.001, out_u)) * smoothstep(0.55, 0.7, b.nC.g * 0.6 + nD.b * 0.4) * step(0.001, r2.w) * step(0.0, r2.w));
	vec3 colour = mix(outside, look, road_in);
#ifndef CUT_EDGES
	float edges = smoothstep(0.7, 1.0, ue) * (1.0 - smoothstep(1.3, 1.9, ue));
	colour = mix(colour, leaf_base.rgb * mix(0.85, 1.05, b.nC.r), edges * smoothstep(0.35, 0.65, b.nB.b * 0.6 + b.nC.a * 0.4) * b.litter * 0.8);
	colour = mix(colour, mud_base.rgb * mix(0.76, 0.9, b.nC.a), smoothstep(0.6, 0.95, ue) * (1.0 - smoothstep(1.3, 1.8, ue)) * smoothstep(0.3, 0.6, b.nB.g * 0.6 + b.nC.b * 0.4) * b.mud * 0.85);
	colour = mix(colour, in_light(sand_base, COVER_ROAD_LIGHT_LO * ref, COVER_ROAD_LIGHT_HI * ref) * mix(0.85, 0.94, b.nC.a), smoothstep(0.3, 0.95, ue + (b.nB.g - 0.5) * 0.7)
		* (1.0 - smoothstep(1.5, 2.2, ue)) * smoothstep(0.35, 0.6, b.nA.r * 0.5 + b.nB.b * 0.5) * b.sand * 0.9);
#endif
	vec3 wet = way_row[row + 4].xyz + max(1.0 - paved, 0.0) * vec3(0.2, 0.25, 0.4) * b.pool;
	float damp = wet.z * (1.0 - smoothstep(0.9, 1.4, u));
	float pool = 0.0;
#ifndef CUT_POOLS
	if (wet.x + wet.y > 0.0 && u <= 1.1 && e.pixel < 0.18) {
		vec4 mB = grain(e, 3.3, vec2(0.23, 0.57));
		vec4 mC = grain(e, 0.85, vec2(0.61, 0.17));
		vec4 mE = grain(e, 0.37, vec2(0.11, 0.83));
		float rut = r0.w > 0.5 ? 1.0 - smoothstep(rut_w * 0.3, rut_w * 0.9, off) : 0.0;
		vec2 low = vec2(mB.b * 0.62 + b.nA.r * 0.2 + mC.g * 0.13 + mE.r * 0.05, (mB.a * 0.55 + mC.b * 0.3 + mE.g * 0.15) * rut);
		vec2 stands = low - mix(vec2(0.76, 0.74), vec2(0.46, 0.47), min(wet.xy, vec2(0.5, 1.0)));
		float stand = max(wet.x > 0.0 ? stands.x : -1.0, wet.y > 0.0 ? stands.y : -1.0);
		float edge = max(e.pixel * 3.0, 0.03);
		pool = smoothstep(-edge, edge, stand) * (1.0 - smoothstep(0.75, 1.0, u + (mC.r - 0.5) * 0.2)) * (1.0 - smoothstep(0.06, 0.18, e.pixel));
		damp = max(max(smoothstep(-0.12, 0.0, stand) * 0.7, damp), pool);
	}
#endif
	colour *= mix(vec3(1.0), vec3(0.8, 0.77, 0.74), damp * 0.75) * (1.0 - smoothstep(0.0, 0.3, pool) * (1.0 - smoothstep(0.3, 0.75, pool)) * 0.4);
	colour = mix(colour, vec3(0.13, 0.15, 0.18) * clamp(ref / 0.35, 0.7, 1.4), pool);
#ifndef CUT_KERB
	float v = (b.d - half_width * (1.0 - (ue - u)) + 0.02) / 0.24;
	float aa = max(e.pixel / 0.24, 0.02);
	float band = smoothstep(-aa, aa, v) * (1.0 - smoothstep(1.0 - aa, 1.0 + aa, v)) * step(0.9, b.hw) * (1.0 - smoothstep(0.288, 0.6, e.pixel));
	if (r3.w > 0.0 && band > 0.0) {
		vec2 cell = floor(e.xz / 16.0);
		vec2 r = e.xz - (cell + 0.5) * 16.0;
		float side = dot(r, b.across) > 0.0 ? 1.0 : 0.0;
		float run = dot(r, vec2(-b.across.y, b.across.x)) / 0.62;
		ivec2 id = ivec2(int(floor(run)) + int(cell.x) * 131, int(cell.y) * 71 + int(side) * 17);
		vec4 lot = lattice_hash(id);
		float far = max(smoothstep(0.19, 0.5, e.pixel), smoothstep(0.4, 1.2, b.turn));
		float joint = mix(1.0 - smoothstep(0.46 - e.pixel * 1.6, 0.49, abs(fract(run) - 0.5)), 1.0, far);
		float missing = mix(step(lot.y, 1.0 - r3.w), 1.0 - r3.w, far);
		vec3 kerb = in_light(kerb_base[r5.z > 0.0 ? 1 : 0], 0.84 * ref, ref) * mix(0.9, 1.1, lot.x) * mix(0.95, 1.04, b.nC.a)
			* mix(0.82, 1.04, smoothstep(0.0, 0.22, v) * (1.0 - smoothstep(0.78, 1.0, v))) * mix(0.55, 1.0, joint);
		kerb = mix(kerb, b.ground * vec3(0.97, 1.0, 0.95), (1.0 - r3.w) * smoothstep(0.45, 0.7, b.nC.r * 0.6 + b.nB.a * 0.4));
		colour = mix(colour, kerb, band * (1.0 - missing) * mix(1.0, 0.7, far));
	}
#endif
	return vec4(colour, 1.0 - smoothstep(COVER_ROAD_BANDS[2] - 0.6, COVER_ROAD_BANDS[2], ue));
}

int road_at(ivec2 cell) {
	ivec2 r = cover_road(texelFetch(room_fields, ivec3(clamp(cell, ivec2(0), ivec2(world_box.zw) - 1), 2), 0));
	return r.x > 0 ? r.x * 4 + r.y : 0;
}

float ways(inout vec3 c, inout vec3 bump, int layer, vec2 at, vec2 field, Eye e, vec4 m0, vec4 facts, float slope, float face, out float marsh) {
	vec4 m1 = quarter(layer + P_WAYS, at, 3);
	vec4 way = quarter(layer + P_WAYS, at, 1);
	marsh = m1.a;
	vec2 toward = way.rg * 255.0 - 128.0;
	float turn = length(fwidth(toward / max(length(toward), 0.16))) / e.pixel;
	if (way.a <= 0.5) {
		return 0.0;
	}
	vec4 p = quarter(layer + P_WAYS, at, 0);
	float wood = smoothstep(0.45, 0.85, m0.g) * (1.0 - max(smoothstep(0.7, 1.1, slope), facts.a));
	bool marked = p.b >= 0.45;
	vec2 offset = toward / 16.0;
	float half_width = max(way.b * 255.0 / 32.0, 0.05);
	float d = min(length(offset), p.g * 4.0 * max(half_width, 0.5));
	float run = half_width / (marked ? mix(1.25, 2.0, smoothstep(0.55, 0.7, p.b)) : 1.0);
	float show = marked ? 0.95 : max(0.88 * p.b, 0.6 * wood);
	show *= mix(0.72, 1.0, smoothstep(0.3, 0.7, grain(e, 29.0, vec2(0.57, 0.12)).b)) * smoothstep(0.2, 0.7, run) * (1.0 - smoothstep(4.0, 8.0, e.pixel)) * mix(1.0, 0.8, facts.a) * m1.g * (1.0 - 0.6 * facts.b) * (1.0 - face);
	vec4 nB = grain(e, 3.3, vec2(0.0));
	vec4 nC = grain(e, 0.85, vec2(0.0));
	if (!marked) {
		vec3 trodden = c * mix(vec3(0.975, 0.938, 0.791), vec3(1.15, 1.11, 1.04), wood);
		float core = 1.0 - smoothstep(0.3, 1.1, d / max((mix(0.9, 0.7, wood) + (nB.r - 0.5) * 0.5) * min(run, 1.3), 0.05));
		c = mix(c, trodden, core * show * (1.0 - step(0.78, nC.r) * 0.5));
		float dark = 0.15 * wood;
		c *= (1.0 - dark * (1.0 - clamp(core * show * 1.6, 0.0, 1.0))) / (1.0 - dark);
		return 0.0;
	}
	float hw = half_width * p.r * 2.0;
	if (d / max(hw, 0.3) >= 3.1) {
		return 0.0;
	}
	vec2 r = field / 16.0 + vec2(0.5 - world_box.x, world_box.y + 0.5);
	ivec2 home = ivec2(floor(r));
	vec2 fr = r - vec2(home) - 0.5;
	int here = road_at(home);
	vec2 line = 0.5 - abs(fr);
	ivec2 side = ivec2(sign(fr));
	int road_x = road_at(home + ivec2(side.x, 0));
	int road_y = road_at(home + ivec2(0, side.y));
	bool off_x = road_x > 0 && here > 0 && road_x != here;
	bool off_y = road_y > 0 && here > 0 && road_y != here;
	bool take_x = off_x && (!off_y || line.x <= line.y);
	int there = take_x ? road_x : road_y;
	float beside = off_x || off_y ? 0.5 * (1.0 - smoothstep(0.0, 0.2, take_x ? line.x : line.y)) : 0.0;
	here = here > 0 ? here : (p.b > 0.84 ? COVER_ROAD_SETTS * 4 + 1 : (p.r > 0.55 ? COVER_ROAD_STONY * 4 + 1 : COVER_ROAD_DIRT * 4 + 1));
	// stone by stone: one lot a place decides which surface stands
	float size = way_row[here * 6 + 5].y;
	float size_b = way_row[there * 6 + 5].y;
	if ((size > 0.0) != (size_b > 0.0)) {
		float lot = 0.06 + 0.88 * smoothstep(0.25, 0.75, textureLod(noise_map, e.xz / 2.3 + vec2(0.71, 0.13), 0.0).g);
		float paved = size > 0.0 ? 1.0 - beside : beside;
		float unit = max(size, size_b);
		float stands = mix(paved, 1.0 - smoothstep(paved - 0.08, paved + 0.08, lot), 1.0 - smoothstep(unit * 0.2, unit * 0.6, e.pixel));
		beside = size > 0.0 ? 1.0 - stands : stands;
	}
	float soaked = smoothstep(0.3, 0.6, p.a);
	Bed b = Bed(c, m0.r, m0.g, m1.b, m1.a, max(m1.a, soaked), d, hw, length(offset) > 0.01 ? -offset / length(offset) : vec2(1.0, 0.0), turn, grain(e, 11.0, vec2(0.0)), nB, nC);
	vec4 laid = vec4(0.0);
	vec2 way_lean = vec2(0.0);
	for (int k = 0; k < WAYS + KEEP_LOOP; k++) {
		float w = k == 0 ? 1.0 - beside : beside;
		if (w <= 0.001) {
			continue;
		}
		vec2 s;
		laid += way_look((k == 0 ? here : there) * 6, e, b, s) * w;
		way_lean += s * w;
	}
	float t = laid.a * show;
	c = mix(c, mix(laid.rgb, vec3(0.30, 0.26, 0.20), soaked * 0.7), t);
	bump += (vec3(way_lean.x, 0.0, way_lean.y)) * t;
	return t;
}

// the near land; returns how far it answers (0: the far levels do), and fills the same facts as they
float land_near(inout FarLand near, vec2 field, float pixel, vec3 normal, vec3 camera) {
	vec2 tile = floor(field / place_shape.x);
	vec2 turn3 = tile - 3.0 * floor(tile / 3.0);
	int slot = int(turn3.y * 3.0 + turn3.x);
	Eye e = Eye(field, dFdx(world_xz), dFdy(world_xz), 0.0);
	e.pixel = max(length(abs(e.dx) + abs(e.dy)), 0.0005);
	vec3 world_dx = dFdx(world_at);
	vec3 world_dy = dFdy(world_at);
	vec2 inside = (field - place_first * place_shape.x) / (place_shape.x * 3.0);
	vec2 rim = min(inside, 1.0 - inside);
	float use = smoothstep(0.0, 0.01, min(rim.x, rim.y)) * (1.0 - smoothstep(1.0, 2.0, pixel));
	if (use <= 0.0 || ((place_held >> slot) & 1) == 0) {
		return 0.0;
	}
	int layer = slot * int(place_shape.w);
	vec2 units = field - tile * place_shape.x + place_shape.y;
	// edges in bays, 1 unit
	vec2 bay = units - 0.5 + (textureLod(noise_map, e.xz / 3.3, 4.0).rg - vec2(0.475, 0.469)) * 5.0;
	float sharp = min(0.1 + 0.6 * e.pixel, 0.5);
	vec2 edge_at = (floor(bay) + smoothstep(0.5 - sharp, 0.5 + sharp, fract(bay)) + 0.5) / place_shape.z;
	vec2 at = units / place_shape.z;
#ifdef HALF_TONE
	// half a unit: a tone picture is four layers, one a quarter of the tile, each with its own apron of 2 units
	vec2 fine = (bay + 0.5 - 4.0) * 2.0 - 0.5;
	float cut = min(0.1 + 1.2 * e.pixel, 0.5);
	fine = floor(fine) + smoothstep(0.5 - cut, 0.5 + cut, fract(fine)) + 0.5;
	vec2 part = step(vec2(256.0), fine);
	vec2 fine_at = (fine + 4.0 - part * 256.0) / 264.0;
	int fine_layer = layer + 9 + int(part.x + part.y * 2.0);
	vec3 near_tone = place(fine_layer, fine_at).rgb;
	vec3 far_tone = place(fine_layer + 4, fine_at).rgb;
#else
	vec3 near_tone = place(layer + P_TONE, edge_at).rgb;
	vec3 far_tone = place(layer + P_TONE + 1, edge_at).rgb;
#endif
	vec3 tone = mix(near_tone, far_tone, smoothstep(0.1, 0.25, e.pixel));
	vec4 facts = place(layer + P_FACTS, edge_at);
	near.country = quarter(layer + P_WAYS, at, 3).r;
	// where the drawn face is a cliff: today's two tests, ms_facing() and the rock line of mountain_rock_point()
	vec3 drawn = cross(world_dy, world_dx);
	drawn *= (dot(drawn, normal) < 0.0 ? -1.0 : 1.0) / max(length(drawn), 1e-7);
	vec2 rises = mix(ROCK_LOW, ROCK_HIGH, near.country);
	float turned = smoothstep(0.1, 0.25, 1.0 - dot(normal, drawn)) * (1.0 - smoothstep(0.8, 1.6, e.pixel));
	vec3 facing = normalize(mix(normal, drawn, turned));
	float slope = length(facing.xz) / max(facing.y, 0.001);
	float rock = max(smoothstep(rises.x, rises.y, slope + (grain(e, 29.0, vec2(0.57, 0.12)).g - 0.5) * 0.3), facts.a);
	float face = max(turned, smoothstep(0.35, 0.6, 1.0 - min(normal.y, drawn.y))) * rock;
	float bare = rock * (1.0 - facts.b);
	float shown = max(1.0 - smoothstep(60.0, 85.0, length(camera - world_at)), 1.0 - smoothstep(0.35, 0.7, min(length(e.dx), length(e.dy)))) * (1.0 - facts.r);
	vec3 ratio = vec3(1.0);
	vec2 lean = vec2(0.0);
	vec3 rock_lean = vec3(0.0);
	if (shown > 0.0) {
		if (bare > 0.0) {
			ratio = rock_ratio(drawn, world_dx, world_dy, rock_lean);
			rock_lean *= bare;
		}
		vec3 ground_ratio;
		lean = grounds(slot, edge_at, layer + P_SHARES, e, ground_ratio).slope * (1.0 - bare);
		ratio = mix(vec3(1.0), mix(ground_ratio, ratio, bare), shown);
	}
#ifndef CUT_FACE
	if (face > 0.001) {
		ratio *= mix(vec3(1.0), place(layer + P_TONE + 2, at).rgb * face_bands(e.xz) / max(tone, vec3(0.01)), face);
	}
#endif
	near.bump = facing + (vec3(lean.x, 0.0, lean.y) + rock_lean) * shown;
	near.hold = 1.0 - bare * smoothstep(0.5, 0.95, slope);
	near.sea = facts.r;
	near.river = facts.g;
	vec4 told = quarter(layer + P_SPOTS, at, 3);
	vec4 m0 = quarter(layer + P_WAYS, at, 2);
	if (face < 0.99) {
		float hollow = smoothstep(0.38, 0.78, grain(e, 29.0, vec2(0.0)).g * 0.65 + textureLod(noise_map, e.xz / 260.0, 0.0).b * 0.35);
		float shade = (1.0 + m0.a * (smoothstep(0.25, 0.7, grain(e, 11.0, vec2(0.0)).g) - crowns_mean)) * (1.0 - m0.b * (hollow - hollow_mean));
#ifdef CUT_SPOTS
		vec3 more = vec3(shade);
#else
		vec3 more = spots(slot, layer + P_SPOTS, at, tone, e, told) * shade;
#endif
		ratio *= mix(more, vec3(1.0), max(face, facts.r));
	}
	vec3 c = tone * ratio;
	c = mix(c, SEA_CAP, told.a * water_detail);
	near.road = ways(c, near.bump, layer, at, field, e, m0, facts, slope, face, near.marsh);
	near.colour = c;
	return use;
}
