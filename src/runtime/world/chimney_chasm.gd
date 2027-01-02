class_name ChimneyChasm
extends RefCounted

const DEPTH: float = 160.0
const SEEN_DEPTH: float = 118.0
const DARKEN: float = 34.0
const COOL_BY: float = 55.0
const ROCK := Color(0.42, 0.39, 0.35)
const COLD := Color(0.27, 0.32, 0.39)
const BEGIN: float = 1.0
const ALONG: float = 3.0
const DOWN: float = 2.2
const DOWN_GROWTH: float = 0.03
const BACK: float = 6.0
const RELIEF_BY: float = 22.0
const BLOCK: float = 6.0
const BLOCK_WIDE: float = 19.0
const SHARD: float = 1.8
const SHARD_WIDE: float = 8.0
const CHIPPED: float = 0.8
const CLEFT: float = 3.5
const CLEFT_NARROW: float = 0.13
const FORWARD: float = 0.88
const SAG: float = 1.3
const LEAN: float = 0.42
const TALL: float = 0.6
const FLAT: int = -1
const UNDERCUT: float = 0.3
const COLLAR_EVERY: float = 12.0
const COLLAR_OUT: float = 0.7
const COLLAR_HIGH: float = 1.5
const GLOW := Color(0.80, 0.95, 1.20)
const GLOW_FROM := Vector3(0.55, 0.65, -0.52)
const GLOW_AWAY: float = 0.32

class Rock extends RefCounted:
	var soft := FastNoiseLite.new()
	var blocks := FastNoiseLite.new()
	var shards := FastNoiseLite.new()

	func _init() -> void:
		soft.seed = 4711
		soft.frequency = 0.06
		blocks.seed = 4712
		blocks.frequency = 1.0 / BLOCK_WIDE
		shards.seed = 4713
		shards.frequency = 1.0 / SHARD_WIDE
		for cells: FastNoiseLite in [blocks, shards] as Array[FastNoiseLite]:
			cells.noise_type = FastNoiseLite.TYPE_CELLULAR
			cells.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
			cells.fractal_type = FastNoiseLite.FRACTAL_NONE
			cells.domain_warp_enabled = true
			cells.domain_warp_amplitude = 6.0
			cells.domain_warp_frequency = 0.05

	func face(at: Vector2, depth: float) -> Vector2:
		var leant := Vector3(at.x * cos(LEAN) + depth * sin(LEAN), (depth * cos(LEAN) - at.x * sin(LEAN)) * TALL, at.y)
		var block: float = blocks.get_noise_3dv(leant) * 0.5 + 0.5
		var shard: float = shards.get_noise_3dv(leant) * 0.5 + 0.5
		var cleft: float = maxf(0.0, 1.0 - absf(soft.get_noise_3d(at.x * 0.9 + 40.0, depth * 0.22 + at.x * 0.12, at.y * 0.9)) / CLEFT_NARROW)
		var out: float = 0.0 if block > FORWARD else BLOCK * block + SHARD * shard + CLEFT * cleft
		out += CHIPPED * soft.get_noise_3d(at.x * 4.0, depth * 4.0, at.y * 4.0)
		var grain: float = 1.0 + 0.25 * soft.get_noise_3d(at.x * 6.0, depth * 6.0, at.y * 6.0)
		return Vector2(out * smoothstep(-6.0, RELIEF_BY, depth) + BACK * smoothstep(10.0, 110.0, depth),
			(1.3 - 0.6 * block) * (0.6 + 0.55 * maxf(0.0, shard - cleft)) * grain)

class Row extends RefCounted:
	var points: Array[Vector3] = []
	var tones := PackedColorArray()

static func light(depth: float) -> float:
	return exp(-maxf(depth, 0.0) / DARKEN) * (1.0 - smoothstep(SEEN_DEPTH * 0.7, SEEN_DEPTH, depth))

static func stone(depth: float, part: float = 1.0) -> Color:
	var shade: float = light(depth) * part
	var tone: Color = ROCK.lerp(COLD, smoothstep(0.0, COOL_BY, depth))
	return Color(tone.r * shade, tone.g * shade, tone.b * shade)

static func build(catalogue: MapCatalogue, level: Dictionary, origin: Vector3i) -> MeshInstance3D:
	var rims: Array[ChimneyShaft.Rim] = ChimneyShaft.rims(catalogue, level)
	if rims.is_empty():
		return null
	var node := MeshInstance3D.new()
	node.name = "Chasm"
	node.mesh = mesh(rims, level, origin)
	node.material_override = painted()
	DrawReach.none(node)
	return node

static func painted() -> StandardMaterial3D:
	return MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.CULL_OFF | MaterialLibrary.NO_FOG | MaterialLibrary.UNSHADED)

static func warm_drawn() -> Array[Dictionary]:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(FLAT)
	add_bottom(tool, PackedVector2Array([Vector2.ZERO, Vector2.ONE]), 0.0, Vector3i.ZERO)
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = GpuReadback.made(tool)
	node.material_override = painted()
	return [{"piece": node}]

static func mesh(rims: Array[ChimneyShaft.Rim], level: Dictionary, origin: Vector3i) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(FLAT)
	var floor_y: float = TypedRead.num(level, "floor")
	for rim: ChimneyShaft.Rim in rims:
		add_cliff(tool, spaced(rim), floor_y, origin)
		add_bottom(tool, rim.points, floor_y - DEPTH, origin)
	add_pier(tool, TypedRead.dict(level, "core"), floor_y, origin)
	tool.generate_normals()
	return GpuReadback.made(tool)

static func depths() -> PackedFloat32Array:
	var found := PackedFloat32Array([BEGIN])
	while found[-1] < SEEN_DEPTH:
		found.append(found[-1] + DOWN + found[-1] * DOWN_GROWTH)
	return found

static func add_cliff(tool: SurfaceTool, rim: ChimneyShaft.Rim, floor_y: float, origin: Vector3i) -> void:
	var line: PackedVector2Array = rim.points
	var rock := Rock.new()
	var outs := PackedVector2Array()
	for i: int in range(line.size()):
		outs.append(outward(line, i))
	var upper := Row.new()
	var back := Row.new()
	for i: int in range(line.size()):
		var height: float = floor_y + rim.rises[i]
		upper.points.append(ChimneyShaft.in_window(line[i], height, origin))
		upper.tones.append(stone(0.0, rock.face(line[i] * Grid.SIZE, 0.0).y))
		back.points.append(ChimneyShaft.in_window(line[i] + outs[i] * ChimneyShaft.LIP_BACK / Grid.SIZE, height, origin))
		back.tones.append(stone(0.0))
	add_rock(tool, back, upper, 0)
	var turn: int = 1
	for depth: float in depths():
		var lower: Row = row(rock, line, outs, floor_y, depth, origin)
		add_rock(tool, upper, lower, turn)
		turn += 1
		upper = lower
	var last: Array[Vector3] = []
	for point: Vector3 in upper.points:
		last.append(Vector3(point.x, ChimneyShaft.in_window(Vector2.ZERO, floor_y - DEPTH, origin).y, point.z))
	band(tool, upper.points, last, Color.BLACK, Color.BLACK)

static func row(rock: Rock, line: PackedVector2Array, outs: PackedVector2Array, floor_y: float, depth: float, origin: Vector3i) -> Row:
	var found := Row.new()
	for i: int in range(line.size()):
		var at: Vector2 = line[i] * Grid.SIZE
		var face: Vector2 = rock.face(at, depth)
		var sag: float = SAG * rock.soft.get_noise_3d(at.x * 3.0 + 90.0, depth * 3.0, at.y * 3.0) * smoothstep(0.0, RELIEF_BY, depth)
		found.points.append(ChimneyShaft.in_window((at + outs[i] * face.x) / Grid.SIZE, floor_y - depth - sag, origin))
		found.tones.append(stone(depth, face.y))
	return found

static func add_rock(tool: SurfaceTool, upper: Row, lower: Row, turn: int) -> void:
	for i: int in range(upper.points.size()):
		var j: int = (i + 1) % upper.points.size()
		var corners: Array[Vector3] = [upper.points[i], upper.points[j], lower.points[j], lower.points[i]]
		var tones: Array[Color] = [upper.tones[i], upper.tones[j], lower.tones[j], lower.tones[i]]
		var order: Array[int] = [0, 1, 2, 0, 2, 3]
		if (i + turn) % 2 == 0:
			order = [0, 1, 3, 1, 2, 3]
		for k: int in range(0, order.size(), 3):
			add_lit(tool, corners, tones, order.slice(k, k + 3))

static func add_lit(tool: SurfaceTool, corners: Array[Vector3], tones: Array[Color], order: Array[int]) -> void:
	var normal: Vector3 = (corners[order[1]] - corners[order[0]]).cross(corners[order[2]] - corners[order[0]]).normalized()
	var facing: float = 0.5 + 0.5 * normal.dot(GLOW_FROM.normalized())
	var shade: float = lerpf(GLOW_AWAY, 1.0, facing * facing)
	for t: int in order:
		var tone: Color = tones[t]
		tool.set_color(Color(tone.r * GLOW.r * shade, tone.g * GLOW.g * shade, tone.b * GLOW.b * shade))
		tool.add_vertex(corners[t])

static func outward(line: PackedVector2Array, i: int) -> Vector2:
	var count: int = line.size()
	var sum := Vector2.ZERO
	for k: int in range(-2, 3):
		sum += ChimneyShaft.outward(line, (i + k + count) % count)
	return sum.normalized()

static func spaced(rim: ChimneyShaft.Rim) -> ChimneyShaft.Rim:
	var line: PackedVector2Array = rim.points
	var length: float = 0.0
	for i: int in range(line.size()):
		length += line[i].distance_to(line[(i + 1) % line.size()])
	var step: float = length / maxi(3, ceili(length * Grid.SIZE / ALONG))
	var found := ChimneyShaft.Rim.new()
	var left: float = 0.0
	for i: int in range(line.size()):
		var j: int = (i + 1) % line.size()
		var next: Vector2 = line[j]
		var long: float = line[i].distance_to(next)
		while left < long - step * 0.001:
			found.points.append(line[i].lerp(next, left / long))
			found.rises.append(lerpf(rim.rises[i], rim.rises[j], left / long))
			left += step
		left -= long
	return found

static func band(tool: SurfaceTool, upper: Array[Vector3], lower: Array[Vector3], high: Color, low: Color) -> void:
	for i: int in range(upper.size()):
		var j: int = (i + 1) % upper.size()
		var corners: Array[Vector3] = [upper[i], upper[j], lower[j], lower[i]]
		var tones: Array[Color] = [high, high, low, low]
		add_lit(tool, corners, tones, [0, 1, 2])
		add_lit(tool, corners, tones, [0, 2, 3])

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
	var tint: Color = core.get("tint", Color.WHITE)
	var own: Color = ChimneyPier.stone(pillar, 0, tint)
	var high: float = ChimneyPier.lowest(core, floor_y)
	var bottom: float = floor_y - DEPTH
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
		band(tool, top, brim, shades[0], shades[0])
		band(tool, brim, lip, shades[0], shades[1])
		band(tool, lip, neck, dark, dark)
		band(tool, neck, foot, shades[1], shades[2])
		high = low

static func round_pier(middle: Vector2, turn: float, out: float, sides: int, height: float, origin: Vector3i) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for side: int in range(sides):
		found.append(ChimneyShaft.in_window(middle, height, origin) + Vector3.RIGHT.rotated(Vector3.DOWN, TAU * side / sides).rotated(Vector3.UP, turn) * out)
	return found
