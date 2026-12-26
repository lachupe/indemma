uniform vec3 cut_focus = vec3(0.0);
uniform float cut_radius = 0.0;

float cut_amount(vec3 world, vec3 eye) {
	vec3 line = cut_focus - eye;
	float len = length(line);
	if (cut_radius <= 0.0 || len < 5.0) {
		return 0.0;
	}
	float along = dot(world - eye, line) / len;
	if (along <= 0.0 || along >= len) {
		return 0.0;
	}
	float reach = cut_radius * (0.2 + 0.8 * along / len);
	float off = length(world - (eye + line * (along / len)));
	return 1.0 - smoothstep(0.72 * reach, reach, off);
}
