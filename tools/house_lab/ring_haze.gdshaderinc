uniform vec3 haze : source_color = vec3(0.7, 0.78, 0.85);
uniform float haze_distance = 1900.0;

float veil_at(float far) {
	return mix(0.9 * (1.0 - exp(-max(far - 260.0, 0.0) / haze_distance)), 1.0, smoothstep(3000.0, 8200.0, far));
}
