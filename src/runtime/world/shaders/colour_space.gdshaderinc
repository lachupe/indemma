// Which colour space a shader's colours are in, and the one conversion at the end
// (docs/current/world-streaming.md, "Start-up, renderers and the shader warm-up"). Every colour in these shaders is authored in sRGB, as the Compatibility
// renderer hands them to fragment(): it runs fragment() in sRGB space and turns ALBEDO linear after it. Forward+
// and Mobile run fragment() in linear space, so there the colour is turned linear here, once, as it is written:
// ALBEDO = to_output(colour).
//
// What reaches a shader on Forward+ and Mobile (measured off screen on 4.7.2): literals, vertex and instance
// colours, textures without source_color and uniforms set from a Vector come as they are (sRGB, as authored); a
// uniform set from a Color comes turned linear, with or without source_color, and so does the default of one with
// source_color. Compatibility turns none of them. So a colour uniform keeps source_color (its default then comes
// as a Color set on it does), is set from a Color, and is read through srgb_in(); a colour texture has no
// source_color and is read as it is.
//
// A sky shader has no OUTPUT_IS_SRGB: it defines COLOUR_SPACE_SKY before including this file, and reads the
// global uniform `linear_output` instead (project.godot; MapLighting sets it, 1 on Forward+ and Mobile).
#ifndef COLOUR_SPACE_INCLUDED
#define COLOUR_SPACE_INCLUDED

// An sRGB colour turned linear, and back.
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

// A colour uniform (source_color, set from a Color) as the shader works with it: in sRGB.
vec3 srgb_in(vec3 c) {
	return COLOUR_SPACE_LINEAR ? lit_encoded(c) : c;
}
// An sRGB-authored colour as fragment() (or sky()) is to write it: as it is on Compatibility, linear elsewhere.
vec3 to_output(vec3 c) {
	return COLOUR_SPACE_LINEAR ? lit_linear(c) : c;
}
vec3 srgb_tone(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

#endif
