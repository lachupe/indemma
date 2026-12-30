shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

#include "res://src/runtime/world/shaders/stand_in.gdshaderinc"
#include "res://src/runtime/world/shaders/rock_held.gdshaderinc"

void vertex() {
	if (held_gone(MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX[3].xyz)) {
		VERTEX = vec3(0.0);
	}
}
