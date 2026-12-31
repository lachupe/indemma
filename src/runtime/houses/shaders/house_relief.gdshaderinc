#include "res://src/runtime/houses/shaders/house_surface.gdshaderinc"
#include "res://src/runtime/houses/shaders/house_cutaway.gdshaderinc"

#ifdef HOUSE_FADE
uniform float opacity;
uniform float cut_y = 1.0e6;
uniform float cut_below = -1.0e6;
#else
#ifdef HOUSE_WALL
uniform float cut_y = 1.0e6;
#endif
#endif

uniform float house_shade = 0.0;
uniform float house_age = 0.0;

#ifdef HOUSE_WALL
global uniform float night_glow;
uniform bool exterior = false;
uniform bool plank_siding = false;
varying float panel_height;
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
uniform bool piece = false;
uniform bool piece_turns = false;
uniform vec2 blocks = vec2(0.0);
#endif

global uniform int house_detail;
uniform bool roof_courses = false;
uniform float course_height = 0.0;
uniform bool own_grain = false;
uniform float wear_foot = 0.0;
uniform float wear_moss = 0.0;
uniform float wear_soot = 0.0;
uniform float scatter = 0.0;
global uniform bool ground_fine;
const float ROOF_RELIEF_REACH = 70.0;
varying vec3 course_position;
varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	course_position = VERTEX;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef HOUSE_WALL
	panel_height = VERTEX.y * length(MODEL_MATRIX[1].xyz);
#endif
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 hs_unpack(vec4 s, float strength) {
	vec2 xy = (s.rg * 2.0 - 1.0) * strength * 1.4;
	return vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.0)));
}

vec2 hs_way(vec2 v, bool turned) {
	return turned ? v.yx : v;
}

vec2 hs_pom(vec2 uv, vec2 dir, float depth, float slice_index, vec2 dx, vec2 dy) {
	if (depth <= 0.0) {
		return uv;
	}
	vec2 cur = uv;
	for (int i = 0; i < 4; i++) {
		float h = 1.0 - textureGrad(albedo_height, vec3(cur, slice_index), dx, dy).a;
		cur -= dir * h * depth * 0.25;
	}
	return cur;
}

#ifdef HOUSE_WALL
float hs_joint(vec2 p) {
	return fract(43.7 * fract(dot(p, vec2(0.7548777, 0.5698403))));
}

vec4 hs_block(vec2 at) {
	float row = floor(at.y / blocks.y);
	float start = 0.5 * mod(row, 2.0) + 0.16 * hs_joint(vec2(row, 3.0));
	float wide = at.x / blocks.x + start;
	float column = floor(wide);
	float left = column + 0.24 * (hs_joint(vec2(column, row)) - 0.5);
	float right = column + 1.0 + 0.24 * (hs_joint(vec2(column + 1.0, row)) - 0.5);
	if (wide < left) {
		right = left;
		column -= 1.0;
		left = column + 0.24 * (hs_joint(vec2(column, row)) - 0.5);
	} else if (wide > right) {
		left = right;
		column += 1.0;
		right = column + 1.0 + 0.24 * (hs_joint(vec2(column + 1.0, row)) - 0.5);
	}
	vec2 before = vec2((wide - left) * blocks.x, at.y - row * blocks.y);
	vec2 behind = vec2((right - wide) * blocks.x, (row + 1.0) * blocks.y - at.y);
	return vec4(mix(-before, behind, lessThan(behind, before)), column, row);
}
#endif

float hs_micro(vec3 p) {
	vec2 q = p.xz * 7.3 + p.y * vec2(5.1, 8.7);
	return hs_noise(q) * 0.65 + hs_noise(q * 2.3 + 11.0) * 0.35;
}

float hs_whole_courses(float v) {
	float row = fract(v);
	return floor(v) + (row > 0.96 ? mix(0.96, 0.992, (row - 0.96) / 0.04) : row);
}

vec3 hs_laid(vec2 at, float spread, float wash, float runnel, float macro) {
	float fall = (at.y + 0.42 * wash + 0.13 * runnel) / course_height;
	float row = floor(fall);
	float along = fall - row;
	float blur = spread / course_height;
	float seen = 1.0 - smoothstep(0.35, 0.9, blur);
	float bundle = hs_noise(vec2(at.x * 2.7 + row * 5.37, row));
	float under = (1.0 - smoothstep(0.0, 0.34 + blur, along)) * smoothstep(0.05, 0.75, bundle);
	float tone = 1.06 + seen * (0.09 * smoothstep(0.5, 1.0, along) - 0.32 * under + 0.24 * (bundle - 0.5));
	float old = smoothstep(0.35, 0.75, (1.0 - macro) * 0.65 + mix(0.5, bundle, seen) * 0.35);
	return mix(vec3(1.05, 1.02, 0.96), vec3(0.76, 0.78, 0.76), old) * tone;
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 at_grain = world_position;
	vec3 view_w = normalize(CAMERA_POSITION_WORLD - world_position);
	bool turned = false;
	float soil = 0.0;
#ifdef HOUSE_WALL
	mat3 own = mat3(1.0);
	if (piece) {
		turned = UV2.x > 1.5;
		soil = 1.0 - COLOR.a;
		if (piece_turns) {
			own = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
			at_grain = (world_position - MODEL_MATRIX[3].xyz) * own;
			n = n * own;
			view_w = view_w * own;
		}
		at_grain += vec3(1.7, 2.9, 2.3) * UV2.y;
	}
	bool coursed = piece && blocks.x > 0.0 && UV2.x > 0.2 && UV2.x < 0.4;
	vec4 block = coursed ? hs_block(UV) : vec4(0.0);
	at_grain += vec3(1.7, 2.9, 2.3) * floor(hs_joint(block.zw + 5.0) * 8.0);
#endif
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
	} else if (facing > 0.0 || (piece && UV2.x > 0.5 && !turned)) {
		slice_index = outer_layer;
		scale_m = outer_metres;
		strength = outer_bump;
		roughness = outer_rough;
		pigment = outer_tint;
		paint = outer_paint;
	}
#endif
	vec3 p = at_grain / scale_m;
	float ndv = abs(dot(view_w, n));
	float tier_strength = house_detail >= 1 ? strength * 1.35 : strength;
	float pdepth = house_detail >= 1 ? clamp(0.036 * tier_strength, 0.0, 0.055) * smoothstep(0.15, 0.55, ndv) / max(ndv, 0.35) : 0.0;
	vec4 a;
	vec4 m;
	vec3 bent;
	bool pitch = roof_courses && n.y > 0.05 && n.y < 0.999 && UV2.x >= 0.0 && UV2.x + UV2.y > 0.0;
	vec2 courses = vec2(0.0);
	vec3 eave = vec3(0.0);
	vec3 down = vec3(0.0);
	if (pitch) {
		eave = normalize(cross(vec3(0.0, 1.0, 0.0), n));
		down = cross(eave, n);
		vec3 along_local = normalize(eave * mat3(MODEL_MATRIX));
		vec3 down_local = normalize(down * mat3(MODEL_MATRIX));
		courses = vec2(dot(course_position, along_local), dot(course_position, down_local) + UV.y);
	}
	vec2 grain_uv = (pitch ? courses : UV.yx) / scale_m;
	vec2 turn_x = dFdx(grain_uv);
	vec2 turn_y = dFdy(grain_uv);
	float course_spread = fwidth(courses.y);
	vec3 step_x = dFdx(world_position);
	vec3 step_y = dFdy(world_position);
	vec2 px = hs_way(vec2(p.z * sign(n.x), -p.y), turned);
	vec2 py = hs_way(vec2(p.x, -p.z * sign(n.y)), turned);
	vec2 pz = hs_way(vec2(-p.x * sign(n.z), -p.y), turned);
	vec2 px_x = dFdx(px);
	vec2 px_y = dFdy(px);
	vec2 py_x = dFdx(py);
	vec2 py_y = dFdy(py);
	vec2 pz_x = dFdx(pz);
	vec2 pz_y = dFdy(pz);
	float tie_spread = max(fwidth(UV2.y), 0.001);
#ifdef HOUSE_WALL
	float along = world_position.x + world_position.z;
	float blur = max(fwidth(along), 0.002);
	vec2 moved_a = dFdx(UV);
	vec2 moved_b = dFdy(UV);
#endif
	if (house_blocking(world_position, INV_VIEW_MATRIX[0].xyz, FRAGCOORD.xy)) {
		discard;
	}
#ifndef HOUSE_FADE
	if (house_thinned(world_position, FRAGCOORD.xy)) {
		discard;
	}
#endif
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
	if (pitch) {
		vec2 look = vec2(dot(view_w, eave), dot(view_w, down));
		bool whole_fall = UV.y != 0.0;
		bool in_reach = true;
		vec2 course_uv = grain_uv;
		if (scatter > 0.0) {
			in_reach = ground_fine && distance(CAMERA_POSITION_WORLD, world_position) < ROOF_RELIEF_REACH;
			course_uv.x += 0.43 * step(0.5, scatter * hs_noise(courses / vec2(2.3, 5.1) + 31.0));
		}
		vec2 at = in_reach ? hs_pom(course_uv, look, whole_fall ? min(pdepth, 0.04 / scale_m) : pdepth, slice_index, turn_x, turn_y) : course_uv;
		at.y = whole_fall ? hs_whole_courses(at.y) : at.y;
		a = textureGrad(albedo_height, vec3(at, slice_index), turn_x, turn_y);
		m = textureGrad(normal_rough, vec3(at, slice_index), turn_x, turn_y);
		vec3 detail = hs_unpack(m, tier_strength);
		bent = normalize(eave * detail.x - down * detail.y + n * detail.z);
	} else if (own_grain) {
		float hand = turn_x.x * turn_y.y - turn_x.y * turn_y.x < 0.0 ? -1.0 : 1.0;
		vec3 across = (step_x * turn_y.y - step_y * turn_x.y) * hand;
		vec3 along_grain = (step_y * turn_x.x - step_x * turn_y.x) * hand;
		across /= max(length(across), 1.0e-9);
		along_grain /= max(length(along_grain), 1.0e-9);
		vec2 at = hs_pom(grain_uv, vec2(dot(view_w, across), dot(view_w, along_grain)), pdepth, slice_index, turn_x, turn_y);
		a = textureGrad(albedo_height, vec3(at, slice_index), turn_x, turn_y);
		m = textureGrad(normal_rough, vec3(at, slice_index), turn_x, turn_y);
		vec3 detail = hs_unpack(m, tier_strength);
		bent = normalize(across * detail.x - along_grain * detail.y + n * detail.z);
	} else {
		vec2 ux = hs_pom(px, hs_way(vec2(view_w.z * sign(n.x), -view_w.y), turned), pdepth, slice_index, px_x, px_y);
		vec2 uy = hs_pom(py, hs_way(vec2(view_w.x, -view_w.z * sign(n.y)), turned), pdepth, slice_index, py_x, py_y);
		vec2 uz = hs_pom(pz, hs_way(vec2(-view_w.x * sign(n.z), -view_w.y), turned), pdepth, slice_index, pz_x, pz_y);
		vec4 ax = textureGrad(albedo_height, vec3(ux, slice_index), px_x, px_y);
		vec4 ay = textureGrad(albedo_height, vec3(uy, slice_index), py_x, py_y);
		vec4 az = textureGrad(albedo_height, vec3(uz, slice_index), pz_x, pz_y);
		vec4 nx = textureGrad(normal_rough, vec3(ux, slice_index), px_x, px_y);
		vec4 ny = textureGrad(normal_rough, vec3(uy, slice_index), py_x, py_y);
		vec4 nz = textureGrad(normal_rough, vec3(uz, slice_index), pz_x, pz_y);
		a = ax * w.x + ay * w.y + az * w.z;
		m = nx * w.x + ny * w.y + nz * w.z;
		vec3 tx = hs_unpack(nx, tier_strength);
		vec3 ty = hs_unpack(ny, tier_strength);
		vec3 tz = hs_unpack(nz, tier_strength);
		if (turned) {
			tx.xy = -tx.yx;
			ty.xy = -ty.yx;
			tz.xy = -tz.yx;
		}
		tx = vec3(tx.x * sign(n.x), tx.y, tx.z);
		tz = vec3(-tz.x * sign(n.z), tz.y, tz.z);
		ty = vec3(ty.x, ty.y * sign(n.y), ty.z);
		vec3 bx = vec3(abs(tx.z) * n.x, tx.y + n.y, tx.x + n.z);
		vec3 by = vec3(ty.x + n.x, abs(ty.z) * n.y, ty.y + n.z);
		vec3 bz = vec3(tz.x + n.x, tz.y + n.y, abs(tz.z) * n.z);
		bent = normalize(bx * w.x + by * w.y + bz * w.z);
	}
	vec3 grain_position = roof_courses ? course_position : at_grain;
	float macro = hs_macro(grain_position);
	float micro = hs_micro(grain_position);
#ifdef HOUSE_WALL
	float patch_tone = 0.94 + 0.12 * hs_noise(vec2((world_position.x + world_position.z) / 6.0, world_position.y / 3.0));
#else
	float patch_tone = 0.94 + 0.12 * hs_noise(roof_courses ? course_position.xz / 4.5 : vec2(floor(world_position.x / 6.0) + floor(world_position.z / 6.0), floor(world_position.y / 3.0)));
#endif
	float age = clamp(house_age, 0.0, 1.0);
	float grain = mix(dot(a.rgb, vec3(0.299, 0.587, 0.114)), 0.78, 0.5 + 0.5 * even);
	vec3 base = mix(a.rgb, vec3(grain), paint);
	vec3 colour = base * pigment * mix(patch_tone * (0.84 + 0.28 * macro) * (0.93 + 0.14 * micro) * (1.0 + house_shade * 1.6), 1.0, even);
#ifdef HOUSE_WALL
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
	if (coursed) {
		vec3 face_a = cross(n, step_x);
		vec3 face_b = cross(step_y, n);
		float turn = dot(step_x, face_b) < 0.0 ? -1.0 : 1.0;
		vec3 along_u = normalize((face_b * moved_a.x + face_a * moved_b.x) * turn + n * 1e-6);
		vec3 along_v = normalize((face_b * moved_a.y + face_a * moved_b.y) * turn + n * 1e-6);
		vec2 spread = max(abs(moved_a) + abs(moved_b), vec2(0.001));
		vec2 reach = abs(block.xy);
		vec2 groove = (1.0 - smoothstep(vec2(0.007), vec2(0.007) + max(spread, vec2(0.006)), reach)) * min(vec2(1.0), 0.014 / spread);
		vec2 worn = (1.0 - smoothstep(vec2(0.012), vec2(0.045), reach)) * min(vec2(1.0), 0.03 / spread);
		bent = normalize(bent + (along_u * sign(block.x) * worn.x + along_v * sign(block.y) * worn.y) * 0.55);
		colour *= (0.89 + 0.2 * hs_joint(block.zw)) * (1.0 - 0.62 * max(groove.x, groove.y));
	}
	if (piece) {
		bent = own * bent;
		float streak = hs_noise(vec2((at_grain.x + at_grain.z) * 5.3, at_grain.y * 0.55)) * 0.65 + micro * 0.35;
		float wet = clamp(soil * 1.35 - 0.62 * streak, 0.0, 1.0);
		colour *= mix(vec3(1.0), vec3(0.40, 0.385, 0.34), wet);
		float moss = smoothstep(0.42, 0.72, hs_noise(vec2(at_grain.x + at_grain.z, at_grain.y * 1.3) * 2.6) * 0.55 + micro * 0.45);
		moss *= clamp(soil * 1.5 - 0.25, 0.0, 1.0) * (UV2.x > 0.5 && !turned ? 0.0 : 1.0);
		colour = mix(colour, vec3(0.085, 0.105, 0.042) * (0.6 + 0.8 * micro), moss * 0.55);
		roughness += 0.05 * moss - 0.12 * wet;
	}
	if (exterior && facing > 0.5) {
		float rain = hs_noise(world_position.xz * 2.4 + vec2(0.0, 7.0));
		if (plank_siding && UV2.x >= -0.5 && !boards) {
			float seam = 1.0 - smoothstep(0.12, 0.54, a.a);
			float wear = smoothstep(0.53, 0.83, rain * 0.45 + micro * 0.55);
			colour = mix(colour, a.rgb * vec3(0.68, 0.53, 0.38), wear * paint * 0.45);
			colour *= (1.0 - seam * 0.56) * (0.78 + 0.44 * rain);
		}
		float damp = 1.0 - smoothstep(0.04, 0.34 + 0.46 * rain, panel_height);
		colour *= mix(vec3(1.0), vec3(0.66, 0.72, 0.58), damp * (0.55 + 0.45 * micro));
	}
#endif
	if (pitch) {
		float wash = hs_noise(courses * vec2(0.88, 0.19));
		float runnel = hs_noise(courses * vec2(3.1, 0.26) + wash);
		float gully = UV.y != 0.0 ? smoothstep(0.6, 2.0, UV.x + 0.5 * runnel) : 0.0;
		float low = max(1.0 - smoothstep(0.04, 0.45 + 1.35 * wash, UV2.x), gully);
		float crest = 1.0 - smoothstep(0.0, 1.0 + 1.4 * runnel, UV2.y);
		float runoff = mix(wash, runnel, 0.42);
		float damp = low * (0.32 + 0.68 * runoff) + age * smoothstep(0.56, 1.0, runoff);
		colour *= mix(vec3(1.0), vec3(0.53, 0.63, 0.57), damp);
		colour *= 0.82 + 0.37 * wash + 0.25 * crest;
		roughness += 0.12 * crest - 0.24 * damp;
		if (course_height > 0.0) {
			colour *= hs_laid(courses, course_spread, wash, runnel, macro);
		}
	} else if (roof_courses && UV2.x < -0.5) {
		float tie = 1.0 - smoothstep(0.02, 0.055 + tie_spread, abs(fract(UV2.y) - 0.5));
		colour *= 1.14 - 0.73 * tie * 0.055 / (0.055 + tie_spread);
	}
	if (house_detail >= 2) {
#ifndef HOUSE_WALL
		if (wear_foot > 0.0 && abs(n.y) < 0.45) {
			float splash = 1.0 - smoothstep(0.05, 0.72 + 0.55 * macro, course_position.y);
			float grime = splash * (0.55 + 0.45 * micro) * wear_foot;
			colour *= mix(vec3(1.0), vec3(0.38, 0.36, 0.29), grime);
			float foot_moss = smoothstep(0.34, 0.68, macro * 0.55 + micro * 0.45) * (1.0 - smoothstep(0.02, 0.62, course_position.y)) * wear_foot;
			colour = mix(colour, vec3(0.15, 0.20, 0.08) * (0.65 + 0.7 * micro), foot_moss * 0.68);
			roughness += 0.06 * foot_moss - 0.12 * grime;
		}
#endif
		if (wear_moss > 0.0 && n.y > 0.15) {
			float slope_band = pitch ? (1.0 - smoothstep(0.05, 1.4 + 0.8 * macro, UV2.x)) : (1.0 - smoothstep(2.2, 4.9 + 0.9 * macro, course_position.y));
			float shade_side = clamp(0.84 - 0.22 * n.z, 0.58, 1.0);
			float moss = smoothstep(0.30, 0.66, macro * 0.65 + micro * 0.35) * slope_band * shade_side * wear_moss;
			colour = mix(colour, vec3(0.16, 0.23, 0.08) * (0.6 + 0.8 * micro), moss * 0.78);
			colour *= mix(vec3(1.0), vec3(0.76, 0.74, 0.66), slope_band * (0.3 + 0.4 * micro) * wear_moss);
			roughness += 0.08 * moss;
		}
		if (own_grain && wear_soot > 0.0) {
			float crown = smoothstep(3.8, 5.1 - 0.45 * macro, course_position.y) * (0.65 + 0.35 * micro) * wear_soot;
			colour = mix(colour, vec3(0.09, 0.085, 0.08), crown * 0.84);
			roughness += 0.12 * crown;
		}
	}
	float grey = dot(colour, vec3(0.299, 0.587, 0.114));
	colour = mix(colour, vec3(grey) * vec3(0.97, 0.95, 0.9), age * 0.35) * (1.0 - age * 0.18);
	float cavity = mix(1.0, smoothstep(0.0, 0.65, a.a), clamp(0.72 * strength, 0.0, 1.0));
	ALBEDO = colour * COLOR.rgb;
	AO = mix(m.b * cavity, 1.0, even);
	AO_LIGHT_AFFECT = 0.78;
	ROUGHNESS = clamp(mix(m.a, roughness, 0.18) + age * 0.08 + (1.0 - macro) * 0.06 + (0.5 - micro) * 0.08, 0.0, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
#ifdef HOUSE_WALL
	if (UV2.x < -1.5 && UV2.x > -1.9) {
		// A looking glass, not a window: smooth dark glass whose vertex colour is the reflection painted into it.
		// After dark it gives back the lamp-lit room, not the day outside.
		vec3 seen = mix(COLOR.rgb, dot(COLOR.rgb, vec3(0.3, 0.59, 0.11)) * vec3(1.35, 0.95, 0.55), night_glow);
		ALBEDO = seen * 0.35;
		EMISSION = seen * mix(0.75, 0.25, night_glow);
		AO = 1.0;
		ROUGHNESS = 0.08;
		NORMAL = normalize((VIEW_MATRIX * vec4(own * n, 0.0)).xyz);
	} else if (UV2.x < -1.5) {
		float outside = step(0.5, dot(n, outer_normal));
		float reflection = pow(1.0 - ndv, 3.0);
		float pane = round(max(0.0, -UV2.x - 2.0) * 8.0);
		float sky = 0.62 + 0.32 * floor(pane * 0.5) + 0.09 * mod(pane, 2.0);
		vec3 daylight = vec3(0.34, 0.46, 0.56) * (1.0 - night_glow) * sky;
		vec3 candle = vec3(1.0, 0.32, 0.065) * night_glow;
		ALBEDO = vec3(0.055, 0.08, 0.105) * (0.8 + reflection);
		EMISSION = mix(daylight * 0.6, candle * (0.8 + macro * 0.6), outside);
		AO = 1.0;
		ROUGHNESS = 0.26;
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	}
#endif
}
