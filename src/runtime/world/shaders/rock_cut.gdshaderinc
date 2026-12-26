float cut_amount(vec3 world, vec3 eye, vec3 focus, float radius) {
	vec3 line = focus - eye;
	float len = length(line);
	if (radius <= 0.0 || len < 5.0) {
		return 0.0;
	}
	float along = dot(world - eye, line) / len;
	if (along <= 0.0 || along >= len) {
		return 0.0;
	}
	float reach = radius * (0.2 + 0.8 * along / len);
	float off = length(world - (eye + line * (along / len)));
	return 1.0 - smoothstep(0.72 * reach, reach, off);
}
