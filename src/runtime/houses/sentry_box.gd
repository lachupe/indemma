extends Node3D

const WALL: float = 0.55
const EAVE: float = 0.15
const RISE: float = 1.3
const SLIT: Vector2 = Vector2(0.32, 1.2)
const SILL: float = 1.35

func _init() -> void:
	var models: Dictionary = JsonFile.fixed("res://data/house_kit/standing.json")
	var plan: Dictionary = models["res://src/runtime/houses/sentry_box.tscn"]
	var front: Dictionary = plan["faces"]["front"]
	var door: Dictionary = front["opening"]
	var width := TypedRead.num(door, "width")
	var height := TypedRead.num(door, "height")
	var depth := TypedRead.num(door, "depth")
	var half := width * 0.5
	var out := Vector2(HouseKitCrown._as_float(plan["size"][0]), HouseKitCrown._as_float(plan["size"][2])) * 0.5
	var top := HouseKitCrown._as_float(plan["size"][1])
	var eave := top - RISE
	var x := out.x - EAVE
	var z := out.y - EAVE
	var walls: Array[AABB] = [
		AABB(Vector3(-x, 0, -z), Vector3(2 * x, eave, WALL)),
		AABB(Vector3(-half, height, z - WALL), Vector3(width, eave - height, WALL)),
	]
	var trim: Array[AABB] = [
		AABB(Vector3(-out.x, eave - 0.16, out.y - WALL - EAVE), Vector3(2 * out.x, 0.16, WALL + EAVE)),
		AABB(Vector3(-out.x, eave - 0.16, -out.y), Vector3(2 * out.x, 0.16, WALL + EAVE)),
		AABB(Vector3(-half - 0.3, height, z - 0.02), Vector3(width + 0.6, 0.32, 0.1)),
	]
	var reveals: Array[AABB] = []
	for side: float in [-1.0, 1.0]:
		var edge := -x if side < 0 else x - WALL
		walls.append(AABB(Vector3(edge, 0, -z + WALL), Vector3(WALL, eave, 2 * z - 2 * WALL)))
		trim.append(AABB(Vector3(-out.x if side < 0 else out.x - WALL - EAVE, eave - 0.16, -out.y + WALL + EAVE),
			Vector3(WALL + EAVE, 0.16, 2 * (out.y - WALL - EAVE))))
		var start := -x if side < 0 else half
		var run := x - half
		walls.append(AABB(Vector3(start, 0, z - WALL), Vector3(run, SILL, WALL)))
		walls.append(AABB(Vector3(start, SILL + SLIT.y, z - WALL), Vector3(run, eave - SILL - SLIT.y, WALL)))
		var cursor := start
		for share: float in [1.0 / 3.0, 2.0 / 3.0]:
			var centre := start + run * share
			walls.append(AABB(Vector3(cursor, SILL, z - WALL), Vector3(centre - SLIT.x * 0.5 - cursor, SLIT.y, WALL)))
			cursor = centre + SLIT.x * 0.5
			reveals.append(AABB(Vector3(centre - SLIT.x * 0.5, SILL, z - WALL - 0.01), Vector3(SLIT.x, SLIT.y, 0.04)))
			trim.append(AABB(Vector3(centre - 0.3, SILL - 0.12, z - 0.24), Vector3(0.6, 0.12, 0.31)))
		walls.append(AABB(Vector3(cursor, SILL, z - WALL), Vector3(start + run - cursor, SLIT.y, WALL)))
	HouseKitCrown.add_course(self, "Masonry", walls, HouseKitCrown.material_for("stone"))
	HouseKitCrown.add_course(self, "Coping", trim, HouseKitCrown.material_for("rubble"))
	HouseKitCrown.add_course(self, "Slits", reveals, MaterialLibrary.standard(Color("211e1a"), 0.9))
	add_child(roof(out, eave, top))
	var oak: Array[AABB] = [AABB(Vector3(0, 0, -depth * 0.5), Vector3(width, height, depth))]
	var leaf := str(front["leaves"][0])
	HouseKitCrown.add_course(self, leaf, oak, HouseKitCrown.material_for("oak"))
	(get_node(NodePath(leaf)) as Node3D).position = Vector3(-half, 0, z - depth * 0.5)

static func roof(out: Vector2, eave: float, top: float) -> MeshInstance3D:
	var low: Array[Vector3] = [Vector3(-out.x, eave, out.y), Vector3(out.x, eave, out.y), Vector3(out.x, eave, -out.y), Vector3(-out.x, eave, -out.y)]
	var ridge: Array[Vector3] = [Vector3(0, top, maxf(out.y - out.x, 0.0)), Vector3(0, top, -maxf(out.y - out.x, 0.0))]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rise := top - eave
	HouseKitCrown._emit_quad(tool, low[1], low[2], ridge[1], ridge[0], Vector3(rise, out.x, 0).normalized())
	HouseKitCrown._emit_quad(tool, low[3], low[0], ridge[0], ridge[1], Vector3(-rise, out.x, 0).normalized())
	HouseKitCrown._emit_quad(tool, low[0], low[1], ridge[0], ridge[0], Vector3(0, out.x, rise).normalized())
	HouseKitCrown._emit_quad(tool, low[2], low[3], ridge[1], ridge[1], Vector3(0, out.x, -rise).normalized())
	HouseKitCrown._emit_quad(tool, low[3], low[2], low[1], low[0], Vector3.DOWN)
	var slates := MeshInstance3D.new()
	slates.name = "Roof"
	slates.mesh = GpuReadback.made(tool)
	slates.material_override = HouseKitCrown.material_for("slate")
	slates.set_meta("opaque_material", slates.material_override)
	return slates
