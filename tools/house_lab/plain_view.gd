extends SceneTree


const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const GROUND: Shader = preload("res://tools/house_lab/ring_ground.gdshader")
const EYE: float = 1.7
const SPAN: int = 130
const STEP: float = 2.0

var stage := Node3D.new()
var hung: Array[Dictionary] = []
var standing: Array[Node3D] = []
var triangles: int = 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	if not HeadlessWorld.require_drawing("plain_view"):
		quit(2)
		return
	var out: String = HeadlessWorld.argument("out", HeadlessWorld.scratch())
	DirAccess.make_dir_recursive_absolute(out)
	var file: String = HeadlessWorld.argument("plan", "")
	var plan: Dictionary = TypedRead.dict_of(JsonFile.fixed(file)).duplicate()
	if plan.is_empty():
		push_error("plain_view: no plan %s" % file)
		quit(2)
		return
	KitLoad.mode = KitLoad.Mode.OFFLINE
	root.add_child(stage)
	var lighting := MapLighting.new()
	stage.add_child(lighting)
	lay_land()
	stand_house(plan, file.get_file().get_basename())
	var camera := Camera3D.new()
	camera.fov = 52.0
	camera.far = 900.0
	stage.add_child(camera)
	camera.current = true
	lighting.frame(20.0, 25.0, true)
	for lamp: String in HeadlessWorld.values("lamp"):
		var said: PackedFloat64Array = lamp.split_floats(",")
		var fire := OmniLight3D.new()
		fire.position = Vector3(said[0], said[1], said[2])
		fire.light_color = Color(1.0, 0.62, 0.3)
		fire.light_energy = said[3]
		fire.omni_range = said[4]
		stage.add_child(fire)
	for _frame: int in 30:
		await process_frame
	lighting.process_mode = Node.PROCESS_MODE_DISABLED
	for view: String in HeadlessWorld.values("view"):
		var said: PackedFloat64Array = view.get_slice(":", 1).split_floats(",")
		var turned: float = said[5] if said.size() > 5 else 0.0
		lighting.sun.rotation_degrees = Vector3(-38.0, turned, 0.0)
		turn_leaves(said[7] if said.size() > 7 else 0.0)
		camera.position = Vector3(said[0], EYE + (said[6] if said.size() > 6 else 0.0), said[1])
		camera.look_at(Vector3(said[2], said[3], said[4]), Vector3.UP)
		lighting.sun.directional_shadow_max_distance = 130.0
		for _frame: int in 24:
			await process_frame
		await RenderingServer.frame_post_draw
		var picture: String = "%s/%s.png" % [out, view.get_slice(":", 0)]
		root.get_texture().get_image().save_png(picture)
		var seen: int = primitives()
		for node: Node3D in standing:
			node.visible = false
		for _frame: int in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var bare: int = primitives()
		for node: Node3D in standing:
			node.visible = true
		print("wrote %s; CHECK view %s house triangles drawn %d (frame %d, ground %d)" % [picture, view.get_slice(":", 0), seen - bare, seen, bare])
	print("CHECK plain_view done, %d triangles, texture memory %d MB" % [triangles, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) >> 20])
	quit(0)


func primitives() -> int:
	return RenderingServer.viewport_get_render_info(root.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)


func lay_land() -> void:
	var wide: int = SPAN + 1
	var points := PackedVector3Array()
	var order := PackedInt32Array()
	for j: int in wide:
		for i: int in wide:
			var at: int = j * wide + i
			points.append(Vector3((i - SPAN / 2.0) * STEP, 0.0, (j - SPAN / 2.0) * STEP))
			if i > 0 and j > 0:
				order.append_array([at - wide - 1, at - wide, at, at - wide - 1, at, at - 1])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for at: int in points.size():
		tool.set_color(Color(0.0, 0.0, 0.0))
		tool.add_vertex(points[at])
	for at: int in order:
		tool.add_index(at)
	tool.generate_normals()
	var ground := MeshInstance3D.new()
	ground.mesh = tool.commit()
	var maps: Dictionary = {}
	for parameter: String in LandTable.GROUND_MAPS:
		maps[parameter] = load(LandTable.GROUND_MAPS[parameter]) as Texture
	ground.material_override = MaterialLibrary.shaded_with(GROUND, maps)
	stage.add_child(ground)


func stand_house(plan: Dictionary, key: String) -> void:
	plan["placements"] = TypedRead.arr(plan, "placements") + TypedRead.arr(plan, "miniature_ground")
	var house := MapRoof.new()
	house.name = "House" + key.validate_node_name()
	stage.add_child(house)
	standing.append(house)
	HouseKitCrown.draw_plans(house, key, HouseKitCrown.plan_walls(plan))
	var each: int = 0
	for node: MeshInstance3D in house.pieces:
		each += floori(node.mesh.get_faces().size() / 3.0)
		print("CHECK walls %s, %d triangles, range %.0f-%.0f, levels %s" % [node.name, floori(node.mesh.get_faces().size() / 3.0), node.visibility_range_begin, node.visibility_range_end, levels_of(node.mesh)])
	triangles += each
	for part: Array in HouseKitCrown.plan_parts(plan, HouseKitCrown.Pour.new()):
		if str(part[3]).is_empty():
			continue
		var mesh: Mesh = part[0]
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = part[2]
		stage.add_child(node)
		standing.append(node)
		var pivot: Transform3D = part[1]
		hung.append({"node": node, "pivot": pivot, "axis": part[4]})
		triangles += floori(mesh.get_faces().size() / 3.0)
		print("CHECK leaf %s, %d triangles" % [part[3], floori(mesh.get_faces().size() / 3.0)])


func turn_leaves(degrees: float) -> void:
	for leaf: Dictionary in hung:
		var node: MeshInstance3D = leaf["node"]
		var pivot: Transform3D = leaf["pivot"]
		var axis: Vector3 = leaf["axis"]
		node.transform = Transform3D(Basis(axis, deg_to_rad(degrees)), pivot.origin)


func levels_of(mesh: Mesh) -> String:
	var said: PackedStringArray = []
	for surface: int in mesh.get_surface_count():
		var facts: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(), surface)
		said.append("full %d" % floori(TypedRead.int_of(facts, "index_count") / 3.0))
		for level: Dictionary in TypedRead.arr(facts, "lods"):
			var order: PackedByteArray = level["index_data"]
			var wide: int = 2 if TypedRead.int_of(facts, "vertex_count") <= 65536 else 4
			said.append("%d at %.3f m" % [floori(order.size() / (3.0 * wide)), TypedRead.num(level, "edge_length")])
	return ", ".join(said)
