uniform sampler2DArray far_levels : filter_linear_mipmap, repeat_disable;
uniform vec2 far_first[3];
uniform int far_held[3];
uniform int far_tiles[3];
uniform vec4 far_shape[3];
uniform float far_lod_last = 0.0;

const int FAR_LEVELS = 3;
const int FAR_PASSES = 3;

float far_use(int level, vec2 field, float pixel, out vec3 at, out float lod) {
	vec4 shape = far_shape[level];
	int ring = far_tiles[level];
	if (ring <= 0) {
		return 0.0;
	}
	float span = shape.x * shape.y;
	vec2 tile = floor(field / span);
	ivec2 rel = ivec2(tile - far_first[level]);
	if (rel.x < 0 || rel.y < 0 || rel.x >= ring || rel.y >= ring) {
		return 0.0;
	}
	ivec2 slot = ivec2(int(mod(tile.x, float(ring))), int(mod(tile.y, float(ring))));
	int index = slot.y * ring + slot.x;
	if (((far_held[level] >> index) & 1) == 0) {
		return 0.0;
	}
	float side = shape.y + 2.0 * shape.z;
	at = vec3(((field - tile * span) / shape.x + shape.z) / side, shape.w + float(index * FAR_PASSES));
	lod = clamp(log2(max(pixel / shape.x, 1.0)), 0.0, far_lod_last);
	vec2 inside = (field - far_first[level] * span) / (span * float(ring));
	vec2 edge = min(inside, 1.0 - inside);
	float last = level == FAR_LEVELS - 1 || far_tiles[min(level + 1, FAR_LEVELS - 1)] <= 0 ? 1.0 : 0.0;
	return max(last, smoothstep(0.0, 0.04, min(edge.x, edge.y)) * (1.0 - smoothstep(1.5, 3.0, pixel / shape.x)));
}

vec3 atlas_colour(vec3 atlas_base, vec3 atlas_slope, float atlas_road, float atlas_water, float atlas_marsh, float marshland, float fine) {
	float lightness = dot(atlas_base, COVER_LUMA);
	float yellow = atlas_base.g - atlas_base.b;
	float ruddy = atlas_base.r - atlas_base.g;
	float blueness = (2.0 * atlas_base.b - atlas_base.r - atlas_base.g) / max(lightness, 0.05) + 0.2 * (1.0 - atlas_water);
	float thin = 1.0 - smoothstep(0.5, 0.6, atlas_water);
	float marshy = fine * (0.03 + (0.1 + 0.6 * atlas_marsh) * thin);
	float open_water = 1.0 - (1.0 - smoothstep(-0.42, -0.28, blueness - marshy)) * smoothstep(0.05, 0.2, marshland);
	float covered = smoothstep(0.015, 0.6, atlas_water);
	float wet = covered * (1.0 - open_water);
	atlas_marsh = max(atlas_marsh * (1.0 - smoothstep(0.33, 0.43, lightness)), wet);
	float woods = smoothstep(0.0, 0.04, yellow) * (1.0 - smoothstep(-0.03, 0.01, ruddy)) * (1.0 - smoothstep(0.32, 0.4, lightness)) * (1.0 - atlas_marsh);
	float bright = smoothstep(0.46, 0.7, lightness);
	float field = max(smoothstep(0.02, 0.12, yellow), smoothstep(0.02, 0.06, ruddy)) * (1.0 - woods) * (1.0 - bright);
	vec3 pigment = max(vec3(0.0), mix(vec3(lightness), atlas_base, 1.35));
	vec3 land = mix(pigment, atlas_base, bright);
	land = mix(land, lightness * vec3(0.98, 1.1, 0.66), field * 0.6);
	land = mix(land, lightness * vec3(0.5, 0.86, 0.6), woods * 0.85);
	land = mix(land, atlas_wetland(lightness, wet * 0.2), atlas_marsh * 0.75);
	float facing = dot(atlas_slope.xz, normalize(SLOPE_LIGHT_FROM.xz));
	float rise = facing * 1.6 / (1.0 + abs(facing) * 1.2) * (1.0 - bright * 0.5);
	land *= vec3(1.0) + rise * (rise > 0.0 ? vec3(0.8, 0.74, 0.6) : vec3(0.68, 0.6, 0.44));
	vec3 russet = vec3(0.47, 0.235, 0.1) * (0.8 + lightness * 0.5);
	land = mix(land, russet, smoothstep(0.04, 0.34, atlas_road) * 0.8);
	return mix(land, atlas_open_water(atlas_base), covered * open_water);
}

uniform ivec4 land_cut_shape = ivec4(0);
uniform vec4 land_cut_box = vec4(0.0, 0.0, 128.0, 0.0);
uniform int land_cut_count = 0;

int zone_cell(ivec2 c) {
	ivec2 t = ivec2(c.x - int(world_box.x), int(world_box.y) - c.y);
	ivec2 size = textureSize(zone_map, 0);
	if (t.x < 0 || t.y < 0 || t.x >= size.x || t.y >= size.y) {
		return 0;
	}
	return int(texelFetch(zone_map, t, 0).r * 255.0 + 0.5);
}

float zone_lattice(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 v = lattice_hash(ivec2(i));
	return mix(mix(v.x, v.y, f.x), mix(v.z, v.w, f.x), f.y);
}

const uint CUT_RECORDS_A_ROW = 31u;
const uint CUT_ROW = 190u;
bool in_land_cut(vec2 p, float height) {
	ivec2 bucket = ivec2(floor((p - land_cut_box.xy) / land_cut_box.z));
	if (any(lessThan(bucket, ivec2(0))) || any(greaterThanEqual(bucket, land_cut_shape.xy))) {
		return false;
	}
	uint span = uint(bucket.y * land_cut_shape.x + bucket.x);
	int told = int(texelFetch(land_window, ivec2(int(span % CUT_ROW), land_cut_shape.z + int(span / CUT_ROW)), 0).r + 0.5);
	int first = told >> 6;
	int held = told & 63;
	for (int k = first; k < first + held; k++) {
		ivec2 e = ivec2(int(uint(k) % CUT_RECORDS_A_ROW) * 6, land_cut_shape.w + int(uint(k) / CUT_RECORDS_A_ROW));
		vec4 r = vec4(texelFetch(land_window, e, 0).r, texelFetch(land_window, e + ivec2(1, 0), 0).r, texelFetch(land_window, e + ivec2(2, 0), 0).r, texelFetch(land_window, e + ivec2(3, 0), 0).r);
		if (p.x <= r.x || p.y <= r.y || p.x >= r.z || p.y >= r.w || height >= texelFetch(land_window, e + ivec2(5, 0), 0).r) {
			continue;
		}
		float round_by = texelFetch(land_window, e + ivec2(4, 0), 0).r;
		vec2 half_size = (r.zw - r.xy) * 0.5;
		float small = min(half_size.x, half_size.y);
		float radius = round_by * small;
		vec2 q = abs(p - (r.xy + r.zw) * 0.5) - half_size + radius;
		float inside = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
		float wander = textureLod(noise_map, p / 1.7, 0.0).a * 0.18 * small;
		if (round_by <= 0.0 || inside + wander < 0.0) {
			return true;
		}
	}
	return false;
}

float wander_reach(vec2 p) {
	float edge = 0.0;
	float sweep = 0.0;
	const vec4 AT[3] = vec4[3](vec4(0.19, 0.0, 0.0, 0.7), vec4(0.71, 17.0, 5.0, 0.3), vec4(0.025, -31.0, 11.0, 0.0));
	for (int k = 0; k < 3 + KEEP_LOOP; k++) {
		vec4 a = AT[k];
		float n = zone_lattice(p * a.x + a.yz);
		edge += n * a.w;
		sweep = n;
	}
	return EDGE_WANDER * smoothstep(0.18, 0.82, edge) + FOOTPRINT_SWEEP * smoothstep(0.2, 0.8, sweep);
}

bool room_covers(vec2 uv) {
	ivec2 mask_size = textureSize(room_mask, 0);
	ivec2 texel = clamp(ivec2(floor(uv * vec2(mask_size))), ivec2(0), mask_size - 1);
	vec4 open = vec4(0.0);
	for (int k = -1; k < 4; k++) {
		ivec2 step_to = k < 0 ? ivec2(0) : ((k & 1) == 0 ? ivec2(k - 1, 0) : ivec2(0, k - 2));
		ivec2 t = texel + step_to;
		float mark = 1.0;
		if (t.x >= 0 && t.y >= 0 && t.x < mask_size.x && t.y < mask_size.y) {
			mark = mark_at(t);
		}
		if (k < 0) {
			if (mark <= 0.5 || !built_in_detail(texel)) {
				return false;
			}
			if (mark >= FOOTPRINT_TOP) {
				return true;
			}
			if (sunk > 0.0) {
				return false;
			}
		} else {
			open += mark < 0.5 ? vec4(equal(ivec4(k), ivec4(0, 1, 2, 3))) : vec4(0.0);
		}
	}
	float per_cell = float(mask_size.x) / world_box.z;
	vec2 p = vec2(world_xz.x + world_origin.x * 16.0, world_xz.y - world_origin.y * 16.0);
	vec2 middle = vec2((world_box.x - 0.5 + (float(texel.x) + 0.5) / per_cell) * 16.0, -(world_box.y + 0.5 - (float(texel.y) + 0.5) / per_cell) * 16.0);
	vec2 local = p - middle;
	float half_texel = 8.0 / per_cell;
	float wander = wander_reach(p);
	vec4 from_side = vec4(half_texel + local, half_texel - local);
	from_side += (1.0 - open) * 1000.0;
	if (min(min(from_side.x, from_side.y), min(from_side.z, from_side.w)) < wander) {
		return false;
	}
	float radius = 2.0 * half_texel;
	vec2 near = min(from_side.xy, from_side.zw);
	vec2 in_corner = vec2(radius) - near;
	return !(all(greaterThan(in_corner, vec2(0.0))) && radius - length(in_corner) < wander);
}

bool shell_left_out(vec2 uv, vec3 camera, vec3 camera_dir, vec2 frag, out float cut_rim) {
	float edge_noise = texture(noise_map, world_xz / 37.0).a;
	cut_rim = 0.0;
	if (inner.z > inner.x && world_xz.x > inner.x && world_xz.x < inner.z && world_xz.y > inner.y && world_xz.y < inner.w) {
		return true;
	}
	if (land_cut_count > 0 && in_land_cut(world_xz, world_at.y)) {
		return true;
	}
	if (room_covers(uv)) {
		return true;
	}
	if (cutaway > 0.001) {
		float cut_wander = textureLod(noise_map, world_xz / 23.0, 0.0).a;
		float cut_grain = textureLod(noise_map, world_xz / 5.0, 0.0).a;
		vec3 to_eye = camera - look_at;
		vec3 axis = orthographic > 0.5 ? -camera_dir : to_eye / max(length(to_eye), 0.001);
		float eye_distance = dot(to_eye, axis);
		vec3 offset = world_at - look_at;
		float along = dot(offset, axis);
		if (along > cut_away.x * 0.5 && along < eye_distance) {
			vec3 on_line = look_at + axis * along;
			float radius = (orthographic > 0.5 ? cut_width.x * cut_width.z : cut_width.x + along * cut_width.y) * cutaway;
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
	vec2 inside = min(uv, 1.0 - uv) * world_box.zw;
	return edge_noise > smoothstep(0.0, edge_cells, min(inside.x, inside.y));
}

struct FarLand {
	vec3 colour;
	vec3 bump;
	float marsh;
	float sea;
	float country;
	float hold;
	float road;
	float river;
	float fine;
	float marshland;
};
FarLand far_walk(vec2 field, float pixel) {
	vec4 a = vec4(0.0);
	vec4 b = vec4(0.0);
	vec4 c = vec4(0.0);
	float remaining = 1.0;
	FarLand f;
	f.fine = 0.0;
	f.marshland = 0.0;
	for (int level = 0; level < FAR_LEVELS + KEEP_LOOP; level++) {
		vec3 at;
		float lod;
		float use = far_use(level, field, pixel, at, lod);
		if (level == 0) {
			f.fine = use;
		}
		if (use > 0.0) {
			float weight = remaining * use;
			if (weight > 0.0) {
				a += textureLod(far_levels, at, lod) * weight;
				b += textureLod(far_levels, at + vec3(0.0, 0.0, 1.0), lod) * weight;
				c += textureLod(far_levels, at + vec3(0.0, 0.0, 2.0), lod) * weight;
				remaining *= 1.0 - use;
			}
			if (atlas_amount > 0.0 && level == FAR_LEVELS - 1) {
				f.marshland = textureLod(far_levels, at, far_lod_last).a * use;
			}
			if (remaining == 0.0 && atlas_amount <= 0.0) {
				break;
			}
		}
	}
	a.rgb += srgb_in(water_color) * remaining;
	b += vec4(0.5, 0.5, 1.0, 0.0) * remaining;
	c += vec4(1.0, 0.0, 1.0, 0.0) * remaining;
	vec2 n = b.rg * 2.0 - 1.0;
	f.colour = a.rgb;
	f.marsh = a.a;
	f.bump = vec3(n.x, sqrt(max(1.0 - dot(n, n), 0.0)), n.y);
	f.sea = b.b;
	f.country = b.a;
	f.hold = c.r;
	f.road = c.g;
	f.river = c.b;
	return f;
}

vec3 weather_lies(vec3 color, vec2 p, vec4 lies, float open_water, float snow_hold, float road, inout LandWeather w) {
	const vec3 PART[9] = vec3[9](vec3(0.55, 0.0, 0.0), vec3(0.30, 0.0, 0.0), vec3(0.15, 0.6, 0.0), vec3(0.0, 0.4, 0.1), vec3(0.0, 0.0, 0.6), vec3(0.0, 0.0, 0.3), vec3(0.0), vec3(0.0), vec3(0.0));
	const vec4 MORE[9] = vec4[9](vec4(0.28, 0.0, 0.0, 0.0), vec4(1.15, 0.0, 0.0, 0.0), vec4(3.1, 0.0, 0.0, 0.0), vec4(5.0, 0.0, 0.0, 0.0), vec4(0.21, 0.0, 0.0, 0.0), vec4(1.3, 0.0, 0.0, 0.0),
		vec4(4.0, 1.0, 0.0, 0.0), vec4(0.9, 0.0, 1.0, 0.0), vec4(0.35, 0.0, 0.0, 1.0));
	vec3 low_rime_drift = vec3(0.0);
	vec3 white_crack_ice = vec3(0.0);
	for (int k = 0; k < 9 + KEEP_LOOP; k++) {
		vec4 more = MORE[k];
		float n = zone_lattice(p * more.x + vec2(7919.0, 4099.0));
		low_rime_drift += PART[k] * n;
		white_crack_ice += more.yzw * n;
	}
	float icing = cover_icing(lies.z);
	float crack = 1.0 - smoothstep(0.0, 0.035, abs(white_crack_ice.y - 0.5));
	vec3 ice_colour = mix(vec3(0.44, 0.53, 0.59), vec3(0.58, 0.64, 0.70), white_crack_ice.z) * (1.0 - 0.28 * crack * smoothstep(0.4, 0.9, lies.z));
	color = mix(color, ice_colour, icing * open_water);
	float snow = lies.x * mix(1.0, smoothstep(0.7, 0.95, lies.z), open_water) * snow_hold;
	float wet = lies.w * (1.0 - open_water);
	float low = low_rime_drift.x + road * 0.07;
	w.wet = wet;
	w.puddle = smoothstep(0.58, 0.67, low) * smoothstep(0.32, 0.88, wet);
	color *= mix(1.0, 0.72, wet);
	color *= 1.0 - smoothstep(0.53, 0.59, low) * (1.0 - w.puddle) * 0.24 * wet;
	color = mix(color, color * 0.42 + vec3(0.035, 0.045, 0.060), w.puddle * 0.85);
	float rime = smoothstep(0.35, 0.8, low_rime_drift.y + lies.y * 0.35);
	color = mix(color, vec3(0.62, 0.66, 0.70), rime * lies.y * mix(0.55, 0.25, open_water));
	float edge = 1.0 - snow * 1.1;
	w.lying = snow > 0.001 ? smoothstep(edge, edge + 0.16, low_rime_drift.z) * mix(1.0, 0.6, road * (1.0 - snow * 0.55)) : 0.0;
	color = mix(color, vec3(0.60, 0.63, 0.68) * (0.9 + white_crack_ice.x * 0.1), w.lying);
	w.ice = icing * open_water;
	return color;
}

vec4 zone_vote(vec2 p) {
	ivec2 b = ivec2(floor(p));
	vec2 f = p - vec2(b);
	const vec4 AT = vec4(-1.0, 0.0, 1.0, 2.0);
	vec4 wx = exp(-(AT - f.x) * (AT - f.x) / 0.98);
	vec4 wy = exp(-(AT - f.y) * (AT - f.y) / 0.98);
	ivec4 ids = ivec4(0);
	for (int k = 0; k < 16 + KEEP_LOOP; k++) {
		ids[k >> 2] |= zone_cell(b + ivec2((k & 3) - 1, (k >> 2) - 1)) << ((k & 3) * 8);
	}
	vec4 most = vec4(0.0);
	float hovered = 0.0;
	for (int i = 0; i < 16 + KEEP_LOOP; i++) {
		int id = (ids[i >> 2] >> ((i & 3) * 8)) & 255;
		float share = 0.0;
		for (int j = 0; j < 16 + KEEP_LOOP; j++) {
			if (((ids[j >> 2] >> ((j & 3) * 8)) & 255) == id) {
				if (j < i) {
					share = 0.0;
					break;
				}
				share += wx[j & 3] * wy[j >> 2];
			}
		}
		hovered = id == zone_hover ? max(hovered, share) : hovered;
		most = share > most.x ? vec4(share, float(id), most.xy) : (share > most.z ? vec4(most.xy, share, float(id)) : most);
	}
	float total = dot(wx, vec4(1.0)) * dot(wy, vec4(1.0));
	return vec4((most.x - most.z) / total, most.y, most.w, zone_hover > 0 ? hovered / total : 0.0);
}

vec4 cover_here(vec2 xz) {
	if (cover_strength <= 0.0 || cover_cell <= 0.0) {
		return vec4(0.0);
	}
	ivec2 size = textureSize(cover_land, 0);
	vec2 t = (xz - cover_origin) / cover_cell - 0.5;
	vec2 i = floor(t);
	vec2 wide = t - i;
	vec2 f = smoothstep(0.3, 0.7, wide);
	vec4 sum = vec4(0.0);
	vec2 snow = vec2(0.0);
	for (int k = 0; k < 4 + KEEP_LOOP; k++) {
		ivec2 o = ivec2(k & 1, k >> 1);
		vec2 w = mix(1.0 - f, f, vec2(o));
		vec2 line = mix(1.0 - wide, wide, vec2(o));
		vec4 here = cover_land_at(ivec2(i) + o, size);
		sum += here * w.x * w.y;
		snow += cover_snow_kinds(here.x) * vec2(w.x * w.y, line.x * line.y);
	}
	sum.x = clamp(max(snow.x, snow.y), 0.0, 1.0);
	return sum * cover_strength;
}

vec3 shell_lines(vec2 uv, vec2 cell) {
	vec3 marks = vec3(0.0);
	if (area_amount > 0.001) {
		float per_cell = float(textureSize(room_mask, 0).x) / world_box.z;
		float area = textureLod(room_mask, uv, 1.5 + log2(max(per_cell, 1.0))).r;
		marks.x = 0.25 * smoothstep(0.06, 0.2, area) * 0.55 * area_amount;
		float edge = abs(area - 0.12) / max(fwidth(area), 0.0001);
		marks.y = (1.0 - smoothstep(0.75, 1.75, edge)) * 0.7 * area_amount;
		if (zones_on) {
			vec2 zone_point = cell;
			for (int k = 0; k < 2 + KEEP_LOOP; k++) {
				float n = (zone_lattice(cell * 0.6 + (k == 0 ? vec2(0.0) : vec2(31.0, 7.0))) - 0.5) * 0.9;
				zone_point += k == 0 ? vec2(n, 0.0) : vec2(0.0, n);
			}
			vec4 vote = zone_vote(zone_point);
			int zone_here = int(vote.y + 0.5);
			int zone_other = int(vote.z + 0.5);
			float gap = vote.x / max(fwidth(vote.x), 0.0001);
			bool hovered = zone_hover > 0 && (zone_here == zone_hover || zone_other == zone_hover);
			marks.y = mix(marks.y, 1.0, 0.15 * smoothstep(0.35, 0.65, vote.w) * 0.6 * area_amount);
			float strength = zone_here > 0 && zone_other > 0 ? (hovered ? 0.75 : 0.35) : (hovered ? 0.5 : 0.0);
			marks.y = mix(marks.y, 1.0, (1.0 - smoothstep(0.5, 1.5, gap)) * strength * area_amount);
		}
	}
	if (room_grid) {
		vec2 grid_point = (cell - floor(cell + 0.5)) * 16.0;
		float grid_edge = min(8.0 - abs(grid_point.x), 8.0 - abs(grid_point.y));
		float grid_pixel = max(fwidth(grid_edge), 0.02);
		float grid_line = (1.0 - smoothstep(grid_pixel * 0.75, grid_pixel * 1.75, grid_edge)) * (1.0 - smoothstep(1.2, 2.8, grid_pixel));
		float grid_strength = 0.55;
		if (room_grid_soft) {
			vec2 home = (floor(vec2(cell.x - world_box.x + 0.5, world_box.y + 0.5 - cell.y)) + 0.5) / world_box.zw;
			grid_strength = home == clamp(home, vec2(0.0), vec2(1.0)) && textureLod(room_mask, home, 0.0).r > 0.5 ? 0.26 : 0.0;
		}
		marks.z = grid_line * grid_strength;
	}
	return marks;
}

vec3 shell_marks(vec3 color, vec2 cell, vec2 wander, vec3 marks, float open_water, float snow_hold, float road_here, out LandWeather w) {
	vec4 lies = cover_here(world_xz + wander);
	w = LandWeather(0.0, 0.0, 0.0, 0.0, 0.0);
	w.frost = lies.y;
	if (dot(lies, vec4(1.0)) > 0.001) {
		color = weather_lies(color, vec2(cell.x, -cell.y) * 16.0, lies, open_water, snow_hold, road_here, w);
	}
	color = mix(color, area_tint, marks.x);
	color = mix(color, area_line, marks.y);
	return mix(color, vec3(0.86, 0.87, 0.78), marks.z);
}
