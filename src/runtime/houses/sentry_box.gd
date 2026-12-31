extends Node3D
const LapSpy_sentry_box = preload("res://tools/lap_spy.gd")

const WALL: float = 0.55
const EAVE: float = 0.15
const RISE: float = 1.3
const SLIT: Vector2 = Vector2(0.32, 1.2)
const SILL: float = 1.35

func _init() -> void:
	LapSpy_sentry_box.lap("sentry_box:10")
	var models: Dictionary = JsonFile.fixed("res://data/house_kit/standing.json")
	LapSpy_sentry_box.lap("sentry_box:11")
	var plan: Dictionary = models["res://src/runtime/houses/sentry_box.tscn"]
	LapSpy_sentry_box.lap("sentry_box:12")
	var front: Dictionary = plan["faces"]["front"]
	LapSpy_sentry_box.lap("sentry_box:13")
	var door: Dictionary = front["opening"]
	LapSpy_sentry_box.lap("sentry_box:14")
	var width := TypedRead.num(door, "width")
	LapSpy_sentry_box.lap("sentry_box:15")
	var height := TypedRead.num(door, "height")
	LapSpy_sentry_box.lap("sentry_box:16")
	var depth := TypedRead.num(door, "depth")
	LapSpy_sentry_box.lap("sentry_box:17")
	var half := width * 0.5
	LapSpy_sentry_box.lap("sentry_box:18")
	var out := Vector2(HouseKitCrown._as_float(plan["size"][0]), HouseKitCrown._as_float(plan["size"][2])) * 0.5
	LapSpy_sentry_box.lap("sentry_box:19")
	var top := HouseKitCrown._as_float(plan["size"][1])
	LapSpy_sentry_box.lap("sentry_box:20")
	var eave := top - RISE
	LapSpy_sentry_box.lap("sentry_box:21")
	var x := out.x - EAVE
	LapSpy_sentry_box.lap("sentry_box:22")
	var z := out.y - EAVE
	LapSpy_sentry_box.lap("sentry_box:23")
	var walls: Array[AABB] = [
		AABB(Vector3(-x, 0, -z), Vector3(2 * x, eave, WALL)),
		AABB(Vector3(-half, height, z - WALL), Vector3(width, eave - height, WALL)),
	]
	LapSpy_sentry_box.lap("sentry_box:27")
	var trim: Array[AABB] = [
		AABB(Vector3(-out.x, eave - 0.16, out.y - WALL - EAVE), Vector3(2 * out.x, 0.16, WALL + EAVE)),
		AABB(Vector3(-out.x, eave - 0.16, -out.y), Vector3(2 * out.x, 0.16, WALL + EAVE)),
		AABB(Vector3(-half - 0.3, height, z - 0.02), Vector3(width + 0.6, 0.32, 0.1)),
	]
	LapSpy_sentry_box.lap("sentry_box:32")
	var reveals: Array[AABB] = []
	LapSpy_sentry_box.lap("sentry_box:33")
	for side: float in [-1.0, 1.0]:
		LapSpy_sentry_box.lap("sentry_box:34")
		var edge := -x if side < 0 else x - WALL
		LapSpy_sentry_box.lap("sentry_box:35")
		walls.append(AABB(Vector3(edge, 0, -z + WALL), Vector3(WALL, eave, 2 * z - 2 * WALL)))
		LapSpy_sentry_box.lap("sentry_box:36")
		trim.append(AABB(Vector3(-out.x if side < 0 else out.x - WALL - EAVE, eave - 0.16, -out.y + WALL + EAVE),
			Vector3(WALL + EAVE, 0.16, 2 * (out.y - WALL - EAVE))))
		LapSpy_sentry_box.lap("sentry_box:38")
		var start := -x if side < 0 else half
		LapSpy_sentry_box.lap("sentry_box:39")
		var run := x - half
		LapSpy_sentry_box.lap("sentry_box:40")
		walls.append(AABB(Vector3(start, 0, z - WALL), Vector3(run, SILL, WALL)))
		LapSpy_sentry_box.lap("sentry_box:41")
		walls.append(AABB(Vector3(start, SILL + SLIT.y, z - WALL), Vector3(run, eave - SILL - SLIT.y, WALL)))
		LapSpy_sentry_box.lap("sentry_box:42")
		var cursor := start
		LapSpy_sentry_box.lap("sentry_box:43")
		for share: float in [1.0 / 3.0, 2.0 / 3.0]:
			LapSpy_sentry_box.lap("sentry_box:44")
			var centre := start + run * share
			LapSpy_sentry_box.lap("sentry_box:45")
			walls.append(AABB(Vector3(cursor, SILL, z - WALL), Vector3(centre - SLIT.x * 0.5 - cursor, SLIT.y, WALL)))
			LapSpy_sentry_box.lap("sentry_box:46")
			cursor = centre + SLIT.x * 0.5
			LapSpy_sentry_box.lap("sentry_box:47")
			reveals.append(AABB(Vector3(centre - SLIT.x * 0.5, SILL, z - WALL - 0.01), Vector3(SLIT.x, SLIT.y, 0.04)))
			LapSpy_sentry_box.lap("sentry_box:48")
			trim.append(AABB(Vector3(centre - 0.3, SILL - 0.12, z - 0.24), Vector3(0.6, 0.12, 0.31)))
		LapSpy_sentry_box.lap("sentry_box:49")
		walls.append(AABB(Vector3(cursor, SILL, z - WALL), Vector3(start + run - cursor, SLIT.y, WALL)))
	LapSpy_sentry_box.lap("sentry_box:50")
	HouseKitCrown.add_course(self, "Masonry", walls, HouseScans.material_for("stone"))
	LapSpy_sentry_box.lap("sentry_box:51")
	HouseKitCrown.add_course(self, "Coping", trim, HouseScans.material_for("rubble"))
	LapSpy_sentry_box.lap("sentry_box:52")
	HouseKitCrown.add_course(self, "Slits", reveals, MaterialLibrary.standard(Color("211e1a"), 0.9))
	LapSpy_sentry_box.lap("sentry_box:53")
	add_child(roof(out, eave, top))
	LapSpy_sentry_box.lap("sentry_box:54")
	var oak: Array[AABB] = [AABB(Vector3(0, 0, -depth * 0.5), Vector3(width, height, depth))]
	LapSpy_sentry_box.lap("sentry_box:55")
	var leaf := str(front["leaves"][0])
	LapSpy_sentry_box.lap("sentry_box:56")
	HouseKitCrown.add_course(self, leaf, oak, HouseScans.material_for("oak"))
	LapSpy_sentry_box.lap("sentry_box:57")
	(get_node(NodePath(leaf)) as Node3D).position = Vector3(-half, 0, z - depth * 0.5)

static func roof(out: Vector2, eave: float, top: float) -> MeshInstance3D:
	LapSpy_sentry_box.lap("sentry_box:60")
	var low: Array[Vector3] = [Vector3(-out.x, eave, out.y), Vector3(out.x, eave, out.y), Vector3(out.x, eave, -out.y), Vector3(-out.x, eave, -out.y)]
	LapSpy_sentry_box.lap("sentry_box:61")
	var ridge: Array[Vector3] = [Vector3(0, top, maxf(out.y - out.x, 0.0)), Vector3(0, top, -maxf(out.y - out.x, 0.0))]
	LapSpy_sentry_box.lap("sentry_box:62")
	var tool := SurfaceTool.new()
	LapSpy_sentry_box.lap("sentry_box:63")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_sentry_box.lap("sentry_box:64")
	var rise := top - eave
	LapSpy_sentry_box.lap("sentry_box:65")
	HouseKitCrown._emit_quad(tool, low[1], low[2], ridge[1], ridge[0], Vector3(rise, out.x, 0).normalized())
	LapSpy_sentry_box.lap("sentry_box:66")
	HouseKitCrown._emit_quad(tool, low[3], low[0], ridge[0], ridge[1], Vector3(-rise, out.x, 0).normalized())
	LapSpy_sentry_box.lap("sentry_box:67")
	HouseKitCrown._emit_quad(tool, low[0], low[1], ridge[0], ridge[0], Vector3(0, out.x, rise).normalized())
	LapSpy_sentry_box.lap("sentry_box:68")
	HouseKitCrown._emit_quad(tool, low[2], low[3], ridge[1], ridge[1], Vector3(0, out.x, -rise).normalized())
	LapSpy_sentry_box.lap("sentry_box:69")
	HouseKitCrown._emit_quad(tool, low[3], low[2], low[1], low[0], Vector3.DOWN)
	LapSpy_sentry_box.lap("sentry_box:70")
	var slates := MeshInstance3D.new()
	LapSpy_sentry_box.lap("sentry_box:71")
	slates.name = "Roof"
	LapSpy_sentry_box.lap("sentry_box:72")
	slates.mesh = GpuReadback.made(tool)
	LapSpy_sentry_box.lap("sentry_box:73")
	slates.material_override = HouseScans.material_for("slate")
	LapSpy_sentry_box.lap("sentry_box:74")
	slates.set_meta("opaque_material", slates.material_override)
	LapSpy_sentry_box.lap("sentry_box:75")
	return slates
