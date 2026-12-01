// How a slope is shaded, as on a relief map: lit from the north-west, slopes facing it a shade lighter and
// those facing away a shade darker, level ground as it is. One model for a room's shaped ground
// (terrain.gdshader) and the land between the rooms (world_terrain.gdshader), so that a room's slope and the
// land beside it shade alike across the wandering line where they meet. They had one each (the review of
// 2026-09-30, T6): the room's from (-0.55, 0.7, -0.45), gain 0.55, held between 0.82 and 1.22; the land's from
// (-0.55, 0.75, -0.55), unclamped; and the land took the sun on level ground whatever its slope while the
// room's slope turned to or from the sun, which was most of the step: up to 9.8 % of the picture's brightness
// on a slope of 15 degrees under the noon sun (tools/slope_light_probe.gd).
//
// The factor multiplies the ground's colour as it is authored, in sRGB (colour_space.gdshaderinc: the one
// conversion is to_output() at the end), in both shaders. The sun on the slope is not in it: the renderer
// lights a room's ground by its normal, and the land hands lit_as_rooms() (world_surface.gdshaderinc) the same
// normal, as far as a room's ground slopes (slope_sun_normal()).
#ifndef SLOPE_LIGHT_INCLUDED
#define SLOPE_LIGHT_INCLUDED

// Where the relief map's light comes from (x east, y up, z south), before it is normalized; how light level
// ground would be under it alone, and how much the light adds: the land's model, which the mountains are read by.
const vec3 SLOPE_LIGHT_FROM = vec3(-0.55, 0.75, -0.55);
const float SLOPE_LIGHT_FILL = 0.62;
const float SLOPE_LIGHT_GAIN = 0.5;

// What a ground's colour (sRGB) is multiplied by where it faces `world_normal` (world space, unit length):
// 1 on level ground, about 1.16 square to the light, about 0.64 turned from it.
float slope_light(vec3 world_normal) {
	vec3 from = normalize(SLOPE_LIGHT_FROM);
	return (SLOPE_LIGHT_FILL + SLOPE_LIGHT_GAIN * max(dot(world_normal, from), 0.0)) / (SLOPE_LIGHT_FILL + SLOPE_LIGHT_GAIN * from.y);
}

// How far the normal the land takes the sun by leans at most, as the tangent of its tilt: 40 degrees. A room's
// shaped ground is seldom steeper; the mountains are, and a face of 60 degrees turned from the sun took none
// of it and stood nearly black beside the lit ones, where the relief map's shading is what they are read by.
// It was 30 degrees (0.577) at first; the user chose 40 on 2026-10-01 from five variants seen side by side
// (30, 40, 50, no cap, a soft cap): the step of a room's slope against the land beside it at 40 degrees goes
// from 14.9 % to 2.7 % and at 50 degrees from 46 % to 27 % (Forward+, tools/slope_light_probe.gd), and the faces
// turned from the sun are a shade darker, none near black. tests/terrain_smoke.gd holds the number.
const float SLOPE_SUN_LEAN = 0.8391;

// The normal the land is lit by the sun on, of the slope facing `world_normal`: the slope's own up to
// SLOPE_SUN_LEAN, and leaning no further the same way beyond it.
vec3 slope_sun_normal(vec3 world_normal) {
	vec2 lean = world_normal.xz / max(world_normal.y, 0.001);
	float tilt = length(lean);
	lean *= min(1.0, SLOPE_SUN_LEAN / max(tilt, 0.001));
	return normalize(vec3(lean.x, 1.0, lean.y));
}

#endif
