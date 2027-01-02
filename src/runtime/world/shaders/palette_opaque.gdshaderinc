#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"
#include "res://src/shared/world/shaders/rock_parallax.gdshaderinc"

uniform float relief = 0.0;
uniform float streaks = 0.0;
#ifdef PALETTE_CUT
uniform float cut_y = 1.0e6;
#endif
global uniform bool ground_fine;

#ifdef PALETTE_SCAN
#include "res://src/runtime/world/shaders/palette_scan.gdshaderinc"
#endif

#ifdef FRAME_SOIL
uniform sampler2DArray gs_albedo_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D frame_cover : filter_nearest, repeat_disable;
uniform bool rock_by_alpha = false;
uniform vec2 cover_corner;
uniform float cover_scale;
uniform vec4 gravel_sample;
uniform vec4 rock_sample;
uniform vec4 grass_sample;
uniform vec4 soil_sample;
uniform vec4 sand_sample;
uniform vec2 soil_origin;
uniform sampler2D way_roads : filter_nearest, repeat_disable;
uniform int way_road_count;

vec3 soil_grain(vec2 at, vec4 layer) {
	vec3 ratio = texture(gs_albedo_map, vec3(at, layer.w)).rgb / layer.rgb;
	return clamp(mix(vec3(dot(ratio, vec3(0.299, 0.587, 0.114))), ratio, 0.38), vec3(0.45), vec3(1.55));
}

vec4 ground_weights(vec2 index, vec2 size) {
	float layer = round(textureLod(frame_cover, (index + 0.5) / size, 0.0).r * 255.0);
	return vec4(float(layer == grass_sample.w), float(layer == gravel_sample.w), float(layer == rock_sample.w), float(layer == sand_sample.w));
}

vec4 local_cover(vec2 position) {
	if (cover_scale <= 0.0) {
		return vec4(0.5, 0.0, 0.0, 0.0);
	}
	vec2 size = vec2(textureSize(frame_cover, 0));
	vec2 grid = (position - cover_corner) * cover_scale - 0.5;
	vec2 base = floor(grid);
	vec2 part = smoothstep(vec2(0.0), vec2(1.0), fract(grid));
	return mix(mix(ground_weights(base, size), ground_weights(base + vec2(1.0, 0.0), size), part.x),
		mix(ground_weights(base + vec2(0.0, 1.0), size), ground_weights(base + vec2(1.0), size), part.x), part.y);
}

vec3 retaining_stone(vec3 colour, vec2 wall, float away, bool wet) {
	float mottling = cover_noise(wall * 1.6);
	vec2 block = (wall + 0.035 * (mottling - 0.5)) / vec2(1.18, 0.47);
	float course = floor(block.y);
	block.x += cover_hash(vec2(course, 2.0));
	vec2 edge = (0.5 - abs(fract(block) - 0.5)) * vec2(1.18, 0.47);
	float seam = min(edge.x, edge.y);
	float blur = clamp(away * 0.0007, 0.002, 0.07);
	float joint = smoothstep(0.008 - blur, 0.030 + blur, seam);
	float value = mix(0.78, 1.10, cover_hash(floor(block))) * mix(0.49, 1.0, joint);
	vec3 grain = soil_grain(wall / 3.2, rock_sample);
	vec3 stone = mix(vec3(0.90), value * grain, 1.0 - smoothstep(32.0, 100.0, away));
	if (!wet) {
		return colour * stone * mix(0.74, 1.0, smoothstep(0.0, 0.6, wall.y));
	}
	float stone_dry = smoothstep(0.05, 0.83, wall.y + (mottling - 0.5) * 0.6);
	return colour * stone * mix(vec3(0.36, 0.47, 0.33), vec3(1.0), stone_dry);
}

vec3 way_road(vec3 ground, vec3 colour, vec3 world, float slope, vec2 at) {
	if (way_road_count == 0 || slope == 0.0) {
		return ground;
	}
	float wobble = cover_noise(at * 0.9) - 0.5;
	vec3 laid = ground;
	for (int i = 0; i < way_road_count; i++) {
		vec4 strip = texelFetch(way_roads, ivec2(i, 0), 0);
		vec4 look = texelFetch(way_roads, ivec2(i, 2), 0);
		vec2 over = max(strip.xy - world.xz, world.xz - strip.zw);
		float outside = max(over.x, over.y) + wobble * look.y * 1.6;
		float share = (1.0 - smoothstep(-look.y, look.y, outside)) * slope;
		if (share > 0.0) {
			vec4 layer = texelFetch(way_roads, ivec2(i, 1), 0);
			vec3 weights = vec3(0.299, 0.587, 0.114);
			vec3 hue = mix(vec3(dot(layer.rgb, weights)), layer.rgb, 0.5);
			vec3 grain = texture(gs_albedo_map, vec3(at / look.x, layer.w)).rgb / layer.rgb;
			vec3 stone = hue * (dot(colour, weights) * look.z / max(dot(hue, weights), 0.001)) * clamp(grain, vec3(0.45), vec3(1.55));
			laid = mix(laid, stone, share);
		}
	}
	return laid;
}

vec3 frame_surface(vec3 colour, vec3 world, vec3 face, float away, vec2 masonry) {
	vec2 at = world.xz + soil_origin;
	if (masonry.x > 0.5 && cover_scale > 0.0) {
		return retaining_stone(colour, vec2(abs(face.x) > abs(face.z) ? at.y : at.x, masonry.y), away, masonry.x < 1.5);
	}
	float fields = cover_noise(at * 0.027);
	float patches = cover_noise(at * 0.124 + fields * 2.4);
	vec4 cover = local_cover(world.xz + (vec2(fields, patches) - 0.5) * 4.0);
	float slope = smoothstep(0.60, 0.95, face.y);
	float grass = smoothstep(0.26, 0.72, fields * 0.56 + patches * 0.44 + (cover.x - 0.5) * 0.45) * slope;
	vec3 grain = mix(soil_grain(at / 4.2, soil_sample), soil_grain(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * at / 5.3, grass_sample), grass);
	vec3 pigment = mix(vec3(1.10, 0.96, 0.82), vec3(0.76, 0.94, 0.65), grass);
	grain = mix(grain, soil_grain(at / 3.6, gravel_sample), cover.y * (0.36 + 0.46 * patches));
	float stone = max(cover.z, 1.0 - smoothstep(0.35, 0.88, face.y));
	if (rock_by_alpha) {
		stone = max(stone, clamp((1.0 - instance_tint.a) / 0.09, 0.0, 1.0) * mix(0.65, 1.0, patches));
	}
	vec2 cliff = vec2(abs(face.x) > abs(face.z) ? at.y : at.x, world.y);
	grain = mix(grain, soil_grain(mix(cliff, at, step(0.58, face.y)) / 5.5, rock_sample), stone);
	pigment = mix(pigment, vec3(1.0), max(stone, masonry.x > 0.5 ? 0.0 : masonry.y));
	pigment *= mix(0.84, 1.14, patches) * mix(vec3(1.0), grain, 0.86);
	vec3 laid = colour * pigment;
	if (cover.w > 0.0) {
		laid = mix(laid, sand_sample.rgb * soil_grain(at / 3.6, sand_sample) * mix(0.92, 1.06, patches), cover.w * slope);
	}
	float weight = step(0.9, instance_tint.a) * (1.0 - smoothstep(170.0, 320.0, away));
	return mix(colour, way_road(laid, colour, world, slope, at), weight);
}
#endif

const vec3 STREAK_COLOUR = vec3(0.87, 0.86, 0.81);
const float STREAK_WRAP = 16.0;

float streak_run(float along, float height, float cells, float fall, float share) {
	float at = along * cells / STREAK_WRAP + (cover_noise(vec2(height * 0.8, cells)) - 0.5) * 0.5;
	float column = mod(floor(at), cells);
	float down = fract(height / fall + cover_hash(vec2(column, cells + 7.0)));
	float half_width = mix(0.10, 0.46, down) * mix(0.55, 1.0, cover_hash(vec2(column, cells + 3.0)));
	float across = abs(fract(at) - 0.5);
	return step(cover_hash(vec2(column, cells)), share) * (1.0 - smoothstep(0.95, 1.0, down)) * smoothstep(0.05, 0.60, down)
		* (1.0 - smoothstep(half_width * 0.35, half_width, across));
}

float streak_face(float along, float height, float away) {
	float broad = streak_run(along, height, 26.0, 5.2, 0.62);
	float fine = streak_run(along, height, 75.0, 3.9, 0.45) * (1.0 - smoothstep(30.0, 60.0, away));
	return max(broad, fine * 0.8);
}

vec3 streaked(vec3 colour, vec3 world, vec3 normal, float away) {
	float level = dot(normal.xz, normal.xz);
	float facing = smoothstep(0.3, 0.7, normal.z * normal.z / max(level, 0.0001));
	float run = mix(streak_face(world.z, world.y, away), streak_face(world.x, world.y, away), facing);
	float worn = mix(0.55, 1.0, cover_noise(detail_point.xy * 5.0 + detail_point.z * 5.0));
	return mix(colour, STREAK_COLOUR * mix(0.88, 1.05, worn), clamp(run * worn * streaks * (1.0 - smoothstep(0.55, 0.85, normal.y)), 0.0, 1.0));
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 face = cover_face(world, INV_VIEW_MATRIX[3].xyz);
#ifdef PALETTE_CUT
	if (sight_cleared(world, VERTEX, (VIEW_MATRIX * vec4(sight_figure, 1.0)).xyz, PROJECTION_MATRIX[3][3] > 0.5) || prop_thinned(world, FRAGCOORD.xy) || world.y > cut_y) {
#else
	if (sight_cleared(world, VERTEX, (VIEW_MATRIX * vec4(sight_figure, 1.0)).xyz, PROJECTION_MATRIX[3][3] > 0.5) || prop_thinned(world, FRAGCOORD.xy)) {
#endif
		discard;
	}
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	float away = length(eye - world);
#ifdef PALETTE_SCAN
	vec3 to_eye = (eye - world) / max(away, 0.001);
	vec2 seen = UV;
	ScanRead scan = scan_read(UV, world, face, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), to_eye, away, ground_fine);
#else
	vec2 seen = relief > 0.0 && use_texture ? rock_relief_uv(UV, world, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), (eye - world) / max(away, 0.001), source_texture, relief,
		ground_fine ? rock_parallax_share(away) : 0.0, ground_fine ? rock_parallax_steps(away) : 0) : UV;
#endif
	vec3 stone = palette_albedo(seen).rgb;
	if (streaks > 0.0) {
		stone = streaked(stone, world, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), away);
	}
	vec3 surface = surface_detail(stone, world, face, eye);
#ifdef PALETTE_SCAN
	surface = clamp(surface * scan.colour * mix(1.0, scan.occlusion, 0.55), vec3(0.0), vec3(1.0));
#endif
#ifdef FRAME_SOIL
	surface = frame_surface(surface, world, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), away, UV);
#endif
	float pbr_rough = 0.94;
	float pbr_spec = 0.15;
	float pbr_metal = 0.0;
	palette_pbr(surface, world, face, ground_fine, pbr_rough, pbr_spec, pbr_metal);
	ALBEDO = to_output(surface);
#ifdef PALETTE_SCAN
	NORMAL = normalize((VIEW_MATRIX * vec4(scan.normal, 0.0)).xyz);
	ROUGHNESS = clamp(pbr_rough + (scan.roughness - 0.78) * 0.7, 0.2, 1.0);
	AO = scan.occlusion;
	AO_LIGHT_AFFECT = 0.4;
#else
	NORMAL = mapped_normal(NORMAL, VERTEX, UV, seen);
	ROUGHNESS = pbr_rough;
#endif
	SPECULAR = pbr_spec;
	METALLIC = pbr_metal;
}
