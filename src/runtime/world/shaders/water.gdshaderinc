// Moving water, shared by the ground (terrain.gdshader) and the surface over the bottom of the water
// (water_surface.gdshader): ripples with their slopes, for a normal the sun can glint on, carried
// downstream by a flow map so they run on for ever without stretching.

// A hash of whole numbers, as the road's: the map positions run into the thousands, where a sine
// hash loses its fractions and repeats in blocks.
#include "res://src/runtime/world/shaders/hash_noise.gdshaderinc"
// Value noise with its slope, on the hash above: x the value, y and z how it rises east and south.
vec3 noise_d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	vec2 du = 6.0 * f * (1.0 - f);
	ivec2 c = ivec2(i);
	float a = cell_hash(c);
	float b = cell_hash(c + ivec2(1, 0));
	float d = cell_hash(c + ivec2(0, 1));
	float e = cell_hash(c + ivec2(1, 1));
	float k1 = b - a;
	float k2 = d - a;
	float k4 = a - b - d + e;
	return vec3(a + k1 * u.x + k2 * u.y + k4 * u.x * u.y, du.x * (k1 + k4 * u.y), du.y * (k2 + k4 * u.x));
}
// Ripples: three octaves of it, their slopes summed for the surface's normal.
vec3 ripples(vec2 p) {
	vec3 a = noise_d(p);
	vec3 b = noise_d(p * 2.13 + vec2(7.1, 3.3));
	vec3 c = noise_d(p * 4.37 + vec2(1.7, 9.2));
	return vec3(a.x * 0.55 + b.x * 0.3 + c.x * 0.15, a.yz * 0.55 + b.yz * (0.3 * 2.13) + c.yz * (0.15 * 4.37));
}
// Ripples carried along by the water: two copies, each moved downstream over a cycle and started
// again while the other shows, so that they run on for ever without stretching -- a flow map. x the
// pattern and yz its slope, at `scale` ripples to a unit.
vec3 flowing(vec2 p, vec2 flow, float scale, float cycle, float time) {
	float t0 = fract(time / cycle);
	float t1 = fract(time / cycle + 0.5);
	vec3 a = ripples((p - flow * t0 * cycle) * scale);
	vec3 b = ripples((p - flow * t1 * cycle) * scale + vec2(19.7, 7.3));
	vec3 r = mix(a, b, abs(0.5 - t0) * 2.0);
	return vec3(r.x, r.yz * scale);
}

// The colour of the foam on the sea's crests (sRGB): pale, never white; a breath of the sea's blue in it (FEAT.54), so
// it reads as foam on that water, not as grey paint.
const vec3 SEA_CAP = vec3(0.56, 0.61, 0.64);
// How strong the waves are (sea_waves()'s `strength`): calm on a room of the sea, which can be entered; strong on the
// deep sea where no room stands (FEAT.54, the user: "deep blue water ... with strong waves"), so the two read apart.
const float SEA_CALM = 0.0;
const float SEA_STRONG = 1.0;

// One train of the sea's swell (sea_waves()), as a Gerstner wave: the water's particles run round in circles, so the
// crests gather sharp and the troughs lie broad and flat. `head` its heading (a unit vector in x east, z south), `len`
// units from crest to crest, `height` its share of the whole. Returns x its phase, y how far (units) it carries the
// water along its heading at the top of its circle, so the caller can find where the water at a point started.
// The method is the textbook one (Tessendorf; GPU Gems 1, ch. 1); Ocean3D Lite (MIT, Godot Asset Store) was the store
// reference for it, no code taken from it.
float sea_phase(vec2 xz, float time, vec2 head, float len, float warp, float pace) {
	float k = 6.2831853 / len;
	// Deep water: speed sqrt(g * L / 2 pi), times `pace` (a calm sea's a fifth of it).
	float speed = sqrt(9.8 * len / 6.2831853) * pace;
	return k * (dot(head, xz) - speed * time) + warp;
}

// The sea's waves (TODO 5.13, the user, 2026-10-16: "the gulf improvements ... shader for the waves"), read at the
// world position, so that a room's sea (terrain_body.gdshaderinc) and the world's (world_terrain.gdshader) run on as
// one water across an open side. Long low swells come in from the open sea in the west, three Gerstner trains a little
// apart in heading and length (FEAT.376), their crests broken by a slow warp so they never stand as ruled lines;
// deep-water pace (sqrt of the length), slowed to a calm sea's. A Gerstner sea moves its water sideways too: the colour
// at a point is that of the water which the trains carried there, found by one step back along their pull, so the
// crests read narrow and sharp, the troughs wide. Its caps come where the trains crowd the water together (the
// Jacobian of that pull falls), which is on the sharpest crests, not wherever the height is greatest.
// Muted: the shade moves the light by a few hundredths, the caps are a little pale foam on the highest crests only.
// Colour only, no normal: both seas are lit on the level, and the sheets have too few vertices to be moved.
// `xz`: the world's x east and z south, in units (16 a cell); `time`: seconds; `strength` SEA_CALM (a room of the sea)
// to SEA_STRONG (the deep sea where no room stands: longer, faster, steeper swells, their light moved three times as
// much, caps on more of the crests and more of each, FEAT.54).
// Returns x the shade (calm about 0.95 to 1.05, strong about 0.85 to 1.15: crests catch the north-west light, troughs
// drop out of it), y how much of the cap colour to lay (0 to 0.45 calm, to 0.7 strong):
// colour = mix(colour * x, SEA_CAP, y).
vec2 sea_waves(vec2 xz, float time, float strength) {
	// The slow warp of the crests, a few units either way, which itself drifts.
	float warp = (noise_d(xz * 0.021 + vec2(time * 0.004, 0.0)).x - 0.5) * 5.0;
	float pace = mix(0.2, 0.38, strength);
	float stretch = mix(1.0, 1.6, strength);
	vec2 head_a = vec2(0.992, 0.124);
	vec2 head_b = vec2(0.928, -0.371);
	vec2 head_c = vec2(0.857, 0.514);
	vec3 len = vec3(11.0, 6.5, 3.9) * stretch;
	vec3 share = vec3(0.55, 0.3, 0.15);
	vec3 warps = vec3(1.0, 1.4, 1.8) * warp;
	// Steepness (k * amplitude) of the whole and how sharp the crests gather (Q): a calm sea's low and rounded, the deep
	// sea's steeper and sharper; Q * steep stays under 1, so the water never folds over itself.
	float steep = mix(0.5, 0.9, strength);
	float choppy = mix(0.45, 0.8, strength);
	vec3 kA = share * steep;
	// Each train carries the water Q * A along its heading at the top of its circle (A = kA / k = kA * len / 2 pi).
	vec3 carry = choppy * kA * len / 6.2831853;
	// One step back along the pull, from the point to where its water started.
	vec2 from = xz;
	from -= head_a * carry.x * cos(sea_phase(xz, time, head_a, len.x, warps.x, pace));
	from -= head_b * carry.y * cos(sea_phase(xz, time, head_b, len.y, warps.y, pace));
	from -= head_c * carry.z * cos(sea_phase(xz, time, head_c, len.z, warps.z, pace));
	vec3 phase = vec3(sea_phase(from, time, head_a, len.x, warps.x, pace), sea_phase(from, time, head_b, len.y, warps.y, pace),
		sea_phase(from, time, head_c, len.z, warps.z, pace));
	vec3 rise = sin(phase);
	vec3 fall = cos(phase);
	// The height as a share (-1 to 1) and how the water is crowded: 1 on still water, lower where crests gather.
	float height = dot(share, rise);
	float crowd = 1.0 - choppy * dot(kA, rise);
	// The slope per unit, sharpened where the water crowds (a Gerstner crest is steeper than a sine's), as a share of the
	// whole; a stretched swell is scaled back to the same steepness.
	vec3 k = 6.2831853 / len;
	vec2 slope = (head_a * (share.x * k.x * fall.x) + head_b * (share.y * k.y * fall.y) + head_c * (share.z * k.z * fall.z))
		/ max(crowd, 0.3);
	// The light comes from the north-west (slope_light.gdshaderinc): a face turned to it rises towards the south-east
	// (+x, +z).
	float lit = dot(slope, vec2(0.7071, 0.7071)) * stretch;
	float shade = 1.0 + clamp(lit, -1.0, 1.0) * mix(0.045, 0.12, strength) + height * mix(0.02, 0.05, strength);
	// Caps where the crests crowd the water most, in patches that come and go: on a calm sea the top fifth of the
	// highest crests, on the deep sea more of them (the thresholds are those of the old height test, 0.78 to 0.98 of the
	// whole calm and 0.55 to 0.98 strong, turned into the crowding they give).
	float patches = noise_d(xz * 0.09 + vec2(0.0, time * 0.02)).x;
	float tight = 1.0 - choppy * steep * 0.98;
	float loose = 1.0 - choppy * steep * mix(0.78, 0.55, strength);
	float caps = (1.0 - smoothstep(tight, loose, crowd)) * smoothstep(mix(0.45, 0.25, strength), 0.8, patches);
	return vec2(shade, caps * mix(0.45, 0.7, strength));
}

// Where the sea meets the shore (FEAT.376): how much surf to lay at a point `edge` from 0 (the open water) to 1 (the
// water's edge), at the world position `xz`, as the swell runs in: a broken line of pale foam that comes up the shore
// on each swell and draws back, never a ring all round. `strength` as sea_waves()'s. 0 to about 0.6.
float sea_surf(vec2 xz, float edge, float time, float strength) {
	float pace = mix(0.2, 0.38, strength);
	float stretch = mix(1.0, 1.6, strength);
	float wave = sin(sea_phase(xz, time, vec2(0.992, 0.124), 11.0 * stretch, 0.0, pace));
	float run_up = edge + wave * 0.15 - 0.4;
	float broken = noise_d(xz * 0.35 + vec2(time * 0.05, 0.0)).x * 0.65 + noise_d(xz * 1.1 - vec2(0.0, time * 0.07)).x * 0.35;
	return smoothstep(0.0, 0.2, run_up) * (1.0 - smoothstep(0.4, 0.6, run_up)) * smoothstep(0.34, 0.6, broken) * mix(0.5, 0.65, strength);
}

// The flow across a room at `local` (the room's own units, -8 to 8 either way), from the four corners' flow: `north_corners` the
// north-west's xy and the north-east's zw, `south_corners` the south's (a room's flow_north and flow_south uniforms). The rooms
// round a corner share its flow, so the ripples run on across the sides (the ground's terrain_body and the water over a bottom's
// water_surface both use it; it was copied into each).
vec2 water_flow_at(vec2 local, vec4 north_corners, vec4 south_corners) {
	vec2 t = clamp((local + 8.0) / 16.0, vec2(0.0), vec2(1.0));
	vec2 north = mix(north_corners.xy, north_corners.zw, t.x);
	vec2 south = mix(south_corners.xy, south_corners.zw, t.x);
	return mix(north, south, t.y);
}

// The world's noise texture (WorldTerrain hands it once; project.godot) at `uv`, tiled: a global sampler takes no repeat hint, so it
// is wrapped by hand, with the unwrapped coordinates' derivatives so the mipmap does not jump where it wraps. The sea's mottle and
// grain read it (terrain_body's sea rooms, the sea round an instance, the water over a bottom).
global uniform sampler2D sea_noise;
vec4 sea_noise_at(vec2 uv) {
	return textureGrad(sea_noise, fract(uv), dFdx(uv), dFdy(uv));
}
