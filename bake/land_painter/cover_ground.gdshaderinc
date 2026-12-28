#ifndef COVER_GROUND_INCLUDED
#define COVER_GROUND_INCLUDED

#include "res://src/shared/world/shaders/cover_codecs.gdshaderinc"
#include "res://src/shared/world/shaders/ground_pictures.gdshaderinc"
#include "res://bake/land_painter/ground_field.gdshaderinc"

const float COVER_ROAD_BLEND = 0.2;

#ifdef LAND_TONE
uniform float accents_off = 0.0;
uniform float accents_probe = 0.0;
uniform float bake_pixel = 0.0;
#define PIXEL_DX(v) (bake_pixel > 0.0 ? vec2(bake_pixel, 0.0) : dFdx(v))
#define PIXEL_DY(v) (bake_pixel > 0.0 ? vec2(0.0, bake_pixel) : dFdy(v))
#define PIXEL_WIDTH(v) (bake_pixel > 0.0 ? bake_pixel * 1.41421356 : length(fwidth(v)))
#else
#define PIXEL_DX(v) dFdx(v)
#define PIXEL_DY(v) dFdy(v)
#define PIXEL_WIDTH(v) length(fwidth(v))
#endif

struct CoverMix {
	float hold;
	ivec3 layers;
	vec3 weights;
	vec3 tint0;
	vec3 tint1;
	vec3 tint2;
	float bump;
	vec3 state_mul;
	float desat;
	float charred;
	float bloom;
	ivec4 accents;
	vec4 shares;
	vec4 few;
	vec2 home;
	float fade;
	float litter;
	float stony;
	float sandy;
	float muddy;
	float open;
#ifdef LAND_TONE
	vec4 crop_a;
	float crop_e;
#endif
	float meadow;
	int road_surface;
	int road_condition;
	int road_surface_b;
	int road_condition_b;
	float road_b;
};
#ifdef LAND_TONE
float crop_of(CoverMix m, int k) {
	return k < 4 ? m.crop_a[k] : m.crop_e;
}
#endif

bool cover_is_grass(int kind) {
	return kind <= 0 || kind >= COVER_BASE_KIND_COUNT || cover_table(COVER_BASE_ROW, kind * COVER_BASE_WIDTH + 9) > 0.5;
}

bool cover_is_meadow(int kind) {
	return kind == COVER_GRASS_KIND || kind == COVER_MEADOW_KIND || kind == COVER_PASTURE_KIND;
}

int cover_base_row(int kind, int column) {
	return int(cover_table(COVER_BASE_ROW, kind * COVER_BASE_WIDTH + column));
}

vec3 cover_base_tint(int kind) {
	int at = kind * COVER_BASE_WIDTH;
	return vec3(cover_table(COVER_BASE_ROW, at + 2), cover_table(COVER_BASE_ROW, at + 3), cover_table(COVER_BASE_ROW, at + 4));
}

void cover_add(inout CoverMix m, int layer, float w, vec3 tint) {
	if (w <= 0.0 || layer < 0) {
		return;
	}
	if (m.layers.x == layer || m.layers.x < 0) {
		m.layers.x = layer; m.weights.x += w; m.tint0 += tint * w;
	} else if (m.layers.y == layer || m.layers.y < 0) {
		m.layers.y = layer; m.weights.y += w; m.tint1 += tint * w;
	} else if (m.layers.z == layer || m.layers.z < 0) {
		m.layers.z = layer; m.weights.z += w; m.tint2 += tint * w;
	}
	m.hold += w;
	m.litter += (layer == 4 || layer == 5) ? w : 0.0;
	m.stony += (layer == 7 || layer == 11 || layer == 12 || layer == 13) ? w : 0.0;
	m.sandy += layer == 9 ? w : 0.0;
	m.muddy += layer == 8 ? w : 0.0;
}

void cover_add_accent(inout CoverMix m, int kind, float share, float few) {
	if (kind <= 0 || share <= 0.0) {
		return;
	}
	for (int k = 0; k < 4; k++) {
		if (m.accents[k] == kind || m.accents[k] == 0) {
			m.accents[k] = kind;
			m.shares[k] += share;
			m.few[k] = max(m.few[k], few);
			return;
		}
	}
}

void cover_add_kind(inout CoverMix m, int kind, float w, float split, int variant) {
	if (kind <= 0 || kind >= COVER_BASE_KIND_COUNT || w <= 0.0) {
		return;
	}
	int la = cover_base_row(kind, 0);
	int lb = cover_base_row(kind, 1);
	if (variant == COVER_VARIANT_CRACKED && la == 6) {
		la = 15;
	}
	vec3 tint = cover_base_tint(kind);
	if (variant == COVER_VARIANT_WILD && (la == COVER_LAYER_GRASS_WILD || la == COVER_LAYER_HEATH_MOSS)) {
		tint *= la == COVER_LAYER_GRASS_WILD ? vec3(0.65, 1.19, 0.74) : vec3(0.72, 1.17, 0.77);
	}
	vec3 tint_a = tint;
	if (variant == COVER_VARIANT_CRACKED && la == 15) {
		tint_a *= COVER_CRACKED_TINT;
	}
	float b_share = lb >= 0 ? 0.45 * split : 0.0;
	cover_add(m, la, w * (1.0 - b_share), tint_a);
	cover_add(m, lb, w * b_share, tint);
	m.bump += w * cover_table(COVER_BASE_ROW, kind * COVER_BASE_WIDTH + 6);
}

void cover_add_rows(inout CoverMix m, int kind, float w, bool cut) {
	int at = (kind - COVER_CROP_FIRST) * COVER_CROP_ROW_WIDTH;
	int layer = int(cover_table(COVER_CROP_ROW_ROW, at + (cut ? 6 : 2)));
	vec3 tint = cut ? vec3(cover_table(COVER_CROP_ROW_ROW, at + 7), cover_table(COVER_CROP_ROW_ROW, at + 8), cover_table(COVER_CROP_ROW_ROW, at + 9))
		: vec3(cover_table(COVER_CROP_ROW_ROW, at + 3), cover_table(COVER_CROP_ROW_ROW, at + 4), cover_table(COVER_CROP_ROW_ROW, at + 5));
	cover_add(m, layer, w, tint);
	m.bump += w * cover_table(COVER_BASE_ROW, kind * COVER_BASE_WIDTH + 6);
}

void cover_add_state(inout CoverMix m, int state, float w) {
	int at = state * COVER_STATE_WIDTH;
	m.state_mul += w * vec3(cover_table(COVER_STATE_ROW, at), cover_table(COVER_STATE_ROW, at + 1), cover_table(COVER_STATE_ROW, at + 2));
	m.desat += w * cover_table(COVER_STATE_ROW, at + 3);
	m.charred += w * cover_table(COVER_STATE_ROW, at + 4);
}

CoverMix cover_empty() {
	CoverMix m;
	m.hold = 0.0;
	m.layers = ivec3(-1);
	m.weights = vec3(0.0);
	m.tint0 = vec3(0.0);
	m.tint1 = vec3(0.0);
	m.tint2 = vec3(0.0);
	m.bump = 0.0;
	m.state_mul = vec3(0.0);
	m.desat = 0.0;
	m.charred = 0.0;
	m.bloom = 0.0;
	m.accents = ivec4(0);
	m.shares = vec4(0.0);
	m.few = vec4(0.0);
	m.home = vec2(0.0);
	m.fade = 0.0;
	m.litter = 0.0;
	m.stony = 0.0;
	m.sandy = 0.0;
	m.muddy = 0.0;
	m.open = 0.0;
	m.meadow = 0.0;
	m.road_surface = 0;
	m.road_condition = 0;
	m.road_surface_b = 0;
	m.road_condition_b = 0;
	m.road_b = 0.0;
	return m;
}

vec4 cover_cell_texel(ivec2 c, int layer) {
	ivec2 cells = textureSize(room_fields, 0).xy;
	return (c.x < 0 || c.y < 0 || c.x >= cells.x || c.y >= cells.y) ? vec4(0.0) : texelFetch(room_fields, ivec3(c, layer), 0);
}

ivec2 cover_cell_road(ivec2 c) {
	return cover_road(cover_cell_texel(c, ROOM_COVER_REGION_LAYER));
}

vec2 cover_cell_rows(ivec2 c) {
	return cover_row_dir(cover_cell_texel(c, ROOM_COVER_BASE_LAYER));
}

vec2 cover_abs(vec2 xz) {
	return vec2(xz.x + world_origin.x * 16.0, xz.y - world_origin.y * 16.0);
}

vec2 cover_cell_of(vec2 xz) {
	vec2 cell = vec2(xz.x / 16.0 + world_origin.x, -xz.y / 16.0 + world_origin.y);
	return vec2(cell.x - world_box.x + 0.5, world_box.y + 0.5 - cell.y);
}

float cover_pulse(float x, float share) {
	return floor(x) * share + min(fract(x), share);
}

float cover_ridge(int kind, vec2 dir, vec2 xz, float px) {
	if (kind < COVER_CROP_FIRST || kind > COVER_CROP_LAST) {
		return 0.0;
	}
	int at = (kind - COVER_CROP_FIRST) * COVER_CROP_ROW_WIDTH;
	float share = cover_table(COVER_CROP_ROW_ROW, at + 1);
	if (share <= 0.0) {
		return 0.0;
	}
#ifdef LAND_TONE
	return share;
#else
	float row_spacing = cover_table(COVER_CROP_ROW_ROW, at) * COVER_LAND_DETAIL_SCALE;
	float across = dot(cover_abs(xz), vec2(-dir.y, dir.x)) / row_spacing;
	float w = max(px / row_spacing, 1e-3);
	return clamp((cover_pulse(across + 0.5 * w, share) - cover_pulse(across - 0.5 * w, share)) / w, 0.0, 1.0);
#endif
}

void cover_roads(inout CoverMix m, vec2 r) {
	ivec2 home = ivec2(floor(r));
	ivec2 sgn = ivec2(r.x - float(home.x) >= 0.5 ? 1 : -1, r.y - float(home.y) >= 0.5 ? 1 : -1);
	ivec2 road_here = cover_cell_road(home);
	m.road_surface = road_here.x;
	m.road_condition = road_here.y;
	vec2 to_line = 0.5 - abs(r - floor(r) - 0.5);
	ivec2 road_x = cover_cell_road(home + ivec2(sgn.x, 0));
	ivec2 road_y = cover_cell_road(home + ivec2(0, sgn.y));
	bool differs_x = road_x.x > 0 && road_here.x > 0 && road_x != road_here;
	bool differs_y = road_y.x > 0 && road_here.x > 0 && road_y != road_here;
	if (differs_x || differs_y) {
		bool take_x = differs_x && (!differs_y || to_line.x <= to_line.y);
		ivec2 beside = take_x ? road_x : road_y;
		m.road_surface_b = beside.x;
		m.road_condition_b = beside.y;
		m.road_b = 0.5 * (1.0 - smoothstep(0.0, COVER_ROAD_BLEND, take_x ? to_line.x : to_line.y));
	}
}

CoverMix cover_read(vec2 xz) {
	CoverMix m = cover_empty();
	m.fade = field_fade;
	vec2 r = cover_cell_of(xz);
	m.home = floor(r) + 0.5;
	cover_roads(m, r);
#ifdef LAND_TONE
	m.crop_a = vec4(0.0);
	m.crop_e = 0.0;
#endif
	float px = PIXEL_WIDTH(xz);
	float split = smoothstep(0.3, 0.7, texture(noise_map, xz / 13.0 + vec2(0.61, 0.37)).b * 0.7 + texture(noise_map, xz / 4.1 + vec2(0.29, 0.13)).r * 0.3);
	vec2 rows = cover_cell_rows(ivec2(floor(r)));
	vec2 a = field_at(cover_abs(xz));
	ivec2 n = ivec2(floor(a));
	vec2 f = a - vec2(n);
	float states[8] = float[8](0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
	float total = 0.0;
	for (int c = 0; c < 4; c++) {
		ivec2 corner = ivec2(c & 1, c >> 1);
		float wc = (corner.x == 1 ? f.x : 1.0 - f.x) * (corner.y == 1 ? f.y : 1.0 - f.y);
		ivec2 local;
		int layer = field_layer(n + corner, local);
		if (layer < 0 || wc <= 0.0) {
			continue;
		}
		vec4 keys = field_picture(local, layer, 0);
		vec4 weights = field_picture(local, layer, 1);
		vec4 rest = field_picture(local, layer, 2);
		vec4 accents = field_picture(local, layer, 3);
		vec4 shares = field_picture(local, layer, 4);
		int both = cover_byte(rest.r);
		int state_a = both & COVER_STATE_MASK;
		int state_b = (both >> COVER_FIELD_STATE_B_SHIFT) & COVER_STATE_MASK;
		float grass_living = 0.0;
		if (field_pictures > COVER_FIELD_GRASS_PICTURE) {
			vec4 grass = field_picture(local, layer, COVER_FIELD_GRASS_PICTURE);
			int first = cover_byte(grass.r);
			if (((first >> COVER_FIELD_GRASS_STATE_SHIFT) & COVER_STATE_MASK) == COVER_STATE_GROWING) {
				int grass_a = first & COVER_KIND_MASK;
				int grass_b = cover_byte(grass.g) & COVER_KIND_MASK;
				float share = grass.b;
				float living = (cover_is_meadow(grass_a) ? share : 0.0) + (cover_is_meadow(grass_b) ? 1.0 - share : 0.0);
				grass_living = grass.a * living;
				m.meadow += wc * grass_living;
			}
		}
		float loam_keep = 1.0 - smoothstep(0.0, 0.36, grass_living);
		float held = 0.0;
		for (int e = 0; e < COVER_FIELD_ENTRIES; e++) {
			float w = weights[e] * wc;
			if (w <= 0.0) {
				continue;
			}
			int key = cover_byte(keys[e]);
			int kind = key & COVER_KIND_MASK;
			int variant = key >> COVER_FIELD_VARIANT_SHIFT;
			if (kind == COVER_LOAM_KIND && loam_keep < 1.0) {
				w *= loam_keep;
				if (w <= 0.0) {
					continue;
				}
			}
#ifdef LAND_TONE
			if (kind >= COVER_CROP_FIRST && kind <= COVER_CROP_LAST) {
				if (kind - COVER_CROP_FIRST < 4) {
					m.crop_a[kind - COVER_CROP_FIRST] += w;
				} else {
					m.crop_e += w;
				}
			}
#endif
			float ridge = cover_ridge(kind, rows, xz, px);
			if (ridge > 0.0) {
				cover_add_rows(m, kind, w * ridge, state_a == 1 || variant == COVER_VARIANT_STUBBLE);
			}
			cover_add_kind(m, kind, w * (1.0 - ridge), split, variant);
			held += w;
		}
		states[state_a] += held * (1.0 - rest.g);
		states[state_b] += held * rest.g;
		m.bloom += wc * rest.b;
		m.open += wc * rest.a;
		for (int s = 0; s < COVER_ACCENT_SLOTS; s++) {
			int one = cover_byte(accents[s]);
			cover_add_accent(m, one & COVER_ACCENT_KIND_MASK, wc * shares[s], (one & COVER_FIELD_FEW_BIT) != 0 ? 1.0 : 0.0);
		}
		total += held;
	}
	if (total > 0.0) {
		int first = 0;
		for (int s = 1; s < 8; s++) {
			first = states[s] > states[first] ? s : first;
		}
		int second = first == 0 ? 1 : 0;
		for (int s = 0; s < 8; s++) {
			second = (s != first && states[s] > states[second]) ? s : second;
		}
		float kept = states[first] + states[second];
		cover_add_state(m, first, states[first] / kept);
		cover_add_state(m, second, states[second] / kept);
		m.tint0 /= max(m.weights.x, 1e-4);
		m.tint1 /= max(m.weights.y, 1e-4);
		m.tint2 /= max(m.weights.z, 1e-4);
		m.bump /= total;
	}
	if (m.weights.y > m.weights.x) {
		m.layers.xy = m.layers.yx; m.weights.xy = m.weights.yx; vec3 t = m.tint0; m.tint0 = m.tint1; m.tint1 = t;
	}
	if (m.weights.z > m.weights.x) {
		m.layers.xz = m.layers.zx; m.weights.xz = m.weights.zx; vec3 t = m.tint0; m.tint0 = m.tint2; m.tint2 = t;
	}
	return m;
}

vec3 cover_layer_base(int layer) {
	vec3 grass = srgb_in(grass_color);
	if (layer == 0) return grass * vec3(1.04, 1.0, 0.88);
	if (layer == 1 || layer < 0 || layer >= COVER_LAYER_COUNT) return grass;
	if (layer == 2) return srgb_in(meadow_color) * vec3(0.9, 0.97, 0.9);
	vec3 mean = cover_mean_drawn(layer);
	float grey = dot(mean, COVER_LUMA);
	vec3 c = mix(vec3(grey), mean, cover_table(COVER_LAYER_ROW, layer * COVER_LAYER_WIDTH + 3));
	float g = dot(grass, COVER_LUMA);
	float l = dot(c, COVER_LUMA);
	float lo = cover_table(COVER_LAYER_ROW, layer * COVER_LAYER_WIDTH + 4);
	float hi = cover_table(COVER_LAYER_ROW, layer * COVER_LAYER_WIDTH + 5);
	return c * (clamp(l, lo * g, hi * g) / max(l, 1e-4));
}

vec3 cover_in_light(vec3 c) {
	float l = dot(c, COVER_LUMA);
	return c * (clamp(l, COVER_LIGHT_MIN, COVER_LIGHT_MAX) / max(l, 1e-4));
}

vec3 cover_flat(CoverMix m) {
	if (m.hold <= 0.0) {
		return vec3(0.0);
	}
	vec3 c = cover_layer_base(m.layers.x) * m.tint0 * m.weights.x;
	if (m.layers.y >= 0) c += cover_layer_base(m.layers.y) * m.tint1 * m.weights.y;
	if (m.layers.z >= 0) c += cover_layer_base(m.layers.z) * m.tint2 * m.weights.z;
	return c / m.hold;
}

float cover_cut(float share) {
	float p = clamp(1.0 - share, 0.02, 0.98);
	return 0.5 + COVER_NOISE_SD * log(p / (1.0 - p)) / 1.702;
}

vec3 cover_state(vec3 c, CoverMix m, vec2 xz) {
	if (m.hold <= 0.0) {
		return c;
	}
	c *= m.state_mul;
	float grey = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(c, vec3(grey), m.desat);
	float speck = texture(noise_map, xz / 1.3 + vec2(0.37, 0.91)).a;
	return mix(c, c * COVER_CHAR_DARK, m.charred * smoothstep(0.45, 0.65, speck));
}

vec3 cover_accents(vec3 c, CoverMix m, vec2 xz) {
#ifdef LAND_TONE
	if (accents_probe > 0.5) {
		return c * 0.5;
	}
	if (accents_off > 0.5) {
		return c;
	}
#endif
	if (m.accents.x <= 0) {
		return c;
	}
	vec2 r = cover_cell_of(xz);
	vec2 pa = cover_abs(xz);
	for (int k = 0; k < 4; k++) {
		int kind = m.accents[k];
		if (kind <= 0) {
			continue;
		}
		int at = kind * COVER_ACCENT_WIDTH;
		float scale = cover_table(COVER_ACCENT_ROW, at + 5) * COVER_LAND_DETAIL_SCALE;
		vec2 seed = vec2(float(kind) * 0.137, float(kind) * 0.291);
		float n = texture(noise_map, pa / (scale * 2.2) + seed).r * 0.62 + texture(noise_map, pa / (scale * 0.8) + seed.yx).r * 0.38;
		float cut = cover_cut(m.shares[k]);
		float mask = smoothstep(cut - COVER_MASK_EDGE, cut + COVER_MASK_EDGE, n);
		if (m.few[k] > 0.0) {
			ivec2 hc = ivec2(floor(m.home));
			float angle = cell_hash(hc + ivec2(kind * 7, kind * 13)) * 6.2831853;
			float away = mix(COVER_FEW_AWAY_NEAR, COVER_FEW_AWAY_FAR, cell_hash(hc.yx + ivec2(kind * 31, kind * 17))) * COVER_LAND_DETAIL_SCALE;
			vec2 blob = vec2(cos(angle), sin(angle)) * away / 16.0;
			float d = length((r - m.home - blob) * 16.0) + (texture(noise_map, pa / 1.7 + seed).g - 0.5) * 0.8;
			float radius = COVER_FEW_RADIUS * COVER_LAND_DETAIL_SCALE;
			mask = max(mask, 1.0 - smoothstep(radius * 0.75, radius * 1.15, d));
		}
		if (mask <= 0.0) {
			continue;
		}
		float strength = min(cover_table(COVER_ACCENT_ROW, at + 4) * COVER_ACCENT_GAIN, COVER_ACCENT_MOST) * (1.0 - m.fade);
		vec3 tint = vec3(cover_table(COVER_ACCENT_ROW, at + 1), cover_table(COVER_ACCENT_ROW, at + 2), cover_table(COVER_ACCENT_ROW, at + 3));
		float grain = 1.0 + (texture(noise_map, pa / 3.7 + seed.yx).r - 0.5) * 2.0 * COVER_ACCENT_GRAIN;
		vec3 target = c * tint * grain;
		if (kind == 1 || kind == 3) {
			strength *= mix(COVER_BLOOM_STRENGTH[0], COVER_BLOOM_STRENGTH[1], m.bloom);
			mask *= smoothstep(0.42, 0.62, texture(noise_map, pa / 0.7 + seed).a);
		} else if (cover_table(COVER_ACCENT_ROW, at) >= 0.0) {
			vec3 stone = cover_layer_base(int(cover_table(COVER_ACCENT_ROW, at)));
			target = stone * grain * clamp(dot(c, COVER_LUMA) / max(dot(stone, COVER_LUMA), 1e-4), 0.8, 1.2);
		} else {
			mask *= mix(0.55, 1.0, smoothstep(0.35, 0.65, texture(noise_map, pa / 1.6 + seed).g));
		}
		target = cover_in_light(target);
		c = mix(c, target, mask * strength);
	}
	return c;
}

#endif
