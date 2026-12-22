# ticket: P.10
extends SceneTree

# Review probe (render-stutter-gpu): a scripted play session with per-frame render counters.
#   ./run.sh --display-driver x11 --rendering-driver opengl3 --windowed --resolution 1280x800 \
#       --script tools/render_probe.gd -- --map=... --out=DIR [--limit=300] [--vsync=1]
# Writes DIR/frames.csv (one row per frame), DIR/events.txt (phase marks and census) and quits by itself.
#
# Copied from archive: review-2026-09-30/probes/render_probe.gd (git tag docs-archive-2026-10-21) for the iGPU measurement (archive: perf/igpu-2026-09-30.md (git tag docs-archive-2026-10-21)),
# with two additions: --size=window keeps the window's own size (the headless compositor's output) instead of
# setting 1280x800, and --mode=igpu runs the fixed camera script of TODO P.10: five views held still, each settled
# SETTLE s and then measured MEASURE s (phases v1_bree, v4_zoom150, v5_fps_town, walk20, v2_open, v3_forest), run
# by tools/headless_gpu_run.sh inside a headless Wayland compositor. The adapter, method, window and viewport size
# and the V-Sync mode are logged first (the viewport's size is root.size: under the stretch mode canvas_items its
# texture's get_size() reports the stretched size, 1.35 times larger, though it renders at the window's size).

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]

var app: Node
var out: String = ""
var csv: FileAccess
var last_pipelines: PackedInt64Array = []
var events: FileAccess
var phase: String = "load"
var frame_no: int = 0
var last_usec: int = 0
var vp: RID
var cache_dir: String = ""
var cache_sig: Dictionary = {}
var cache_events: int = 0
var last_created: int = 0
var last_vmem: int = 0
var last_bmem: int = 0
var last_tmem: int = 0
var logging: bool = false
var t0: int = 0

func _initialize() -> void:
	call_deferred("run")

func ev(text: String) -> void:
	var line: String = "%8.3f f%06d [%s] %s" % [(Time.get_ticks_usec() - t0) / 1e6, frame_no, phase, text]
	print("RP " + line)
	if events != null:
		events.store_line(line)
		events.flush()

func run() -> void:
	t0 = Time.get_ticks_usec()
	var limit: float = float(HeadlessWorld.argument("limit", "900"))
	create_timer(limit).timeout.connect(func() -> void:
		ev("OUT OF TIME")
		quit(2))
	out = HeadlessWorld.argument("out", HeadlessWorld.scratch().path_join("rp"))
	DirAccess.make_dir_recursive_absolute(out)
	csv = FileAccess.open(out + "/frames.csv", FileAccess.WRITE)
	events = FileAccess.open(out + "/events.txt", FileAccess.WRITE)
	csv.store_line("frame,t_s,phase,dt_ms,proc_ms,phys_ms,vp_cpu_ms,vp_gpu_ms,setup_cpu_ms,objects,draws,prims,vis_draws,shadow_draws,vis_prims,shadow_prims,vmem_mb,bmem_mb,tmem_mb,d_bmem_kb,d_tmem_kb,nodes,created,d_created,pending,lamps_on,shadow_dist,sun_vis,cache_write,cam_size,fps_mode,fog_on,fog_depth,rock_sun,open_sun,open_fill,lantern,pl_canvas,pl_mesh,pl_surface,pl_draw,pl_spec")
	ev("adapter %s / %s, driver %s, display %s, vsync %d, user dir %s" % [RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_api_version(), DisplayServer.get_name(),
		DisplayServer.window_get_vsync_mode(), OS.get_user_data_dir()])
	ev("renderer: method %s, driver %s, window %s, viewport %s, screen %s, present-mode override %s" % [
		RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name(),
		str(DisplayServer.window_get_size()), str(root.size), str(DisplayServer.screen_get_size()),
		OS.get_environment("MESA_VK_WSI_PRESENT_MODE")])
	ev("unix time at t0 %.3f" % (Time.get_unix_time_from_system() - (Time.get_ticks_usec() - t0) / 1e6))
	ev("project: vsync_mode=%s max_fps=%d physics_ticks=%d msaa=%s shadow_size=%s soft_shadow=%s shader_cache=%s" % [
		str(ProjectSettings.get_setting("display/window/vsync/vsync_mode")), Engine.max_fps, Engine.physics_ticks_per_second,
		str(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")),
		str(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size")),
		str(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality")),
		str(ProjectSettings.get_setting("rendering/shader_compiler/shader_cache/enabled"))])
	if HeadlessWorld.argument("vsync", "1") == "0":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	cache_dir = OS.get_user_data_dir() + "/shader_cache"
	cache_sig = cache_signature()
	ev("shader cache files at start: %d" % cache_sig.size())
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	if HeadlessWorld.argument("size", "1280x800") != "window":
		root.size = Vector2i(1280, 800)
	app = HeadlessWorld.open_world(self, "render_probe")
	if app == null:
		return
	app.set("auto_load", false)
	app.set("persist_settings", false)
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	logging = true
	last_usec = Time.get_ticks_usec()
	process_frame.connect(on_frame)
	var started: int = Time.get_ticks_usec()
	app.initial_reference = "local:117089"
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading:
		await process_frame
	ev("loaded in %.0f ms" % ((Time.get_ticks_usec() - started) / 1000.0))
	var empty: String = await HeadlessWorld.await_drawn_view(self, app, float(HeadlessWorld.argument("warm-wait", "480")))
	if not empty.is_empty():
		ev("REFUSED (FIX.556): %s" % empty)
		logging = false
		csv.flush()
		quit(3)
		return
	ev("view drawn after %.0f ms (warm-up ended, vis_draws > 0)" % ((Time.get_ticks_usec() - started) / 1000.0))
	app.world_clock.set_preview(12.5, 0.0)
	app.weather.set_preview("clear", "none", "none")
	await settle("bree_settle", 4.0)
	census("after_load")
	if HeadlessWorld.argument("mode", "") == "igpu":
		await igpu_views()
		ev("viewport at the end %s, vsync %d" % [str(root.size), DisplayServer.window_get_vsync_mode()])
		ev("shader cache writes seen: %d; files now %d" % [cache_events, cache_signature().size()])
		logging = false
		csv.flush()
		quit(0)
		return
	if HeadlessWorld.argument("mode", "") == "scale_steps":
		await scale_steps()
		logging = false
		csv.flush()
		quit(0)
		return
	if HeadlessWorld.argument("mode", "") == "toggles":
		await toggles()
		ev("shader cache writes seen: %d" % cache_events)
		logging = false
		csv.flush()
		quit(0)
		return
	if HeadlessWorld.argument("mode", "") == "storeys":
		for pair: Array in [["local:110158", "local:110296"], ["local:4574", "local:4598"]]:
			await jump("st_jump", pair[0])
			for k: int in range(3):
				await step_to("st_up%d" % k, pair[1])
				await wait(1.5)
				await step_to("st_down%d" % k, pair[0])
				await wait(1.5)
		logging = false
		csv.flush()
		quit(0)
		return
	await walk_phase("bree_walk", 14, 0.7)
	await orbit_phase("orbit", 5.0)
	await zoom_phase("zoom_survey")
	await fps_phase("first_person")
	await night_phase("night")
	census("bree_end")
	await jump("road", "local:5170")
	await walk_phase("road_walk", 16, 0.55)
	await jump("hobbiton", "local:2432")
	await walk_phase("hobbiton_walk", 10, 0.7)
	await orbit_phase("hobbiton_orbit", 3.0)
	census("hobbiton")
	await jump("forest", "local:3162")
	await walk_phase("forest_walk", 6, 0.7, ["up", "down"])
	await jump("forest_back", "local:3162")
	census("forest")
	await step_to("cave_in", "local:3158")
	await settle("cave_settle", 3.0)
	await walk_phase("cave_walk", 4, 0.7, ["up"])
	census("cave")
	await jump("cave_out", "local:3162")
	await settle("cave_out_settle", 3.0)
	await jump("bree_again", "local:117089")
	await walk_phase("bree_again_walk", 10, 0.7)
	await night_phase("night_again")
	census("end")
	ev("shader cache writes seen: %d; files now %d" % [cache_events, cache_signature().size()])
	logging = false
	csv.flush()
	quit(0)

func cache_signature() -> Dictionary:
	var sig: Dictionary = {}
	var stack: Array[String] = [cache_dir]
	while not stack.is_empty():
		var dir: String = stack.pop_back()
		var access := DirAccess.open(dir)
		if access == null:
			continue
		for sub: String in access.get_directories():
			stack.append(dir + "/" + sub)
		for file: String in access.get_files():
			sig[dir + "/" + file] = FileAccess.get_modified_time(dir + "/" + file)
	return sig

func on_frame() -> void:
	if not logging:
		return
	var now: int = Time.get_ticks_usec()
	var dt: float = (now - last_usec) / 1000.0
	last_usec = now
	frame_no += 1
	var cache_write: int = 0
	if frame_no % 2 == 0:
		var sig: Dictionary = cache_signature()
		for key: String in sig:
			if not cache_sig.has(key) or cache_sig[key] != sig[key]:
				cache_write += 1
		if cache_write > 0:
			cache_events += cache_write
		cache_sig = sig
	var window: Node = app.get("window") if app != null else null
	var created: int = int(window.get("created_count")) if window != null else 0
	var pending: int = (window.get("pending") as Array).size() if window != null and window.get("pending") is Array else 0
	var lamps: int = 0
	for node: Node in get_nodes_in_group(&"map_room_lamps"):
		if (node as Node3D).visible:
			lamps += 1
	var lighting: Node = app.get("lighting") if app != null else null
	var sun: DirectionalLight3D = lighting.get("sun") if lighting != null else null
	var rs := RenderingServer
	var vmem: int = rs.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	var bmem: int = rs.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)
	var tmem: int = rs.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
	var rig: Node = app.get("rig") if app != null else null
	var cam_size: float = float((rig.get("camera") as Camera3D).size) if rig != null else 0.0
	var fields: Array = [frame_no, "%.3f" % ((now - t0) / 1e6), phase, "%.2f" % dt,
		"%.2f" % (Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0),
		"%.2f" % (Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0),
		"%.2f" % rs.viewport_get_measured_render_time_cpu(vp), "%.2f" % rs.viewport_get_measured_render_time_gpu(vp),
		"%.2f" % rs.get_frame_setup_time_cpu(),
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		rs.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		rs.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		rs.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		rs.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		"%.1f" % (vmem / 1048576.0), "%.1f" % (bmem / 1048576.0), "%.1f" % (tmem / 1048576.0),
		"%.0f" % ((bmem - last_bmem) / 1024.0), "%.0f" % ((tmem - last_tmem) / 1024.0),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), created, created - last_created, pending, lamps,
		"%.1f" % (sun.directional_shadow_max_distance if sun != null else 0.0), int(sun.visible and sun.shadow_enabled) if sun != null else 0,
		cache_write, "%.1f" % cam_size, int(bool(app.get("first_person"))) if app != null else 0,
		int(lighting.environment.fog_enabled) if lighting != null else 0, int(lighting.environment.fog_mode == Environment.FOG_MODE_DEPTH) if lighting != null else 0,
		int(lighting.rock_sun.visible) if lighting != null else 0, int(lighting.open_sun_light.visible) if lighting != null else 0,
		int(lighting.open_fill_light.visible) if lighting != null else 0, int(lighting.lantern.visible) if lighting != null else 0]
	# The pipelines compiled in this frame, by kind (FrameBudget.PIPELINE_MONITORS: they only grow).
	var compiled: PackedInt64Array = FrameBudget.pipelines()
	for k: int in range(compiled.size()):
		fields.append(compiled[k] - (last_pipelines[k] if last_pipelines.size() == compiled.size() else compiled[k]))
	last_pipelines = compiled
	last_created = created
	last_bmem = bmem
	last_tmem = tmem
	csv.store_line(",".join(PackedStringArray(fields.map(func(v: Variant) -> String: return str(v)))))
	if dt > 50.0 or cache_write > 0:
		ev("SPIKE dt %.1f ms proc %s cpu %s gpu %s cache_write %d d_created %d nodes %d draws %d" % [dt, fields[4], fields[6], fields[7], cache_write,
			int(fields[23]), int(fields[21]), int(fields[10])])

func wait(seconds: float) -> void:
	var until: int = Time.get_ticks_usec() + int(seconds * 1e6)
	while Time.get_ticks_usec() < until:
		await process_frame

func settle(name: String, seconds: float) -> void:
	phase = name
	ev("begin")
	await wait(seconds)

func jump(name: String, reference: String) -> void:
	phase = name
	var id: String = app.navigator.resolve_reference(reference) if app.get("navigator") != null else reference.trim_prefix("local:")
	ev("relocate to %s (%s)" % [id, str(app.catalogue.rooms[id]["name"]) if app.catalogue.rooms.has(id) else "?"])
	for key: StringName in Engine.get_meta_list():
		if str(key).begins_with("pf_"): Engine.remove_meta(key)
	var at: int = Time.get_ticks_usec()
	app.navigator.confirm_room(id, true)
	var parts: PackedStringArray = []
	for key: StringName in Engine.get_meta_list():
		if str(key).begins_with("pf_"): parts.append("%s=%.0f" % [str(key).trim_prefix("pf_"), int(Engine.get_meta(key)) / 1000.0])
	ev("confirm_room took %.0f ms: %s" % [(Time.get_ticks_usec() - at) / 1000.0, " ".join(parts)])
	await wait(3.0)

func step_to(name: String, reference: String) -> void:
	phase = name
	var id: String = app.navigator.resolve_reference(reference) if app.get("navigator") != null else reference.trim_prefix("local:")
	for key: StringName in Engine.get_meta_list():
		if str(key).begins_with("pf_"): Engine.remove_meta(key)
	var at: int = Time.get_ticks_usec()
	var ok: bool = app.navigator.request_room(id)
	var parts: PackedStringArray = []
	for key: StringName in Engine.get_meta_list():
		if str(key).begins_with("pf_"): parts.append("%s=%.0f" % [str(key).trim_prefix("pf_"), int(Engine.get_meta(key)) / 1000.0])
	ev("step to %s (%s): %s in %.0f ms, storey %d: %s" % [id, str(app.catalogue.rooms[id]["name"]) if app.catalogue.rooms.has(id) else "?", str(ok),
		(Time.get_ticks_usec() - at) / 1000.0, app.catalogue.layout.storey_of(id), " ".join(parts)])
	await wait(1.0)

func walk_phase(name: String, steps: int, gap: float, avoid: Array = []) -> void:
	phase = name
	ev("begin at %s" % str(app.body_view.current))
	var catalogue: MapCatalogue = app.catalogue
	var visits: Dictionary = {}
	var here: String = str(app.body_view.body_room)
	var heading: String = ""
	for step: int in range(steps):
		var best: Array = []
		var best_score: int = 1 << 30
		for direction: String in DIRECTIONS:
			if direction in avoid:
				continue
			for target: String in ExitRule.of_room(catalogue.rooms, here, direction):
				if not catalogue.mapped(target) or MapPresentation.is_deathtrap(catalogue, target):
					continue
				var score: int = int(visits.get(target, 0)) * 10 + (0 if direction == heading else 1) + (2 if direction in ["up", "down"] else 0)
				if score < best_score:
					best_score = score
					best = [direction, target]
		if best.is_empty():
			break
		var at: int = Time.get_ticks_usec()
		var moved: bool = bool(app.navigator.request_room(best[1]))
		var ms: float = (Time.get_ticks_usec() - at) / 1000.0
		if not moved:
			visits[best[1]] = 99
			continue
		if ms > 30.0:
			ev("slow request_room %.1f ms -> %s %s" % [ms, best[1], str(catalogue.rooms[best[1]]["name"])])
		heading = best[0]
		here = best[1]
		visits[here] = int(visits.get(here, 0)) + 1
		await wait(gap)
	ev("end at %s" % here)
	await wait(1.0)

func orbit_phase(name: String, seconds: float) -> void:
	phase = name
	ev("begin")
	var rig: Node = app.rig
	var start_yaw: float = float(rig.yaw)
	var until: int = Time.get_ticks_usec() + int(seconds * 1e6)
	var begun: int = Time.get_ticks_usec()
	while Time.get_ticks_usec() < until:
		var share: float = (Time.get_ticks_usec() - begun) / (seconds * 1e6)
		rig.yaw = start_yaw + share * TAU
		rig.pitch = 0.8 + 0.3 * sin(share * TAU)
		rig.update_camera()
		await process_frame
	rig.yaw = start_yaw
	rig.pitch = 0.8
	rig.update_camera()

func zoom_phase(name: String) -> void:
	phase = name
	var rig: Node = app.rig
	var camera: Camera3D = rig.camera
	var base: float = camera.size
	ev("begin at size %.1f" % base)
	for target: float in [60.0, 150.0, 400.0, 1200.0, 3000.0]:
		var from: float = camera.size
		var begun: int = Time.get_ticks_usec()
		while Time.get_ticks_usec() - begun < 1200000:
			var share: float = (Time.get_ticks_usec() - begun) / 1200000.0
			camera.size = lerpf(from, target, share)
			rig.update_camera()
			await process_frame
		ev("size %.0f" % target)
		await wait(0.8)
	phase = name + "_overview"
	app.camera_controller.overview()
	ev("overview size %.0f" % camera.size)
	await wait(2.5)
	phase = name + "_back"
	app.camera_controller.focus_room()
	camera.size = base
	rig.update_camera()
	ev("back to %.1f" % base)
	await wait(3.0)

func fps_phase(name: String) -> void:
	phase = name
	ev("begin")
	app.camera_controller.set_first_person(true)
	await wait(1.5)
	var fps: Node = app.fps
	var begun: int = Time.get_ticks_usec()
	var yaw0: float = float(fps.yaw)
	while Time.get_ticks_usec() - begun < 4000000:
		fps.yaw = yaw0 + (Time.get_ticks_usec() - begun) / 4000000.0 * TAU
		fps.orient()
		await process_frame
	await walk_phase(name + "_walk", 5, 0.8)
	phase = name + "_exit"
	app.camera_controller.set_first_person(false)
	ev("map view again")
	await wait(2.0)

func night_phase(name: String) -> void:
	phase = name
	ev("hour 23")
	app.world_clock.set_preview(23.0, 0.0)
	await wait(5.0)
	phase = name + "_day"
	ev("hour 12.5")
	app.world_clock.set_preview(12.5, 0.0)
	await wait(4.0)

## Every material reached from the scene: distinct ShaderMaterials by shader, StandardMaterial3D configurations,
## and how many material objects there are, overall and per room view.
func census(tag: String) -> void:
	var shaders: Dictionary = {}
	var shader_mats: Dictionary = {}
	var std_keys: Dictionary = {}
	var std_mats: Dictionary = {}
	var geoms: int = 0
	var casters: int = 0
	var multimesh_instances: int = 0
	var stack: Array[Node] = [app]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		if node is MapRoomView and (node as MapRoomView).is_visible_in_tree():
			for batch: DrawnBatch in (node as MapRoomView).dressing.batches:
				geoms += 1
				casters += int(batch.casts or batch.shadow_reach > 0.0)
				multimesh_instances += batch.count()
		if not node is GeometryInstance3D:
			continue
		var geo := node as GeometryInstance3D
		if not geo.is_visible_in_tree():
			continue
		geoms += 1
		if geo.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			casters += 1
		var used: Array[Material] = []
		if geo.material_override != null:
			used.append(geo.material_override)
		if geo is MeshInstance3D and (geo as MeshInstance3D).mesh != null:
			var mi := geo as MeshInstance3D
			for k: int in range(mi.mesh.get_surface_count()):
				var m: Material = mi.get_active_material(k)
				if m != null:
					used.append(m)
		if geo is MultiMeshInstance3D and (geo as MultiMeshInstance3D).multimesh != null:
			var mm: MultiMesh = (geo as MultiMeshInstance3D).multimesh
			multimesh_instances += mm.instance_count
			if mm.mesh != null:
				for k: int in range(mm.mesh.get_surface_count()):
					var m2: Material = mm.mesh.surface_get_material(k)
					if m2 != null:
						used.append(m2)
		for m: Material in used:
			var chain: Material = m
			while chain != null:
				if chain is ShaderMaterial:
					var sh: Shader = (chain as ShaderMaterial).shader
					var key: String = sh.resource_path if sh != null and not sh.resource_path.is_empty() else ("inline:%d" % (sh.get_instance_id() if sh != null else 0))
					shaders[key] = int(shaders.get(key, 0)) + 1
					shader_mats[chain.get_instance_id()] = key
				elif chain is BaseMaterial3D:
					var b := chain as BaseMaterial3D
					var k2: String = "t%d s%d c%d b%d dm%d e%d n%d tex%d bb%d vc%d df%d nd%d us%d fx%d ps%d" % [b.transparency, b.shading_mode, b.cull_mode,
						b.blend_mode, b.depth_draw_mode, int(b.emission_enabled), int(b.normal_enabled), int(b.albedo_texture != null), b.billboard_mode,
						int(b.vertex_color_use_as_albedo), int(b.disable_fog), int(b.no_depth_test), int(b.use_point_size), int(b.fixed_size), int(b.proximity_fade_enabled)]
					std_keys[k2] = int(std_keys.get(k2, 0)) + 1
					std_mats[chain.get_instance_id()] = k2
				chain = chain.next_pass
	census_meshes(tag)
	var inline_count: int = 0
	for key: String in shaders:
		if key.begins_with("inline:"):
			inline_count += 1
	var per_shader: Dictionary = {}
	for id: int in shader_mats:
		per_shader[shader_mats[id]] = int(per_shader.get(shader_mats[id], 0)) + 1
	var rooms: int = (app.window.views as Dictionary).size()
	ev("CENSUS %s: rooms %d, visible geometry %d (shadow casters %d), multimesh instances %d; distinct shaders %d (%d inline), shader materials %d, standard configs %d, standard materials %d" % [
		tag, rooms, geoms, casters, multimesh_instances, shaders.size(), inline_count, shader_mats.size(), std_keys.size(), std_mats.size()])
	var listed: Array = per_shader.keys()
	listed.sort_custom(func(a: String, b: String) -> bool: return int(per_shader[a]) > int(per_shader[b]))
	for key: String in listed.slice(0, 14):
		ev("  shader %s: %d materials, %d uses" % [key, per_shader[key], shaders[key]])

func toggles() -> void:
	var lighting: Node = app.lighting
	lighting.set_process(false)
	var env: Environment = lighting.environment
	var sun: DirectionalLight3D = lighting.sun
	var lantern: OmniLight3D = lighting.lantern
	for round: int in range(2):
		var r: String = "r%d_" % round
		phase = r + "fog_exp_on"; ev("fog_enabled=true exp (was %s)" % str(env.fog_enabled))
		env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_density = 0.002; env.fog_enabled = true
		await wait(1.2)
		phase = r + "fog_depth"; ev("fog_mode=depth")
		env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_depth_begin = 40.0; env.fog_depth_end = 200.0
		await wait(1.2)
		phase = r + "fog_off"; ev("fog off")
		env.fog_enabled = false; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		await wait(1.2)
		phase = r + "sun_off"; ev("sun hidden")
		sun.visible = false
		await wait(1.2)
		phase = r + "sun_on"; ev("sun shown")
		sun.visible = true
		await wait(1.2)
		phase = r + "sun_noshadow"; ev("sun shadow off")
		sun.shadow_enabled = false
		await wait(1.2)
		sun.shadow_enabled = true
		phase = r + "lantern_off"; ev("lantern hidden (was %s)" % str(lantern.visible))
		lantern.visible = false
		await wait(1.2)
		phase = r + "lamps_off"; ev("room lamps hidden")
		var lamps: Array = []
		for n: Node in get_nodes_in_group(&"map_room_lamps"):
			if (n as Node3D).visible: lamps.append(n); (n as Node3D).visible = false
		await wait(1.2)
		phase = r + "lamps_on"; ev("lamps and lantern back")
		for n: Node in lamps: (n as Node3D).visible = true
		lantern.visible = true
		await wait(1.2)
		phase = r + "second_directional"; ev("rock_sun shown")
		lighting.rock_sun.visible = true; lighting.rock_sun.light_energy = 0.3
		await wait(1.2)
		lighting.rock_sun.visible = false
		phase = r + "settle"
		await wait(1.0)
	lighting.set_process(true)

## TODO P.10's views, each held still: SETTLE s to settle (phase <name>_settle), then MEASURE s measured (<name>).
func igpu_views() -> void:
	var settle_s: float = float(HeadlessWorld.argument("settle", "5"))
	var measure_s: float = float(HeadlessWorld.argument("measure", "22"))
	var rig: Node = app.rig
	var camera: Camera3D = rig.camera
	var base: float = camera.size
	ev("default zoom: camera size %.1f" % base)
	await hold("v1_bree", settle_s, measure_s)
	camera.size = 150.0
	rig.update_camera()
	await hold("v4_zoom150", settle_s, measure_s)
	camera.size = base
	rig.update_camera()
	await settle("zoom_back", 2.0)
	app.camera_controller.set_first_person(true)
	await hold("v5_fps_town", settle_s, measure_s)
	app.camera_controller.set_first_person(false)
	await settle("fps_exit", 2.0)
	await walk_phase("walk20", 20, 0.7)
	ev("walk ended in %s (%s)" % [str(app.body_view.current), str(app.catalogue.rooms[str(app.body_view.current)]["name"]) if app.catalogue.rooms.has(str(app.body_view.current)) else "?"])
	await hold("v2_open", settle_s, measure_s)
	await jump("forest", HeadlessWorld.argument("forest", "local:3162"))
	await hold("v3_forest", settle_s, measure_s)

func hold(name: String, settle_s: float, measure_s: float) -> void:
	await settle(name + "_settle", settle_s)
	phase = name
	ev("measure %.0f s at %s, camera size %.1f, first person %s, viewport %s" % [measure_s, str(app.body_view.current),
		float((app.rig.camera as Camera3D).size), str(app.get("first_person")), str(root.size)])
	await wait(measure_s)
	await shot(name)
	census(name)
	# --hide=a,b: each term's geometry hidden in turn (a term matched in the mesh's source or its shader's path, as
	# census_meshes() names them: world_terrain, trees_1119, grove_, ...), measured for half the time, then shown again.
	for term: String in HeadlessWorld.argument("hide", "").split(",", false):
		var hidden: Array[GeometryInstance3D] = hide_matching(term)
		phase = "%s_no_%s" % [name, term]
		ev("hidden %d nodes matching %s" % [hidden.size(), term])
		await wait(measure_s * 0.5)
		for geo: GeometryInstance3D in hidden:
			if is_instance_valid(geo):
				geo.visible = true
		phase = name + "_back"
		await wait(2.0)
	var scale: float = float(HeadlessWorld.argument("scale", "0"))
	if scale > 0.0:
		var was: float = root.scaling_3d_scale
		RenderScale.choose(root, scale)
		phase = "%s_scale" % name
		ev("3D render scale %.2f (was %.2f)" % [scale, was])
		await wait(measure_s * 0.5)
		await shot("%s_scale%s" % [name, str(scale).replace(".", "")])
		RenderScale.choose(root, was)
		phase = name + "_back"
		await wait(2.0)

## Hides every visible GeometryInstance3D whose mesh source or first material's shader path contains `term`.
func hide_matching(term: String) -> Array[GeometryInstance3D]:
	var hidden: Array[GeometryInstance3D] = []
	var stack: Array[Node] = [app]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		if not node is GeometryInstance3D or not (node as GeometryInstance3D).visible:
			continue
		var words: String = String(node.name) + " "
		var mesh: Mesh = null
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
		elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
			mesh = (node as MultiMeshInstance3D).multimesh.mesh
		if mesh != null:
			words += mesh.resource_path + " " + mesh.resource_name + " "
			if mesh.get_surface_count() > 0 and mesh.surface_get_material(0) is ShaderMaterial:
				var sh: Shader = (mesh.surface_get_material(0) as ShaderMaterial).shader
				words += sh.resource_path if sh != null else ""
		var over: Material = (node as GeometryInstance3D).material_override
		if over is ShaderMaterial and (over as ShaderMaterial).shader != null:
			words += " " + (over as ShaderMaterial).shader.resource_path
		if node is MeshInstance3D and (node as MeshInstance3D).get_surface_override_material_count() > 0:
			var m0: Material = (node as MeshInstance3D).get_active_material(0)
			if m0 is ShaderMaterial and (m0 as ShaderMaterial).shader != null:
				words += " " + (m0 as ShaderMaterial).shader.resource_path
		if words.contains(term):
			(node as GeometryInstance3D).visible = false
			hidden.append(node as GeometryInstance3D)
	return hidden

## The visible meshes by source (the mesh's resource path, else its name), with their instances, triangles drawn
## (instances times the mesh's triangles), and how many have a visibility range end: which trees, rooms and props
## carry the primitives, and whether a far tree is cut. Top 30 by triangles; tree pieces by kit (classic, 2k, 6k).
func census_meshes(tag: String) -> void:
	var by_key: Dictionary = {}
	var tri_cache: Dictionary = {}
	var stack: Array[Node] = [app]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		if not node is GeometryInstance3D or not (node as GeometryInstance3D).is_visible_in_tree():
			continue
		var mesh: Mesh = null
		var count: int = 1
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
		elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
			var mm: MultiMesh = (node as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			count = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		if mesh == null:
			continue
		var key: String = mesh.resource_path if not mesh.resource_path.is_empty() else (mesh.resource_name if not mesh.resource_name.is_empty() else "%s:%s" % [node.get_class(), String(node.name).rstrip("0123456789@")])
		var id: int = mesh.get_instance_id()
		if not tri_cache.has(id):
			var tris: int = 0
			if mesh is ArrayMesh or mesh is PrimitiveMesh:
				for k: int in range(mesh.get_surface_count()):
					var arrays: Array = mesh.surface_get_arrays(k) if mesh is PrimitiveMesh else []
					if mesh is ArrayMesh:
						var am := mesh as ArrayMesh
						var n: int = am.surface_get_array_index_len(k)
						tris += (n if n > 0 else am.surface_get_array_len(k)) / 3
					elif not arrays.is_empty():
						var idx: Variant = arrays[Mesh.ARRAY_INDEX]
						tris += ((idx as PackedInt32Array).size() if idx != null else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			tri_cache[id] = tris
		var row: Array = by_key.get(key, [0, 0, 0, 0])
		row[0] += count
		row[1] += count * int(tri_cache[id])
		row[2] += int((node as GeometryInstance3D).visibility_range_end > 0.0)
		row[3] += 1
		by_key[key] = row
	var keys: Array = by_key.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(by_key[a][1]) > int(by_key[b][1]))
	var total: int = 0
	var kits: Dictionary = {}
	for key: String in keys:
		total += int(by_key[key][1])
		var kit: String = "6k/other grove" if key.contains("grove_") and not key.contains("_2k") else ("2k grove" if key.contains("_2k") else ("trees_1119" if key.contains("trees_1119") else ("tree(other)" if key.to_lower().contains("tree") else "")))
		if not kit.is_empty():
			var k_row: Array = kits.get(kit, [0, 0])
			k_row[0] += int(by_key[key][0])
			k_row[1] += int(by_key[key][1])
			kits[kit] = k_row
	ev("MESHES %s: %d sources, %d triangles in visible instances; tree kits %s" % [tag, keys.size(), total, str(kits)])
	for key: String in keys.slice(0, 30):
		var r: Array = by_key[key]
		ev("  mesh %s: %d instances in %d nodes (%d with a range end), %d triangles" % [key, r[0], r[3], r[2], r[1]])

## With --shots, the window's picture as it is now saved as OUT/shot_<name>.png (a read back: a probe's, not the game's).
func shot(name: String) -> void:
	if HeadlessWorld.argument("shots", "") != "1":
		return
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image != null:
		image.save_png(out.path_join("shot_%s.png" % name))
		ev("shot %s %s" % [name, str(image.get_size())])

const SCALE_WALK: Array[float] = [1.0, 0.85, 0.75, 0.7, 0.5, 0.7, 0.75, 0.85, 1.0, 0.5, 1.0]

func pipelines_total() -> int:
	var total: int = 0
	for kind: int in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		total += RenderingServer.get_rendering_info(kind)
	return total

func frame_numbers(frames: int) -> Dictionary:
	var held: PackedFloat32Array = []
	var work: PackedFloat32Array = []
	var render_cpu: PackedFloat32Array = []
	var gpu: PackedFloat32Array = []
	var wall: PackedFloat32Array = []
	var budget: FrameBudget = FrameBudget.shared()
	var at: int = Time.get_ticks_usec()
	for index: int in frames:
		await process_frame
		var now: int = Time.get_ticks_usec()
		wall.append((now - at) / 1000.0)
		at = now
		var last: Dictionary = budget.last_frame if budget != null else {}
		held.append(TypedRead.int_of(last, "held_usec", -1000) / 1000.0)
		work.append(TypedRead.int_of(last, "work_usec", -1000) / 1000.0)
		render_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	return {"held": held, "work": work, "render_cpu": render_cpu, "gpu": gpu, "wall": wall}

static func worst(values: PackedFloat32Array) -> float:
	var most: float = -1.0
	for each: float in values:
		most = maxf(most, each)
	return most

static func listed(values: PackedFloat32Array) -> String:
	return ",".join(Array(values).map(func(each: float) -> String: return "%.1f" % each))

func scale_steps() -> void:
	var repeats: int = int(HeadlessWorld.argument("repeats", "2"))
	RenderScale.choose(root, 1.0)
	await settle("scale_settle", 4.0)
	var quiet: int = 0
	var asked: int = pipelines_total()
	var waited: int = Time.get_ticks_msec()
	while quiet < 120 and Time.get_ticks_msec() - waited < 90000:
		await process_frame
		var now: int = pipelines_total()
		quiet = quiet + 1 if now == asked else 0
		asked = now
	ev("pipeline counters quiet for %d frames after %.1f s (total %d)" % [quiet, (Time.get_ticks_msec() - waited) / 1000.0, asked])
	ev("scale steps: viewport %s, method %s, frame budget %s" % [str(root.size), RenderingServer.get_current_rendering_method(),
		"shared" if FrameBudget.shared() != null else "NONE (held and work unmeasured)"])
	for turn: int in repeats:
		for scale: float in SCALE_WALK.slice(0, int(HeadlessWorld.argument("steps", str(SCALE_WALK.size())))):
			var before: Dictionary = await frame_numbers(60)
			var counted: int = pipelines_total()
			var was: float = root.scaling_3d_scale
			phase = "scale_%s" % str(scale)
			RenderScale.choose(root, scale)
			var after: Dictionary = await frame_numbers(4)
			await wait(1.5)
			var rose: int = pipelines_total() - counted
			var still: Dictionary = await frame_numbers(60)
			ev("SCALE turn=%d from=%.2f to=%.2f mode=%d base_held=%.2f change_held=%s worst_held=%.2f base_work=%.2f change_work=%s base_render_cpu=%.2f change_render_cpu=%s worst_render_cpu=%.2f gpu_before=%.2f gpu_after=%.2f pipelines=%d wall_xvfb=%s" % [
				turn, was, scale, root.scaling_3d_mode, RenderScale.median(before["held"]), listed(after["held"]),
				worst(after["held"]), RenderScale.median(before["work"]), listed(after["work"]),
				RenderScale.median(before["render_cpu"]), listed(after["render_cpu"]), worst(after["render_cpu"]),
				RenderScale.median(before["gpu"]), RenderScale.median(still["gpu"]), rose, listed(after["wall"])])
	ev("scale steps done")
