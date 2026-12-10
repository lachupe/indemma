shader_type spatial;
// The sea round an instance (InstanceSurround's sheet, FIX.69): the deep sea where no room stands, as the world's
// (world_terrain.gdshader) -- its deep blue, its slow mottle drifting with the time, the grain, the strong waves and
// their caps (water.gdshaderinc's sea_waves()), all read at the world position, lit on the level and as matt as a
// room's sea -- so that the Grey Havens' harbour rooms, which can be entered, read apart from it (FEAT.54, the user,
// 2026-10-16: "There is no way to tell, where a person can go and where cannot. I need deep blue water ..."). It was a
// plain smooth material of the sea's colour: still, and glossier than the rooms' sea beside it.
render_mode cull_back, shadows_disabled;

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/water.gdshaderinc"
#include "res://src/runtime/world/shaders/sea_noise.gdshaderinc"

// SeaLevel.DEEP_SEA_COLOUR (InstanceSurround.SEA_COLOUR), as the world's deep_sea_color.
uniform vec3 sea_color : source_color = vec3(0.184, 0.325, 0.447);

varying vec2 sea_xz;

void vertex() {
	sea_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 sea_tone = srgb_in(sea_color) * mix(0.92, 1.06, sea_noise_at(sea_xz / 23.0 + vec2(0.0, TIME * 0.01)).r);
	sea_tone *= mix(0.94, 1.04, sea_noise_at(sea_xz / 3.1).a);
	vec2 sea_wave = sea_waves(sea_xz, TIME, SEA_STRONG);
	sea_tone = mix(sea_tone * sea_wave.x, SEA_CAP, sea_wave.y);
	ALBEDO = to_output(sea_tone);
	ROUGHNESS = 0.95;
	SPECULAR = 0.18;
}
