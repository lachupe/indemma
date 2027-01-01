class_name MetalShape
extends RefCounted

const FOLDED := Color("a4bed6")
const BURNISHED := Color("e2eaef")
const DARK_SILVER := Color("708996")
const COLD_IRON := Color("384752")

var _silver := SurfaceTool.new()
var _iron := SurfaceTool.new()


func _init() -> void:
	_silver.begin(Mesh.PRIMITIVE_TRIANGLES)
	_iron.begin(Mesh.PRIMITIVE_TRIANGLES)


func mesh() -> ArrayMesh:
	_silver.index()
	_iron.index()
	return dressed(GpuReadback.made(_iron, GpuReadback.made(_silver)))


static func joined(parts: Array[Mesh], places: PackedVector3Array) -> ArrayMesh:
	var made: ArrayMesh = null
	for surface: int in 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in parts.size():
			GpuReadback.append(tool, parts[i], surface, Transform3D(Basis.IDENTITY, places[i]))
		made = GpuReadback.made(tool, made)
	return dressed(made)


static func dressed(made: ArrayMesh) -> ArrayMesh:
	made.surface_set_material(0, MaterialLibrary.standard(Color.WHITE, 0.5, MaterialLibrary.VERTEX_COLOURS, 0.5))
	made.surface_set_material(1, MaterialLibrary.standard(Color.WHITE, 0.54, MaterialLibrary.VERTEX_COLOURS, 0.42))
	return made


static func warm_drawn() -> Array[Dictionary]:
	var metal := MetalShape.new()
	metal.box(FOLDED, Vector3.ZERO, Vector3.ONE)
	metal.box(COLD_IRON, Vector3.ZERO, Vector3.ONE)
	var piece := MeshInstance3D.new()
	piece.mesh = metal.mesh()
	return [{"piece": piece}]


func corner(tone: Color, point: Vector3, normal: Vector3, shade: float = 1.0) -> void:
	var tool := _iron if tone == COLD_IRON else _silver
	tool.set_normal(normal)
	tool.set_color(Color(tone.r * shade, tone.g * shade, tone.b * shade))
	tool.add_vertex(point)


func quad(tone: Color, points: PackedVector3Array, shades: PackedFloat32Array = [1.0, 1.0, 1.0, 1.0], normals: PackedVector3Array = []) -> void:
	var flat := (points[2] - points[0]).cross(points[3] - points[1]).normalized()
	for index: int in [0, 2, 1, 0, 3, 2]:
		corner(tone, points[index], flat if normals.is_empty() else normals[index], shades[index])


func box(tone: Color, at: Vector3, size: Vector3) -> void:
	for axis: int in 3:
		for toward: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			var across := Vector3.ZERO
			var along := Vector3.ZERO
			out[axis] = size[axis] * 0.5 * toward
			across[(axis + 1) % 3] = size[(axis + 1) % 3] * 0.5
			along[(axis + 2) % 3] = size[(axis + 2) % 3] * 0.5 * toward
			var middle := at + out
			quad(tone, [middle - across - along, middle + across - along, middle + across + along, middle - across + along])


func turned(at: Vector3, levels: PackedVector2Array, tones: Array[Color], sides: int) -> void:
	for i: int in levels.size() - 1:
		var rise := levels[i + 1] - levels[i]
		for j: int in sides:
			var here := rim(Vector3.ZERO, Vector2(-rise.y, rise.x), j, sides).normalized()
			var next := rim(Vector3.ZERO, Vector2(-rise.y, rise.x), j + 1, sides).normalized()
			quad(
				tones[i],
				[rim(at, levels[i], j + 1, sides), rim(at, levels[i], j, sides), rim(at, levels[i + 1], j, sides), rim(at, levels[i + 1], j + 1, sides)],
				[1.0, 1.0, 1.0, 1.0],
				[next, here, here, next]
			)
	for up: bool in [false, true]:
		var level := levels[levels.size() - 1] if up else levels[0]
		for j: int in range(1, sides - 1):
			for step: int in [0, j, j + 1] if up else [0, j + 1, j]:
				corner(tones[tones.size() - 1] if up else tones[0], rim(at, level, step, sides), Vector3.UP if up else Vector3.DOWN)


func rail(tone: Color, from: Vector3, length: float, half: Vector2, sides: int) -> void:
	var ring := PackedVector3Array()
	var out := PackedVector3Array()
	for j: int in sides:
		var turn := Vector2.from_angle(TAU * j / sides)
		ring.append(from + Vector3(0.0, half.y * turn.y, half.x * turn.x))
		out.append(Vector3(0.0, half.x * turn.y, half.y * turn.x).normalized())
	var run := Vector3.RIGHT * length
	for j: int in sides:
		var next := ring[(j + 1) % sides]
		quad(tone, [ring[j], ring[j] + run, next + run, next], [1.0, 1.0, 1.0, 1.0], [out[j], out[j], out[(j + 1) % sides], out[(j + 1) % sides]])
	for far: bool in [false, true]:
		for j: int in range(1, sides - 1):
			for step: int in [0, j, j + 1] if far else [0, j + 1, j]:
				corner(tone, ring[step] + (run if far else Vector3.ZERO), Vector3.RIGHT if far else Vector3.LEFT)


static func rim(at: Vector3, level: Vector2, step: int, sides: int) -> Vector3:
	var angle := TAU * posmod(step, sides) / sides
	return at + Vector3(level.y * cos(angle), level.x, level.y * sin(angle))
