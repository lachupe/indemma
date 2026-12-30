#include "res://src/runtime/world/shaders/rock_cut.gdshaderinc"

global uniform vec3 held_cut_focus;
global uniform float held_cut_radius;
uniform vec4 held_at = vec4(0.0);

bool held_point_gone(vec3 point, vec3 eye) {
	return held_at.w > 0.0 && cut_amount(point, eye, held_cut_focus, min(held_cut_radius, held_at.w)) > 0.5;
}
bool held_gone(mat4 model, vec3 eye) {
	return held_point_gone((model * vec4(held_at.xyz, 1.0)).xyz, eye);
}
