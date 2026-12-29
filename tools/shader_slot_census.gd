extends "res://tools/lib/tool_base.gd"

const WALK: PackedStringArray = [
	"117089", "117079", "117078", "117613", "115013", "117089", "554", "9232", "9366", "37246", "8544", "2463",
	"117089", "117690", "1482", "1881", "2840", "10995", "12896", "98918", "98914", "117421", "102539", "117725",
	"117714", "117699", "117669", "118068", "22026", "22027", "4033", "115519", "105228", "105229", "117068", "101438",
	"37854", "120176", "17292", "117346", "116897", "9757", "13343", "109137", "112322", "21229", "5862", "98802",
	"117089",
]

var app: MapExplorer

func run() -> void:
	var path: String = real_map_path()
	if path.is_empty():
		return
	app = _World.open_world(self, "shader_slot_census")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.initial_reference = WALK[0]
	app.startup_watch.begin_load(path, _World.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 240.0, "map"):
		return
	var stop: int = 0
	for room: String in _World.list("rooms", WALK):
		app.navigator.request_room(room, true)
		await settle(4)
		var arrived: bool = await await_frames_until(func() -> bool: return app.window.current == room and not app.window.building(), 180.0)
		await settle(30)
		var median_usec: int = await frame_usec()
		count_slots("%d %s%s" % [stop, room, "" if arrived else " (still building)"], median_usec)
		stop += 1
	app.queue_free()
	await process_frame
	end_test()

func frame_usec() -> int:
	var taken: Array[int] = []
	var last: int = Time.get_ticks_usec()
	for _frame: int in 45:
		await process_frame
		var now: int = Time.get_ticks_usec()
		taken.append(now - last)
		last = now
	taken.sort()
	return taken[taken.size() / 2]

func count_slots(title: String, median_usec: int) -> void:
	var nodes: Array[GeometryInstance3D] = []
	for found: Node in root.find_children("*", "GeometryInstance3D", true, false):
		nodes.append(found as GeometryInstance3D)
	var in_tree: int = nodes.size()
	for id: int in Node.get_orphan_node_ids():
		var orphan := instance_from_id(id) as GeometryInstance3D
		if orphan != null:
			nodes.append(orphan)
	var rows: Dictionary[String, int] = {}
	var states: Dictionary[String, int] = {"shown": 0, "hidden": 0, "detached": 0}
	var families: Dictionary[String, int] = {}
	var materials: Dictionary[Material, bool] = {}
	var total: int = 0
	for node: GeometryInstance3D in nodes:
		var drawn: Array[Material] = materials_of(node)
		var state: String = "detached" if not node.is_inside_tree() else ("shown" if node.is_visible_in_tree() else "hidden")
		if state == "shown":
			for material: Material in drawn:
				materials[material] = true
		var parameters: Array[Dictionary] = RenderingServer.instance_geometry_get_shader_parameter_list(node.get_instance())
		if parameters.is_empty():
			continue
		total += 1
		states[state] += 1
		var uniforms: PackedStringArray = []
		for parameter: Dictionary in parameters:
			uniforms.append(str(parameter["name"]))
		uniforms.sort()
		var shaders: PackedStringArray = []
		for material: Material in drawn:
			var shaded := material as ShaderMaterial
			if shaded == null or shaded.shader == null:
				continue
			var shader_name: String = shaded.shader.resource_path.get_file()
			if shader_name.is_empty():
				shader_name = "built"
			if not shaders.has(shader_name):
				shaders.append(shader_name)
		shaders.sort()
		var family: String = ",".join(uniforms)
		families[family] = int(families.get(family, 0)) + 1
		var row: String = "%s | %s | %s | %s" % [family, ",".join(shaders), owner_of(node), state]
		rows[row] = int(rows.get(row, 0)) + 1
	print("CENSUS stop %s: holders %d (shown %d hidden %d detached %d) geometry %d in tree %d out, draw calls %d, materials shown %d, frame median %d us, pipelines surface %d draw %d" % [
		title, total, states["shown"], states["hidden"], states["detached"], in_tree, nodes.size() - in_tree,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), materials.size(), median_usec,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)])
	for family: String in families:
		print("CENSUS family %d | %s" % [families[family], family])
	for row: String in rows:
		print("CENSUS row %d | %s" % [rows[row], row])

func materials_of(node: GeometryInstance3D) -> Array[Material]:
	var found: Array[Material] = []
	var mesh_node := node as MeshInstance3D
	var many := node as MultiMeshInstance3D
	if node.material_override != null:
		found.append(node.material_override)
	elif mesh_node != null and mesh_node.mesh != null:
		for surface: int in mesh_node.mesh.get_surface_count():
			found.append(mesh_node.get_active_material(surface))
	elif many != null and many.multimesh != null and many.multimesh.mesh != null:
		for surface: int in many.multimesh.mesh.get_surface_count():
			found.append(many.multimesh.mesh.surface_get_material(surface))
	found.append(node.material_overlay)
	var chained: Array[Material] = []
	for material: Material in found:
		var next: Material = material
		while next != null:
			chained.append(next)
			next = next.next_pass
	return chained

func owner_of(node: Node) -> String:
	var names: PackedStringArray = []
	var at: Node = node
	while at != null and at != root and names.size() < 3:
		var script := at.get_script() as Script
		if script != null:
			var script_name: String = script.resource_path.get_file().get_basename()
			if not names.has(script_name):
				names.append(script_name)
		elif at == node:
			var plain: String = str(at.name).rstrip("0123456789_@")
			names.append("node " + plain.get_slice("@", 1 if plain.begins_with("@") else 0).left(24))
		at = at.get_parent()
	return "<".join(names)
