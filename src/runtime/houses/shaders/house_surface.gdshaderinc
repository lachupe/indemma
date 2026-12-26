uniform sampler2DArray albedo_height : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normal_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float layer = 0.0;
uniform float metres = 2.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float rough = 0.9;
uniform float bump = 1.0;
uniform float painted_coat = 0.0;
uniform float even = 0.0;

float hs_hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float hs_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hs_hash(i), hs_hash(i + vec2(1.0, 0.0)), u.x), mix(hs_hash(i + vec2(0.0, 1.0)), hs_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float hs_macro(vec3 p) {
	vec2 q = p.xz + p.y * vec2(0.37, 0.61);
	return hs_noise(q / 9.0) * 0.6 + hs_noise(q / 3.1 + 17.0) * 0.3 + hs_noise(q / 1.3 + 41.0) * 0.1;
}

vec3 hs_weights(vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	return w / (w.x + w.y + w.z);
}
