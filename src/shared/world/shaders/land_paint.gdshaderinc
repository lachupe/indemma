#ifndef LAND_PAINT_INCLUDED
#define LAND_PAINT_INCLUDED

uniform sampler2D world_paint : filter_linear, repeat_disable;
uniform bool paint_on = false;
// With paint_ways_on world_paint holds two windows side by side, the paint's on the left and paint_ways.bin's on the right, the same points
// (one sampler more is past what Compatibility gives a stage): rg the offset from the point to the nearest path's centre line (units, east
// and south, 128 + 16 a unit), b its half width (32 a unit), a whether a path is that near. The offset is linear across a path, so the
// bilinear read of it is the distance to a path narrower than the points are apart (g's own distance, read so, was a unit out in a path's
// middle: a trail painted at half strength where it ran between two rows of points, the user's "not connected" trails).
uniform bool paint_ways_on = false;

const vec3 PAINT_MUD = vec3(0.30, 0.26, 0.20);
const vec3 PAINT_OLIVE = vec3(0.33, 0.36, 0.27);
const vec3 PAINT_SNOW_SHADE = vec3(0.74, 0.77, 0.80);
// FEAT.320, a wood reads its room and ways: its floor lifted (times), its walk's trodden earth (times), how much a walk shows at least in a
// wood, and how much darker its band between rooms is.
const vec3 PAINT_WOOD_FLOOR = vec3(1.11, 1.08, 1.01);
const vec3 PAINT_WOOD_TRODDEN = vec3(1.15, 1.11, 1.04);
const float PAINT_WOOD_TRACK = 0.6;
const float PAINT_WOOD_BAND = 0.15;

// A point's place in cell coordinates (x east, y north; a cell's middle at a whole number).
vec2 paint_cell(vec2 xz) {
	return vec2(xz.x / 16.0 + world_origin.x, -xz.y / 16.0 + world_origin.y);
}

float paint_owned(vec2 cell, vec2 xz) {
	if (!owned_on) {
		return 0.0;
	}
	vec2 warp = (vec2(texture(noise_map, xz / 41.0).r, texture(noise_map, xz / 41.0 + vec2(0.37, 0.53)).r) - 0.5) * 0.5;
	vec2 t = vec2(cell.x - world_box.x, world_box.y - cell.y) + warp;
	vec2 corner = floor(t);
	vec2 f = t - corner;
	float o[4];
	for (int k = 0; k < 4; k++) {
		o[k] = land_owned_cell(ivec2(corner) + ivec2(k % 2, k / 2));
	}
	float v = mix(mix(o[0], o[1], f.x), mix(o[2], o[3], f.x), f.y);
	return smoothstep(0.3, 0.7, v + (texture(noise_map, xz / 13.0).g - 0.5) * 0.25);
}

// The room's ground for its plate: the cell's own, and across the nearest cell line the next cell's, blended over a
// unit and a half either side of the line (wandering), so two plates reaching to a shared line meet with no step.
vec4 paint_plate_ground(vec2 cell, vec2 xz, vec4 near, vec4 far, float crowns, GroundPoint gp, float cover_hold, out float kind) {
	// The cell read through a warp of a few units (two scales), so the line where one room's ground gives way to the next wanders and is
	// never the cell's square (the user, 708 A Small Pond: a lighter field square).
	// (and a broad third, up to about 5 units: at 7492 High Moors a marsh room's ground still ended on a nearly straight line, the
	// user's "straight cut edges against the grass").
	vec2 warp = (vec2(texture(noise_map, xz / 23.0 + vec2(0.31, 0.77)).r, texture(noise_map, xz / 23.0 + vec2(0.59, 0.13)).r) - 0.5) * (5.0 / 16.0)
		+ (vec2(texture(noise_map, xz / 7.3 + vec2(0.11, 0.47)).g, texture(noise_map, xz / 7.3 + vec2(0.83, 0.29)).g) - 0.5) * (2.4 / 16.0)
		+ (vec2(texture(noise_map, xz / 61.0 + vec2(0.23, 0.39)).b, texture(noise_map, xz / 61.0 + vec2(0.71, 0.91)).b) - 0.5) * (10.0 / 16.0);
	cell += vec2(warp.x, -warp.y);
	vec2 r = vec2(cell.x - world_box.x + 0.5, world_box.y + 0.5 - cell.y);
	ivec2 home = ivec2(floor(r));
	vec2 f = r - vec2(home) - 0.5;
	vec4 g = room_ground(home);
	kind = float(room_kind(g.a));
	vec3 colour = g.a >= 0.05 ? room_colour(g, xz, near, far, crowns, gp, cover_hold) : vec3(0.0);
	float have = g.a >= 0.05 ? 1.0 : 0.0;
	ivec2 toward = abs(f.x) > abs(f.y) ? ivec2(f.x > 0.0 ? 1 : -1, 0) : ivec2(0, f.y > 0.0 ? 1 : -1);
	float to_line = (0.5 - max(abs(f.x), abs(f.y))) * 16.0 + (texture(noise_map, xz / 7.0).r - 0.5) * 2.0;
	vec4 other = room_ground(home + toward);
	if (other.a >= 0.05 && g.a >= 0.05) {
		float across = 0.5 * (1.0 - smoothstep(0.0, 3.0, to_line));
		colour = mix(colour, room_colour(other, xz, near, far, crowns, gp, cover_hold), across);
	}
	return vec4(colour, have);
}

vec3 land_paint(vec3 color, vec3 land, vec2 xz, float h, vec3 normal, vec4 near, vec4 far, float crowns, vec3 mountain_says,
		GroundPoint gp, CoverMix cover, RoadLand road_land, out bool roads, out float on_way, out vec3 way_bump, out float way_pool) {
	roads = true;
	on_way = 0.0;
	way_pool = 0.0;
	way_bump = vec3(0.0);
	if (!paint_on) {
		return color;
	}
	vec2 cell = paint_cell(xz);
	float own = paint_owned(cell, xz);
	if (own <= 0.0) {
		return color;
	}
	vec2 home_t = vec2(cell.x - world_box.x + 0.5, world_box.y + 0.5 - cell.y);
	roads = land_owned_cell(ivec2(floor(home_t))) < 0.5;
	float kind;
	vec4 floor_ground = paint_plate_ground(cell, xz, near, far, crowns, gp, cover.hold, kind);
	if (kind >= 3.5) {
		return color;
	}
	float slope = length(normal.xz) / max(normal.y, 0.001);
	float rockish = max(smoothstep(0.7, 1.1, slope), mountain_says.x);
	float snowish = smoothstep(snow_line - 12.0, snow_line + 12.0, h);
	float ground_share = (1.0 - rockish) * (1.0 - snowish);
	vec3 painted = land;
	float window = 0.0;
	vec4 p = vec4(0.0, 1.0, 0.0, 0.0);
	vec4 way = vec4(1.0, 1.0, 0.0, 0.0);
	if (paint_on && near_rect.w > 0.5) {
		vec2 d = vec2(cell.x - near_rect.x, near_rect.y - cell.y);
		float inside = min(min(d.x, near_rect.z - d.x), min(d.y, near_rect.z - d.y));
		window = smoothstep(0.0, 2.0, inside);
		vec2 at = d / near_rect.z;
		if (paint_ways_on) {
			p = textureLod(world_paint, vec2(at.x * 0.5, at.y), 0.0);
			way = textureLod(world_paint, vec2(0.5 + at.x * 0.5, at.y), 0.0);
		} else {
			p = textureLod(world_paint, at, 0.0);
		}
	}
	vec3 near_painted = painted;
	if (window > 0.0) {
		float strength = kind <= 2.5 ? 0.12 : 0.9;
		near_painted = mix(near_painted, floor_ground.rgb, p.r * strength * floor_ground.a * mix(1.0, 0.35, rockish));
		float wood_read = smoothstep(0.45, 0.85, road_land.litter) * ground_share;     // (a wood, not the open land beside it)
		near_painted = mix(near_painted, near_painted * PAINT_WOOD_FLOOR, p.r * wood_read);
		float wet = p.a;
		near_painted = mix(near_painted, mix(near_painted * 0.8, PAINT_OLIVE, 0.3), wet * ground_share);
		vec4 nA = texture(noise_map, xz / 11.0);
		vec4 nB = texture(noise_map, xz / 3.3);
		vec4 nC = texture(noise_map, xz / 0.85);
		float kv = p.b;
		float road = smoothstep(0.55, 0.7, kv);
		float cobble = smoothstep(0.8, 0.88, kv);
		float stones = smoothstep(0.3, 0.7, cover.stony) * (1.0 - road);
		float marked = step(0.45, kv);
		float hw = mix(mix(1.25, 1.5, stones), 2.0, road);
		float d = p.g * 4.0 * hw;
		vec2 away = vec2(0.0);
		float run = 1.0;
		if (paint_ways_on && way.a > 0.5) {
			vec2 offset = (way.rg * 255.0 - 128.0) / 16.0;
			float half_width = max(way.b * 255.0 / 32.0, 0.05);
			d = min(length(offset), p.g * 4.0 * max(half_width, 0.5));
			away = length(offset) > 0.01 ? -offset / length(offset) : vec2(0.0);
			float kind_half = marked > 0.5 ? mix(1.25, 2.0, road) : 1.0;
			run = half_width / kind_half;
			hw = half_width * mix(1.0, 1.2, stones);
		}
		float show = marked > 0.5 ? 0.95 : max(0.22 * kv * 4.0, PAINT_WOOD_TRACK * wood_read);
		show *= mix(0.72, 1.0, smoothstep(0.3, 0.7, texture(noise_map, xz / 29.0 + vec2(0.57, 0.12)).b));
		show *= smoothstep(0.2, 0.7, run);
		float cell_pixel = length(fwidth(xz)) / 16.0;
		show *= 1.0 - smoothstep(0.25, 0.5, cell_pixel);
		show *= mix(1.0, 0.8, rockish);
		float core = 0.0;
		if (marked > 0.5) {
			vec3 bump;
			float way_pixel = max(length(fwidth(xz)), 0.0005);
			int way_fall = road_fallback(cobble > 0.5, stones > 0.5);
			vec4 laid = road_paint(near_painted, xz, d, d, hw, 1.0, away, cover, way_fall, gp, road_land, way_pixel, bump);
			laid.rgb = mix(laid.rgb, PAINT_MUD, smoothstep(0.3, 0.6, wet) * 0.7);     // a wet way's mud
			vec3 dip_bump;
			vec2 pools = road_pools(xz, d, d, hw, 1.0, cover, way_fall, max(road_land.mud, smoothstep(0.3, 0.6, wet)), way_pixel, dip_bump);
			bump += dip_bump;
			laid.rgb = road_pools_lay(laid.rgb, pools, gp.light);
			vec3 kerb_bump;
			vec4 kerb = road_kerb(xz, d, hw, length(away) > 0.5 ? away : road_across(d, xz), cover, near_painted, gp.light, way_pixel, kerb_bump);
			laid.rgb = mix(laid.rgb, kerb.rgb, kerb.a);
			bump = bump * (1.0 - kerb.a) + kerb_bump;
			way_pool = pools.x * laid.a * show * window * own;
			core = 1.0 - smoothstep(0.85, 1.15, d / max(hw, 0.3));
			near_painted = mix(near_painted, laid.rgb, laid.a * show);
			on_way = core * show * window * own;
			way_bump = bump * show;
		} else {
			vec3 trodden = mix(near_painted * vec3(1.06, 1.02, 0.86) * 0.92, near_painted * PAINT_WOOD_TRODDEN, wood_read);
			core = 1.0 - smoothstep(0.3, 1.1, d / max((mix(0.9, 0.7, wood_read) + (nB.r - 0.5) * 0.5) * min(run, 1.3), 0.05));
			float grass_in = step(0.78, nC.r) * 0.5;
			float path = core * show * (1.0 - grass_in);
			near_painted = mix(near_painted, trodden, path);
			on_way = path * window * own;
		}
		near_painted *= 1.0 - PAINT_WOOD_BAND * wood_read * (1.0 - p.r) * (1.0 - clamp(core * show * 1.6, 0.0, 1.0));
		float north = clamp(-normal.z / max(length(normal.xz), 0.001), -1.0, 1.0) * min(slope / 0.3, 1.0);
		float flat_ground = 1.0 - smoothstep(0.0, 0.25, slope);
		float snow = smoothstep(snow_line - 10.0, snow_line + 10.0, h + (far.r - 0.5) * 40.0 + 8.0 * north + 6.0 * flat_ground + 4.0 * p.r);
		snow *= (1.0 - smoothstep(0.5, 0.9, slope)) * (1.0 - 0.5 * rockish);
		vec3 snow_colour = mix(srgb_in(snow_color), PAINT_SNOW_SHADE, clamp(north, 0.0, 1.0) * 0.6);
		near_painted = mix(near_painted, snow_colour, snow * (1.0 - mountain_says.z));
	}
	vec3 far_painted = mix(color, painted, 0.6);
	return mix(color, mix(far_painted, near_painted, window), own);
}

#endif
