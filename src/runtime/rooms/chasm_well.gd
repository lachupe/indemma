class_name ChasmWell
extends RefCounted

const LEVELS: Array[float] = [-0.06, -0.45, -0.95, -1.5, -2.1, -2.8, -3.6, -4.5, -5.5, -6.6, -7.8, -9.1, -10.5, -12.2, -RoomFloor.CHASM_DROP]
const ALONG: float = 1.0
const LEDGE: float = 0.85
const LEDGE_LEAST: float = 0.5
const OPEN_INTO: float = 0.45
const OPEN_FALL: float = 1.2
const INTO_MOST: float = 2.0
const RELIEF: float = 0.85
const BED: float = 0.4
const BED_HEIGHT: float = 1.7
const SHADE_TOP: float = 0.95
const BLACK_FROM: float = 10.0
const SILL_PAST: float = 1.2
const SILL_TOP: float = 0.0

static func build(view: MapRoomView, catalogue: MapCatalogue) -> void:
	if view.miniature or not view.bridge or not BridgeCatalogue.over_chasm(catalogue, view.id):
		return
	var noise: FastNoiseLite = relief_noise()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in range(4):
		var walled: bool = RoomSides.walled(view, side, view.open_sides[side], view.doors.has(Grid.SIDES[side]))
		if joins_chasm(catalogue, view.id, side) and not walled:
			continue
		line_side(tool, view, side, walled, noise)
		if view.open_sides[side]:
			sill(tool, view.normals[side])
	var rock := MeshInstance3D.new()
	rock.name = "ChasmWell"
	rock.mesh = GpuReadback.made(tool)
	rock.material_override = cave_rock(view, catalogue)
	DrawReach.none(rock)
	RoomGroundFrame.ground_node(view).add_child(rock)

static func cave_rock(view: MapRoomView, catalogue: MapCatalogue) -> Material:
	var shells: TileStore = TileStore.of(catalogue)
	for side: int in range(4):
		for other: Variant in catalogue.layout.beside(view.id, side):
			if shells.owns(str(other)):
				return RockMass.shared_material(Color.html(shells.rock_of[str(other)]))
	return RockMass.shared_material(Palette.COUNTRY * RockMass.ROCK_TONE)

static func joins_chasm(catalogue: MapCatalogue, id: String, side: int) -> bool:
	return catalogue.layout.beside(id, side).any(func(other: Variant) -> bool: return BridgeCatalogue.over_chasm(catalogue, str(other)))

static func line_side(tool: SurfaceTool, view: MapRoomView, side: int, walled: bool, noise: FastNoiseLite) -> void:
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var steps: int = int(Grid.SIZE / ALONG)
	var columns: Array[PackedVector3Array] = []
	for step: int in range(steps + 1):
		columns.append(column(view, side, tangent * (step * ALONG - Grid.SIZE / 2.0), walled, noise))
	var bends: Array[PackedVector3Array] = []
	for step: int in range(steps + 1):
		bends.append(bend(columns[maxi(step - 1, 0)], columns[step], columns[mini(step + 1, steps)], normal))
	for step: int in range(steps):
		strip(tool, columns[step], columns[step + 1], bends[step], bends[step + 1])
	for end: int in [0, steps]:
		var outward: Vector3 = -tangent if end == 0 else tangent
		var facing := PackedVector3Array()
		facing.resize(columns[end].size())
		facing.fill(outward)
		strip(tool, at_line(columns[end], normal), columns[end], facing, facing)

static func column(view: MapRoomView, side: int, along: Vector3, walled: bool, noise: FastNoiseLite) -> PackedVector3Array:
	var normal: Vector3 = view.normals[side]
	var foot: Vector3 = normal * Grid.SIZE / 2.0 + along
	var cell: Vector3i = view.cell()
	var on_map := Vector3(cell.x * Grid.SIZE + foot.x, 0.0, -cell.y * Grid.SIZE + foot.z)
	var points := PackedVector3Array()
	if walled:
		points.append(foot + Vector3.UP * LEVELS[0])
	for level: float in LEVELS:
		var into: float = reach_in(on_map + Vector3.UP * level, walled, noise)
		points.append(foot - normal * into + Vector3.UP * level)
	return points

static func reach_in(at: Vector3, walled: bool, noise: FastNoiseLite) -> float:
	var rough: float = RELIEF * noise.get_noise_3dv(at)
	var bed: float = BED * (fposmod(at.y / BED_HEIGHT + 0.6 * noise.get_noise_2d(at.x * 0.4, at.z * 0.4), 1.0) - 0.5)
	if walled:
		return clampf(LEDGE + rough + bed, LEDGE_LEAST, INTO_MOST)
	return clampf(OPEN_INTO + rough + bed, 0.05, INTO_MOST) * smoothstep(0.0, OPEN_FALL, LEVELS[0] - at.y)

static func relief_noise() -> FastNoiseLite:
	var made := FastNoiseLite.new()
	made.seed = 1236
	made.frequency = 0.16
	made.fractal_octaves = 3
	return made

static func at_line(points: PackedVector3Array, normal: Vector3) -> PackedVector3Array:
	var flat := PackedVector3Array()
	for point: Vector3 in points:
		flat.append(point + normal * (Grid.SIZE / 2.0 - point.dot(normal)))
	return flat

static func bend(before: PackedVector3Array, here: PackedVector3Array, after: PackedVector3Array, normal: Vector3) -> PackedVector3Array:
	var bends := PackedVector3Array()
	for row: int in range(here.size()):
		var down: Vector3 = here[mini(row + 1, here.size() - 1)] - here[maxi(row - 1, 0)]
		var facing: Vector3 = (after[row] - before[row]).cross(down).normalized()
		bends.append(facing if facing.dot(Vector3.UP - normal) > 0.0 else -facing)
	return bends

static func strip(tool: SurfaceTool, left: PackedVector3Array, right: PackedVector3Array, left_bends: PackedVector3Array, right_bends: PackedVector3Array) -> void:
	for row: int in range(left.size() - 1):
		var corners := PackedVector3Array([left[row], right[row], right[row + 1], left[row + 1]])
		var facing := PackedVector3Array([left_bends[row], right_bends[row], right_bends[row + 1], left_bends[row + 1]])
		triangle(tool, corners, facing, [0, 1, 2])
		triangle(tool, corners, facing, [0, 2, 3])

static func triangle(tool: SurfaceTool, corners: PackedVector3Array, facing: PackedVector3Array, picks: Array[int]) -> void:
	var facet: Vector3 = (corners[picks[2]] - corners[picks[0]]).cross(corners[picks[1]] - corners[picks[0]])
	if facet.length_squared() < 0.000001:
		return
	var order: Array[int] = [picks[0], picks[1], picks[2]]
	if facet.dot(facing[picks[0]] + facing[picks[1]] + facing[picks[2]]) < 0.0:
		order = [picks[0], picks[2], picks[1]]
	for pick: int in order:
		var shade: float = SHADE_TOP * pow(clampf(1.0 + corners[pick].y / BLACK_FROM, 0.0, 1.0), 1.5)
		tool.set_normal(facing[pick])
		tool.set_color(Color(shade, shade, shade))
		tool.add_vertex(corners[pick])

static func sill(tool: SurfaceTool, normal: Vector3) -> void:
	var half: Vector3 = Vector3(-normal.z, 0.0, normal.x) * WayShape.deck_width() / 2.0
	var line: Vector3 = normal * Grid.SIZE / 2.0
	var top: Vector3 = Vector3.UP * SILL_TOP
	var corners := PackedVector3Array([line - half + top, line + half + top, line + normal * SILL_PAST + half + top, line + normal * SILL_PAST - half + top])
	var up := PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	triangle(tool, corners, up, [0, 1, 2])
	triangle(tool, corners, up, [0, 2, 3])
	var foot: Vector3 = Vector3.UP * LEVELS[0]
	var front := PackedVector3Array([line - half + foot, line + half + foot, line + half + top, line - half + top])
	var back := PackedVector3Array([-normal, -normal, -normal, -normal])
	triangle(tool, front, back, [0, 1, 2])
	triangle(tool, front, back, [0, 2, 3])
