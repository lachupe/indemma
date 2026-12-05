shader_type spatial;
// The fx layer's ring (FxPlayer, FEAT.520): a thin soft ring on a quad that grows outward and thins as it goes, added
// to what is behind it: the wave of a spell going off from the caster's hands, the light rising round one healed. Laid
// flat as its node lies (`facing` 0), or turned to the camera about its own origin (`facing` 1). One material per show
// of the pool (FxShow), its uniforms set each frame; the same shader for every ring.
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform vec4 colour : source_color = vec4(0.8, 0.86, 0.95, 1.0);
uniform float strength = 1.0;
// How far out the ring has run, 0 to 1 of the quad's half width, and its width as a share of that.
uniform float progress = 0.5;
uniform float width = 0.12;
uniform float facing = 1.0;

void vertex() {
	if (facing > 0.5) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
	}
}

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float band = max(width * (1.0 - progress * 0.5), 0.01);
	float ring = (1.0 - smoothstep(0.0, band, abs(r - progress)));
	// Softer inside than out: a wave leaving light behind it.
	ring += (1.0 - smoothstep(0.0, progress + 0.001, r)) * 0.18 * (1.0 - progress);
	vec3 lit = srgb_in(colour.rgb) * ring * clamp(strength, 0.0, 1.6) * step(r, 1.0);
	ALBEDO = to_output(lit);
	ALPHA = 1.0;
}
