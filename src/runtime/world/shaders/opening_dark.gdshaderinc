// The dark of an opening (FIX.715; the user, 2026-11-29: "the black oval/circle/square marking the exit must fit the opening, and should NOT
// be plain black: some colour variation, some depth"). Shared by every drawer of a way in through opening_dark.gdshader: a cave mouth's
// arch, a door's recess, a burrow's or a hollow's hole, the bottom of a shaft. Grown out of the cave mouth's own dark (FEAT.224): near the opening's rim a haze of the rock round it, deepening to near black toward the middle and further in; a little
// noise so it reads as rock going back into the dark, not a fill.
//
// opening_dark_colour(edge, depth, p, tint, path, deep, haze): `edge` 0 in the opening's middle, 1 on its rim; `depth` 0 at its mouth,
// 1 at its back; `p` a position on the opening in units (the noise's); `tint` the rock round it. `deep` and `haze` are the dark's own
// colours, never numbers of this file: CaveLight.OPENING_DEEP and OPENING_HAZE (FIX.796), set by OpeningDark. All as authored (sRGB).
// An albedo: the shader is lit, so it darkens with the night as the rock round it does and never glows.

float opening_dark_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float opening_dark_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(opening_dark_hash(i), opening_dark_hash(i + vec2(1.0, 0.0)), u.x),
		mix(opening_dark_hash(i + vec2(0.0, 1.0)), opening_dark_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// The deep's colour (FIX.715 follow-up, the user 2026-11-30: "a little bit more mixed colour, like shades in the darkness"): neutral near
// black, never blue (the night's 518 read as a dark-blue slab), mottled by two slow noises between the rock's own hue and an umber, with
// soft lighter lumps -- rock shapes in the dark -- that fade with `depth`.
vec3 opening_deep_colour(float depth, vec2 p, vec3 tint, vec3 umber) {
	float n = opening_dark_noise(p * 1.4) * 0.6 + opening_dark_noise(p * 4.3 + 17.0) * 0.4;
	float hue = opening_dark_noise(p * 0.55 + 41.0);
	float lumps = smoothstep(0.55, 0.85, opening_dark_noise(p * 0.9 + vec2(7.0, 3.0))) * (1.0 - 0.6 * depth);
	vec3 base = mix(umber, tint * 0.24, hue) * (0.5 + 1.3 * n * n);
	return base + tint * 0.16 * lumps;
}

// A shaft's wall seen from over its mouth: the stone round it at the lip (`depth` 0), going down into the opening's dark (1), in faint
// courses as the wall recedes (the way going deeper).
vec3 opening_shaft_colour(float depth, vec2 p, vec3 tint, vec3 deep) {
	float n = opening_dark_noise(p * 1.4) * 0.6 + opening_dark_noise(p * 4.3 + 17.0) * 0.4;
	float fall = smoothstep(0.0, 0.55 + 0.15 * n, depth);
	float courses = 0.5 + 0.5 * sin(depth * 22.0 + n * 3.0);
	vec3 wall = tint * (0.75 + 0.25 * n) * (1.0 - 0.12 * courses);
	return mix(wall, opening_deep_colour(depth, p, tint, deep), fall);
}

vec3 opening_coursed_colour(float depth, float joint, vec2 p, vec3 tint, vec3 deep) {
	float n = opening_dark_noise(p * 1.4) * 0.6 + opening_dark_noise(p * 4.3 + 17.0) * 0.4;
	vec3 wall = tint * (0.8 + 0.3 * n) * (1.0 - 0.45 * joint);
	return mix(wall, opening_deep_colour(depth, p, tint, deep), smoothstep(0.05, 0.7, depth));
}

// `path` 0..1: how much of a floor going in shows here (the shader works it out from the opening's own UV: a wedge from the sill
// narrowing to where the way vanishes), or 0 where the opening has no floor to show (a hole, a pit, a fan).
vec3 opening_dark_colour(float edge, float depth, vec2 p, vec3 tint, float path, vec3 deep_colour, vec3 haze_colour) {
	float n = opening_dark_noise(p * 1.4) * 0.6 + opening_dark_noise(p * 4.3 + 17.0) * 0.4;
	// the rim's haze, a narrow band wandering with the noise (rough rock, not a ring), fading with depth
	// (colours in sRGB, as authored: to_output() turns them linear; a haze much under the rock's own reads as black once lit)
	float rim = smoothstep(0.3 + 0.2 * n, 1.0, edge) * (1.0 - 0.6 * smoothstep(0.0, 1.0, depth));
	float light = clamp(rim * (0.75 + 0.25 * n), 0.0, 1.0);
	vec3 rock = tint * 0.85;
	vec3 haze = mix(rock, haze_colour, 0.3);
	vec3 deep = opening_deep_colour(depth, p, rock, deep_colour);
	// the floor going in: the rock's colour, dim, mottled, never as light as the rim
	vec3 floor_in = mix(deep, rock * (0.42 + 0.16 * n), clamp(path, 0.0, 1.0) * 0.9);
	vec3 inside = mix(floor_in, haze, light);
	// the border (the user, 2026-11-30: "very, very sharp ... should be soft, following the lines of the surrounding stone"): the outer band
	// turns into the stone round it along a ragged line -- coarse lumps and fine chips, like broken rock -- so no straight cut shows
	float ragged = opening_dark_noise(p * 0.8 + 3.0) * 0.6 + opening_dark_noise(p * 3.1 + 11.0) * 0.3 + opening_dark_noise(p * 9.0) * 0.1;
	float stone = smoothstep(0.62 + 0.3 * ragged, 0.97 + 0.03 * ragged, edge);
	vec3 rim_stone = tint * (0.7 + 0.35 * n) * mix(0.8, 1.0, ragged);
	return mix(inside, rim_stone, stone);
}
