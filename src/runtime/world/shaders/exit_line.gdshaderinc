#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform vec4 colour : source_color = vec4(0.86, 0.73, 0.47, 1.0);
uniform vec4 edge_colour : source_color = vec4(0.16, 0.13, 0.09, 0.5);
uniform float core_share = 0.5;
uniform float strength = 0.85;
uniform float pull = 0.35;

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 ahead = MODELVIEW_MATRIX * vec4(VERTEX + NORMAL, 1.0);
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		view.z += pull;
	} else {
		view.xyz *= 1.0 - pull / max(-view.z, pull * 4.0);
	}
	vec4 clip = PROJECTION_MATRIX * view;
	vec4 there = PROJECTION_MATRIX * ahead;
	vec2 half_size = VIEWPORT_SIZE * 0.5;
	vec2 run = vec2(1.0, 0.0);
	if (clip.w > 0.0001 && there.w > 0.0001) {
		run = (there.xy / there.w - clip.xy / clip.w) * half_size;
	}
	float span = length(run);
	vec2 along = span > 0.0001 ? run / span : vec2(1.0, 0.0);
	vec2 across = vec2(-along.y, along.x);
	float scale = max(1.0, VIEWPORT_SIZE.y / 1080.0);
	vec2 offset = (along * UV.x + across * UV.y) * scale;
	clip.xy += offset / half_size * clip.w;
	POSITION = clip;
}

void fragment() {
	float core = (1.0 - smoothstep(core_share - 0.12, core_share + 0.12, abs(UV2.x))) * COLOR.r;
	ALBEDO = to_output(mix(srgb_in(edge_colour.rgb), srgb_in(colour.rgb), core));
	ALPHA = COLOR.a * strength * mix(edge_colour.a, 1.0, core);
}
