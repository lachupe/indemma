uniform vec2 wedge_apex = vec2(0.0);
uniform vec2 wedge_side = vec2(0.0);
uniform vec2 wedge_facing = vec2(1.0, 0.0);
uniform float wedge_cos = 0.866;
uniform float wedge_lip = 2.0;
uniform vec2 wedge_half = vec2(0.0);
bool outside_wedge(vec2 p) {
	if (wedge_half.x > 0.0) {
		return length(max(abs(p - wedge_apex) - wedge_half, vec2(0.0))) < wedge_lip;
	}
	vec2 v = p - wedge_apex;
	return dot(p - wedge_side, wedge_facing) < wedge_lip || dot(v, wedge_facing) < wedge_cos * length(v);
}
