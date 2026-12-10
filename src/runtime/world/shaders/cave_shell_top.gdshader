shader_type spatial;
render_mode cull_back, diffuse_burley;

// The cave shell's top from above (FEAT.212 POC): rock_mass.gdshader, with what stands between the camera and the figure left out.
// The rock of a cave seen from outside (RockMass, FEAT.92): the palette shader's colours -- the rock's and the turf's,
// in its vertex colours -- with the grain of the land's own mountain rock (ambientCG Rock030, the store's mountain pack,
// assets/mountain/README.md) laid over them three ways (triplanar, so a steep face is not smeared), as light and dark
// about the picture's mean, and its normal map lighting the faces. Smooth vertex colour alone read as a pale lid beside
// the textured cliffs of the land (the user, 2026-10-23: "pale grey-white rock lids"). Without the pack
// (`rock_textured` false) it is the palette shader. ALPHA is left alone, as there.
// FEAT.453: the shell's surfaces. Each point weighs the layers of two texture arrays (stone_maps, stone_normals: a slice a surface, in the
// order of the file's "layers", CaveShellDraw.stone_arrays()), so one hollow shows rock, ice and hewn stone side by side, the two that weigh
// most read at each fragment and met by their heights: one fills the other's hollows rather than fading into it. Over them the words' wet
// and moss (surface_overlays).

#define PALETTE_SURFACES
#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"
#include "res://src/runtime/world/shaders/shell_cells.gdshaderinc"
#include "res://src/runtime/world/shaders/rock_parallax.gdshaderinc"

// Graphics > Fine ground switches the rock's parallax with the streets'.
global uniform bool ground_fine;
// How deep the picture's hollows lie, in units.
const float ROCK_RELIEF = 0.62;
// How dark the deepest of the hollows the parallax opens stand, near the camera.
const float ROCK_HOLLOW = 0.68;
// And how light its crests, so that the rock keeps its brightness on the whole.
const float ROCK_CREST = 1.14;

uniform bool rock_textured = false;
// A slice a surface: rgb its colour as authored (sRGB), a its height (the land's rock first: WorldTerrain's ms_rock_map; RockMass.STONE_MAPS).
uniform sampler2DArray stone_maps : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
// Each surface's normal in rg (x and y), z rebuilt.
uniform sampler2DArray stone_normals : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
// Over how much of a picture's height two surfaces meet: the higher wins, softly.
const float STONE_MEET = 0.18;
// Wet rock: how much darker, and how glossy (ROUGHNESS) at its wettest.
const float WET_DARK = 0.72;
const float WET_ROUGH = 0.38;
// Moss: its colour (linear), on faces turned up and in the picture's hollows.
const vec3 MOSS = vec3(0.075, 0.105, 0.035);
// Step 6 (the user, 2026-12-01: "moss, fungus etc, may be some stain and dirt on the floors"), all linear and broken by the world's noise
// (STAIN_SCALE), never even as paint. Organic: slime dark and a little glossy, fungus pale in its clumps. Mineral: a pale crust, run
// down the walls in streaks. Dirt: the floor's grime, gathered in the picture's hollows, rougher and flatter.
const vec3 SLIME = vec3(0.030, 0.036, 0.016);
const vec3 FUNGUS = vec3(0.30, 0.25, 0.17);
const vec3 CRUST = vec3(0.42, 0.40, 0.35);
const vec3 DIRT = vec3(0.075, 0.058, 0.040);
const float STAIN_SCALE = 0.9;

// How many world units one picture covers: the land's MS_ROCK_TILE (a room is 16).
const float ROCK_TILE = 13.0;
// How much of the picture's light and dark the rock takes, and how dark the whole stands against its vertex colour:
// the land's rock faces are darker than a flat colour lit full on.
const float ROCK_GRAIN = 0.9;
const float ROCK_TONE = 0.8;
const float ROCK_BUMP = 0.8;
// Each surface's own share of ROCK_RELIEF (and of ROCK_BUMP) and of ROCK_GRAIN, by slice (CaveShellDraw.CAVE_STONE_LAYERS: rock, ice, hewn,
// earth, mud, wood, bark, web): the land's rock's height steepness and light-and-dark over the surface's own, so a steep or contrasty picture does not smear
// in the relief march or stand out in stripes (FIX.777: Ice001's height is three times the rock's steepness, its grain 2.7 times its
// contrast). Measured by tools/pack_cave_stone.py --measure.
const float STONE_RELIEF[8] = {1.0, 0.34, 0.98, 0.62, 1.0, 0.27, 0.14, 0.05};
const float STONE_GRAIN[8] = {1.0, 0.37, 0.94, 1.0, 1.0, 0.95, 0.41, 0.63};

// FEAT.453 step 7: a tree's surfaces (wood, bark, web) are not the land's rock in another grain: they take their picture's own colour,
// darkened by this much (Mirkwood's "blackened oak"; 0: the surface is the vertex colour's rock, lit and shaded by its picture).
const float STONE_OWN[8] = {0.0, 0.0, 0.0, 0.0, 0.0, 0.55, 0.5, 0.9};

float stone_own(float layer) {
	return STONE_OWN[clamp(int(layer), 0, 7)];
}

float stone_relief(float layer) {
	return STONE_RELIEF[clamp(int(layer), 0, 7)];
}

float stone_grain(float layer) {
	return STONE_GRAIN[clamp(int(layer), 0, 7)];
}

vec3 triplanar_weights(vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	return w / max(w.x + w.y + w.z, 0.0001);
}

// The two layers that weigh most at a fragment (surface_weights_*), as (first, second, its weight, the second's).
vec4 top_two() {
	float w[12] = {surface_weights_0.x, surface_weights_0.y, surface_weights_0.z, surface_weights_0.w, surface_weights_1.x, surface_weights_1.y,
		surface_weights_1.z, surface_weights_1.w, surface_weights_2.x, surface_weights_2.y, surface_weights_2.z, surface_weights_2.w};
	int a = 0;
	for (int i = 1; i < 12; i++) {
		if (w[i] > w[a]) {
			a = i;
		}
	}
	int b = a == 0 ? 1 : 0;
	for (int i = 0; i < 12; i++) {
		if (i != a && w[i] > w[b]) {
			b = i;
		}
	}
	return vec4(float(a), float(b), w[a], w[b]);
}

// A surface's colour and height at a world point, three ways (the plain projection of the shell).
vec4 stone_read(vec3 q, vec3 w, float layer) {
	return texture(stone_maps, vec3(q.zy / ROCK_TILE, layer)) * w.x + texture(stone_maps, vec3(q.xz / ROCK_TILE, layer)) * w.y
		+ texture(stone_maps, vec3(q.xy / ROCK_TILE, layer)) * w.z;
}

// A surface's tilt off the face, in world axes.
vec3 stone_tilt(vec3 q, vec3 w, float layer) {
	vec2 nx = texture(stone_normals, vec3(q.zy / ROCK_TILE, layer)).rg * 2.0 - 1.0;
	vec2 ny = texture(stone_normals, vec3(q.xz / ROCK_TILE, layer)).rg * 2.0 - 1.0;
	vec2 nz = texture(stone_normals, vec3(q.xy / ROCK_TILE, layer)).rg * 2.0 - 1.0;
	return vec3(0.0, nx.y, nx.x) * w.x + vec3(ny.x, 0.0, ny.y) * w.y + vec3(nz.x, nz.y, 0.0) * w.z;
}

uniform vec3 cut_focus = vec3(0.0);
uniform float cut_radius = 0.0;
// The floor's holes where a way goes down, in the world: (min x, min z, max x, max z) each.
uniform vec4 floor_holes[16];
uniform int floor_hole_count = 0;
// Where a found secret's own patch (CaveSecretDraw) stands in for the rock: the same four numbers. The patch itself is `uncut`.
uniform vec4 secret_cuts[24];
uniform int secret_cut_count = 0;
instance uniform float uncut = 0.0;

bool cut_away(vec3 world, vec3 eye, vec2 pixel) {
	vec3 line = cut_focus - eye;
	float len = length(line);
	if (cut_radius <= 0.0 || len < 5.0) {
		return false;	// first person: nothing to clear
	}
	float along = dot(world - eye, line) / len;
	if (along <= 0.0 || along >= len) {
		return false;
	}
	float reach = cut_radius * (0.2 + 0.8 * along / len);
	float off = length(world - (eye + line * (along / len)));
	float amount = 1.0 - smoothstep(0.72 * reach, reach, off);
	ivec2 p = ivec2(mod(pixel, 4.0));
	int pattern[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return amount > (float(pattern[p.x + p.y * 4]) + 0.5) / 16.0;
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 face = cover_face(world, INV_VIEW_MATRIX[3].xyz);
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	if (cut_away(world, eye, FRAGCOORD.xy)) {
		discard;
	}
	if (shell_cell_hidden(world - MODEL_MATRIX[3].xyz)) {
		discard;	// Discovery mode: a room not drawn
	}
	for (int i = 0; i < floor_hole_count; i++) {
		if (world.x > floor_holes[i].x && world.z > floor_holes[i].y && world.x < floor_holes[i].z && world.z < floor_holes[i].w) {
			discard;
		}
	}
	if (uncut < 0.5) {
		for (int i = 0; i < secret_cut_count; i++) {
			if (world.x > secret_cuts[i].x && world.z > secret_cuts[i].y && world.x < secret_cuts[i].z && world.z < secret_cuts[i].w) {
				discard;
			}
		}
	}
	vec3 albedo = palette_albedo(UV).rgb;
	float wet = surface_overlays.x;
	if (rock_textured) {
		// palette.gdshaderinc has the vertex stage: the point and its normal in the world, from the view.
		vec3 rock_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float rock_away = length(eye - world);
		vec4 two = top_two();
		float share = two.z / max(two.z + two.w, 0.0001);
		// The relief is marched in the surface that weighs most; the other is read at the same moved point.
		vec3 rock_world = rock_parallax_layer(world, rock_normal, (eye - world) / max(rock_away, 0.001), stone_maps, two.x, ROCK_TILE, ROCK_RELIEF * stone_relief(two.x), vec2(1.0, 0.0), false,
			ground_fine ? rock_parallax_share(rock_away) : 0.0, ground_fine ? rock_parallax_steps(rock_away) : 0);
		vec3 w = triplanar_weights(rock_normal);
		vec4 read = stone_read(rock_world, w, two.x);
		// The picture's mean, from its smallest mip: the grain is light and dark about it, the colour the rock's own.
		vec3 mean = textureLod(stone_maps, vec3(0.5, 0.5, two.x), 12.0).rgb;
		vec3 tilt = stone_tilt(rock_world, w, two.x);
		// own: how much of the fragment is a surface of its own colour (STONE_OWN), as the two meet (k)
		float own = step(0.001, stone_own(two.x));
		if (share < 0.995) {
			vec4 other = stone_read(rock_world, w, two.y);
			// The higher of the two pictures, each lifted by its weight, shows: the second fills the first's hollows where it gains.
			float k = smoothstep(-STONE_MEET, STONE_MEET, (other.a + (1.0 - share)) - (read.a + share));
			read = mix(read, other, k);
			mean = mix(mean, textureLod(stone_maps, vec3(0.5, 0.5, two.y), 12.0).rgb, k);
			tilt = mix(tilt, stone_tilt(rock_world, w, two.y), k);
			own = mix(own, step(0.001, stone_own(two.y)), k);
		}
		float light = dot(read.rgb, vec3(0.2126, 0.7152, 0.0722)) / max(dot(mean, vec3(0.2126, 0.7152, 0.0722)), 0.05);
		float grain = mix(stone_grain(two.y), stone_grain(two.x), share);
		albedo *= mix(1.0, light, ROCK_GRAIN * grain) * ROCK_TONE;
		albedo = mix(albedo, read.rgb * max(stone_own(two.x), stone_own(two.y)), own);	// read.rgb is as authored (sRGB), as albedo here
		albedo *= mix(1.0, mix(ROCK_HOLLOW, ROCK_CREST, smoothstep(0.12, 0.58, read.a)), ground_fine ? rock_parallax_share(rock_away) : 0.0);
		vec3 bent = normalize(rock_normal + tilt * ROCK_BUMP * mix(stone_relief(two.y), stone_relief(two.x), share));
		// Moss on what faces up and in the picture's hollows, by the words (surface_overlays.y).
		float moss = surface_overlays.y * smoothstep(0.45, 0.8, 0.55 * bent.y + 0.6 * (1.0 - read.a) + 0.25 * light);
		albedo = mix(albedo, MOSS * (0.7 + 0.6 * light), moss * 0.85);
		wet *= 1.0 - moss;
		float n = detail_noise(rock_world * STAIN_SCALE);
		float hollow = 1.0 - read.a;
		// Dirt: in the picture's hollows first, and over all of it where the floor is dirtiest.
		float dirt = surface_dirt * smoothstep(0.25, 0.75, 0.55 * hollow + 0.45 * n + 0.35 * surface_dirt);
		albedo = mix(albedo, DIRT * (0.8 + 0.4 * light), dirt * 0.8);
		// Organic: slime runs in the hollows; fungus stands in clumps on the crests between.
		float organic = surface_overlays.z;
		float slime = organic * smoothstep(0.5, 0.8, 0.6 * hollow + 0.5 * n);
		float fungus = organic * smoothstep(0.72, 0.9, detail_noise(rock_world * STAIN_SCALE * 3.1) + 0.3 * read.a - 0.15);
		albedo = mix(albedo, SLIME, slime * 0.85);
		albedo = mix(albedo, FUNGUS * (0.8 + 0.4 * light), fungus * 0.8);
		// Mineral: streaks run down a wall (stretched up the world's y), a crust lies on what faces up.
		float streak = detail_noise(vec3(rock_world.x * 2.3, rock_world.y * 0.25, rock_world.z * 2.3));
		float crust = surface_overlays.w * smoothstep(0.55, 0.8, mix(streak, n, clamp(bent.y, 0.0, 1.0)) + 0.2 * read.a);
		albedo = mix(albedo, CRUST * (0.7 + 0.6 * light), crust * 0.75);
		wet = max(wet * (1.0 - dirt * 0.5), slime * 0.7);
		bent = normalize(mix(bent, rock_normal, dirt * 0.6));
		NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	}
	albedo *= mix(1.0, WET_DARK, wet);
	ALBEDO = to_output(dusting(surface_detail(albedo, world, face, eye), world, face));
	ROUGHNESS = mix(0.94, WET_ROUGH, wet);
	SPECULAR = mix(0.12, 0.35, wet);
}
