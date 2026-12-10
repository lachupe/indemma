class_name SideFalloff
extends RefCounted

class Room:
	extends RefCounted
	var base: Callable
	var middle: Vector2
	var west: int = 0
	var north: int = 0
	var band: bool = false
	var facing: int = 0

	func texture_point(local: Vector3) -> Vector2:
		return middle + Vector2(local.x, local.z) / CoverPlan.SIZE

	func pull_at(local: Vector3) -> float:
		return edge_at(local)[0]

	func edge_at(local: Vector3) -> Array:
		var p: Vector2 = absolute(texture_point(local))
		var e: Array = SideFalloff.pull(base, texture_point(local) + SideFalloff.wander(p) / CoverPlan.SIZE, p, texture_point(local))
		return [e[0], e[2]]

	func absolute(r: Vector2) -> Vector2:
		return Vector2((r.x + west - 0.5) * CoverPlan.SIZE, (r.y - north - 0.5) * CoverPlan.SIZE)

const FINE_PER_CELL: int = 8
const STEPS: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1)]

static func edges_of(tx: PackedByteArray) -> int:
	if tx.size() < 4 or CoverPlan.is_crop(tx):
		return 0
	return ((tx[0] >> CoverCodecs.EDGE_SHIFT) & 7) | (((tx[1] >> CoverCodecs.EDGE_SHIFT) & 1) << 3)

static func kind_of(tx: PackedByteArray) -> int:
	if tx.size() < 4 or CoverPlan.is_crop(tx):
		return CoverCodecs.EDGE_OPEN
	return (tx[1] >> CoverCodecs.EDGE_KIND_SHIFT) & CoverCodecs.EDGE_KIND_MASK

static func row(kind: int) -> Array:
	return CoverCodecs.EDGE_TABLE[clampi(kind, 0, CoverCodecs.EDGE_TABLE.size() - 1)]

static func edge_noise(p: Vector2) -> float:
	var i: int = floori(p.x)
	var j: int = floori(p.y)
	var f: Vector2 = p - Vector2(i, j)
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	return lerpf(lerpf(ValueHash.cell(i, j), ValueHash.cell(i + 1, j), f.x),
		lerpf(ValueHash.cell(i, j + 1), ValueHash.cell(i + 1, j + 1), f.x), f.y)

static func wander(p: Vector2) -> Vector2:
	var w := Vector2.ZERO
	for one: Array in CoverCodecs.WARP_TABLE:
		var amp: float = one[0]
		var turn: float = one[2]
		var q := Vector2(cos(turn) * p.x - sin(turn) * p.y, sin(turn) * p.x + cos(turn) * p.y) / float(one[1])
		w += (Vector2(edge_noise(q + Vector2(3.1, 8.3)), edge_noise(q + Vector2(41.9, 12.7))) - Vector2(0.5, 0.5)) * 2.0 * amp
	return w

static func pull(base: Callable, r: Vector2, pa: Vector2, ru: Vector2 = Vector2.INF) -> Array:
	if ru == Vector2.INF:
		ru = r
	var home := Vector2i(floori(r.x), floori(r.y))
	var f: Vector2 = r - Vector2(home) - Vector2(0.5, 0.5)
	var depth: Array[float] = [0.5 + f.x, 0.5 + f.y, 0.5 - f.x, 0.5 - f.y]
	var own: int = edges_of(base.call(home))
	var grain: float = 1.0 + (edge_noise(pa / CoverCodecs.EDGE_GRAIN_SCALE) - 0.5) * 2.0 * CoverCodecs.EDGE_GRAIN_AMP
	var best: float = 0.0
	var toward: Vector2i = home
	var kind: int = CoverCodecs.EDGE_OPEN
	for s: int in range(4):
		var n: Vector2i = home + STEPS[s]
		var p: float = 0.0
		var to: Vector2i = home
		var k: int = CoverCodecs.EDGE_OPEN
		if ((own >> s) & 1) != 0:
			k = kind_of(base.call(n))
			if k != CoverCodecs.EDGE_WATER:
				p = 1.0 - smoothstep(0.0, float(row(k)[0]) * grain, depth[s])
				to = n
		elif ((edges_of(base.call(n)) >> ((s + 2) & 3)) & 1) != 0:
			k = kind_of(base.call(home))
			if k != CoverCodecs.EDGE_WATER:
				p = 1.0 - smoothstep(0.0, CoverCodecs.EDGE_OUT, depth[s])
		if p > best:
			best = p
			toward = to
			kind = k
	var home_u := Vector2i(floori(ru.x), floori(ru.y))
	var fu: Vector2 = ru - Vector2(home_u) - Vector2(0.5, 0.5)
	var depth_u: Array[float] = [0.5 + fu.x, 0.5 + fu.y, 0.5 - fu.x, 0.5 - fu.y]
	var own_u: int = edges_of(base.call(home_u))
	for s: int in range(4):
		if ((own_u >> s) & 1) == 0 or kind_of(base.call(home_u + STEPS[s])) != CoverCodecs.EDGE_WATER:
			continue
		var p: float = 1.0 - smoothstep(0.0, float(row(CoverCodecs.EDGE_WATER)[0]) * grain, depth_u[s])
		if p > best:
			best = p
			toward = home_u + STEPS[s]
			kind = CoverCodecs.EDGE_WATER
	return [best, toward, kind]

static func keep(p: float, kind: int = CoverCodecs.EDGE_OPEN, tree: bool = true) -> float:
	return 1.0 - float(row(kind)[1 if tree else 2]) * p

static func room_of(catalogue: MapCatalogue, id: String) -> Room:
	if catalogue == null or catalogue.layout == null or catalogue.layout.ground == null:
		return null
	var surface: Variant = catalogue.layout.ground.land.surface
	if surface == null or (surface.get("cover_cells") as Array).is_empty():
		return null
	var image: Image = (surface.get("cover_cells") as Array)[CoverCells.BASE]
	var core: Variant = (surface.get("room_heights") as Dictionary).get(id, {}).get("core") if surface.get("room_heights") is Dictionary else null
	if not (core is Array) or (core as Array).size() < 4:
		return null
	var fine: float = float(FINE_PER_CELL)
	var room := Room.new()
	room.middle = Vector2((float(core[0]) + float(core[1]) + 1.0) * 0.5 / fine, (float(core[2]) + float(core[3]) + 1.0) * 0.5 / fine)
	room.west = int(surface.get("west"))
	room.north = int(surface.get("north"))
	room.base = func(c: Vector2i) -> PackedByteArray:
		if c.x < 0 or c.y < 0 or c.x >= image.get_width() or c.y >= image.get_height():
			return PackedByteArray([0, 0, 0, 0])
		var px: Color = image.get_pixel(c.x, c.y)
		return PackedByteArray([px.r8, px.g8, px.b8, px.a8])
	var home := Vector2i(floori(room.middle.x), floori(room.middle.y))
	room.band = edges_of(room.base.call(home)) != 0
	for s: int in range(4):
		if ((edges_of(room.base.call(home + STEPS[s])) >> ((s + 2) & 3)) & 1) != 0:
			room.facing |= 1 << s
	return room if room.band or room.facing != 0 else null
