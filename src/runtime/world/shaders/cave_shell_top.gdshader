shader_type spatial;
render_mode cull_back, diffuse_burley;

// The cave shell's top from above (FEAT.212 POC): rock_mass.gdshader, with what stands between the camera and the figure left out.
// The rock of a cave seen from outside (RockMass, FEAT.92): the palette shader's colours -- the rock's and the turf's,
// in its vertex colours -- with the grain of the land's own mountain rock (ambientCG Rock030, the store's mountain pack,
// assets/mountain/README.md) laid over them three ways (triplanar, so a steep face is not smeared), as light and dark
// about the picture's mean, and its normal map lighting the faces. Smooth vertex colour alone read as a pale lid beside
// the textured cliffs of the land (the user, 2026-10-23: "pale grey-white rock lids"). Without the pack
// (`rock_textured` false) it is the palette shader. ALPHA is left alone, as there.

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
// rgb the rock's colour as authored (sRGB), a its height: the land's own (WorldTerrain's ms_rock_map).
uniform sampler2D rock_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
// The rock's normal in rg (x and y), z rebuilt: the land's ms_normal_map.
uniform sampler2D rock_normals : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;

// How many world units one picture covers: the land's MS_ROCK_TILE (a room is 16).
const float ROCK_TILE = 13.0;
// How much of the picture's light and dark the rock takes, and how dark the whole stands against its vertex colour:
// the land's rock faces are darker than a flat colour lit full on.
const float ROCK_GRAIN = 0.9;
const float ROCK_TONE = 0.8;
const float ROCK_BUMP = 0.8;

vec3 triplanar_weights(vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	return w / max(w.x + w.y + w.z, 0.0001);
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
	if (rock_textured) {
		// palette.gdshaderinc has the vertex stage: the point and its normal in the world, from the view.
		vec3 rock_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float rock_away = length(eye - world);
		vec3 rock_world = rock_parallax(world, rock_normal, (eye - world) / max(rock_away, 0.001), rock_map, ROCK_TILE, ROCK_RELIEF, vec2(1.0, 0.0), false,
			ground_fine ? rock_parallax_share(rock_away) : 0.0, ground_fine ? rock_parallax_steps(rock_away) : 0);
		vec3 w = triplanar_weights(rock_normal);
		vec2 ux = rock_world.zy / ROCK_TILE;
		vec2 uy = rock_world.xz / ROCK_TILE;
		vec2 uz = rock_world.xy / ROCK_TILE;
		vec4 read = texture(rock_map, ux) * w.x + texture(rock_map, uy) * w.y + texture(rock_map, uz) * w.z;
		vec3 picture = read.rgb;
		// The picture's mean, from its smallest mip: the grain is light and dark about it, the colour the rock's own.
		vec3 mean = textureLod(rock_map, vec2(0.5), 12.0).rgb;
		float light = dot(picture, vec3(0.2126, 0.7152, 0.0722)) / max(dot(mean, vec3(0.2126, 0.7152, 0.0722)), 0.05);
		albedo *= mix(1.0, light, ROCK_GRAIN) * ROCK_TONE;
		albedo *= mix(1.0, mix(ROCK_HOLLOW, ROCK_CREST, smoothstep(0.12, 0.58, read.a)), ground_fine ? rock_parallax_share(rock_away) : 0.0);
		vec2 nx = texture(rock_normals, ux).rg * 2.0 - 1.0;
		vec2 ny = texture(rock_normals, uy).rg * 2.0 - 1.0;
		vec2 nz = texture(rock_normals, uz).rg * 2.0 - 1.0;
		// Each projection's tangent-space tilt, carried onto the world axes it lies across, then into view space.
		vec3 tilt = vec3(0.0, nx.y, nx.x) * w.x + vec3(ny.x, 0.0, ny.y) * w.y + vec3(nz.x, nz.y, 0.0) * w.z;
		vec3 bent = normalize(rock_normal + tilt * ROCK_BUMP);
		NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	}
	ALBEDO = to_output(dusting(surface_detail(albedo, world, face, eye), world, face));
	ROUGHNESS = 0.94;
	SPECULAR = 0.12;
}
