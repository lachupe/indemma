extends RefCounted

const Ring0TilesScript = preload("res://src/runtime/world/ring0_tiles.gd")

const LEVELS: int = 8
const GRID: int = 96
const GRID_FINE: int = 192
const FINEST: float = 2.0
const NEXT_SPACING: float = 8.0
const LATTICE: float = 1.0
const GUARD: int = 1

static func spacing(index: int) -> float:
	return FINEST if index == 0 else NEXT_SPACING * pow(2.0, index - 1)

static func grid(index: int) -> int:
	return GRID_FINE if index == 0 else GRID

static func coarse(index: int) -> float:
	return spacing(index + 1) if index + 1 < LEVELS else spacing(index) * 2.0

static func snap(index: int) -> float:
	return spacing(index) * 2.0

static func centre(index: int, at: Vector2, tiled: bool = false) -> Vector2:
	if index == 0 and tiled:
		return Ring0TilesScript.square_centre(Ring0TilesScript.tile_of(at))
	var lattice := Vector2.ONE * LATTICE
	return ((at - lattice) / snap(index)).floor() * snap(index) + lattice

static func half(index: int, tiled: bool = false) -> float:
	if index == 0 and tiled:
		return Ring0TilesScript.square_half()
	return spacing(index) * grid(index) * 0.5

static func inner_half(index: int) -> float:
	if index == 0:
		return 0.0
	if index == 1:
		return maxf(half(0, false), half(0, true))
	return half(index - 1)

static func square(index: int, at: Vector2, tiled: bool = false) -> Rect2:
	var middle: Vector2 = centre(index, at, tiled)
	var reach: float = half(index, tiled)
	return Rect2(middle - Vector2.ONE * reach, Vector2.ONE * reach * 2.0)

static func period(index: int) -> int:
	var whole: int = int(snap(index))
	if index > 0:
		whole = _lcm(whole, int(snap(index - 1)))
	if index == 1:
		whole = _lcm(whole, int(Ring0TilesScript.TILE))
	return whole

static func hole(index: int) -> Rect2i:
	if index == 0:
		return Rect2i()
	var low: float = -INF
	var high: float = INF
	var step: float = FINEST * 0.5
	for k: int in range(int(period(index) / step)):
		var at := Vector2.ONE * (LATTICE + k * step)
		var middle: float = centre(index, at).x
		for tiled: bool in ([false, true] if index == 1 else [false]):
			var finer: Rect2 = square(index - 1, at, tiled)
			low = maxf(low, finer.position.x - middle)
			high = minf(high, finer.end.x - middle)
	var size: float = spacing(index)
	var reach: float = half(index)
	var first: int = ceili((low + reach) / size) + GUARD
	var past: int = floori((high + reach) / size) - GUARD
	if past <= first:
		return Rect2i()
	return Rect2i(first, first, past - first, past - first)

static func arrays(across: int, step: float, left_out: Rect2i) -> Array:
	var side: int = across + 1
	var reach: float = step * across * 0.5
	var number := PackedInt32Array()
	number.resize(side * side)
	number.fill(-1)
	for j: int in range(across):
		for i: int in range(across):
			if left_out.has_point(Vector2i(i, j)):
				continue
			for corner: int in [j * side + i, j * side + i + 1, (j + 1) * side + i, (j + 1) * side + i + 1]:
				number[corner] = 0
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	for j: int in range(side):
		for i: int in range(side):
			if number[j * side + i] < 0:
				continue
			number[j * side + i] = vertices.size()
			vertices.append(Vector3(i * step - reach, 0.0, j * step - reach))
			colours.append(Color(0.0, 0.0, 0.0, 1.0))
	var indices := PackedInt32Array()
	for j: int in range(across):
		for i: int in range(across):
			if left_out.has_point(Vector2i(i, j)):
				continue
			var a: int = number[j * side + i]
			var b: int = number[j * side + i + 1]
			var c: int = number[(j + 1) * side + i]
			var d: int = number[(j + 1) * side + i + 1]
			if ((i + j) & 1) == 0:
				indices.append_array(PackedInt32Array([a, b, d, a, d, c]))
			else:
				indices.append_array(PackedInt32Array([a, b, c, b, d, c]))
	var border: Array[PackedInt32Array] = []
	for edge: int in range(4):
		var line := PackedInt32Array()
		for k: int in range(side):
			match edge:
				0: line.append(number[k])
				1: line.append(number[across * side + k])
				2: line.append(number[k * side])
				3: line.append(number[k * side + across])
		border.append(line)
	for line: PackedInt32Array in border:
		var first: int = vertices.size()
		for k: int in range(side):
			vertices.append(vertices[line[k]])
			colours.append(Color(1.0, 0.0, 0.0, 1.0))
		for k: int in range(side - 1):
			var p: int = line[k]
			var q: int = line[k + 1]
			var dp: int = first + k
			var dq: int = first + k + 1
			indices.append_array(PackedInt32Array([p, q, dp, q, dq, dp, p, dp, q, q, dp, dq]))
	var made: Array = []
	made.resize(Mesh.ARRAY_MAX)
	made[Mesh.ARRAY_VERTEX] = vertices
	made[Mesh.ARRAY_COLOR] = colours
	made[Mesh.ARRAY_INDEX] = indices
	return made

static func _lcm(a: int, b: int) -> int:
	var x: int = a
	var y: int = b
	while y != 0:
		var r: int = x % y
		x = y
		y = r
	return a / x * b
