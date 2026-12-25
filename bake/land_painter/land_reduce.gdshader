shader_type canvas_item;
render_mode blend_disabled;

const int MODE_COLOUR = 0;
const int MODE_MEAN = 1;
const int MODE_OWNER = 2;
const int MODE_WORDS = 3;
const int MODE_CLIFF = 4;
const int MODE_SPOTS = 5;
const int MODE_RATIO = 6;
const int WORD_NONE = 127;
const int WORD_COVERED = -2;
const float WORD_STEPS = 127.0;
const float SPOT_STEPS = 32.0;
const int OWNERS = 10;

uniform sampler2D source : filter_nearest, repeat_disable;
uniform sampler2D source_b : filter_nearest, repeat_disable;
uniform sampler2D reference : filter_nearest, repeat_disable;
uniform sampler2D state : filter_nearest, repeat_disable;
uniform int mode = 0;
uniform int block = 1;
uniform int reference_block = 1;
uniform ivec4 ids = ivec4(-1);
uniform vec4 gains = vec4(0.0);
uniform bool use_state = false;

vec3 to_light(vec3 c) {
	return mix(c / 12.92, pow((max(c, vec3(0.0)) + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec3 to_shown(vec3 x) {
	x = max(x, vec3(0.0));
	return mix(x * 12.92, 1.055 * pow(x, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), x));
}

int byte_of(float v) {
	return int(floor(v * 255.0 + 0.5));
}

vec4 shares_of_word(vec4 texel) {
	int first = byte_of(texel.r) - 128;
	int second = byte_of(texel.g) - 128;
	float ratio = clamp(float(byte_of(texel.b) - 128) / WORD_STEPS, 0.0, 1.0);
	float own = second == WORD_NONE ? 1.0 : ratio;
	vec4 out_shares = vec4(0.0);
	for (int c = 0; c < 4; c++) {
		int id = ids[c];
		if (id == WORD_COVERED) {
			out_shares[c] = first == WORD_NONE ? 0.0 : 1.0;
		} else if (id >= 0) {
			out_shares[c] = (first == id ? own : 0.0) + (second == id && second != WORD_NONE ? 1.0 - ratio : 0.0);
		}
	}
	return out_shares;
}

void fragment() {
	ivec2 at = ivec2(FRAGCOORD.xy) * block;
	float count = float(block * block);
	vec4 total = vec4(0.0);
	int owners[OWNERS];
	for (int i = 0; i < OWNERS; i++) {
		owners[i] = 0;
	}
	for (int y = 0; y < block; y++) {
		for (int x = 0; x < block; x++) {
			ivec2 p = at + ivec2(x, y);
			vec4 texel = texelFetch(source, p, 0);
			if (mode == MODE_COLOUR) {
				total += vec4(to_light(texel.rgb), 0.0);
			} else if (mode == MODE_MEAN) {
				total += texel;
			} else if (mode == MODE_OWNER) {
				owners[clamp(byte_of(texel.a), 0, OWNERS - 1)] += 1;
			} else if (mode == MODE_WORDS) {
				total += shares_of_word(texel);
			} else if (mode == MODE_CLIFF) {
				total += vec4(to_light(texel.rgb) * texel.a, texel.a);
			} else if (mode == MODE_SPOTS) {
				vec4 told = texelFetch(source_b, p, 0);
				for (int c = 0; c < 4; c++) {
					float share = 0.0;
					for (int k = 0; k < 4; k++) {
						share += int(floor(texel[k] * SPOT_STEPS + 0.5)) == ids[c] ? told[k] : 0.0;
					}
					total[c] += share;
				}
			} else if (mode == MODE_RATIO) {
				int reach = reference_block;
				vec3 held = vec3(0.0);
				for (int v = 0; v < reach; v++) {
					for (int u = 0; u < reach; u++) {
						held += texelFetch(reference, p * reach + ivec2(u, v), 0).rgb;
					}
				}
				held /= float(reach * reach);
				vec3 other = texelFetch(source_b, p, 0).rgb;
				vec3 ratio = (gains.x * texel.rgb + gains.y * other + gains.z * held) / max(held, vec3(1e-3));
				float value = clamp((ratio.r + ratio.g + ratio.b) / 3.0, 0.0, 1.0);
				total.r += value * (use_state ? texelFetch(state, p, 0).r : 1.0);
			}
		}
	}
	if (mode == MODE_COLOUR) {
		COLOR = vec4(to_shown(total.rgb / count), 1.0);
	} else if (mode == MODE_OWNER) {
		int best = 0;
		for (int i = 1; i < OWNERS; i++) {
			best = owners[i] > owners[best] ? i : best;
		}
		COLOR = vec4(float(best) / 255.0, 0.0, 0.0, 1.0);
	} else if (mode == MODE_CLIFF) {
		COLOR = vec4(to_shown(total.rgb / max(total.a, 1e-6)), total.a / count);
	} else if (mode == MODE_RATIO) {
		COLOR = vec4(total.r / count, 0.0, 0.0, 1.0);
	} else {
		COLOR = total / count;
	}
}
