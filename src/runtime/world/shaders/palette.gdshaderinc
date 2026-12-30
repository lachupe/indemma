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
varying vec2 surface_dirt_crystal;
varying float surface_mark;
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

void vertex() {
#ifdef TUFT_SINK
	VERTEX *= tuft_keep(MODEL_MATRIX[3].xyz, INV_VIEW_MATRIX[3].xyz);
#endif
	instance_tint = COLOR;
#ifdef PALETTE_SURFACES
	int surface_a = clamp(int(round(CUSTOM0.r * 255.0)), 0, 15);
	int surface_b = clamp(int(round(CUSTOM0.g * 255.0)), 0, 15);
	surface_weights_0 = surface_weight(0, surface_a, surface_b, CUSTOM0.b);
	surface_weights_1 = surface_weight(1, surface_a, surface_b, CUSTOM0.b);
	surface_weights_2 = surface_weight(2, surface_a, surface_b, CUSTOM0.b);
	surface_weights_3 = surface_weight(3, surface_a, surface_b, CUSTOM0.b);
	surface_overlays = vec4(CUSTOM0.a, CUSTOM1.rgb);
	surface_dirt_crystal = vec2(CUSTOM1.a, CUSTOM2.r);
	surface_mark = CUSTOM2.g;
#endif
	dial_class = INSTANCE_CUSTOM.g;
	vec3 anchor = MODEL_MATRIX[3].xyz;
	detail_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - anchor
		+ mod(anchor, vec3(16.0, 4.6, 16.0)) * 3.17;
	if (detail_kind == 9 || detail_kind == 10) {
		detail_point = VERTEX;
	}
	if (detail_kind == 11) {
		detail_point = vec3(UV, 0.0);
	}
#ifdef PALETTE_CROWN
	crown_vertex(VERTEX, NORMAL);
#endif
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

vec3 surface_detail(vec3 albedo, vec3 world, vec3 face, vec3 eye) {
	if (detail_kind <= 0) {
		return albedo;
	}
	vec3 p = detail_point;
	float pixel = length(fwidth(p));
	if (detail_kind == 1) {
		float near = (1.0 - smoothstep(14.0, 46.0, length(world - eye)))
			* (1.0 - smoothstep(0.08, 0.3, pixel));
		if (near <= 0.0) {
			return albedo;
		}
		float fine = detail_noise(p * 3.1) * 0.6
			+ mix(0.5, detail_noise(p * 8.3), 1.0 - smoothstep(0.03, 0.09, pixel)) * 0.4;
		float broad = detail_noise(p * 0.55);
		float band = abs(fract(p.y * 1.3 + broad * 0.8) - 0.5);
		float strata = (smoothstep(0.1, 0.4, band) - 0.5) * (1.0 - abs(face.y))
			* smoothstep(0.35, 0.65, detail_noise(p * 0.35 + 2.0));
		float crack = (1.0 - smoothstep(0.008, 0.024, abs(detail_noise(p * 1.9 + 7.3) - 0.5)))
			* smoothstep(0.62, 0.8, detail_noise(p * 0.9 + 3.1));
		float shade = 1.0 + (fine - 0.5) * 0.18 + (broad - 0.5) * 0.12 + strata * 0.1 - crack * 0.14;
		return albedo * mix(1.0, shade, near);
	}
	if (detail_kind == 5) {
		float near = (1.0 - smoothstep(14.0, 46.0, length(world - eye))) * (1.0 - smoothstep(0.08, 0.3, pixel));
		float grain = near > 0.0 ? 1.0 + ((detail_noise(p * 3.1) * 0.6 + detail_noise(p * 8.3) * 0.4) - 0.5) * 0.16 * near : 1.0;
		float fade = 1.0 - smoothstep(0.05, 0.25, pixel);
		float flags = 1.0;
		if (fade > 0.0) {
			float course = floor(p.z / 0.9);
			float slide = p.x / 1.25 + mod(course, 2.0) * 0.5 + detail_hash(ivec3(int(course), 5, 17)) * 0.35;
			float tone = detail_hash(ivec3(int(floor(slide)), int(course), 23));
			float edge = min(min(fract(slide), 1.0 - fract(slide)) * 1.25, min(fract(p.z / 0.9), 1.0 - fract(p.z / 0.9)) * 0.9);
			float joint = 1.0 - smoothstep(0.0, 0.05, edge);
			flags = 1.0 + ((tone - 0.5) * 0.14 - joint * 0.22) * fade;
		}
		return albedo * grain * mix(1.0, flags, smoothstep(0.6, 0.9, face.y));
	}
	if (detail_kind == 6) {
		float near = (1.0 - smoothstep(16.0, 58.0, length(world - eye))) * (1.0 - smoothstep(0.08, 0.32, pixel));
		if (near <= 0.0) {
			return albedo;
		}
		float stucco = detail_noise(p * 4.5) * 0.55 + detail_noise(p * 13.0) * 0.45;
		float patch = detail_noise(p * 0.75 + vec3(2.3, 0.0, 5.1));
		float streak = detail_noise(vec3(p.x * 2.2, p.y * 0.45, p.z * 2.2));
		float shade = 1.0 + (stucco - 0.5) * 0.14 + (patch - 0.5) * 0.16 + (streak - 0.5) * 0.08;
		return albedo * mix(1.0, shade, near);
	}
	if (detail_kind == 7) {
		float near = (1.0 - smoothstep(14.0, 50.0, length(world - eye))) * (1.0 - smoothstep(0.08, 0.30, pixel));
		if (near <= 0.0) {
			return albedo;
		}
		vec3 g = vec3(p.x * 2.4 + p.z * 2.4, p.y * 14.0, (p.z - p.x) * 14.0);
		float fiber = detail_noise(g) * 0.6 + detail_noise(g * 2.3) * 0.4;
		float broad = detail_noise(p * 1.1);
		float shade = 1.0 + (fiber - 0.5) * 0.22 + (broad - 0.5) * 0.14;
		return albedo * mix(1.0, shade, near);
	}
	if (detail_kind == 9 || detail_kind == 10) {
		p.z = (p.z - course_depth.x) / course_depth.y;
		vec3 lean = abs(normalize(cross(dFdx(p), dFdy(p))));
		if (course_tile.y > 0.0) {
			p.xy = vec2(mod(p.x - course_tile.x, course_tile.y) + course_tile.z, mod(p.y, course_tile.w) + course_depth.z);
		}
		float along = p.x;
		float field = 1.0 - smoothstep(0.001, 0.006, min(abs(p.z + 0.55), abs(p.z)));
		if (detail_kind == 10) {
			field = 1.0 - smoothstep(0.2, 0.35, lean.y);
			along = lean.x > lean.z * 1.08 ? p.z : p.x;
		}
		float near = field * (1.0 - smoothstep(0.08, 0.24, pixel));
		if (near <= 0.0 || p.y <= 0.34 || p.y >= 3.79) {
			return albedo;
		}
		float row = (p.y - 0.34) / 0.69;
		vec2 cell = vec2(along * 0.75 + 0.5 * mod(floor(row), 2.0), row);
		vec2 edge = (0.5 - abs(fract(cell) - 0.5)) * vec2(1.33333, 0.69);
		float width = max(0.026, pixel * 0.6);
		float joint = (1.0 - smoothstep(0.0, width, min(edge.x, edge.y))) * 0.026 / width;
		float column = detail_kind == 10 ? mod(floor(cell.x), 3.0) : floor(cell.x);
		float tone = detail_hash(ivec3(int(column), int(floor(cell.y)), 19)) - 0.5;
		float fleck = detail_noise(p * 8.0) - 0.5;
		vec3 stone = vec3(1.0 + fleck * 0.17 - joint * 0.42) + tone * vec3(0.12, 0.16, 0.23);
		return albedo * mix(vec3(1.0), stone, near);
	}
	if (detail_kind == 8) {
		float near = (1.0 - smoothstep(16.0, 60.0, length(world - eye))) * (1.0 - smoothstep(0.08, 0.30, pixel));
		if (near <= 0.0) {
			return albedo;
		}
		vec3 level_m = cross(vec3(0.0, 1.0, 0.0), face);
		float run_m = length(level_m);
		vec3 along_m = run_m > 0.05 ? level_m / run_m : vec3(1.0, 0.0, 0.0);
		float u_m = dot(p, along_m);
		float row_h = 0.34;
		float col_w = 0.68;
		float row_m = floor(p.y / row_h);
		float slide_m = u_m / col_w + mod(row_m, 2.0) * 0.5 + detail_hash(ivec3(int(row_m), 9, 13)) * 0.28;
		float block_tone = detail_hash(ivec3(int(floor(slide_m)), int(row_m), 31));
		float fy = fract(p.y / row_h);
		float fx = fract(slide_m);
		float mortar_y = 1.0 - smoothstep(0.0, 0.09, min(fy, 1.0 - fy));
		float mortar_x = 1.0 - smoothstep(0.0, 0.06, min(fx, 1.0 - fx));
		float mortar = clamp(mortar_y + mortar_x, 0.0, 1.0) * (1.0 - smoothstep(0.55, 0.85, abs(face.y)));
		float micro = detail_noise(p * 6.5) * 0.55 + detail_noise(p * 14.0) * 0.45;
		float shade = 1.0 + (block_tone - 0.5) * 0.22 + (micro - 0.5) * 0.14 - mortar * 0.32;
		return albedo * mix(1.0, shade, near);
	}
	if (detail_kind == 11) {
		float near = (1.0 - smoothstep(20.0, 70.0, length(world - eye))) * (1.0 - smoothstep(0.1, 0.4, pixel));
		if (near <= 0.0) {
			return albedo;
		}
		float row = p.y / 0.69;
		vec2 cell = vec2(p.x * 0.75 + 0.5 * mod(floor(row), 2.0), row);
		vec2 edge = (0.5 - abs(fract(cell) - 0.5)) * vec2(1.33333, 0.69);
		float width = max(0.026, pixel * 0.6);
		float joint = (1.0 - smoothstep(0.0, width, min(edge.x, edge.y))) * 0.026 / width;
		float tone = detail_hash(ivec3(ivec2(floor(cell)), 19)) - 0.5;
		float grain = detail_noise(p * 6.5) * 0.55 + detail_noise(p * 14.0) * 0.45 - 0.5;
		return albedo * mix(1.0, 1.0 + tone * 0.18 + grain * 0.15 - joint * 0.42, near);
	}
	float h = p.y;
	float fade = 1.0 - smoothstep(0.12, 0.5, fwidth(h) / 0.2);
	if (fade <= 0.0) {
		return detail_kind == 2 ? albedo * 0.95 : albedo * 0.96;
	}
	vec3 level = cross(vec3(0.0, 1.0, 0.0), face);
	float run = length(level);
	vec3 along = run > 0.05 ? level / run : vec3(1.0, 0.0, 0.0);
	float u = dot(p, along);
	if (detail_kind == 2) {
		float straw = detail_noise(vec3(u * 10.0, h * 1.3, 1.0)) * 0.6 + detail_noise(vec3(u * 26.0, h * 2.8, 5.0)) * 0.4;
		float layer = fract(h / 0.8 + detail_noise(vec3(u * 0.7, 0.0, 9.0)) * 0.4);
		float shade = 0.95 + (straw - 0.5) * 0.2 * fade - (1.0 - smoothstep(0.0, 0.2, layer)) * 0.09 * fade;
		return albedo * shade;
	}
	float rise = detail_kind == 3 ? 0.26 : 0.2;
	float width = detail_kind == 3 ? 0.55 : 0.72;
	float row = floor(h / rise);
	float slide = u / width + mod(row, 2.0) * 0.5 + detail_hash(ivec3(int(row), 3, 11)) * 0.3;
	float piece = floor(slide);
	float tone = detail_hash(ivec3(int(piece), int(row), detail_kind));
	vec2 f = vec2(fract(slide), fract(h / rise));
	float joint = 1.0 - smoothstep(0.0, 0.07, min(f.x, 1.0 - f.x));
	float shadow = smoothstep(0.72, 1.0, f.y);
	float butt = 1.0 - smoothstep(0.0, 0.1, f.y);
	float shade = 0.96 + ((tone - 0.5) * 0.2 - shadow * 0.2 - joint * 0.14 + butt * 0.05) * fade;
	vec3 cast = detail_kind == 4 ? mix(vec3(0.97, 0.99, 1.03), vec3(1.03, 1.0, 0.96), tone) : vec3(1.0);
	return albedo * shade * mix(vec3(1.0), cast, fade);
}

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
	float share = 1.0 - smoothstep(0.03, 0.09, length(fwidth(detail_point)));
	if (!fine || share <= 0.0) {
		return 0.5;
	}
	return mix(0.5, detail_noise(detail_point * 2.4) * 0.65 + detail_noise(detail_point * 6.7) * 0.35, share);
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
	} else if (detail_kind == 6) {
		rough = mix(0.84, 0.94, grain);
		spec = 0.18;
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
