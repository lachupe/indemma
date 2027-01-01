class_name ChimneyPier
extends RefCounted

const COURSES: int = 12
const INSET: float = 0.12
const LEDGE_TILT: float = 0.05

static func build(core: Dictionary, floor_y: float, origin: Vector3i) -> Node3D:
	var pillar: Dictionary = TypedRead.dict(core, "pillar")
	var scale: float = TypedRead.num(core, "scale", 1.0)
	var base: float = TypedRead.num(core, "base")
	var course: float = TypedRead.num(pillar, "course")
	var foot: float = TypedRead.num(pillar, "foot")
	var top: float = TypedRead.num(pillar, "top")
	var courses: int = roundi((top - foot) / course)
	var tint: Color = core.get("tint", Color.WHITE)
	var node := Node3D.new()
	node.name = "Tower"
	var middle: Vector2 = core["middle"]
	node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(TypedRead.num(core, "turn"))).scaled(Vector3.ONE * scale),
		ChimneyShaft.in_window(middle, base, origin))
	var level: float = (floor_y - base) / scale
	add_part(node, mesh(pillar, 0, courses, INSET, tint), foot, top - foot, level, scale)
	var rise: float = course * COURSES
	var under: ArrayMesh = mesh(pillar, -COURSES, COURSES, 0.0, tint)
	for k: int in range(parts_under(core, floor_y)):
		add_part(node, under, foot - rise * (k + 1), rise, level, scale)
	var over: ArrayMesh = mesh(pillar, courses, COURSES, 0.0, tint)
	for k: int in range(maxi(0, ceili((level + ChimneyShaft.TOWER_OVER / scale - top) / rise))):
		add_part(node, over, top + rise * k, rise, level, scale)
	node.set_meta("sections", node.get_child_count())
	return node

static func parts_under(core: Dictionary, floor_y: float) -> int:
	var pillar: Dictionary = TypedRead.dict(core, "pillar")
	var scale: float = TypedRead.num(core, "scale", 1.0)
	var level: float = (floor_y - TypedRead.num(core, "base")) / scale
	return maxi(0, ceili((TypedRead.num(pillar, "foot") - level + ChimneyShaft.TOWER_UNDER / scale) / (TypedRead.num(pillar, "course") * COURSES)))

static func lowest(core: Dictionary, floor_y: float) -> float:
	var pillar: Dictionary = TypedRead.dict(core, "pillar")
	var under: float = TypedRead.num(pillar, "foot") - parts_under(core, floor_y) * TypedRead.num(pillar, "course") * COURSES
	return TypedRead.num(core, "base") + under * TypedRead.num(core, "scale", 1.0)

static func add_part(node: Node3D, shape: ArrayMesh, bottom: float, height: float, level: float, scale: float) -> void:
	var part := MeshInstance3D.new()
	part.name = "Core%d" % node.get_child_count()
	part.mesh = shape
	part.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, bottom, 0.0))
	DrawReach.none(part)
	var from_floor: float = (bottom + height * 0.5 - level) * scale
	var dim: float = ChimneyShaft.dim_at(from_floor) if bottom + height > level else ChimneyChasm.light(-from_floor)
	var flags: int = MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.MATTE | (MaterialLibrary.NO_FOG if dim < 1.0 else 0)
	part.material_override = MaterialLibrary.standard(Color(dim, dim, dim), 1.0, flags)
	part.set_meta("dim", part.material_override)
	node.add_child(part)

static func warm_drawn() -> Array[Dictionary]:
	var pillar: Dictionary = {"radius": 1.0, "sides": 16, "recess": 0.1, "foot": 0.0, "top": 1.0, "course": 1.0, "colours": ["6f6c66"]}
	return [{"piece": build({"pillar": pillar, "turn": 0.0, "base": 0.0, "middle": Vector2.ZERO}, 0.0, Vector3i.ZERO)}]

static func stone(pillar: Dictionary, course: int, tint: Color) -> Color:
	var colours: PackedStringArray = TypedRead.strings(pillar, "colours")
	return Color(colours[posmod(course, colours.size())]) * tint

static func mesh(pillar: Dictionary, first: int, courses: int, inset: float, tint: Color = Color.WHITE) -> ArrayMesh:
	var sides: int = TypedRead.int_of(pillar, "sides")
	var course: float = TypedRead.num(pillar, "course")
	var full: float = TypedRead.num(pillar, "radius") - inset
	var within: float = full - TypedRead.num(pillar, "recess")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in range(courses):
		var out: float = full if posmod(first + k, 2) == 0 else within
		var low := Vector3.UP * course * k
		var high := Vector3.UP * course * (k + 1)
		tool.set_color(stone(pillar, first + k, tint))
		for side: int in range(sides):
			var a := Vector3.RIGHT.rotated(Vector3.DOWN, TAU * side / sides)
			var b := Vector3.RIGHT.rotated(Vector3.DOWN, TAU * (side + 1) / sides)
			var out_of: Vector3 = (a + b).normalized()
			add_quad(tool, out_of, [low + a * out, low + b * out, high + b * out, high + a * out])
			if out > within:
				add_quad(tool, (out_of + Vector3.UP * LEDGE_TILT).normalized(), [high + a * within, high + a * out, high + b * out, high + b * within])
				add_quad(tool, (out_of + Vector3.DOWN * LEDGE_TILT).normalized(), [low + a * within, low + b * within, low + b * out, low + a * out])
	return GpuReadback.made(tool)

static func add_quad(tool: SurfaceTool, normal: Vector3, corners: Array[Vector3]) -> void:
	for t: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(normal)
		tool.add_vertex(corners[t])
