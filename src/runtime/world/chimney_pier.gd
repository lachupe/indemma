class_name ChimneyPier
extends RefCounted

const _Stone = preload("res://src/runtime/world/chimney_stone.gd")
const COURSES: int = 12
const INSET: float = 0.12
const LEDGE_TILT: float = 0.05
const STUMP: float = 0.3
const BESIDE: float = 0.35
const KEEP: float = 0.4
const ABOVE: StringName = &"above_cut"
const OPENED: StringName = &"faded"
const REACH: StringName = &"reach"

class Span extends RefCounted:
	var first: int = 0
	var courses: int = 0
	var inset: float = 0.0

	func _init(from: int, count: int, within: float) -> void:
		first = from
		courses = count
		inset = within

	func split(cut: int) -> Array[Span]:
		if cut <= first or cut >= first + courses:
			return [self]
		return [Span.new(first, cut - first, inset), Span.new(cut, first + courses - cut, inset)]

static func build(core: Dictionary, floor_y: float, origin: Vector3i) -> Node3D:
	var pillar: Dictionary = TypedRead.dict(core, "pillar")
	var scale: float = TypedRead.num(core, "scale", 1.0)
	var base: float = TypedRead.num(core, "base")
	var course: float = TypedRead.num(pillar, "course")
	var foot: float = TypedRead.num(pillar, "foot")
	var tint: Color = core.get("tint", Color.WHITE)
	var node := Node3D.new()
	node.name = "Tower"
	var middle: Vector2 = core["middle"]
	node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(TypedRead.num(core, "turn"))).scaled(Vector3.ONE * scale),
		ChimneyShaft.in_window(middle, base, origin))
	var level: float = (floor_y - base) / scale
	var cut: int = cut_course(core, floor_y)
	var shapes: Dictionary[String, ArrayMesh] = {}
	for span: Span in spans(core, floor_y):
		for part: Span in span.split(cut):
			var capped: bool = part.first + part.courses == cut
			var key: String = "%d|%d|%.3f|%s" % [posmod(part.first, COURSES), part.courses, part.inset, capped]
			if not shapes.has(key):
				shapes[key] = mesh(pillar, part.first, part.courses, part.inset, tint, capped)
			var made: MeshInstance3D = add_part(node, shapes[key], foot + course * part.first, course * part.courses, level, scale)
			if part.first >= cut:
				made.set_meta(ABOVE, true)
	node.set_meta("sections", node.get_child_count())
	node.set_meta(REACH, TypedRead.num(pillar, "radius") * scale)
	return node

static func spans(core: Dictionary, floor_y: float) -> Array[Span]:
	var pillar: Dictionary = TypedRead.dict(core, "pillar")
	var scale: float = TypedRead.num(core, "scale", 1.0)
	var course: float = TypedRead.num(pillar, "course")
	var top: float = TypedRead.num(pillar, "top")
	var own: int = roundi((top - TypedRead.num(pillar, "foot")) / course)
	var level: float = (floor_y - TypedRead.num(core, "base")) / scale
	var found: Array[Span] = [Span.new(0, own, INSET)]
	for k: int in range(parts_under(core, floor_y)):
		found.append(Span.new(-COURSES * (k + 1), COURSES, 0.0))
	for k: int in range(maxi(0, ceili((level + ChimneyShaft.TOWER_OVER / scale - top) / (course * COURSES)))):
		found.append(Span.new(own + COURSES * k, COURSES, 0.0))
	return found

static func cut_course(core: Dictionary, floor_y: float) -> int:
	var pillar: Dictionary = TypedRead.dict(core, "pillar")
	var level: float = (floor_y + STUMP - TypedRead.num(core, "base")) / TypedRead.num(core, "scale", 1.0)
	return ceili((level - TypedRead.num(pillar, "foot")) / TypedRead.num(pillar, "course"))

static func hides(node: Node3D, eye: Vector3, focus: Vector3) -> bool:
	var radius: float = node.get_meta(REACH)
	var opened: bool = node.get_meta(OPENED, false)
	var axis := Vector2(node.global_position.x, node.global_position.z)
	var from := Vector2(eye.x, eye.z)
	var to := Vector2(focus.x, focus.z)
	if from.distance_to(axis) <= radius:
		return true
	var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(axis, from, to)
	if nearest.is_equal_approx(to):
		return false
	return nearest.distance_to(axis) < radius + BESIDE + (KEEP if opened else 0.0)

static func open(node: Node3D, opened: bool) -> void:
	var before: bool = node.get_meta(OPENED, false)
	if before == opened:
		return
	node.set_meta(OPENED, opened)
	for child: Node in node.get_children():
		if child.has_meta(ABOVE):
			(child as MeshInstance3D).visible = not opened

static func parts_under(core: Dictionary, floor_y: float) -> int:
	var pillar: Dictionary = TypedRead.dict(core, "pillar")
	var scale: float = TypedRead.num(core, "scale", 1.0)
	var level: float = (floor_y - TypedRead.num(core, "base")) / scale
	return maxi(0, ceili((TypedRead.num(pillar, "foot") - level + ChimneyShaft.TOWER_UNDER / scale) / (TypedRead.num(pillar, "course") * COURSES)))

static func lowest(core: Dictionary, floor_y: float) -> float:
	var pillar: Dictionary = TypedRead.dict(core, "pillar")
	var under: float = TypedRead.num(pillar, "foot") - parts_under(core, floor_y) * TypedRead.num(pillar, "course") * COURSES
	return TypedRead.num(core, "base") + under * TypedRead.num(core, "scale", 1.0)

static func add_part(node: Node3D, shape: ArrayMesh, bottom: float, height: float, level: float, scale: float) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = "Core%d" % node.get_child_count()
	part.mesh = shape
	part.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, bottom, 0.0))
	DrawReach.none(part)
	var from_floor: float = (bottom + height * 0.5 - level) * scale
	var dim: float = ChimneyShaft.dim_at(from_floor) if bottom + height > level else ChimneyChasm.light(-from_floor)
	part.material_override = _Stone.material(Color(dim, dim, dim))
	node.add_child(part)
	return part

static func warm_drawn() -> Array[Dictionary]:
	var pillar: Dictionary = {"radius": 1.0, "sides": 16, "recess": 0.1, "foot": 0.0, "top": 1.0, "course": 1.0, "colours": ["6f6c66"]}
	return [{"piece": build({"pillar": pillar, "turn": 0.0, "base": 0.0, "middle": Vector2.ZERO}, 0.0, Vector3i.ZERO)}]

static func stone(pillar: Dictionary, course: int, tint: Color) -> Color:
	var colours: PackedStringArray = TypedRead.strings(pillar, "colours")
	return Color(colours[posmod(course, colours.size())]) * tint

static func mesh(pillar: Dictionary, first: int, courses: int, inset: float, tint: Color = Color.WHITE, capped: bool = false) -> ArrayMesh:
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
				var top: Vector3 = Vector3.UP if capped and k == courses - 1 else (out_of + Vector3.UP * LEDGE_TILT).normalized()
				add_quad(tool, top, [high + a * within, high + a * out, high + b * out, high + b * within])
				add_quad(tool, (out_of + Vector3.DOWN * LEDGE_TILT).normalized(), [low + a * within, low + b * within, low + b * out, low + a * out])
			if capped and k == courses - 1:
				add_triangle(tool, Vector3.UP, [high, high + a * within, high + b * within])
	return GpuReadback.made(tool)

static func add_quad(tool: SurfaceTool, normal: Vector3, corners: Array[Vector3]) -> void:
	add_triangle(tool, normal, [corners[0], corners[1], corners[2]])
	add_triangle(tool, normal, [corners[0], corners[2], corners[3]])

static func add_triangle(tool: SurfaceTool, normal: Vector3, corners: Array[Vector3]) -> void:
	for corner: Vector3 in corners:
		tool.set_normal(normal)
		tool.add_vertex(corner)
