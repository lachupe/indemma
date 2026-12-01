// The reaches' water levels round the focus (render step R4, WaterReaches.publish_levels()), for the land's shader to paint the bed
// and the wet shore by the height test `ground < level` (render.md 4.3) instead of the classes' blue, which runs up the banks and
// the cliffs. `water_level_near` is RF, one texel a fine point (8 a cell), the reach's level or WATER_DRY; `water_level_rect` its
// west and north edges in cells, its size in cells and 1 when set (GroundHeight.near_rect()'s convention). World XZ to cells as
// world_surface.gdshaderinc's world_uv() (needs its world_origin).
global uniform sampler2D water_level_near : filter_nearest;
global uniform vec4 water_level_rect;
const float WATER_DRY = -10000.0;

// The level of the water at a point of the world (XZ), or WATER_DRY where there is none (or outside the window).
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

// How wet the ground is at `ground` under the water at `level`: 1 under the water (the bed), easing to 0 at `shore` over it (the
// wet shore), 0 where there is no water. Read the level from the point's own texel and its neighbours, so the shore band reaches
// a point or two up the bank.
float water_wet(float ground, float level, float shore) {
	if (level <= WATER_DRY + 1.0) {
		return 0.0;
	}
	return 1.0 - smoothstep(level, level + shore, ground);
}
