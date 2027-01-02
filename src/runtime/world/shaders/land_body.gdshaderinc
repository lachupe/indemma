#define LAND_NO_TABLES
#include "res://src/runtime/world/shaders/land_vertex.gdshaderinc"
#include "res://src/shared/world/shaders/cover_codecs.gdshaderinc"
const vec3 COVER_LUMA = vec3(0.2126, 0.7152, 0.0722);
#define KEEP_LOOP int(min(cover_strength, 0.0))
#include "res://src/runtime/world/shaders/atlas_tones.gdshaderinc"
#include "res://src/runtime/world/shaders/land_light.gdshaderinc"
#include "res://src/runtime/world/shaders/land_shell.gdshaderinc"
#include "res://src/runtime/world/shaders/land_near.gdshaderinc"
#include "res://src/runtime/world/shaders/land_grain.gdshaderinc"

void fragment() {
	vec2 uv = world_uv(world_xz);
	float cut_rim;
	bool hidden = shell_left_out(uv, CAMERA_POSITION_WORLD, CAMERA_DIRECTION_WORLD, FRAGCOORD.xy, cut_rim);
	vec3 normal = normalize(slope_normal);
	float pixel = max(length(dFdx(world_xz)), length(dFdy(world_xz)));
	vec2 field = vec2(world_xz.x + world_origin.x * 16.0, world_xz.y - world_origin.y * 16.0);
	FarLand near = FarLand(vec3(0.0), vec3(0.0, 1.0, 0.0), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
	float water;
	float use = land_near(near, field, pixel, normal, CAMERA_POSITION_WORLD, hidden, water);
	FarLand far = near;
	if (!hidden && (use < 1.0 || atlas_amount > 0.0)) {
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
	vec3 color = far.colour;
	vec3 bump = normalize(far.bump);
	vec2 broad = texture(noise_map, world_xz / 29.0).ra;
	vec2 bend = (broad - 0.5) * 8.0;
	float pool = max(far.sea * smoothstep(0.4, 0.8, far.road), water * use);
	float open_water = max(max(far.sea, far.river), pool);
	if (atlas_amount > 0.0) {
		color = mix(color, atlas_colour(color, normal, far.road, open_water, far.marsh, far.marshland, far.fine), atlas_amount);
		bump = normalize(mix(bump, normal, 0.88 * atlas_amount));
	}
	vec2 cell = vec2(world_xz.x / 16.0 + world_origin.x, -world_xz.y / 16.0 + world_origin.y);
	vec3 marks = shell_lines(uv, cell);
	float shell_grain = mix(0.94, 1.04, texture(noise_map, world_xz / 3.1).a);
	if (hidden) {
		discard;
	}
	LandWeather weather;
	color *= land_grain(pixel, broad.x, open_water, far.road, atlas_amount);
	color = shell_marks(color, cell, bend, marks, open_water, far.hold, far.road, weather) * shell_grain;
	LandLook look = land_light(color, bump, max(far.sea, pool), pool, far.marsh, weather, cut_rim, CAMERA_POSITION_WORLD, pixel);
	ALBEDO = to_output(look.colour);
#ifdef LAND_LIT
	NORMAL = normalize((VIEW_MATRIX * vec4(look.normal, 0.0)).xyz);
	ROUGHNESS = look.rough;
	SPECULAR = look.spec;
#endif
}
