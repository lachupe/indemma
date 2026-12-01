// Molten rock (the user, 2026-10-09: "lava is not red or glowing, gotta fix that"; src/runtime/rooms/lava_pool.gd lays the
// sheet): plates of dull red crust drifting slowly, bright orange where they part, darker crust towards a side the
// vertex colour says the pool ends at (COLOR.r: 1 molten, 0 its rim), along a line that wanders. Unshaded: it glows
// by itself in the dark, and the light it casts is a lamp's (LavaPool's). Laid out by the world's x and z, so the
// plates run on from one room of a pool into the next.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform vec4 hot : source_color = vec4(1.0, 0.66, 0.2, 1.0);
uniform vec4 glow : source_color = vec4(0.82, 0.17, 0.03, 1.0);
uniform vec4 crust : source_color = vec4(0.13, 0.045, 0.03, 1.0);
// How fast the plates drift, in units a second.
uniform float drift = 0.12;

varying vec3 world;

// The lattice's corners hashed as whole numbers (terrain_body.gdshaderinc's cell_hash()): no sine hash (docs/agent-workflow.md "Machine, data and art operations").
#include "res://src/runtime/world/shaders/hash_noise.gdshaderinc"

float noise(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell_hash(i), cell_hash(i + ivec2(1, 0)), f.x), mix(cell_hash(i + ivec2(0, 1)), cell_hash(i + ivec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float t = TIME * drift;
	// The plates: two sizes of noise over a ground that is itself pushed about, slowly.
	vec2 q = p * 0.21 + vec2(noise(p * 0.09 + vec2(t, 0.0)), noise(p * 0.09 + vec2(31.0, -t))) * 2.2;
	float plates = noise(q + vec2(t * 0.6, t * 0.35)) * 0.62 + noise(q * 2.4 + vec2(17.0, -t)) * 0.38;
	// Where two plates part the rock shows through, brightest.
	float crack = 1.0 - smoothstep(0.015, 0.1, abs(plates - 0.5));
	// The pool's rim: no straight line. Towards a side the pool ends at (COLOR.r falling to 0 over the outer quarter of
	// the room) the lava stops along a line that wanders up to three units in from the cell's edge, the floor showing
	// past it; inside that line a band of crust, then the molten rock.
	float shore = COLOR.r + (noise(p * 0.33 + 7.0) - 0.5) * 0.7 + (noise(p * 1.3 + 3.0) - 0.5) * 0.16;
	if (COLOR.r < 0.999 && shore < 0.42) {
		discard;
	}
	float molten = COLOR.r >= 0.999 ? 1.0 : smoothstep(0.46, 0.8, shore);
	// It breathes a little, each place in its own time.
	float pulse = 0.88 + 0.12 * noise(vec2(TIME * 0.35 + plates * 3.0, p.x * 0.07 + p.y * 0.05));
	vec3 body = mix(srgb_in(crust.rgb), srgb_in(glow.rgb), (0.22 + 0.6 * smoothstep(0.25, 0.8, plates)) * molten);
	// No second, finer set of cracks: they came out as thin contour lines inside the bright ones.
	vec3 c = mix(body, srgb_in(hot.rgb), clamp(crack, 0.0, 1.0) * molten * (0.55 + 0.45 * molten));
	ALBEDO = to_output(c * pulse);
}
