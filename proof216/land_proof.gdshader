shader_type spatial;
#include "res://src/shared/world/shaders/land_vertex.gdshaderinc"
#include "res://src/shared/world/shaders/cover_codecs.gdshaderinc"
#include "res://src/shared/world/shaders/hash_noise.gdshaderinc"
#include "res://src/shared/world/shaders/slope_light.gdshaderinc"
const vec3 COVER_LUMA = vec3(0.2126, 0.7152, 0.0722);
uniform sampler2D world_paint : filter_linear, repeat_disable;
uniform sampler2DArray room_fields : filter_nearest, repeat_disable;
uniform sampler2DArray floor_look : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray place_tone : filter_linear, repeat_disable;
uniform sampler2DArray place_shares : filter_linear, repeat_disable;
uniform sampler2DArray place_facts : filter_linear, repeat_disable;
uniform vec4 place_window = vec4(0.0);
uniform int place_kinds[12];
uniform vec4 land_tile[64];
uniform vec4 land_mean[64];
uniform int way_tile[64];
uniform vec4 way_base[16];
uniform vec4 earth_base;
uniform vec4 kerb_base[2];
uniform vec4 leaf_base;
uniform vec4 mud_base;
uniform vec4 sand_base;
uniform vec4 crop_row[5];
uniform int face_tile;
uniform float face_up = 1.0;
uniform vec4 crop_dye[10];
uniform float crowns_mean = 0.5;
uniform float hollow_mean = 0.5;
uniform float accents_live = 0.0;
uniform int accent_kinds[24];
uniform vec4 accent_stone[24];
uniform sampler2DArray place_accents : filter_linear, repeat_disable;
uniform float ways_shown = 1.0;
uniform float ground_seep = 1.5;
uniform float edge_shift = 0.0;
uniform float tone_units = 1.0;
uniform float faces_live = 0.0;
const vec2 ROCK_LOW = vec2(0.7, 1.1);
const vec2 ROCK_HIGH = vec2(0.30, 0.52);
const vec3 WOOD_FLOOR = vec3(1.11, 1.08, 1.01);
const vec3 WOOD_TRODDEN = vec3(1.15, 1.11, 1.04);
const float WOOD_BAND = 0.15;

struct Ground {
	vec3 colour;
	float height;
};

Ground material(int kind, vec2 xz, vec2 dx, vec2 dy) {
	vec4 tile = land_tile[kind];
	vec4 look = textureGrad(floor_look, vec3(xz * tile.y, tile.x), dx * tile.y, dy * tile.y);
	return Ground(look.rgb * tile.z, look.a - tile.w + 0.5);
}

vec3 face(vec2 at, vec2 dx, vec2 dy, vec2 squeeze) {
	const mat2 TURN = mat2(vec2(0.62, 0.48), vec2(-0.48, 0.62));
	Ground one = material(face_tile, at * squeeze, dx * squeeze, dy * squeeze);
	Ground two = material(face_tile, TURN * at * squeeze + vec2(3.1, 7.7), TURN * dx * squeeze, TURN * dy * squeeze);
	float t = smoothstep(0.42, 0.58, textureLod(noise_map, at / 41.0, 0.0).g);
	return mix(one.colour, two.colour, t);
}

void lay(inout Ground under, Ground over, float share) {
	float t = clamp(share + share * (1.0 - share) * ground_seep * 2.0 * (over.height - under.height), 0.0, 1.0);
	under.colour = mix(under.colour, over.colour, t);
	under.height = mix(under.height, over.height, t);
}

vec3 in_light(vec4 base, float ref, float low, float high) {
	return base.rgb * (clamp(base.a, low * ref, high * ref) / max(base.a, 1e-4));
}

vec2 cut_at(vec2 at, float texels, float pixel) {
	vec2 t = at * texels - 0.5;
	vec2 i = floor(t);
	float w = min(0.1 + 0.6 * pixel, 0.5);
	return (i + smoothstep(0.5 - w, 0.5 + w, t - i) + 0.5) / texels;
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

vec4 grain_at(vec2 uv, vec2 dx, vec2 dy) {
	return textureGrad(noise_map, uv, dx, dy);
}

vec3 accents_laid(vec3 c, vec2 absolute, vec2 at, float pixel, vec2 dx, vec2 dy) {
	vec4 one = textureLod(place_accents, vec3(at, 0.0), 0.0);
	vec4 two = textureLod(place_accents, vec3(at, 1.0), 0.0);
	vec4 three = textureLod(place_accents, vec3(at, 2.0), 0.0);
	one.w = mix(one.w, three.w, smoothstep(0.1, 0.25, pixel));
	vec3 was = c;
	for (int k = 0; k < 24 + int(min(crowns_mean, 0.0)); k++) {
		int kind = accent_kinds[k];
		float share = textureLod(place_accents, vec3(at, float(k / 3)), 0.0)[k % 3];
		if (kind <= 0 || share < 0.004) {
			continue;
		}
		int row = kind * COVER_ACCENT_WIDTH;
		float scale = cover_table(COVER_ACCENT_ROW, row + 5);
		vec2 seed = vec2(float(kind) * 0.137, float(kind) * 0.291);
		float n = grain_at(absolute / (scale * 2.2) + seed, dx / (scale * 2.2), dy / (scale * 2.2)).r * 0.62 + grain_at(absolute / (scale * 0.8) + seed.yx, dx / (scale * 0.8), dy / (scale * 0.8)).r * 0.38;
		float open = clamp(1.0 - share, 0.02, 0.98);
		float cut = 0.5 + COVER_NOISE_SD * log(open / (1.0 - open)) / 1.702;
		float mask = smoothstep(cut - COVER_MASK_EDGE, cut + COVER_MASK_EDGE, n);
		if (mask <= 0.0) {
			continue;
		}
		float strength = min(cover_table(COVER_ACCENT_ROW, row + 4) * COVER_ACCENT_GAIN, COVER_ACCENT_MOST) * one.w;
		float grain = 1.0 + (grain_at(absolute / 3.7 + seed.yx, dx / 3.7, dy / 3.7).r - 0.5) * 2.0 * COVER_ACCENT_GRAIN;
		vec3 target = c * vec3(cover_table(COVER_ACCENT_ROW, row + 1), cover_table(COVER_ACCENT_ROW, row + 2), cover_table(COVER_ACCENT_ROW, row + 3)) * grain;
		vec4 inner = grain_at(absolute / (kind == 1 || kind == 3 ? 0.7 : 1.6) + seed, dx / (kind == 1 || kind == 3 ? 0.7 : 1.6), dy / (kind == 1 || kind == 3 ? 0.7 : 1.6));
		if (kind == 1 || kind == 3) {
			strength *= mix(COVER_BLOOM_STRENGTH[0], COVER_BLOOM_STRENGTH[1], two.w);
			mask *= smoothstep(0.42, 0.62, inner.a);
		} else if (accent_stone[k].a > 0.0) {
			target = accent_stone[k].rgb * grain * clamp(dot(c, COVER_LUMA) / accent_stone[k].a, 0.8, 1.2);
		} else {
			mask *= mix(0.55, 1.0, smoothstep(0.35, 0.65, inner.g));
		}
		float light = dot(target, COVER_LUMA);
		target *= clamp(light, COVER_LIGHT_MIN, COVER_LIGHT_MAX) / max(light, 1e-4);
		c = mix(c, target, mask * strength);
	}
	return c / max(was, vec3(1e-3));
}

float road_table(int s, int column) {
	return cover_table(COVER_ROAD_ROW, s * COVER_ROAD_WIDTH + column);
}
float wear_table(int c, int column) {
	return cover_table(COVER_ROAD_CONDITION_ROW, c * COVER_ROAD_CONDITION_WIDTH + column);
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
	float pixel;
	vec2 across;
	float turn;
	vec4 nA;
	vec4 nB;
	vec4 nC;
};

vec4 way_look(int s, int c, vec2 xz, vec2 dx, vec2 dy, Bed b) {
	float half_width = max(b.hw, 0.3);
	float u = b.d / half_width;
	bool paved = road_table(s, 12) > 0.5;
	bool stones = paved || s == COVER_ROAD_GRAVEL || s == COVER_ROAD_STONY;
	float ue = u + ((b.nB.r - 0.5) * 0.7 + (b.nA.g - 0.5) * 0.5) * road_table(s, 5) * wear_table(c, 1);
	float soft = max(road_table(s, 4), b.pixel / half_width);
	float road_in = (1.0 - smoothstep(1.0 - soft, 1.0 + soft, ue)) * min(1.0, 2.0 * half_width / b.pixel);
	float finer = stones && s != COVER_ROAD_GRAVEL ? 0.84 : 1.0;
	Ground pic = material(way_tile[s * 4 + c], xz, dx * finer, dy * finer);
	float ref = max(b.light, 0.02);
	vec3 plain = in_light(way_base[s], ref, stones ? COVER_ROAD_STONE_LIGHT_LO : COVER_ROAD_LIGHT_LO, stones ? COVER_ROAD_STONE_LIGHT_HI : COVER_ROAD_LIGHT_HI);
	plain = s == COVER_ROAD_FLAGSTONES ? vec3(0.1769, 0.1660, 0.1407) : (s == COVER_ROAD_SETTS ? vec3(0.1726, 0.1619, 0.1369) : (s == COVER_ROAD_DWARVEN_TILES ? vec3(0.3250, 0.3132, 0.2903) : plain));
	vec3 laid = plain * pic.colour;
	if (s == COVER_ROAD_FLAGSTONES || s == COVER_ROAD_SETTS || s == COVER_ROAD_DWARVEN_TILES) {
		laid = plain * (s == COVER_ROAD_DWARVEN_TILES ? mix(vec3(1.0), pic.colour, 0.55) : pic.colour) * (0.9 + grain_at(xz / 9.0 + vec2(0.29, 0.61), dx / 9.0, dy / 9.0).r * 0.2);
	} else if (s == COVER_ROAD_WHITE_STONE) {
		laid *= mix(1.0, mix(0.6, 1.08, pic.height + land_tile[way_tile[s * 4 + c]].w - 0.5), 0.45);
	}
	vec3 earth = in_light(earth_base, ref, COVER_ROAD_LIGHT_LO, COVER_ROAD_LIGHT_HI);
	vec3 look = laid;
	if (paved) {
		look *= 1.0 - 0.2 * smoothstep(0.78, 0.98, ue) * smoothstep(0.3, 0.6, b.nC.g * 0.6 + b.nB.r * 0.4 + 0.2);
	}
	float ruts = road_table(s, 9);
	float gauge = 0.42 + (b.nA.g - 0.5) * 0.08;
	float rut_w = ruts > 1.5 ? 0.17 : 0.12;
	if (ruts > 0.5) {
		bool deep_ruts = ruts > 1.5;
		float deep = mix(0.45, 1.0, smoothstep(0.3, 0.7, b.nA.b));
		float off = abs(u - gauge);
		float sun = dot(b.across, normalize(SLOPE_LIGHT_FROM.xz));
		look *= mix(vec3(1.0), deep_ruts ? vec3(0.62, 0.6, 0.58) : vec3(0.8, 0.78, 0.76), (1.0 - smoothstep(rut_w * 0.35, rut_w, off)) * deep);
		look *= 1.0 - smoothstep(rut_w * 0.2, rut_w * 0.6, off) * (1.0 - smoothstep(rut_w * 0.6, rut_w * 1.1, off)) * deep * (deep_ruts ? 0.22 : 0.12) * smoothstep(-0.2, 0.6, -sun * sign(u - gauge));
		look *= 1.0 - (1.0 - smoothstep(0.0, rut_w * 0.45, off)) * deep * (deep_ruts ? 0.14 : 0.08);
		look *= 1.0 + smoothstep(rut_w * 0.9, rut_w * 1.15, off) * (1.0 - smoothstep(rut_w * 1.3, rut_w * 2.0, off)) * step(gauge, u) * deep * 0.07;
		look *= 1.0 + smoothstep(gauge * 0.3, gauge - rut_w * 0.5, u) * (1.0 - smoothstep(gauge - rut_w * 0.5, gauge - rut_w * 0.2, u)) * clamp(sun * 1.5, -1.0, 1.0) * (deep_ruts ? 0.16 : 0.1);
		look *= 1.0 + (1.0 - smoothstep(0.0, gauge * 0.55, u)) * (deep_ruts ? 0.07 : 0.04);
	}
	float gaps = road_table(s, 11) + wear_table(c, 3) * (paved ? 1.0 : 0.4);
	float loose = road_table(s, 6);
	vec4 nD = vec4(0.5);
	if (gaps + loose > 0.0) {
		nD = grain_at(xz / 1.7 + vec2(0.37, 0.61), dx / 1.7, dy / 1.7);
	}
	if (gaps > 0.0) {
		float gap = smoothstep(1.0 - gaps - 0.06, 1.0 - gaps + 0.06, nD.r * 0.65 + b.nC.b * 0.35);
		look = mix(look, mix(earth * vec3(0.95, 0.92, 0.88) * mix(0.9, 1.1, b.nC.a), b.ground, smoothstep(0.4, 0.7, b.nC.g)), gap);
	}
	float crown = road_table(s, 10);
	float creep = wear_table(c, 2);
	float crown_w = max(crown, creep * 0.7);
	float grass = 0.0;
	if (crown_w > 0.0) {
		grass = (1.0 - smoothstep(crown_w * 0.55, crown_w, u + (b.nC.r - 0.5) * 0.14)) * smoothstep(0.3, 0.55, b.nC.r * 0.6 + b.nB.a * 0.4 + (crown > 0.0 ? 0.3 : 0.0));
	}
	if (crown > 0.0) {
		grass = max(grass, smoothstep(gauge + rut_w * 1.5, gauge + rut_w * 2.8, u + (b.nC.r - 0.5) * 0.16)
			* (s == COVER_ROAD_GRASSY ? 1.0 : smoothstep(0.2, 0.5, b.nB.a * 0.6 + b.nC.g * 0.4)));
	}
	if (creep > 0.0) {
		grass = max(grass, smoothstep(1.0 - creep, 1.0 - creep * 0.3, ue + (b.nC.r - 0.5) * 0.3) * smoothstep(0.3, 0.6, b.nB.a * 0.5 + b.nC.r * 0.5));
	}
	look = mix(look, b.ground * vec3(0.97, 1.0, 0.95), grass * (1.0 - 0.6 * smoothstep(0.12, 0.5, b.pixel)));
	float out_u = max(ue - 1.0, 0.0);
	vec3 trodden = mix(b.ground, earth, 0.5) * mix(0.94, 1.04, b.nC.a);
	vec3 outside = mix(b.ground, trodden, (1.0 - smoothstep(0.0, paved ? 0.15 : 0.35, out_u)) * (paved ? 0.35 : 0.3));
	float shoulder = wear_table(c, 0) * (paved ? 0.3 : 1.0);
	if (shoulder > 0.0 && crown <= 0.0) {
		outside = mix(outside, trodden, (1.0 - smoothstep(shoulder * 0.6, shoulder, out_u + (b.nC.r - 0.5) * 0.2)) * smoothstep(0.25, 0.5, b.nC.g * 0.5 + b.nB.g * 0.5));
	}
	if (loose > 0.0 && s != COVER_ROAD_BROKEN) {
		outside = mix(outside, laid, (1.0 - smoothstep(0.0, loose, out_u)) * smoothstep(0.55, 0.7, b.nC.g * 0.6 + nD.b * 0.4));
	}
	vec3 colour = mix(outside, look, road_in);
	float edges = smoothstep(0.7, 1.0, ue) * (1.0 - smoothstep(1.3, 1.9, ue));
	colour = mix(colour, leaf_base.rgb * mix(0.85, 1.05, b.nC.r), edges * smoothstep(0.35, 0.65, b.nB.b * 0.6 + b.nC.a * 0.4) * b.litter * 0.8);
	colour = mix(colour, mud_base.rgb * 0.85 * mix(0.9, 1.05, b.nC.a), smoothstep(0.6, 0.95, ue) * (1.0 - smoothstep(1.3, 1.8, ue))
		* smoothstep(0.3, 0.6, b.nB.g * 0.6 + b.nC.b * 0.4) * b.mud * 0.85);
	colour = mix(colour, in_light(sand_base, ref, COVER_ROAD_LIGHT_LO, COVER_ROAD_LIGHT_HI) * 0.9 * mix(0.94, 1.04, b.nC.a), smoothstep(0.3, 0.95, ue + (b.nB.g - 0.5) * 0.7)
		* (1.0 - smoothstep(1.5, 2.2, ue)) * smoothstep(0.35, 0.6, b.nA.r * 0.5 + b.nB.b * 0.5) * b.sand * 0.9);
	vec3 wet = s == COVER_ROAD_MUD ? vec3(0.45, 0.6, 0.55) : (s == COVER_ROAD_RUTTED ? vec3(0.0, 0.35, 0.3) : (s == COVER_ROAD_BROKEN ? vec3(0.08, 0.0, 0.15) : vec3(0.0)));
	wet = c == COVER_ROAD_RUINED && s != COVER_ROAD_SAND ? wet + vec3(0.12, 0.15, 0.15) : (c == COVER_ROAD_KEPT ? wet * 0.5 : wet);
	wet.x = min(wet.x, 0.5);
	wet += (!paved && s != COVER_ROAD_SAND ? 1.0 : 0.0) * vec3(0.2, 0.25, 0.4) * clamp(b.pool, 0.0, 1.0);
	float damp = wet.z * (1.0 - smoothstep(0.9, 1.4, u));
	float pool = 0.0;
	if (wet.x + wet.y > 0.0 && u <= 1.1) {
		vec4 mB = grain_at(xz / 3.3 + vec2(0.23, 0.57), dx / 3.3, dy / 3.3);
		vec4 mC = grain_at(xz / 0.85 + vec2(0.61, 0.17), dx / 0.85, dy / 0.85);
		vec4 mE = grain_at(xz / 0.37 + vec2(0.11, 0.83), dx / 0.37, dy / 0.37);
		float low = mB.b * 0.62 + b.nA.r * 0.2 + mC.g * 0.13 + mE.r * 0.05;
		float rut = ruts > 0.5 ? 1.0 - smoothstep(rut_w * 0.3, rut_w * 0.9, abs(u - gauge)) : 0.0;
		float stand = max(wet.x > 0.0 ? low - mix(0.76, 0.46, wet.x) : -1.0, wet.y > 0.0 ? (mB.a * 0.55 + mC.b * 0.3 + mE.g * 0.15) * rut - mix(0.74, 0.47, wet.y) : -1.0);
		float edge = max(b.pixel * 3.0, 0.03);
		pool = smoothstep(-edge, edge, stand) * (1.0 - smoothstep(0.75, 1.0, u + (mC.r - 0.5) * 0.2)) * (1.0 - smoothstep(0.06, 0.18, b.pixel));
		damp = max(max(smoothstep(-0.12, 0.0, stand) * 0.7, damp), pool);
	}
	colour = mix(colour, colour * vec3(0.8, 0.77, 0.74), damp * 0.75);
	colour *= 1.0 - smoothstep(0.0, 0.3, pool) * (1.0 - smoothstep(0.3, 0.75, pool)) * 0.4;
	colour = mix(colour, vec3(0.13, 0.15, 0.18) * clamp(ref / 0.35, 0.7, 1.4), pool);
	if (paved && b.hw >= 0.9 && !(s == COVER_ROAD_BROKEN && c > COVER_ROAD_WORN)) {
		float have = s == COVER_ROAD_BROKEN ? 0.5 : (c == COVER_ROAD_KEPT ? 1.0 : (c == COVER_ROAD_WORN ? 0.92 : (c == COVER_ROAD_OVERGROWN ? 0.6 : 0.5)));
		float v = (b.d - half_width * (1.0 - (ue - u)) + 0.02) / 0.24;
		float aa = max(b.pixel / 0.24, 0.02);
		float band = smoothstep(-aa, aa, v) * (1.0 - smoothstep(1.0 - aa, 1.0 + aa, v));
		if (band > 0.0) {
			vec2 cell = floor(xz / 16.0);
			vec2 r = xz - (cell + 0.5) * 16.0;
			float side = sign(dot(r, b.across) + 1e-4);
			float len = 0.62 * mix(0.85, 1.2, cell_hash(ivec2(cell) * ivec2(3, 7) + ivec2(side > 0.0 ? 1 : 0, 0)));
			float run = dot(r, vec2(-b.across.y, b.across.x)) / len;
			ivec2 id = ivec2(int(floor(run)) + int(cell.x) * 131, int(cell.y) * 71 + (side > 0.0 ? 17 : 0));
			float far = max(smoothstep(len * 0.3, len * 0.8, b.pixel), smoothstep(0.4, 1.2, b.turn));
			float joint = mix(1.0 - smoothstep(0.5 - (0.025 + b.pixel) / len, 0.5 - 0.0075 / len, abs(fract(run) - 0.5)), 1.0, far);
			float missing = mix(step(cell_hash(id + ivec2(911, 37)), 1.0 - have), 1.0 - have, far);
			vec3 kerb = in_light(kerb_base[s == COVER_ROAD_WHITE_STONE ? 1 : 0], ref, 0.84, 1.0) * mix(0.9, 1.1, cell_hash(id)) * mix(0.95, 1.04, b.nC.a)
				* mix(0.82, 1.04, smoothstep(0.0, 0.22, v) * (1.0 - smoothstep(0.78, 1.0, v))) * mix(0.55, 1.0, joint);
			kerb = mix(kerb, b.ground * vec3(0.97, 1.0, 0.95), (1.0 - have) * smoothstep(0.45, 0.7, b.nC.r * 0.6 + b.nB.a * 0.4));
			colour = mix(colour, kerb, band * (1.0 - missing) * (1.0 - smoothstep(0.288, 0.6, b.pixel)) * mix(1.0, 0.7, far));
		}
	}
	return vec4(colour, 1.0 - smoothstep(COVER_ROAD_BANDS[2] - 0.6, COVER_ROAD_BANDS[2], ue));
}

float road_stone_size_of(int s) {
	return s == COVER_ROAD_PAVED || s == COVER_ROAD_COBBLES ? 0.27 : (s == COVER_ROAD_FLAGSTONES || s == COVER_ROAD_BROKEN ? 0.267 : (s == COVER_ROAD_DWARVEN_TILES ? 0.46 : (s == COVER_ROAD_SETTS ? 0.2
		: (s == COVER_ROAD_GRAVEL ? 0.085 : (s == COVER_ROAD_STONY ? 0.42 : 0.0)))));
}

ivec2 road_cell(ivec2 c) {
	ivec2 cells = textureSize(room_fields, 0).xy;
	return cover_road(texelFetch(room_fields, ivec3(clamp(c, ivec2(0), cells - 1), 4), 0));
}

vec3 water_room(vec3 colour, vec2 xz, float under, vec2 dx, vec2 dy) {
	if (under <= 0.002) {
		return colour;
	}
	vec2 bend = (vec2(grain_at(xz / 131.0, dx / 131.0, dy / 131.0).r, grain_at(xz / 131.0 + vec2(0.43, 0.29), dx / 131.0, dy / 131.0).r) - 0.5) * 0.7
		+ (vec2(grain_at(xz / 37.0, dx / 37.0, dy / 37.0).r, grain_at(xz / 37.0 + vec2(0.17, 0.71), dx / 37.0, dy / 37.0).r) - 0.5) * 0.3;
	vec2 cell = vec2(xz.x / 16.0 + world_origin.x - world_box.x + 0.5, world_box.y + 0.5 + xz.y / 16.0 - world_origin.y) + vec2(bend.x, -bend.y);
	vec4 g = texelFetch(room_fields, ivec3(clamp(ivec2(floor(cell)), ivec2(0), textureSize(room_fields, 0).xy - 1), 0), 0);
	int kind = int(floor(g.a * 255.0 / 28.0 + 0.5)) - 1;
	float wave = mix(0.93, 1.05, grain_at(xz / 23.0, dx / 23.0, dy / 23.0).r);
	return kind == 4 || kind == 6 ? mix(colour, g.rgb * wave, under) : colour;
}

vec3 rock_ratio(vec3 normal, vec3 dx, vec3 dy) {
	vec3 a = normal * normal;
	a *= a;
	bool east = a.x > a.z;
	float side = east ? a.x : a.z;
	float w = a.y / max(a.y + side, 1e-5);
	vec2 up = vec2(1.0, -1.0);
	vec3 top = w > 0.02 ? face(world_at.xz, dx.xz, dy.xz, vec2(1.0)) : vec3(1.0);
	vec3 wall = w < 0.98 ? face((east ? world_at.zy : world_at.xy) * up, (east ? dx.zy : dx.xy) * up, (east ? dy.zy : dy.xy) * up, vec2(1.0, face_up)) : vec3(1.0);
	vec2 stretch = vec2(length(east ? dx.zy : dx.xy), length(east ? dy.zy : dy.xy));
	wall = mix(wall, vec3(1.0), smoothstep(0.25, 0.7, max(stretch.x, stretch.y)));
	return mix(wall, top, w);
}

void fragment() {
	vec3 normal = normalize(slope_normal);
	vec2 xz = world_xz;
	vec2 dx = dFdx(xz);
	vec2 dy = dFdy(xz);
	float pixel = max(length(fwidth(xz)), 0.0005);
	vec3 world_dx = dFdx(world_at);
	vec3 world_dy = dFdy(world_at);
	vec3 drawn = normalize(cross(world_dy, world_dx));
	drawn *= dot(drawn, normal) < 0.0 ? -1.0 : 1.0;
	vec2 way_at = vec2(xz.x / 16.0 + world_origin.x - near_rect.x, near_rect.y + xz.y / 16.0 - world_origin.y) / near_rect.z;
	vec2 toward = textureLod(world_paint, vec2(0.5 + way_at.x * 0.5, way_at.y), 0.0).rg * 255.0 - 128.0;
	float turn = length(fwidth(toward / max(length(toward), 0.16))) / pixel;
	float shorter = min(length(dx), length(dy));
	float away = length(CAMERA_POSITION_WORLD - world_at);
	float shown = max(1.0 - smoothstep(60.0, 85.0, away), 1.0 - smoothstep(0.35, 0.7, shorter));
	vec2 at = (xz - place_window.xy) / place_window.z;
	vec4 nA = texture(noise_map, xz / 11.0);
	vec4 nB = texture(noise_map, xz / 3.3);
	vec4 nC = texture(noise_map, xz / 0.85);
	vec2 edge_at = at;
	vec2 tone_at = at;
	if (edge_shift > 0.0) {
		vec2 bay = at + (textureLod(noise_map, xz / 3.3, 4.0).rg - vec2(0.475, 0.469)) * edge_shift / place_window.z;
		edge_at = cut_at(bay, place_window.z, pixel);
		tone_at = tone_units == 1.0 ? edge_at : cut_at(bay, place_window.z / tone_units, pixel / tone_units);
	}
	vec3 tone = mix(textureLod(place_tone, vec3(tone_at, 0.0), 0.0).rgb, textureLod(place_tone, vec3(tone_at, 1.0), 0.0).rgb, smoothstep(0.1, 0.25, pixel));
	vec4 light_facts = textureLod(place_facts, vec3(edge_at, 0.0), 0.0);
	vec4 land_facts = textureLod(place_facts, vec3(edge_at, 1.0), 0.0);
	vec4 water_facts = textureLod(place_facts, vec3(edge_at, 2.0), 0.0);
	vec4 wide = texture(noise_map, xz / 29.0 + vec2(0.57, 0.12));
	float shares[12];
	for (int k = 0; k < 3; k++) {
		vec4 s = textureLod(place_shares, vec3(edge_at, float(k)), 0.0);
		shares[k * 4] = s.x; shares[k * 4 + 1] = s.y; shares[k * 4 + 2] = s.z; shares[k * 4 + 3] = s.w;
	}
	vec2 cell = vec2(xz.x / 16.0 + world_origin.x, -xz.y / 16.0 + world_origin.y);
	vec2 r = vec2(cell.x - world_box.x + 0.5, world_box.y + 0.5 - cell.y);
	ivec2 home = ivec2(floor(r));
	vec4 own_base = texelFetch(room_fields, ivec3(home, 3), 0);
	int crop = cover_kind(own_base.r) - COVER_CROP_FIRST;
	vec4 crop_tint = vec4(-1.0);
	int bed_slot = -1;
	int row_slot = -1;
	int cut_slot = -1;
	vec3 dye = vec3(1.0);
	float stony = 0.0;
	if (crop >= 0 && crop <= 4) {
		vec4 row = crop_row[crop];
		for (int k = 0; k < 12; k++) {
			bed_slot = place_kinds[k] == COVER_LAYER_TILLED_SOIL ? k : bed_slot;
			row_slot = place_kinds[k] == int(row.z) ? k : row_slot;
			cut_slot = place_kinds[k] == int(crop_dye[crop + 5].a) ? k : cut_slot;
		}
		dye = crop_dye[crop].rgb;
		if (cut_slot >= 0 && (row_slot < 0 || shares[cut_slot] > shares[row_slot])) {
			row_slot = cut_slot;
			dye = crop_dye[crop + 5].rgb;
		}
		if (row.y > 0.0 && bed_slot >= 0 && row_slot >= 0) {
			vec2 dir = cover_row_dir(own_base);
			vec2 absolute = vec2(xz.x + world_origin.x * 16.0, xz.y - world_origin.y * 16.0);
			float across = dot(absolute, vec2(-dir.y, dir.x)) / row.x;
			float w = max(pixel / row.x, 1e-3);
			float a = across + 0.5 * w;
			float b = across - 0.5 * w;
			float ridge = clamp((floor(a) * row.y + min(fract(a), row.y) - floor(b) * row.y - min(fract(b), row.y)) / w, 0.0, 1.0);
			float both = shares[bed_slot] + shares[row_slot];
			vec3 mean = (land_mean[place_kinds[bed_slot]].rgb * shares[bed_slot] + land_mean[place_kinds[row_slot]].rgb * dye * shares[row_slot]) / max(both, 1e-3);
			shares[bed_slot] = both * (1.0 - ridge);
			shares[row_slot] = both * ridge;
			crop_tint = vec4(mean, both);
		}
	}
	int first = 0;
	int second = -1;
	int third = -1;
	for (int k = 0; k < 12; k++) {
		int kind = place_kinds[k];
		stony += kind == 7 || kind == 11 || kind == 12 || kind == 13 ? shares[k] : 0.0;
		if (k > 0) {
			if (shares[k] > shares[first]) {
				third = second; second = first; first = k;
			} else if (second < 0 || shares[k] > shares[second]) {
				third = second; second = k;
			} else if (third < 0 || shares[k] > shares[third]) {
				third = k;
			}
		}
	}
	float face_here = 0.0;
	if (faces_live > 0.0) {
		float turned = smoothstep(0.1, 0.25, 1.0 - dot(normal, drawn)) * (1.0 - smoothstep(0.8, 1.6, pixel));
		float steepest = min(normal.y, drawn.y);
		face_here = max(turned, smoothstep(0.35, 0.6, 1.0 - steepest));
		vec2 rises = mix(ROCK_LOW, ROCK_HIGH, land_facts.g);
		face_here *= smoothstep(rises.x, rises.y, sqrt(max(1.0 - steepest * steepest, 0.0)) / max(steepest, 0.001)) * faces_live;
	}
	Ground near = Ground(tone, 0.5);
	if (shown > 0.0) {
		Ground one = material(place_kinds[first], xz, dx, dy);
		vec3 mean = land_mean[place_kinds[first]].rgb * (crop_tint.a > 0.0 && first == row_slot ? dye : vec3(1.0));
		one.colour *= mean;
		vec3 sum = mean * shares[first];
		float done = shares[first];
		if (shares[second] > 0.02) {
			Ground two = material(place_kinds[second], xz, dx, dy);
			mean = land_mean[place_kinds[second]].rgb * (crop_tint.a > 0.0 && second == row_slot ? dye : vec3(1.0));
			two.colour *= mean;
			done += shares[second];
			lay(one, two, shares[second] / done);
			sum += mean * shares[second];
		}
		if (shares[third] > 0.05) {
			Ground more = material(place_kinds[third], xz, dx, dy);
			mean = land_mean[place_kinds[third]].rgb * (crop_tint.a > 0.0 && third == row_slot ? dye : vec3(1.0));
			more.colour *= mean;
			done += shares[third];
			lay(one, more, shares[third] / done);
			sum += mean * shares[third];
		}
		sum /= max(done, 1e-3);
		sum = crop_tint.a > 0.0 ? mix(sum, crop_tint.rgb, clamp(crop_tint.a / max(done, 1e-3), 0.0, 1.0)) : sum;
		vec3 ratio = one.colour / max(sum, vec3(0.02));
		float slope = length(normal.xz) / max(normal.y, 0.001);
		vec2 band = mix(ROCK_LOW, ROCK_HIGH, land_facts.g);
		float rock = smoothstep(band.x, band.y, slope + (wide.g - 0.5) * 0.3);
		rock = max(rock, land_facts.r) * (1.0 - light_facts.g);
		if (rock > 0.0) {
			ratio = mix(ratio, rock_ratio(drawn, world_dx, world_dy), rock);
		}
		vec3 base = tone;
		if (face_here > 0.001) {
			vec3 wall = textureLod(place_tone, vec3(at, 2.0), 0.0).rgb * face_bands(xz);
			base = mix(tone, wall, face_here);
			ratio = mix(ratio, rock_ratio(drawn, world_dx, world_dy), face_here * (1.0 - rock));
		}
		near = Ground(base * mix(vec3(1.0), ratio, shown), one.height);
	}
	float litter = light_facts.b;
	vec3 color = near.colour;
	if (accents_live > 0.0 && face_here < 0.99) {
		vec3 plain_land = color;
		color *= accents_laid(tone, vec2(xz.x + world_origin.x * 16.0, xz.y - world_origin.y * 16.0), at, pixel, dx, dy);
		color *= 1.0 + textureLod(place_accents, vec3(at, 3.0), 0.0).w * (smoothstep(0.25, 0.7, nA.g) - crowns_mean);
		if (light_facts.a > 0.01) {
			float hollow = smoothstep(0.38, 0.78, textureLod(noise_map, xz / 29.0, log2(max(pixel * 256.0 / 29.0, 1.0))).g * 0.65 + textureLod(noise_map, xz / 260.0, 0.0).b * 0.35);
			color *= 1.0 - light_facts.a * (hollow - hollow_mean);
		}
		color = mix(color, plain_land, face_here);
	}
	vec2 d2 = vec2(cell.x - near_rect.x, near_rect.y - cell.y) / near_rect.z;
	vec4 p = textureLod(world_paint, vec2(d2.x * 0.5, d2.y), 0.0);
	vec4 way = textureLod(world_paint, vec2(0.5 + d2.x * 0.5, d2.y), 0.0);
	float rockish = land_facts.r;
	float slope_here = length(normal.xz) / max(normal.y, 0.001);
	float wood_read = smoothstep(0.45, 0.85, litter) * (1.0 - max(smoothstep(0.7, 1.1, slope_here), rockish));
	vec4 ground_room = texelFetch(room_fields, ivec3(home, 0), 0);
	int room = int(floor(ground_room.a * 255.0 / 28.0 + 0.5)) - 1;
	if (room <= 3) {
		float kv = p.b;
		float road = smoothstep(0.55, 0.7, kv);
		float stones = smoothstep(0.3, 0.7, stony) * (1.0 - road);
		bool marked = kv >= 0.45;
		float hw = mix(mix(1.25, 1.5, stones), 2.0, road);
		float d = p.g * 4.0 * hw;
		float run = 1.0;
		vec2 across = vec2(1.0, 0.0);
		if (way.a > 0.5) {
			vec2 offset = (way.rg * 255.0 - 128.0) / 16.0;
			float half_width = max(way.b * 255.0 / 32.0, 0.05);
			across = length(offset) > 0.01 ? -offset / length(offset) : vec2(1.0, 0.0);
			d = min(length(offset), p.g * 4.0 * max(half_width, 0.5));
			run = half_width / (marked ? mix(1.25, 2.0, road) : 1.0);
			hw = half_width * mix(1.0, 1.2, stones);
		}
		float show = marked ? 0.95 : max(0.88 * kv, 0.6 * wood_read);
		show *= mix(0.72, 1.0, smoothstep(0.3, 0.7, wide.b)) * smoothstep(0.2, 0.7, run) * (1.0 - smoothstep(4.0, 8.0, pixel)) * mix(1.0, 0.8, rockish) * ways_shown * land_facts.b * (1.0 - 0.6 * light_facts.g) * (1.0 - face_here);
		if (marked) {
			if (d / max(hw, 0.3) < 3.1) {
				Bed b = Bed(color, light_facts.r, litter, land_facts.a, water_facts.g, max(water_facts.g, smoothstep(0.3, 0.6, p.a)), d, hw, pixel, across, turn, nA, nB, nC);
				ivec2 here = road_cell(home);
				vec2 f = r - vec2(home);
				ivec2 side = ivec2(f.x >= 0.5 ? 1 : -1, f.y >= 0.5 ? 1 : -1);
				vec2 line = 0.5 - abs(f - 0.5);
				ivec2 road_x = road_cell(home + ivec2(side.x, 0));
				ivec2 road_y = road_cell(home + ivec2(0, side.y));
				bool off_x = road_x.x > 0 && here.x > 0 && road_x != here;
				bool off_y = road_y.x > 0 && here.x > 0 && road_y != here;
				bool take_x = off_x && (!off_y || line.x <= line.y);
				int fallback = smoothstep(0.8, 0.88, kv) > 0.5 ? COVER_ROAD_SETTS : (stones > 0.5 ? COVER_ROAD_STONY : COVER_ROAD_DIRT);
				vec4 laid = way_look(here.x > 0 ? here.x : fallback, here.x > 0 ? here.y : COVER_ROAD_WORN, xz, dx, dy, b);
				if (off_x || off_y) {
					float beside_share = 0.5 * (1.0 - smoothstep(0.0, 0.2, take_x ? line.x : line.y));
					if (beside_share > 0.001) {
						ivec2 there = take_x ? road_x : road_y;
						vec4 beside = way_look(there.x, there.y, xz, dx, dy, b);
						float size = road_stone_size_of(here.x);
						float size_b = road_stone_size_of(there.x);
						if ((size > 0.0) != (size_b > 0.0)) {
							float lot = 0.06 + 0.88 * smoothstep(0.25, 0.75, textureLod(noise_map, xz / 2.3 + vec2(0.71, 0.13), 0.0).g);
							float paved = size > 0.0 ? 1.0 - beside_share : beside_share;
							float unit = max(size, size_b);
							float stands = mix(paved, 1.0 - smoothstep(paved - 0.08, paved + 0.08, lot), 1.0 - smoothstep(unit * 0.2, unit * 0.6, pixel));
							beside_share = size > 0.0 ? 1.0 - stands : stands;
						}
						laid = mix(laid, beside, beside_share);
					}
				}
				laid.rgb = mix(laid.rgb, vec3(0.30, 0.26, 0.20), smoothstep(0.3, 0.6, p.a) * 0.7);
				color = mix(color, laid.rgb, laid.a * show);
			}
		} else {
			vec3 trodden = mix(color * vec3(1.06, 1.02, 0.86) * 0.92, color * WOOD_TRODDEN, wood_read);
			float core = 1.0 - smoothstep(0.3, 1.1, d / max((mix(0.9, 0.7, wood_read) + (nB.r - 0.5) * 0.5) * min(run, 1.3), 0.05));
			color = mix(color, trodden, core * show * (1.0 - step(0.78, nC.r) * 0.5));
			float dark = WOOD_BAND * wood_read * (1.0 - p.r);
			color *= (1.0 - dark * (1.0 - clamp(core * show * 1.6, 0.0, 1.0))) / (1.0 - dark);
		}
	}
	color = water_room(color, xz, water_facts.r, dx, dy);
	ALBEDO = to_output(color);
}
