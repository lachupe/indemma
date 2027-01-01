shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley;

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/houses/shaders/house_cutaway.gdshaderinc"
#include "res://src/runtime/houses/shaders/archet_view.gdshaderinc"

global uniform float night_glow;
varying vec3 pane_position;
varying vec3 pane_centre;
varying vec3 pane_outward;
varying vec3 pane_data;

void vertex() {
	pane_data = INSTANCE_CUSTOM.rgb;
	pane_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pane_centre = MODEL_MATRIX[3].xyz;
	pane_outward = MODEL_MATRIX[2].xyz;
}

vec3 country_ground(vec2 at, bool plains) {
	float grass = view_rough(at * vec2(0.7, 1.5));
	if (plains) {
		return mix(vec3(0.34, 0.35, 0.15), vec3(0.78, 0.66, 0.37), grass);
	}
	float row = abs(fract((at.x + at.y * 0.23) * 0.92) - 0.5);
	float crop = 1.0 - smoothstep(0.2, 0.39, row + grass * 0.13);
	vec3 soil = vec3(0.36, 0.26, 0.14);
	vec3 leaves = mix(vec3(0.18, 0.34, 0.08), vec3(0.55, 0.70, 0.22), grass);
	return mix(soil, leaves, crop * (1.0 - smoothstep(14.0, 38.0, at.y)));
}

vec3 country_view(vec2 start, vec3 ray, bool plains) {
	float ahead = max(ray.z, 0.03);
	vec3 colour = view_sky(ray);
	vec2 hill = start + ray.xy * (70.0 / ahead);
	if (hill.y < 3.5 + 6.0 * view_noise(vec2(hill.x * 0.05, 2.0))) {
		colour = mix(vec3(0.38, 0.49, 0.32), vec3(0.65, 0.69, 0.47), view_rough(hill * 0.2));
	}
	float distance_out = start.y * ahead / max(-ray.y, 0.0001);
	if (ray.y < 0.0 && distance_out < 70.0) {
		vec2 soil = vec2(start.x + ray.x * distance_out / ahead, distance_out);
		colour = mix(country_ground(soil, plains), vec3(0.76, 0.81, 0.85), distance_out * 0.008);
	}
	vec2 grove = start + ray.xy * (17.0 / ahead);
	float tree_x = mod(grove.x + 7.0, 14.0) - 7.0;
	vec4 tree = view_tree(vec2(tree_x, grove.y) * (plains ? 1.7 : 1.0), 2.6, 0.34);
	if (tree.a > 0.0 && grove.y >= 0.0) {
		colour = tree.rgb;
	}
	return mix(colour, colour * vec3(0.12, 0.19, 0.34), night_glow);
}

void fragment() {
	if (house_blocking(pane_position, INV_VIEW_MATRIX[0].xyz, FRAGCOORD.xy) || house_thinned(pane_position, FRAGCOORD.xy)) {
		discard;
	}
	vec3 forward = normalize(pane_outward);
	vec3 across = cross(forward, vec3(0.0, 1.0, 0.0));
	vec3 off = pane_position - pane_centre;
	vec3 ray = normalize(pane_position - INV_VIEW_MATRIX[3].xyz);
	vec2 start = pane_data.xy + vec2(dot(off, across), off.y);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	EMISSION = to_output(country_view(start, vec3(dot(ray, across), ray.y, dot(ray, forward)), pane_data.b > 0.5));
}
