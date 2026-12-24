class_name ReliefHeight
extends RefCounted

const LATTICE: int = int(Grid.SIZE / ReliefMaths.RELIEF_STEP)

static func relief_height(relief: PackedFloat32Array, local: Vector2) -> float:
	if relief.size() < 11:
		return 0.0
	return hill_height(relief, local) + lift_height(relief, local)

static func lift_height(relief: PackedFloat32Array, local: Vector2) -> float:
	if relief.size() < ReliefMaths.LIFT_AT + 9:
		return 0.0
	if ReliefMaths.built_floor(relief):
		return ReliefMaths.built_lift(relief, ReliefMaths.LIFT_AT, local)
	var lift: float = ReliefMaths.lift_lie(relief, local)
	var ways: int = ReliefMaths.way_bits(relief)
	if ways == 0 or relief[2] < 0.0:
		return lift
	var most: float = 0.0
	var weights: float = 0.0
	var bed: float = 0.0
	for side: int in range(4):
		if ways & (1 << side) == 0:
			continue
		var share: float = ReliefMaths.way_share(relief, local, side, ways)
		if share <= 0.0:
			continue
		var weight: float = pow(share, ReliefMaths.WAY_SHARPNESS)
		most = maxf(most, share)
		weights += weight
		bed += weight * ReliefMaths.lift_lie(relief, Vector2(local.x, 0.0) if side % 2 == 0 else Vector2(0.0, local.y))
	if weights <= 0.0:
		return lift
	return lerpf(lift, bed / weights, most)

static func hill_height(relief: PackedFloat32Array, local: Vector2) -> float:
	if relief.size() < 11 or relief[2] < 0.0:
		return 0.0
	var world := Vector2(relief[0] + local.x, relief[1] + local.y)
	var mask: float = smoothstep(ReliefMaths.RELIEF_FLAT + ReliefMaths.relief_noise(world * 0.19) * 0.6, ReliefMaths.RELIEF_FULL, local.length())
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
	var swell: float = ReliefMaths.relief_noise(world * 0.043) * 0.6 + ReliefMaths.relief_noise(world * 0.11) * 0.28 \
		+ ReliefMaths.relief_noise(world * 0.29) * 0.12
	var shape: float = 0.05 + smoothstep(0.3, 0.72, swell) * 0.15 + ReliefMaths.knolls(world)
	return rise * mask * shape * ReliefMaths.land_fade(relief, local, world) * (1.0 - ReliefMaths.way_cover(relief, local))

static func ground_height(relief: PackedFloat32Array, edge: PackedFloat32Array, local: Vector2) -> float:
	if edge.size() == ReliefMaths.GRID_SIZE:
		return ReliefMaths.grid_height(edge, local)
	var own: float = relief_height(relief, local)
	if edge.size() < ReliefMaths.EDGE_SIZE:
		return own
	var cover: float = ReliefMaths.way_cover(relief, local)
	var weight: float = ReliefMaths.ease_weight(edge, local)
	weight *= 1.0 - cover * (1.0 - smoothstep(ReliefMaths.WAY_LAND_LINE.x, ReliefMaths.WAY_LAND_LINE.y, weight))
	if weight <= 0.0:
		return own
	return lerpf(own, ReliefMaths.edge_target(edge, local), weight)

static func drawn_height(relief: PackedFloat32Array, edge: PackedFloat32Array, at: Vector2) -> float:
	var step: float = ReliefMaths.RELIEF_STEP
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

static func level(relief: PackedFloat32Array, edge: PackedFloat32Array) -> bool:
	if not edge.is_empty():
		return false
	for k: int in range(ReliefMaths.LIFT_AT, mini(ReliefMaths.LIFT_AT + 9, relief.size())):
		if relief[k] != 0.0:
			return false
	for k: int in range(ReliefMaths.LIFT_AT + 10, relief.size() - 5, 6):
		if relief[k + 3] != 0.0 or relief[k + 4] != 0.0 or relief[k + 5] != 0.0:
			return false
	return true

static func drawn_lattice(relief: PackedFloat32Array, edge: PackedFloat32Array) -> PackedFloat32Array:
	var points := PackedFloat32Array()
	for row: int in range(LATTICE + 1):
		for column: int in range(LATTICE + 1):
			points.append(ground_height(relief, edge, Vector2(column, row) * ReliefMaths.RELIEF_STEP - Vector2.ONE * Grid.SIZE * 0.5))
	return points

static func lowest_drawn(lattice: PackedFloat32Array, share: Rect2) -> float:
	var from := Vector2i((share.position * LATTICE + Vector2.ONE * 0.001).floor()).clampi(0, LATTICE)
	var to := Vector2i((share.end * LATTICE - Vector2.ONE * 0.001).ceil()).clampi(0, LATTICE)
	var least: float = INF
	for row: int in range(from.y, to.y + 1):
		for column: int in range(from.x, to.x + 1):
			least = minf(least, lattice[row * (LATTICE + 1) + column])
	return least
