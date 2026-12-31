class_name ChasmWell
extends RefCounted
const LapSpy_chasm_well = preload("res://tools/lap_spy.gd")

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
	LapSpy_chasm_well.lap("chasm_well:20")
	if view.miniature or not view.bridge or not BridgeCatalogue.over_chasm(catalogue, view.id):
		LapSpy_chasm_well.lap("chasm_well:21")
		return
	LapSpy_chasm_well.lap("chasm_well:22")
	var noise: FastNoiseLite = relief_noise()
	LapSpy_chasm_well.lap("chasm_well:23")
	var tool := SurfaceTool.new()
	LapSpy_chasm_well.lap("chasm_well:24")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_chasm_well.lap("chasm_well:25")
	for side: int in range(4):
		LapSpy_chasm_well.lap("chasm_well:26")
		var walled: bool = RoomSides.walled(view, side, view.open_sides[side], view.doors.has(Grid.SIDES[side]))
		LapSpy_chasm_well.lap("chasm_well:27")
		if joins_chasm(catalogue, view.id, side) and not walled:
			LapSpy_chasm_well.lap("chasm_well:28")
			continue
		LapSpy_chasm_well.lap("chasm_well:29")
		line_side(tool, view, side, walled, noise)
		LapSpy_chasm_well.lap("chasm_well:30")
		if view.open_sides[side]:
			LapSpy_chasm_well.lap("chasm_well:31")
			sill(tool, view.normals[side])
	LapSpy_chasm_well.lap("chasm_well:32")
	var rock := MeshInstance3D.new()
	LapSpy_chasm_well.lap("chasm_well:33")
	rock.name = "ChasmWell"
	LapSpy_chasm_well.lap("chasm_well:34")
	rock.mesh = GpuReadback.made(tool)
	LapSpy_chasm_well.lap("chasm_well:35")
	rock.material_override = cave_rock(view, catalogue)
	LapSpy_chasm_well.lap("chasm_well:36")
	DrawReach.none(rock)
	LapSpy_chasm_well.lap("chasm_well:37")
	RoomGroundFrame.ground_node(view).add_child(rock)

static func cave_rock(view: MapRoomView, catalogue: MapCatalogue) -> Material:
	LapSpy_chasm_well.lap("chasm_well:40")
	var shells: TileStore = TileStore.of(catalogue)
	LapSpy_chasm_well.lap("chasm_well:41")
	for side: int in range(4):
		LapSpy_chasm_well.lap("chasm_well:42")
		for other: Variant in catalogue.layout.beside(view.id, side):
			LapSpy_chasm_well.lap("chasm_well:43")
			if shells.owns(str(other)):
				LapSpy_chasm_well.lap("chasm_well:44")
				return RockSkin.shared(Color.html(shells.rock_of[str(other)]))
	LapSpy_chasm_well.lap("chasm_well:45")
	return RockSkin.country()

static func joins_chasm(catalogue: MapCatalogue, id: String, side: int) -> bool:
	LapSpy_chasm_well.lap("chasm_well:48")
	return catalogue.layout.beside(id, side).any(func(other: Variant) -> bool: return BridgeCatalogue.over_chasm(catalogue, str(other)))

static func line_side(tool: SurfaceTool, view: MapRoomView, side: int, walled: bool, noise: FastNoiseLite) -> void:
	LapSpy_chasm_well.lap("chasm_well:51")
	var normal: Vector3 = view.normals[side]
	LapSpy_chasm_well.lap("chasm_well:52")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_chasm_well.lap("chasm_well:53")
	var steps: int = int(Grid.SIZE / ALONG)
	LapSpy_chasm_well.lap("chasm_well:54")
	var columns: Array[PackedVector3Array] = []
	LapSpy_chasm_well.lap("chasm_well:55")
	for step: int in range(steps + 1):
		LapSpy_chasm_well.lap("chasm_well:56")
		columns.append(column(view, side, tangent * (step * ALONG - Grid.SIZE / 2.0), walled, noise))
	LapSpy_chasm_well.lap("chasm_well:57")
	var bends: Array[PackedVector3Array] = []
	LapSpy_chasm_well.lap("chasm_well:58")
	for step: int in range(steps + 1):
		LapSpy_chasm_well.lap("chasm_well:59")
		bends.append(bend(columns[maxi(step - 1, 0)], columns[step], columns[mini(step + 1, steps)], normal))
	LapSpy_chasm_well.lap("chasm_well:60")
	for step: int in range(steps):
		LapSpy_chasm_well.lap("chasm_well:61")
		strip(tool, columns[step], columns[step + 1], bends[step], bends[step + 1])
	LapSpy_chasm_well.lap("chasm_well:62")
	for end: int in [0, steps]:
		LapSpy_chasm_well.lap("chasm_well:63")
		var outward: Vector3 = -tangent if end == 0 else tangent
		LapSpy_chasm_well.lap("chasm_well:64")
		var facing := PackedVector3Array()
		LapSpy_chasm_well.lap("chasm_well:65")
		facing.resize(columns[end].size())
		LapSpy_chasm_well.lap("chasm_well:66")
		facing.fill(outward)
		LapSpy_chasm_well.lap("chasm_well:67")
		strip(tool, at_line(columns[end], normal), columns[end], facing, facing)

static func column(view: MapRoomView, side: int, along: Vector3, walled: bool, noise: FastNoiseLite) -> PackedVector3Array:
	LapSpy_chasm_well.lap("chasm_well:70")
	var normal: Vector3 = view.normals[side]
	LapSpy_chasm_well.lap("chasm_well:71")
	var foot: Vector3 = normal * Grid.SIZE / 2.0 + along
	LapSpy_chasm_well.lap("chasm_well:72")
	var cell: Vector3i = view.cell()
	LapSpy_chasm_well.lap("chasm_well:73")
	var on_map := Vector3(cell.x * Grid.SIZE + foot.x, 0.0, -cell.y * Grid.SIZE + foot.z)
	LapSpy_chasm_well.lap("chasm_well:74")
	var points := PackedVector3Array()
	LapSpy_chasm_well.lap("chasm_well:75")
	if walled:
		LapSpy_chasm_well.lap("chasm_well:76")
		points.append(foot + Vector3.UP * LEVELS[0])
	LapSpy_chasm_well.lap("chasm_well:77")
	for level: float in LEVELS:
		LapSpy_chasm_well.lap("chasm_well:78")
		var into: float = reach_in(on_map + Vector3.UP * level, walled, noise)
		LapSpy_chasm_well.lap("chasm_well:79")
		points.append(foot - normal * into + Vector3.UP * level)
	LapSpy_chasm_well.lap("chasm_well:80")
	return points

static func reach_in(at: Vector3, walled: bool, noise: FastNoiseLite) -> float:
	LapSpy_chasm_well.lap("chasm_well:83")
	var rough: float = RELIEF * noise.get_noise_3dv(at)
	LapSpy_chasm_well.lap("chasm_well:84")
	var bed: float = BED * (fposmod(at.y / BED_HEIGHT + 0.6 * noise.get_noise_2d(at.x * 0.4, at.z * 0.4), 1.0) - 0.5)
	LapSpy_chasm_well.lap("chasm_well:85")
	if walled:
		LapSpy_chasm_well.lap("chasm_well:86")
		return clampf(LEDGE + rough + bed, LEDGE_LEAST, INTO_MOST)
	LapSpy_chasm_well.lap("chasm_well:87")
	return clampf(OPEN_INTO + rough + bed, 0.05, INTO_MOST) * smoothstep(0.0, OPEN_FALL, LEVELS[0] - at.y)

static func relief_noise() -> FastNoiseLite:
	LapSpy_chasm_well.lap("chasm_well:90")
	var made := FastNoiseLite.new()
	LapSpy_chasm_well.lap("chasm_well:91")
	made.seed = 1236
	LapSpy_chasm_well.lap("chasm_well:92")
	made.frequency = 0.16
	LapSpy_chasm_well.lap("chasm_well:93")
	made.fractal_octaves = 3
	LapSpy_chasm_well.lap("chasm_well:94")
	return made

static func at_line(points: PackedVector3Array, normal: Vector3) -> PackedVector3Array:
	LapSpy_chasm_well.lap("chasm_well:97")
	var flat := PackedVector3Array()
	LapSpy_chasm_well.lap("chasm_well:98")
	for point: Vector3 in points:
		LapSpy_chasm_well.lap("chasm_well:99")
		flat.append(point + normal * (Grid.SIZE / 2.0 - point.dot(normal)))
	LapSpy_chasm_well.lap("chasm_well:100")
	return flat

static func bend(before: PackedVector3Array, here: PackedVector3Array, after: PackedVector3Array, normal: Vector3) -> PackedVector3Array:
	LapSpy_chasm_well.lap("chasm_well:103")
	var bends := PackedVector3Array()
	LapSpy_chasm_well.lap("chasm_well:104")
	for row: int in range(here.size()):
		LapSpy_chasm_well.lap("chasm_well:105")
		var down: Vector3 = here[mini(row + 1, here.size() - 1)] - here[maxi(row - 1, 0)]
		LapSpy_chasm_well.lap("chasm_well:106")
		var facing: Vector3 = (after[row] - before[row]).cross(down).normalized()
		LapSpy_chasm_well.lap("chasm_well:107")
		bends.append(facing if facing.dot(Vector3.UP - normal) > 0.0 else -facing)
	LapSpy_chasm_well.lap("chasm_well:108")
	return bends

static func strip(tool: SurfaceTool, left: PackedVector3Array, right: PackedVector3Array, left_bends: PackedVector3Array, right_bends: PackedVector3Array) -> void:
	LapSpy_chasm_well.lap("chasm_well:111")
	for row: int in range(left.size() - 1):
		LapSpy_chasm_well.lap("chasm_well:112")
		var corners := PackedVector3Array([left[row], right[row], right[row + 1], left[row + 1]])
		LapSpy_chasm_well.lap("chasm_well:113")
		var facing := PackedVector3Array([left_bends[row], right_bends[row], right_bends[row + 1], left_bends[row + 1]])
		LapSpy_chasm_well.lap("chasm_well:114")
		triangle(tool, corners, facing, [0, 1, 2])
		LapSpy_chasm_well.lap("chasm_well:115")
		triangle(tool, corners, facing, [0, 2, 3])

static func triangle(tool: SurfaceTool, corners: PackedVector3Array, facing: PackedVector3Array, picks: Array[int]) -> void:
	LapSpy_chasm_well.lap("chasm_well:118")
	var facet: Vector3 = (corners[picks[2]] - corners[picks[0]]).cross(corners[picks[1]] - corners[picks[0]])
	LapSpy_chasm_well.lap("chasm_well:119")
	if facet.length_squared() < 0.000001:
		LapSpy_chasm_well.lap("chasm_well:120")
		return
	LapSpy_chasm_well.lap("chasm_well:121")
	var order: Array[int] = [picks[0], picks[1], picks[2]]
	LapSpy_chasm_well.lap("chasm_well:122")
	if facet.dot(facing[picks[0]] + facing[picks[1]] + facing[picks[2]]) < 0.0:
		LapSpy_chasm_well.lap("chasm_well:123")
		order = [picks[0], picks[2], picks[1]]
	LapSpy_chasm_well.lap("chasm_well:124")
	for pick: int in order:
		LapSpy_chasm_well.lap("chasm_well:125")
		var shade: float = SHADE_TOP * pow(clampf(1.0 + corners[pick].y / BLACK_FROM, 0.0, 1.0), 1.5)
		LapSpy_chasm_well.lap("chasm_well:126")
		tool.set_normal(facing[pick])
		LapSpy_chasm_well.lap("chasm_well:127")
		tool.set_color(Color(shade, shade, shade))
		LapSpy_chasm_well.lap("chasm_well:128")
		tool.add_vertex(corners[pick])

static func sill(tool: SurfaceTool, normal: Vector3) -> void:
	LapSpy_chasm_well.lap("chasm_well:131")
	var half: Vector3 = Vector3(-normal.z, 0.0, normal.x) * WayShape.deck_width() / 2.0
	LapSpy_chasm_well.lap("chasm_well:132")
	var line: Vector3 = normal * Grid.SIZE / 2.0
	LapSpy_chasm_well.lap("chasm_well:133")
	var top: Vector3 = Vector3.UP * SILL_TOP
	LapSpy_chasm_well.lap("chasm_well:134")
	var corners := PackedVector3Array([line - half + top, line + half + top, line + normal * SILL_PAST + half + top, line + normal * SILL_PAST - half + top])
	LapSpy_chasm_well.lap("chasm_well:135")
	var up := PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	LapSpy_chasm_well.lap("chasm_well:136")
	triangle(tool, corners, up, [0, 1, 2])
	LapSpy_chasm_well.lap("chasm_well:137")
	triangle(tool, corners, up, [0, 2, 3])
	LapSpy_chasm_well.lap("chasm_well:138")
	var foot: Vector3 = Vector3.UP * LEVELS[0]
	LapSpy_chasm_well.lap("chasm_well:139")
	var front := PackedVector3Array([line - half + foot, line + half + foot, line + half + top, line - half + top])
	LapSpy_chasm_well.lap("chasm_well:140")
	var back := PackedVector3Array([-normal, -normal, -normal, -normal])
	LapSpy_chasm_well.lap("chasm_well:141")
	triangle(tool, front, back, [0, 1, 2])
	LapSpy_chasm_well.lap("chasm_well:142")
	triangle(tool, front, back, [0, 2, 3])
