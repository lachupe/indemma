extends RefCounted

const STONES: Array[Color] = [Color("63e8ce"), Color("3375ff"), Color("cdeaff")]
const GOLD := Color("efbd61")
const FACETS := 8


static func hang(model: MeshInstance3D, piece: String, sockets: Array) -> void:
	var fruit := MeshInstance3D.new()
	fruit.name = "JewelFruit"
	fruit.mesh = MaterialLibrary.shapes().built("jewel_fruit|" + piece, build.bind(sockets))
	model.add_child(fruit)


static func warm_drawn() -> Array[Dictionary]:
	var fruit := MeshInstance3D.new()
	fruit.mesh = build([[0.0, 0.0, 0.0]])
	return [{"piece": fruit}]


static func build(sockets: Array) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in sockets.size():
		var point := TypedRead.arr_of(sockets[i])
		var socket := Vector3(TypedRead.num_of(point[0]), TypedRead.num_of(point[1]), TypedRead.num_of(point[2]))
		var drop := 0.045 + 0.011 * ((i * 3) % 5)
		var radius := 0.021 + 0.002 * (i % 3)
		var cap := socket + Vector3.DOWN * drop
		tool.set_color(GOLD)
		HouseKitCrown.append_box(tool, Vector3(0.005, drop, 0.005), Transform3D(Basis.IDENTITY, socket.lerp(cap, 0.5)))
		HouseKitCrown.append_box(tool, Vector3(radius, 0.011, radius), Transform3D(Basis(Vector3.UP, PI * 0.25), cap))
		stone(tool, cap, radius, STONES[i % STONES.size()])
	var mesh := GpuReadback.made(tool)
	mesh.surface_set_material(0, MaterialLibrary.standard(Color.WHITE, 0.17, MaterialLibrary.VERTEX_COLOURS, 0.32))
	return mesh


static func stone(tool: SurfaceTool, top: Vector3, radius: float, hue: Color) -> void:
	var centre := top + Vector3.DOWN * radius
	var tip := centre + Vector3.DOWN * radius * 1.65
	var edge := centre + Vector3.RIGHT * radius
	for k: int in FACETS:
		var angle := TAU * (k + 1) / FACETS
		var next := centre + Vector3(cos(angle), 0.0, sin(angle)) * radius
		tool.set_color(hue.lerp(Color.WHITE, 0.15 if k % 2 == 0 else 0.55))
		facet(tool, top, edge, next)
		tool.set_color(hue.darkened(0.26 if k % 2 == 0 else 0.05))
		facet(tool, tip, next, edge)
		edge = next


static func facet(tool: SurfaceTool, peak: Vector3, a: Vector3, b: Vector3) -> void:
	tool.set_normal((b - peak).cross(a - peak).normalized())
	tool.add_vertex(peak)
	tool.add_vertex(a)
	tool.add_vertex(b)
