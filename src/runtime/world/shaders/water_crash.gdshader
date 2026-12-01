// The crashing water at a fall's foot (the waterfall rework, MAPEDIT.108; the user: "special effects for falling, moving and
// crashing water"): one shader for both of its pieces, built by src/runtime/world/water_crash.gd into the falls' own meshes (WaterReaches'
// chunks, the Waterfalls node), no particles:
//   - the foam: a flat ring on the pool under the fall, white water churning where the curtain strikes and breaking up into
//     drifting flecks as it spreads, carried outward;
//   - the mist: soft puffs standing up from the foot, each faced to the camera, swelling and rising over its life and fading in and
//     out again, so that together they roll on for ever; a big fall's one wide cloud over its pool.
// Muted (the earthy look): a pale grey, never pure white; lit, so it darkens with the night as the water does; no depth write.
//   UV2.x   0 the foam (VERTEX its corners on the water, UV their offset from its middle in units: along, out), 1 a puff (VERTEX
//           its middle, UV its corner's offset in units: right, up)
//   UV2.y   a puff's rise over its life, in units
//   COLOR   rg the corner in the piece, 0 to 1 either way; b a seed, 0 to 1; a how strong the fall is (its drop and width)
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform vec4 foam : source_color = vec4(0.66, 0.69, 0.68, 1.0);
uniform vec4 mist : source_color = vec4(0.72, 0.75, 0.76, 1.0);
// The most the foam and a puff show, and how fast the foam spreads (units of the ring a second).
uniform float foam_opacity = 0.85;
uniform float mist_opacity = 0.32;
uniform float spread = 0.22;

varying vec2 corner;
varying float seed;
varying float strength;
varying float puff;
varying float life;

// The lattice's corners hashed as whole numbers (as waterfall.gdshader's): no sine hash (docs/agent-workflow.md "Machine, data and art operations").
#include "res://src/runtime/world/shaders/hash_noise.gdshaderinc"

float crash_noise(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell_hash(i), cell_hash(i + ivec2(1, 0)), f.x), mix(cell_hash(i + ivec2(0, 1)), cell_hash(i + ivec2(1, 1)), f.x), f.y);
}

void vertex() {
	corner = COLOR.rg * 2.0 - 1.0;
	seed = COLOR.b;
	strength = COLOR.a;
	puff = UV2.x;
	life = fract(TIME * (0.16 + 0.08 * seed) + seed * 7.0);
	if (puff > 0.5) {
		// Faced to the camera: its corners along the view's right and up, swelling as it rises.
		vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
		vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
		float swell = 0.65 + 0.55 * life;
		VERTEX += (right * UV.x + up * UV.y) * swell + vec3(0.0, UV2.y * life, 0.0);
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float r = length(corner);
	float alpha;
	vec3 colour;
	if (puff > 0.5) {
		// A soft round puff, its outline eaten by noise that rolls up through it; in and out over its life; thinned close to the eye.
		float n = crash_noise(corner * 1.8 + vec2(seed * 31.0, -TIME * 0.35 - seed * 5.0)) * 0.6
			+ crash_noise(corner * 3.7 + vec2(seed * 17.0, -TIME * 0.6)) * 0.4;
		// Wider than high, its outline eaten deep by the noise: a drift of mist, not a ball.
		float r_flat = length(corner * vec2(0.8, 1.25));
		float body = 1.0 - smoothstep(0.05 + 0.55 * n, 1.0, r_flat);
		float fade = smoothstep(0.0, 0.25, life) * (1.0 - smoothstep(0.55, 1.0, life));
		float near = smoothstep(1.5, 6.0, length(VERTEX));
		alpha = body * fade * near * strength * mist_opacity * (0.55 + 0.45 * n);
		colour = srgb_in(mist.rgb);
	} else {
		// The foam ring, carried outward: two copies of its flecks, each moved out over a cycle and started again while the other
		// shows (a flow map, as water.gdshaderinc's flowing()), so it spreads for ever without stretching.
		vec2 away = r > 0.001 ? corner / r : vec2(0.0);
		float cycle = 2.4;
		float t0 = fract(TIME / cycle + seed);
		float t1 = fract(TIME / cycle + seed + 0.5);
		// In units across the water (UV: the corner's offset from the ring's middle), so a big ring has more flecks, not larger ones.
		vec2 p = UV * 1.4 + vec2(seed * 23.0, seed * 11.0);
		float a = crash_noise(p - away * t0 * cycle * spread * 4.5) * 0.65 + crash_noise((p - away * t0 * cycle * spread * 4.5) * 2.3) * 0.35;
		float b = crash_noise(p + vec2(9.3, 4.1) - away * t1 * cycle * spread * 4.5) * 0.65
			+ crash_noise((p + vec2(9.3, 4.1) - away * t1 * cycle * spread * 4.5) * 2.3) * 0.35;
		float flecks = mix(a, b, abs(0.5 - t0) * 2.0);
		// White water where the curtain strikes (the ring's middle), flecks breaking up as it spreads, nothing at its rim.
		float churn = 1.0 - smoothstep(0.0, 0.5, r);
		float spreadout = 1.0 - smoothstep(0.45 + 0.25 * flecks, 1.0, r);
		float broken = smoothstep(0.42 - 0.25 * churn, 0.72, flecks);
		alpha = clamp(max(churn * (0.6 + 0.4 * flecks), broken * spreadout), 0.0, 1.0) * foam_opacity * mix(0.55, 1.0, strength);
		colour = srgb_in(foam.rgb) * (0.92 + 0.08 * flecks);
	}
	ALBEDO = to_output(colour);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
