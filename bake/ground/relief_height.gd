class_name ReliefHeight
extends RefCounted

# How high a room's ground stands at a point of its own frame: the hills, the lift to meet the neighbours' floors, the way beds,
# and the easing down to the land at the room's edge, as the floor's mesh draws it. The bodies behind GroundHeight.room_ground_at()
# and its neighbours (ARCH.13); the relief arrays and the pieces they are made of are TerrainFacts'.

## How high the ground stands at `local`, a point in the room's own frame, east and south of its
## middle. The same function of the map position on both sides of an edge, so neighbours meet: a
## raised room's ground (lift_height()) and its hills on it.
static func relief_height(relief: PackedFloat32Array, local: Vector2) -> float:
	if relief.size() < 11:
		return 0.0
	return hill_height(relief, local) + lift_height(relief, local)

## How far a raised room's ground, or the ground beside one, stands off the room's floor at `local`
## to meet its neighbours' floors, without its hills: 0 in any other room. See MapElevation.lift_at().
static func lift_height(relief: PackedFloat32Array, local: Vector2) -> float:
	if relief.size() < TerrainFacts.LIFT_AT + 9:
		return 0.0
	var lift: float = TerrainFacts.lift_lie(relief, local)
	# A way's bed (way_sides()): across it the ground stands as the way's own line does there, square to it.
	var ways: int = TerrainFacts.way_bits(relief)
	if ways == 0 or relief[2] < 0.0:
		return lift
	# Where two ways' beds reach the same point (a bend, a fork), the one the point is deeper in decides: each by a high
	# power of its share, so that inside one bed the other tilts nothing, and the two turn into each other between.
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

## How high a room's hills rise at `local`, on whatever ground they stand: the hill country's height round
## the room (the nine of relief_of(), shared by every room round a side or a corner), shaped by knolls() and
## broad swells read at the map's point, and kept off the level disc round the room's middle (RELIEF_FLAT).
## The same function of the map's point on both sides of every side.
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
	# Low broad swells, so that one stretch of the country is higher and the next barely rises, and the knolls on them,
	# which make most of the hills: broad swells a third of the height were a crater round every room's level disc.
	var swell: float = TerrainFacts.relief_noise(world * 0.043) * 0.6 + TerrainFacts.relief_noise(world * 0.11) * 0.28 \
		+ TerrainFacts.relief_noise(world * 0.29) * 0.12
	var shape: float = 0.05 + smoothstep(0.3, 0.72, swell) * 0.15 + TerrainFacts.knolls(world)
	# None on a way's bed (way_cover(), TODO FIX.81): a knoll the bed runs through is cut by it.
	return rise * mask * shape * TerrainFacts.land_fade(relief, local, world) * (1.0 - TerrainFacts.way_cover(relief, local))

## How high a room's ground stands at `local` over its floor, for everything that stands on it and the floor's mesh:
## relief_height(), eased down to the land by `edge` (land_edge(); empty for none) -- all of the way at the land's line
## (edge_reach() from the open land cells), none of it inside PLAY_RADIUS, and none along a side in the edge's mask. The
## same function of the map's point in every room round a side.
static func ground_height(relief: PackedFloat32Array, edge: PackedFloat32Array, local: Vector2) -> float:
	if edge.size() == TerrainFacts.GRID_SIZE:
		return TerrainFacts.grid_height(edge, local)
	var own: float = relief_height(relief, local)
	if edge.size() < TerrainFacts.EDGE_SIZE:
		return own
	# A way's bed keeps its own height (way_cover(), TODO FIX.81): the
	# easing to the land leaves it alone -- but for the land's own line: where the land lies across the next side, the
	# bank of a bed reaches that side's line (a land side beside a way's side, 4 along it), and there the floor gives way
	# to the land and must stand on it. So the bed takes its whole share from the easing but for the land's line, where
	# the easing has nearly all of the land's height (WAY_LAND_LINE: from there the bed lets go, and on the line it
	# takes nothing). The bed's level middle never comes there: the land's line lies within EDGE_WANDER of a side the
	# land is across, 4.4 and more off a way's line. It took the bed's whole share everywhere, and the ground stood up
	# to 0.56 off the land on the line (ground_edges_smoke, 2026-10-07).
	var cover: float = TerrainFacts.way_cover(relief, local)
	var weight: float = TerrainFacts.ease_weight(edge, local)
	weight *= 1.0 - cover * (1.0 - smoothstep(TerrainFacts.WAY_LAND_LINE.x, TerrainFacts.WAY_LAND_LINE.y, weight))
	if weight <= 0.0:
		return own
	return lerpf(own, TerrainFacts.edge_target(edge, local), weight)

## ground_height() at `at` as MapTerrain.relief_arrays() draws it: read at the corners of the RELIEF_STEP square round
## `at` and taken off the triangle of the two the mesh splits it into (corner a to corner c) that holds it. What a
## builder that places something on a floor reads where it has no built floor to ask (GroundHeight.in_room() reads
## the floor's kept grid): the same function the mesh is built from, eased edge included. R.3 P1:
## relief_height() leaves both out and stood up to 14 off the drawn floor in eased rooms (the ground audit's check h).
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
