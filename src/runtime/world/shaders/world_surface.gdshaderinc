// The world surface (WorldSurface, docs/current/ground-and-ways.md, "The land on screen"): one height per MMapper cell, in world
// units above the sea, and how the things drawn beyond the rooms stand on it. Shared by the land
// between the rooms (world_terrain.gdshader), the distant map's tiles (horizon.gdshader) and the
// horizon's ranges and landmarks (horizon_relief.gdshader), so that all of them agree to the
// vertex. WorldTerrain sets these uniforms on every material that includes this file.

#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform sampler2D world_height : filter_linear, repeat_disable;
// The box: its west and north cells, and its width and height in cells.
uniform vec4 world_box = vec4(0.0, 0.0, 1.0, 1.0);
// The window's origin cell: world XZ (0, 0) is the middle of this cell, and north is -Z.
uniform vec2 world_origin = vec2(0.0);
// The middle of the character's room, in world XZ, and the surface's height there.
uniform vec2 world_focus = vec2(0.0);
uniform float world_focus_height = 0.0;
// Nothing is lifted nearer than world_ramp_near to the character's room, so the rooms drawn in
// detail keep the flat level they are built on; past world_ramp_far everything stands at its
// height over the character's. Equal values lift everything alike: the whole-map view, where no
// room is drawn in detail.
uniform float world_ramp_near = 200.0;
uniform float world_ramp_far = 600.0;
// 1 in the world's frame with a surface loaded, 0 otherwise: inside a local space nothing moves.
uniform float world_on = 0.0;

// Where a point of the world falls on the surface's images. WorldSurface.uv_of() is the same.
vec2 world_uv(vec2 xz) {
	vec2 cell = vec2(xz.x / 16.0 + world_origin.x, -xz.y / 16.0 + world_origin.y);
	return vec2((cell.x - world_box.x + 0.5) / world_box.z, (world_box.y - cell.y + 0.5) / world_box.w);
}

float world_height_at(vec2 xz) {
	return textureLod(world_height, world_uv(xz), 0.0).r;
}

float world_ramp(vec2 xz) {
	if (world_ramp_far <= world_ramp_near) {
		return 1.0;
	}
	return smoothstep(world_ramp_near, world_ramp_far, distance(xz, world_focus));
}

// How the heights shade the ground at a point, with the light from the north-west as on a relief
// map: ground rising to the east or to the south faces it.
float world_shade(vec2 xz) {
	vec2 uv = world_uv(xz);
	vec2 texel = 1.0 / world_box.zw;
	float east = texture(world_height, uv + vec2(texel.x, 0.0)).r - texture(world_height, uv - vec2(texel.x, 0.0)).r;
	float south = texture(world_height, uv + vec2(0.0, texel.y)).r - texture(world_height, uv - vec2(0.0, texel.y)).r;
	return clamp(1.0 + 0.035 * (east + south), 0.72, 1.2);
}

// How far a point is lifted: its height over the character's room, eased in with the distance.
// WorldTerrain.lift() is the same, for the tests.
float world_lift(vec2 xz) {
	if (world_on < 0.5) {
		return 0.0;
	}
	return (world_height_at(xz) - world_focus_height) * world_ramp(xz);
}

// The light the rooms are lit by, for what is drawn unshaded beside them -- the land between the rooms,
// the distant map's tiles -- so that a colour here comes out as the same colour does on a room's ground
// (MapLighting.flat_light()): the ambient light and the sun's, each its colour turned linear times its
// strength, the way to the sun, whether the sun is drawn in a pass of its own, and how much of the colour
// this makes, the rest being `sky_tint`'s. The Compatibility renderer lights a floor under a sun that
// casts shadows in two passes, the ambient's and the sun's, and adds them after each is encoded; a lit
// floor came out a quarter brighter than the same colour drawn unshaded, and every room stood paler than
// the land round it. Forward+ and Mobile light in one pass and encode once (lit_split 0 there).
uniform vec3 lit_ambient = vec3(0.0);
uniform vec3 lit_sun = vec3(0.0);
uniform vec3 lit_sun_way = vec3(0.0, 1.0, 0.0);
uniform float lit_split = 1.0;
uniform float lit_share = 0.0;

// `colour` as a room's ground of that colour is lit, facing `normal` (world space), encoded as a colour
// authored in sRGB is: ALBEDO = to_output() of it comes out as the room does.
vec3 lit_as_rooms(vec3 colour, vec3 normal) {
	vec3 albedo = lit_linear(colour);
	vec3 sun = lit_sun * max(dot(normal, lit_sun_way), 0.0);
	if (lit_split > 0.5) {
		return lit_encoded(albedo * lit_ambient) + lit_encoded(albedo * sun);
	}
	return lit_encoded(albedo * (lit_ambient + sun));
}

// The land's roughness and specular where nothing makes it smooth, as a room's dry floor (terrain_body.gdshaderinc), a marsh's and
// snow's (FEAT.382 B). Dry ground (0.95) takes no highlight at all: land_sheen() starts below LAND_SHEEN_FROM.
const float LAND_ROUGH_DRY = 0.95;
const float LAND_SPEC_DRY = 0.18;
const float LAND_ROUGH_MARSH = 0.62;
const float LAND_ROUGH_SNOW = 0.55;
const float LAND_SHEEN_FROM = 0.9;
const float LAND_SHEEN_WHOLE = 0.75;
// The most of the sun's colour a highlight gives (kept faint: nothing glossy), and how much of the sky soaked ground shows.
const float LAND_SHEEN_MOST = 0.06;
const float LAND_WET_SKY = 0.12;

// The sun's highlight on ground of roughness `rough` and specular `spec` facing `normal`, seen along `to_eye` (world space), linear:
// GGX with Schlick's Fresnel and a Smith visibility, as the renderer lights a room's floor (f0 = 0.16 * spec^2), capped at
// LAND_SHEEN_MOST of the sun and none on rough ground (FEAT.382 B; after Terrain3D's wet roughness, its main.glsl).
vec3 land_sheen(vec3 normal, vec3 to_eye, float rough, float spec) {
	float from = 1.0 - smoothstep(LAND_SHEEN_WHOLE, LAND_SHEEN_FROM, rough);
	float lit = dot(normal, lit_sun_way);
	if (from <= 0.0 || lit <= 0.0) {
		return vec3(0.0);
	}
	float a = max(rough * rough, 0.002);
	float a2 = a * a;
	vec3 half_way = normalize(lit_sun_way + to_eye);
	float nh = max(dot(normal, half_way), 0.0);
	float nv = max(dot(normal, to_eye), 1e-3);
	float d = a2 / (3.14159265 * pow(nh * nh * (a2 - 1.0) + 1.0, 2.0));
	float k = a * 0.5;
	float v = 0.25 / ((lit * (1.0 - k) + k) * (nv * (1.0 - k) + k));
	float f0 = 0.16 * spec * spec;
	float f = f0 + (1.0 - f0) * pow(1.0 - max(dot(half_way, to_eye), 0.0), 5.0);
	return lit_sun * min(d * v * f * lit, LAND_SHEEN_MOST) * from;
}

// lit_as_rooms() with a highlight `sheen` (linear, land_sheen()) added to the sun's light.
vec3 lit_as_rooms_sheen(vec3 colour, vec3 normal, vec3 sheen) {
	vec3 albedo = lit_linear(colour);
	vec3 sun = lit_sun * max(dot(normal, lit_sun_way), 0.0);
	if (lit_split > 0.5) {
		return lit_encoded(albedo * lit_ambient) + lit_encoded(albedo * sun + sheen);
	}
	return lit_encoded(albedo * (lit_ambient + sun) + sheen);
}
