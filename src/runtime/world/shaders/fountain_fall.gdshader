shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/shared/world/shaders/hash_noise.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.46, 0.56, 0.58, 1.0);
uniform vec4 foam : source_color = vec4(0.80, 0.85, 0.86, 1.0);
uniform float opacity = 0.85;

varying vec3 beside;
varying flat float splash;
varying flat float seed;

float noise(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell_hash(i), cell_hash(i + ivec2(1, 0)), f.x), mix(cell_hash(i + ivec2(0, 1)), cell_hash(i + ivec2(1, 1)), f.x), f.y);
}

void vertex() {
	seed = COLOR.r;
	splash = COLOR.g;
	mat3 turned = mat3(MODELVIEW_MATRIX);
	vec3 middle = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 along = normalize(turned * NORMAL);
	if (splash > 0.5) {
		VERTEX = middle;
		NORMAL = along;
		beside = vec3(0.0);
	} else {
		vec3 across = cross(along, normalize(-middle));
		float span = length(across);
		across = span > 0.001 ? across / span : vec3(1.0, 0.0, 0.0);
		float sway = sin(UV.y * 7.0 - TIME * 9.0 + seed * 40.0) * 0.45 * UV.y;
		VERTEX = middle + across * (UV.x + sway) * UV2.x * length(turned[0]);
		NORMAL = normalize(cross(across, along));
		beside = across;
	}
}

void fragment() {
	vec3 water = srgb_in(tint.rgb);
	vec3 white = srgb_in(foam.rgb);
	float whiteness;
	float cover;
	if (splash > 0.5) {
		float out_from = length(UV);
		float age = fract(TIME * 1.7 + seed * 7.0);
		float ring = (1.0 - smoothstep(0.0, 0.16, abs(out_from - age))) * (1.0 - age);
		float froth = noise(UV * 5.0 + vec2(seed * 50.0, TIME * 4.0)) * (1.0 - smoothstep(0.15, 0.75, out_from));
		whiteness = 0.9;
		cover = (froth * 0.9 + ring * 0.45) * (1.0 - smoothstep(0.8, 1.0, out_from));
	} else {
		float flow = UV.y * UV2.y - TIME;
		float lumps = noise(vec2(flow * 16.0, seed * 91.0));
		float thread = noise(vec2(UV.x * 2.2 + seed * 57.0, flow * 9.0));
		float grain = noise(vec2(UV.x * 5.0 + seed * 23.0, flow * 27.0));
		float broken = smoothstep(0.3, 1.0, UV.y);
		float width = mix(0.95, 0.5, UV.y) * mix(1.0, 0.45 + 0.75 * lumps, 0.35 + 0.65 * broken);
		float inside = abs(UV.x) / max(width, 0.05);
		float round_body = 1.0 - smoothstep(0.35, 1.0, inside);
		float whole = mix(1.0, smoothstep(0.22, 0.5, lumps * 0.6 + grain * 0.4), broken);
		float streak = thread * 0.6 + grain * 0.4;
		whiteness = clamp(smoothstep(0.35, 0.8, streak) * 0.7 + broken * 0.35 + smoothstep(0.6, 1.0, inside) * 0.2, 0.0, 1.0);
		cover = round_body * whole * (0.55 + 0.45 * streak) * smoothstep(0.0, 0.08, UV.y);
		float lean = clamp(UV.x, -0.95, 0.95);
		NORMAL = normalize(NORMAL * sqrt(1.0 - lean * lean) + beside * lean);
	}
	ALBEDO = to_output(mix(water, white, whiteness));
	ROUGHNESS = mix(0.12, 0.5, whiteness);
	SPECULAR = 0.5;
	ALPHA = clamp(opacity * cover, 0.0, 1.0);
}
