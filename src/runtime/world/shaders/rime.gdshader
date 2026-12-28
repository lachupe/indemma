shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"

uniform float grain = 0.012;
uniform float thickest = 0.7;

varying vec3 at;

float rime_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float rime_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rime_hash(i), rime_hash(i + vec2(1.0, 0.0)), f.x),
		mix(rime_hash(i + vec2(0.0, 1.0)), rime_hash(i + vec2(1.0)), f.x), f.y);
}

float rime_grains(vec2 p, float level) {
	float size = grain * exp2(level);
	return rime_noise(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / size + level * 17.0);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float footprint = sqrt(length(dFdx(at.xz)) * length(dFdy(at.xz)));
	float level = max(0.0, log2(max(footprint, 0.0001) * 1.5 / grain));
	float low = floor(level);
	float blend = level - low;
	float noise = mix(rime_grains(at.xz, low), rime_grains(at.xz, low + 1.0), blend);
	noise = 0.5 + (noise - 0.5) / length(vec2(1.0 - blend, blend));
	float rank = smoothstep(0.08, 0.92, noise);
	float wander = (rime_noise(at.xz * 1.7) - 0.5) * 0.8 + (rime_noise(at.xz * 5.5 + 31.0) - 0.5) * 0.5;
	float density = smoothstep(0.05, 0.75, COLOR.a + wander) * smoothstep(0.0, 0.15, COLOR.a);
	float clump = rime_noise(at.xz / 0.09 + 7.0);
	if (rank >= density * thickest * (0.35 + 1.3 * clump)) {
		discard;
	}
	ALBEDO = to_output(COLOR.rgb * mix(0.93, 1.07, rime_noise(at.xz / (grain * 2.0) + 53.0)));
	ROUGHNESS = 1.0;
}
