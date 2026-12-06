shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;
#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform float progress = 0.0;
uniform vec4 arc : source_color = vec4(0.86, 0.8, 0.62, 0.92);
uniform vec4 track : source_color = vec4(0.86, 0.8, 0.62, 0.24);
uniform vec4 edge : source_color = vec4(0.04, 0.05, 0.07, 0.6);
uniform vec4 flash_colour : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float flash = 0.0;
uniform float swell = 0.0;
uniform float shatter = 0.0;
uniform float fade = 1.0;
uniform float line = 0.15;
uniform float edge_line = 0.26;

const float SPAN = 4.0;

float band(float r, float half_width) {
	float aa = max(fwidth(r), 0.0001);
	return 1.0 - smoothstep(half_width - aa, half_width + aa, abs(r - 1.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * SPAN;
	p.y = -p.y;
	float lit = 0.0;
	float dim = 0.0;
	float rim = 0.0;
	if (shatter > 0.0) {
		for (int i = 0; i < 8; i++) {
			float fi = float(i);
			float mid = (fi + 0.5) / 8.0 * TAU;
			float kick = 0.55 + 0.45 * fract(sin(fi * 12.9898) * 43758.5453);
			vec2 off = vec2(sin(mid), cos(mid)) * shatter * kick - vec2(0.0, shatter * shatter * 0.7);
			vec2 q = p - off;
			float a = fract(atan(q.x, q.y) / TAU);
			float inside = step(fi / 8.0 + 0.015, a) * step(a, (fi + 1.0) / 8.0 - 0.015);
			lit = max(lit, inside * band(length(q), line));
			rim = max(rim, inside * band(length(q), edge_line));
		}
	} else {
		float r = length(p) / (1.0 + 0.45 * swell);
		float a = fract(atan(p.x, p.y) / TAU);
		float on = step(a, progress);
		lit = band(r, line) * on;
		dim = band(r, line) * (1.0 - on);
		rim = band(r, edge_line);
	}
	vec4 colour = mix(vec4(srgb_in(arc.rgb), arc.a), vec4(srgb_in(flash_colour.rgb), flash_colour.a), flash * 0.7);
	float front = lit * colour.a + dim * track.a;
	vec3 front_rgb = lit * colour.a * colour.rgb + dim * track.a * srgb_in(track.rgb);
	float back = rim * edge.a * (1.0 - flash);
	float alpha = front + back * (1.0 - front);
	vec3 rgb = (front_rgb + srgb_in(edge.rgb) * back * (1.0 - front)) / max(alpha, 0.0001);
	ALBEDO = to_output(rgb);
	ALPHA = clamp(alpha * fade, 0.0, 1.0);
}
