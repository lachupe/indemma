// Ice over the rooms of the chasm of Unqalome's space (TODO FEAT.50; src/runtime/rooms/ice_coat.gd lays it). Not a material
// of its own: an overlay pass (GeometryInstance3D.material_overlay) drawn over whatever a room is made of -- its rock
// faces, its floor, the curtains between its levels, its props and ways -- so that each keeps its shape and its own
// colour and reads COVERED by ice, not made of it (the user's look, 2026-10-16: "a bit covered by ice, not fully
// glaciar styled"). `amount` (0 to 1) is the room's: more the deeper (IceCoat.amount_of()).
//   - Frost dusts the tops (floors, ledges, the tops of props) in a fine grain, thicker as the amount grows.
//   - Patches of clear ice lie on the floors, glossy and smooth (slippery), few and small at the top, spreading lower
//     down; at the fullest they join, still with the ground showing through.
//   - Thin streaks of ice run down the faces where the amount allows; rime on the edges that turn from the eye.
//   - Never more than about half opaque: the rock and the props always show. Pale blue-white, muted; it only
//     lightens what is under it (readability over atmosphere).
// Lit, so that it darkens with the room's light as the rock does; no depth write, no shadow of its own.
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"

uniform float amount : hint_range(0.0, 1.0) = 0.5;
// Frost and rime; the thick ice's own colour.
uniform vec4 frost : source_color = vec4(0.80, 0.85, 0.88, 1.0);
uniform vec4 deep : source_color = vec4(0.60, 0.70, 0.78, 1.0);

#ifdef HELD
uniform bool held_loose = false;
#endif

varying vec3 world_pos;
varying vec3 world_normal;

// The lattice's corners hashed as whole numbers (hash_noise.gdshaderinc's cell_hash()): no sine hash.
#include "res://src/shared/world/shaders/hash_noise.gdshaderinc"

float ice_noise(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell_hash(i), cell_hash(i + ivec2(1, 0)), f.x), mix(cell_hash(i + ivec2(0, 1)), cell_hash(i + ivec2(1, 1)), f.x), f.y);
}

void vertex() {
	// A hair off the surface, so that the coat never fights the rock under it for the same depth.
	VERTEX += NORMAL * 0.012;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
#ifdef HELD
	vec3 eye = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	if (held_loose ? held_point_gone(NODE_POSITION_WORLD + held_at.xyz, eye) : held_gone(MODEL_MATRIX, eye)) {
		VERTEX = vec3(0.0);
	}
#endif
}

void fragment() {
	vec3 n = normalize(world_normal);
	if (!FRONT_FACING) {
		n = -n;
	}
	float up = clamp(n.y, 0.0, 1.0);
	float under = clamp(-n.y, 0.0, 1.0);
	float tops = smoothstep(0.5, 0.85, up);
	float faces = (1.0 - tops) * (1.0 - under);
	float patches = ice_noise(world_pos.xz * 0.45 + vec2(world_pos.y * 0.13, 0.0));
	float grain = ice_noise(world_pos.xz * 4.3 + vec2(0.0, world_pos.y * 3.1));
	float streaks = ice_noise(vec2((world_pos.x + world_pos.z) * 2.2, world_pos.y * 0.18));
	// Clear ice on the floors: patches that spread with the amount.
	float reach = amount * 0.85;
	float ice = tops * smoothstep(1.0 - reach - 0.08, 1.0 - reach + 0.08, patches * 0.85 + grain * 0.15);
	// Frost dusting the tops, a grain, thicker with the amount.
	float dust = tops * smoothstep(0.75 - amount * 0.45, 0.95 - amount * 0.45, grain) * (0.4 + 0.6 * amount);
	// Thin streaks down the faces, only past a third of the way down.
	float run = faces * smoothstep(1.0 - amount * 0.35, 1.04 - amount * 0.35, streaks);
	// Rime on the edges.
	float facing = abs(dot(normalize(NORMAL), VIEW));
	float rime = pow(1.0 - facing, 4.0) * (0.12 + 0.3 * amount);
	vec3 pale = srgb_in(frost.rgb);
	vec3 clear = srgb_in(deep.rgb);
	float frosted = max(max(dust * 0.32, run * 0.3), rime);
	float glazed = ice * mix(0.28, 0.48, amount);
	ALPHA = max(frosted, glazed);
	// The colour by what dominates: clear ice bluer, frost and rime whiter.
	float share = glazed / max(ALPHA, 0.001);
	ALBEDO = to_output(mix(pale, clear, share));
	// Glassy where it is ice (slippery), rough where it is frost.
	ROUGHNESS = mix(0.75, 0.05, share);
	SPECULAR = mix(0.4, 0.8, share);
	METALLIC = 0.0;
}
