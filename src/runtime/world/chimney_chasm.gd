class_name ChimneyChasm
extends RefCounted

const DEPTH: float = 160.0
const SEEN_DEPTH: float = 118.0
const DARKEN: float = 34.0
const TOP_LIGHT: float = 0.5
const COOL_BY: float = 55.0
const ROCK := Color(0.42, 0.39, 0.35)
const COLD := Color(0.27, 0.32, 0.39)
const WALL_UNDER: float = 10.0
const WALL_OVERLAP: float = 2.0
const ALONG: float = 3.0
const COURSE_LEAST: float = 7.0
const COURSE_MOST: float = 11.0
const BACK: float = 0.7
const BACK_MOST: float = 7.0
const ROUGH: float = 2.4
const CHIPPED: float = 0.9
const HOLLOW: float = 0.5
const SAG: float = 1.6
const GRAIN: float = 0.45
const LEDGE_FROM: float = 0.12
const LEDGE_GROWTH: float = 9.0
const LEDGE_MOST: float = 3.2
const LEDGE_THICK: float = 0.9
const LEDGE_LIGHT: float = 1.6
const UNDERCUT: float = 0.3
const UPRIGHT: int = 0
const LEVEL: int = 1
const FLAT: int = -1
const COLLAR_EVERY: float = 12.0
const COLLAR_OUT: float = 0.7
const COLLAR_HIGH: float = 1.5

static func light(depth: float) -> float:
	return exp(-maxf(depth, 0.0) / DARKEN) * (1.0 - smoothstep(SEEN_DEPTH * 0.7, SEEN_DEPTH, depth))

static func stone(depth: float, part: float = 1.0) -> Color:
	var shade: float = TOP_LIGHT * light(depth) * part
	var tone: Color = ROCK.lerp(COLD, smoothstep(0.0, COOL_BY, depth))
	return Color(tone.r * shade, tone.g * shade, tone.b * shade)

static func lowest_floor(level: Dictionary) -> float:
	var floor_y: float = TypedRead.num(level, "floor")
	return minf(floor_y, TypedRead.num(TypedRead.dict(level, "core"), "base", floor_y))

static func wall_drop(level: Dictionary) -> float:
	return TypedRead.num(level, "floor") - lowest_floor(level) + WALL_UNDER

static func build(catalogue: MapCatalogue, level: Dictionary, origin: Vector3i) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "Chasm"
	node.mesh = mesh(ChimneyShaft.outline_loops(ChimneyLevels.outline_cells(catalogue, level)), level, origin)
	node.material_override = ChimneyShaft.walls_material()
	DrawReach.none(node)
	return node

static func mesh(loops: Array[PackedVector2Array], level: Dictionary, origin: Vector3i) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var floor_y: float = TypedRead.num(level, "floor")
	for loop: PackedVector2Array in loops:
		add_cliff(tool, loop, floor_y, wall_drop(level) - WALL_OVERLAP, origin)
		add_bottom(tool, loop, floor_y - DEPTH, origin)
	add_pier(tool, TypedRead.dict(level, "core"), floor_y, origin)
	tool.generate_normals()
	return GpuReadback.made(tool)

static func rock() -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = 4711
	noise.frequency = 0.06
	return noise

static func add_cliff(tool: SurfaceTool, loop: PackedVector2Array, floor_y: float, top: float, origin: Vector3i) -> void:
	var line: PackedVector2Array = rounded(loop)
	var noise: FastNoiseLite = rock()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1399634
	var depth: float = top
	var back: float = 0.0
	var upper: Array[Vector3] = ring(line, noise, floor_y, depth, back, origin)
	while depth < SEEN_DEPTH:
		var next: float = depth + rng.randf_range(COURSE_LEAST, COURSE_MOST)
		var half: float = (depth + next) * 0.5
		var hollow: Array[Vector3] = ring(line, noise, floor_y, half, back + HOLLOW, origin)
		var foot: Array[Vector3] = ring(line, noise, floor_y, next, back, origin)
		tool.set_smooth_group(UPRIGHT)
		var middle: PackedColorArray = worn(hollow, noise, origin, stone(half))
		band(tool, upper, hollow, worn(upper, noise, origin, stone(depth)), middle)
		band(tool, hollow, foot, middle, worn(foot, noise, origin, stone(next)))
		var edge: Array[Vector3] = ring(line, noise, floor_y, next, back, origin, true)
		tool.set_smooth_group(LEVEL)
		band(tool, foot, edge, worn(foot, noise, origin, stone(next, LEDGE_LIGHT)), worn(edge, noise, origin, stone(next, LEDGE_LIGHT)))
		var under: Array[Vector3] = ring(line, noise, floor_y, next, back, origin, true, LEDGE_THICK)
		tool.set_smooth_group(UPRIGHT)
		band(tool, edge, under, worn(edge, noise, origin, stone(next)), even(under, stone(next, UNDERCUT)))
		depth = next + LEDGE_THICK
		back = minf(back + BACK, BACK_MOST)
		upper = ring(line, noise, floor_y, depth, back, origin)
		tool.set_smooth_group(LEVEL)
		band(tool, under, upper, even(under, stone(next, UNDERCUT)), even(upper, stone(depth, UNDERCUT)))
	var last: Array[Vector3] = []
	for point: Vector3 in upper:
		last.append(Vector3(point.x, ChimneyShaft.in_window(Vector2.ZERO, floor_y - DEPTH, origin).y, point.z))
	tool.set_smooth_group(UPRIGHT)
	band(tool, upper, last, even(upper, Color.BLACK), even(last, Color.BLACK))

static func ring(line: PackedVector2Array, noise: FastNoiseLite, floor_y: float, depth: float, back: float, origin: Vector3i,
		ledge: bool = false, lower: float = 0.0) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for i: int in range(line.size()):
		var at: Vector2 = line[i] * Grid.SIZE
		var out: float = back + ROUGH * (0.5 + 0.5 * noise.get_noise_3d(at.x, depth, at.y)) + CHIPPED * noise.get_noise_3d(at.x * 5.0, depth * 5.0, at.y * 5.0)
		if ledge:
			out -= ledge_at(noise, at, depth)
		var sag: float = SAG * noise.get_noise_3d(at.x * 2.0 + 90.0, depth * 2.0, at.y * 2.0)
		found.append(ChimneyShaft.in_window((at + ChimneyShaft.outward(line, i) * out) / Grid.SIZE, floor_y - depth - lower - sag, origin))
	return found

static func ledge_at(noise: FastNoiseLite, at: Vector2, depth: float) -> float:
	return clampf((noise.get_noise_3d(at.x * 0.8 + 300.0, depth * 2.0, at.y * 0.8) - LEDGE_FROM) * LEDGE_GROWTH, 0.0, LEDGE_MOST)

static func rounded(loop: PackedVector2Array) -> PackedVector2Array:
	var dense := PackedVector2Array()
	for i: int in range(loop.size()):
		var next: Vector2 = loop[(i + 1) % loop.size()]
		var pieces: int = maxi(1, ceili(loop[i].distance_to(next) * Grid.SIZE / ALONG))
		for k: int in range(pieces):
			dense.append(loop[i].lerp(next, float(k) / pieces))
	var count: int = dense.size()
	var found := PackedVector2Array()
	for i: int in range(count):
		found.append(dense[i] * 0.5 + (dense[(i - 1 + count) % count] + dense[(i + 1) % count]) * 0.25)
	return found

static func band(tool: SurfaceTool, upper: Array[Vector3], lower: Array[Vector3], high: PackedColorArray, low: PackedColorArray) -> void:
	for i: int in range(upper.size()):
		var j: int = (i + 1) % upper.size()
		if upper[i] == lower[i] and upper[j] == lower[j]:
			continue
		var corners: Array[Vector3] = [upper[i], upper[j], lower[j], lower[i]]
		var tones: Array[Color] = [high[i], high[j], low[j], low[i]]
		for t: int in [0, 1, 2, 0, 2, 3]:
			tool.set_color(tones[t])
			tool.add_vertex(corners[t])

static func even(points: Array[Vector3], tone: Color) -> PackedColorArray:
	var found := PackedColorArray()
	found.resize(points.size())
	found.fill(tone)
	return found

static func worn(points: Array[Vector3], noise: FastNoiseLite, origin: Vector3i, tone: Color) -> PackedColorArray:
	var found := PackedColorArray()
	var shift: Vector3 = RectIndex.units(origin)
	for point: Vector3 in points:
		var grain: float = 1.0 + GRAIN * noise.get_noise_3dv((point + shift) * 4.0)
		found.append(Color(tone.r * grain, tone.g * grain, tone.b * grain))
	return found

static func add_bottom(tool: SurfaceTool, loop: PackedVector2Array, height: float, origin: Vector3i) -> void:
	var bounds := Rect2(loop[0], Vector2.ZERO)
	for point: Vector2 in loop:
		bounds = bounds.expand(point)
	bounds = bounds.grow(1.0)
	var corners: Array[Vector2] = [bounds.position, Vector2(bounds.end.x, bounds.position.y), bounds.end, Vector2(bounds.position.x, bounds.end.y)]
	for t: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(Color.BLACK)
		tool.add_vertex(ChimneyShaft.in_window(corners[t], height, origin))

static func add_pier(tool: SurfaceTool, core: Dictionary, floor_y: float, origin: Vector3i) -> void:
	var pillar: Dictionary = TypedRead.dict(core, "pillar")
	var middle: Vector2 = core["middle"]
	var turn: float = deg_to_rad(TypedRead.num(core, "turn"))
	var radius: float = TypedRead.num(pillar, "radius") * TypedRead.num(core, "scale", 1.0)
	var sides: int = TypedRead.int_of(pillar, "sides")
	var own: Color = Color(TypedRead.strings(pillar, "colours")[0]).linear_to_srgb()
	var high: float = ChimneyPier.lowest(core, floor_y)
	var bottom: float = floor_y - DEPTH
	tool.set_smooth_group(FLAT)
	while high > bottom:
		var low: float = maxf(high - COLLAR_EVERY, bottom)
		var under: float = maxf(high - COLLAR_HIGH, low)
		var shades: Array[Color] = []
		for height: float in [high, under, low]:
			var shade: float = light(floor_y - height)
			shades.append(Color(own.r * shade, own.g * shade, own.b * shade))
		var dark := Color(shades[1].r * UNDERCUT, shades[1].g * UNDERCUT, shades[1].b * UNDERCUT)
		var top: Array[Vector3] = round_pier(middle, turn, radius, sides, high, origin)
		var brim: Array[Vector3] = round_pier(middle, turn, radius + COLLAR_OUT, sides, high, origin)
		var lip: Array[Vector3] = round_pier(middle, turn, radius + COLLAR_OUT, sides, under, origin)
		var neck: Array[Vector3] = round_pier(middle, turn, radius, sides, under, origin)
		var foot: Array[Vector3] = round_pier(middle, turn, radius, sides, low, origin)
		band(tool, top, brim, even(top, shades[0]), even(brim, shades[0]))
		band(tool, brim, lip, even(brim, shades[0]), even(lip, shades[1]))
		band(tool, lip, neck, even(lip, dark), even(neck, dark))
		band(tool, neck, foot, even(neck, shades[1]), even(foot, shades[2]))
		high = low

static func round_pier(middle: Vector2, turn: float, out: float, sides: int, height: float, origin: Vector3i) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for side: int in range(sides):
		found.append(ChimneyShaft.in_window(middle, height, origin) + Vector3.RIGHT.rotated(Vector3.DOWN, TAU * side / sides).rotated(Vector3.UP, turn) * out)
	return found
