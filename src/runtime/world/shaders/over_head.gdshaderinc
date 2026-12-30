#include "res://src/runtime/world/shaders/sight_cone.gdshaderinc"

uniform float over_head = 1.0;

bool over_head_hidden(vec2 pixel) {
	return over_head < 1.0 && sight_dither(pixel) >= over_head;
}
