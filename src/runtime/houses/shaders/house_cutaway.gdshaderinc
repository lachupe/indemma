global uniform vec4 foliage_line;
global uniform vec3 sight_figure;
instance uniform bool house_cutaway = false;

bool house_blocking(vec3 point) {
	if (!house_cutaway || foliage_line.w <= 0.0) {
		return false;
	}
	vec3 ray = sight_figure - foliage_line.xyz;
	vec3 offset = point - foliage_line.xyz;
	float t = dot(offset, ray) / max(dot(ray, ray), 0.0001);
	if (t <= 0.0 || t >= 1.0) {
		return false;
	}
	float radius = foliage_line.w * (0.15 + t);
	vec3 across = offset - ray * t;
	return dot(across, across) < radius * radius;
}
