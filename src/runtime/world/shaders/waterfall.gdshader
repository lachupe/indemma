// A waterfall's falling sheet (TODO Y.15; src/runtime/world/waterfalls.gd and src/runtime/world/water_reaches.gd build the mesh). The water's own
// colour, the room's tint darkened as terrain_body darkens deep water, comes in the vertex colour (sRGB, as vertex colours arrive).
// The waterfall rework (MAPEDIT.108, the user: "getting rid of squares look and special effects for falling, moving and crashing
// water"), so that it reads as water falling, not as a grey panel:
//   - the lip: the first LIP units a thicker, glassier band, the water still whole as it rolls over the edge, a pale glint at its crest
//     (the reaches' curtains begin a tongue back over the upper water, water_reaches.gd ROLL_BACK, so the band lies over the edge);
//   - the body: streaks of white water in columns, running down ever faster as the water falls (gravity: how far fallen goes as the
//     square of the time), at two scales, the columns wandering a little so none is a ruled line; the light catches their ridges;
//   - the edges: broken and lighter, the water torn into strands and spray where it thins, each side on its own;
//   - the foot: breaking up into white water and fading into the crash (shaders/water_crash.gdshader) where the sheet goes on into the
//     pool.
// Muted (the earthy look): the white water a grey, never pure white.
//   UV   across the sheet from its middle and how far fallen from the lip, in units;
//   UV2  the sheet's half width at that row and how far it falls in all, in units.
// Lit, so that it darkens with the night as the water does; no depth write, no shadow.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform vec4 foam : source_color = vec4(0.64, 0.68, 0.68, 1.0);
// How fast the water leaves the lip (units a second) and how fast it gains (units a second for each unit fallen, as a square root):
// a long fall's foot runs faster than its lip. How much of the sheet shows at its thickest.
uniform float speed = 3.4;
uniform float opacity = 0.92;
// How far down from the lip the whole, glassy band reaches (units).
uniform float lip_band = 0.9;

// The lattice's corners hashed as whole numbers (terrain_body.gdshaderinc's cell_hash()): no sine hash (docs/agent-workflow.md "Machine, data and art operations").
#include "res://src/runtime/world/shaders/hash_noise.gdshaderinc"

float noise(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell_hash(i), cell_hash(i + ivec2(1, 0)), f.x), mix(cell_hash(i + ivec2(0, 1)), cell_hash(i + ivec2(1, 1)), f.x), f.y);
}

void fragment() {
	float across = UV.x;
	float fallen = max(UV.y, 0.0);
	float half_width = max(UV2.x, 0.05);
	float drop = max(UV2.y, 0.1);
	// Where along the fall the water now is, in units "travelled": it leaves the lip at `speed` and gains as it falls, so the streaks
	// stretch and run faster down the sheet (v = sqrt(v0^2 + 2 g h): the distance's own measure is sqrt(fallen)).
	float travelled = sqrt(fallen * 9.0 + 1.0) * 2.0;
	float t = TIME * speed * 0.5;
	// The columns wander a little across as they fall, so no streak is ruled.
	float lane = across + (noise(vec2(fallen * 0.35, across * 0.4 + 5.0)) - 0.5) * 0.8;
	float s1 = noise(vec2(lane * 1.6, (travelled - t) * 0.9));
	float s2 = noise(vec2(lane * 4.1 + 7.0, (travelled - t * 1.3) * 1.9));
	float s3 = noise(vec2(lane * 9.0 + 3.0, (travelled - t * 1.6) * 3.1));
	float streak = s1 * 0.55 + s2 * 0.3 + s3 * 0.15;
	// The edges, broken: torn by noise that runs down with the water, each side on its own, deeper as the sheet falls and thins.
	float side = across > 0.0 ? 1.0 : 0.0;
	float torn = noise(vec2((travelled - t) * 1.2, side * 17.0 + 3.0)) * 0.6 + noise(vec2((travelled - t) * 3.3, side * 29.0 + 7.0)) * 0.4;
	float fell = smoothstep(0.0, drop, fallen);
	// A tall fall (from 3 units, all of it from 10) is whiter and lighter (the user on the trial's 8196: "the water is barely visible").
	float tall = smoothstep(3.0, 10.0, drop);
	float edge = half_width * (0.82 - 0.22 * fell + 0.18 * torn);
	float inside = abs(across) / max(edge, 0.05);
	float body = 1.0 - smoothstep(0.7, 1.0, inside);
	// Strands at the edge: where the water thins it breaks into threads (the fine streaks) with spray between them.
	float rim = smoothstep(0.55, 1.0, inside);
	float strands = smoothstep(0.35, 0.75, s3 * 0.6 + s2 * 0.4);
	body *= mix(1.0, strands, rim * 0.8);
	// The lip: whole and glassy, its crest catching a pale glint, the streaks only starting under it.
	// (a low fall's band is shorter: a quarter of its drop at the most, so that most of a 1.6 step is white water, not glass)
	float lip_zone = 1.0 - smoothstep(0.0, min(lip_band, drop * 0.25), fallen);
	float crest = 1.0 - smoothstep(0.0, 0.25, abs(fallen - 0.12));
	// White water: more of it as the water falls and breaks up, at the lighter edges and at the foot; little at the lip.
	float white = smoothstep(0.42 - 0.08 * tall, 0.78, streak) * (0.35 + 0.65 * fell) * (1.0 - 0.75 * lip_zone);
	white = max(white, rim * 0.55);
	float foot_zone = smoothstep(drop - min(1.6, drop * 0.5), drop - 0.1, fallen);
	white = max(white, foot_zone * (0.5 + 0.5 * streak));
	// Falling water is aerated: lighter than the river it leaves, a little of the foam's grey in all of it under the lip; a tall fall the
	// more, its body half the foam's grey from 10 units.
	vec3 water = mix(COLOR.rgb, srgb_in(foam.rgb), 0.3 + 0.2 * tall - 0.12 * lip_zone);
	vec3 c = mix(water, srgb_in(foam.rgb), clamp(white, 0.0, 1.0) * 0.8);
	c = mix(c, srgb_in(foam.rgb), crest * 0.35);
	// The streaks' ridges catch the light on one flank and fall into shade on the other (the slope of the coarse streaks across).
	float ds = noise(vec2(lane * 1.6 + 0.15, (travelled - t) * 0.9)) - s1;
	c *= 0.94 + clamp(ds * 1.2, -0.1, 0.1) * (1.0 - lip_zone);
	// In over the lip, its top edge torn by noise along it (no ruled line where the sheet begins, however the mesh starts); out into
	// the crash at the foot, broken.
	float tear = noise(vec2(across * 0.9 + 13.0, 2.0)) * 0.45 + noise(vec2(across * 2.7 + 5.0, 9.0)) * 0.2;
	float lip = smoothstep(0.0, 0.3, fallen - tear);
	// (a low fall fades over less of itself, so that a 1.6 step still shows its curtain)
	float foot_run = min(0.8, drop * 0.3);
	float foot = 1.0 - smoothstep(drop - foot_run - 0.4 * streak * min(drop * 0.5, 1.0), drop + 0.1, fallen);
	float thick = mix(0.75 + 0.25 * streak, 0.85, lip_zone);
	ALBEDO = to_output(c);
	ROUGHNESS = mix(0.5, 0.3, lip_zone);
	SPECULAR = mix(0.3, 0.45, lip_zone);
	ALPHA = clamp(opacity * COLOR.a * body * lip * foot * thick, 0.0, 1.0);
}
