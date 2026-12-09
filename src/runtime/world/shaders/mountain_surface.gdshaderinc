#ifndef MOUNTAIN_SURFACE_INCLUDED
#define MOUNTAIN_SURFACE_INCLUDED

#include "res://src/runtime/world/shaders/mountain_rock.gdshaderinc"

#ifdef MOUNTAIN_SURFACE

uniform sampler2D ms_scree_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
const float MS_SCREE_TILE = 4.5;
const float MS_SCREE_BUMP = 0.5;

void mountain_scree(inout MountainPoint m, vec2 xz, float h, vec4 near, vec4 far, vec3 rock_normal) {
	vec3 n = m.facing;
	float slope = length(n.xz) / max(n.y, 0.001);
	float high = smoothstep(rock_line, rock_line + 50.0, h + (far.r - 0.5) * 40.0) * m.land;
	vec2 scree_uv = xz / MS_SCREE_TILE;
	vec4 scree = textureGrad(ms_scree_map, scree_uv, m.dxz / MS_SCREE_TILE, m.dyz / MS_SCREE_TILE);
	vec3 scree_grey = mix(vec3(ms_luma(scree.rgb)), scree.rgb, 0.45);
	m.scree_colour = scree_grey / 0.39 * srgb_in(scree_color) * mix(0.9, 1.06, far.b);
	vec3 scree_bump = ms_unpack(textureGrad(ms_normal_map, scree_uv, m.dxz / MS_SCREE_TILE, m.dyz / MS_SCREE_TILE).ba, MS_SCREE_BUMP);
	float low = 1.0 - smoothstep(rock_line - 55.0, rock_line - 5.0, h + (far.g - 0.5) * 50.0);
	float fan = m.gully * smoothstep(0.2, 0.55, slope);
	float scree_reach = slope * 1.6 + m.gully * 0.35 + fan * 0.45 + high * 0.5 + (scree.a - 0.5) * 0.4 + (near.r - 0.5) * 0.45 - low * 0.45;
	m.scree = smoothstep(0.25, 0.55, scree_reach) * m.land * (1.0 - m.rock);
	m.scree_colour *= 1.0 - 0.18 * m.gully;
	vec2 stones = vec2(texture(noise_map, xz / 47.0 + vec2(0.19, 0.37)).g, texture(noise_map, xz / 31.0 + vec2(0.63, 0.81)).g);
	float stone_d = min(stones.x, stones.y + 0.04);
	float cluster = smoothstep(0.5, 0.75, texture(noise_map, xz / 113.0 + vec2(0.41, 0.23)).r + fan * 0.35 + m.scree * 0.15)
		* m.land * (1.0 - m.rock) * (1.0 - m.face);
	float stone = (1.0 - smoothstep(0.1, 0.16, stone_d)) * cluster;
	float stone_shadow = (1.0 - smoothstep(0.16, 0.26, stone_d)) * (1.0 - stone) * cluster;
	vec3 stone_colour = m.rock_colour * mix(0.85, 1.15, smoothstep(0.0, 0.12, 0.12 - stone_d));
	m.scree_colour = mix(m.scree_colour * (1.0 - 0.35 * stone_shadow), stone_colour, stone);
	m.scree = max(m.scree, max(stone, stone_shadow * 0.6));
	vec3 scree_world = normalize(vec3(scree_bump.x, 0.0, -scree_bump.y) + n * scree_bump.z);
	m.bumped = normalize(mix(n, mix(scree_world, rock_normal, smoothstep(0.0, 0.6, m.rock)), max(m.rock, m.scree)));
}

MountainPoint mountain_point(vec2 xz, float h, vec3 normal, float country, float face_hint, vec4 near, vec4 far, vec3 eye) {
	bool pictured;
	vec3 rock_normal;
	MountainPoint m = mountain_rock_point(xz, h, normal, country, face_hint, near, far, eye, pictured, rock_normal);
	if (pictured) {
		mountain_scree(m, xz, h, near, far, rock_normal);
	}
	return m;
}

#endif
#endif
