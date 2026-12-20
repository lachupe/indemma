#include "res://src/runtime/houses/shaders/house_surface.gdshaderinc"
#include "res://src/runtime/houses/shaders/house_cutaway.gdshaderinc"

#ifdef HOUSE_FADE
uniform float opacity;
instance uniform float cut_y = 1.0e6;
instance uniform float cut_below = -1.0e6;
#else
#ifdef HOUSE_WALL
uniform float cut_y = 1.0e6;
#endif
#endif

instance uniform float house_shade = 0.0;
instance uniform float house_age = 0.0;

#ifdef HOUSE_WALL
#include "res://src/runtime/houses/shaders/house_activity.gdshaderinc"
global uniform float night_glow;
uniform int fire_profile = 0;
varying float pane_seed;
uniform bool exterior = false;
uniform vec3 outer_normal = vec3(0.0);
uniform vec3 outer_tint : source_color = vec3(1.0);
uniform float outer_layer;
uniform float outer_metres = 1.0;
uniform float outer_rough = 0.9;
uniform float outer_bump = 1.0;
uniform float outer_paint = 0.0;
uniform vec2 wainscot = vec2(0.0);
uniform float frame_layer = -1.0;
uniform float frame_metres = 1.0;
uniform float frame_bump = 1.0;
uniform float frame_rough = 0.9;
uniform float frame_paint = 0.0;
uniform vec3 frame_tint : source_color = vec3(1.0);
#endif

#ifndef HOUSE_WALL
#include "res://src/runtime/world/shaders/frontage_wear.gdshaderinc"
uniform vec2 room_scale = vec2(1.0);
#endif

uniform bool plank_siding = false;
uniform bool sealed_wall = false;
varying float panel_height;
uniform int roof_pattern = 0;
uniform vec2 roof_offset = vec2(0.0);
uniform bool roof_courses = false;
varying vec3 course_position;
varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
#ifdef HOUSE_WALL
	pane_seed = INSTANCE_CUSTOM.r;
#endif
	course_position = VERTEX;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	panel_height = VERTEX.y * length(MODEL_MATRIX[1].xyz);
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 hs_unpack(vec4 s, float strength) {
	vec2 xy = (s.rg * 2.0 - 1.0) * strength * 1.4;
	return vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.0)));
}

vec2 hs_pom(vec2 uv, vec2 dir, float depth, float slice_index) {
	vec2 cur = uv;
	for (int i = 0; i < 4; i++) {
		float h = 1.0 - texture(albedo_height, vec3(cur, slice_index)).a;
		cur -= dir * h * depth * 0.25;
	}
	return cur;
}

float hs_micro(vec3 p) {
	vec2 q = p.xz * 7.3 + p.y * vec2(5.1, 8.7);
	return hs_noise(q) * 0.65 + hs_noise(q * 2.3 + 11.0) * 0.35;
}

void fragment() {
	if (house_blocking(world_position, INV_VIEW_MATRIX[0].xyz, FRAGCOORD.xy)) {
		discard;
	}
#ifdef HOUSE_WALL
	if (world_position.y > cut_y) {
		discard;
	}
#endif
#ifdef HOUSE_FADE
	if (world_position.y < cut_below) {
		discard;
	}
	ALPHA = opacity;
#endif
	vec3 n = normalize(world_normal);
	vec3 w = hs_weights(n);
	float slice_index = layer;
	float scale_m = metres;
	float strength = bump;
	float roughness = rough;
	vec3 pigment = tint;
	float paint = painted_coat;
#ifdef HOUSE_WALL
	float facing = dot(n, outer_normal);
	float rail = facing > 0.0 ? wainscot.y : wainscot.x;
	bool boards = rail > 0.0 && abs(facing) > 0.5 && UV2.x >= -0.5 && panel_height < rail;
	if (frame_layer >= 0.0 && (UV2.x < -0.5 || boards)) {
		slice_index = frame_layer;
		scale_m = frame_metres;
		strength = frame_bump;
		roughness = frame_rough;
		pigment = frame_tint;
		paint = frame_paint;
	} else if (facing > 0.0) {
		slice_index = outer_layer;
		scale_m = outer_metres;
		strength = outer_bump;
		roughness = outer_rough;
		pigment = outer_tint;
		paint = outer_paint;
	}
#endif
	vec3 p = world_position / scale_m;
	vec3 view_w = normalize(CAMERA_POSITION_WORLD - world_position);
	float ndv = abs(dot(view_w, n));
	float pdepth = clamp(0.036 * strength, 0.0, 0.055) * smoothstep(0.15, 0.55, ndv) / max(ndv, 0.35);
	vec4 a;
	vec4 m;
	vec3 bent;
	bool pitch = roof_courses && n.y > 0.05 && n.y < 0.999 && UV2.x >= 0.0 && UV2.x + UV2.y > 0.0;
	vec2 courses = vec2(0.0);
	if (pitch) {
		vec3 eave = normalize(cross(vec3(0.0, 1.0, 0.0), n));
		vec3 down = cross(eave, n);
		vec3 along_local = normalize(eave * mat3(MODEL_MATRIX));
		vec3 down_local = normalize(down * mat3(MODEL_MATRIX));
		courses = vec2(dot(course_position, along_local), dot(course_position, down_local));
		vec2 uv = courses / scale_m;
		vec2 look = vec2(dot(view_w, eave), dot(view_w, down));
		vec2 at = hs_pom(uv, look, pdepth, slice_index);
		a = texture(albedo_height, vec3(at, slice_index));
		m = texture(normal_rough, vec3(at, slice_index));
		vec3 detail = hs_unpack(m, strength);
		bent = normalize(eave * detail.x - down * detail.y + n * detail.z);
	} else {
		vec2 ux = hs_pom(vec2(p.z * sign(n.x), -p.y), vec2(view_w.z * sign(n.x), -view_w.y), pdepth, slice_index);
		vec2 uy = hs_pom(vec2(p.x, -p.z * sign(n.y)), vec2(view_w.x, -view_w.z * sign(n.y)), pdepth, slice_index);
		vec2 uz = hs_pom(vec2(-p.x * sign(n.z), -p.y), vec2(-view_w.x * sign(n.z), -view_w.y), pdepth, slice_index);
		vec4 ax = texture(albedo_height, vec3(ux, slice_index));
		vec4 ay = texture(albedo_height, vec3(uy, slice_index));
		vec4 az = texture(albedo_height, vec3(uz, slice_index));
		vec4 nx = texture(normal_rough, vec3(ux, slice_index));
		vec4 ny = texture(normal_rough, vec3(uy, slice_index));
		vec4 nz = texture(normal_rough, vec3(uz, slice_index));
		a = ax * w.x + ay * w.y + az * w.z;
		m = nx * w.x + ny * w.y + nz * w.z;
		vec3 tx = hs_unpack(nx, strength);
		vec3 ty = hs_unpack(ny, strength);
		vec3 tz = hs_unpack(nz, strength);
		tx = vec3(tx.x * sign(n.x), tx.y, tx.z);
		tz = vec3(-tz.x * sign(n.z), tz.y, tz.z);
		ty = vec3(ty.x, ty.y * sign(n.y), ty.z);
		vec3 bx = vec3(abs(tx.z) * n.x, tx.y + n.y, tx.x + n.z);
		vec3 by = vec3(ty.x + n.x, abs(ty.z) * n.y, ty.y + n.z);
		vec3 bz = vec3(tz.x + n.x, tz.y + n.y, abs(tz.z) * n.z);
		bent = normalize(bx * w.x + by * w.y + bz * w.z);
	}
	vec3 grain_position = roof_courses ? course_position : world_position;
	float macro = hs_macro(grain_position);
	float micro = hs_micro(grain_position);
#ifdef HOUSE_WALL
	float patch_tone = 0.94 + 0.12 * hs_noise(vec2((world_position.x + world_position.z) / 6.0, world_position.y / 3.0));
#else
	float patch_tone = 0.94 + 0.12 * hs_noise(roof_courses ? course_position.xz / 4.5 : vec2(floor(world_position.x / 6.0) + floor(world_position.z / 6.0), floor(world_position.y / 3.0)));
#endif
	float age = clamp(house_age, 0.0, 1.0);
	float grain = mix(dot(a.rgb, vec3(0.299, 0.587, 0.114)), 0.78, 0.5);
	vec3 base = mix(a.rgb, vec3(grain), paint);
	vec3 colour = base * pigment * patch_tone * (0.84 + 0.28 * macro) * (0.93 + 0.14 * micro) * (1.0 + house_shade * 1.6);
	float weather_rough = 0.0;
	float along = world_position.x + world_position.z;
#ifdef HOUSE_WALL
	float blur = max(fwidth(along), 0.002);
	if (boards) {
		float board = along * 4.0;
		float edge = min(fract(board), 1.0 - fract(board)) * 0.25;
		float below = rail - panel_height;
		float gap = 1.0 - smoothstep(0.0, 0.012 + blur, edge);
		float tone = mix(1.0, mix(0.90, 1.12, hs_hash(vec2(floor(board), 1.0))), 1.0 - smoothstep(0.06, 0.25, blur));
		float panel = tone * (1.0 - 0.60 * gap * 0.012 / (0.012 + blur));
		float cap = 1.05 + 0.42 * (1.0 - smoothstep(0.0, 0.035, below));
		float groove = 1.0 - smoothstep(0.0, 0.028 + blur, abs(below - 0.12));
		colour *= mix(cap, panel, smoothstep(0.10, 0.13, below)) * (1.0 - 0.65 * groove * 0.028 / (0.028 + blur));
	}
	bool exposed = exterior && facing > 0.5 && UV2.x > -1.5 && !(frame_layer >= 0.0 && (UV2.x < -0.5 || boards));
	bool siding = plank_siding && UV2.x >= -0.5 && !boards;
#else
	bool exposed = sealed_wall && abs(n.y) < 0.45;
	bool siding = plank_siding;
#endif
	if (exposed) {
		float rain = hs_noise(world_position.xz * 2.4 + vec2(0.0, 7.0));
		float seam = 1.0 - smoothstep(siding ? 0.12 : 0.18, siding ? 0.54 : 0.62, a.a);
		float stain_break = hs_noise(vec2(along * 4.8 + 3.1, panel_height * 1.7 + 5.3));
		float blotch = hs_noise(vec2(along * 1.9 + 7.4, panel_height * 0.9 + 2.6));
		float runoff_field = hs_noise(vec2(along * 6.2 + 1.3, panel_height * 0.24 + 8.1));
		float splash_field = hs_noise(vec2(along * 18.0 + 4.2, panel_height * 12.0 + 3.7));
		float capillary;
		float splash;
		float runoff;
		if (siding) {
			float wear = smoothstep(0.53, 0.83, rain * 0.45 + micro * 0.55);
			colour = mix(colour, a.rgb * vec3(0.68, 0.53, 0.38), wear * paint * 0.45);
			colour *= (1.0 - seam * 0.56) * (0.78 + 0.44 * rain);
			float wick = 0.20 + 0.42 * rain + 0.75 * seam + 0.50 * (blotch - 0.5);
			capillary = smoothstep(0.02, 0.20, wick + (stain_break - 0.5) * 0.24 - panel_height);
			splash = (1.0 - smoothstep(0.02, 0.26 + 0.14 * rain, panel_height)) * smoothstep(0.50, 0.78, splash_field + seam * 0.35);
			runoff = smoothstep(0.57, 0.84, runoff_field) * (0.45 + 0.55 * smoothstep(0.0, 1.1, panel_height)) * (0.55 + 0.45 * seam);
			colour *= mix(vec3(1.0), vec3(0.76, 0.82, 0.76), capillary * 0.62);
			colour *= 1.0 - splash * 0.14 - runoff * 0.08;
			weather_rough += wear * paint * 0.12 - capillary * 0.09 + splash * 0.12 + runoff * 0.07;
		} else {
			float reach = 0.16 + 0.44 * rain + 0.48 * seam + 0.55 * (blotch - 0.5);
			capillary = smoothstep(0.0, 0.24, reach + (stain_break - 0.5) * 0.32 - panel_height)
				* smoothstep(0.32, 0.68, blotch * 0.65 + seam * 0.5 + rain * 0.15);
			splash = (1.0 - smoothstep(0.02, 0.28 + 0.17 * rain + 0.12 * seam, panel_height)) * smoothstep(0.46, 0.76, splash_field + seam * 0.28);
			runoff = smoothstep(0.52, 0.83, runoff_field * 0.7 + stain_break * 0.3) * (0.5 + 0.5 * smoothstep(0.0, 0.9, panel_height)) * (0.6 + 0.4 * seam);
			colour *= mix(vec3(1.0), vec3(0.74, 0.79, 0.72), capillary * 0.55);
			colour = mix(colour, colour * 0.88 + vec3(0.024, 0.020, 0.014), splash * 0.55);
			colour *= mix(vec3(1.0), vec3(0.82, 0.80, 0.74), runoff * 0.34);
			float moss = capillary * smoothstep(0.38, 0.76, seam * 0.55 + blotch * 0.35 + micro * 0.30);
			colour = mix(colour, colour * vec3(0.57, 0.77, 0.39) + vec3(0.012, 0.019, 0.005), moss * 0.72);
			weather_rough += moss * 0.19;
			weather_rough += -capillary * 0.10 + splash * 0.18 + runoff * 0.12 + paint * capillary * 0.05;
		}
	}
#ifndef HOUSE_WALL
	if (has_frontage) {
		vec2 point = course_position.xz * room_scale;
		float pixel = length(fwidth(point));
		float variation = (hs_noise(world_position.xz * 0.72) - 0.5) * 0.56 + (micro - 0.5) * 0.21;
		vec2 wear = frontage_wear(point, room_scale, variation, pixel);
		float contact = wear.x * (1.0 - wear.y) * (0.50 + 0.50 * micro);
		float silt = contact * (1.0 - smoothstep(0.18, 0.67, a.a));
		colour *= mix(vec3(1.0), vec3(0.69, 0.74, 0.62), contact);
		colour = mix(colour, vec3(0.16, 0.12, 0.075), silt * 0.34);
		weather_rough = silt * 0.11 - wear.y * 0.08;
	}
#endif
	if (pitch) {
		vec2 site = courses + roof_offset;
		float wash = hs_noise(site * vec2(0.88, 0.19));
		float runnel = hs_noise(site * vec2(3.1, 0.26) + wash);
		float low = 1.0 - smoothstep(0.04, 0.45 + 1.35 * wash, UV2.x);
		float crest = 1.0 - smoothstep(0.0, 1.0 + 1.4 * runnel, UV2.y);
		float runoff = mix(wash, runnel, 0.42);
		float damp = min(1.0, low * (0.32 + 0.68 * runoff) + age * smoothstep(0.56, 1.0, runoff));
		colour *= mix(vec3(1.0), vec3(0.53, 0.63, 0.57), damp);
		colour *= 0.82 + 0.37 * wash + 0.25 * crest;
		roughness += 0.12 * crest - 0.24 * damp;
		float detail_fade = 1.0 - smoothstep(0.035, 0.18, length(fwidth(courses)));
		if (detail_fade > 0.0 && roof_pattern > 0) {
			bool straw = roof_pattern == 3;
			float recess = 1.0 - smoothstep(0.11, 0.68, a.a);
			float colony = wash * 0.28 + micro * 0.25 + recess * 0.24 + damp * 0.41 + age * 0.12;
			float moss = smoothstep(0.68, 0.91, colony) * (1.0 - crest * 0.8);
			float repair;
			float chip = 0.0;
			if (straw) {
				float bundle = hs_noise(site * vec2(1.65, 0.37) + micro * 0.15);
				repair = smoothstep(0.74, 0.92, bundle) * smoothstep(0.38, 0.72, runnel);
				colour *= mix(vec3(1.0), vec3(1.23, 1.15, 0.92), detail_fade * repair);
			} else {
				vec2 grid = courses / (roof_pattern == 2 ? vec2(0.31, 0.29) : vec2(0.24, 0.36));
				grid.x += 0.5 * mod(floor(grid.y), 2.0);
				vec2 cell = floor(grid);
				float board = hs_hash(cell + roof_offset);
				float patch_field = hs_noise(cell * vec2(0.22, 0.32) + roof_offset);
				repair = smoothstep(0.73, 0.87, patch_field + 0.10 * (board - 0.5));
				vec3 fresh = roof_pattern == 2 ? vec3(0.80, 0.89, 1.03) : vec3(1.26, 1.12, 0.94);
				colour *= mix(vec3(1.0), fresh, repair * detail_fade);
				vec2 corner = abs(fract(grid) - vec2(step(0.5, board), 1.0));
				float broken = smoothstep(0.97 - age * 0.12, 1.0, abs(board - 0.5) * 2.0);
				chip = (1.0 - smoothstep(0.04, 0.26, corner.x + corner.y + 0.09 * micro)) * broken * (1.0 - repair);
				colour *= 1.0 + detail_fade * (0.16 * (board - 0.5) - 0.55 * chip);
			}
			moss *= detail_fade * (1.0 - repair);
			colour = mix(colour, colour * vec3(0.49, 0.70, 0.32) + vec3(0.015, 0.025, 0.006), moss);
			weather_rough += moss * 0.21 + detail_fade * (chip * 0.14 - repair * 0.07);
		}
	} else if (roof_courses && UV2.x < -0.5) {
		float spread = max(fwidth(UV2.y), 0.001);
		float tie = 1.0 - smoothstep(0.02, 0.055 + spread, abs(fract(UV2.y) - 0.5));
		colour *= 1.14 - 0.73 * tie * 0.055 / (0.055 + spread);
	}
	float grey = dot(colour, vec3(0.299, 0.587, 0.114));
	colour = mix(colour, vec3(grey) * vec3(0.97, 0.95, 0.9), age * 0.35) * (1.0 - age * 0.18);
	float cavity = mix(1.0, smoothstep(0.0, 0.65, a.a), clamp(0.72 * strength, 0.0, 1.0));
	ALBEDO = colour * COLOR.rgb;
	AO = m.b * cavity;
	AO_LIGHT_AFFECT = 0.78;
	ROUGHNESS = clamp(mix(m.a, roughness, 0.18) + age * 0.08 + (1.0 - macro) * 0.06 + (0.5 - micro) * 0.08 + weather_rough, 0.0, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
#ifdef HOUSE_WALL
	if (UV2.x < -1.5) {
		float outside = step(0.5, dot(n, outer_normal));
		float reflection = pow(1.0 - ndv, 3.0);
		float pane = round(max(0.0, -UV2.x - 2.0) * 8.0);
		float sky = 0.62 + 0.32 * floor(pane * 0.5) + 0.09 * mod(pane, 2.0);
		vec3 daylight = vec3(0.34, 0.46, 0.56) * (1.0 - night_glow) * sky;
		vec3 candle = vec3(1.0, 0.32, 0.065) * night_glow * fire_light(fire_profile, pane_seed);
		ALBEDO = vec3(0.055, 0.08, 0.105) * (0.8 + reflection);
		EMISSION = mix(daylight * 0.6, candle * (0.8 + macro * 0.6), outside);
		AO = 1.0;
		ROUGHNESS = 0.26;
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	}
#endif
}
