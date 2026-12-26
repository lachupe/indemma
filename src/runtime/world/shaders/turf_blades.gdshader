shader_type spatial;
render_mode cull_disabled;

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/curved_run.gdshaderinc"

varying vec3 way;

void vertex() {
	outward = VERTEX.z;
	NORMAL = curved_way(VERTEX, NORMAL);
	VERTEX = curved_point(VERTEX);
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (cut_away()) {
		discard;
	}
	vec3 tone = lit_linear(COLOR.rgb);
	ALBEDO = tone;
	BACKLIGHT = tone * 0.5;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	NORMAL = normalize((VIEW_MATRIX * vec4(way, 0.0)).xyz);
}
