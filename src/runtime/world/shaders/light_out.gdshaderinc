#ifndef LIGHT_OUT_INCLUDED
#define LIGHT_OUT_INCLUDED

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"

vec3 light_out(vec3 light) {
	return COLOUR_SPACE_LINEAR ? light : lit_encoded(light);
}

#endif
