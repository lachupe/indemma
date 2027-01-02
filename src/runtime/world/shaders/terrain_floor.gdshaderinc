#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/shared/world/shaders/slope_light.gdshaderinc"
#include "res://src/shared/world/shaders/ground_cover.gdshaderinc"
#include "res://src/shared/world/shaders/road_line.gdshaderinc"
#include "res://src/runtime/world/shaders/floor_where.gdshaderinc"

global uniform bool ground_fine;
global uniform vec3 water_sky;

uniform vec2 map_origin = vec2(0.0);
uniform vec2 room_scale = vec2(1.0);
uniform sampler2DArray floor_look : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray floor_slope : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray floor_stain : filter_linear_mipmap, repeat_enable;
uniform sampler2D floor_shade : filter_linear_mipmap, repeat_disable;
uniform vec4 slot_tile[4];
uniform vec4 slot_more[4];
uniform vec4 slot_base[4];
uniform vec4 slot_tint[4];
uniform vec4 slot_wet[4];
uniform vec4 shade_uv = vec4(0.0625, 0.0625, 0.5, 0.5);
uniform bool has_shade = false;
uniform bool water_floor = false;
uniform int cut_channel = 3;
uniform bool where_roads = true;
uniform float seep = 1.5;
uniform float groove = 0.35;
uniform bool relief_in_uv2 = false;
uniform bool own_sloped = false;
uniform bool has_frontage = false;
uniform bool grass_floor = false;
uniform float feet_layer = 0.0;
uniform vec4 wall_runs[4];
uniform vec4 wall_feet = vec4(0.0);
uniform vec4 entry_centres = vec4(0.0);
uniform vec4 entry_half_widths = vec4(0.0);
uniform vec4 street_widths = vec4(0.0);
uniform bool worn_lane = false;
uniform vec4 kept_sides = vec4(0.0);
uniform vec2 street_bend = vec2(0.0);
uniform vec4 wall_grime_sides = vec4(0.0);
uniform bool wall_grime = false;
#ifdef FLOOR_CUT
uniform vec4 land_sides = vec4(0.0);
#endif
uniform vec4 cover = vec4(0.0);
uniform bool culture_on = false;
uniform sampler2D culture_floor_picture : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float culture_floor_tile = 3.5;
uniform float culture_floor_level = 0.6;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
#define FLOOR_GRAIN
uniform bool floor_grain_on = false;
uniform sampler2DArray gs_albedo_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2DArray gs_normal_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec4 earth_sample;
uniform vec4 yard_sample = vec4(0.0);
uniform vec4 gravel_sample;
uniform vec4 stone_sample;
uniform vec4 rock_sample;
#endif

varying vec2 local_point;
varying float relief;
varying float slope_here;

const float SLOPE_SPAN = 6.4;
const float LOOK_SPAN = 2.0;
const float STAIN_SPAN = 64.0;
const float STAIN_REACH = 0.73;
const mat2 STAIN_TURN = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
const float SHADE_SPAN = 255.0 / 128.0;
const float STONE_DEPTH = 0.045;
const float FINE_REACH = 30.0;
const vec3 BARE = vec3(0.133, 0.121, 0.1);
#ifdef FLOOR_CUT
const float LAND_FADE = 4.0;
const float LAND_WANDER = 1.8;
#endif

void vertex() {
	local_point = VERTEX.xz;
	relief = relief_in_uv2 ? UV2.x : VERTEX.y;
	slope_here = 1.0 - clamp(NORMAL.y, 0.0, 1.0);
}

vec2 march(vec2 p, vec4 tile, vec2 dx, vec2 dy, vec3 to_eye, float strength) {
	const int STEPS = 6;
	vec2 step_by = -to_eye.xz / max(to_eye.y, 0.25) * STONE_DEPTH * strength / float(STEPS);
	vec2 shift = vec2(0.0);
	float before = 0.0;
	for (int i = 0; i < STEPS; i++) {
		float deep = 1.0 - textureGrad(floor_look, vec3((p + shift) * tile.y, tile.x), dx * tile.y, dy * tile.y).a;
		float level = float(i) / float(STEPS);
		if (level >= deep) {
			float after = level - deep;
			return shift - step_by * after / max(after + before, 0.0001);
		}
		before = deep - level;
		shift += step_by;
	}
	return shift;
}

float settle(float share, float height, float level) {
	return clamp(share + share * (1.0 - share) * seep * (level - height), 0.0, 1.0);
}

struct Ground {
	vec3 colour;
	vec2 slope;
	float height;
	float level;
	float rocky;
	vec4 wetting;
};

void lay(int slot, float share, float hidden, float fade, vec2 p, vec2 shift, vec2 dx, vec2 dy, inout Ground ground) {
	if (share <= 0.0 || hidden >= 1.0) {
		return;
	}
	float over = settle(share, ground.height, ground.level);
	if (over == 0.0) {
		return;
	}
	vec4 tile = slot_tile[slot];
	vec4 more = slot_more[slot];
	vec4 base = slot_base[slot];
	vec4 tint = slot_tint[slot];
	vec2 at = (p + shift) * tile.y;
	vec2 gx = dx * tile.y;
	vec2 gy = dy * tile.y;
	vec4 look = textureGrad(floor_look, vec3(at, tile.x), gx, gy);
	vec4 lean = textureGrad(floor_slope, vec3(at, tile.x), gx, gy);
	vec4 stain = vec4(0.5, 0.5, 0.5, 0.0);
	if (tile.w >= 0.0) {
		stain = textureGrad(floor_stain, vec3(p / STAIN_SPAN, tile.w), dx / STAIN_SPAN, dy / STAIN_SPAN);
		float span = STAIN_SPAN * STAIN_REACH;
		vec3 second = textureGrad(floor_stain, vec3(STAIN_TURN * p / span + 0.37, more.x), STAIN_TURN * dx / span, STAIN_TURN * dy / span).rgb;
		stain.rgb = mix(vec3(0.5), 0.5 + (stain.rgb + second - 1.0) * 0.72, mix(1.0, fade, more.z));
	}
	vec3 colour = (base.rgb * (1.0 - lean.b) + tint.rgb * look.rgb * LOOK_SPAN) * stain.rgb * 2.0;
	float moss = stain.a * (1.0 - smoothstep(0.28, 0.58, look.a)) * 0.42;
	colour = mix(colour, colour * vec3(0.76, 0.88, 0.68), moss);
	ground.colour = mix(ground.colour, colour, over);
	ground.slope = mix(ground.slope, (lean.rg - 0.5) * SLOPE_SPAN * tint.a, over);
	ground.height = mix(ground.height, look.a, over);
	ground.level = mix(ground.level, base.a, over);
	ground.rocky = mix(ground.rocky, more.y, over);
	ground.wetting = mix(ground.wetting, slot_wet[slot], over);
}

vec2 street_line(float along, float extent) {
	float offset = along < 0.0 ? street_bend.x : street_bend.y;
	float end = along < 0.0 ? street_widths.x : street_widths.z;
	float reach = max(extent - end * 0.5, extent * 0.5);
	float t = clamp(abs(along) / reach, 0.0, 1.0);
	float lean = offset * 6.0 * t * (1.0 - t) / reach;
	return vec2(road_line_bend(offset, extent, end, abs(along)), sqrt(1.0 + lean * lean));
}

float kerb_foot(int side, float along, vec2 extent) {
	float foot = wall_feet[side];
	if (foot <= 0.0 || street_widths.y <= 0.0 || side % 2 != int(street_widths.w)) {
		return foot;
	}
	bool upright = side % 2 == 0;
	float t = min(abs(along) / (upright ? extent.y : extent.x), 1.0);
	float end = along < 0.0 ? street_widths.x : street_widths.z;
	float open_end = max(street_widths.y * 0.5, (upright ? extent.x : extent.y) - 1.79);
	float edge = end > 0.0 ? mix(street_widths.y, end, t) * 0.5 : mix(street_widths.y * 0.5, open_end, smoothstep(0.0, 1.0, t));
	vec2 bent = street_line(along, upright ? extent.y : extent.x);
	float shifted = edge * bent.y + (side < 2 ? -bent.x : bent.x);
	float base = street_widths.y * 0.5;
	if (kept_sides[side] > 0.5) {
		float ordinary = (upright ? extent.x : extent.y) - 1.79;
		shifted = max(shifted, ordinary);
		base = max(base, ordinary);
	}
	return foot - (shifted - base);
}

vec3 trodden(vec2 real, vec4 feet) {
	vec2 extent = 8.0 * room_scale;
	vec4 depths = vec4(extent + real, extent - real);
	float fine = feet.g - 0.5;
	float drift = feet.r - 0.5;
	float reach = 0.5 + 2.6 * smoothstep(0.28, 0.68, feet.b * 0.3 + feet.r * 0.7);
	float apron_reach = 1.4 + 3.6 * smoothstep(0.30, 0.66, feet.b * 0.45 + feet.r * 0.55);
	float dirt = 0.0;
	float trail = 0.0;
	float apron = 0.0;
	for (int side = 0; side < 4; side++) {
		vec4 runs = wall_runs[side];
		float depth = depths[side];
		float width = entry_half_widths[side];
		bool stands = runs.y > runs.x;
		if (depth > 8.5 || !(stands || width > 0.0)) {
			continue;
		}
		float along = side % 2 == 0 ? real.y : real.x;
		float outside = min(max(runs.x - along, along - runs.y), runs.w > runs.z ? max(runs.z - along, along - runs.w) : 1e4);
		float foot = stands ? 1.0 - smoothstep(-0.9, 0.3, outside + drift * 2.4) : 0.0;
		float kerb = kerb_foot(side, along, extent);
		if (stands) {
			float beside = 1.0 - smoothstep(-1.8, 0.8, outside + drift * 2.0);
			apron = max(apron, beside * (1.0 - smoothstep(0.0, 1.0, (depth - kerb + fine * 1.6) / apron_reach)));
		}
		if (width != 0.0) {
			float across = abs(along - entry_centres[side]);
			foot *= smoothstep(abs(width) - 0.2, abs(width) + 0.5, across + drift * 0.8);
			if (width > 0.0) {
				float inside = (side % 2 == 0 ? extent.y : extent.x) - abs(along);
				float fan = 1.15 - max(across / (width + 0.2 + 0.42 * depth), depth / 6.5) + drift + fine * 0.3;
				trail = max(trail, smoothstep(0.12, 0.75, fan) * (1.0 - smoothstep(5.5, 8.5, depth)) * mix(1.0, smoothstep(0.0, 1.2, inside - feet.r), smoothstep(0.0, 1.0, depth)));
			}
		}
		dirt = max(dirt, foot * (1.0 - smoothstep(0.0, 1.0, (depth - kerb + fine * 0.6) / reach)));
	}
	return vec3(dirt, trail, apron);
}

float grime_at(vec2 real, vec2 p) {
	vec2 extent = 8.0 * room_scale;
	vec4 apart = mix(vec4(100.0), vec4(extent + real, extent - real), wall_grime_sides);
	float nearest = min(min(apart.x, apart.y), min(apart.z, apart.w));
	return 1.0 - smoothstep(0.05, 1.35, nearest + (cover_noise_at(p * 0.72 + vec2(3.1, 8.7)) - 0.5) * 0.45);
}

vec3 street_soil(vec2 real, vec2 p) {
	bool east_west = street_widths.w > 0.5;
	vec2 line = east_west ? real : real.yx;
	vec2 extent = 8.0 * (east_west ? room_scale : room_scale.yx);
	float along = line.x / extent.x;
	vec2 bent = street_line(line.x, extent.x);
	float from_street = line.y - bent.x;
	float across = abs(from_street);
	float end_width = along < 0.0 ? street_widths.x : street_widths.z;
	float opening = end_width > 0.0 ? 0.0 : smoothstep(0.0, 1.0, abs(along));
	float width = mix(street_widths.y, end_width > 0.0 ? end_width : street_widths.y, abs(along));
	float wobble = cover_noise_at(p * 0.39);
	float verge = across - 0.5 * width * bent.y - opening * 3.0 + (wobble - 0.5) * 0.6;
	int side = east_west ? (from_street < 0.0 ? 1 : 3) : (from_street < 0.0 ? 0 : 2);
	float gap = max(entry_half_widths[side], 0.85 * (1.0 - wall_grime_sides[side]));
	if (worn_lane) {
		float mouth = abs(entry_half_widths[side]);
		float flare = smoothstep(0.5 * width, extent.y, abs(line.y));
		gap = mix(min(mouth, 0.5 * width), mouth, flare);
	}
	float access = gap > 0.0 ? smoothstep(gap, gap + 0.85, abs(line.x - entry_centres[side])) : 1.0;
	float margin = (worn_lane ? 1.0 : 1.0 - kept_sides[side]) * smoothstep(-0.15, 0.25, verge) * (1.0 - opening) * access * smoothstep(0.0, 0.8, extent.y - abs(line.y));
	float growth = smoothstep(0.55, 2.8, verge) * smoothstep(0.27, 0.8, wobble);
	return mix(vec3(1.0), mix(vec3(0.68, 0.56, 0.42), vec3(0.48, 0.58, 0.34), growth), margin);
}

#ifdef FLOOR_GRAIN
void floor_picture(vec2 at, vec2 dx, vec2 dy, vec4 picture, float tile, float amount, inout vec3 colour, inout vec2 detail) {
	if (amount > 0.001) {
		vec3 coord = vec3(at / tile, picture.w);
		vec4 grain = textureGrad(gs_albedo_map, coord, dx / tile, dy / tile);
		vec3 packed_normal = textureGrad(gs_normal_map, coord, dx / tile, dy / tile).rgb;
		vec3 ratio = grain.rgb / picture.rgb;
		float value = dot(ratio, vec3(0.299, 0.587, 0.114));
		vec3 pigment = mix(vec3(value), ratio, 0.32);
		pigment *= mix(0.68, 1.03, packed_normal.b);
		colour *= mix(vec3(1.0), clamp(pigment, vec3(0.35), vec3(1.65)), amount);
		detail += (packed_normal.rg * 2.0 - 1.0) * vec2(1.0, -1.0) * amount;
	}
}
#endif

void fragment() {
#if defined(FLOOR_CUT) || defined(FLOOR_OVER)
	if (over_head_hidden(FRAGCOORD.xy)) {
		discard;
	}
#endif
	vec2 real = local_point * room_scale;
	vec2 p = map_origin + real;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	vec4 where = where_at(local_point);
	float wear = 1.0;
#ifdef FLOOR_CUT
	if (has_where && where[cut_channel] < 0.5) {
		discard;
	}
	vec2 extent = 8.0 * room_scale;
	vec4 reach = mix(vec4(1e4), vec4(extent + real, extent - real), step(0.5, land_sides));
	wear = smoothstep(LAND_WANDER, LAND_WANDER + LAND_FADE, min(min(reach.x, reach.y), min(reach.z, reach.w)));
#endif
	float open_water = water_floor ? (has_where ? smoothstep(-0.25, 0.15, where.a * 10.0 - 2.0) : 1.0) : 0.0;
	vec3 eye = CAMERA_POSITION_WORLD - (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float far = length(eye);
	float near = ground_fine ? 1.0 - smoothstep(FINE_REACH * 0.6, FINE_REACH, far) : 0.0;
	vec3 to_eye = eye / far;

	float grown = where.g;
	float road = where_roads ? grown : 0.0;
	float partner = grown * where.b;
	float main_road = (grown - partner) / max(1.0 - partner, 0.001);
	Ground ground = Ground(vec3(0.0), vec2(0.0), 0.5, 0.5, 0.0, vec4(0.0));
	vec4 seen = vec4((1.0 - grown) * (1.0 - where.r), (1.0 - grown) * where.r, grown - partner, partner);
	int upper = seen.y > seen.x ? 1 : 0;
	int lower = seen.w > seen.z ? 3 : 2;
	vec4 top = slot_tile[max(seen.z, seen.w) > max(seen.x, seen.y) ? lower : upper];
	vec2 shift = near * top.z > 0.0 ? march(p, top, dx, dy, to_eye, near * top.z) : vec2(0.0);
	vec4 shares = vec4(1.0, where.r, main_road, partner);
	vec4 hidden = vec4(max(grown, where.r), grown, partner, 0.0);
	for (int slot = 0; slot < 4; slot++) {
		lay(slot, shares[slot], hidden[slot], wear, p, shift, dx, dy, ground);
	}
	vec3 albedo = ground.colour;
	vec2 slope = ground.slope;
	float stone_height = ground.height;
	vec4 wetting = ground.wetting;
	if (culture_on) {
		float laid = 0.9 * (1.0 - road);
		albedo = mix(albedo, texture(culture_floor_picture, p / culture_floor_tile).rgb * culture_floor_level, laid);
		slope *= 1.0 - laid;
	}
	vec4 shade = has_shade ? texture(floor_shade, local_point * shade_uv.xy + shade_uv.zw) * vec4(vec3(SHADE_SPAN), 1.0) : vec4(1.0, 1.0, 1.0, 0.0);
	float rut = smoothstep(0.5 - groove, 0.5 + groove, settle(shade.a, stone_height, ground.level));
	if (own_sloped) {
		float steep = smoothstep(0.07, 0.36, slope_here) * 0.4 * (1.0 - road);
		albedo = mix(albedo, mix(BARE, albedo * 0.9, ground.rocky), steep);
		albedo *= (1.0 + clamp(relief, 0.0, 4.0) * 0.05) * mix(vec3(1.0), vec3(1.03, 1.0, 0.94), smoothstep(0.8, 2.6, relief) * 0.5);
		albedo *= slope_light(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
	}
	albedo *= shade.rgb * mix(vec3(1.0), vec3(0.81, 0.79, 0.78), rut);
	float paved = wetting.z;
	vec4 feet = vec4(0.5);
	vec3 tread = vec3(0.0);
	float earth = 0.0;
	if (has_frontage) {
		feet = textureGrad(floor_stain, vec3(p / STAIN_SPAN, feet_layer), dx / STAIN_SPAN, dy / STAIN_SPAN);
		tread = trodden(real, feet);
		if (grass_floor) {
			float used = max(tread.y, tread.z) * (1.0 - road) * (1.0 - ground.rocky) * wear;
			earth = smoothstep(0.42, 0.90, used + (feet.r - 0.5) * 0.5 + (feet.g - 0.5) * 0.4) * smoothstep(0.0, 0.2, used);
			albedo *= mix(vec3(1.0), vec3(1.08, 1.0, 0.84), used);
			albedo = mix(albedo, vec3(0.43, 0.375, 0.285) * (0.88 + feet.g * 0.24), earth * 0.6);
		}
	}
	if (street_widths.y > 0.0) {
		vec3 soil = street_soil(real, p);
		albedo *= worn_lane ? mix(soil, vec3(1.0), 0.38 * paved) : mix(soil, vec3(1.0), road);
	}
	if (wall_grime) {
		float grime = grime_at(real, p);
		float silt = grime * 0.52 * paved * (1.0 - smoothstep(0.18, 0.67, stone_height));
		albedo = mix(albedo, vec3(0.32, 0.265, 0.19), silt) * mix(vec3(1.0), vec3(0.76, 0.78, 0.73), grime * 0.65);
	}

	float snow = cover.x * mix(1.0, smoothstep(0.7, 0.95, cover.z), open_water);
	float frost = cover.y;
	float ice = cover.z;
	float wet = cover.w * (1.0 - open_water);
	float crowns = smoothstep(0.62, 0.94, stone_height);
	float polish = crowns * wetting.z;
	float roughness = mix(0.95, 0.67 - 0.19 * polish, crowns);
	float specular = mix(0.18, 0.34, crowns);
	float caked = 0.0;
	if (has_frontage) {
		float bare = 1.0 - ground.rocky;
		float grit = smoothstep(-0.3, 0.3, tread.x * 1.3 - stone_height * 0.8) * smoothstep(0.0, 0.12, tread.x) * mix(0.56, 0.78, paved) * bare;
		float mud = smoothstep(-0.25, 0.3, tread.y * 1.15 - stone_height * 0.8) * smoothstep(0.0, 0.1, tread.y) * 0.75 * bare;
		vec3 dirt = mix(vec3(0.275, 0.238, 0.18), vec3(0.275, 0.285, 0.195), smoothstep(0.45, 0.65, feet.a) * 0.7);
		albedo = mix(albedo, dirt * (0.82 + 0.36 * feet.g), grit);
		albedo = mix(albedo, vec3(0.42, 0.36, 0.27) * (0.84 + 0.32 * feet.g), mud);
		caked = max(grit, mud);
		roughness = mix(roughness, 0.95, caked);
		specular = mix(specular, 0.18, caked);
	}
	float puddle = 0.0;
	float lying = 0.0;
	float standing = rut * smoothstep(0.3, 0.8, wet);
	if (standing > 0.0) {
		standing *= smoothstep(0.45, 0.7, cover_noise_at(p * 0.4 + 40.0));
	}
#ifdef FLOOR_GRAIN
	vec2 grain_slope = vec2(0.0);
	if (ground_fine && floor_grain_on) {
		float pixel = max(length(fwidth(p)), 0.0005);
		float grain_share = (1.0 - smoothstep(0.035, 0.11, pixel)) * (1.0 - standing);
		vec4 amounts = vec4(wetting.x * 0.88, wetting.y * 0.88, wetting.z * smoothstep(0.12, 0.56, stone_height), ground.rocky * (1.0 - road) * 0.92) * grain_share;
		vec4 chosen = earth_sample;
		float tile = 3.2;
		float amount = amounts.x;
		if (amounts.y > amount) {
			chosen = gravel_sample;
			tile = 2.6;
			amount = amounts.y;
		}
		if (amounts.z > amount) {
			chosen = stone_sample;
			tile = 1.8;
			amount = amounts.z;
		}
		if (amounts.w > amount) {
			chosen = rock_sample;
			tile = 2.4;
			amount = amounts.w;
		}
		float total = dot(amounts, vec4(1.0));
		if (yard_sample.x > 0.0) {
			vec2 inward = 8.0 * room_scale - abs(real);
			float yard = smoothstep(0.0, 1.2, min(inward.x, inward.y) - feet.r * 1.8) * (1.0 - standing) * (1.0 - road) * (1.0 - ground.rocky) * (1.0 - smoothstep(0.075, 0.21, pixel));
			float lawn = yard * (1.0 - earth);
			total += lawn;
			if (lawn > amount) {
				chosen = yard_sample;
				tile = 4.2;
				amount = lawn;
			}
			if (yard * earth > amount) {
				chosen = earth_sample;
				tile = 3.2;
				amount = yard * earth;
			}
			total += yard * earth;
		}
		floor_picture(p + shift, dx, dy, chosen, tile, min(total, 1.0), albedo, grain_slope);
	}
#endif
	albedo = lay_cover(albedo, p, snow, frost, wet, open_water, road, puddle, lying);
	if (wet > 0.001) {
		float hollow = (1.0 - smoothstep(0.32, 0.68, stone_height)) * wetting.w;
		puddle = clamp(puddle + hollow * smoothstep(0.35, 0.85, wet) * smoothstep(0.32, 0.65, cover_noise_at(p * 0.42 + vec2(5.3, 13.7))) * 0.38, 0.0, 1.0);
		float damp = 0.36 + dot(wetting.xyz, vec3(0.23, 0.17, 0.13)) - 0.27 * polish;
		float wet_specular = 0.46 - dot(wetting.xyz, vec3(0.16, 0.11, 0.1)) + 0.13 * polish;
		float water = max(puddle, standing);
		roughness = mix(mix(roughness, damp, wet), 0.04, water);
		specular = mix(mix(specular, wet_specular, wet), 0.72, water);
	}
	if (ice > 0.001) {
		albedo = mix(albedo, cover_ice(p, ice), cover_icing(ice) * max(rut, open_water));
	}
	if (frost > 0.001) {
		roughness = mix(roughness, 0.7, frost * 0.5);
	}
	if (snow > 0.001) {
		roughness = mix(roughness, 0.85, lying);
		specular = mix(specular, 0.3, lying);
	}
#ifdef FLOOR_GRAIN
	slope += grain_slope * 0.62 * (1.0 - lying) * (1.0 - puddle);
#endif
	slope *= (1.0 - standing) * (1.0 - lying) * (1.0 - puddle * 0.92) * (1.0 - caked * 0.8);
	vec3 lifted = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz + vec3(slope.x, 0.0, slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(lifted, 0.0)).xyz);
	if (puddle > 0.0) {
		float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		albedo = mix(albedo, water_sky * 0.50, clamp(pow(1.0 - facing, 4.0) * 0.38, 0.0, 0.38) * puddle);
	}
	albedo = mix(albedo, albedo * 0.42 + vec3(0.03, 0.04, 0.055), standing * 0.82);
	ALBEDO = to_output(albedo);
	ROUGHNESS = roughness;
	SPECULAR = specular;
#ifdef FLOOR_SHELL
	if (shell_opened((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, MODEL_MATRIX[3].xyz)) {
		discard;
	}
#endif
}
