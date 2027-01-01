class_name SilverSpan
extends RefCounted

const LOOK: String = "silver_hung"
const HANGERS: Array[float] = [-5.0, -2.5, 2.5, 5.0]
const GUARDS: Array[float] = [-7.75, 0.0, 7.75]
const RAILS: Dictionary[float, float] = {1.08: 0.035, 0.62: 0.016}
const SEAT_END: float = 7.85
const GIRDER_IN: float = 0.3
const RAIL_IN: float = 0.1
const SHOE_Y: float = -0.1895
const SHOE_HEIGHT: float = 0.093

const SLATS: int = 32
const SLAT_HALF: float = 3.498
const SLAT_EDGE: Array[Vector2] = [Vector2(0.208, 0.0), Vector2(0.22, -0.012), Vector2(0.22, -0.095), Vector2(0.195, -0.12)]
const SLAT_TONES: Array[Color] = [MetalShape.BURNISHED, MetalShape.DARK_SILVER, MetalShape.BURNISHED]
const SLAT_BANDS: Array[Vector2] = [
	Vector2(0.208, 0.0), Vector2(0.22, -0.012), Vector2(0.22, -0.035), Vector2(0.22, -0.047), Vector2(0.22, -0.0685), Vector2(0.22, -0.0795), Vector2(0.22, -0.095), Vector2(0.195, -0.12)
]
const BAND_TONES: Array[Color] = [MetalShape.DARK_SILVER, MetalShape.DARK_SILVER, MetalShape.BURNISHED, MetalShape.DARK_SILVER, MetalShape.COLD_IRON, MetalShape.DARK_SILVER, MetalShape.DARK_SILVER]
const GRAIN: float = 0.07
const GRAIN_LANES: int = 4
const GRAIN_ROWS: int = 6

const CHAIN_FOOT: float = 0.2
const JOINT: float = 1.1
const SOCKET: float = 0.19
const SOCKET_RADIUS: float = 0.1
const CORE: float = 0.03
const STRANDS: int = 6
const STRAND_SIDES: int = 5
const STRAND_STEP: float = 0.14
const STRAND_TURN: float = 1.2
const STRAND_OUT: float = 0.047
const STRAND_RADIUS: float = 0.0165


static func build(view: RoomObjectView) -> void:
	var metal := MetalShape.new()
	for index: int in SLATS:
		slat(metal, index)
	for side: float in [-1.0, 1.0]:
		var z := side * edge()
		girder(metal, side * (WayShape.deck_width() * 0.5 - GIRDER_IN))
		for height: float in RAILS:
			for run: Vector2 in ObjectBridges.rail_runs(view, z):
				metal.rail(MetalShape.DARK_SILVER, Vector3(run.x, height, z), run.y - run.x, Vector2(1.25, 1.0) * RAILS[height], 10)
		for x: float in ObjectBridges.edge_posts(view, z, GUARDS):
			guard(metal, x, side)
	for foot: Vector3 in stations(ObjectBridges.open_edges(view)):
		hanger_foot(metal, foot)
	view.mesh(metal.mesh(), Vector3.ZERO, null)


static func edge() -> float:
	return WayShape.deck_width() * 0.5 - RAIL_IN


static func stations(edges: Array[Vector3]) -> PackedVector3Array:
	var found := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		for x: float in HANGERS:
			if not ObjectBridges.edge_open(edges, side, x, 0.2):
				found.append(Vector3(x, 0.0, side * edge()))
	return found


static func upper_mesh(feet: PackedVector3Array, rises: PackedFloat32Array) -> ArrayMesh:
	var parts: Array[Mesh] = []
	for rise: float in rises:
		parts.append(MaterialLibrary.shapes().built("silver_chain|%.4f" % rise, upper_chain.bind(rise)))
	return MetalShape.joined(parts, feet)


static func upper_chain(rise: float) -> ArrayMesh:
	var metal := MetalShape.new()
	chain(metal, Vector3.ZERO, JOINT, rise - SOCKET + 0.03)
	metal.turned(Vector3.ZERO, [Vector2(rise - SOCKET, 0.063), Vector2(rise - 0.15, 0.077), Vector2(rise - 0.13, 0.06), Vector2(rise - 0.064, SOCKET_RADIUS),
		Vector2(rise, SOCKET_RADIUS)], [MetalShape.BURNISHED, MetalShape.DARK_SILVER, MetalShape.FOLDED, MetalShape.COLD_IRON], 12)
	return metal.mesh()


static func slat(metal: MetalShape, index: int) -> void:
	var x := ObjectBridges.DECK_LENGTH * ((index + 0.5) / SLATS - 0.5)
	for row: int in GRAIN_ROWS:
		var near := lerpf(-SLAT_HALF, SLAT_HALF, float(row) / GRAIN_ROWS)
		var far := lerpf(-SLAT_HALF, SLAT_HALF, float(row + 1) / GRAIN_ROWS)
		for lane: int in GRAIN_LANES:
			var left := x + lerpf(-SLAT_EDGE[0].x, SLAT_EDGE[0].x, float(lane) / GRAIN_LANES)
			var right := x + lerpf(-SLAT_EDGE[0].x, SLAT_EDGE[0].x, float(lane + 1) / GRAIN_LANES)
			metal.quad(
				MetalShape.FOLDED,
				[Vector3(left, 0, far), Vector3(right, 0, far), Vector3(right, 0, near), Vector3(left, 0, near)],
				[grain(index, lane, row + 1), grain(index, lane + 1, row + 1), grain(index, lane + 1, row), grain(index, lane, row)]
			)
		slat_side(metal, x, 0, near, far)
	for fold: int in [1, 2]:
		slat_side(metal, x, fold, -SLAT_HALF, SLAT_HALF)
	var low := SLAT_EDGE[SLAT_EDGE.size() - 1]
	metal.quad(MetalShape.COLD_IRON, [Vector3(x - low.x, low.y, -SLAT_HALF), Vector3(x + low.x, low.y, -SLAT_HALF), Vector3(x + low.x, low.y, SLAT_HALF), Vector3(x - low.x, low.y, SLAT_HALF)])
	for end: float in [-1.0, 1.0]:
		for band: int in BAND_TONES.size():
			var top := SLAT_BANDS[band]
			var under := SLAT_BANDS[band + 1]
			var z := end * SLAT_HALF
			metal.quad(BAND_TONES[band], [Vector3(x - end * under.x, under.y, z), Vector3(x + end * under.x, under.y, z), Vector3(x + end * top.x, top.y, z), Vector3(x - end * top.x, top.y, z)])


static func slat_side(metal: MetalShape, x: float, fold: int, near: float, far: float) -> void:
	var top := SLAT_EDGE[fold]
	var under := SLAT_EDGE[fold + 1]
	metal.quad(SLAT_TONES[fold], [Vector3(x + top.x, top.y, far), Vector3(x + under.x, under.y, far), Vector3(x + under.x, under.y, near), Vector3(x + top.x, top.y, near)])
	metal.quad(SLAT_TONES[fold], [Vector3(x - top.x, top.y, near), Vector3(x - under.x, under.y, near), Vector3(x - under.x, under.y, far), Vector3(x - top.x, top.y, far)])


static func grain(index: int, lane: int, row: int) -> float:
	return 1.0 + GRAIN * (2.0 * ObjectBridges.rock_noise(index * 5.3 + lane * 2.7, row * 0.45) - 1.0)


static func girder(metal: MetalShape, z: float) -> void:
	metal.box(MetalShape.COLD_IRON, Vector3(0, -0.171, z), Vector3(2.0 * SEAT_END, 0.102, 0.22))
	metal.box(MetalShape.DARK_SILVER, Vector3(0, -0.231, z), Vector3(2.0 * SEAT_END, 0.018, 0.26))
	for end: float in [-1.0, 1.0]:
		metal.box(MetalShape.DARK_SILVER, Vector3(end * (SEAT_END - 0.1), -0.141, z), Vector3(0.2, 0.042, 0.28))
		metal.box(MetalShape.COLD_IRON, Vector3(end * (SEAT_END - 0.06), -0.182, z), Vector3(0.09, 0.04, 0.274))
		metal.box(MetalShape.BURNISHED, Vector3(end * (SEAT_END - 0.02), -0.149, z), Vector3(0.038, 0.058, 0.293))


static func guard(metal: MetalShape, x: float, side: float) -> void:
	metal.box(MetalShape.DARK_SILVER, Vector3(x, SHOE_Y, side * (edge() - 0.107)), Vector3(0.132, SHOE_HEIGHT, 0.35))
	metal.turned(
		Vector3(x, 0, side * edge()),
		[Vector2(-0.18, 0.047), Vector2(0, 0.066), Vector2(0.085, 0.062), Vector2(0.19, 0.035), Vector2(0.98, 0.024), Vector2(1.05, 0.048), Vector2(1.08, 0.036)],
		[MetalShape.COLD_IRON, MetalShape.DARK_SILVER, MetalShape.FOLDED, MetalShape.DARK_SILVER, MetalShape.BURNISHED, MetalShape.FOLDED],
		8
	)


static func hanger_foot(metal: MetalShape, foot: Vector3) -> void:
	metal.box(MetalShape.DARK_SILVER, foot + Vector3(0, SHOE_Y, -0.09 * signf(foot.z)), Vector3(0.176, SHOE_HEIGHT, 0.392))
	metal.turned(
		foot,
		[Vector2(-0.24, 0.065), Vector2(-0.21, 0.105), Vector2(0.055, 0.105), Vector2(0.1, 0.076), Vector2(0.19, 0.065), Vector2(0.2, 0.083), Vector2(0.23, 0.083), Vector2(0.25, 0.05)],
		[MetalShape.BURNISHED, MetalShape.DARK_SILVER, MetalShape.FOLDED, MetalShape.COLD_IRON, MetalShape.BURNISHED, MetalShape.FOLDED, MetalShape.DARK_SILVER],
		12
	)
	chain(metal, foot, CHAIN_FOOT, JOINT)
	for height: float in RAILS:
		metal.turned(
			foot,
			[
				Vector2(height - 0.068, 0.063),
				Vector2(height - 0.048, 0.076),
				Vector2(height - 0.034, 0.071),
				Vector2(height + 0.034, 0.071),
				Vector2(height + 0.048, 0.076),
				Vector2(height + 0.068, 0.063)
			],
			[MetalShape.FOLDED, MetalShape.BURNISHED, MetalShape.DARK_SILVER, MetalShape.BURNISHED, MetalShape.FOLDED],
			12
		)


static func chain(metal: MetalShape, foot: Vector3, from: float, to: float) -> void:
	metal.turned(foot, [Vector2(from, CORE), Vector2(to, CORE)], [MetalShape.COLD_IRON], 8)
	var rows := ceili((to - from) / STRAND_STEP)
	for strand: int in STRANDS:
		var tone := MetalShape.BURNISHED if strand % 2 == 0 else MetalShape.FOLDED
		for row: int in rows:
			var low := lerpf(from, to, float(row) / rows)
			var high := lerpf(from, to, float(row + 1) / rows)
			for j: int in STRAND_SIDES:
				var here := Vector3(cos(TAU * j / STRAND_SIDES), 0, sin(TAU * j / STRAND_SIDES))
				var next := Vector3(cos(TAU * ((j + 1) % STRAND_SIDES) / STRAND_SIDES), 0, sin(TAU * ((j + 1) % STRAND_SIDES) / STRAND_SIDES))
				metal.quad(
					tone,
					[
						foot + strand_at(strand, low) + next * STRAND_RADIUS,
						foot + strand_at(strand, low) + here * STRAND_RADIUS,
						foot + strand_at(strand, high) + here * STRAND_RADIUS,
						foot + strand_at(strand, high) + next * STRAND_RADIUS
					],
					[1.0, 1.0, 1.0, 1.0],
					[next, here, here, next]
				)


static func strand_at(strand: int, height: float) -> Vector3:
	var angle := TAU * (height / STRAND_TURN + float(strand) / STRANDS)
	return Vector3(STRAND_OUT * cos(angle), height, STRAND_OUT * sin(angle))
