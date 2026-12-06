extends "res://tools/perf_probe.gd"

const GROUP_DEPTH: int = 4
const TOP_GROUPS: int = 14


func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "900"))
	create_timer(limit).timeout.connect(func() -> void:
		push_error("builder_cost_probe: out of time after %.0f s" % limit)
		quit(2))
	OS.low_processor_usage_mode_sleep_usec = 0
	perf("rendering_method", RenderingServer.get_current_rendering_method())
	perf("adapter", RenderingServer.get_video_adapter_name().replace(" ", "_"))
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	var overlay_path: String = HeadlessWorld.project_path(HeadlessWorld.argument("overlay", OverlaySchema.GAME_OVERLAY))
	var result: Dictionary = lay_out(map_path, overlay_path)
	if result.has("error"):
		push_error("builder_cost_probe: " + str(result["error"]))
		quit(1)
		return
	quit(0 if await measure(result) else 1)


func measure(result: Dictionary) -> bool:
	if HeadlessWorld.argument("size", "1280x800") != "window":
		root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.set("auto_load", false)
	app.set("persist_settings", false)
	root.add_child(app)
	current_scene = app
	await process_frame
	var room: String = HeadlessWorld.argument("room", "117089")
	app.set("initial_reference", room if room.begins_with("mume:") or room.begins_with("local:") else "local:" + room)
	app.startup_watch.finish_load(result)
	if not HeadlessWorld.require_land(app as MapExplorer, "builder_cost_probe"):
		return false
	var window: Node = app.get("window")
	window.set_process(false)
	await stream(window, 3000)
	var waited: int = 0
	while busy(window) and waited < 3000:
		window.call("_process", 0.016)
		await process_frame
		waited += 1
	perf("start_room", str(app.get("body_view").current))
	memory("settled")
	var groups: Dictionary = census_groups(app)
	var order: Array = groups.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return int(groups[a]["surfaces"]) > int(groups[b]["surfaces"]))
	var total_surfaces: int = 0
	var total_tris: int = 0
	for key: String in order:
		total_surfaces += int(groups[key]["surfaces"])
		total_tris += int(groups[key]["tris"])
	perf("all_surfaces", total_surfaces)
	perf("all_tris", total_tris)
	for key: String in order:
		var g: Dictionary = groups[key]
		print("GROUP %s nodes=%d multi=%d instances=%d surfaces=%d tris=%d meshes=%d materials=%d" % [key, g["nodes"], g["multi"],
			g["instances"], g["surfaces"], g["tris"], (g["meshes"] as Dictionary).size(), (g["materials"] as Dictionary).size()])
	await rendered("all_")
	for key: String in order.slice(0, TOP_GROUPS):
		var hidden: Array[GeometryInstance3D] = []
		for node: GeometryInstance3D in groups[key]["list"]:
			if node.visible:
				node.visible = false
				hidden.append(node)
		await rendered("hide_%s_" % key.replace("/", "."))
		for node: GeometryInstance3D in hidden:
			node.visible = true
	return true


func group_of(node: Node, top: Node) -> String:
	var parts: PackedStringArray = []
	var at: Node = node
	var chain: Array[String] = []
	while at != null and at != top:
		chain.push_front(str(at.name))
		at = at.get_parent()
	for name: String in chain:
		var clean: String = name.get_slice("#", 0).get_slice("@", 0)
		var plain: String = ""
		for c: String in clean:
			if not c.is_valid_int():
				plain += c
		plain = plain.strip_edges().trim_suffix("_").trim_suffix("-")
		if plain.is_empty():
			continue
		parts.append(plain)
		if parts.size() >= GROUP_DEPTH:
			break
	return "/".join(parts) if not parts.is_empty() else "(root)"


func census_groups(top: Node) -> Dictionary:
	var out: Dictionary = {}
	var stack: Array[Node] = [top]
	while not stack.is_empty():
		var at: Node = stack.pop_back()
		for child: Node in at.get_children():
			stack.append(child)
		if not (at is GeometryInstance3D) or not (at as GeometryInstance3D).is_visible_in_tree():
			continue
		var mesh: Mesh = null
		var copies: int = 1
		var multi: bool = false
		if at is MeshInstance3D:
			mesh = (at as MeshInstance3D).mesh
		elif at is MultiMeshInstance3D and (at as MultiMeshInstance3D).multimesh != null:
			var mm: MultiMesh = (at as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			copies = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			multi = true
		if mesh == null:
			continue
		var key: String = group_of(at, top)
		if not out.has(key):
			out[key] = {"nodes": 0, "multi": 0, "instances": 0, "surfaces": 0, "tris": 0, "meshes": {}, "materials": {}, "list": []}
		var g: Dictionary = out[key]
		g["nodes"] += 1
		g["multi"] += 1 if multi else 0
		g["instances"] += copies
		g["surfaces"] += mesh.get_surface_count()
		(g["meshes"] as Dictionary)[mesh.get_rid()] = true
		(g["list"] as Array).append(at)
		for s: int in range(mesh.get_surface_count()):
			var material: Material = (at as GeometryInstance3D).material_override
			if material == null and at is MeshInstance3D:
				material = (at as MeshInstance3D).get_active_material(s)
			if material == null:
				material = mesh.surface_get_material(s)
			if material != null:
				(g["materials"] as Dictionary)[material.get_rid()] = true
			var count: int = 0
			if mesh is ArrayMesh:
				var index_len: int = (mesh as ArrayMesh).surface_get_array_index_len(s)
				count = index_len if index_len > 0 else (mesh as ArrayMesh).surface_get_array_len(s)
			else:
				var arrays: Array = mesh.surface_get_arrays(s)
				var indices: Variant = arrays[Mesh.ARRAY_INDEX]
				count = (indices as PackedInt32Array).size() if indices != null else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			g["tris"] += count / 3 * copies
	return out
