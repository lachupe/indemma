shader_type spatial;

uniform vec3 stone : source_color = vec3(0.42, 0.42, 0.43);
uniform float polish : hint_range(0.0, 1.0) = 0.45;

uniform float gain = 1.0;

varying vec3 place;

float grain_hash(vec3 cell) {
	vec3 mixed = fract(cell * vec3(0.1031, 0.1030, 0.0973));
	mixed += dot(mixed, mixed.yxz + 33.33);
	return fract((mixed.x + mixed.y) * mixed.z);
}

float grain(vec3 point) {
	vec3 cell = floor(point);
	vec3 part = fract(point);
	part = part * part * (3.0 - 2.0 * part);
	float low = mix(
		mix(grain_hash(cell), grain_hash(cell + vec3(1.0, 0.0, 0.0)), part.x),
		mix(grain_hash(cell + vec3(0.0, 1.0, 0.0)), grain_hash(cell + vec3(1.0, 1.0, 0.0)), part.x), part.y);
	float high = mix(
		mix(grain_hash(cell + vec3(0.0, 0.0, 1.0)), grain_hash(cell + vec3(1.0, 0.0, 1.0)), part.x),
		mix(grain_hash(cell + vec3(0.0, 1.0, 1.0)), grain_hash(cell + vec3(1.0, 1.0, 1.0)), part.x), part.y);
	return mix(low, high, part.z);
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec3 leaning = mat3(vec3(0.80, 0.36, -0.48), vec3(-0.60, 0.48, -0.64), vec3(0.0, 0.80, 0.60)) * place;
	float cloud = grain(leaning * 0.55) * 0.6 + grain(leaning * 1.7 + 9.1) * 0.4;
	float bend = grain(leaning * 0.8 + 21.0) * 1.8;
	float streak = grain(vec3(leaning.x * 0.35, leaning.y * 4.2 + bend, leaning.z * 0.35) + 4.0);
	float seam = grain(vec3(leaning.x * 0.5, leaning.y * 1.3 + bend, leaning.z * 0.5) + 40.0);
	float vein = 1.0 - smoothstep(0.0, 0.035, abs(seam - 0.5));
	float close = 1.0 - smoothstep(0.02, 0.09, length(fwidth(place)));
	float crystal = (grain(leaning * 19.0) - 0.5) * close;
	float tone = 0.72 + cloud * 0.36 + (streak - 0.5) * 0.3 + crystal * 0.35;
	ALBEDO = stone * COLOR.rgb * gain * (tone + vein * 0.22 * cloud);
	ROUGHNESS = clamp(polish + (cloud - 0.5) * 0.16 + crystal * 0.1, 0.2, 1.0);
	SPECULAR = 0.55;
}
