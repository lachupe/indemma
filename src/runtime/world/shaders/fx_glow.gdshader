shader_type spatial;
// The fx layer's soft glow (FxPlayer, FEAT.520): a quad turned to the camera, bright in the middle and fading to
// nothing at its rim, added to what is behind it. One material per show of the pool (FxShow), the same shader for
// every glow of every effect: the light gathering in a caster's hands, the orb of a fireball, the flash of an impact.
// Its colour, strength and size are the material's own uniforms (no per-instance uniforms: unchecked on
// Compatibility), set by the show each frame. Unshaded and never written to the depth buffer, like the fires'.
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/hash_noise.gdshaderinc"

uniform vec4 colour : source_color = vec4(0.8, 0.86, 0.95, 1.0);
// How bright, 0 to 1 and a little over for a flash.
uniform float strength = 1.0;
// How much of the middle is a pale core (0: none): an orb's, a flash's.
uniform float core = 0.35;
// How much the glow flickers, 0 to 1 (a gathering glow, a fizzle).
uniform float flicker = 0.0;
uniform float seed = 0.0;

float glow_noise(float t) {
	int i = int(floor(t));
	float f = fract(t);
	f = f * f * (3.0 - 2.0 * f);
	return mix(cell_hash(ivec2(i, int(seed * 97.0))), cell_hash(ivec2(i + 1, int(seed * 97.0))), f);
}

void vertex() {
	// Turned to the camera about its own origin, keeping its scale (as fire.gdshader).
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	// A soft halo falling to nothing at the rim, and a small core over it.
	float halo = pow(clamp(1.0 - r, 0.0, 1.0), 2.0);
	float centre = (1.0 - smoothstep(0.0, core * 0.6 + 0.001, r)) * step(0.001, core);
	float wobble = 1.0 - flicker * glow_noise(TIME * 14.0) * 0.7;
	vec3 tint = srgb_in(colour.rgb);
	// Worked in sRGB and turned at the end, so that the halo adds on Forward+ and Mobile what it adds on Compatibility.
	vec3 lit = (tint * halo * 0.85 + mix(tint, vec3(1.0), 0.6) * centre * 0.6) * clamp(strength, 0.0, 1.6) * wobble;
	ALBEDO = to_output(lit);
	ALPHA = 1.0;
}
