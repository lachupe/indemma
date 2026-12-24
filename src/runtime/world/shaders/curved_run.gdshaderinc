uniform vec3 curve = vec3(0.0, 1.0, 1000.0);

varying float outward;

vec3 curved_way(vec3 point, vec3 normal) {
	if (curve.x <= 0.0) {
		return normal;
	}
	float turn = point.x * curve.y / curve.x;
	return vec3(cos(turn) * normal.x + sin(turn) * normal.z, normal.y, cos(turn) * normal.z - sin(turn) * normal.x);
}

vec3 curved_point(vec3 point) {
	outward = point.z;
	if (curve.x <= 0.0) {
		return vec3(point.x * curve.y, point.y, point.z);
	}
	float turn = point.x * curve.y / curve.x;
	return vec3(sin(turn) * (curve.x + point.z), point.y, cos(turn) * (curve.x + point.z));
}

bool cut_away() {
	return outward > curve.z;
}
