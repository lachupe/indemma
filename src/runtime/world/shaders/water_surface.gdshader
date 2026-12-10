shader_type spatial;
// The surface of the water over a room at the bottom of it (MapTerrain.build_water_over()): a sheet
// of moving water a storey up, see-through, so that from the map's camera the bottom and whoever
// swims there are seen through it -- what says that the room is under water -- and from under it,
// in the character's own eyes, the light coming down through it. Along the line from the camera to
// the character it clears, as the land does, so it never stands in front of the character.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://src/runtime/world/shaders/water.gdshaderinc"
#include "res://src/runtime/world/shaders/sea_noise.gdshaderinc"
#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/water_ssr.gdshaderinc"

uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;

uniform vec2 map_origin = vec2(0.0);
// How far the room is stretched each way, a room not of one whole cell (MapLayout.dims_of()), as for the ground.
uniform vec2 room_scale = vec2(1.0);
// Which way the water runs and how fast at the room's corners (WaterFlow.corners()), the NW and NE corners in one, SW
// and SE in the other, as for the ground (terrain.gdshader's flow_at()): the rooms round a corner share its flow, so the
// sheets of two rooms under water run on across their side. One flow a room, 29 of adra.xml's 98 sides between two
// such rooms broke there (the review of 2026-09-30, T9).
uniform vec4 flow_north = vec4(0.0);
uniform vec4 flow_south = vec4(0.0);
global uniform vec3 water_sky;
// How much of a clear noon's light falls here now, the sun and the fill (MapLighting from CaveLight.light_share(), FIX.796): the
// water's own bright terms -- the caps' pale foam, the light coming down through it seen from under it -- go with it, so under rock
// they are no lighter than the dark round them (about 0.12 there, 1 at a clear noon).
// The one measure of the light here (FIX.796; Fable's review 1205: the room's own `daylight`, 0.3 under a roof, beside it
// counted the rock twice and was deleted).
global uniform float water_light;
// A sheet in place of a room of the sea's floor (MapTerrain's see-through floor over a storey under the sea, the Shallow
// Gulf over the Sunken Wreck): 1 draws its water as the sea round it is drawn (terrain_body.gdshaderinc's open_sea:
// sea_color, the mottle and grain of the global sea_noise, the swell and caps of sea_waves() at the world position,
// lit on the level, no sky in it), see-through as before, so the gulf's rooms and the sheet are one water (FEAT.54).
// 0, a sheet over a room under a river or a lake, keeps its own water.
uniform float open_sea = 0.0;
// A body's own surface (FrameLand's lake or river in a frame with a land, FIX.519): 1 where this sheet IS the water of the rooms
// standing in it, at their floor's level, people standing at it. It is then as good as opaque and does not clear round the
// character: see-through and cleared (0, the sheet over a room at the water's bottom), a pool's room showed its dark bed and
// no water at all, the character over a pit (5406 A Hidden Pool: "floor is missing, the pool is missing").
uniform float body = 0.0;
uniform vec3 sea_color : source_color = vec3(0.239, 0.353, 0.420);
// Where the character stands, in world space (MapExplorer), for the surface to clear in front of it.
global uniform vec3 focus_point;

varying vec2 local_point;
varying vec3 world_point;

void vertex() {
	local_point = VERTEX.xz;
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = map_origin + local_point * room_scale;
	vec2 flow_direction = water_flow_at(local_point, flow_north, flow_south);
	vec3 swell = flowing(p, flow_direction, 0.5, 2.8, TIME);
	vec3 chop = flowing(p + vec2(5.3, 1.9), flow_direction * 1.2, 1.6, 1.6, TIME + 0.4);
	vec2 slope = (swell.yz * 0.16 + chop.yz * 0.07) * (1.0 - open_sea);
	vec3 lifted = normalize(vec3(-slope.x, 1.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(lifted, 0.0))).xyz);
	// From under it the normal faces away: seen from below, the surface is lit from above.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, 5.0);
	vec3 water = vec3(0.19, 0.27, 0.28) * (0.94 + (swell.x - 0.5) * 0.2);
	if (open_sea > 0.5) {
		vec2 sea_uv = world_point.xz / 23.0 + vec2(0.0, TIME * 0.01);
		vec2 grain_uv = world_point.xz / 3.1;
		water = srgb_in(sea_color) * mix(0.92, 1.06, sea_noise_at(sea_uv).r);
		water *= mix(0.94, 1.04, sea_noise_at(grain_uv).a);
		vec2 sea_wave = sea_waves(world_point.xz, TIME, SEA_CALM);
		water = mix(water * sea_wave.x, SEA_CAP, sea_wave.y * water_light);
	}
	// The sky's share from above, of which Graphics > Water mirrors what the ray meets (water_ssr.gdshaderinc), as light.
	float sky_share = fresnel * 0.7 * (1.0 - open_sea);
	vec4 mirrored = !FRONT_FACING || sky_share < 0.03 ? vec4(0.0)
		: water_reflection(scene_depth, VERTEX, NORMAL, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, ssr_jitter(FRAGCOORD.xy));
	float mirror = sky_share * mirrored.a;
	vec3 color = FRONT_FACING ? water * (1.0 - sky_share) + water_sky * (sky_share - mirror)
		: mix(water * 1.15, vec3(0.42, 0.52, 0.52) * water_light, 0.35 + (swell.x - 0.5) * 0.3);
	float alpha = FRONT_FACING ? mix(0.38, 0.7, fresnel) : 0.3;
	// Clear along the line from the camera to the character, and round the character itself.
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 towards = focus_point - eye;
	float t = clamp(dot(world_point - eye, towards) / max(dot(towards, towards), 0.0001), 0.0, 1.0);
	float off = length(world_point - (eye + towards * t));
	alpha *= mix(0.15, 1.0, smoothstep(2.5, 7.0, off));
	if (body > 0.5) {
		alpha = FRONT_FACING ? mix(0.9, 0.97, fresnel) : 0.6;
	}
	ALBEDO = to_output(color);
	EMISSION = mirrored.rgb * mirror;
	ALPHA = alpha;
	ROUGHNESS = mix(0.2, 0.95, open_sea);
	SPECULAR = mix(0.5, 0.18, open_sea);
}
