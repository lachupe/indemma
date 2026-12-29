global uniform vec4 sight_line;
global uniform vec4 foliage_line;
global uniform vec3 sight_figure;
const float SIGHT_AT_EYE = 0.15;
const float FOLIAGE_CORE = 0.6;
const float PROP_CORE = 0.75;
const float PROP_SPARE = 0.35;
const float PROP_KNEE = 0.375;
const float LENS_KNEE = 0.1;

uniform bool lens_on = false;

float cone_amount(vec3 eye, vec3 target, float radius, vec3 world, float core, float spare) {
	vec3 line = target - eye;
	float len = length(line);
	if (radius <= 0.0 || len < 0.001) {
		return 0.0;
	}
	float along = dot(world - eye, line) / len;
	if (along <= 0.0 || along >= len - spare * radius) {
		return 0.0;
	}
	float reach = radius * (SIGHT_AT_EYE + along / len);
	float off = length(world - (eye + line * (along / len)));
	return 1.0 - smoothstep(core * reach, reach, off);
}

bool in_cone(vec3 eye, vec3 target, float radius, vec3 world, float spare) {
	vec3 line = target - eye;
	float len = length(line);
	if (radius <= 0.0 || len < 0.001) {
		return false;
	}
	float along = dot(world - eye, line) / len;
	if (along <= 0.0 || along >= len - spare * radius) {
		return false;
	}
	return length(world - (eye + line * (along / len))) < radius * (SIGHT_AT_EYE + along / len);
}

bool lens_reaches(vec3 world) {
	return world.y >= sight_figure.y - LENS_KNEE * foliage_line.w
		&& in_cone(foliage_line.xyz, sight_figure, foliage_line.w, world, 0.0);
}

bool lens_opens(vec3 world) {
	return lens_on && lens_reaches(world);
}

float sight_amount(vec3 world) {
	return cone_amount(sight_line.xyz, sight_figure, sight_line.w, world, PROP_CORE, PROP_SPARE);
}

bool prop_reaches(vec3 world) {
	return in_cone(sight_line.xyz, sight_figure, sight_line.w, world, PROP_SPARE);
}

bool prop_over_knee(vec3 world) {
	return world.y >= sight_figure.y - PROP_KNEE * sight_line.w && prop_reaches(world);
}

float foliage_share_amount(vec3 world, float share) {
	return cone_amount(foliage_line.xyz, sight_figure, foliage_line.w * share, world, FOLIAGE_CORE, 0.0);
}

float foliage_amount(vec3 world) {
	return foliage_share_amount(world, 1.0);
}
