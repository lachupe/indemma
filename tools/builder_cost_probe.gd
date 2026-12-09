extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const GROUP_DEPTH: int = 4
const OWNERS_SHOWN: int = 40
const SAMPLE_FRAMES: int = 90
const BUILDERS: Array[Array] = [
	["SideDraw/Tile/Kit", "walls_kit"], ["SideDraw/Tile/Part/Side_thicket", "side_greenery"],
	["SideDraw/Tile/Part/Side_tuft", "side_greenery"], ["SideDraw/Tile/Part/Side_tree", "side_trees"],
	["SideDraw/Tile/Part/Side_rock", "side_rocks"], ["SideDraw/Tile/Part/Side_stone", "side_rocks"],
	["SideDraw/Tile/Part/Side_rubble", "side_rocks"], ["SideDraw/Tile/Part/Side_scree", "side_rocks"],
	["SideDraw/Tile/Part/Side_fence", "side_fences"], ["SideDraw", "side_other"],
	["MapRoom/Props", "room_props"], ["MapRoom/Ground/Side", "room_walls_code"], ["MapRoom/Ground", "room_ground"],
	["MapRoom/Terrain", "room_greenery"], ["MapRoom/Way", "ways"], ["MapRoom/GroundWay", "ways"],
	["MapRoom/Hatch", "ways"], ["MapRoom/Exit", "exit_marks"], ["MapRoom/Guide", "exit_marks"],
	["MapRoom/Walls", "room_walls_code"], ["MapRoom/Rock", "rocks_code"], ["MapRoom/Mobs", "figures"],
	["MapRoom", "room_other"], ["Roof", "roofs"], ["Land", "land"], ["TerrainSurface", "land"], ["Shell", "cave_shell"],
]

var app: MapExplorer
var phases := RoomPhases.new()
var owners: Dictionary[StringName, int] = {}
var _tris: Dictionary[int, int] = {}
var _levels: Dictionary[int, bool] = {}


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "900"))
	create_timer(limit).timeout.connect(func() -> void:
		print("BC OUT OF TIME after %.0f s" % limit)
		print("BC done")
		quit(2))
	OS.low_processor_usage_mode_sleep_usec = 0
	Engine.max_fps = 0
	var drawn: bool = DisplayServer.get_name() != "headless"
	if drawn:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	print("BC adapter=%s method=%s display=%s viewport=%s load=%s" % [RenderingServer.get_video_adapter_name().replace(" ", "_"),
		RenderingServer.get_current_rendering_method(), DisplayServer.get_name(), str(root.size), HeadlessWorld.load_average()])
	var map_path: String = HeadlessWorld.require()
	var rooms: PackedStringArray = HeadlessWorld.list("rooms", ["117089"])
	if map_path.is_empty() or rooms.is_empty():
		print("BC done")
		quit(1)
		return
	app = (load("res://scenes/world.tscn") as PackedScene).instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var reach: int = int(HeadlessWorld.argument("reach", "0"))
	if reach > 0:
		app.window.radius = reach
	phases.keep_rooms = true
	app.window.room_phases = phases
	RenderingServer.frame_pre_draw.connect(_count_owners)
	app.initial_reference = RoomKey.LOCAL_PREFIX + rooms[0]
	var started: int = Time.get_ticks_usec()
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading:
		await process_frame
	if app.catalogue == null or not HeadlessWorld.require_land(app, "builder_cost_probe"):
		print("BC done")
		quit(1)
		return
	if drawn:
		var empty: String = await HeadlessWorld.await_drawn_view(self, app, float(HeadlessWorld.argument("warm-wait", "480")))
		if not empty.is_empty():
			print("BC REFUSED: %s" % empty)
			print("BC done")
			quit(3)
			return
	for index: int in range(rooms.size()):
		var room: String = rooms[index]
		if index > 0:
			phases.clear()
			owners.clear()
			started = Time.get_ticks_usec()
			app.navigator.confirm_room(room, true)
		await HeadlessWorld.settle_quiet(self, app, int(HeadlessWorld.argument("settle-frames", "3600")))
		await measure(room, (Time.get_ticks_usec() - started) / 1000.0, drawn)
	print("BC done")
	quit(0)


func _count_owners() -> void:
	var budget: FrameBudget = FrameBudget.shared()
	if budget == null:
		return
	var frame: Dictionary = budget.report()
	for owner: StringName in frame:
		owners[owner] = int(owners.get(owner, 0)) + int(frame[owner])


func measure(room: String, settled_ms: float, drawn: bool) -> void:
	var held: int = app.window.views.size()
	var memory: Dictionary = ProcessMemory.read()
	print("BC place room=%s current=%s reach=%d rooms_in_window=%d settled_ms=%.0f busy=%s" % [room, str(app.body_view.current),
		app.window.radius, held, settled_ms, str(HeadlessWorld.busy(app))])
	print("BC memory room=%s rss_mb=%.0f peak_mb=%.0f static_mb=%.0f video_mb=%.0f nodes=%d objects=%d resources=%d" % [room,
		float(memory["rss_mb"]), float(memory["peak_mb"]), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))])
	print("BC phases room=%s rooms_built=%d mean_ms_a_room: %s" % [room, phases.rooms, phases.mean_words()])
	for phase: int in range(RoomPhases.COUNT):
		print("BC phase room=%s name=%s total_ms=%.1f mean_ms=%.3f rooms=%d" % [room, RoomPhases.NAMES[phase],
			float(phases.total[phase]) * 0.001, float(phases.total[phase]) * 0.001 / float(maxi(phases.rooms, 1)), phases.rooms])
	var names: Array = owners.keys()
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return owners[a] > owners[b])
	for owner: StringName in names.slice(0, OWNERS_SHOWN):
		print("BC owner room=%s name=%s main_thread_ms=%.1f" % [room, owner, float(owners[owner]) * 0.001])
	var groups: Dictionary[String, Dictionary] = census(app.window)
	var builders: Dictionary[String, Dictionary] = {}
	var keys: Array = groups.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(groups[a]["nodes"]) > int(groups[b]["nodes"]))
	for key: String in keys:
		var group: Dictionary = groups[key]
		print("BC group room=%s path=%s %s" % [room, key, words(group)])
		var name: String = builder_of(key)
		if not builders.has(name):
			builders[name] = blank()
		var total: Dictionary = builders[name]
		for field: String in group:
			if field == "list":
				(total["list"] as Array).append_array(group["list"])
			else:
				total[field] = int(total[field]) + int(group[field])
	var all: Dictionary = blank()
	for name: String in builders:
		var total: Dictionary = builders[name]
		print("BC builder room=%s name=%s %s nodes_a_room=%.1f" % [room, name, words(total), float(total["nodes"]) / float(maxi(held, 1))])
		for field: String in total:
			if field != "list":
				all[field] = int(all[field]) + int(total[field])
	print("BC builder room=%s name=ALL %s nodes_a_room=%.1f" % [room, words(all), float(all["nodes"]) / float(maxi(held, 1))])
	if not drawn:
		return
	await rendered(room, "all")
	if not HeadlessWorld.flag("hide"):
		return
	for name: String in builders:
		var hidden: Array[GeometryInstance3D] = []
		for node: GeometryInstance3D in builders[name]["list"]:
			if is_instance_valid(node) and node.is_visible_in_tree():
				RenderingServer.instance_set_visible(node.get_instance(), false)
				hidden.append(node)
		await rendered(room, "hide_" + name)
		for node: GeometryInstance3D in hidden:
			if is_instance_valid(node):
				RenderingServer.instance_set_visible(node.get_instance(), node.is_visible_in_tree())


func blank() -> Dictionary:
	return {"nodes": 0, "plain": 0, "mesh": 0, "multi": 0, "label": 0, "light": 0, "body": 0, "instances": 0, "surfaces": 0,
		"tris": 0, "tris_no_levels": 0, "meshes_no_levels": 0, "ranged": 0, "casters": 0, "list": []}


func words(row: Dictionary) -> String:
	return "nodes=%d plain=%d mesh=%d multi=%d label=%d light=%d body=%d instances=%d surfaces=%d tris=%d tris_no_levels=%d meshes_no_levels=%d ranged=%d casters=%d" % [
		row["nodes"], row["plain"], row["mesh"], row["multi"], row["label"], row["light"], row["body"], row["instances"],
		row["surfaces"], row["tris"], row["tris_no_levels"], row["meshes_no_levels"], row["ranged"], row["casters"]]


func builder_of(key: String) -> String:
	for rule: Array in BUILDERS:
		if key.begins_with(rule[0]):
			return rule[1]
	return "other_" + key.get_slice("/", 0)


func group_of(node: Node, top: Node) -> String:
	var chain: Array[String] = []
	var at: Node = node
	while at != null and at != top:
		chain.push_front(str(at.name))
		at = at.get_parent()
	var parts: PackedStringArray = []
	for name: String in chain:
		var plain: String = ""
		for c: String in name.get_slice("#", 0).get_slice("@", 0):
			if not c.is_valid_int():
				plain += c
		while plain.contains("__"):
			plain = plain.replace("__", "_")
		plain = plain.strip_edges().trim_prefix("_").trim_suffix("_").trim_suffix("-")
		if plain.is_empty():
			continue
		parts.append(plain)
		if parts.size() >= GROUP_DEPTH:
			break
	return "/".join(parts) if not parts.is_empty() else "(window)"


func census(top: Node) -> Dictionary[String, Dictionary]:
	var out: Dictionary[String, Dictionary] = {}
	var stack: Array[Node] = [top]
	while not stack.is_empty():
		var at: Node = stack.pop_back()
		stack.append_array(at.get_children())
		if at == top:
			continue
		var key: String = group_of(at, top)
		if not out.has(key):
			out[key] = blank()
		var row: Dictionary = out[key]
		row["nodes"] += 1
		if at is Label3D:
			row["label"] += 1
		elif at is Light3D:
			row["light"] += 1
		elif at is CollisionObject3D or at is CollisionShape3D:
			row["body"] += 1
		elif at is MeshInstance3D:
			row["mesh"] += 1
		elif at is MultiMeshInstance3D:
			row["multi"] += 1
		else:
			row["plain"] += 1
		var geometry := at as GeometryInstance3D
		if geometry == null or not geometry.is_visible_in_tree():
			continue
		var mesh: Mesh = null
		var copies: int = 1
		if at is MeshInstance3D:
			mesh = (at as MeshInstance3D).mesh
		elif at is MultiMeshInstance3D and (at as MultiMeshInstance3D).multimesh != null:
			var many: MultiMesh = (at as MultiMeshInstance3D).multimesh
			mesh = many.mesh
			copies = many.visible_instance_count if many.visible_instance_count >= 0 else many.instance_count
		if mesh == null:
			continue
		var triangles: int = triangles_of(mesh)
		row["instances"] += copies
		row["surfaces"] += mesh.get_surface_count()
		row["tris"] += triangles * copies
		row["ranged"] += int(geometry.visibility_range_end > 0.0)
		row["casters"] += int(geometry.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		if triangles >= FarLevels.TRIANGLES_LEAST and not bool(_levels[mesh.get_instance_id()]):
			row["tris_no_levels"] += triangles * copies
			row["meshes_no_levels"] += 1
		(row["list"] as Array).append(geometry)
	return out


func triangles_of(mesh: Mesh) -> int:
	var key: int = mesh.get_instance_id()
	if _tris.has(key):
		return _tris[key]
	var total: int = 0
	var levels: bool = false
	for surface: int in range(mesh.get_surface_count()):
		var data: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(), surface)
		var count: int = int(data.get("index_count", 0))
		if count == 0:
			count = int(data.get("vertex_count", 0))
		total += count / 3
		levels = levels or not (data.get("lods", []) as Array).is_empty()
	_tris[key] = total
	_levels[key] = levels
	return total


func rendered(room: String, row: String) -> void:
	var viewport: RID = root.get_viewport_rid()
	var server := RenderingServer
	for frame: int in range(20):
		await process_frame
	var columns: Array[Array] = [[], [], [], [], [], [], []]
	for frame: int in range(SAMPLE_FRAMES):
		var at: int = Time.get_ticks_usec()
		await process_frame
		columns[0].append((Time.get_ticks_usec() - at) / 1000.0)
		columns[1].append(server.viewport_get_measured_render_time_cpu(viewport) + server.get_frame_setup_time_cpu())
		columns[2].append(server.viewport_get_measured_render_time_gpu(viewport))
		columns[3].append(float(server.viewport_get_render_info(viewport, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)))
		columns[4].append(float(server.viewport_get_render_info(viewport, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)))
		columns[5].append(float(server.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		columns[6].append(float(server.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
	var medians: Array[float] = []
	for column: Array in columns:
		column.sort()
		medians.append(float(column[column.size() / 2]))
	print("BC render room=%s row=%s wall=%.2f cpu=%.2f gpu=%.2f vis_draws=%d vis_prims=%d draws=%d prims=%d n=%d" % [room, row,
		medians[0], medians[1], medians[2], int(medians[3]), int(medians[4]), int(medians[5]), int(medians[6]), SAMPLE_FRAMES])
