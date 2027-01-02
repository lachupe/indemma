shader_type spatial;
render_mode cull_back, diffuse_burley;

#define PALETTE_SURFACES
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"
#include "res://src/runtime/world/shaders/crystal_facets.gdshaderinc"
#include "res://src/runtime/world/shaders/shell_open.gdshaderinc"
#include "res://src/shared/world/shaders/rock_parallax.gdshaderinc"

global uniform bool ground_fine;
const float ROCK_RELIEF = 0.62;
const float ROCK_HOLLOW = 0.68;
const float ROCK_CREST = 1.14;

uniform bool rock_textured = false;
uniform int one_surface = -1;
uniform vec3 one_tone = vec3(1.0);
uniform vec4 one_overlays = vec4(0.0);
uniform float one_crystal = 0.0;
uniform sampler2DArray stone_maps : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2DArray stone_normals : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
const float STONE_MEET = 0.18;
const float WET_DARK = 0.72;
const float WET_ROUGH = 0.38;
const vec3 MOSS = vec3(0.075, 0.105, 0.035);
const vec3 SLIME = vec3(0.030, 0.036, 0.016);
const vec3 FUNGUS = vec3(0.30, 0.25, 0.17);
const vec3 CRUST = vec3(0.42, 0.40, 0.35);
const vec3 DIRT = vec3(0.075, 0.058, 0.040);
const float STAIN_SCALE = 0.9;

const float ROCK_TILE = 13.0;
const float ROCK_TEXELS = 1024.0;
const float ROCK_FINE = 4.3;
const float ROCK_FINE_SOFT = 0.5;
const float ROCK_GRAIN = 0.9;
const float ROCK_TONE = 0.8;
const float ROCK_BUMP = 0.8;
const float STONE_RELIEF[17] = {1.0, 0.34, 0.98, 0.62, 1.0, 0.27, 0.14, 0.05, 0.85, 0.12, 1.0, 1.0, 1.0, 1.0, 0.65, 1.0, 1.0};
const float STONE_GRAIN[17] = {1.0, 0.37, 0.94, 1.0, 1.0, 0.95, 0.86, 0.63, 1.0, 1.0, 1.0, 0.69, 0.85, 0.8, 1.0, 1.0, 1.0};
const float STONE_OWN[17] = {0.0, 0.0, 0.0, 0.0, 0.0, 0.55, 0.5, 0.9, 0.85, 0.9, 0.85, 0.85, 0.85, 0.85, 0.85, 0.85, 1.0};
const int ICE_LAYER = 1;
const vec3 ICE_BODY = vec3(0.44, 0.62, 0.82);
const float STONE_SMOOTH[17] = {0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.85, 0.0};
const float SMOOTH_ROUGH = 0.3;
const float SMOOTH_SPECULAR = 0.45;
const vec3 CRYSTAL = vec3(0.46, 0.50, 0.58);
const float CRYSTAL_ROUGH = 0.1;
const float CRYSTAL_SPECULAR = 0.65;

float stone_own(float layer) {
	return STONE_OWN[clamp(int(layer), 0, 16)];
}

float stone_relief(float layer) {
	return STONE_RELIEF[clamp(int(layer), 0, 16)];
}

float stone_grain(float layer) {
	return STONE_GRAIN[clamp(int(layer), 0, 16)];
}

float stone_smooth(float layer) {
	return STONE_SMOOTH[clamp(int(layer), 0, 16)];
}

vec4 top_two() {
	if (one_surface >= 0) {
		return vec4(float(one_surface), float(one_surface), 1.0, 0.0);
	}
	float w[17] = {surface_weights_0.x, surface_weights_0.y, surface_weights_0.z, surface_weights_0.w, surface_weights_1.x, surface_weights_1.y,
		surface_weights_1.z, surface_weights_1.w, surface_weights_2.x, surface_weights_2.y, surface_weights_2.z, surface_weights_2.w,
		surface_weights_3.x, surface_weights_3.y, surface_weights_3.z, surface_weights_3.w, surface_rest.w};
	vec4 best = vec4(0.0, 1.0, w[0], w[1]);
	if (best.w > best.z) {
		best = best.yxwz;
	}
	for (int i = 2; i < 17; i++) {
		float weight = w[i];
		if (weight > best.z) {
			best = vec4(float(i), best.x, weight, best.z);
		} else if (weight > best.w) {
			best.yw = vec2(float(i), weight);
		}
	}
	return best;
}

vec4 stone_colour(vec3 q, vec3 qx, vec3 qy, vec3 w, float layer) {
	return textureGrad(stone_maps, vec3(q.zy / ROCK_TILE, layer), qx.zy / ROCK_TILE, qy.zy / ROCK_TILE) * w.x
		+ textureGrad(stone_maps, vec3(q.xz / ROCK_TILE, layer), qx.xz / ROCK_TILE, qy.xz / ROCK_TILE) * w.y
		+ textureGrad(stone_maps, vec3(q.xy / ROCK_TILE, layer), qx.xy / ROCK_TILE, qy.xy / ROCK_TILE) * w.z;
}

vec3 stone_slope(vec3 q, vec3 qx, vec3 qy, vec3 w, float layer) {
	vec2 nx = textureGrad(stone_normals, vec3(q.zy / ROCK_TILE, layer), qx.zy / ROCK_TILE, qy.zy / ROCK_TILE).rg * 2.0 - 1.0;
	vec2 ny = textureGrad(stone_normals, vec3(q.xz / ROCK_TILE, layer), qx.xz / ROCK_TILE, qy.xz / ROCK_TILE).rg * 2.0 - 1.0;
	vec2 nz = textureGrad(stone_normals, vec3(q.xy / ROCK_TILE, layer), qx.xy / ROCK_TILE, qy.xy / ROCK_TILE).rg * 2.0 - 1.0;
	return vec3(0.0, nx.y, nx.x) * w.x + vec3(ny.x, 0.0, ny.y) * w.y + vec3(nz.x, nz.y, 0.0) * w.z;
}

float stone_fine(vec3 qx, vec3 qy) {
	float xx = dot(qx, qx);
	float yy = dot(qy, qy);
	float xy = dot(qx, qy);
	float narrow = sqrt(max(0.5 * (xx + yy - length(vec3(xx - yy, 2.0 * xy, 0.0))), 1e-12));
	return smoothstep(1.0, 2.0, ROCK_TILE / ROCK_TEXELS / narrow);
}

vec3 stone_shade(vec3 coarse, vec3 finer, vec3 mean, float fine) {
	return mix(coarse, mean, ROCK_FINE_SOFT * fine) * mix(vec3(1.0), finer / max(mean, vec3(0.01)), fine);
}

vec4 stone_read(vec3 q, vec3 qx, vec3 qy, vec3 w, float layer) {
	vec4 read = stone_colour(q, qx, qy, w, layer);
	float fine = stone_fine(qx, qy);
	if (fine > 0.0) {
		vec3 mean = textureLod(stone_maps, vec3(0.5, 0.5, layer), 12.0).rgb;
		vec3 finer = stone_colour(q * ROCK_FINE, qx * ROCK_FINE, qy * ROCK_FINE, w, layer).rgb;
		read.rgb = stone_shade(read.rgb, finer, mean, fine);
	}
	return read;
}

vec3 stone_tilt(vec3 q, vec3 qx, vec3 qy, vec3 w, float layer) {
	vec3 tilt = stone_slope(q, qx, qy, w, layer);
	float fine = stone_fine(qx, qy);
	if (fine > 0.0) {
		vec3 finer = stone_slope(q * ROCK_FINE, qx * ROCK_FINE, qy * ROCK_FINE, w, layer);
		tilt = tilt * (1.0 - ROCK_FINE_SOFT * fine) + finer * fine;
	}
	return tilt;
}

#include "res://src/runtime/world/shaders/rock_cut.gdshaderinc"
uniform vec3 cut_focus = vec3(0.0);
uniform float cut_radius = 0.0;
uniform bool cut_near_only = false;
uniform bool lost_face = false;
uniform vec3 lost_colour : source_color;

bool cut_away(vec3 world, vec3 face, vec3 eye, vec2 lens, float pixel) {
	if (cut_near_only && dot(face.xz, world.xz - eye.xz) <= 0.0) {
		return false;
	}
	return leaves_out(cut_amount(world, eye, cut_focus, cut_radius), lens, pixel);
}

uniform vec4 stone_turn = vec4(0.0, 0.0, 1.0, 0.0);

vec3 turned_shut(vec3 way) {
	return vec3(way.x * stone_turn.z + way.z * stone_turn.w, way.y, way.z * stone_turn.z - way.x * stone_turn.w);
}

vec3 turned_open(vec3 way) {
	return vec3(way.x * stone_turn.z - way.z * stone_turn.w, way.y, way.z * stone_turn.z + way.x * stone_turn.w);
}

vec3 stands_shut(vec3 point, vec3 pivot) {
	return stone_turn.w == 0.0 ? point : pivot + turned_shut(point - pivot);
}

void fragment() {
	vec3 stands = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 looks = INV_VIEW_MATRIX[3].xyz;
	vec3 face = cover_face(stands, looks);
	vec3 pivot = (MODEL_MATRIX * vec4(stone_turn.x, 0.0, stone_turn.y, 1.0)).xyz;
	vec3 world = stands_shut(stands, pivot);
	vec3 eye = stands_shut(looks, pivot);
	vec2 lens = lens_point(VERTEX, (VIEW_MATRIX * vec4(cut_focus, 1.0)).xyz, PROJECTION_MATRIX[3][3] > 0.5);
	float lens_pixel = pixel_width(lens);
	vec3 albedo = palette_albedo(UV).rgb * (one_surface < 0 ? vec3(1.0) : one_tone);
	vec4 overlays = one_surface < 0 ? surface_overlays : one_overlays;
	vec2 dirt_crystal = one_surface < 0 ? surface_rest.xy : vec2(0.0, one_crystal);
	float wet = overlays.x;
	float smooth_share = 0.0;
	float crystal = 0.0;
	bool gone = cut_away(stands, face, looks, lens, lens_pixel) || shell_opened(stands, MODEL_MATRIX[3].xyz);
	if (rock_textured) {
		vec3 rock_normal = normalize(turned_shut((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
		float rock_away = length(eye - world);
		vec4 two = top_two();
		float share = two.z / max(two.z + two.w, 0.0001);
		vec3 w = rock_projection_weights(rock_normal, turned_shut(mat3(INV_VIEW_MATRIX) * cross(dFdx(VERTEX), dFdy(VERTEX))));
		float depth = ROCK_RELIEF * stone_relief(two.x);
		float relief_share = rock_parallax_unfolded(rock_normal, VERTEX, depth, ground_fine ? rock_parallax_share(rock_away) : 0.0);
		vec3 rock_world = rock_parallax_layer(world, rock_normal, w, (eye - world) / max(rock_away, 0.001), stone_maps, two.x, ROCK_TILE, depth, vec2(1.0, 0.0), false,
			gone ? 0.0 : relief_share, ground_fine ? rock_parallax_steps(rock_away) : 0);
		vec3 rock_x = dFdx(world);
		vec3 rock_y = dFdy(world);
		if (!gone) {
			vec4 read = stone_read(rock_world, rock_x, rock_y, w, two.x);
			vec3 mean = textureLod(stone_maps, vec3(0.5, 0.5, two.x), 12.0).rgb;
			vec3 tilt = stone_tilt(rock_world, rock_x, rock_y, w, two.x);
			float own = step(0.001, stone_own(two.x));
			float icy = float(int(two.x) == ICE_LAYER);
			if (share < 0.995) {
				vec4 other = stone_read(rock_world, rock_x, rock_y, w, two.y);
				float k = smoothstep(-STONE_MEET, STONE_MEET, (other.a + (1.0 - share)) - (read.a + share));
				read = mix(read, other, k);
				mean = mix(mean, textureLod(stone_maps, vec3(0.5, 0.5, two.y), 12.0).rgb, k);
				tilt = mix(tilt, stone_tilt(rock_world, rock_x, rock_y, w, two.y), k);
				own = mix(own, step(0.001, stone_own(two.y)), k);
				icy = mix(icy, float(int(two.y) == ICE_LAYER), k);
			}
			albedo = mix(albedo, ICE_BODY, icy);
			float light = dot(read.rgb, vec3(0.2126, 0.7152, 0.0722)) / max(dot(mean, vec3(0.2126, 0.7152, 0.0722)), 0.05);
			float grain = mix(stone_grain(two.y), stone_grain(two.x), share);
			albedo *= mix(1.0, light, ROCK_GRAIN * grain) * ROCK_TONE;
			albedo = mix(albedo, read.rgb * max(stone_own(two.x), stone_own(two.y)), own);
			albedo *= mix(1.0, mix(ROCK_HOLLOW, ROCK_CREST, smoothstep(0.12, 0.58, read.a)), ground_fine ? rock_parallax_share(rock_away) : 0.0);
			vec3 bent = normalize(rock_normal + tilt * ROCK_BUMP * mix(stone_relief(two.y), stone_relief(two.x), share));
			if (surface_rest.z > 0.0) {
				vec4 cut = stone_read(rock_world, rock_x, rock_y, w, 2.0);
				vec3 cut_mean = textureLod(stone_maps, vec3(0.5, 0.5, 2.0), 12.0).rgb;
				float cut_light = dot(cut.rgb, vec3(0.2126, 0.7152, 0.0722)) / max(dot(cut_mean, vec3(0.2126, 0.7152, 0.0722)), 0.05);
				albedo *= mix(1.0, cut_light, surface_rest.z);
				bent = normalize(bent + stone_tilt(rock_world, rock_x, rock_y, w, 2.0) * surface_rest.z * ROCK_BUMP * stone_relief(2.0));
			}
			vec3 stain = rock_world * STAIN_SCALE;
			float n = 0.0;
			if (dirt_crystal.x != 0.0 || overlays.z != 0.0 || overlays.w != 0.0) {
				n = detail_noise(stain);
			}
			float spot = 0.0;
			if (overlays.z != 0.0) {
				spot = detail_noise(stain * 3.1);
			}
			float streak = 0.0;
			if (overlays.w != 0.0) {
				streak = detail_noise(vec3(rock_world.x * 2.3, rock_world.y * 0.25, rock_world.z * 2.3));
			}
			float glint = 0.0;
			if (dirt_crystal.y != 0.0) {
				glint = detail_noise(rock_world * CRYSTAL_SCALE * 0.5);
			}
			float moss = overlays.y * smoothstep(0.45, 0.8, 0.55 * bent.y + 0.6 * (1.0 - read.a) + 0.25 * light);
			albedo = mix(albedo, MOSS * (0.7 + 0.6 * light), moss * 0.85);
			wet *= 1.0 - moss;
			float hollow = 1.0 - read.a;
			float dirt = dirt_crystal.x * smoothstep(0.25, 0.75, 0.55 * hollow + 0.45 * n + 0.35 * dirt_crystal.x);
			albedo = mix(albedo, DIRT * (0.8 + 0.4 * light), dirt * 0.8);
			float organic = overlays.z;
			float slime = organic * smoothstep(0.5, 0.8, 0.6 * hollow + 0.5 * n);
			float fungus = organic * smoothstep(0.72, 0.9, spot + 0.3 * read.a - 0.15);
			albedo = mix(albedo, SLIME, slime * 0.85);
			albedo = mix(albedo, FUNGUS * (0.8 + 0.4 * light), fungus * 0.8);
			float crust = overlays.w * smoothstep(0.55, 0.8, mix(streak, n, clamp(bent.y, 0.0, 1.0)) + 0.2 * read.a);
			albedo = mix(albedo, CRUST * (0.7 + 0.6 * light), crust * 0.75);
			crystal = dirt_crystal.y * (1.0 - dirt) * smoothstep(0.58, 0.8, glint + 0.3 * hollow);
			albedo = mix(albedo, CRYSTAL * (0.8 + 0.5 * light), crystal * 0.8);
			if (crystal > 0.0) {
				bent = normalize(mix(bent, crystal_facet(rock_world, bent), crystal * 0.7));
			}
			smooth_share = mix(stone_smooth(two.y), stone_smooth(two.x), share);
			wet = max(wet * (1.0 - dirt * 0.5), slime * 0.7);
			bent = rock_normal_seen(normalize(mix(bent, rock_normal, dirt * 0.6)), rock_normal, (eye - world) / max(rock_away, 0.001));
			NORMAL = normalize((VIEW_MATRIX * vec4(turned_open(bent), 0.0)).xyz);
		}
	} else {
		albedo = surface_detail(albedo, world, turned_shut(face), eye);
	}
	albedo *= mix(1.0, WET_DARK, wet);
	ALBEDO = to_output(dusting(albedo, stands, face));
	if (gone) {
		discard;
	}
	ROUGHNESS = mix(mix(mix(0.94, SMOOTH_ROUGH, smooth_share), WET_ROUGH, wet), CRYSTAL_ROUGH, crystal);
	SPECULAR = mix(mix(mix(0.12, SMOOTH_SPECULAR, smooth_share), 0.35, wet), CRYSTAL_SPECULAR, crystal);
	if (lost_face) {
		ALBEDO = vec3(0.0);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		EMISSION = to_output(srgb_in(lost_colour));
	}
}
