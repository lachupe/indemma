shader_type spatial;
// A picture the words paint or carve on a ceiling (RoomCeiling.ceiling_art(), data/props/murals.json `ceilings`): laid
// straight up from below in the world's own frame, one picture a grid cell (`tile`), so it runs on unbroken across a
// hall's rooms, a vault's slopes and its beams, whatever way each room is turned (FEAT.285; the user, 2026-11-30, of
// Kizdin Crafts' tracery: nice, but it does not tile). A projection from the side, as triplanar lays it on a vault's
// slopes, smeared the pattern there.
render_mode blend_mix, cull_disabled, depth_draw_opaque;

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

// The picture, a colour texture read as it is (colour_space.gdshaderinc: no source_color).
uniform sampler2D art : filter_linear_mipmap_anisotropic, repeat_enable;
// One picture a grid cell (Grid.SIZE).
uniform float tile = 16.0;
// How bright the picture comes out, as the triplanar material had it (albedo 0.85).
uniform float shade : hint_range(0.0, 1.0) = 0.85;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 colour = texture(art, world.xz / tile + vec2(0.5)).rgb * shade;
	ALBEDO = to_output(colour);
	ROUGHNESS = 1.0;
}
