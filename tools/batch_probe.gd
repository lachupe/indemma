# ticket: P.1
extends SceneTree

# TODO P.1's measurement probe (docs/current/world-streaming.md, "Batching"): what the built world's draw calls are made of, and what
# batching it per block would give, measured off screen and never on the user's screen:
#
#   tools/xvfb.sh -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY tools/godot_slot.sh ./run.sh --display-driver x11 \
#       [--rendering-method gl_compatibility --rendering-driver opengl3] \
#       --script tools/batch_probe.gd -- --map=/path/adra.xml [--views=bree,bree150,field,misty,forest] [--block=4] \
#       [--frames=40] [--sweep=2,4,8] [--stats=1] [--attribute=0] [--modes=none]
#
# For each view it relocates there (the game's own confirm_room), waits until the window has nothing left to build
# or retire, stops the window's _process (no streaming, no fading) and then prints `BATCH <view> ...` lines:
#   - totals: draws (visible pass, shadow pass), objects, primitives, the renderer's CPU and GPU time, frame time;
#   - census per kind (the node's path under its room view, digits and Godot's @ names folded): visible geometry
#     instances, their surfaces (one draw per surface per pass), shadow-casting surfaces, distinct meshes and
#     materials, see-through materials;
#   - attribution per kind: the draws that go away when that kind's geometry is hidden (visible and shadow pass);
#   - prototype "mm": every room view's static MeshInstance3D put into one MultiMeshInstance3D per (block, mesh,
#     materials, shadow setting) where at least two share the key, the originals hidden;
#   - prototype "merge": every room view's static MeshInstance3D surface appended into one ArrayMesh surface per
#     (block, material, format, shadow setting) with SurfaceTool.append_from(), the originals hidden;
#   - prototype "merge_shader" (draw count only, the colours are wrong): the same keyed by the material's shader
#     instead of the material, which is what moving the Palette colour into vertex colours would allow;
#   each with its build time, the draws and the renderer's times; then everything is put back as it was.
# A block is --block x --block grid cells (Grid.SIZE) of the room view's origin, per storey. --sweep repeats the merge
# for other block sizes (draws only). Nothing in src/ is changed and nothing is written.
#
# --stats=1 (P.1's landings L1 and L2) adds, per view, a `stats` line: the props' nodes, distinct meshes and distinct
# procedural shapes (PrimitiveMesh), how many cast a shadow and how many have a visibility range; the process's memory
# (static, video, buffers, the resource count); the time the window took to settle there; and the props' build bench:
# every procedural prop in the window (RoomObjectView, by kind and look) built again three times off the tree, the
# first run and the median of the rest in ms. --modes=none takes no prototype.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const VIEWS: Dictionary = {
	"bree": ["local:117089", 0.0],
	"bree150": ["local:117089", 150.0],
	"field": ["local:117708", 0.0],
	"misty": ["mume:15939033", 0.0],
	"forest": ["local:3162", 0.0],
	"forest150": ["local:3162", 150.0],
	"bree_fp": ["local:117089", -1.0],
}

var app: Node3D
var vp: RID
var frames: int = 40
var block: int = 4

func _initialize() -> void:
	call_deferred("run")

func out(text: String) -> void:
	print("BATCH " + text)

func run() -> void:
	create_timer(float(HeadlessWorld.argument("limit", "2400"))).timeout.connect(func() -> void:
		out("OUT OF TIME")
		quit(2))
	frames = int(HeadlessWorld.argument("frames", "40"))
	block = int(HeadlessWorld.argument("block", "4"))
	out("adapter %s / %s, method %s, driver %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(),
		RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name()])
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	root.size = Vector2i(1280, 800)
	app = HeadlessWorld.open_world(self, "batch_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	var names: PackedStringArray = HeadlessWorld.argument("views", "bree,bree150,field,misty,forest").split(",")
	app.initial_reference = str(VIEWS[names[0]][0])
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading:
		await process_frame
	app.world_clock.set_preview(12.5, 0.0)
	app.weather.set_preview("clear", "none", "none")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for name: String in names:
		await view(name)
	quit(0)

func view(name: String) -> void:
	var spec: Array = VIEWS[name]
	var id: String = app.navigator.resolve_reference(str(spec[0]))
	if not app.catalogue.rooms.has(id):
		out("%s view: no room for %s" % [name, str(spec[0])])
		return
	if str(app.body_view.current) != id:
		app.navigator.confirm_room(id, true)
	var camera: Camera3D = app.rig.camera
	if not has_meta("base_size"):
		set_meta("base_size", camera.size)
	app.camera_controller.set_first_person(float(spec[1]) < 0.0)
	camera.size = float(spec[1]) if float(spec[1]) > 0.0 else float(get_meta("base_size"))
	app.rig.update_camera()
	Engine.max_fps = 0
	var window: MapWindow = app.window
	var begun: int = Time.get_ticks_msec()
	await HeadlessWorld.settle_quiet(self, app, 2400, 60)
	var settled: int = Time.get_ticks_msec() - begun
	await HeadlessWorld.frames(self, 30)
	window.set_process(false)
	await HeadlessWorld.frames(self, 5)
	var room: Dictionary = app.catalogue.rooms.get(id, {})
	out("%s view room %s (%s, %s), camera size %.1f, rooms built %d" % [name, id, str(room.get("name", "?")), str(room.get("terrain", "?")),
		camera.size, window.views.size()])
	var base: Dictionary = await measure()
	report(name, "base", base)
	var kinds: Dictionary = census(name)
	if HeadlessWorld.argument("stats", "0") == "1":
		stats(name, kinds, settled)
	if HeadlessWorld.argument("attribute", "1") == "1":
		await attribute(name, kinds, base)
	if HeadlessWorld.argument("noshadow", "0") == "1":
		for kind: String in ["props:pieces", "walls:doors"]:
			var casting: Array[GeometryInstance3D] = []
			for geo: GeometryInstance3D in kinds.get(kind, {"nodes": []})["nodes"]:
				if geo.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					casting.append(geo)
			var before: Dictionary = await measure()
			for geo: GeometryInstance3D in casting:
				geo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var m: Dictionary = await measure()
			for geo: GeometryInstance3D in casting:
				geo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			report(name, "noshadow[%s]" % kind, m, " (before %d draws, %d casters)" % [int(before["draws"]), casting.size()])
	base = await measure()
	report(name, "base_again", base)
	for filter: String in HeadlessWorld.argument("only", "walls:pieces,props:pieces,all").split(","):
		for mode: String in HeadlessWorld.argument("modes", "mm,mm_shader,merge,merge_shader").split(",", false):
			if mode == "none":
				continue
			await prototype(name, mode, base, "" if filter == "all" else filter)
	for size_text: String in HeadlessWorld.argument("sweep", "").split(",", false):
		var keep: int = block
		block = int(size_text)
		await prototype(name, "merge", base, "", "_b%d" % block)
		await prototype(name, "mm", base, "", "_b%d" % block)
		block = keep
	window.set_process(true)

## The props' meshes and shadows, the process's memory, and the procedural props' build time (--stats=1).
func stats(name: String, kinds: Dictionary, settle_ms: int) -> void:
	var nodes: Array = kinds.get("props:pieces", {"nodes": []})["nodes"]
	var meshes: Dictionary = {}
	var shapes: Dictionary = {}
	var casting: int = 0
	var ranged: int = 0
	for geo: GeometryInstance3D in nodes:
		if geo.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			casting += 1
		if geo.visibility_range_end > 0.0:
			ranged += 1
		if geo is MeshInstance3D and (geo as MeshInstance3D).mesh != null:
			var mesh: Mesh = (geo as MeshInstance3D).mesh
			meshes[mesh.get_instance_id()] = true
			if mesh is PrimitiveMesh:
				shapes[mesh.get_instance_id()] = true
	var looks: Array[PackedStringArray] = []
	for found: Node in app.find_children("*", "RoomObjectView", true, false):
		var view := found as RoomObjectView
		looks.append(PackedStringArray([view.shape_kind, view.appearance]))
	var runs: Array[float] = []
	for run_index: int in range(3):
		var started: int = Time.get_ticks_usec()
		for look: PackedStringArray in looks:
			var built := RoomObjectView.new()
			built.build(look[0], look[1])
			built.free()
		runs.append((Time.get_ticks_usec() - started) / 1000.0)
	var rest: Array[float] = runs.slice(1)
	rest.sort()
	# The props by kind (MapProps' holders, their `kind` meta): those none of whose pieces casts a shadow, and those
	# some of whose do not (PropDetail, L2).
	var quiet_kinds: Dictionary[String, int] = {}
	var partly: Dictionary[String, int] = {}
	for geo: GeometryInstance3D in nodes:
		var holder: Node = geo.get_parent()
		while holder != null and not holder.has_meta("kind"):
			holder = holder.get_parent()
		if holder == null or holder.has_meta("probe_seen"):
			continue
		holder.set_meta("probe_seen", true)
		var off: int = 0
		var all: int = 0
		for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
			all += 1
			off += 1 if (child as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0
		var kind_name: String = str(holder.get_meta("kind"))
		if HeadlessWorld.argument("kinds", "0") == "1" and not has_meta("kind_" + kind_name):
			set_meta("kind_" + kind_name, true)
			var e: AABB = holder.get_meta("extent", AABB())
			var in_room: MapRoomView = room_of(geo)
			out("%s kind %s extent %.2f x %.2f x %.2f, pieces %d, small %d, in room %s" % [name, kind_name, e.size.x, e.size.y, e.size.z, all, off,
				in_room.id if in_room != null else "?"])
		if all > 0 and off == all:
			quiet_kinds[kind_name] = quiet_kinds.get(kind_name, 0) + 1
		elif off > 0:
			partly[kind_name] = partly.get(kind_name, 0) + 1
	for geo: GeometryInstance3D in nodes:
		var holder2: Node = geo.get_parent()
		while holder2 != null and not holder2.has_meta("kind"):
			holder2 = holder2.get_parent()
		if holder2 != null:
			holder2.remove_meta("probe_seen")
	out("%s stats small props (no piece casts): %s" % [name, str(quiet_kinds)])
	out("%s stats props with some small pieces: %s" % [name, str(partly)])
	var mb: float = 1024.0 * 1024.0
	out("%s stats props nodes %d meshes %d procedural_meshes %d casting %d ranged %d; memory static %.1f MB video %.1f MB buffers %.1f MB resources %d objects %d; settle_ms %d; props_build %d views first %.1f ms then %.1f ms" % [
		name, nodes.size(), meshes.size(), shapes.size(), casting, ranged,
		Performance.get_monitor(Performance.MEMORY_STATIC) / mb, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / mb,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / mb, int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_COUNT)), settle_ms, looks.size(), runs[0], rest[rest.size() / 2]])

## Medians over `frames` frames of the frame's counts and times.
func measure() -> Dictionary:
	await HeadlessWorld.frames(self, 4)
	var rs := RenderingServer
	var series: Dictionary = {}
	var last: int = Time.get_ticks_usec()
	for i: int in range(frames):
		await process_frame
		var now: int = Time.get_ticks_usec()
		var row: Dictionary = {
			"draws": rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"vis": rs.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			"shadow": rs.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			"objects": rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			"vis_prims": rs.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
			"prims": rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			"cpu_ms": rs.viewport_get_measured_render_time_cpu(vp) + rs.get_frame_setup_time_cpu(),
			"gpu_ms": rs.viewport_get_measured_render_time_gpu(vp),
			"frame_ms": (now - last) / 1000.0,
		}
		last = now
		for key: String in row:
			if not series.has(key):
				series[key] = []
			(series[key] as Array).append(float(row[key]))
	var result: Dictionary = {}
	for key: String in series:
		var values: Array = series[key]
		values.sort()
		result[key] = values[values.size() / 2]
	return result

func report(name: String, tag: String, m: Dictionary, extra: String = "") -> void:
	out("%s %s draws %d (visible %d, shadow %d) objects %d prims %d (visible %d) cpu %.2f gpu %.2f frame %.2f%s" % [name, tag, int(m["draws"]),
		int(m["vis"]), int(m["shadow"]), int(m["objects"]), int(m["prims"]), int(m["vis_prims"]), m["cpu_ms"], m["gpu_ms"], m["frame_ms"], extra])

## The room view a node belongs to, or null.
func room_of(node: Node) -> MapRoomView:
	var at: Node = node.get_parent()
	while at != null and at != app:
		if at is MapRoomView:
			return at as MapRoomView
		at = at.get_parent()
	return null

static func fold(part: String) -> String:
	var text: String = part.trim_prefix("@")
	var at: int = text.find("@")
	if at > 0:
		text = text.substr(0, at)
	var folded: String = ""
	for c: String in text:
		folded += "#" if c >= "0" and c <= "9" else c
	while folded.contains("##"):
		folded = folded.replace("##", "#")
	return folded

## The kind of a geometry node, "<group>:<detail>": walls (pieces, bands, doors, arch), props, ground, vegetation,
## plinths, markers, ways, town, ceiling under a room view; spaces, roofs, masses and the rest outside one.
func kind_of(node: GeometryInstance3D) -> String:
	var view: MapRoomView = room_of(node)
	if view != null:
		var parts: PackedStringArray = str(view.get_path_to(node)).split("/")
		# What meets the ground stands in the room's Ground (MapRoomView.ground, R.3 P2): the kind is by what is in it.
		if parts.size() > 1 and parts[0] == "Ground":
			parts = parts.slice(1)
			if parts.size() > 1 and parts[0].begins_with("Side"):
				parts = parts.slice(1)
				if parts.size() > 1 and parts[0].begins_with("Piece"):
					parts = parts.slice(1)
		var head: String = fold(parts[0])
		var leaf: String = fold(parts[-1])
		var at: Node = node
		while at != view:
			if at in view.wall_shells or at in view.wall_groups:
				if node is MultiMeshInstance3D:
					return "walls:bands"
				for part: String in parts:
					if part.begins_with("Door") or part == "Lintel" or part.begins_with("Furniture"):
						return "walls:doors"
					if part == "Face":
						return "walls:face"
				return "walls:pieces"
			at = at.get_parent()
		if head == "Props":
			return "props:fire" if leaf in ["Glow", "Flame", "Sparks", "Smoke"] else "props:pieces"
		if head == "TerrainSurface" or head == "WaterOver":
			return "ground:plate"
		if head.begins_with("Terrain_") or head.begins_with("Cave") or head.begins_with("Tree"):
			return "vegetation:" + ("multimesh" if node is MultiMeshInstance3D else "mesh")
		if head == "Plinth":
			return "plinths:" + ("plate" if parts.size() == 1 else "stones")
		if head.begins_with("SteepMark") or head.begins_with("Exit") or node is Label3D:
			return "markers:" + head.get_slice("_", 0)
		if head in ["Ascent", "Descent"] or head.begins_with("Hatch"):
			return "ways:" + head
		if head in ["Frontage", "TownProps"]:
			return "town:" + head
		if head == "Ceiling":
			return "ceiling:"
		return "other:%s<%s>" % [head, node.get_class()]
	var outside: PackedStringArray = str(app.get_path_to(node)).split("/")
	for part: String in outside:
		var p: String = fold(part)
		if p.begins_with("Space_"):
			return "spaces:" + fold(outside[-1])
		if p.begins_with("Roof"):
			return "roofs:" + fold(outside[-1])
		if p.begins_with("VacatedMass"):
			return "masses:" + fold(outside[-1])
	var short: PackedStringArray = []
	for k: int in range(mini(3, outside.size())):
		short.append(fold(outside[k]))
	return "out:%s<%s>" % ["/".join(short), node.get_class()]

func geometry() -> Array[GeometryInstance3D]:
	var found: Array[GeometryInstance3D] = []
	var stack: Array[Node] = [app]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		if node is GeometryInstance3D and (node as GeometryInstance3D).is_visible_in_tree():
			found.append(node as GeometryInstance3D)
	return found

func materials_of(geo: GeometryInstance3D) -> Array[Material]:
	var used: Array[Material] = []
	if geo is MeshInstance3D and (geo as MeshInstance3D).mesh != null:
		var mi := geo as MeshInstance3D
		for k: int in range(mi.mesh.get_surface_count()):
			used.append(mi.get_active_material(k))
	elif geo is MultiMeshInstance3D and (geo as MultiMeshInstance3D).multimesh != null and (geo as MultiMeshInstance3D).multimesh.mesh != null:
		var mesh: Mesh = (geo as MultiMeshInstance3D).multimesh.mesh
		for k: int in range(mesh.get_surface_count()):
			used.append(geo.material_override if geo.material_override != null else mesh.surface_get_material(k))
	elif geo.material_override != null:
		used.append(geo.material_override)
	return used

func see_through(material: Material) -> bool:
	if material is BaseMaterial3D:
		return (material as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	if material is ShaderMaterial and (material as ShaderMaterial).shader != null:
		var shader: Shader = (material as ShaderMaterial).shader
		return shader.resource_path.contains("fade") or shader.code.contains("blend_mix") and shader.code.contains("ALPHA =")
	return false

## Per kind: instances, surfaces, casting surfaces, distinct meshes and materials; printed by surfaces.
func census(name: String) -> Dictionary:
	var kinds: Dictionary = {}
	for geo: GeometryInstance3D in geometry():
		var kind: String = kind_of(geo)
		if not kinds.has(kind):
			kinds[kind] = {"nodes": [], "surfaces": 0, "casting": 0, "meshes": {}, "materials": {}, "shaders": {}, "clear": 0, "mm_instances": 0, "lods": 0, "classes": {}}
		var entry: Dictionary = kinds[kind]
		(entry["nodes"] as Array).append(geo)
		var used: Array[Material] = materials_of(geo)
		var count: int = maxi(1, used.size())
		entry["surfaces"] = int(entry["surfaces"]) + count
		if geo.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			entry["casting"] = int(entry["casting"]) + count
		var shown_mesh: Mesh = (geo as MeshInstance3D).mesh if geo is MeshInstance3D else ((geo as MultiMeshInstance3D).multimesh.mesh if geo is MultiMeshInstance3D and (geo as MultiMeshInstance3D).multimesh != null else null)
		if shown_mesh != null:
			if geo is MeshInstance3D:
				(entry["meshes"] as Dictionary)[shown_mesh.get_instance_id()] = true
				if not entry.has("shapes"):
					entry["shapes"] = {}
				(entry["shapes"] as Dictionary)[shape_key(shown_mesh)] = true
			var classes: Dictionary = entry["classes"]
			classes[shown_mesh.get_class()] = int(classes.get(shown_mesh.get_class(), 0)) + 1
			for k: int in range(shown_mesh.get_surface_count()):
				if not (RenderingServer.mesh_get_surface(shown_mesh.get_rid(), k).get("lods", []) as Array).is_empty():
					entry["lods"] = int(entry["lods"]) + 1
		if geo is MultiMeshInstance3D and (geo as MultiMeshInstance3D).multimesh != null:
			var shown: int = (geo as MultiMeshInstance3D).multimesh.visible_instance_count
			entry["mm_instances"] = int(entry["mm_instances"]) + (shown if shown >= 0 else (geo as MultiMeshInstance3D).multimesh.instance_count)
		for m: Material in used:
			if m == null:
				continue
			(entry["materials"] as Dictionary)[m.get_instance_id()] = true
			var shader_key: String = m.get_class()
			if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
				var sh: Shader = (m as ShaderMaterial).shader
				shader_key = sh.resource_path.get_file() if not sh.resource_path.is_empty() else "inline:%d" % sh.get_instance_id()
			(entry["shaders"] as Dictionary)[shader_key] = true
			if see_through(m):
				entry["clear"] = int(entry["clear"]) + 1
	var listed: Array = kinds.keys()
	listed.sort_custom(func(a: String, b: String) -> bool: return int(kinds[a]["surfaces"]) > int(kinds[b]["surfaces"]))
	var total_nodes: int = 0
	var total_surfaces: int = 0
	for kind: String in listed:
		var e: Dictionary = kinds[kind]
		total_nodes += (e["nodes"] as Array).size()
		total_surfaces += int(e["surfaces"])
		out("%s census %s nodes %d surfaces %d casting %d meshes %d materials %d shaders %d see_through %d mm_instances %d lod_surfaces %d shapes %d classes %s [%s]" % [name, kind,
			(e["nodes"] as Array).size(), int(e["surfaces"]), int(e["casting"]), (e["meshes"] as Dictionary).size(),
			(e["materials"] as Dictionary).size(), (e["shaders"] as Dictionary).size(), int(e["clear"]), int(e["mm_instances"]), int(e["lods"]), (e.get("shapes", {}) as Dictionary).size(),
			str(e["classes"]).replace(" ", ""),
			",".join(PackedStringArray((e["shaders"] as Dictionary).keys().slice(0, 4)))])
	out("%s census_total nodes %d surfaces %d kinds %d" % [name, total_nodes, total_surfaces, kinds.size()])
	return kinds

## The coarse group of a kind for the hiding pass: the room view's child, or the outside path's first two parts.
static func group_of(kind: String) -> String:
	return kind if kind.begins_with("walls:") or kind.begins_with("props:") else kind.get_slice(":", 0)

func attribute(name: String, kinds: Dictionary, base: Dictionary) -> void:
	var groups: Dictionary = {}
	for kind: String in kinds:
		var group: String = group_of(kind)
		if not groups.has(group):
			groups[group] = []
		(groups[group] as Array).append_array(kinds[kind]["nodes"])
	var listed: Array = groups.keys()
	listed.sort_custom(func(a: String, b: String) -> bool: return (groups[a] as Array).size() > (groups[b] as Array).size())
	for group: String in listed:
		var nodes: Array = groups[group]
		var before: Dictionary = await measure()
		for geo: GeometryInstance3D in nodes:
			geo.visible = false
		var m: Dictionary = await measure()
		for geo: GeometryInstance3D in nodes:
			geo.visible = true
		var after: Dictionary = await measure()
		for key: String in before:
			base[key] = (float(before[key]) + float(after[key])) / 2.0
		out("%s hide %s nodes %d -> draws -%d (visible -%d, shadow -%d) cpu -%.2f gpu -%.2f" % [name, group, nodes.size(),
			int(base["draws"] - m["draws"]), int(base["vis"] - m["vis"]), int(base["shadow"] - m["shadow"]),
			base["cpu_ms"] - m["cpu_ms"], base["gpu_ms"] - m["gpu_ms"]])

## Whether a room view's mesh node can go into a batch: a plain static mesh, no skin, no children that move.
func batchable(geo: GeometryInstance3D) -> bool:
	if not geo is MeshInstance3D:
		return false
	var mi := geo as MeshInstance3D
	if mi.mesh == null or mi.skeleton != NodePath("") and mi.get_node_or_null(mi.skeleton) is Skeleton3D:
		return false
	if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_blend_shape_count() > 0:
		return false
	return room_of(geo) != null

## A procedural mesh's parameters (what a mesh cache would key on), else the mesh itself.
static func shape_key(mesh: Mesh) -> String:
	if not mesh is PrimitiveMesh:
		return str(mesh.get_instance_id())
	var parts: PackedStringArray = [mesh.get_class()]
	for property: Dictionary in mesh.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_STORAGE and int(property["type"]) in [TYPE_FLOAT, TYPE_INT, TYPE_BOOL, TYPE_VECTOR2, TYPE_VECTOR3]:
			var value: Variant = mesh.get(property["name"])
			parts.append(str(snappedf(value, 0.01)) if value is float else str(value))
	return "|".join(parts)

func block_of(geo: GeometryInstance3D) -> Vector3i:
	var view: MapRoomView = room_of(geo)
	var at: Vector3 = view.global_position
	var span: float = Grid.SIZE * block
	return Vector3i(floori(at.x / span), floori(at.y / Grid.LEVEL_HEIGHT), floori(at.z / span))

func prototype(name: String, mode: String, base: Dictionary, filter: String = "", suffix: String = "") -> void:
	var started: int = Time.get_ticks_usec()
	var holder := Node3D.new()
	holder.top_level = true
	app.add_child(holder)
	var hidden: Array[GeometryInstance3D] = []
	var groups: Dictionary = {}
	for geo: GeometryInstance3D in geometry():
		if not batchable(geo) or not filter.is_empty() and kind_of(geo) != filter:
			continue
		var mi := geo as MeshInstance3D
		var where: Vector3i = block_of(geo)
		if mode.begins_with("mm"):
			var mats: PackedStringArray = []
			for k: int in range(mi.mesh.get_surface_count()):
				var m: Material = mi.get_active_material(k)
				if mode in ["mm_shader", "mm_dedupe"] and m is ShaderMaterial and (m as ShaderMaterial).shader != null:
					mats.append("s%d" % (m as ShaderMaterial).shader.get_instance_id())
				else:
					mats.append(str(m.get_instance_id()) if m != null else "-")
			var mesh_key: String = shape_key(mi.mesh) if mode == "mm_dedupe" else str(mi.mesh.get_instance_id())
			var key: String = "%s|%s|%s|%d|%d" % [str(where), mesh_key, ",".join(mats), mi.cast_shadow, mi.layers]
			if not groups.has(key):
				groups[key] = []
			(groups[key] as Array).append(mi)
		else:
			for k: int in range(mi.mesh.get_surface_count()):
				var m2: Material = mi.get_active_material(k)
				if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(k) != Mesh.PRIMITIVE_TRIANGLES:
					continue
				var by: String = str(m2.get_instance_id()) if m2 != null else "-"
				if mode == "merge_shader" and m2 is ShaderMaterial and (m2 as ShaderMaterial).shader != null:
					by = "s%d" % (m2 as ShaderMaterial).shader.get_instance_id()
				var format: int = (mi.mesh as ArrayMesh).surface_get_format(k) if mi.mesh is ArrayMesh else 0
				format &= Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_TEX_UV2
				var key2: String = "%s|%s|%d|%d|%d" % [str(where), by, format, mi.cast_shadow, mi.layers]
				if not groups.has(key2):
					groups[key2] = []
				(groups[key2] as Array).append([mi, k, m2])
	var made: int = 0
	var batched: int = 0
	for key: String in groups:
		var members: Array = groups[key]
		if mode.begins_with("mm"):
			if members.size() < 2:
				continue
			var first: MeshInstance3D = members[0]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = first.mesh
			mm.instance_count = members.size()
			for i: int in range(members.size()):
				mm.set_instance_transform(i, (members[i] as MeshInstance3D).global_transform)
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.cast_shadow = first.cast_shadow
			mmi.layers = first.layers
			if first.material_override != null:
				mmi.material_override = first.material_override
			else:
				var surfaces_differ: bool = false
				for k: int in range(first.mesh.get_surface_count()):
					if first.get_active_material(k) != first.mesh.surface_get_material(k):
						surfaces_differ = true
				if surfaces_differ:
					var copy: Mesh = first.mesh.duplicate()
					for k: int in range(copy.get_surface_count()):
						copy.surface_set_material(k, first.get_active_material(k))
					mm.mesh = copy
			holder.add_child(mmi)
			made += 1
			for member: MeshInstance3D in members:
				hidden.append(member)
				batched += 1
		else:
			var tool := SurfaceTool.new()
			var count: int = 0
			var any: MeshInstance3D = null
			var material: Material = null
			for item: Array in members:
				var mi2: MeshInstance3D = item[0]
				tool.append_from(mi2.mesh, int(item[1]), mi2.global_transform)
				count += 1
				any = mi2
				material = item[2]
			var mesh: ArrayMesh = tool.commit()
			if mesh == null or mesh.get_surface_count() == 0:
				continue
			mesh.surface_set_material(0, material)
			var merged := MeshInstance3D.new()
			merged.mesh = mesh
			merged.cast_shadow = any.cast_shadow
			merged.layers = any.layers
			holder.add_child(merged)
			made += 1
			batched += count
	if not mode.begins_with("mm"):
		var seen: Dictionary = {}
		for key: String in groups:
			for item: Array in groups[key]:
				if not seen.has(item[0]):
					seen[item[0]] = true
					hidden.append(item[0])
	var build_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	for geo: GeometryInstance3D in hidden:
		geo.visible = false
	var m: Dictionary = await measure()
	report(name, "%s%s[%s]" % [mode, suffix, filter if not filter.is_empty() else "all"], m, " build_ms %.0f batches %d from %d %s (base draws %d)" % [build_ms, made, batched,
		"instances" if mode.begins_with("mm") else "surfaces", int(base["draws"])])
	for geo: GeometryInstance3D in hidden:
		geo.visible = true
	holder.queue_free()
	await HeadlessWorld.frames(self, 2)
