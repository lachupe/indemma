#include "res://src/runtime/world/shaders/rock_cut.gdshaderinc"

global uniform vec3 held_cut_focus;
global uniform float held_cut_radius;
instance uniform vec4 held_at : instance_index(10);

bool held_gone(vec3 node, vec3 eye) {
	return held_at.w > 0.0 && cut_amount(node + held_at.xyz, eye, held_cut_focus, min(held_cut_radius, held_at.w)) > 0.5;
}
