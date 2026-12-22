global uniform vec4 foliage_line;
const float FOLIAGE_AT_EYE = 0.15;
const float FOLIAGE_CORE = 0.6;
const float HOUSE_KNEE = 0.1;

float foliage_amount(vec3 world) {
	float radius = foliage_line.w;
	vec3 line = sight_figure - foliage_line.xyz;
	float len = length(line);
	if (radius <= 0.0 || len < 0.001) {
		return 0.0;
	}
	float along = dot(world - foliage_line.xyz, line) / len;
	if (along <= 0.0 || along >= len) {
		return 0.0;
	}
	float reach = radius * (FOLIAGE_AT_EYE + along / len);
	float off = length(world - (foliage_line.xyz + line * (along / len)));
	return 1.0 - smoothstep(FOLIAGE_CORE * reach, reach, off);
}

float house_amount(vec3 world) {
	return world.y < sight_figure.y - HOUSE_KNEE * foliage_line.w ? 0.0 : foliage_amount(world);
}

float bayer4(vec2 at) {
	ivec2 p = ivec2(mod(at, 4.0));
	int index = p.x + p.y * 4;
	int pattern[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(pattern[index]) + 0.5) / 16.0;
}
