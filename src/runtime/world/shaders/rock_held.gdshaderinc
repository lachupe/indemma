#include "res://src/runtime/world/shaders/rock_cut.gdshaderinc"

instance uniform vec4 held_at : instance_index(10);

bool held_gone(vec3 node, vec3 eye) {
	return held_at.w > 0.5 && cut_amount(node + held_at.xyz, eye) > 0.5;
}
