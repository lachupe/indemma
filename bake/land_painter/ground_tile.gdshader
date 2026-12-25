shader_type spatial;
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/shared/world/shaders/hash_noise.gdshaderinc"
#include "res://src/shared/world/shaders/cover_codecs.gdshaderinc"
#include "res://src/shared/world/shaders/ground_pictures.gdshaderinc"
varying vec3 world_at;
uniform int tile_layer;
uniform float tile_period;
uniform float tile_scale;
uniform float tile_pixel;
uniform float tile_road;
uniform float tile_square;
uniform ivec3 fine_lattice;
uniform ivec3 broad_lattice;

void tile_corner(ivec2 v, vec2 p, ivec3 lattice, float scale, float pixel, out vec2 at, out vec2 turn, out vec2 ddx, out vec2 ddy) {
	int around = int(floor(float(v.x) / float(lattice.x)));
	int down = v.y + around * lattice.y;
	ivec2 wrapped = ivec2(v.x - around * lattice.x, down - int(floor(float(down) / float(lattice.z))) * lattice.z);
	vec2 middle = vec2(float(v.x) / float(lattice.x), (float(v.y) + float(lattice.y) * float(v.x) / float(lattice.x)) / float(lattice.z));
	gs_cell(wrapped, (p - middle) * tile_period / scale, vec2(pixel / scale, 0.0), vec2(0.0, pixel / scale), at, turn, ddx, ddy);
}

GsHex tile_hex(vec2 p, ivec3 lattice, float scale, float pixel) {
	GsHex g;
	if (tile_square > 0.5) {
		return gs_hex_turned(p * tile_period / scale, vec2(pixel / scale, 0.0), vec2(0.0, pixel / scale), true);
	}
	vec2 skewed = vec2(float(lattice.x) * p.x, float(lattice.z) * p.y - float(lattice.y) * p.x);
	ivec2 corner_cell = ivec2(floor(skewed));
	vec3 f = vec3(fract(skewed), 0.0);
	f.z = 1.0 - f.x - f.y;
	float s = step(0.0, -f.z);
	float s2 = 2.0 * s - 1.0;
	g.w = vec3(-f.z * s2, s - f.y * s2, s - f.x * s2);
	tile_corner(corner_cell + ivec2(int(s)), p, lattice, scale, pixel, g.uv0, g.t0, g.dx0, g.dy0);
	tile_corner(corner_cell + ivec2(int(s), 1 - int(s)), p, lattice, scale, pixel, g.uv1, g.t1, g.dx1, g.dy1);
	tile_corner(corner_cell + ivec2(1 - int(s), int(s)), p, lattice, scale, pixel, g.uv2, g.t2, g.dx2, g.dy2);
	return g;
}

void vertex() {
	world_at = VERTEX;
}

void fragment() {
	vec2 p = world_at.xz;
	vec2 slope;
	float fine = 1.0 - smoothstep(0.06, 0.3, tile_pixel);
	float broad = 1.0 - smoothstep(0.5, 2.2, tile_pixel);
	broad *= tile_road > 0.5 ? mix(1.0, 0.2, fine) : 1.0;
	float broad_scale = tile_scale * (tile_road > 0.5 ? 4.3 : GS_TILE_BROAD / GS_TILE);
	vec4 g = gs_ground(tile_hex(p, fine_lattice, tile_scale, tile_pixel), tile_hex(p, broad_lattice, broad_scale, tile_pixel), tile_layer, fine, broad, slope);
	ALBEDO = to_output(g.rgb * 0.25);
	EMISSION = vec3(slope, g.a);
}
