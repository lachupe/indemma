#ifndef LIT_SHEEN
#define LIT_SHEEN lit_as_rooms_sheen
#endif
uniform ivec4 land_cut_shape = ivec4(0);
uniform vec4 land_cut_box = vec4(0.0, 0.0, 128.0, 0.0);
uniform int land_cut_count = 0;

float land_cut_at(int index) {
	int width = textureSize(land_window, 0).x;
	return texelFetch(land_window, ivec2(index % width, land_cut_shape.z + index / width), 0).r;
}

bool in_land_cut(vec2 p) {
	ivec2 bucket = ivec2(floor((p - land_cut_box.xy) / land_cut_box.z));
	if (bucket.x < 0 || bucket.y < 0 || bucket.x >= land_cut_shape.x || bucket.y >= land_cut_shape.y) {
		return false;
	}
	int span = (bucket.y * land_cut_shape.x + bucket.x) * 2;
	int first = int(land_cut_at(span) + 0.5);
	int held = int(land_cut_at(span + 1) + 0.5);
	for (int k = 0; k < held; k++) {
		int e = first + k * 5;
		vec4 r = vec4(land_cut_at(e), land_cut_at(e + 1), land_cut_at(e + 2), land_cut_at(e + 3));
		if (p.x <= r.x || p.y <= r.y || p.x >= r.z || p.y >= r.w) {
			continue;
		}
		float round_by = land_cut_at(e + 4);
		if (round_by <= 0.0) {
			return true;
		}
		vec2 half_size = (r.zw - r.xy) * 0.5;
		float small = min(half_size.x, half_size.y);
		float radius = round_by * small;
		vec2 q = abs(p - (r.xy + r.zw) * 0.5) - half_size + radius;
		float inside = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
		float wander = textureLod(noise_map, p / 1.7, 0.0).a * 0.18 * small;
		if (inside + wander < 0.0) {
			return true;
		}
	}
	return false;
}

vec4 region_rock(vec2 xz) {
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	if (region_rock_on) {
		vec2 wobble = (texture(noise_map, xz / 71.0 + vec2(0.23, 0.61)).rg - 0.5) * 22.0;
		vec4 r = texture(world_land, vec3(world_uv(xz + wobble), float(LAND_ROCK_LAYER)));
		return vec4(r.rgb, r.a * 2.0);
	}
#endif
	return vec4(srgb_in(rock_color), 1.0);
}
vec3 region_high(vec3 rock) {
	return rock * srgb_in(high_rock_color) / max(srgb_in(rock_color), vec3(0.001));
}

#ifndef LAND_BAKE
int zone_cell(ivec2 c) {
	ivec2 t = ivec2(c.x - int(world_box.x), int(world_box.y) - c.y);
	ivec2 size = textureSize(zone_map, 0);
	if (t.x < 0 || t.y < 0 || t.x >= size.x || t.y >= size.y) {
		return 0;
	}
	return int(texelFetch(zone_map, t, 0).r * 255.0 + 0.5);
}

vec4 zone_vote(vec2 p) {
	ivec2 b = ivec2(floor(p));
	int ids[16];
	float weights[16];
	float total = 0.0;
	for (int k = 0; k < 16; k++) {
		ivec2 c = b + ivec2(k % 4 - 1, k / 4 - 1);
		ids[k] = zone_cell(c);
		vec2 d = vec2(c) - p;
		weights[k] = exp(-dot(d, d) / 0.98);
		total += weights[k];
	}
	float best = 0.0;
	float next = 0.0;
	int best_id = 0;
	int next_id = 0;
	float hovered = 0.0;
	for (int i = 0; i < 16; i++) {
		bool counted = false;
		for (int j = 0; j < i; j++) {
			if (ids[j] == ids[i]) {
				counted = true;
			}
		}
		if (counted) {
			continue;
		}
		float share = 0.0;
		for (int j = i; j < 16; j++) {
			if (ids[j] == ids[i]) {
				share += weights[j];
			}
		}
		share /= total;
		if (zone_hover > 0 && ids[i] == zone_hover) {
			hovered = share;
		}
		if (share > best) {
			next = best;
			next_id = best_id;
			best = share;
			best_id = ids[i];
		} else if (share > next) {
			next = share;
			next_id = ids[i];
		}
	}
	return vec4(best - next, float(best_id), float(next_id), hovered);
}
#endif

const vec3 EARTH_OCHRE = vec3(0.64, 0.41, 0.22);
const vec3 EARTH_PALE = vec3(0.74, 0.57, 0.37);
const vec3 EARTH_DARK = vec3(0.45, 0.28, 0.16);
const vec3 CLAY_DARK = vec3(0.33, 0.27, 0.20);
const vec3 CLAY_MID = vec3(0.47, 0.38, 0.28);
const vec3 CLAY_PALE = vec3(0.56, 0.48, 0.37);
const vec3 SAND_ORANGE = vec3(0.72, 0.41, 0.20);
const vec3 SAND_PALE = vec3(0.80, 0.58, 0.36);
const vec3 SAND_DARK = vec3(0.55, 0.29, 0.15);
const vec3 SAND_RED = vec3(0.62, 0.28, 0.15);
const vec3 BANK_DARK = vec3(0.17, 0.13, 0.10);
const vec3 BANK_SOIL = vec3(0.31, 0.23, 0.16);
const vec3 BANK_ROOT = vec3(0.50, 0.40, 0.29);
const vec3 CHALK_WHITE = vec3(0.86, 0.85, 0.80);
const vec3 CHALK_GREY = vec3(0.67, 0.67, 0.63);
const vec3 CHALK_SHINGLE = vec3(0.71, 0.69, 0.63);
const vec3 CHALK_MIST = vec3(0.84, 0.86, 0.88);
const vec3 ICE_FACE = vec3(0.74, 0.82, 0.87);
const vec3 ROOT_BROWN = vec3(0.30, 0.24, 0.15);
const float STRATUM = 1.3;
float face_hash(float n) {
	n = fract(n * 0.1031);
	n *= n + 33.33;
	n *= n + n;
	return fract(n);
}
float face_noise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(face_hash(i), face_hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}
float face_noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n = i.x + i.y * 57.0;
	return mix(mix(face_hash(n), face_hash(n + 1.0), f.x), mix(face_hash(n + 57.0), face_hash(n + 58.0), f.x), f.y);
}
vec4 face_families(float along, vec4 w, float yy, vec4 layer, vec4 broad, float tone, float grain, float up, float variant) {
	float v01 = variant / 3.0;
	vec3 c = vec3(0.0);
	float lip_most = 0.0;
	if (w.x > 0.001) {
		vec3 clay = mix(mix(srgb_in(CLAY_DARK), srgb_in(CLAY_MID), smoothstep(0.0, 0.5, tone)), srgb_in(CLAY_PALE), smoothstep(0.5, 1.0, tone));
		float seam = 1.0 - smoothstep(0.0, 0.12, fract(yy / (STRATUM * 1.6) + layer.g * 0.8));
		float gully = smoothstep(0.6, 0.85, face_noise(along / mix(1.8, 3.2, v01) + yy * 0.09)) * smoothstep(0.06, 0.3, up);
		float tuft = smoothstep(0.78, 0.9, face_noise2(vec2(along / 1.3, yy / 0.8)));
		float slump = (1.0 - smoothstep(0.12, 0.45, up)) * smoothstep(0.35, 0.7, face_noise2(vec2(along / 2.1, yy / 1.7) + 7.0));
		clay *= (1.0 - 0.07 * seam) * (1.0 - 0.36 * gully) * (1.0 + 0.1 * (smoothstep(0.45, 0.6, face_noise(along / mix(1.8, 3.2, v01) + yy * 0.09)) - gully)) * mix(1.0, grain, 0.35);
		clay = mix(clay, srgb_in(grass_color) * 0.78, max(tuft * 0.55, slump * mix(0.45, 0.8, v01)));
		c += clay * w.x;
		lip_most += mix(0.3, 1.0, v01) * w.x;
	}
	if (w.y > 0.001) {
		float stratum = STRATUM * mix(0.8, 1.7, v01);
		float seam = 1.0 - smoothstep(0.0, 0.09, fract(yy / stratum + layer.g * 0.35));
		float ledge = smoothstep(0.85, 1.0, fract(yy / stratum + layer.g * 0.35));
		vec3 sand = mix(mix(srgb_in(SAND_DARK), srgb_in(SAND_ORANGE), smoothstep(0.0, 0.5, tone)), srgb_in(SAND_PALE), smoothstep(0.5, 1.0, tone));
		vec3 ochre = mix(mix(srgb_in(EARTH_DARK), srgb_in(EARTH_OCHRE), smoothstep(0.0, 0.5, tone)), srgb_in(EARTH_PALE), smoothstep(0.5, 1.0, tone));
		sand = mix(ochre, sand, smoothstep(0.2, 0.8, broad.a));
		sand = mix(sand, srgb_in(SAND_RED) * mix(0.9, 1.1, tone), 0.45 * v01);
		sand *= (1.0 - 0.36 * seam) * (1.0 + 0.08 * ledge) * mix(1.0, grain, 0.35);
		float in_layer = fract(yy / stratum + layer.g * 0.35);
		float soft_layer = smoothstep(0.15, 0.35, in_layer) * (1.0 - smoothstep(0.65, 0.85, in_layer));
		float h = face_noise2(vec2(along / 1.2, yy / 0.55) + variant * 13.0) * soft_layer;
		float band = smoothstep(0.12, 0.25, up) * (1.0 - smoothstep(0.8, 0.92, up));
		float hollow = smoothstep(0.66, 0.84, h) * band;
		float rim = (smoothstep(0.58, 0.66, h) - smoothstep(0.66, 0.74, h)) * band;
		sand *= (1.0 - 0.55 * hollow) * (1.0 + 0.1 * rim);
		float under = 1.0 - smoothstep(0.05, 0.16 + 0.06 * face_noise(along / 3.1), up);
		sand *= 1.0 - 0.45 * under;
		c += sand * w.y;
		lip_most += 1.2 * w.y;
	}
	if (w.z > 0.001) {
		vec3 soil = mix(srgb_in(BANK_DARK), srgb_in(BANK_SOIL), smoothstep(0.1, 0.9, tone)) * mix(1.0, grain, 0.25);
		soil *= 1.0 - 0.12 * (1.0 - smoothstep(0.0, 0.1, fract(yy / 0.9 + layer.g * 0.6)));
		float strands = along * mix(2.2, 4.6, v01) + sin(yy * 2.7 + along * 0.7) * 0.18;
		float slot = floor(strands);
		float off = abs(fract(strands) - 0.5 - (face_hash(slot) - 0.5) * 0.5);
		float hangs = mix(0.25, 0.95, face_hash(slot + 7.3)) * step(0.3, face_hash(slot + 3.1));
		float root = (1.0 - smoothstep(0.05, 0.16, off)) * smoothstep(1.0 - hangs, 1.0 - hangs + 0.12, up);
		soil = mix(soil, srgb_in(BANK_ROOT) * mix(0.75, 1.05, face_hash(slot + 1.7)), root * 0.85);
		float under = 1.0 - smoothstep(0.12, 0.3 + 0.08 * face_noise(along / 2.3), up);
		soil = mix(soil, srgb_in(BANK_DARK) * vec3(0.55, 0.6, 0.7), under * 0.8);
		c += soil * w.z;
		lip_most += mix(0.6, 1.5, layer.a) * w.z;
	}
	if (w.w > 0.001) {
		vec3 chalk = mix(srgb_in(CHALK_GREY), srgb_in(CHALK_WHITE), smoothstep(0.1, 0.7, tone));
		float groove = abs(fract(along / mix(1.1, 2.6, v01) + face_noise(yy * 0.13 + along * 0.05) * 0.8) - 0.5) * 2.0;
		chalk *= (1.0 - 0.26 * smoothstep(0.62, 1.0, groove)) * (1.0 + 0.05 * (1.0 - groove));
		chalk *= 1.0 - 0.08 * face_noise(along / 0.7);
		chalk *= 1.0 - 0.22 * (1.0 - smoothstep(0.0, 0.05, fract(yy / 3.2 + layer.g * 0.2)));
		float foot = 1.0 - smoothstep(0.06, 0.16 + 0.05 * face_noise(along / 2.7), up);
		float pebble = face_noise2(vec2(along * 3.1, yy * 3.1));
		chalk = mix(chalk, srgb_in(CHALK_SHINGLE) * mix(0.85, 1.08, pebble), foot);
		chalk = mix(chalk, srgb_in(CHALK_MIST), 0.3 * (1.0 - smoothstep(0.0, 0.4, up)));
		c += chalk * w.w;
		lip_most += mix(0.4, 1.6, layer.a) * w.w;
	}
	return vec4(c, lip_most);
}
vec3 soft_face(vec3 rock, vec2 xz, float y, float facing) {
	vec4 w = face_kind;
	float ice = face_more.x;
	float soft = w.x + w.y + w.z + w.w + ice;
	if (soft * facing < 0.002) {
		return rock;
	}
	vec4 broad = textureLod(noise_map, xz / 181.0 + vec2(0.37, 0.11), 0.0);
	float yy = y + (broad.r - 0.5) * 1.6 + (broad.g - 0.5) * 0.6;
	vec4 layer = textureLod(noise_map, vec2(yy / 6.7, 0.29) + xz * 0.0009, 0.0);
	float tone = smoothstep(0.25, 0.8, layer.r * 0.6 + layer.b * 0.4);
	float grain = clamp(dot(rock, vec3(0.2126, 0.7152, 0.0722)) / max(dot(srgb_in(rock_color), vec3(0.2126, 0.7152, 0.0722)), 0.01), 0.75, 1.25);
	float span = max(face_span.x - face_span.y, 0.001);
	float up = clamp((ground - face_span.y) / span, 0.0, 1.0);
	float variant = floor(face_more.y + 0.5);
	vec2 fall = slope_normal.xz;
	float on_z = smoothstep(0.3, 0.7, fall.x * fall.x / max(dot(fall, fall), 1e-6));
	float wobble = broad.b * 9.0;
	vec4 f;
	if (on_z < 0.01) {
		f = face_families(xz.x + wobble, w, yy, layer, broad, tone, grain, up, variant);
	} else if (on_z > 0.99) {
		f = face_families(xz.y + wobble, w, yy, layer, broad, tone, grain, up, variant);
	} else {
		f = mix(face_families(xz.x + wobble, w, yy, layer, broad, tone, grain, up, variant),
			face_families(xz.y + wobble, w, yy, layer, broad, tone, grain, up, variant), on_z);
	}
	vec3 c = (f.rgb + srgb_in(ICE_FACE) * mix(1.0, grain, 0.35) * ice) / soft;
	float earthy = 1.0 - ice / soft;
	float lip = mix(0.3, max(f.a / max(soft - ice, 0.001), 0.3), smoothstep(0.3, 0.8, layer.a)) * step(1.2, span);
	float hang = smoothstep(face_span.x - lip - 0.2, face_span.x - lip + 0.2, ground) * earthy;
	vec3 turf = mix(srgb_in(ROOT_BROWN), srgb_in(grass_color) * 0.8, smoothstep(0.4, 1.0, (ground - face_span.x + lip) / max(lip, 0.01)));
	turf = mix(turf, srgb_in(grass_color) * 0.8, w.w / soft);
	c = mix(c, turf, hang);
	return mix(rock, c, min(soft, 1.0) * facing);
}

struct LandWeather {
	float wet;
	float puddle;
	float lying;
	float ice;
	float frost;
};

struct LandLook {
	vec3 colour;
	vec3 normal;
	float rough;
	float spec;
};

bool land_left_out(vec2 uv, vec3 camera, vec3 camera_dir, vec2 frag, out float cut_rim) {
	cut_rim = 0.0;
	if (inner.z > inner.x && world_xz.x > inner.x && world_xz.x < inner.z && world_xz.y > inner.y && world_xz.y < inner.w) {
		return true;
	}
#ifndef LAND_BAKE
	if (land_cut_count > 0 && in_land_cut(world_xz)) {
		return true;
	}
#endif
	ivec2 mask_size = textureSize(room_mask, 0);
	ivec2 texel = clamp(ivec2(floor(uv * vec2(mask_size))), ivec2(0), mask_size - 1);
	float marked = mark_at(texel);
#ifndef LAND_BAKE
	if (marked > 0.5 && built_in_detail(texel)) {
		if (marked >= FOOTPRINT_TOP) {
			return true;
		}
		if (!footprint_keeps(texel, world_xz) && sunk <= 0.0) {
			return true;
		}
	}
#endif
	float cut_wander = textureLod(noise_map, world_xz / 23.0, 0.0).a;
	float cut_grain = textureLod(noise_map, world_xz / 5.0, 0.0).a;
	if (cutaway > 0.001) {
		vec3 to_eye = camera - look_at;
		vec3 axis = orthographic > 0.5 ? -camera_dir : to_eye / max(length(to_eye), 0.001);
		float eye_distance = dot(to_eye, axis);
		vec3 offset = world_at - look_at;
		float along = dot(offset, axis);
		if (along > cut_away.x * 0.5 && along < eye_distance) {
			vec3 on_line = look_at + axis * along;
			float radius = (orthographic > 0.5 ? CUT_RADIUS * 2.0 : CUT_RADIUS + along * CUT_WIDENS) * cutaway;
			float off = length(offset - axis * along);
			float round_line = 1.0 - smoothstep(radius * 0.4, radius, off);
			float over_line = smoothstep(-cut_under, 0.4, world_at.y - on_line.y + (cut_wander - 0.5) * cut_under);
			float away = smoothstep(cut_away.x, cut_away.y, along + (cut_wander - 0.5) * (cut_away.y - cut_away.x) * 0.8333);
			float amount = round_line * over_line * away;
			float pattern = fract(52.9829189 * fract(dot(frag, vec2(0.06711056, 0.00583715))));
			float threshold = 0.06 + 0.88 * mix(cut_grain, pattern, 0.2);
			if (amount > threshold) {
				return true;
			}
			cut_rim = smoothstep(threshold - 0.4, threshold, amount);
		}
	}
	vec2 inside = vec2(min(uv.x, 1.0 - uv.x) * world_box.z, min(uv.y, 1.0 - uv.y) * world_box.w);
#ifndef LAND_BAKE
	if (texture(noise_map, world_xz / 37.0).a > smoothstep(0.0, edge_cells, min(inside.x, inside.y))) {
		return true;
	}
#endif
	return false;
}

const vec3 ROAD_POOL_SKY = vec3(0.6, 0.67, 0.76);
vec3 road_pool_sheen(vec3 c, float pool, vec3 to_eye) {
	if (pool <= 0.001) {
		return c;
	}
	float facing = clamp(to_eye.y, 0.0, 1.0);
	float fresnel = mix(0.5, 0.95, pow(1.0 - facing, 3.0));
	return mix(c, ROAD_POOL_SKY, pool * fresnel);
}

#ifndef LAND_BAKE
vec3 land_marks(vec3 color, vec2 uv, vec2 class_wander, float open_water, float snow_hold, float road_here, out LandWeather w) {
	float per_cell = float(textureSize(room_mask, 0).x) / world_box.z;
	vec4 lies = land_cover(world_xz + class_wander * 0.25);
	w.frost = lies.y;
	w.wet = 0.0;
	w.puddle = 0.0;
	w.lying = 0.0;
	w.ice = 0.0;
	if (dot(lies, vec4(1.0)) > 0.001) {
		vec2 map_point = vec2(world_xz.x + world_origin.x * 16.0, world_xz.y - world_origin.y * 16.0);
		color = mix(color, cover_ice(map_point, lies.z), cover_icing(lies.z) * open_water);
		float snow_on = lies.x * mix(1.0, smoothstep(0.7, 0.95, lies.z), open_water);
		snow_on *= snow_hold;
		float puddle;
		float lying;
		color = lay_cover(color, map_point, snow_on, lies.y, lies.w * (1.0 - open_water), open_water, road_here, puddle, lying);
		w.wet = lies.w * (1.0 - open_water);
		w.puddle = puddle;
		w.lying = lying;
		w.ice = cover_icing(lies.z) * open_water;
	}
	if (area_amount > 0.001) {
		float area_lod = 1.5 + log2(max(per_cell, 1.0));
		float area = textureLod(room_mask, uv, area_lod).r;
		float inside = smoothstep(0.06, 0.2, area);
		color = mix(color, color * 0.75 + area_tint * 0.25, inside * 0.55 * area_amount);
		float edge = abs(area - 0.12) / max(fwidth(area), 0.0001);
		float border = 1.0 - smoothstep(0.75, 1.75, edge);
		color = mix(color, area_line, border * 0.7 * area_amount);
	}
	if (zones_on && area_amount > 0.001) {
		vec2 zone_point = vec2(world_xz.x / 16.0 + world_origin.x, -world_xz.y / 16.0 + world_origin.y);
		zone_point += (vec2(edge_noise(zone_point * 0.6), edge_noise(zone_point * 0.6 + vec2(31.0, 7.0))) - 0.5) * 0.9;
		vec4 vote = zone_vote(zone_point);
		int zone_here = int(vote.y + 0.5);
		int zone_other = int(vote.z + 0.5);
		float gap = vote.x / max(fwidth(vote.x), 0.0001);
		float zone_line = 1.0 - smoothstep(0.5, 1.5, gap);
		bool hovered = zone_hover > 0 && (zone_here == zone_hover || zone_other == zone_hover);
		color = mix(color, color * 0.85 + area_line * 0.15, smoothstep(0.35, 0.65, vote.w) * 0.6 * area_amount);
		float strength = zone_here > 0 && zone_other > 0 ? (hovered ? 0.75 : 0.35) : (hovered ? 0.5 : 0.0);
		color = mix(color, area_line, zone_line * strength * area_amount);
	}
	if (room_grid) {
		vec2 grid_cell = vec2(world_xz.x / 16.0 + world_origin.x, -world_xz.y / 16.0 + world_origin.y);
		vec2 grid_point = (grid_cell - floor(grid_cell + 0.5)) * 16.0;
		float grid_edge = min(8.0 - abs(grid_point.x), 8.0 - abs(grid_point.y));
		float grid_pixel = max(fwidth(grid_edge), 0.02);
		float grid_line = (1.0 - smoothstep(grid_pixel * 0.75, grid_pixel * 1.75, grid_edge)) * (1.0 - smoothstep(1.2, 2.8, grid_pixel));
		float grid_strength = 0.55;
		if (room_grid_soft) {
			ivec2 grid_home = ivec2(floor(vec2(grid_cell.x - world_box.x + 0.5, world_box.y + 0.5 - grid_cell.y)));
			ivec2 grid_size = textureSize(room_mask, 0);
			int grid_per = max(grid_size.x / max(int(world_box.z), 1), 1);
			ivec2 grid_texel = grid_home * grid_per + ivec2(grid_per / 2);
			bool grid_room = grid_texel.x >= 0 && grid_texel.y >= 0 && grid_texel.x < grid_size.x && grid_texel.y < grid_size.y
				&& texelFetch(room_mask, grid_texel, 0).r > 0.5;
			grid_strength = grid_room ? 0.26 : 0.0;
		}
		color = mix(color, vec3(0.86, 0.87, 0.78), grid_line * grid_strength);
	}
	color *= mix(0.94, 1.04, texture(noise_map, world_xz / 3.1).a);
	return color;
}
#endif

LandLook land_light(vec3 color, vec3 lit_bump, float flat_water, float road_pool, float marsh_here, LandWeather w, float cut_rim, vec3 camera) {
	vec3 to_eye = normalize(camera - world_at);
	color = road_pool_sheen(color, road_pool, to_eye);
	color = road_pool_sheen(color, max(w.wet, w.ice) * LAND_WET_SKY, to_eye);
	float land_rough = mix(LAND_ROUGH_DRY, LAND_ROUGH_MARSH, marsh_here);
	float land_spec = mix(LAND_SPEC_DRY, 0.3, marsh_here);
	float high_snow = smoothstep(snow_line - 30.0, snow_line, ground) * smoothstep(0.55, 0.72, dot(color, COVER_LUMA));
	land_rough = mix(land_rough, LAND_ROUGH_SNOW, high_snow);
	land_spec = mix(land_spec, 0.35, high_snow);
	land_rough = mix(mix(land_rough, 0.45, w.wet), 0.05, w.puddle);
	land_spec = mix(land_spec, 0.6, w.puddle);
	land_rough = mix(land_rough, 0.7, w.frost * 0.5);
	land_rough = mix(land_rough, 0.85, w.lying);
	land_spec = mix(land_spec, 0.3, w.lying);
	land_rough = mix(land_rough, 0.15, w.ice);
	land_spec = mix(land_spec, 0.5, w.ice);
	land_rough = mix(land_rough, 0.08, road_pool);
	land_spec = mix(land_spec, 0.55, road_pool);
	vec3 shaded_normal = normalize(mix(lit_bump, vec3(0.0, 1.0, 0.0), flat_water));
	vec3 lit_normal = slope_sun_normal(shaded_normal);
	float level_light = SLOPE_LIGHT_FILL + SLOPE_LIGHT_GAIN * normalize(SLOPE_LIGHT_FROM).y;
	float sheen_near = 1.0 - smoothstep(0.25, 1.2, max(length(dFdx(world_xz)), length(dFdy(world_xz))));
	LandLook look;
#ifdef LAND_LIT
	color *= mix(1.0, slope_light(shaded_normal) / level_light, relief_share * (1.0 - flat_water));
	float away = smoothstep(reach * 0.35, reach, distance(world_xz, focus));
	color = mix(color, vec3(0.025, 0.026, 0.028), darkness * mix(0.5, 1.0, away));
	color = mix(color, srgb_in(cut_color), cut_rim * 0.7);
	look.spec = land_spec * sheen_near + LAND_SPEC_DRY * (1.0 - sheen_near);
#else
	vec3 sheen = land_sheen(lit_normal, to_eye, land_rough, land_spec) * sheen_near;
	color *= slope_light(shaded_normal);
	color = mix(color * mix(level_light, 1.0, flat_water) * sky_tint, LIT_SHEEN(color, lit_normal, sheen), lit_share);
	float away = smoothstep(reach * 0.35, reach, distance(world_xz, focus));
	color = mix(color, vec3(0.025, 0.026, 0.028), darkness * mix(0.5, 1.0, away));
	color = mix(color, srgb_in(cut_color), cut_rim * 0.7);
	look.spec = land_spec;
#endif
	look.colour = color;
	look.normal = shaded_normal;
	look.rough = land_rough;
	return look;
}
