#include "res://src/runtime/world/shaders/sight_cone.gdshaderinc"
instance uniform bool house_cutaway = false;

bool house_blocking(vec3 point, vec3 right, vec2 pixel) {
	return house_cutaway && house_shell_blocking(point, right, pixel);
}
