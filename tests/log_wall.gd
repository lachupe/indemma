extends RefCounted

const ACROSS: float = 0.23
const UP: float = 0.05
const BOARD_SHARE: float = 0.12
const RELIEF: float = 0.11
const NEAREST: float = 0.5

static func faults(logs: PackedVector3Array, lining: PackedVector3Array, along: float, half: float, heights: Vector2, holes: Array) -> PackedStringArray:
	var columns := int((along - 1.0) * 2.0 / ACROSS) + 1
	var lines := int((heights.y - heights.x) / UP) + 1
	var grid := Rect2(-(along - 1.0), heights.x, ACROSS, UP)
	var wood := depths(logs, grid, Vector2i(columns, lines))
	var board := depths(lining, grid, Vector2i(columns, lines))
	var bare: int = 0
	var met: int = 0
	var nearest: float = INF
	var reliefs: Array[float] = []
	for column: int in columns:
		var found: Array[float] = []
		for line: int in lines:
			var at := line * columns + column
			var point := grid.position + grid.size * Vector2(column, line)
			if holes.any(func(hole: Rect2) -> bool: return hole.has_point(point)):
				continue
			if minf(wood[at], board[at]) == INF:
				continue
			met += 1
			nearest = minf(nearest, minf(wood[at], board[at]))
			if board[at] < wood[at]:
				bare += 1
			else:
				found.append(wood[at])
		if found.size() > lines / 2:
			found.sort()
			reliefs.append(found[int(found.size() * 0.9)] - found[int(found.size() * 0.05)])
	reliefs.sort()
	var share: float = float(bare) / met if met > 0 else 1.0
	var relief: float = reliefs[reliefs.size() / 2] if not reliefs.is_empty() else 0.0
	var said := PackedStringArray()
	if share > BOARD_SHARE:
		said.append("flat board shows on %.0f%% of the wall" % (share * 100.0))
	if relief < RELIEF:
		said.append("the logs stand only %.2f proud of their seams" % relief)
	if nearest < half - NEAREST:
		said.append("the wall comes %.2f into the room" % (half - nearest))
	return said

static func depths(flat: PackedVector3Array, grid: Rect2, count: Vector2i) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	found.resize(count.x * count.y)
	found.fill(INF)
	for start: int in range(0, flat.size(), 3):
		press(found, flat[start], flat[start + 1], flat[start + 2], grid, count)
	return found

static func press(found: PackedFloat32Array, a: Vector3, b: Vector3, c: Vector3, grid: Rect2, count: Vector2i) -> void:
	if maxf(a.z, maxf(b.z, c.z)) <= 0.0:
		return
	var low := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)))
	var high := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y)))
	var first := Vector2i(((low - grid.position) / grid.size).ceil()).max(Vector2i.ZERO)
	var last := Vector2i(((high - grid.position) / grid.size).floor()).min(count - Vector2i.ONE)
	var area := (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y)
	if absf(area) < 1e-9:
		return
	for line: int in range(first.y, last.y + 1):
		for column: int in range(first.x, last.x + 1):
			var point := grid.position + grid.size * Vector2(column, line)
			var u := ((point.x - a.x) * (c.y - a.y) - (c.x - a.x) * (point.y - a.y)) / area
			var v := ((b.x - a.x) * (point.y - a.y) - (point.x - a.x) * (b.y - a.y)) / area
			if u < -1e-6 or v < -1e-6 or u + v > 1.0 + 1e-6:
				continue
			var depth: float = a.z + (b.z - a.z) * u + (c.z - a.z) * v
			var at := line * count.x + column
			if depth > 0.0 and depth < found[at]:
				found[at] = depth
