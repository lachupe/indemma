float land_grain(float pixel, float broad, float water, float road, float atlas) {
	float spread = smoothstep(0.12, 0.7, pixel) * (1.0 - smoothstep(1.5, 3.0, pixel));
	float land = (1.0 - max(water, road)) * (1.0 - atlas);
	return 1.0 + (broad - 0.475) * 0.24 * spread * land;
}
