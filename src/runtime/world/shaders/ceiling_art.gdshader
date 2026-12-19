shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"

uniform sampler2D art : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile = 16.0;
uniform float shade : hint_range(0.0, 1.0) = 0.85;
uniform bool once = false;
uniform bool domed = false;

varying vec3 world;
varying vec3 own;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = VERTEX;
}

void fragment() {
	vec2 at = domed ? UV : (once ? clamp(own.xz / tile + vec2(0.5), vec2(0.0), vec2(1.0)) : world.xz / tile + vec2(0.5));
	vec3 colour = texture(art, at).rgb * shade;
	ALBEDO = to_output(colour);
	ROUGHNESS = 1.0;
}
