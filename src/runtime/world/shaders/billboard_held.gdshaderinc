#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/rock_held.gdshaderinc"

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;

void vertex() {
#ifdef PARTICLE
	mat4 turned = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	turned = turned * mat4(vec4(cos(INSTANCE_CUSTOM.x), -sin(INSTANCE_CUSTOM.x), 0.0, 0.0),
		vec4(sin(INSTANCE_CUSTOM.x), cos(INSTANCE_CUSTOM.x), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * turned;
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = lit_linear(COLOR.rgb);
	}
#else
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
#endif
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
#ifdef PARTICLE
	bool gone = held_point_gone(NODE_POSITION_WORLD + held_at.xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
#else
	bool gone = held_gone(MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
#endif
	if (gone) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec4 base = albedo * texture(texture_albedo, UV);
#ifdef PARTICLE
	base *= COLOR;
#endif
	ALBEDO = base.rgb;
	ALPHA = base.a;
}
