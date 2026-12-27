#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/opening_dark.gdshaderinc"

#ifdef OPENING_FADE
uniform float opacity : hint_range(0.0, 1.0) = 0.24;
instance uniform float cut_y = 1.0e6;
instance uniform float cut_below = -1.0e6;
#endif
uniform vec3 tint : source_color = vec3(0.5, 0.5, 0.5);
uniform vec3 deep : source_color;
uniform vec3 haze : source_color;
uniform int shape = 0;
uniform vec3 centre = vec3(0.0);
uniform vec3 half_size = vec3(0.5);
uniform vec3 facing = vec3(0.0, 0.0, -1.0);
uniform float half_width = 1.3;
uniform float spring = 2.0;

varying vec3 at;

float opening_path(float up, float side, float vanish, vec2 p) {
	float along = clamp(up / vanish, 0.0, 1.0);
	float wide = (1.0 - along) * (0.85 + 0.15 * opening_dark_noise(p * 2.7 + 5.0));
	float inside = 1.0 - smoothstep(wide - 0.12, wide + 0.05, abs(side));
	float floor_seen = inside * (1.0 - smoothstep(0.0, 1.0, along));
	float high = clamp(up / (vanish * 2.0), 0.0, 1.0);
	float walls = smoothstep(wide + 0.05, wide + 0.35, abs(side)) * (1.0 - smoothstep(0.92, 1.0, abs(side))) * (1.0 - high);
	return max(floor_seen, 0.45 * walls) * step(0.0, up);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
#ifdef OPENING_FADE
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (world.y > cut_y || world.y < cut_below) {
		discard;
	}
	ALPHA = opacity;
#endif
	float edge = 0.0;
	float depth = 1.0;
	float path = 0.0;
	vec2 p = at.xy;
	if (shape == 0) {
		vec3 q = (at - centre) / max(half_size, vec3(0.01));
		vec3 axis = abs(facing);
		vec2 across = axis.x > 0.5 ? q.yz : (axis.y > 0.5 ? q.xz : q.xy);
		edge = mix(max(abs(across.x), abs(across.y)), length(across), 0.5);
		depth = 0.3;
		if (axis.y < 0.5) {
			float up = axis.x > 0.5 ? across.x : across.y;
			float side = axis.x > 0.5 ? across.y : across.x;
			path = opening_path((up + 1.0) * 0.5, side, 0.45, p);
		}
		p = (axis.x > 0.5 ? at.yz : (axis.y > 0.5 ? at.xz : at.xy));
	} else if (shape == 1) {
		p = UV;
		float w = max(half_width, 0.05);
		edge = p.y < spring ? abs(p.x) / w : length(vec2(p.x, p.y - spring)) / w;
		edge = max(edge, (1.0 - smoothstep(0.0, 0.6, p.y)) * 0.9);
		depth = 0.0;
		path = opening_path(p.y / max(spring + w, 0.1), p.x / w, 0.4, p);
	} else if (shape == 3) {
		edge = COLOR.r;
		depth = 0.0;
		p = at.xz + vec2(at.y);
	} else {
		vec2 uv = UV * 2.0 - 1.0;
		edge = sqrt(max(abs(uv.x), abs(uv.y)));
		depth = 1.0 - edge;
		p = at.xz;
		float rings = 0.5 + 0.5 * sin(edge * 26.0 + opening_dark_noise(uv * 3.0) * 2.5);
		path = rings * smoothstep(0.15, 0.85, edge) * 0.35;
	}
	if (shape == 4) {
		ALBEDO = to_output(opening_shaft_colour(UV.y, at.xz + vec2(at.y * 1.3), srgb_in(tint), srgb_in(deep)));
	} else {
		ALBEDO = to_output(opening_dark_colour(edge, depth, p, srgb_in(tint), path, srgb_in(deep), srgb_in(haze)));
	}
	ROUGHNESS = 1.0;
	AO = shape == 4 ? mix(1.0, 0.3, clamp(UV.y, 0.0, 1.0)) : mix(0.25, 1.0, clamp(edge, 0.0, 1.0));
	AO_LIGHT_AFFECT = 0.0;
}
