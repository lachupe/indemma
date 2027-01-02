#ifndef COLOUR_SPACE_INCLUDED
#define COLOUR_SPACE_INCLUDED

vec3 lit_linear(vec3 c) {
	return mix(c / 12.92, pow((max(c, vec3(0.0)) + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
vec3 lit_encoded(vec3 x) {
	x = max(x, vec3(0.0));
	return mix(x * 12.92, 1.055 * pow(x, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), x));
}

#ifdef COLOUR_SPACE_SKY
global uniform float linear_output;
#define COLOUR_SPACE_LINEAR (linear_output > 0.5)
#else
#define COLOUR_SPACE_LINEAR (!OUTPUT_IS_SRGB)
#endif

vec3 srgb_in(vec3 c) {
	return COLOUR_SPACE_LINEAR ? lit_encoded(c) : c;
}
vec3 to_output(vec3 c) {
	return COLOUR_SPACE_LINEAR ? lit_linear(c) : c;
}
vec3 light_out(vec3 light) {
	return COLOUR_SPACE_LINEAR ? light : lit_encoded(light);
}

#endif
