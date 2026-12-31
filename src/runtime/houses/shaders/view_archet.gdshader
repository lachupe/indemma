shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley;

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"

#include "res://src/runtime/houses/shaders/house_cutaway.gdshaderinc"

#include "res://src/runtime/houses/shaders/archet_view.gdshaderinc"

global uniform float night_glow;
varying vec3 pane_position;
varying vec3 pane_centre;
varying vec3 pane_outward;
varying float pane_along;

void vertex() {
	pane_along = INSTANCE_CUSTOM.r;
	pane_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pane_centre = MODEL_MATRIX[3].xyz;
	pane_outward = MODEL_MATRIX[2].xyz;
}

vec3 view_beyond(vec3 eye, vec3 at, vec3 centre, vec3 outward, float middle, float night) {
	vec3 right = cross(outward, vec3(0.0, 1.0, 0.0));
	vec3 ray = normalize(at - eye);
	vec3 off = at - centre;
	float side = outward.z < -0.5 ? 0.0 : (outward.x > 0.0 ? 1.0 : -1.0);
	return archet_view(vec2(middle + dot(off, right), VIEW_EYE + off.y), vec3(dot(ray, right), ray.y, dot(ray, outward)), side, night);
}

void fragment() {
	if (house_blocking(pane_position, INV_VIEW_MATRIX[0].xyz, FRAGCOORD.xy) || house_thinned(pane_position, FRAGCOORD.xy)) {
		discard;
	}
	if (length(UV - vec2(0.5)) > 0.5) {
		discard;
	}
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.2;
	SPECULAR = 0.3;
	EMISSION = to_output(view_beyond(INV_VIEW_MATRIX[3].xyz, pane_position, pane_centre, normalize(pane_outward), pane_along, night_glow));
}
