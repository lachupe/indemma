vec2 foam_split(float foam, float ocean) {
	float told = foam * ocean;
	return vec2(told, foam - told);
}
