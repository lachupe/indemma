shader_type spatial;
render_mode cull_disabled, shadows_disabled;

#include "res://src/runtime/world/shaders/far_haze.gdshaderinc"

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float veil = veil_at(length(at - CAMERA_POSITION_WORLD));
	float ripple = 0.5 + 0.25 * sin(at.x / 7.0 + 2.0 * sin(at.z / 19.0)) + 0.25 * sin(at.z / 5.0 + at.x / 23.0);
	ALBEDO = vec3(0.03, 0.04, 0.045) * (1.0 - veil);
	EMISSION = mix(mix(haze, vec3(1.0), 0.45) * (0.82 + 0.18 * ripple), haze, veil);
	ROUGHNESS = 0.2;
}
