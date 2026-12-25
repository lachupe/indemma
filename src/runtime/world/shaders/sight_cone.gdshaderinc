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
