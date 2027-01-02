// Brings a pack's own colours into the world's.
//
// The asset packs each ship a saturated colour map, and they do not agree with one another:
// mint hedges next to lavender rock next to teal water. Multiplying an albedo cannot fix
// that, because multiplication can darken a hue but never remove it. This pulls each texel
// towards its own brightness first, then tints what is left, so a region can actually say
// what colour its world is.
//
// Shared by the opaque shader and the see-through one the walls fade to, so both agree on
// what a room's colour is.

#include "res://src/shared/world/shaders/hash_noise.gdshaderinc"

// The pack's colour map, read as it is stored (sRGB, as every colour here): the shader that includes this
// turns its colour linear once, at the end, where the renderer wants it (colour_space.gdshaderinc).
uniform sampler2D source_texture : filter_linear_mipmap;
// Whether the pack supplies a texture at all; a few pieces are flat-coloured.
uniform bool use_texture = true;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// 0 leaves nothing but brightness, 1 keeps the pack's own colour untouched.
uniform float saturation : hint_range(0.0, 1.0) = 0.45;
uniform float lift : hint_range(-0.4, 0.4) = 0.0;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap;
uniform bool use_normal_map = false;
uniform float normal_depth = 1.0;

// NORMAL with the piece's normal map laid on (where use_normal_map), in view space: `point` is the fragment's VERTEX, `uv`
// where the map is read. The surface's frame is read from the screen, from how the point and the UV change between
// neighbouring pixels (a cotangent frame), never from the mesh's tangents: a shader that writes NORMAL_MAP or touches
// TANGENT/BINORMAL makes the renderer ask every mesh it lands on for tangents, and the meshes the game builds in code
// have none ("requires tangents with a mesh that doesn't contain tangents", FIX.529; tests/test_tangent_free_shaders.py
// forbids them). The map is read as Godot reads NORMAL_MAP (OpenGL's, green up) and mixed in by normal_depth as
// NORMAL_MAP_DEPTH was. A surface with no UV change across it keeps its own normal.
// The frame comes from `frame_uv`'s screen derivatives (the mesh's own UV: a parallax-shifted uv steps, and its frame
// is noise); the map is read at `uv`, before any branch (a texture read in non-uniform control flow has no derivatives).
// The frame is signed by the determinant, as rock_relief_uv() does: right whichever way dFdy runs on the screen.
vec3 mapped_normal(vec3 normal, vec3 point, vec2 frame_uv, vec2 uv) {
	if (!use_normal_map) {
		return normal;
	}
	vec3 map = texture(normal_texture, uv).rgb;
	vec3 along_x = dFdx(point);
	vec3 along_y = dFdy(point);
	vec2 uv_x = dFdx(frame_uv);
	vec2 uv_y = dFdy(frame_uv);
	vec3 across_y = cross(along_y, normal);
	vec3 across_x = cross(normal, along_x);
	float side = dot(along_x, across_y) < 0.0 ? -1.0 : 1.0;
	vec3 tangent = (across_y * uv_x.x + across_x * uv_y.x) * side;
	vec3 binormal = (across_y * uv_x.y + across_x * uv_y.y) * side;
	float size = max(dot(tangent, tangent), dot(binormal, binormal));
	if (size < 1e-20) {
		return normal;
	}
	float scale = inversesqrt(size);
	vec2 tilt = map.xy * 2.0 - 1.0;
	float up = sqrt(max(0.0, 1.0 - dot(tilt, tilt)));
	// v runs down the picture and the map's green points up it: the binormal is against v.
	vec3 bent = tangent * scale * tilt.x - binormal * scale * tilt.y + normal * up;
	return normalize(mix(normal, normalize(bent), normal_depth));
}

varying vec4 instance_tint;

// The grain of what a piece is made of, which a flat colour map at this scale cannot carry: 0
// nothing, 1 rock and stone, 2 thatch, 3 wooden shingles, 4 slate. Palette.shade sets it from
// the material a piece comes with, and MapRoof asks for a roof's covering.
uniform int detail_kind = 0;
uniform vec4 course_tile = vec4(0.0);
uniform vec3 course_depth = vec3(0.0, 1.0, 0.0);
uniform float base_roughness : hint_range(0.0, 1.0) = 0.94;
uniform float base_metallic : hint_range(0.0, 1.0) = 0.0;
// Where the grain is read from: the point on the piece, measured from the piece's own origin,
// plus that origin's place within its room. The window's origin is a whole number of rooms, so
// a piece shows the same grain in every session, however the window was placed that time.
varying vec3 detail_point;
// The piece's distance dial class (INSTANCE_CUSTOM.g, 0 off): palette_canopy.gdshader keeps a counted one whole far off.
varying flat float dial_class;

// The distance dial (FEAT.294, FEAT.296): dial_vertex() in vertex() below; see distance_dial.gdshaderinc.
#include "res://src/runtime/world/shaders/distance_dial.gdshaderinc"

#ifdef PALETTE_CROWN
// Round crowns (FEAT.382 A, after Terrain3D's foliage material): a crown's leaves light as one rounded mass, not as a
// speckle of separate cards. Their normals lean out from the crown's middle: crown.xyz, in the mesh's own space, the middle
// of the leaf surface's bounds (Palette.crowned()); crown.w how far (0 keeps the surface's own normals: bark, or a crown whose
// mesh was not known). Mixed rather than replaced, so the leaves keep some grain. Before the distance dial moves VERTEX.
uniform vec4 crown = vec4(0.0);
// A model of one surface (a kit tree, its trunk in the same mesh): the lean fades out below crown_floor.y and is whole from
// crown_floor.x up, so the trunk keeps its own normals (Palette.crowned()); the default leans everywhere.
uniform vec2 crown_floor = vec2(-1.0e6, -1.0e6);
void crown_vertex(vec3 at, inout vec3 normal) {
	vec3 out_from = at - crown.xyz;
	float lean = crown.w * smoothstep(crown_floor.y, crown_floor.x, at.y);
	if (lean <= 0.0 || dot(out_from, out_from) < 1e-6) {
		return;
	}
	normal = normalize(mix(normal, normalize(out_from), lean));
}
#endif

#ifdef PALETTE_SURFACES
varying vec4 surface_weights_0;
varying vec4 surface_weights_1;
varying vec4 surface_weights_2;
varying vec4 surface_weights_3;
varying vec4 surface_overlays;
varying vec4 surface_rest;
vec4 surface_weight(int part, int a, int b, float share) {
	vec4 w = vec4(0.0);
	if (a / 4 == part) {
		w[a % 4] += share;
	}
	if (b / 4 == part) {
		w[b % 4] += 1.0 - share;
	}
	return w;
}
#endif

vec3 placed_normal(vec3 normal, mat3 piece, mat3 turning) {
	return normal / vec3(dot(turning[0], piece[0]), dot(turning[1], piece[1]), dot(turning[2], piece[2]));
}

void vertex() {
#ifdef TUFT_SINK
	VERTEX *= tuft_keep(MODEL_MATRIX[3].xyz, INV_VIEW_MATRIX[3].xyz);
#endif
	instance_tint = COLOR;
#ifdef PALETTE_SURFACES
	int surface_a = clamp(int(round(CUSTOM0.r * 255.0)), 0, 16);
	int surface_b = clamp(int(round(CUSTOM0.g * 255.0)), 0, 16);
	surface_weights_0 = surface_weight(0, surface_a, surface_b, CUSTOM0.b);
	surface_weights_1 = surface_weight(1, surface_a, surface_b, CUSTOM0.b);
	surface_weights_2 = surface_weight(2, surface_a, surface_b, CUSTOM0.b);
	surface_weights_3 = surface_weight(3, surface_a, surface_b, CUSTOM0.b);
	surface_overlays = vec4(CUSTOM0.a, CUSTOM1.rgb);
	surface_rest = vec4(CUSTOM1.a, CUSTOM2.rg, surface_weight(4, surface_a, surface_b, CUSTOM0.b).x);
#endif
	dial_class = INSTANCE_CUSTOM.g;
	vec3 anchor = MODEL_MATRIX[3].xyz;
	detail_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - anchor
		+ mod(anchor, vec3(16.0, 4.6, 16.0)) * 3.17;
	if (detail_kind >= 9) {
		detail_point = VERTEX;
	}
#ifdef PALETTE_CROWN
	crown_vertex(VERTEX, NORMAL);
#endif
	NORMAL = placed_normal(NORMAL, mat3(MODEL_MATRIX), MODEL_NORMAL_MATRIX);
	VERTEX = dial_vertex(VERTEX, dial_anchor(MODEL_MATRIX, INSTANCE_CUSTOM), INSTANCE_CUSTOM);
#ifdef HELD
	if (held_gone(MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX[3].xyz)) {
		VERTEX = vec3(0.0);
	}
#endif
}

// A dusting of snow on what stands in a snowy room, and only a little: tree tops, rock tops,
// wall tops and roofs, never a wall's face. GroundCover keeps a map of the rooms round the
// body, one texel a room -- how much snow lies on its props in red, how high its floor stands
// against the body's in green (within COVER_REACH), and in blue whether only its roof takes it, for a roofed room whose own
// things are indoors -- and says where it lies; with cover_strength at zero, as it is until
// GroundCover runs, nothing is snowy. Materials are shared across rooms, so the room is found
// from where the fragment is rather than from a parameter of the material (cover_texel(): the maps and their lookup are
// ground_cover.gdshaderinc's, which the land's snow reads too).
#include "res://src/shared/world/shaders/ground_cover.gdshaderinc"

global uniform sampler2D cover_map;

bool cover_texel(vec2 xz, out ivec2 texel) {
	texel = ivec2(0);
	if (cover_strength <= 0.0 || cover_cell <= 0.0) {
		return false;
	}
	vec2 size = vec2(textureSize(cover_map, 0));
	vec2 uv = (xz - cover_origin) / (cover_cell * size);
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x >= 1.0 || uv.y >= 1.0) {
		return false;
	}
	texel = ivec2(uv * size);
	return true;
}

// Grid.LEVEL_HEIGHT: how far apart two storeys stand. A roof's lid starts at MapRoof.eave_height(), 4.55
// with the kits installed (MapRoof.BASE, 4.15, without them), above its room's floor, and nothing indoors stands as
// high as COVER_ROOF.
const float COVER_STOREY = 4.6;
const float COVER_ROOF = 3.6;
// A roof's eaves over its floor (at least MapRoof.BASE; 4.55 with the kits, MapRoof.eave_height()) and about how far
// its ridge rises over them (MapRoof.COVERINGS): a roof's coat of snow is thickest towards the ridge.
const float COVER_EAVES = 4.15;
const float COVER_ROOF_RISE = 4.5;

float cover_hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float cover_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cover_hash(i), cover_hash(i + vec2(1.0, 0.0)), f.x),
		mix(cover_hash(i + vec2(0.0, 1.0)), cover_hash(i + vec2(1.0)), f.x), f.y);
}

// The slope of the face being drawn, facing the eye, from how the surface runs across the
// screen. Not the mesh's normal: the packs smooth theirs, and a lid's pieces are stretched to
// fit, which tips their normals sideways -- seen off-screen, no roof took snow by them. Called
// at the top of fragment(), where every fragment of a quad runs it, as derivatives need.
vec3 cover_face(vec3 world, vec3 eye) {
	vec3 face = normalize(cross(dFdx(world), dFdy(world)));
	return dot(face, eye - world) < 0.0 ? -face : face;
}

vec3 surface_snow(vec3 albedo, vec3 world, vec3 face, out bool exposed, out float snow) {
	exposed = false;
	snow = 0.0;
	ivec2 at;
	if (!cover_texel(world.xz, at)) {
		return albedo;
	}
	vec4 texel = texelFetch(cover_map, at, 0);
	bool roof = detail_kind >= 2 && detail_kind <= 4;
	snow = (roof ? texel.a : texel.r) * cover_strength;
	float floor_height = cover_level + (texel.g * 2.0 - 1.0) * COVER_REACH;
	float lowest = floor_height - 0.3 + (texel.b > 0.5 ? COVER_ROOF : 0.0);
	exposed = world.y >= lowest;
	if (!exposed || snow <= 0.001) {
		return albedo;
	}
	if (roof) {
		// On every face of the lid that looks up at all, not only the flatter ones a dusting keeps to, and thicker
		// towards the ridge than at the eaves, where it slides off: deep snow is a whole white roof, some a roof white
		// towards its ridge with the covering showing through below.
		float up = clamp((world.y - floor_height - COVER_EAVES) / COVER_ROOF_RISE, 0.0, 1.0);
		float lying_on = smoothstep(0.15, 0.45, face.y);
		float drift = cover_noise(world.xz * 1.7 + world.y * 0.9) * 0.6 + cover_noise(world.xz * 5.3 - world.y * 1.7) * 0.4;
		float edge = 1.0 - snow * (1.25 + 0.6 * up);
		// A wide edge and a snow that never quite hides the covering: from afar a hard white-on-brown patch reads as
		// stripes on a box (abandoned hovel, 17900 east).
		float coat = smoothstep(edge - 0.3, edge + 0.35, drift);
		return mix(albedo, mix(albedo, vec3(0.66, 0.69, 0.74), 0.85), lying_on * coat);
	}
	// Where it lies it is snow, as on the ground; how much lies is how much of what faces the
	// sky it covers. Seen off-screen, a thin wash over everything only looked grubby.
	float facing = smoothstep(0.45, 0.8, face.y);
	float edge = 1.0 - snow * 1.1;
	// Two scales of patch, fine enough to read as snow caught on a surface rather than paint.
	float grain = cover_noise(world.xz * 3.1 + world.y * 1.3) * 0.65
		+ cover_noise(world.xz * 7.3 - world.y * 2.1) * 0.35;
	float lying = smoothstep(edge, edge + 0.2, grain);
	return mix(albedo, vec3(0.60, 0.63, 0.68), facing * lying);
}

vec3 dusting(vec3 albedo, vec3 world, vec3 face) {
	bool exposed;
	float snow;
	return surface_snow(albedo, world, face, exposed, snow);
}

const uvec3 DETAIL_STEP = uvec3(73856093u, 19349663u, 83492791u);

float detail_hash(ivec3 c) {
	uvec3 point = uvec3(c) * DETAIL_STEP;
	uint h = point.x ^ point.y ^ point.z;
	h ^= h >> 13u;
	h *= 1274126177u;
	h ^= h >> 16u;
	return float(h & 16777215u) / 16777215.0;
}

vec4 detail_corners(uvec4 h) {
	h ^= h >> uvec4(13u);
	h *= uvec4(1274126177u);
	h ^= h >> uvec4(16u);
	return vec4(h & uvec4(16777215u)) / 16777215.0;
}

float detail_noise(vec3 p) {
	ivec3 c = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	uvec3 first = uvec3(c) * DETAIL_STEP;
	uvec3 last = first + DETAIL_STEP;
	uvec4 xy = uvec4(first.x, last.x, first.x, last.x) ^ uvec4(first.yy, last.yy);
	vec4 low = detail_corners(xy ^ uvec4(first.z));
	vec4 high = detail_corners(xy ^ uvec4(last.z));
	vec4 rows = mix(vec4(low.xz, high.xz), vec4(low.yw, high.yw), f.x);
	vec2 planes = mix(rows.xz, rows.yw, f.y);
	return mix(planes.x, planes.y, f.z);
}

#ifndef PALETTE_NO_DETAIL
global uniform sampler2DArray palette_detail : filter_linear_mipmap, repeat_enable;

vec3 surface_detail(vec3 albedo, vec3 world, vec3 face, vec3 eye) {
	vec3 p = detail_point;
	float pixel = length(fwidth(p));
	float h_width = fwidth(p.y);
	vec3 p_ashlar = vec3(p.x, p.y, (p.z - course_depth.x) / course_depth.y);
	vec3 lean = abs(normalize(cross(dFdx(p_ashlar), dFdy(p_ashlar))));
	if (detail_kind <= 0 || textureSize(palette_detail, 0).x <= 4) {
		return albedo;
	}
	float dist = length(world - eye);
	vec2 uv = vec2(0.0);
	float layer = 0.0;
	float fade = 0.0;
	vec3 far_tone = vec3(1.0);
	vec2 rock_uv = (abs(face.y) > 0.7 ? p.xz : vec2(abs(face.x) > abs(face.z) ? p.z : p.x, p.y)) / 3.0;
	vec3 level = cross(vec3(0.0, 1.0, 0.0), face);
	float run = length(level);
	float u_horiz = dot(p, run > 0.05 ? level / run : vec3(1.0, 0.0, 0.0));
	if (detail_kind == 1) {
		layer = 0.0;
		uv = rock_uv;
		fade = (1.0 - smoothstep(14.0, 46.0, dist)) * (1.0 - smoothstep(0.08, 0.3, pixel));
	} else if (detail_kind == 2) {
		layer = 1.0;
		uv = vec2(u_horiz, p.y) / vec2(2.4, 2.4);
		fade = 1.0 - smoothstep(0.12, 0.5, h_width / 0.2);
		far_tone = vec3(0.95);
	} else if (detail_kind == 3) {
		layer = 2.0;
		uv = vec2(u_horiz, p.y) / vec2(2.2, 2.08);
		fade = 1.0 - smoothstep(0.12, 0.5, h_width / 0.2);
		far_tone = vec3(0.96);
	} else if (detail_kind == 4) {
		layer = 3.0;
		uv = vec2(u_horiz, p.y) / vec2(2.88, 2.0);
		fade = 1.0 - smoothstep(0.12, 0.5, h_width / 0.2);
		far_tone = vec3(0.96);
	} else if (detail_kind == 5) {
		layer = 4.0;
		uv = abs(face.y) > 0.7 ? p.xz / vec2(2.5, 3.6) : rock_uv;
		fade = 1.0;
	} else if (detail_kind == 7) {
		layer = 5.0;
		uv = (abs(face.y) > 0.7 ? vec2(p.x + p.z, p.z - p.x) : vec2(abs(face.x) > abs(face.z) + 0.001 ? p.z : p.x, p.y)) / 2.0;
		fade = (1.0 - smoothstep(14.0, 50.0, dist)) * (1.0 - smoothstep(0.08, 0.30, pixel));
	} else if (detail_kind == 8) {
		layer = 6.0;
		uv = vec2(u_horiz, p.y) / vec2(2.72, 2.04);
		fade = (1.0 - smoothstep(16.0, 60.0, dist)) * (1.0 - smoothstep(0.08, 0.30, pixel));
	} else if (detail_kind >= 9) {
		if (course_tile.y > 0.0) {
			p_ashlar.xy = vec2(mod(p_ashlar.x - course_tile.x, course_tile.y) + course_tile.z, mod(p_ashlar.y, course_tile.w) + course_depth.z);
		}
		float along = p_ashlar.x;
		float field = 1.0 - smoothstep(0.001, 0.006, min(abs(p_ashlar.z + 0.55), abs(p_ashlar.z)));
		if (detail_kind == 10) {
			field = 1.0 - smoothstep(0.2, 0.35, lean.y);
			along = lean.x > lean.z * 1.08 ? p_ashlar.z : p_ashlar.x;
		}
		layer = detail_kind == 10 ? 8.0 : 7.0;
		uv = vec2(along, p_ashlar.y - 0.34) / vec2(4.0, 2.76);
		float in_band = step(0.34, p_ashlar.y) * step(p_ashlar.y, 3.79);
		fade = field * in_band * (1.0 - smoothstep(0.08, 0.24, pixel));
	}
	float lod = clamp(log2(max(pixel * 85.0, 1.0)), 0.0, 8.0);
	vec3 tex = textureLod(palette_detail, vec3(uv, layer), lod).rgb;
	vec3 tone = tex * (255.0 / 128.0);
	if (detail_kind == 1) {
		tone = vec3(tex.r * (255.0 / 128.0) + (tex.g - 0.5) * (1.0 - abs(face.y)));
	} else if (detail_kind == 5) {
		float grain_fade = (1.0 - smoothstep(14.0, 46.0, dist)) * (1.0 - smoothstep(0.08, 0.3, pixel));
		float flags_fade = (1.0 - smoothstep(0.05, 0.25, pixel)) * smoothstep(0.6, 0.9, face.y);
		float grain_m = mix(1.0, tex.r * (255.0 / 128.0), grain_fade);
		float flags_m = mix(1.0, tex.g * (255.0 / 128.0), flags_fade);
		tone = vec3(grain_m * flags_m);
	} else if (detail_kind == 8) {
		float mortar = tex.g * (1.0 - smoothstep(0.55, 0.85, abs(face.y)));
		tone = vec3(tex.r * (255.0 / 128.0) - mortar * 0.32);
	}
	return albedo * mix(far_tone, tone, fade);
}
#else
vec3 surface_detail(vec3 albedo, vec3 world, vec3 face, vec3 eye) {
	return albedo;
}
#endif

#include "res://src/runtime/world/shaders/sight_cone.gdshaderinc"

global uniform bool sight_all;
uniform bool stands_free = false;

float prop_amount(vec3 world) {
	return stands_free || sight_all ? sight_amount(world) : 0.0;
}

bool prop_thinned(vec3 world, vec2 pixel) {
	return !stands_free && !sight_all && sight_thinned(world, pixel);
}

const float LEAF_CELL = 0.3;
const float LEAF_GROWTH = 2.5;
const float LEAF_FINE = 0.35;
const float LEAF_PIXEL = 0.05;
const float LEAF_SPREAD = 0.47;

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

bool sight_cleared(vec3 world, vec3 point, vec3 figure, bool level) {
	vec2 lens = lens_point(point, figure, level);
	return leaves_out(prop_amount(world), lens, pixel_width(lens));
}

vec4 palette_albedo(vec2 uv) {
	vec4 texel = use_texture ? texture(source_texture, uv) : vec4(1.0);
	float brightness = dot(texel.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 muted = mix(vec3(brightness), texel.rgb, saturation);
	return vec4(clamp(muted * srgb_in(tint.rgb) * instance_tint.rgb + lift, vec3(0.0), vec3(1.0)),
		texel.a * tint.a);
}

float gloss_grain(bool fine) {
#ifdef PALETTE_NO_DETAIL
	return 0.5;
#else
	float pixel = length(fwidth(detail_point));
	float share = 1.0 - smoothstep(0.03, 0.09, pixel);
	if (!fine || share <= 0.0 || textureSize(palette_detail, 0).x <= 4) {
		return 0.5;
	}
	vec2 uv = (detail_point.xz + detail_point.y * 0.37) / 1.5;
	float lod = clamp(log2(max(pixel * 170.0, 1.0)), 0.0, 8.0);
	float sample_g = textureLod(palette_detail, vec3(uv, 0.0), lod).b;
	return mix(0.5, sample_g, share);
#endif
}

void palette_pbr(inout vec3 albedo, vec3 world, vec3 face, bool fine, out float out_roughness, out float out_specular, out float out_metallic) {
	bool exposed;
	float snow;
	albedo = surface_snow(albedo, world, face, exposed, snow);
	float grain = gloss_grain(fine);
	float luma = dot(albedo, vec3(0.2126, 0.7152, 0.0722));
	float rough = min(base_roughness, 0.88);
	float spec = 0.24;
	float metal = clamp(base_metallic, 0.0, 0.75);
	if (detail_kind == 4) {
		rough = mix(0.54, 0.68, grain);
		spec = 0.44;
	} else if (detail_kind == 3) {
		rough = mix(0.72, 0.84, grain);
		spec = 0.28;
	} else if (detail_kind == 2) {
		rough = mix(0.88, 0.96, grain);
		spec = 0.16;
	} else if (detail_kind == 1 || detail_kind == 5 || detail_kind == 8) {
		rough = mix(0.68, 0.88, grain);
		spec = 0.36;
	} else if (detail_kind == 7) {
		rough = mix(0.64, 0.82, grain);
		spec = 0.26;
	} else {
		float dark_factor = 1.0 - smoothstep(0.08, 0.48, luma);
		rough = clamp(mix(rough, 0.60, dark_factor * 0.45) + (grain - 0.5) * 0.12, 0.24, 0.94);
		spec = mix(0.20, 0.38, dark_factor);
	}
	if (exposed) {
		float rain = land_cover(world.xz).w;
		if (rain > 0.001) {
			float slope_catch = smoothstep(-0.12, 0.48, face.y);
			float wet_here = rain * mix(0.32, 1.0, slope_catch) * (1.0 - smoothstep(0.2, 0.6, snow));
			float wet_rough = detail_kind == 2 ? 0.68 : (detail_kind == 4 ? 0.20 : 0.28);
			albedo *= mix(1.0, 0.78, wet_here);
			rough = mix(rough, wet_rough, wet_here);
			spec = mix(spec, 0.58, wet_here * (detail_kind == 2 ? 0.3 : 1.0));
		}
	}
	out_roughness = rough;
	out_specular = spec;
	out_metallic = metal;
}
