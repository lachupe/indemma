global uniform vec3 house_activity;

float fire_light(int profile, float seed) {
	if (profile < 1 || profile > 3) {
		return 1.0;
	}
	float threshold = 0.08 + seed * 1.1;
	return smoothstep(threshold - 0.08, threshold + 0.08, house_activity[profile - 1]);
}
