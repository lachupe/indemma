global uniform vec4 sight_line;
global uniform vec4 foliage_line;
global uniform vec3 sight_figure;
const float SIGHT_AT_EYE = 0.15;
const float FOLIAGE_CORE = 0.6;
const float PROP_CORE = 0.75;
const float PROP_SPARE = 0.35;
const float PROP_KNEE = 0.375;
const float HOUSE_KNEE = 0.1;
const float HOUSE_WIDE = 1.32;
const float HOUSE_TALL = 1.08;
const float HOUSE_CLEAR = 0.90;
const float HOUSE_SOLID = 1.20;
const float HOUSE_SOLID_SQUARED = 1.44;
const float HOUSE_FAINT = 0.24;
const float HOUSE_SILL = 0.15;

float sight_dither(vec2 pixel) {
	return fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
}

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

float sight_amount(vec3 world) {
	return cone_amount(sight_line.xyz, sight_figure, sight_line.w, world, PROP_CORE, PROP_SPARE);
}

bool sight_thinned(vec3 world, vec2 pixel) {
	if (world.y < sight_figure.y - PROP_KNEE * sight_line.w) {
		return false;
	}
	return sight_dither(pixel) >= mix(1.0, HOUSE_FAINT, sight_amount(world));
}

float foliage_share_amount(vec3 world, float share) {
	return cone_amount(foliage_line.xyz, sight_figure, foliage_line.w * share, world, FOLIAGE_CORE, 0.0);
}

float foliage_amount(vec3 world) {
	return foliage_share_amount(world, 1.0);
}

float house_amount(vec3 world) {
	return world.y < sight_figure.y - HOUSE_KNEE * foliage_line.w ? 0.0 : foliage_amount(world);
}

bool house_shell_blocking(vec3 point, vec3 right, vec2 pixel) {
	if (foliage_line.w <= 0.0) {
		return false;
	}
	float sill = sight_figure.y - HOUSE_SILL * foliage_line.w;
	if (point.y < sill && foliage_line.y > sill) {
		return false;
	}
	vec3 ray = sight_figure - foliage_line.xyz;
	vec3 offset = point - foliage_line.xyz;
	float t = dot(offset, ray) / max(dot(ray, ray), 0.0001);
	if (t <= 0.0 || t >= 1.0) {
		return false;
	}
	float radius = foliage_line.w * (SIGHT_AT_EYE + t);
	vec3 across = offset - ray * t;
	float horizontal = dot(across, right);
	vec3 vertical = across - right * horizontal;
	float d2 = (horizontal * horizontal / (HOUSE_WIDE * HOUSE_WIDE) + dot(vertical, vertical) / (HOUSE_TALL * HOUSE_TALL)) / (radius * radius);
	if (d2 >= HOUSE_SOLID_SQUARED) {
		return false;
	}
	float pattern = sight_dither(pixel);
	return pattern >= mix(HOUSE_FAINT, 1.0, smoothstep(HOUSE_CLEAR, HOUSE_SOLID, sqrt(d2)));
}
