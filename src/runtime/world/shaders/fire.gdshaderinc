// A flame (FireView): a quad turned to face the camera, its base at the node's origin, filled with
// fire made here rather than painted -- three tongues of flame licking upwards, torn at their edges by
// noise that rises through them, hottest and palest low in the middle, reddening and thinning towards
// the tips. Unshaded, since a flame gives light rather than takes it; blended rather than added, so it
// still reads as fire against a sunlit field; never written to the depth buffer, so flames overlap.
// Every flame with this material moves out of step with the next, from where it stands.
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"

// How fast the fire rises through the flame, and how bright it is drawn.
uniform float speed = 1.0;
uniform float intensity = 0.92;
// How much of the flame is its core: a candle is nearly all core, a bonfire mostly flame.
uniform float body = 1.0;
uniform vec4 core : source_color = vec4(1.0, 0.72, 0.34, 1.0);
uniform vec4 flame : source_color = vec4(0.92, 0.4, 0.09, 1.0);
uniform vec4 tip : source_color = vec4(0.74, 0.22, 0.05, 1.0);

varying float phase;

float fire_hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float fire_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(fire_hash(i), fire_hash(i + vec2(1.0, 0.0)), f.x),
		mix(fire_hash(i + vec2(0.0, 1.0)), fire_hash(i + vec2(1.0)), f.x), f.y);
}

#ifdef HELD
#include "res://src/runtime/world/shaders/rock_held.gdshaderinc"
#endif

void vertex() {
	// Turned to the camera about its own origin, keeping its scale: a flame is the same from any side.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	phase = fire_hash(NODE_POSITION_WORLD.xz * 0.37 + NODE_POSITION_WORLD.y) * 40.0;
#ifdef HELD
	if (held_gone(NODE_POSITION_WORLD, MAIN_CAM_INV_VIEW_MATRIX[3].xyz)) {
		VERTEX = vec3(0.0);
	}
#endif
}

// How far inside a tongue of flame a point is: positive inside, the tongue leaning with `lean` and
// torn by `torn`. `y` runs from 0 at the base to 1 at the top.
float tongue(vec2 at, float width, float lean, float torn) {
	float y = at.y;
	float reach = width * pow(max(1.0 - y, 0.0), 0.62) * smoothstep(-0.04, 0.14, y);
	return reach - abs(at.x - lean * y * y) + (torn - 0.5) * 0.2 * y;
}

void fragment() {
	float t = TIME * speed + phase;
	vec2 at = vec2(UV.x - 0.5, 1.0 - UV.y);
	// Noise rising through the flame: a broad lick and a fine flutter.
	float broad = fire_noise(vec2(at.x * 3.2, at.y * 2.2 - t * 1.7));
	float fine = fire_noise(vec2(at.x * 8.0 + 11.0, at.y * 5.0 - t * 3.3));
	float torn = broad * 0.65 + fine * 0.35;
	float sway = (fire_noise(vec2(t * 0.6, 3.1)) - 0.5) * 0.3;
	// Three tongues: the tallest in the middle, two lower ones either side, swaying apart.
	float middle = tongue(at, 0.24, sway + (broad - 0.5) * 0.3, torn);
	float left = tongue(vec2(at.x + 0.14, at.y * 1.35 + 0.02), 0.17, -sway * 0.8 + (fine - 0.5) * 0.3, fine);
	float right = tongue(vec2(at.x - 0.13, at.y * 1.5 + 0.03), 0.15, sway * 0.6 + (broad - 0.5) * 0.25, broad);
	float inside = max(middle, max(left, right));
	float shape = smoothstep(0.0, 0.07, inside);
	// Hot low in the middle, cooling towards the tips and the edges: a small pale core, most of the
	// flame orange, its tips a dying red.
	float heat = clamp(smoothstep(0.0, 0.22, inside) * (1.18 - at.y * 1.1) * (0.65 + torn * 0.55) * mix(0.85, 1.1, body), 0.0, 1.0);
	vec3 colour = mix(srgb_in(tip.rgb), srgb_in(flame.rgb), smoothstep(0.1, 0.45, heat));
	colour = mix(colour, srgb_in(core.rgb), smoothstep(0.6, 0.95, heat));
	float hdr = OUTPUT_IS_SRGB ? 1.0 : mix(1.25, 2.35, smoothstep(0.35, 0.95, heat));
	ALBEDO = to_output(colour * intensity * hdr);
	ALPHA = clamp(shape * smoothstep(0.08, 0.45, heat), 0.0, 1.0) * 0.95;
}
