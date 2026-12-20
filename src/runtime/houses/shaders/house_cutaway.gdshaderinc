global uniform vec4 foliage_line;
global uniform vec3 sight_figure;
instance uniform bool house_cutaway = false;

bool house_blocking(vec3 point, vec3 right, vec2 pixel) {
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
	// Widen the view horizontally without losing the floor behind the figure.
	// Use a single screen-space threshold through every overlapping skin so
	// the wall, roof and pane fade together in the opaque depth pass.
	float horizontal = dot(across, right);
	vec3 vertical = across - right * horizontal;
	float d2 = (horizontal * horizontal / (1.32 * 1.32) + dot(vertical, vertical) / (1.08 * 1.08)) / (radius * radius);
	if (d2 < 0.81) {
		return true;
	}
	if (d2 >= 1.44) {
		return false;
	}
	float pattern = fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	return pattern >= smoothstep(0.90, 1.20, sqrt(d2));
}
