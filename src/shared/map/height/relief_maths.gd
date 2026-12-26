class_name ReliefMaths
extends RefCounted

const LEVEL_MIDDLE: float = 4.4

const ABUTMENT_CODE: int = 4

const STRAIGHT_CODE: int = 8

const RAMP_CODE: int = 16

const LINE_LEVEL: float = 0.875

const RAMP_LEVEL: float = 0.375

const RAMP_CHEEK: float = 0.125

const RAMP_REACH: float = 5.0

const WALL_REACH: float = 1.0

static func lift_at(relief: PackedFloat32Array, base: int, local: Vector2, level_middle: bool = false) -> float:
	if relief.size() < base + 9:
		return 0.0
	if level_middle:
		var share_x: float = smoothstep(LEVEL_MIDDLE, Grid.SIZE * 0.5, absf(local.x))
		var share_z: float = smoothstep(LEVEL_MIDDLE, Grid.SIZE * 0.5, absf(local.y))
		var keep: float = 1.0 - (1.0 - share_x * share_x * share_x) * (1.0 - share_z * share_z * share_z)
		return relief[base] + (lift_at(relief, base, local) - relief[base]) * keep
	var east: bool = local.x >= 0.0
	var south: bool = local.y >= 0.0
	var tx: float = absf(local.x) / (Grid.SIZE * 0.5)
	var ty: float = absf(local.y) / (Grid.SIZE * 0.5)
	var centre: float = relief[base]
	var across_x: float = relief[base + (3 if east else 1)]
	var opposite_x: float = relief[base + (1 if east else 3)]
	var across_z: float = relief[base + (4 if south else 2)]
	var opposite_z: float = relief[base + (2 if south else 4)]
	var corner: float = relief[base + ((7 if south else 6) if east else (8 if south else 5))]
	var corner_along_x: float = relief[base + ((6 if south else 7) if east else (5 if south else 8))]
	var corner_along_z: float = relief[base + ((8 if south else 5) if east else (7 if south else 6))]
	var middle_x: float = limited_slope(centre - opposite_x, across_x - centre)
	var middle_z: float = limited_slope(centre - opposite_z, across_z - centre)
	if relief.size() > base + 10:
		var held: bool = false
		for side: int in range(4):
			held = held or held_side(relief, base, side)
		var start: float = LEVEL_MIDDLE / (Grid.SIZE * 0.5) if held else 0.0
		var u: float = smoothstep(start, 1.0, tx)
		var v: float = smoothstep(start, 1.0, ty)
		if held:
			u *= u
			v *= v
		var line_x: float = hermite(centre, across_x, middle_x, across_x - centre, tx)
		var line_z: float = hermite(centre, across_z, middle_z, across_z - centre, ty)
		var along_x: float = side_lift(relief, base, 2 if east else 0, local.y)
		var along_z: float = side_lift(relief, base, 3 if south else 1, local.x)
		return (1.0 - u) * line_z + u * along_x + (1.0 - v) * line_x + v * along_z \
			- (centre * (1.0 - u) * (1.0 - v) + across_x * u * (1.0 - v) + across_z * (1.0 - u) * v + corner * u * v)
	var ax: Array[float] = [1.0 - 3.0 * tx * tx + 2.0 * tx * tx * tx, 3.0 * tx * tx - 2.0 * tx * tx * tx]
	var bx: Array[float] = [tx - 2.0 * tx * tx + tx * tx * tx, tx * tx * tx - tx * tx]
	var az: Array[float] = [1.0 - 3.0 * ty * ty + 2.0 * ty * ty * ty, 3.0 * ty * ty - 2.0 * ty * ty * ty]
	var bz: Array[float] = [ty - 2.0 * ty * ty + ty * ty * ty, ty * ty * ty - ty * ty]
	var points: Array = [
		[centre, middle_x, middle_z],
		[across_x, across_x - centre, limited_slope(across_x - corner_along_x, corner - across_x)],
		[across_z, limited_slope(across_z - corner_along_z, corner - across_z), across_z - centre],
		[corner, corner - across_z, corner - across_x],
	]
	var total: float = 0.0
	for k: int in range(4):
		var i: int = k % 2
		var j: int = k / 2
		var point: Array = points[k]
		total += float(point[0]) * ax[i] * az[j] + float(point[1]) * bx[i] * az[j] + float(point[2]) * ax[i] * bz[j]
	return total

static func held_side(relief: PackedFloat32Array, base: int, side: int) -> bool:
	var k: int = base + 10
	while k + 5 < relief.size():
		if int(relief[k]) == side + ABUTMENT_CODE:
			return true
		k += 6
	return false

static func side_lift(relief: PackedFloat32Array, base: int, side: int, along: float) -> float:
	var half: float = Grid.SIZE * 0.5
	var at: float = clampf(along, -half, half)
	var k: int = base + 10
	while k + 5 < relief.size():
		var coded: int = int(relief[k])
		if coded % ABUTMENT_CODE == side and at >= relief[k + 1] - 0.001 and at <= relief[k + 2] + 0.001:
			if coded >= STRAIGHT_CODE:
				return straight_height(relief[k + 1], relief[k + 2], relief[k + 3], relief[k + 4], relief[k + 5], along)
			if coded >= ABUTMENT_CODE:
				var t: float = clampf((at - relief[k + 1]) / maxf(relief[k + 2] - relief[k + 1], 0.0001), 0.0, 1.0)
				return lerpf(relief[k + 4], relief[k + 5], smoothstep(0.0, 1.0, t))
			return piece_height(relief[k + 1], relief[k + 2], relief[k + 3], relief[k + 4], relief[k + 5], along)
		k += 6
	var ends: Array = [[5, 8], [5, 6], [6, 7], [8, 7]]
	return piece_height(-half, half, relief[base + 1 + side], relief[base + int(ends[side][0])], relief[base + int(ends[side][1])], along)

static func side_rise(relief: PackedFloat32Array, side: int) -> float:
	var most: float = 0.0
	for along: int in range(int(-Grid.SIZE * 0.5), int(Grid.SIZE * 0.5) + 1):
		most = maxf(most, side_lift(relief, LIFT_AT, side, float(along)))
	return most

static func ramped(relief: PackedFloat32Array, side: int) -> bool:
	for k: int in range(LIFT_AT + 10, relief.size() - 5, 6):
		var coded: int = int(relief[k])
		if coded >= RAMP_CODE and coded % ABUTMENT_CODE == side:
			return true
	return false

static func level_sides(relief: PackedFloat32Array, sides: Array[int]) -> PackedFloat32Array:
	var rows_at: int = LIFT_AT + 10
	var ends: Array = [[5, 8], [5, 6], [6, 7], [8, 7]]
	var leveled: PackedFloat32Array = relief.slice(0, rows_at)
	for side: int in sides:
		leveled.append_array(PackedFloat32Array([STRAIGHT_CODE + side, -Grid.SIZE * 0.5, Grid.SIZE * 0.5, 0.0, 0.0, 0.0]))
	leveled.append_array(relief.slice(rows_at))
	for side: int in range(4):
		if not sides.has(side):
			leveled.append_array(PackedFloat32Array([side, -Grid.SIZE * 0.5, Grid.SIZE * 0.5, relief[LIFT_AT + 1 + side],
				relief[LIFT_AT + int(ends[side][0])], relief[LIFT_AT + int(ends[side][1])]]))
	for side: int in sides:
		leveled[LIFT_AT + 1 + side] = 0.0
		for corner: int in ends[side]:
			leveled[LIFT_AT + corner] = 0.0
	return leveled

static func limited_slope(before: float, after: float) -> float:
	if before * after <= 0.0:
		return 0.0
	return 2.0 * before * after / (before + after)

static func hermite(v0: float, v1: float, m0: float, m1: float, t: float) -> float:
	var t2: float = t * t
	var t3: float = t2 * t
	return v0 * (1.0 - 3.0 * t2 + 2.0 * t3) + v1 * (3.0 * t2 - 2.0 * t3) + m0 * (t - 2.0 * t2 + t3) + m1 * (t3 - t2)

static func piece_height(from: float, to: float, middle: float, at_from: float, at_to: float, along: float) -> float:
	var centre: float = (from + to) * 0.5
	var half: float = maxf((to - from) * 0.5, 0.0001)
	var t: float = absf(along - centre) / half
	var outward: float = 1.0 if along >= centre else -1.0
	var end: float = at_to if along >= centre else at_from
	return hermite(middle, end, limited_slope(middle - at_from, at_to - middle) * outward, end - middle, t)

static func straight_height(from: float, to: float, middle: float, at_from: float, at_to: float, along: float) -> float:
	var centre: float = (from + to) * 0.5
	var t: float = absf(along - centre) / maxf((to - from) * 0.5, 0.0001)
	if t <= LINE_LEVEL:
		return middle
	return lerpf(middle, at_to if along >= centre else at_from, minf((t - LINE_LEVEL) / (1.0 - LINE_LEVEL), 1.0))

static func built_floor(relief: PackedFloat32Array) -> bool:
	return relief.size() > LAND_AT and (int(relief[LAND_AT]) >> BUILT_AT) & 1 == 1

static func ramp_reach(middle: float) -> float:
	return clampf(ceilf(2.0 * middle - 0.001), WALL_REACH, RAMP_REACH)

static func ramp_height(relief: PackedFloat32Array, k: int, local: Vector2) -> float:
	var side: int = int(relief[k]) % ABUTMENT_CODE
	var middle: float = relief[k + 3]
	var toward: float = [-local.x, -local.y, local.x, local.y][side]
	var along: float = local.y if side % 2 == 0 else local.x
	var reach: float = ramp_reach(middle)
	var rise: float = clampf(1.0 - (Grid.SIZE * 0.5 - toward) / reach, 0.0, 1.0)
	var t: float = absf(along - (relief[k + 1] + relief[k + 2]) * 0.5) / maxf((relief[k + 2] - relief[k + 1]) * 0.5, 0.0001)
	return middle * rise * clampf((RAMP_LEVEL + RAMP_CHEEK - t) / RAMP_CHEEK, 0.0, 1.0)

static func built_lift(relief: PackedFloat32Array, base: int, local: Vector2) -> float:
	var east: bool = local.x >= 0.0
	var south: bool = local.y >= 0.0
	var u: float = clampf(1.0 - (Grid.SIZE * 0.5 - absf(local.x)) / WALL_REACH, 0.0, 1.0)
	var v: float = clampf(1.0 - (Grid.SIZE * 0.5 - absf(local.y)) / WALL_REACH, 0.0, 1.0)
	var corner: float = relief[base + ((7 if south else 6) if east else (8 if south else 5))]
	var lift: float = u * side_lift(relief, base, 2 if east else 0, local.y) \
		+ v * side_lift(relief, base, 3 if south else 1, local.x) - u * v * corner
	var k: int = base + 10
	while k + 5 < relief.size():
		if int(relief[k]) >= RAMP_CODE:
			lift = maxf(lift, ramp_height(relief, k, local))
		k += 6
	return lift

static func stretch_height(stretches: Array, along: float) -> float:
	for stretch: Array in stretches:
		if along >= float(stretch[0]) - MapLayout.RECT_EPSILON and along <= float(stretch[1]) + MapLayout.RECT_EPSILON:
			return piece_height(float(stretch[0]), float(stretch[1]), float(stretch[2]), float(stretch[3]), float(stretch[4]), along)
	return 0.0

const LAND_AT: int = 11

const LIFT_AT: int = 12

const LAND_BITS: int = 9

const LAND_MASK: int = (1 << LAND_BITS) - 1

const BANK_AT: int = LAND_BITS

const BANK_BITS: int = 4

const BANK_MASK: int = (1 << BANK_BITS) - 1

const WAY_AT: int = BANK_AT + BANK_BITS

const WAY_BITS: int = 4

const WAY_MASK: int = (1 << WAY_BITS) - 1

const BUILT_AT: int = WAY_AT + 4

const RELIEF_FLAT: float = 4.4

const RELIEF_FULL: float = 7.6

const KNOLL_SHARE: float = 0.6

const KNOLL_OFFSET: float = 4.5

const KNOLL_RADIUS := Vector2(3.0, 6.5)

const KNOLL_HEIGHT := Vector2(0.4, 1.2)

const RELIEF_STEP: float = 1.0

const WAY_LEVEL: float = 2.3

const WAY_EASE: float = 5.4

const WAY_WOBBLE: float = 0.45

const WAY_START: float = 4.0

const WAY_LAND_LINE := Vector2(0.8, 0.995)

const WAY_SHARPNESS: float = 6.0

static func way_bits(relief: PackedFloat32Array) -> int:
	return (int(relief[LAND_AT]) >> WAY_AT) & WAY_MASK if relief.size() > LAND_AT else 0

static func way_share(relief: PackedFloat32Array, local: Vector2, side: int, ways: int) -> float:
	var toward: float = [-local.x, -local.y, local.x, local.y][side]
	if toward < 0.0:
		return 0.0
	var off: float = absf(local.y if side % 2 == 0 else local.x)
	if off >= WAY_EASE + WAY_WOBBLE:
		return 0.0
	var wobble: float = (relief_noise(Vector2(relief[0] + local.x, relief[1] + local.y) * 0.23 + Vector2(41.0, 13.0)) - 0.5) * 2.0 * WAY_WOBBLE
	var held: float = 1.0 if ways & (1 << ((side + 2) % 4)) != 0 else smoothstep(0.0, WAY_START, toward)
	return (1.0 - smoothstep(WAY_LEVEL + wobble, WAY_EASE + wobble, off)) * held

static func way_cover(relief: PackedFloat32Array, local: Vector2) -> float:
	var ways: int = way_bits(relief)
	if ways == 0:
		return 0.0
	var most: float = 0.0
	for side: int in range(4):
		if ways & (1 << side) != 0:
			most = maxf(most, way_share(relief, local, side, ways))
	return most

static func shared_rise(heights: Array[float]) -> float:
	var total: float = 0.0
	for height: float in heights:
		if height < 0.0:
			return 0.0
		total += height
	return total / heights.size()

static func lift_lie(relief: PackedFloat32Array, local: Vector2) -> float:
	var lift: float = lift_at(relief, LIFT_AT, local, relief[2] < 0.0)
	var banks: int = (int(relief[LAND_AT]) >> BANK_AT) & BANK_MASK
	if banks == 0 or relief[2] < 0.0:
		return lift
	return lift + bank_lift(relief, local, banks)

const BANK_WHOLE: float = 3.5

const BANK_GONE: float = 7.0

static func bank_half(side_height: float) -> float:
	return clampf(absf(side_height) * 2.0, 1.5, 3.0)

static func bank_profile(side_height: float, from_side: float, half: float = -1.0) -> float:
	var reach: float = half if half > 0.0 else bank_half(side_height)
	if from_side < 0.0:
		return 2.0 * side_height - bank_profile(side_height, -from_side, reach)
	var s: float = clampf(1.0 - from_side / reach, 0.0, 1.0)
	return side_height * s * s * (1.5 - 0.5 * s)

static func bank_lift(relief: PackedFloat32Array, local: Vector2, banks: int) -> float:
	var total: float = 0.0
	for side: int in range(4):
		if banks & (1 << side) == 0:
			continue
		var toward: float = [-local.x, -local.y, local.x, local.y][side]
		if toward <= 0.0:
			continue
		var along: float = local.y if side % 2 == 0 else local.x
		var weight: float = 1.0 - smoothstep(BANK_WHOLE, BANK_GONE, absf(along))
		if weight <= 0.0:
			continue
		var side_height: float = relief[LIFT_AT + 1 + side] - relief[LIFT_AT]
		var map_along: float = along + (relief[1] if side % 2 == 0 else relief[0])
		var half: float = bank_half(side_height) * (0.8 + 0.4 * relief_noise(Vector2(map_along * 0.31, 7.3)))
		var t: float = toward / (Grid.SIZE * 0.5)
		total += weight * (bank_profile(side_height, Grid.SIZE * 0.5 - toward, half) - side_height * (2.0 * t * t - t * t * t))
	return total

const LAND_FADE: float = 2.0

static func land_fade(relief: PackedFloat32Array, local: Vector2, world: Vector2) -> float:
	var bits: int = int(relief[LAND_AT]) & LAND_MASK if relief.size() > LAND_AT else 0
	if bits == 0:
		return 1.0
	var to_land: float = INF
	for k: int in range(LAND_BITS):
		if bits & (1 << k) == 0:
			continue
		var middle := Vector2((k % 3 - 1) * Grid.SIZE, -(k / 3 - 1) * Grid.SIZE)
		var outside: Vector2 = ((local - middle).abs() - Vector2.ONE * Grid.SIZE * 0.5).max(Vector2.ZERO)
		to_land = minf(to_land, outside.length())
	if to_land >= EDGE_WANDER + RELIEF_STEP + LAND_FADE:
		return 1.0
	return smoothstep(RELIEF_STEP, RELIEF_STEP + LAND_FADE, to_land - edge_reach(world))

const EDGE_WANDER: float = 3.6

static func edge_reach(p: Vector2) -> float:
	var n: float = edge_noise(p * 0.19) * 0.7 + edge_noise(p * 0.71 + Vector2(17.0, 5.0)) * 0.3
	return EDGE_WANDER * smoothstep(0.18, 0.82, n)

const CLIFF_LEAST: float = 2.56

const CLIFF_WANDER: float = 4.5

const CLIFF_TAPER: float = 4.0

const CLIFF_TOE: Vector2 = Vector2(1.5, 5.0)

const CLIFF_CLOSE: float = 2.0

static func cliff_noise(p: Vector2) -> float:
	return edge_noise(p * 0.045) * 0.35 + edge_noise(p * 0.27 + Vector2(-11.0, 23.0)) * 0.40 + edge_noise(p * 0.55 + Vector2(5.0, -17.0)) * 0.25

static func cliff_reach(p: Vector2) -> float:
	return CLIFF_WANDER * smoothstep(0.15, 0.85, cliff_noise(p))

static func cut_reach(p: Vector2, inside: float) -> float:
	return lerpf(edge_reach(p), cliff_reach(p), smoothstep(0.0, CLIFF_TAPER, inside))

static func toe_reach(p: Vector2, inside: float) -> float:
	return lerpf(CLIFF_TOE.x, CLIFF_TOE.y, smoothstep(0.15, 0.85, cliff_noise(p + Vector2(101.0, 37.0)))) * smoothstep(0.0, CLIFF_CLOSE, inside)

static func edge_noise(p: Vector2) -> float:
	var i := Vector2(floorf(p.x), floorf(p.y))
	var f: Vector2 = p - i
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var c := Vector2i(int(i.x), int(i.y))
	return lerpf(lerpf(ValueHash.cell(c.x, c.y), ValueHash.cell(c.x + 1, c.y), f.x),
		lerpf(ValueHash.cell(c.x, c.y + 1), ValueHash.cell(c.x + 1, c.y + 1), f.x), f.y)

static func knolls(world: Vector2) -> float:
	var size: float = Grid.SIZE
	var best: float = 0.0
	var base := Vector2(floorf((world.x + size * 0.5) / size), floorf((world.y + size * 0.5) / size))
	for dy: int in range(0, 2):
		for dx: int in range(0, 2):
			var corner: Vector2 = (base + Vector2(dx, dy)) * size - Vector2(size, size) * 0.5
			for k: int in range(2):
				var seed := Vector2(corner.x / size + 131.0 * k, corner.y / size - 71.0 * k)
				if lattice(seed.x + 17.0, seed.y - 5.0) > (KNOLL_SHARE if k == 0 else KNOLL_SHARE * 0.45):
					continue
				var angle: float = lattice(seed.x, seed.y + 41.0) * TAU
				var site: Vector2 = corner + Vector2(cos(angle), sin(angle)) * KNOLL_OFFSET * sqrt(lattice(seed.x - 23.0, seed.y))
				var middle: Vector2 = Vector2(roundf(site.x / size), roundf(site.y / size)) * size
				var room_space: float = site.distance_to(middle) - RELIEF_FLAT - 0.6
				var radius: float = minf(lerpf(KNOLL_RADIUS.x, KNOLL_RADIUS.y, lattice(seed.x + 3.0, seed.y + 7.0)), room_space)
				if radius < 2.2:
					continue
				var t: float = clampf(1.0 - world.distance_squared_to(site) / (radius * radius), 0.0, 1.0)
				best = maxf(best, t * t * lerpf(KNOLL_HEIGHT.x, KNOLL_HEIGHT.y, lattice(seed.x - 9.0, seed.y + 13.0)))
	return best

static func relief_noise(p: Vector2) -> float:
	var cell := Vector2(floorf(p.x), floorf(p.y))
	var f: Vector2 = p - cell
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var a: float = lattice(cell.x, cell.y)
	var b: float = lattice(cell.x + 1.0, cell.y)
	var c: float = lattice(cell.x, cell.y + 1.0)
	var d: float = lattice(cell.x + 1.0, cell.y + 1.0)
	return lerpf(lerpf(a, b, f.x), lerpf(c, d, f.x), f.y)

static func lattice(x: float, y: float) -> float:
	return fposmod(sin(x * 127.1 + y * 311.7) * 43758.5453, 1.0)

const PLAY_RADIUS: float = 3.0

const EASE_TAPER: float = 4.0

const EASE_REACH: float = 12.0

const EASE_LEAST: float = 0.4

const EDGE_LATTICE: int = 5

const EDGE_STEP: float = 4.0

const EDGE_BITS: int = 2 + EDGE_LATTICE * EDGE_LATTICE

const EDGE_MASK: int = EDGE_BITS + 1

const EDGE_SIZE: int = EDGE_MASK + 1

const NONE: int = 0

const MERGED: int = 1

const FACED: int = 2

static func side_bit(side: int) -> int:
	return 1 << ((Grid.OFFSETS[side].y + 1) * 3 + (Grid.OFFSETS[side].x + 1))

const GRID_REACH: int = 9

const GRID_COUNT: int = 2 * GRID_REACH + 1

const GRID_AT: int = 3

const GRID_SIZE: int = GRID_AT + GRID_COUNT * GRID_COUNT

static func grid_height(edge: PackedFloat32Array, local: Vector2) -> float:
	var p: Vector2 = (local / RELIEF_STEP) + Vector2.ONE * GRID_REACH
	var corner: Vector2 = p.floor()
	var f: Vector2 = p - corner
	var x0: int = clampi(int(corner.x), 0, GRID_COUNT - 1)
	var z0: int = clampi(int(corner.y), 0, GRID_COUNT - 1)
	var x1: int = mini(x0 + 1, GRID_COUNT - 1)
	var z1: int = mini(z0 + 1, GRID_COUNT - 1)
	var top: float = lerpf(edge[GRID_AT + z0 * GRID_COUNT + x0], edge[GRID_AT + z0 * GRID_COUNT + x1], f.x)
	var bottom: float = lerpf(edge[GRID_AT + z1 * GRID_COUNT + x0], edge[GRID_AT + z1 * GRID_COUNT + x1], f.x)
	return lerpf(top, bottom, f.y)

static func ease_weight(edge: PackedFloat32Array, local: Vector2) -> float:
	var bits: int = int(edge[EDGE_BITS])
	var to_land: float = INF
	for k: int in range(9):
		if bits & (1 << k) == 0:
			continue
		var middle := Vector2((k % 3 - 1) * Grid.SIZE, -(k / 3 - 1) * Grid.SIZE)
		var outside: Vector2 = ((local - middle).abs() - Vector2.ONE * Grid.SIZE * 0.5).max(Vector2.ZERO)
		to_land = minf(to_land, outside.length())
	if to_land == INF:
		return 0.0
	var world := Vector2(edge[0] + local.x, edge[1] + local.y)
	var past: float = to_land - edge_reach(world)
	var weight: float = 1.0
	if past > 0.0:
		var room: float = maxf(local.length() - PLAY_RADIUS, 0.0)
		weight = 0.0 if room <= 0.0 else 1.0 - smoothstep(0.0, 1.0, past / (past + room))
		weight *= 1.0 - smoothstep(EASE_REACH - 4.0, EASE_REACH, past)
	var mask: int = int(edge[EDGE_MASK])
	if mask != 0 and weight > 0.0:
		for k: int in range(9):
			if mask & (1 << k) == 0:
				continue
			var middle := Vector2((k % 3 - 1) * Grid.SIZE, -(k / 3 - 1) * Grid.SIZE)
			var outside: Vector2 = ((local - middle).abs() - Vector2.ONE * Grid.SIZE * 0.5).max(Vector2.ZERO)
			weight *= smoothstep(0.0, EASE_TAPER, outside.length())
	return weight

static func edge_target(edge: PackedFloat32Array, local: Vector2) -> float:
	var fx: float = clampf((local.x + 8.0) / EDGE_STEP, 0.0, EDGE_LATTICE - 1)
	var fy: float = clampf((local.y + 8.0) / EDGE_STEP, 0.0, EDGE_LATTICE - 1)
	var i0: int = mini(floori(fx), EDGE_LATTICE - 2)
	var j0: int = mini(floori(fy), EDGE_LATTICE - 2)
	var tx: float = fx - i0
	var ty: float = fy - j0
	var at := func(i: int, j: int) -> float: return edge[2 + j * EDGE_LATTICE + i]
	return lerpf(lerpf(at.call(i0, j0), at.call(i0 + 1, j0), tx), lerpf(at.call(i0, j0 + 1), at.call(i0 + 1, j0 + 1), tx), ty)

const NONE_EPSILON: float = 0.0005

static func relief_lines(holes: Array[Rect2]) -> Array:
	var cuts: Array[Rect2] = []
	for hole: Rect2 in holes:
		if hole.has_area() and hole.intersects(Rect2(-8.0, -8.0, 16.0, 16.0)):
			cuts.append(hole)
	var xs := PackedFloat32Array()
	var zs := PackedFloat32Array()
	var count: int = int(round(Grid.SIZE / RELIEF_STEP)) + 1
	for i: int in range(count):
		xs.append(-8.0 + i * RELIEF_STEP)
		zs.append(-8.0 + i * RELIEF_STEP)
	for hole: Rect2 in cuts:
		for edge: float in [hole.position.x, hole.end.x]:
			if absf(edge) < 7.99 and not xs.has(edge):
				xs.append(edge)
		for edge: float in [hole.position.y, hole.end.y]:
			if absf(edge) < 7.99 and not zs.has(edge):
				zs.append(edge)
	if not cuts.is_empty():
		xs.sort()
		zs.sort()
	return [xs, zs, cuts]
