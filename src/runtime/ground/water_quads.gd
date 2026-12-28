extends RefCounted

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

const SHORE_DIP: float = 0.12
const SHORE_DIP_MOST: float = 0.6

static func quad_sheets(labels: Array[int], levels: PackedFloat32Array, group: PackedInt32Array, parted: Dictionary) -> Array[int]:
	if labels[0] > 0 and labels.count(labels[0]) == labels.size():
		return [labels[0]]
	var lowest: float = INF
	var sheets_here: Dictionary[int, bool] = {}
	for r: int in labels:
		if r <= 0:
			continue
		lowest = minf(lowest, levels[r])
		var placed: bool = false
		for other: int in sheets_here.keys():
			if WaterSheet.joined(r, other, group, parted):
				if levels[r] < levels[other]:
					sheets_here.erase(other)
					sheets_here[r] = true
				placed = true
				break
		if not placed:
			sheets_here[r] = true
	var drawn: Array[int] = []
	for reach: int in sheets_here:
		if levels[reach] <= lowest + 0.02:
			drawn.append(reach)
	return drawn

static func corner_height(loaded: WorldSurfaceScript, reach: int, own: int, mine: bool, held: float, at: Vector2i) -> float:
	var height: float = held if mine or own <= 0 else NAN
	if is_nan(height):
		height = loaded.water_levels[reach]
	if own <= 0 and loaded.fine != null:
		var land: float = loaded.fine.get_pixel(clampi(at.x, 0, loaded.fine.get_width() - 1), clampi(at.y, 0, loaded.fine.get_height() - 1)).r
		height = maxf(minf(height, land - SHORE_DIP), height - SHORE_DIP_MOST)
	return height

static func drawn_level(loaded: WorldSurfaceScript, spot: Vector2, group: PackedInt32Array, parted: Dictionary) -> float:
	var first := Vector2i(floori(spot.x), floori(spot.y))
	var into: Vector2 = spot - Vector2(first)
	var labels: Array[int] = [loaded.reach_at(first.x, first.y), loaded.reach_at(first.x + 1, first.y),
		loaded.reach_at(first.x, first.y + 1), loaded.reach_at(first.x + 1, first.y + 1)]
	var level: float = NAN
	for reach: int in quad_sheets(labels, loaded.water_levels, group, parted):
		var heights: Array[float] = []
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var own: int = labels[corner.y * 2 + corner.x]
			var mine: bool = own > 0 and WaterSheet.joined(reach, own, group, parted)
			var at: Vector2i = first + corner
			heights.append(corner_height(loaded, reach, own, mine, loaded.sheet_height_at(at.x, at.y), at))
		var here: float = heights[0] + (heights[1] - heights[0]) * into.x + (heights[2] - heights[1]) * into.y if into.x >= into.y \
			else heights[0] + (heights[2] - heights[3]) * into.x + (heights[3] - heights[0]) * into.y
		if is_nan(level) or here > level:
			level = here
	return level

static func drawn_depth(ground: GroundHeight, x: float, z: float, group: PackedInt32Array, parted: Dictionary) -> float:
	if ground.land.surface == null:
		return 0.0
	var level: float = drawn_level(ground.land.surface, ground.quad_index(x, z), group, parted)
	return 0.0 if is_nan(level) else level - ground.at(x, z)
