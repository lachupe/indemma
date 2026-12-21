shader_type spatial;
render_mode cull_back, diffuse_burley;

#define PALETTE_CROWN
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/shared/world/shaders/hash_noise.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"

uniform vec3 backlight : source_color = vec3(0.30, 0.32, 0.20);
uniform bool from_above = true;
uniform float in_the_way : hint_range(0.0, 1.0) = 0.0;

global uniform float canopy_open;
global uniform vec4 foliage_line;

const float FOLIAGE_AT_EYE = 0.15;
const float FOLIAGE_CORE = 0.6;

const float OPEN_NEAR = 1.0;
const float OPEN_FAR = 0.45;
const float OPEN_PLANE = 6.0;
const float FLATTEST_RAY = 0.2;

const float LEAF_CELL = 0.3;
const float LEAF_GROWTH = 2.5;
const float LEAF_FINE = 0.35;
const float LEAF_PIXEL = 0.05;
const float LEAF_SPREAD = 0.47;

float foliage_amount(vec3 world) {
	float radius = foliage_line.w;
	vec3 line = sight_figure - foliage_line.xyz;
	float len = length(line);
	if (radius <= 0.0 || len < 0.001) {
		return 0.0;
	}
	float along = dot(world - foliage_line.xyz, line) / len;
	if (along <= 0.0 || along >= len) {
		return 0.0;
	}
	float reach = radius * (FOLIAGE_AT_EYE + along / len);
	float off = length(world - (foliage_line.xyz + line * (along / len)));
	return 1.0 - smoothstep(FOLIAGE_CORE * reach, reach, off);
}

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

vec2 lens_point(vec3 point, vec3 figure, bool level) {
	return (level ? point.xy : point.xy * (figure.z / min(point.z, -0.001))) - figure.xy;
}

float pixel_width(vec2 at) {
	return max(length(dFdx(at)), length(dFdy(at)));
}

float leaf_noise(vec2 at, float octave) {
	float turn = 0.65 + 2.4 * octave;
	vec2 across = vec2(cos(turn), sin(turn));
	vec2 p = vec2(across.x * at.x - across.y * at.y, across.y * at.x + across.x * at.y)
		/ (LEAF_CELL * pow(LEAF_GROWTH, octave)) + 17.3 * (octave + 1.0);
	vec2 cell = floor(p);
	vec2 f = p - cell;
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = lattice_hash(ivec2(cell));
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y) - 0.5;
}

bool leaves_out(float amount, vec2 at, float pixel) {
	if (amount <= 0.0) {
		return false;
	}
	if (amount >= 1.0) {
		return true;
	}
	float coarser = log2(max(pixel / LEAF_PIXEL, 1.0)) / log2(LEAF_GROWTH);
	float octave = floor(coarser);
	float next = coarser - octave;
	vec3 share = vec3(LEAF_FINE * (1.0 - next), mix(1.0 - LEAF_FINE, LEAF_FINE, next), (1.0 - LEAF_FINE) * next);
	float noise = leaf_noise(at, octave - 1.0) * share.x + leaf_noise(at, octave) * share.y;
	if (share.z > 0.0) {
		noise += leaf_noise(at, octave + 1.0) * share.z;
	}
	return amount > smoothstep(-LEAF_SPREAD, LEAF_SPREAD, noise / length(share));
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
	if (leaves_out(open_amount(world), opening, opening_pixel)
			|| leaves_out(max(sight_amount(world), foliage_amount(world) * (1.0 - in_the_way)), lens, lens_pixel)) {
		discard;
	}
	ALBEDO = to_output(dusting(surface_detail(palette_albedo(UV).rgb, world, face, eye), world, face));
	NORMAL = mapped_normal(NORMAL, VERTEX, UV, UV);
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
	if (crown.w > 0.0) {
		BACKLIGHT = backlight;
	}
}
