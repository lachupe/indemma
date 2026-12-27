float tri_lerp(float h00, float h10, float h01, float h11, vec2 t, bool even) {
	if (even) {
		return t.x >= t.y ? h00 + t.x * (h10 - h00) + t.y * (h11 - h10) : h00 + t.y * (h01 - h00) + t.x * (h11 - h01);
	}
	return t.x + t.y <= 1.0 ? h00 + t.x * (h10 - h00) + t.y * (h01 - h00)
		: h11 + (1.0 - t.x) * (h01 - h11) + (1.0 - t.y) * (h10 - h11);
}
