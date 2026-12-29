// The rock of a cave seen from outside (RockMass, FEAT.92): the palette shader's colours -- the rock's and the turf's,
// in its vertex colours -- with the grain of the land's own mountain rock (ambientCG Rock030, the store's mountain pack,
// assets/mountain/README.md) laid over them three ways (triplanar, so a steep face is not smeared), as light and dark
// about the picture's mean, and its normal map lighting the faces. Smooth vertex colour alone read as a pale lid beside
// the textured cliffs of the land (the user, 2026-10-23: "pale grey-white rock lids"). Without the pack
// (`rock_textured` false) it is the palette shader. ALPHA is left alone, as there.

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"
#include "res://src/shared/world/shaders/rock_parallax.gdshaderinc"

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

void fragment() {
#ifdef LENS
	if (lens_opens((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) {
		discard;
	}
#endif
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 face = cover_face(world, INV_VIEW_MATRIX[3].xyz);
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 albedo = palette_albedo(UV).rgb;
	if (rock_textured) {
		// palette.gdshaderinc has the vertex stage: the point and its normal in the world, from the view.
		vec3 rock_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float rock_away = length(eye - world);
		vec3 w = rock_projection_weights(rock_normal, mat3(INV_VIEW_MATRIX) * cross(dFdx(VERTEX), dFdy(VERTEX)));
		float relief_share = rock_parallax_unfolded(rock_normal, VERTEX, ROCK_RELIEF, ground_fine ? rock_parallax_share(rock_away) : 0.0);
		vec3 rock_world = rock_parallax(world, rock_normal, w, (eye - world) / max(rock_away, 0.001), rock_map, ROCK_TILE, ROCK_RELIEF, vec2(1.0, 0.0), false,
			relief_share, ground_fine ? rock_parallax_steps(rock_away) : 0);
		vec2 ux = rock_world.zy / ROCK_TILE;
		vec2 uy = rock_world.xz / ROCK_TILE;
		vec2 uz = rock_world.xy / ROCK_TILE;
		vec3 dx = dFdx(world) / ROCK_TILE;
		vec3 dy = dFdy(world) / ROCK_TILE;
		vec4 read = textureGrad(rock_map, ux, dx.zy, dy.zy) * w.x + textureGrad(rock_map, uy, dx.xz, dy.xz) * w.y + textureGrad(rock_map, uz, dx.xy, dy.xy) * w.z;
		vec3 picture = read.rgb;
		// The picture's mean, from its smallest mip: the grain is light and dark about it, the colour the rock's own.
		vec3 mean = textureLod(rock_map, vec2(0.5), 12.0).rgb;
		float light = dot(picture, vec3(0.2126, 0.7152, 0.0722)) / max(dot(mean, vec3(0.2126, 0.7152, 0.0722)), 0.05);
		albedo *= mix(1.0, light, ROCK_GRAIN) * ROCK_TONE;
		albedo *= mix(1.0, mix(ROCK_HOLLOW, ROCK_CREST, smoothstep(0.12, 0.58, read.a)), ground_fine ? rock_parallax_share(rock_away) : 0.0);
		vec2 nx = textureGrad(rock_normals, ux, dx.zy, dy.zy).rg * 2.0 - 1.0;
		vec2 ny = textureGrad(rock_normals, uy, dx.xz, dy.xz).rg * 2.0 - 1.0;
		vec2 nz = textureGrad(rock_normals, uz, dx.xy, dy.xy).rg * 2.0 - 1.0;
		// Each projection's tangent-space tilt, carried onto the world axes it lies across, then into view space.
		vec3 tilt = vec3(0.0, nx.y, nx.x) * w.x + vec3(ny.x, 0.0, ny.y) * w.y + vec3(nz.x, nz.y, 0.0) * w.z;
		vec3 bent = rock_normal_seen(normalize(rock_normal + tilt * ROCK_BUMP), rock_normal, (eye - world) / max(rock_away, 0.001));
		NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	} else {
		albedo = surface_detail(albedo, world, face, eye);
	}
	ALBEDO = to_output(dusting(albedo, world, face));
	ROUGHNESS = 0.94;
	SPECULAR = 0.12;
}
