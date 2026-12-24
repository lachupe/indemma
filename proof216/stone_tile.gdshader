shader_type spatial;
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/shared/world/shaders/hash_noise.gdshaderinc"
#include "res://src/shared/world/shaders/cover_codecs.gdshaderinc"
#include "res://src/shared/world/shaders/slope_light.gdshaderinc"
#include "res://src/shared/world/shaders/ground_pictures.gdshaderinc"
varying vec3 world_at;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float stone_period = 8.0;
uniform float stone_pixel = 0.01;
uniform int stone_kind = 7;
uniform vec4 stone_wear;
uniform float stone_lot = 0.0;
uniform float stone_grain = 0.0;

float stone_fit(float size) {
	return stone_period / max(1.0, floor(stone_period / size + 0.5));
}

int stone_wrap(int i, float unit) {
	int n = max(1, int(floor(stone_period / unit + 0.5)));
	return i - n * int(floor(float(i) / float(n)));
}

vec4 stones_noise(vec2 uv) {
	return textureLod(noise_map, uv, 0.0);
}

#include "res://src/shared/world/shaders/road_stones.gdshaderinc"

void vertex() {
	world_at = VERTEX;
}

void fragment() {
	vec2 xz = world_at.xz * stone_period;
	vec2 slope;
	vec4 look = road_stones_look(xz, stone_kind, stone_wear.xyz, stone_pixel, slope);
	float scale = stone_period / 4.0;
	vec2 unused;
	float fine = 1.0 - smoothstep(0.06, 0.3, stone_pixel);
	float broad = (1.0 - smoothstep(0.5, 2.2, stone_pixel)) * mix(1.0, 0.2, fine);
	GsHex hex = gs_hex_turned(xz / scale, vec2(stone_pixel / 1.4142 / scale, 0.0), vec2(0.0, stone_pixel / 1.4142 / scale), true);
	vec4 grain = gs_ground(hex, hex, COVER_LAYER_GRANITE, fine, broad, unused);
	vec3 c = look.rgb * mix(vec3(1.0), grain.rgb, stone_grain);
	ALBEDO = to_output(c * 0.25);
	vec2 middle = road_stone_middle(xz, stone_kind);
	float lot = textureLod(noise_map, middle / stone_fit(1.7) + vec2(0.37, 0.61), 0.0).r * 0.65 + textureLod(noise_map, middle / stone_fit(0.85), 0.0).b * 0.35;
	EMISSION = vec3(slope, mix(look.a, lot, stone_lot));
}
