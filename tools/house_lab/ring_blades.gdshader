shader_type spatial;
render_mode cull_disabled;

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"

varying vec3 way;

void vertex() {
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 tone = srgb_tone(COLOR.rgb);
	ALBEDO = tone;
	BACKLIGHT = tone * 0.5;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	NORMAL = normalize((VIEW_MATRIX * vec4(way, 0.0)).xyz);
}
