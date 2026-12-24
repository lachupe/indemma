class_name ChasmWell
extends RefCounted

const LEVELS: Array[float] = [-0.06, -1.3, -3.0, -5.0, -7.4, -10.0, -RoomFloor.CHASM_DROP]
const ALONG: float = 2.0
const LEDGE: float = 0.85
const WANDER: float = 0.6
const SHADE_TOP: float = 0.8
const BLACK_FROM: float = 11.0

static func build(view: MapRoomView, catalogue: MapCatalogue) -> void:
	if view.miniature or not view.bridge or not BridgeCatalogue.over_chasm(catalogue, view.id):
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in range(4):
		var walled: bool = RoomSides.walled(view, side, view.open_sides[side], view.doors.has(Grid.SIDES[side]))
		if walled or not joins_chasm(catalogue, view.id, side):
			line_side(tool, view, side, walled)
	var rock := MeshInstance3D.new()
	rock.name = "ChasmWell"
	rock.mesh = GpuReadback.made(tool)
	rock.material_override = view.face_material(false, false)
	DrawReach.none(rock)
	RoomGroundFrame.ground_node(view).add_child(rock)

static func joins_chasm(catalogue: MapCatalogue, id: String, side: int) -> bool:
	return catalogue.layout.beside(id, side).any(func(other: Variant) -> bool: return BridgeCatalogue.over_chasm(catalogue, str(other)))

static func line_side(tool: SurfaceTool, view: MapRoomView, side: int, walled: bool) -> void:
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var steps: int = int(Grid.SIZE / ALONG)
	var columns: Array[PackedVector3Array] = []
	for step: int in range(steps + 1):
		columns.append(column(view, side, tangent * (step * ALONG - Grid.SIZE / 2.0), walled))
	for step: int in range(steps):
		strip(tool, columns[step], columns[step + 1], normal)
	strip(tool, at_line(columns[0], normal), columns[0], tangent)
	strip(tool, at_line(columns[steps], normal), columns[steps], -tangent)

static func at_line(points: PackedVector3Array, normal: Vector3) -> PackedVector3Array:
	var flat := PackedVector3Array()
	for point: Vector3 in points:
		flat.append(point + normal * (Grid.SIZE / 2.0 - point.dot(normal)))
	return flat

static func strip(tool: SurfaceTool, left: PackedVector3Array, right: PackedVector3Array, outward: Vector3) -> void:
	for row: int in range(left.size() - 1):
		triangle(tool, left[row], right[row], right[row + 1], outward)
		triangle(tool, left[row], right[row + 1], left[row + 1], outward)

static func column(view: MapRoomView, side: int, along: Vector3, walled: bool) -> PackedVector3Array:
	var normal: Vector3 = view.normals[side]
	var foot: Vector3 = normal * Grid.SIZE / 2.0 + along
	var cell: Vector3i = view.cell()
	var on_map := Vector3i(roundi(cell.x * Grid.SIZE + foot.x), 0, roundi(-cell.y * Grid.SIZE + foot.z))
	var points := PackedVector3Array([foot + Vector3.UP * LEVELS[0]])
	for row: int in range(LEVELS.size()):
		var into: float = (LEDGE if walled else WANDER) + WANDER * ShaftLiner.wander(side % 2 == 0, on_map.x, on_map.z, row)
		if row == 0 and not walled:
			continue
		points.append(foot - normal * into + Vector3.UP * LEVELS[row])
	return points

static func triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	var facet: Vector3 = (c - a).cross(b - a)
	if facet.length_squared() < 0.000001:
		return
	var points: Array[Vector3] = [a, b, c]
	if facet.dot(Vector3.UP - outward) < 0.0:
		points = [a, c, b]
		facet = -facet
	tool.set_normal(RoomWaysBuilder.lit_normal(facet.normalized()))
	for point: Vector3 in points:
		var shade: float = SHADE_TOP * pow(clampf(1.0 + point.y / BLACK_FROM, 0.0, 1.0), 1.5)
		tool.set_color(Color(shade, shade, shade))
		tool.add_vertex(point)
