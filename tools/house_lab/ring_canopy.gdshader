shader_type spatial;

uniform vec3 haze : source_color = vec3(0.7, 0.78, 0.85);
uniform float haze_distance = 2400.0;
uniform float haze_cap = 0.88;
uniform float river = 0.0;
uniform float river_wide = 95.0;
varying vec3 at;

float lot(vec2 i) {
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
	float far = length(at - CAMERA_POSITION_WORLD);
	float tone = COLOR.r;
	float open = COLOR.a;
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (COLOR.g > 0.5) {
		vec2 p = at.xz / 17.0;
		vec2 cell = floor(p);
		float nearest = 9.0;
		vec2 away = vec2(0.0);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 c = cell + vec2(float(i), float(j));
				vec2 d = p - c - 0.2 - 0.6 * vec2(lot(c), lot(c + 37.0));
				if (dot(d, d) < nearest) {
					nearest = dot(d, d);
					away = d;
					tone = lot(c + 91.0);
				}
			}
		}
		float seen = 1.0 - smoothstep(0.25, 1.1, length(fwidth(p)));
		open = mix(0.75, 1.0 - smoothstep(0.1, 0.75, sqrt(nearest)), seen);
		tone = mix(0.5, tone, seen);
		up = normalize(vec3(away.x * 1.6 * seen, 1.0, away.y * 1.6 * seen));
	}
	float leaf = 0.5 * grain(at.xz / 2.1 + at.y * 0.4) + 0.5 * grain(at.xz / 0.85 - at.y);
	float clump = smoothstep(0.2, 0.8, 0.6 * grain(at.xz / 4.1 + at.y * 0.3 + 11.0) + 0.4 * grain(at.zx / 2.3 - at.y * 0.4));
	float broad = grain(at.xz / 140.0 + 5.0);
	vec3 gold = mix(vec3(0.36, 0.36, 0.055), vec3(0.66, 0.5, 0.06), smoothstep(0.2, 0.8, 0.55 * tone + 0.45 * broad));
	vec3 crown = gold * (0.35 + 0.65 * smoothstep(0.0, 0.7, open)) * (0.7 + 0.6 * leaf) * (0.62 + 0.76 * clump);
	up = normalize(up + 1.5 * vec3(grain(at.xz / 3.6 + 40.0) - 0.5, 0.0, grain(at.xz / 3.6 + 80.0) - 0.5));
	float water = 0.0;
	if (river > 0.0) {
		float middle = river + 70.0 * sin(at.x / 260.0) + 35.0 * sin(at.x / 97.0 + 1.0);
		water = 1.0 - smoothstep(river_wide * 0.5 - 5.0, river_wide * 0.5 + 5.0, abs(at.z - middle) + 14.0 * (grain(at.xz / 30.0) - 0.5));
	}
	float veil = mix(haze_cap * (1.0 - exp(-max(far - 350.0, 0.0) / haze_distance)), 1.0, smoothstep(2500.0, 7500.0, far));
	vec3 silver = mix(haze, vec3(1.0), 0.55);
	ALBEDO = crown * (1.0 - veil) * (1.0 - water);
	EMISSION = mix(haze * veil, silver, water * (1.0 - 0.4 * veil));
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
}
