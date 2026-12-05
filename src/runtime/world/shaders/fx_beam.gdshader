shader_type spatial;
// The fx layer's strip (FxPlayer, FEAT.520): one fixed mesh of thin quads along its node's z axis from 0 to 1
// (FxShow.strip()), turned about that axis to the camera and moved in this shader, never rebuilt on the CPU:
//   - jagged (`jag`): each point pushed aside by noise that is drawn again `rate` times a second, the ends held,
//     a bolt of lightning or the crackle of a grasp;
//   - twisted (`twist`): wound round the axis `turns` times at `twist` units out, turning with time, a ribbon of
//     light rising round one healed;
//   - straight: the streak behind an orb.
// The strip's node stands at the start, its z basis reaching to the end. `reveal` and `tail` show only the part from
// tail to reveal (0 to 1 along it). Added to what is behind it, a pale core along its middle. One material per strip
// of the pool's shows, its uniforms set each frame; the same shader for every strip.
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled, world_vertex_coords;

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/hash_noise.gdshaderinc"

uniform vec4 colour : source_color = vec4(0.8, 0.86, 0.95, 1.0);
uniform float strength = 1.0;
// The strip's width in units, how far a jag pushes a point aside and how often it is drawn again.
uniform float width = 0.06;
uniform float jag = 0.0;
uniform float rate = 18.0;
uniform float twist = 0.0;
uniform float turns = 1.0;
uniform float spin = 3.0;
uniform float reveal = 1.0;
uniform float tail = 0.0;
// How far each end fades out (0: a hard end).
uniform float ends = 0.08;
uniform float seed = 0.0;

varying float along;
varying float across;

float jag_noise(float x, float t, float s) {
	int i = int(floor(x));
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	int k = int(floor(t)) + int(s * 131.0);
	return mix(cell_hash(ivec2(i, k)), cell_hash(ivec2(i + 1, k)), f) * 2.0 - 1.0;
}

void vertex() {
	along = UV.y;
	across = UV.x - 0.5;
	vec3 start = MODEL_MATRIX[3].xyz;
	vec3 reach = MODEL_MATRIX[2].xyz;
	vec3 axis = normalize(reach + vec3(0.0, 0.00001, 0.0));
	vec3 point = start + reach * along;
	// Two directions across the axis: one towards the camera's side, one at right angles to both.
	vec3 eye = normalize(CAMERA_POSITION_WORLD - point);
	vec3 side = normalize(cross(axis, eye) + vec3(0.00001, 0.0, 0.0));
	vec3 other = normalize(cross(axis, side));
	float held = sin(3.14159 * along);
	float t = TIME * rate;
	vec3 aside = (side * jag_noise(along * 7.0, t, seed) + other * jag_noise(along * 7.0 + 31.0, t, seed + 0.37)) * jag * held;
	if (twist > 0.0) {
		float a = along * turns * 6.28318 + TIME * spin + seed * 6.28318;
		vec3 u = normalize(cross(axis, vec3(0.0, 0.0, 1.0)) + cross(axis, vec3(1.0, 0.0, 0.0)) * 0.001);
		vec3 v = normalize(cross(axis, u));
		aside += (u * cos(a) + v * sin(a)) * twist;
		eye = normalize(CAMERA_POSITION_WORLD - (point + aside));
		side = normalize(cross(axis, eye) + vec3(0.00001, 0.0, 0.0));
	}
	VERTEX = point + aside + side * across * width;
}

void fragment() {
	float shown = step(tail, along) * step(along, reveal);
	float fade = smoothstep(tail, tail + ends, along) * (1.0 - smoothstep(reveal - ends, reveal, along));
	if (ends <= 0.0) {
		fade = 1.0;
	}
	float edge = 1.0 - abs(across) * 2.0;
	float body = smoothstep(0.0, 0.7, edge);
	float centre = smoothstep(0.55, 1.0, edge);
	vec3 tint = srgb_in(colour.rgb);
	vec3 lit = (tint * body * 0.8 + mix(tint, vec3(1.0), 0.65) * centre * 0.7) * clamp(strength, 0.0, 1.6) * shown * fade;
	ALBEDO = to_output(lit);
	ALPHA = 1.0;
}
