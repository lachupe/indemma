#include "res://src/runtime/world/shaders/sight_cone.gdshaderinc"
instance uniform bool house_cutaway = false;
uniform float over_head = 1.0;

bool house_blocking(vec3 point, vec3 right, vec2 pixel) {
	return (over_head < 1.0 && sight_dither(pixel) >= over_head) || (house_cutaway && house_shell_blocking(point, right, pixel));
}

bool house_thinned(vec3 point, vec2 pixel) {
	return !house_cutaway && over_head >= 1.0 && sight_thinned(point, pixel);
}
