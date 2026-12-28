// The bush cards include these two themselves, ahead of their albedo, which needs them.
#ifndef PALETTE_BUSH_CARDS
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"
#endif

uniform vec3 backlight : source_color = vec3(0.30, 0.32, 0.20);
#ifdef PALETTE_LEAF_CARDS
uniform float alpha_cut = 0.5;
uniform float veil = 0.0;
uniform float cut_y = 1.0e6;
uniform bool from_above = false;
#else
uniform bool from_above = true;
#endif
uniform vec3 through = vec3(0.0);
uniform float in_the_way : hint_range(0.0, 1.0) = 0.0;
uniform float cone_share = 1.0;

global uniform float canopy_open;
global uniform float water_light;
global uniform vec4 storey_room;
global uniform float storey_floor;

const float OPEN_NEAR = 1.0;
const float OPEN_FAR = 0.45;
const float OPEN_PLANE = 6.0;
const float FLATTEST_RAY = 0.2;

float open_amount(vec3 world) {
	if (!from_above || canopy_open <= 0.001) {
		return 0.0;
	}
	float high = smoothstep(focus_point.y + 1.2, focus_point.y + 3.2, world.y);
	float near = 1.0 - smoothstep(14.0, 34.0, distance(world.xz, focus_point.xz));
	float far_open = abs(dial_class - DIAL_COUNTED) < 0.5 ? 0.0 : OPEN_FAR;
	return canopy_open * high * mix(far_open, OPEN_NEAR, near);
}

vec2 opening_point(vec3 world, vec3 ray) {
	return world.xz + ray.xz * ((world.y - focus_point.y - OPEN_PLANE) / max(-ray.y, FLATTEST_RAY));
}

bool in_storey_room(vec3 world) {
	return world.y > storey_floor && all(greaterThan(world.xz, storey_room.xy)) && all(lessThan(world.xz, storey_room.zw));
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 face = cover_face(world, eye);
	bool level = PROJECTION_MATRIX[3][3] > 0.5;
	vec2 opening = opening_point(world, level ? -INV_VIEW_MATRIX[2].xyz : normalize(world - eye));
	vec2 lens = lens_point(VERTEX, (VIEW_MATRIX * vec4(sight_figure, 1.0)).xyz, level);
	float opening_pixel = pixel_width(opening);
	float lens_pixel = pixel_width(lens);
#ifdef PALETTE_LEAF_CARDS
	if (world.y > cut_y || leaves_out(veil, lens, lens_pixel)) {
		discard;
	}
#endif
	if (in_storey_room(world)
			|| leaves_out(open_amount(world), opening, opening_pixel)
			|| leaves_out(max(sight_amount(world), cone_amount(foliage_line.xyz, sight_figure, foliage_line.w * cone_share, world, FOLIAGE_CORE, 0.0) * (1.0 - in_the_way)), lens, lens_pixel)) {
		discard;
	}
#ifdef PALETTE_BUSH_CARDS
	vec4 albedo = bush_albedo(UV, UV2);
#else
	vec4 albedo = palette_albedo(UV);
#endif
	ALBEDO = to_output(dusting(surface_detail(albedo.rgb, world, face, eye), world, face));
#ifdef PALETTE_LEAF_CARDS
	ALPHA = albedo.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
#ifdef PALETTE_BUSH_CARDS
	BACKLIGHT = UV.x < 0.0 ? vec3(0.0) : backlight;
#else
	BACKLIGHT = backlight;
#endif
#else
	if (crown.w > 0.0) {
		BACKLIGHT = backlight;
	}
#endif
	NORMAL = mapped_normal(NORMAL, VERTEX, UV, UV);
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
	EMISSION = ALBEDO * through * water_light;
}
