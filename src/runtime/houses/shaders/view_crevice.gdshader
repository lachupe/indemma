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

const float NEAR_LIP = 3.6;
const float FAR_WALL = 11.0;
const float FAR_RIDGE = 68.0;
const float LOW_RIM = 2.12;
const float HIGH_RIM = 2.62;

float rock_shelf(vec2 at, vec2 centre, float span, float pitch) {
	vec2 offset = at - centre;
	float shelf = offset.y - pitch * offset.x;
	float edge = 1.0 - smoothstep(span * 0.62, span, abs(offset.x));
	return edge * (0.32 * (1.0 - smoothstep(0.01, 0.10, abs(shelf))) - 0.29 * (1.0 - smoothstep(0.02, 0.24, abs(shelf + 0.17))));
}

vec3 crevice_wall(vec2 at, vec2 slope, float rim) {
	float grit = view_rough(at * vec2(2.4, 4.7));
	float joint = at.x + 3.0 - 0.22 * at.y + 0.32 * view_noise(at * 1.4);
	float fissure = 1.0 - smoothstep(0.08, 0.62, abs(joint) + at.y * 0.034);
	vec2 stone = at + slope * (2.1 * fissure);
	float plane = view_noise(stone * vec2(0.92, 0.44));
	stone.y += (grit - 0.5) * 0.14;
	float shelf = rock_shelf(stone, vec2(-4.42, 0.98), 1.45, -0.10)
		+ rock_shelf(stone, vec2(-1.64, 1.45), 1.15, 0.14)
		+ rock_shelf(stone, vec2(-3.23, -0.78), 2.2, 0.06);
	vec3 rock = mix(vec3(0.24, 0.28, 0.34), vec3(0.61, 0.64, 0.66), 0.6 * plane + 0.4 * grit);
	rock *= (1.0 + shelf - 0.58 * fissure) * mix(0.28, 1.0, smoothstep(-3.8, 1.8, at.y));
	float turf = smoothstep(rim - 0.24, rim - 0.10, at.y + grit * 0.13);
	return mix(rock, mix(vec3(0.24, 0.33, 0.17), vec3(0.58, 0.62, 0.31), grit), turf);
}

vec3 crevice_view(vec2 start, vec3 ray) {
	vec2 slope = ray.xy / max(ray.z, 0.03);
	vec2 near_edge = start + slope * NEAR_LIP;
	vec2 wall = start + slope * FAR_WALL;
	vec2 ridge = start + slope * FAR_RIDGE;
	float notch = smoothstep(-3.4, -2.7, wall.x);
	float rim = mix(HIGH_RIM, LOW_RIM, notch) + 0.18 * view_noise(vec2(wall.x * 2.6, 4.7));
	vec3 colour;
	if (near_edge.y < 0.12 * view_noise(vec2(near_edge.x * 4.0, 1.6))) {
		float depth = clamp(start.y / max(-slope.y, 0.001), 0.0, NEAR_LIP);
		vec2 grass = vec2(start.x + depth * slope.x, depth);
		colour = view_leaves(grass, vec3(0.21, 0.30, 0.10), vec3(0.71, 0.72, 0.38));
	} else if (wall.y < rim) {
		colour = crevice_wall(wall, slope, rim);
	} else if (ridge.y < 6.7 + 1.6 * view_noise(vec2(ridge.x * 0.09, 1.9))) {
		colour = mix(vec3(0.39, 0.54, 0.43), vec3(0.66, 0.74, 0.68), view_rough(ridge * 0.16));
	} else {
		colour = view_sky(ray);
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
	EMISSION = to_output(crevice_view(start, vec3(dot(ray, across), ray.y, dot(ray, forward))));
}
