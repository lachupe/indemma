// The land cover's near clumps (CoverClutter, FEAT.290 cover detail; FEAT.298 the dial): blades and leaf domes coloured by their vertices
// (sRGB, the clump's foot to its tip, the state's tint baked in: CoverClutter.clump_mesh()). Their size is the distance dial's
// (distance_dial.gdshaderinc dial_scale(), the one dial: the clump's rank, class and size far in INSTANCE_CUSTOM, CoverPlan's rows), so far
// from the figure more, smaller clumps show. Each clump also shrinks into the ground at a distance of its own from the figure, between
// `reach.x` and `reach.y` (a share drawn from where it stands), where its layer's chunks end, so no ring shows; the Compatibility renderer
// does not fade a visibility range, so it is done here. Two-sided, no shadow, every renderer.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

#include "res://src/runtime/world/shaders/distance_dial.gdshaderinc"

uniform vec2 reach = vec2(40.0, 72.0);
// How far (units) a clump takes to shrink away round its own distance.
uniform float fade = 6.0;
// Light through the blades and leaves (FEAT.382 A): a faint glow with the sun behind them, muted (palette_canopy.gdshader's).
uniform vec3 backlight : source_color = vec3(0.26, 0.28, 0.16);

vec3 clutter_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 h = fract(at.xzx * 0.1031);
	h += dot(h, h.yzx + 33.33);
	float share = fract((h.x + h.y) * h.z);
	float out_at = mix(reach.x, reach.y, share);
	float keep = 1.0 - smoothstep(out_at - fade * 0.5, out_at + fade * 0.5, distance(at.xz, focus_point.xz));
	VERTEX = dial_vertex(VERTEX, at, INSTANCE_CUSTOM) * keep;
	// soft, grass-like light: the blades' normals leant up
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.6));
}

void fragment() {
	ALBEDO = clutter_linear(COLOR.rgb);
	ROUGHNESS = 1.0;
	BACKLIGHT = backlight;
}
