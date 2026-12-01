shader_type spatial;
// A pair of pale eyes in a dark wood (TerrainDressing.watch_eyes()): open for a few seconds of every half
// minute or so, with a blink in the middle, and gone the rest of the time; each pair on its own
// clock, from the phase its instances carry (INSTANCE_CUSTOM.r). Unlit, so they show in the dark
// under the trees; small enough to be hardly there by day.
render_mode unshaded, shadows_disabled;

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform vec4 glint : source_color = vec4(0.86, 0.9, 0.6, 1.0);
// How long a cycle lasts, and what share of it the eyes are open.
uniform float cycle = 27.0;
uniform float open_share = 0.14;

varying float phase;

void vertex() {
	phase = INSTANCE_CUSTOM.r;
}

void fragment() {
	float t = fract(TIME / cycle + phase);
	float opened = step(t, open_share);
	// A blink halfway through: shut for a moment.
	float blink = step(abs(t - open_share * 0.55), 0.004);
	if (opened * (1.0 - blink) < 0.5) {
		discard;
	}
	ALBEDO = to_output(srgb_in(glint.rgb));
}
