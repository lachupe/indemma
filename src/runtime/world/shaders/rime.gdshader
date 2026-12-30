shader_type spatial;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
render_mode blend_mul, unshaded, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
#else
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
#endif

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/shared/world/shaders/hash_noise.gdshaderinc"

uniform vec3 gain = vec3(1.7, 2.1, 2.8);
uniform vec3 pale : source_color = vec3(0.66, 0.74, 0.84);
uniform float most : hint_range(0.0, 1.0) = 0.8;

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float value_at(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell_hash(i), cell_hash(i + ivec2(1, 0)), f.x), mix(cell_hash(i + ivec2(0, 1)), cell_hash(i + ivec2(1, 1)), f.x), f.y);
}

float grain(vec2 p, float cells, float footprint) {
	return mix(value_at(p * cells), 0.5, smoothstep(0.3, 0.9, footprint * cells));
}

void fragment() {
	float footprint = max(length(dFdx(place)), length(dFdy(place)));
	float broad = grain(place + vec2(31.7, 11.3), 0.45, footprint);
	float middle = grain(place + vec2(17.3, 5.1), 1.7, footprint);
	float small = grain(place + vec2(5.9, 23.4), 5.5, footprint);
	float fine = grain(place + vec2(3.7, 41.9), 13.0, footprint);
	float speck = grain(place, 29.0, footprint);
	float reach = smoothstep(0.0, 0.75, COLOR.a);
	float uneven = smoothstep(0.2, 0.8, broad * 0.65 + middle * 0.35 + (COLOR.a - 0.45) * 0.35);
	float hollow = 1.0 + (COLOR.r - 0.5) * 1.4;
	float grains = 1.0 + (small - 0.5) * 0.9 + (fine - 0.5) * 1.3 + (speck - 0.5) * 0.9;
	float veil = clamp(reach * uneven * hollow * clamp(grains, 0.15, 2.0), 0.0, 1.0) * COLOR.g * most;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	ALBEDO = mix(vec3(1.0), gain, veil);
#else
	ALBEDO = to_output(srgb_in(pale));
	ALPHA = veil * 0.4;
	ROUGHNESS = 1.0;
#endif
}
