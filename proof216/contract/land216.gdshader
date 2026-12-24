shader_type spatial;
#ifndef OLD_SHEEN
#define LIT_SHEEN s_lit_sheen
#endif
#define LAND_NO_TABLES
#include "res://src/shared/world/shaders/land_vertex.gdshaderinc"
#include "res://src/shared/world/shaders/cover_codecs.gdshaderinc"
const vec3 COVER_LUMA = vec3(0.2126, 0.7152, 0.0722);
#include "res://src/runtime/world/shaders/land216_light.gdshaderinc"
#include "res://src/shared/world/shaders/land_finish.gdshaderinc"
#include "res://src/runtime/world/shaders/atlas_tones.gdshaderinc"
#include "res://src/runtime/world/shaders/land_far.gdshaderinc"
#include "res://src/runtime/world/shaders/land216_shell.gdshaderinc"
#ifdef WITH_LAND
#include "res://src/runtime/world/shaders/land216_land.gdshaderinc"
#endif
void fragment() {
	vec2 uv = world_uv(world_xz);
	float cut_rim;
#ifdef OLD_CUT
	if (land_left_out(uv, CAMERA_POSITION_WORLD, CAMERA_DIRECTION_WORLD, FRAGCOORD.xy, cut_rim)) {
#else
	if (shell_left_out(uv, CAMERA_POSITION_WORLD, CAMERA_DIRECTION_WORLD, FRAGCOORD.xy, cut_rim)) {
#endif
		discard;
	}
	vec3 normal = normalize(slope_normal);
	float pixel = max(length(dFdx(world_xz)), length(dFdy(world_xz)));
	vec2 field = vec2(world_xz.x + world_origin.x * 16.0, world_xz.y - world_origin.y * 16.0);
#ifdef WITH_LAND
	FarLand near = FarLand(vec3(0.0), vec3(0.0, 1.0, 0.0), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
	float use = land_near(near, field, pixel, normal, CAMERA_POSITION_WORLD);
	FarLand far = near;
	if (use < 1.0 || atlas_amount > 0.0) {
		far = far_walk(field, pixel);
		far.colour = mix(far.colour, near.colour, use);
		far.bump = mix(far.bump, near.bump, use);
		vec3 a = mix(vec3(far.marsh, far.sea, far.river), vec3(near.marsh, near.sea, near.river), use);
		vec2 b = mix(vec2(far.hold, far.road), vec2(near.hold, near.road), use);
		far.marsh = a.x;
		far.sea = a.y;
		far.river = a.z;
		far.hold = b.x;
		far.road = b.y;
	}
#elif defined(OLD_FAR)
	FarLand far;
	far_read(world_xz, pixel, far.colour, far.bump, far.sea, far.river, far.hold, far.road, far.marsh, far.country);
	far.fine = far_fine(field, pixel);
	far.marshland = atlas_marshland(field);
#else
	FarLand far = far_walk(field, pixel);
#endif
	vec3 color = far.colour;
	vec3 bump = normalize(far.bump);
	vec2 bend = (texture(noise_map, world_xz / 29.0).ra - 0.5) * 8.0;
	float open_water = max(far.sea, far.river);
	float pool = far.sea * smoothstep(0.4, 0.8, far.road);
	if (atlas_amount > 0.0) {
		color = mix(color, atlas_colour(color, normal, far.road, open_water, far.marsh, far.marshland, far.fine), atlas_amount);
		bump = normalize(mix(bump, normal, 0.88 * atlas_amount));
	}
	LandWeather weather;
#ifdef OLD_MARKS
	color = land_marks(color, uv, bend * 4.0, open_water, far.hold, far.road, weather);
#else
	color = shell_marks(color, uv, bend, open_water, far.hold, far.road, weather);
#endif
	LandLook look = land_light(color, bump, max(far.sea, pool), pool, far.marsh, weather, cut_rim, CAMERA_POSITION_WORLD);
	ALBEDO = to_output(look.colour);
#ifdef LAND_LIT
	NORMAL = normalize((VIEW_MATRIX * vec4(look.normal, 0.0)).xyz);
	ROUGHNESS = look.rough;
	SPECULAR = look.spec;
#endif
}
