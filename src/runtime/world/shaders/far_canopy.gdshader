shader_type spatial;
render_mode shadows_disabled;

#include "res://src/runtime/world/shaders/far_haze.gdshaderinc"

varying vec3 at;

float lot(vec2 i) {
	i = mod(i, 512.0);
	return fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5453);
}

float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(lot(i), lot(i + vec2(1.0, 0.0)), f.x), mix(lot(i + vec2(0.0, 1.0)), lot(i + vec2(1.0)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float veil = veil_at(length(at - CAMERA_POSITION_WORLD));
	vec2 p = at.xz / 17.0;
	vec2 cell = floor(p);
	float nearest = 9.0;
	float tone = 0.5;
	vec2 away = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			vec2 d = p - c - 0.15 - 0.7 * vec2(lot(c), lot(c + 37.0));
			if (dot(d, d) < nearest) {
				nearest = dot(d, d);
				away = d;
				tone = lot(c + 91.0);
			}
		}
	}
	float seen = 1.0 - smoothstep(0.2, 0.9, length(fwidth(p)));
	float crown = mix(0.72, 1.0 - smoothstep(0.05, 0.75, sqrt(nearest)), seen);
	tone = mix(0.45, tone, seen);
	float broad = grain(at.xz / 210.0 + 5.0) * 0.6 + grain(at.xz / 83.0) * 0.4;
	vec3 leaf = mix(vec3(0.27, 0.29, 0.07), vec3(0.42, 0.36, 0.085), smoothstep(0.15, 0.75, 0.4 * tone + 0.6 * broad));
	leaf *= (0.55 + 0.45 * crown) * (0.8 + 0.4 * broad);
	vec3 grass = mix(vec3(0.13, 0.16, 0.045), vec3(0.2, 0.2, 0.065), grain(at.xz / 9.0));
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	up = normalize(up + vec3(away.x, 0.0, away.y) * 1.1 * seen * COLOR.r);
	ALBEDO = mix(grass, leaf, COLOR.r) * (1.0 - veil);
	EMISSION = haze * veil;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
}
