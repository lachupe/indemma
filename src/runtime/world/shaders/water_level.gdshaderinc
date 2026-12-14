global uniform sampler2D water_level_near : filter_nearest;
global uniform vec4 water_level_rect;
const float WATER_DRY = -10000.0;

float water_level_at(vec2 xz, vec2 origin_cell) {
	if (water_level_rect.w < 0.5) {
		return WATER_DRY;
	}
	vec2 cell = vec2(xz.x / 16.0 + origin_cell.x, -xz.y / 16.0 + origin_cell.y);
	vec2 uv = vec2(cell.x - water_level_rect.x, water_level_rect.y - cell.y) / water_level_rect.z;
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) {
		return WATER_DRY;
	}
	return textureLod(water_level_near, uv, 0.0).r;
}

float water_wet(float ground, float level, float shore) {
	if (level <= WATER_DRY + 1.0) {
		return 0.0;
	}
	return 1.0 - smoothstep(level, level + shore, ground);
}
