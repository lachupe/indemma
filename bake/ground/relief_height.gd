class_name ReliefHeight
extends RefCounted


static func relief_height(relief: PackedFloat32Array, local: Vector2) -> float:
	if relief.size() < 11:
		return 0.0
	return hill_height(relief, local) + lift_height(relief, local)

static func lift_height(relief: PackedFloat32Array, local: Vector2) -> float:
	if relief.size() < TerrainFacts.LIFT_AT + 9:
		return 0.0
	var lift: float = TerrainFacts.lift_lie(relief, local)
	var ways: int = TerrainFacts.way_bits(relief)
	if ways == 0 or relief[2] < 0.0:
		return lift
	var most: float = 0.0
	var weights: float = 0.0
	var bed: float = 0.0
	for side: int in range(4):
		if ways & (1 << side) == 0:
			continue
		var share: float = TerrainFacts.way_share(relief, local, side, ways)
		if share <= 0.0:
			continue
		var weight: float = pow(share, TerrainFacts.WAY_SHARPNESS)
		most = maxf(most, share)
		weights += weight
		bed += weight * TerrainFacts.lift_lie(relief, Vector2(local.x, 0.0) if side % 2 == 0 else Vector2(0.0, local.y))
	if weights <= 0.0:
		return lift
	return lerpf(lift, bed / weights, most)

static func hill_height(relief: PackedFloat32Array, local: Vector2) -> float:
	if relief.size() < 11 or relief[2] < 0.0:
		return 0.0
	var world := Vector2(relief[0] + local.x, relief[1] + local.y)
	var mask: float = smoothstep(TerrainFacts.RELIEF_FLAT + TerrainFacts.relief_noise(world * 0.19) * 0.6, TerrainFacts.RELIEF_FULL, local.length())
	if mask <= 0.0:
		return 0.0
	var u: float = smoothstep(0.0, 1.0, absf(local.x) / 8.0)
	var v: float = smoothstep(0.0, 1.0, absf(local.y) / 8.0)
	var across: float = relief[5] if local.x >= 0.0 else relief[3]
	var along: float = relief[6] if local.y >= 0.0 else relief[4]
	var corner: float = (relief[9] if local.y >= 0.0 else relief[8]) if local.x >= 0.0 \
		else (relief[10] if local.y >= 0.0 else relief[7])
	var rise: float = relief[2] * (1.0 - u) * (1.0 - v) + across * u * (1.0 - v) + along * (1.0 - u) * v + corner * u * v
	if rise <= 0.0:
		return 0.0
	var swell: float = TerrainFacts.relief_noise(world * 0.043) * 0.6 + TerrainFacts.relief_noise(world * 0.11) * 0.28 \
		+ TerrainFacts.relief_noise(world * 0.29) * 0.12
	var shape: float = 0.05 + smoothstep(0.3, 0.72, swell) * 0.15 + TerrainFacts.knolls(world)
	return rise * mask * shape * TerrainFacts.land_fade(relief, local, world) * (1.0 - TerrainFacts.way_cover(relief, local))

static func ground_height(relief: PackedFloat32Array, edge: PackedFloat32Array, local: Vector2) -> float:
	if edge.size() == TerrainFacts.GRID_SIZE:
		return TerrainFacts.grid_height(edge, local)
	var own: float = relief_height(relief, local)
	if edge.size() < TerrainFacts.EDGE_SIZE:
		return own
	var cover: float = TerrainFacts.way_cover(relief, local)
	var weight: float = TerrainFacts.ease_weight(edge, local)
	weight *= 1.0 - cover * (1.0 - smoothstep(TerrainFacts.WAY_LAND_LINE.x, TerrainFacts.WAY_LAND_LINE.y, weight))
	if weight <= 0.0:
		return own
	return lerpf(own, TerrainFacts.edge_target(edge, local), weight)

static func drawn_height(relief: PackedFloat32Array, edge: PackedFloat32Array, at: Vector2) -> float:
	var step: float = TerrainFacts.RELIEF_STEP
	var x0: float = -8.0 + floorf((at.x + 8.0) / step) * step
	var z0: float = -8.0 + floorf((at.y + 8.0) / step) * step
	var fx: float = (at.x - x0) / step
	var fz: float = (at.y - z0) / step
	var a: float = ground_height(relief, edge, Vector2(x0, z0))
	var c: float = ground_height(relief, edge, Vector2(x0 + step, z0 + step))
	if fx >= fz:
		var b: float = ground_height(relief, edge, Vector2(x0 + step, z0))
		return a + fx * (b - a) + fz * (c - b)
	var d: float = ground_height(relief, edge, Vector2(x0, z0 + step))
	return a + fz * (d - a) + fx * (c - d)
