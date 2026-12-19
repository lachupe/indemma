shader_type spatial;
render_mode cull_back, diffuse_burley;

// The pieces of a way up or down (FIX.272, WayMaterial): steps, stones, ledges, holds, boulders, ladders, a way down's
// mouth. The palette shader's colours -- the piece's own shades in its vertex colours, the room's tint -- with a grain
// laid over them by what the piece is made of (`grain`): the land's own mountain rock (ambientCG Rock030, the store's
// mountain pack, assets/mountain/README.md) or its gravel (Gravel040) three ways (triplanar), as light and dark about
// the picture's mean, and its normal map lighting the faces; or the streaks of timber. Flat vertex colour alone read
// as untextured primitives beside the textured rock and grass of the land (the user, 2026-10-25: "This exits down,
// they lack some texture"). Without the pack (`pictured` false) rock and gravel are the palette shader's.

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"

// 0 rock (the land's rock picture), 1 gravel (its scree picture: earth and stones on grass), 2 timber (streaks).
uniform int grain = 0;
uniform bool pictured = false;
// rgb the colour as authored (sRGB), a its height: the land's ms_rock_map and ms_scree_map.
uniform sampler2D rock_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D gravel_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
// The land's ms_normal_map: the rock's normal in rg, the gravel's in ba (x and y), z rebuilt.
uniform sampler2D grain_normals : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;

// How many world units one picture covers: half the land's MS_ROCK_TILE (13), so that a step a unit wide still
// shows grain; gravel finer still.
const float ROCK_TILE = 6.5;
const float GRAVEL_TILE = 3.0;
// How much of the picture's light and dark the piece takes, about its colour's own mean: the colour on the mean stays
// the palette's, so that a way's rock keeps the colour it was matched to (the walls' rock in a cave, FIX.47).
const float GRAIN = 0.85;
const float BUMP = 0.7;

vec3 triplanar_weights(vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	return w / max(w.x + w.y + w.z, 0.0001);
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 face = cover_face(world, INV_VIEW_MATRIX[3].xyz);
	if (world.y > cut_y) {
		discard;
	}
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 albedo = palette_albedo(UV).rgb;
	vec3 normal_world = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (grain == 2) {
		// Timber: long streaks along what stands (a rail, a post) and along the east on what lies (a rung, a tread),
		// a darker line now and then for the joins of the boards.
		vec3 p = detail_point;
		vec3 q = abs(normal_world.y) > 0.6 ? vec3(p.x * 0.6, p.y * 6.0, p.z * 7.0) : vec3(p.x * 7.0, p.y * 0.6, p.z * 7.0);
		float streak = detail_noise(q) * 0.65 + detail_noise(q * 2.7 + 5.1) * 0.35;
		float knot = 1.0 - smoothstep(0.0, 0.04, abs(detail_noise(q * 0.5 + 9.3) - 0.5)) * 0.25;
		albedo *= (0.84 + streak * 0.3) * knot;
	} else if (pictured) {
		float tile = grain == 1 ? GRAVEL_TILE : ROCK_TILE;
		vec3 w = triplanar_weights(normal_world);
		vec2 ux = world.zy / tile;
		vec2 uy = world.xz / tile;
		vec2 uz = world.xy / tile;
		vec3 picture;
		vec3 mean;
		vec2 nx;
		vec2 ny;
		vec2 nz;
		if (grain == 1) {
			picture = texture(gravel_map, ux).rgb * w.x + texture(gravel_map, uy).rgb * w.y + texture(gravel_map, uz).rgb * w.z;
			mean = textureLod(gravel_map, vec2(0.5), 12.0).rgb;
			nx = texture(grain_normals, ux).ba * 2.0 - 1.0;
			ny = texture(grain_normals, uy).ba * 2.0 - 1.0;
			nz = texture(grain_normals, uz).ba * 2.0 - 1.0;
		} else {
			picture = texture(rock_map, ux).rgb * w.x + texture(rock_map, uy).rgb * w.y + texture(rock_map, uz).rgb * w.z;
			mean = textureLod(rock_map, vec2(0.5), 12.0).rgb;
			nx = texture(grain_normals, ux).rg * 2.0 - 1.0;
			ny = texture(grain_normals, uy).rg * 2.0 - 1.0;
			nz = texture(grain_normals, uz).rg * 2.0 - 1.0;
		}
		float light = dot(picture, vec3(0.2126, 0.7152, 0.0722)) / max(dot(mean, vec3(0.2126, 0.7152, 0.0722)), 0.05);
		albedo *= mix(1.0, light, GRAIN);
		vec3 tilt = vec3(0.0, nx.y, nx.x) * w.x + vec3(ny.x, 0.0, ny.y) * w.y + vec3(nz.x, nz.y, 0.0) * w.z;
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(normal_world + tilt * BUMP), 0.0)).xyz);
	}
	ALBEDO = to_output(dusting(surface_detail(albedo, world, face, eye), world, face));
	ROUGHNESS = grain == 2 ? 0.9 : 0.94;
	SPECULAR = 0.12;
}
