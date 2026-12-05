# ticket: FIX.2
extends SceneTree

# A headless timing probe of the game's own load and walk (TODO FIX.2, docs/current/world-streaming.md, "How to verify").
# It prints one `PERF key=value` line per measure, so runs on different commits can be put side by side:
#
#   ./run.sh --headless --script tools/perf_probe.gd -- --map=$(tools/store_paths.py map) \
#       [--room=117089] [--steps=40] [--layout-only] [--overlay=PATH] [--limit=600] \
#       [--enter=117184,116702,117184] [--storey] [--reveal=<id>,...] [--look=<id>] [--reload-overlay] [--adopt-overlay] [--fps=60] [--load]
#
# --room is a local room id (the XML's id=), or mume:<server id>; the default is 117089, the Old East Road
# in Bree. --layout-only reads and lays out the map (the loader thread's work) and stops there. Otherwise
# the probe opens the game's scene (scenes/world.tscn, nothing saved), hands the laid-out map to
# MapExplorer.finish_load() as the loader thread would, and then:
#   - streams the first window in, frame by frame, as the game does (MapWindow._process, timed here), and
#     goes on until nothing is being built at all, the surround and the distant map included
#     (loaded_to_settled_ms, from the start of finish_load());
#   - counts what the window holds: rooms, nodes, MeshInstances, visible surfaces (a surface is one draw in
#     each pass it is drawn in) and distinct materials, and the instance surround's faces (TODO 1.16);
#   - takes the steps --enter names, one leg each (leg1_*, leg2_*, ...), with the game's own frames running:
#     the step itself (MapExplorer.request_room()) and every frame after it until the window has settled
#     -- the step's own frame, the worst, the frames over 50 and 100 ms, the wall time to settled, and off
#     screen the renderer's time and the shaders and pipelines cached in user:// meanwhile. A room of
#     an instance from its door room is an entry, the door room again the way out, the room again a
#     re-entry: Dim Cave is --room=116702 --enter=117184,116702,117184, Bag End --room=2450
#     --enter=2447,2450,2447, the Troll Hole --room=7562 --enter=7593,7562,7593;
#   - with --load, the map is laid out by the game's own load instead (MapExplorer.begin_load(), its loader
#     thread, its frames going on meanwhile): the load's frames (load_frame_ms_*) and the whole frame finish_load()
#     runs in (finish_frame_ms: off screen its drawing too, the first view's shader programs built) are timed;
#   - with --storey, a step up or down between storeys of the world near the start room and back, twice
#     (storey1_* to storey4_*, found by the exits; the review's pair was 1378 and 1379: --room=1378 --storey);
#   - with --reveal=<id>[,<id>...], Discovery mode switched on with every room known but those, each of them then
#     discovered, and the mode switched off (discovery_legs(): toggle_on_*, reveal1_*, ..., toggle_off_*);
#   - with --look=<id> as well, before the reveals: the body put in that room, MUME's word taken for it, and the view
#     turned into the character's eyes, round in them and back, twice (look_legs(): look_at_*, look_on1_*, look_turn1_*,
#     look_off1_*, ...), so that the rooms the eyes see not discovered (DiscoveryPolicy.seen) come and go; a room of
#     --reveal beside it is one;
#   - with --reload-overlay, the overlay file read and the map laid out again as the watch does for a change on disk
#     (MapExplorer.take_overlay_laid_out(), reload_*; nothing is written);
#   - with --adopt-overlay, the overlay file read and taken up in place of the one in use as loading an overlay from
#     the menu does (OverlayDocument.adopt_overlay(), adopt_*; nothing is written);
#   - every leg counts what the land's ground was made again by: <tag>mask_builds, level0_builds,
#     paint_offsets_calls, mask_updates, base_ms, mask_ms, and the rooms seen from the eyes taken into the land's
#     detail, sight_updates and sight_ms (ground_counters()); and what the textures kept take (step 4): upload_ms,
#     mip_jobs, mip_whole_jobs, mip_ms (on the workers), mask_uploads, takeup_ms, grounds_uploads, grounds_whole,
#     images_made, textures_made, and mask_frame_most_ms, the most main-thread time one frame of the leg gave the mask
#     (but for a base worked out whole, which base_ms and mask_builds count);
#   - walks --steps real exits from the start room (MapExplorer.request_room(), the explorer's step),
#     preferring rooms not yet walked and going on straight where it can, and after each step streams
#     until the window has caught up;
#   - times idle frames and reports memory.
#
# Everything the loader thread does is done here on the main thread, stage by stage and in the same order
# as MapExplorer.begin_load() (keep the two in step), so each stage has its own time. space_rules_ms is
# a cache read (tens of ms) or a run (4-5 s) depending on user://cache/spaces. Headless Godot sleeps 6.9 ms
# every frame; the probe switches that off, so frame times are work. They are lower bounds: there is no
# renderer. The machine is usually shared, so compare counts first and times as medians of several runs.
#
# Off screen, the same probe also counts what is drawn (render_*: frame time, the renderer's CPU and GPU
# time, draw calls, primitives), in a virtual display and never on the user's screen:
#
#   xvfb-run -a -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/perf_probe.gd -- --map=$(tools/store_paths.py map) --steps=0
#
# That is the project's renderer, Forward+ on Vulkan (rendering_method and rendering_driver are printed first);
# `--rendering-method gl_compatibility --rendering-driver opengl3` before --script measures Compatibility, which
# the OpenGL fallback and the web export run. Draws and primitives are exact. Which GPU draws depends on the
# machine: on the user's, xvfb-run renders on the NVIDIA card (the log's first lines name the adapter), so the
# times are the GPU's. Under Compatibility, Mesa's llvmpipe, a software renderer whose times are only a ratio
# between runs, is had with __GLX_VENDOR_LIBRARY_NAME=mesa LIBGL_ALWAYS_SOFTWARE=1
# __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json (its Vulkan counterpart, lavapipe,
# is not installed on the user's machine). What the renderer compiles is cached in user://: shader_cache (a
# folder per shader, the compiled variants in it, both renderers) and, on Vulkan, vulkan/pipelines.* (the
# pipeline cache, one file per GPU that grows); shader_cache() counts both, at the start and end of the run
# (cache_start_*, cache_end_*) and per leg. For a cold start point XDG_DATA_HOME at a throwaway folder (and
# copy cache/spaces into it, or the space rules run again), never empty the user's own.
#
# A throwaway copy of the game with Time.get_ticks_usec() accumulators round chosen calls, kept in Engine
# meta as "pf_<name>" (microseconds) and "pn_<name>" (calls), has them printed as `PERF prof_*` after the
# load, the first window and the walk (profile()). Nothing in src/ keeps such timers.
#
# The probe runs on older commits too (FIX.2's bisect copies it into worktrees of them): what a commit has
# not got is read with get() and has_method(), and a measure it cannot take prints `PERF key=n/a`.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const MapElevationScript = preload("res://src/shared/map/height/map_elevation.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

const DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]

var app: Node
## When the distant map's level the load starts on was there, from the start of finish_load() (see distant_check()).
var distant_ready_ms: float = -1.0
## How long the frame the view opened in took (finish_load()'s own time where the probe calls it itself).
var _view_opened_ms: float = -1.0
var _finish_started: int = 0
var _probe_started: int = 0

func _initialize() -> void:
	call_deferred("run")

func perf(key: String, value: Variant) -> void:
	if value is float:
		print("PERF %s=%.2f" % [key, value])
	else:
		print("PERF %s=%s" % [key, str(value)])

func ms_since(started_usec: int) -> float:
	return (Time.get_ticks_usec() - started_usec) / 1000.0

## The median, 90th percentile and largest of `values`, as three PERF lines under `key`.
func spread(key: String, values: Array[float]) -> void:
	if values.is_empty():
		for part: String in ["median", "p90", "max"]:
			perf("%s_%s" % [key, part], "n/a")
		return
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	perf(key + "_median", sorted[sorted.size() / 2])
	perf(key + "_p90", sorted[mini(sorted.size() - 1, int(sorted.size() * 0.9))])
	perf(key + "_max", sorted[-1])

func memory(tag: String) -> void:
	perf("mem_static_mb_" + tag, OS.get_static_memory_usage() / 1048576.0)
	perf("mem_static_peak_mb_" + tag, OS.get_static_memory_peak_usage() / 1048576.0)
	perf("objects_" + tag, int(Performance.get_monitor(Performance.OBJECT_COUNT)))
	perf("nodes_tree_" + tag, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "600"))
	create_timer(limit).timeout.connect(func() -> void:
		push_error("perf_probe: out of time after %.0f s" % limit)
		quit(2))
	# No 6.9 ms sleep per frame (headless can draw no window, so Godot sleeps as in low-processor mode).
	OS.low_processor_usage_mode_sleep_usec = 0
	# --fps paces the frames as a display would (Engine.max_fps): frames of less work then take that long all the
	# same, so the times from loaded to settled and to the distant map are the ones seen; without it frames follow
	# one another at once and those times are the work alone.
	Engine.max_fps = int(HeadlessWorld.argument("fps", "0"))
	perf("fps_cap", Engine.max_fps)
	perf("load_average", HeadlessWorld.load_average())
	perf("processors", OS.get_processor_count())
	# Headless reports the project's method and driver though the dummy renderer draws nothing.
	perf("rendering_method", RenderingServer.get_current_rendering_method())
	perf("rendering_driver", RenderingServer.get_current_rendering_driver_name())
	perf("adapter", RenderingServer.get_video_adapter_name().replace(" ", "_"))
	cache_report("cache_start_")
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	var overlay_path: String = HeadlessWorld.project_path(HeadlessWorld.argument("overlay", OverlaySchema.GAME_OVERLAY))
	# --load: the game's own load, on its loader thread (MapExplorer.begin_load()), with its frames running.
	if HeadlessWorld.flag("load"):
		quit(0 if await play({"map_path": map_path, "overlay_path": overlay_path}) else 1)
		return
	var result: Dictionary = lay_out(map_path, overlay_path)
	if result.has("error"):
		push_error("perf_probe: " + str(result["error"]))
		quit(1)
		return
	if HeadlessWorld.flag("layout-only"):
		memory("layout")
		quit(0)
		return
	quit(0 if await play(result) else 1)

## The loader thread's work (MapExplorer.begin_load()), stage by stage, each timed.
func lay_out(path: String, visual_path: String) -> Dictionary:
	var total: int = Time.get_ticks_usec()
	var started: int = Time.get_ticks_usec()
	var map_data := MapCatalogue.new()
	if not map_data.load_map(path):
		return {"error": map_data.error}
	perf("parse_ms", ms_since(started))
	perf("rooms_total", map_data.rooms.size())
	started = Time.get_ticks_usec()
	var visuals := MapOverlay.new()
	visuals.seeding = RoomSeeding.seeded_items
	if not OverlayIO.load_files(visuals, OverlayIO.stack(visual_path), map_data, not visual_path.is_empty()):
		return {"error": visuals.error}
	perf("overlay_ms", ms_since(started))
	started = Time.get_ticks_usec()
	var surface := WorldSurfaceScript.new()
	if not surface.load_file():
		push_warning(surface.error)
	# The bridges drawn in their river's own cell, as begin_load() finds them before the land is read.
	map_data.layout.set_bridges(LayoutLand.bridges_among(map_data, visuals))
	map_data.layout.set_decks(LayoutLand.find_decks(map_data.layout, map_data, visuals))
	if surface.loaded and surface.fits(map_data):
		LayoutLand.set_land(map_data.layout, surface.height_at)
	perf("surface_ms", ms_since(started))
	started = Time.get_ticks_usec()
	var rules: SpaceRules = SpaceRulesLoad.derive(map_data, visuals)
	perf("space_rules_ms", ms_since(started))
	started = Time.get_ticks_usec()
	LayoutSpaces.apply_spaces(map_data.layout, visuals.spaces(), rules, visuals.room_positions())
	perf("apply_spaces_ms", ms_since(started))
	started = Time.get_ticks_usec()
	GroundHeight.write_elevation(map_data.layout, SpaceElevation.solve(map_data, visuals))
	perf("elevation_ms", ms_since(started))
	started = Time.get_ticks_usec()
	WaterFlow.field(map_data)
	perf("water_ms", ms_since(started))
	started = Time.get_ticks_usec()
	var stale: Dictionary = visuals.check_edits(map_data)
	var dead: Array[Dictionary] = visuals.dead_positions(map_data.layout)
	perf("checks_ms", ms_since(started))
	perf("layout_total_ms", ms_since(total))
	return {"catalogue": map_data, "overlay": visuals, "map_path": path, "overlay_path": visual_path, "stale": stale,
		"dead_positions": dead, "surface": surface}

## The game's scene given the laid-out map, its first window streamed in, a walk and idle frames.
## false where the map never loaded (an error said why).
func play(result: Dictionary) -> bool:
	# --size=window keeps the window's own size (tools/headless_gpu_run.sh's headless output), else 1280x800.
	if HeadlessWorld.argument("size", "1280x800") != "window":
		root.size = Vector2i(1280, 800)
	perf("window_size", "%dx%d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y])
	perf("viewport_size", "%dx%d" % [root.size.x, root.size.y])
	perf("vsync_mode", DisplayServer.window_get_vsync_mode())
	var started: int = Time.get_ticks_usec()
	_probe_started = started
	app = load("res://scenes/world.tscn").instantiate()
	app.set("auto_load", false)
	app.set("persist_settings", false)
	root.add_child(app)
	current_scene = app
	await process_frame
	perf("scene_ready_ms", ms_since(started))
	var room: String = HeadlessWorld.argument("room", "117089")
	app.set("initial_reference", room if room.begins_with("mume:") or room.begins_with("local:") else "local:" + room)
	started = Time.get_ticks_usec()
	profile("")
	if result.has("catalogue"):
		app.startup_watch.finish_load(result)
		perf("finish_load_ms", ms_since(started))
	else:
		# The loader thread lays the map out while the frames go on; finish_load() runs in the frame that sees it
		# done, which is timed whole (its script and, off screen, its drawing: the first view's programs built).
		app.startup_watch.begin_load(result["map_path"], result["overlay_path"])
		var loading: Array[float] = []
		var finish_frame: float = 0.0
		# Until it is loaded: the watchdog (--limit) ends a load that never does. A cap of 20000 frames ended one of
		# 19 s off screen (frames of 0.7 ms) and the probe read the map it had not got ("rooms" on Nil, 2026-11-27).
		while app.get("loading") == true:
			var at: int = Time.get_ticks_usec()
			await process_frame
			var spent: float = ms_since(at)
			if app.get("loading") == true:
				loading.append(spent)
			else:
				finish_frame = spent
				started = at
		perf("load_wall_ms", ms_since(_probe_started))
		perf("load_frames", loading.size())
		spread("load_frame_ms", loading)
		perf("finish_frame_ms", finish_frame)
		perf("finish_load_ms", "n/a")
		result["catalogue"] = app.get("catalogue")
		_view_opened_ms = finish_frame
	var catalogue: MapCatalogue = result["catalogue"]
	if catalogue == null:
		push_error("perf_probe: the map did not load (no catalogue); see the log above")
		return false
	if not HeadlessWorld.require_land(app as MapExplorer, "perf_probe"):
		return false
	_finish_started = started
	if _view_opened_ms < 0.0:
		_view_opened_ms = ms_since(started)
	distant_check(app.get("window"))
	# The ground's work on the main thread in the frame the view opened in, and counted afresh from here.
	ground_meter(app.get("window"), "finish_")
	profile("finish_")
	var start: String = str(app.get("body_view").current)
	perf("start_room", start)
	perf("start_name", str(catalogue.rooms[start]["name"]).replace(" ", "_") if catalogue.rooms.has(start) else "n/a")
	var window: Node = app.get("window")
	var frame: String = str(window.get("active_frame"))
	perf("start_frame", "world" if frame.is_empty() else frame)
	window.set_process(false) # Its streaming is driven and timed below.
	var built_before: int = int(window.get("created_count"))
	# Each frame's whole time too: off screen the renderer's, shader programs built included.
	var first_work: Array[float] = []
	var first_frames: Array[float] = []
	var first: Dictionary = await stream(window, 2000, first_work, first_frames)
	perf("first_window_stream_ms", first["work"])
	perf("first_window_frames", first["frames"])
	spread("first_window_frame_ms", first_frames)
	perf("first_window_wall_ms", first["wall"])
	var built: int = int(window.get("created_count")) - built_before
	perf("first_window_built", built)
	perf("room_build_avg_ms", first["work"] / maxf(1.0, built))
	perf("first_window_total_ms", ms_since(started))
	# And until nothing is being made at all: the surround's mesh and the distant map, where they are made on a
	# worker or over frames.
	var waited: int = 0
	while busy(window) and waited < 2000:
		window.call("_process", 0.016)
		await process_frame
		waited += 1
		distant_check(window)
	perf("loaded_to_settled_ms", ms_since(started))
	perf("distant_ready_ms", distant_ready_ms if distant_ready_ms >= 0.0 else "n/a")
	# From the end of the frame the view opened in (finish_load()'s), which distant_ready_ms holds whole.
	perf("distant_after_view_ms", maxf(distant_ready_ms - _view_opened_ms, 0.0) if distant_ready_ms >= 0.0 else "n/a")
	ground_meter(window, "open_")
	ground_made(window)
	profile("first_")
	count(window, app)
	memory("window")
	await rendered("start_")
	# The same view without the instance surround, where one is shown: what it adds to draws and primitives.
	var around: Variant = window.get("surround")
	if around is Node3D and (around as Node3D).visible:
		(around as Node3D).visible = false
		await rendered("nosurround_")
		(around as Node3D).visible = true
	# The legs run as the game runs: the window streams in its own frames.
	window.set_process(true)
	var legs: PackedStringArray = HeadlessWorld.argument("enter", "").split(",", false)
	for index: int in range(legs.size()):
		await leg("leg%d_" % (index + 1), legs[index].trim_prefix("local:"), window, catalogue)
	if HeadlessWorld.flag("storey"):
		var pair: Array = storey_pair(catalogue, str(app.get("body_view").current))
		perf("storey_pair", "n/a" if pair.is_empty() else "%s,%s" % pair)
		if not pair.is_empty():
			if str(app.get("body_view").current) != pair[0]:
				await leg("storey_foot_", pair[0], window, catalogue)
			for index: int in range(4):
				await leg("storey%d_" % (index + 1), pair[(index + 1) % 2], window, catalogue)
	var reveals: PackedStringArray = HeadlessWorld.argument("reveal", "").split(",", false)
	if not reveals.is_empty():
		await discovery_legs(reveals, window, catalogue)
	if HeadlessWorld.flag("reload-overlay"):
		var reload: Callable = func() -> bool:
			if app.get("document") == null:
				return false
			app.document.take_overlay_laid_out()
			return true
		# The map is laid out again on a thread meanwhile, for seconds: up to 20,000 frames.
		await leg("reload_", "", window, catalogue, reload, 20000)
	if HeadlessWorld.flag("adopt-overlay"):
		# The overlay file read here and taken up in place of the one in use, as loading an overlay from the menu does
		# (OverlayDocument.adopt_overlay(), adopt_*): the call itself is adopt_request_ms, its frames after it the leg's.
		# The file is read before the leg's clock starts, as the menu's load reads it before it adopts.
		var explorer: MapExplorer = app as MapExplorer
		var candidate := MapOverlay.new()
		candidate.seeding = RoomSeeding.seeded_items
		var read: bool = explorer != null and OverlayIO.load_files(candidate, OverlayIO.stack(explorer.overlay_path), catalogue)
		var adopt: Callable = func() -> bool:
			if not read:
				return false
			explorer.document.adopt_overlay(candidate)
			return true
		await leg("adopt_", "", window, catalogue, adopt, 20000)
	window.set_process(false)
	await walk(catalogue, window, int(HeadlessWorld.argument("steps", "40")))
	profile("walk_")
	count(window, app, "_end")
	await rendered("end_")
	var idle: Array[float] = []
	for _tick: int in range(60):
		var at: int = Time.get_ticks_usec()
		await process_frame
		idle.append(ms_since(at))
	spread("idle_frame_ms", idle)
	memory("end")
	cache_report("cache_end_")
	return true

## The main thread's time for the ground's work (GroundModel.FrameMeter, docs/current/world-streaming.md, "Level 0 residency") since the
## meter was last started over, as <tag>level0_main_ms (the sum), <tag>level0_frame_most_ms (the most in one frame) and
## <tag>level0_frames_over_25 (how many frames gave it more than 25 ms); then started over. n/a on a commit without it.
func ground_meter(window: Node, tag: String) -> void:
	var horizon: Variant = window.get("horizon") if window != null else null
	var meter: Variant = (horizon as Node).get("meter") if horizon is Node else null
	if not meter is RefCounted:
		for key: String in ["level0_main_ms", "level0_frame_most_ms", "level0_frames_over_25"]:
			perf(tag + key, "n/a")
		return
	perf(tag + "level0_main_ms", int((meter as RefCounted).get("total")) / 1000.0)
	perf(tag + "level0_frame_most_ms", int((meter as RefCounted).get("most")) / 1000.0)
	perf(tag + "level0_frames_over_25", int((meter as RefCounted).get("over")))
	(meter as RefCounted).call("reset")

## How the ground floor was made (step 7): level0_batches (made from the load's table on a worker), batch_worker_ms and
## batch_take_ms (the worker's time and the take-up's), tables_refused, and of the land's base mask_builds (worked out
## on the main thread), base_jobs, base_takeups, base_jobs_stale, base_waits (a job waited for on the main thread),
## base_worker_ms, base_takeup_ms and base_input_ms.
func ground_made(window: Node) -> void:
	var horizon: Variant = window.get("horizon")
	if not horizon is Node or (horizon as Node).get("level0_batches") == null:
		perf("level0_batches", "n/a")
		return
	perf("level0_batches", (horizon as Node).get("level0_batches"))
	perf("level0_builds", (horizon as Node).get("level0_builds"))
	perf("tables_refused", (horizon as Node).get("tables_refused"))
	perf("batch_worker_ms", int((horizon as Node).get("last_batch_us")) / 1000.0)
	perf("batch_take_ms", int((horizon as Node).get("last_take_us")) / 1000.0)
	var terrain: Variant = app.get("world_terrain")
	var stats: Dictionary = (terrain as Node).get("stats") if terrain is Node else {}
	for key: String in ["mask_builds", "base_jobs", "base_takeups", "base_jobs_stale", "base_waits"]:
		perf(key, int(stats.get(key, 0)))
	for key: String in ["base_worker_ms", "base_takeup_ms", "base_input_ms"]:
		perf(key, float(stats.get(key, 0.0)))

## Notes when the distant map's level drawn is there: at once where it is built in finish_load(), a few frames on
## where it is made over frames (MapHorizon.building).
func distant_check(window: Node) -> void:
	if distant_ready_ms >= 0.0 or _finish_started == 0:
		return
	var horizon: Variant = window.get("horizon")
	if horizon is Node and (horizon as Node).get("building") != true:
		distant_ready_ms = ms_since(_finish_started)

## Whether the window is still at work: rooms waiting to be built or freed, the surround's mesh or the distant
## map being made (on a commit that has them).
func busy(window: Node) -> bool:
	# The overlay laid out again on its thread (--reload-overlay), taken up in the frame it is done.
	if app != null and app.document.overlay_worker != null:
		return true
	if not (window.get("pending") as Array).is_empty() or not (window.get("retiring") as Array).is_empty():
		return true
	for part: String in ["surround", "horizon"]:
		var node: Variant = window.get(part)
		if node is Node and (node as Node).get("building") == true:
			return true
	return false

## One leg of --enter or --storey: a step to `target` (MapExplorer.request_room(), a walk where the rooms
## join and a relocation where they do not) and the game's frames after it until the window has settled
## (busy()) and 30 more, or `most` (1500). The step's own frame is the step and the frame after it, as in the game,
## where the step is taken inside a frame. Off screen each frame's time is the renderer's too, and the
## shaders and pipelines the leg cached are counted (shader_cache(), <tag><key>_added).
##
## `action`, where given, is what the leg does instead of the step (--reveal's discovery, the mode switched,
## --reload-overlay), and says whether it did anything. Every leg also counts what the land's ground was made again
## by (ground_counters()): <tag>mask_builds (the land's mask worked out over the whole level), <tag>level0_builds (the
## distant map's level 0 made again), <tag>paint_offsets_calls, <tag>mask_updates, and <tag>base_ms and <tag>mask_ms,
## the time the mask's base took to keep up and the whole of the mask's updates, summed over the leg.
func leg(tag: String, target: String, window: Node, catalogue: MapCatalogue, action: Callable = Callable(),
		most: int = 1500) -> void:
	# As a player standing a moment: what the window makes ahead in its idle frames (MapHorizon.making_any(), the
	# world's ground floor made while the body is elsewhere) is let finish first, up to 1,200 frames.
	var ahead: int = 0
	var horizon: Variant = window.get("horizon")
	while ahead < 1200 and horizon is Node and (horizon as Node).has_method("making_any") and bool((horizon as Node).call("making_any")):
		await process_frame
		ahead += 1
	# And the ground floor's mask worked out ahead once that is made (WorldTerrain.prepare_base(), the frame after).
	var ahead_terrain: Variant = app.get("world_terrain")
	while ahead < 1200 and ahead_terrain is Node and (ahead_terrain as Node).has_method("progress") \
			and ((ahead_terrain as Node).call("progress") as Vector2i).y > 0:
		await process_frame
		ahead += 1
	perf(tag + "ahead_frames", ahead)
	var layout: MapLayout = catalogue.layout
	var from: String = str(app.get("body_view").current)
	var frame_before: String = str(window.get("active_frame"))
	var storey_before: int = layout.storey_of(from) if layout.has_method("storey_of") and catalogue.rooms.has(from) else 0
	var built_before: int = int(window.get("created_count"))
	var cache_before: Dictionary[String, int] = shader_cache()
	var viewport: RID = root.get_viewport_rid()
	var drawn: bool = DisplayServer.get_name() != "headless"
	if drawn:
		RenderingServer.viewport_set_measure_render_time(viewport, true)
	var counted: Dictionary = ground_counters(window)
	# The most main-thread time a frame of the leg gave the mask (WorldTerrain's mask_frame_most_us, step 4), from here.
	var terrain_node: Variant = app.get("world_terrain")
	var framed: bool = terrain_node is Node and (terrain_node as Node).has_method("request_mipmaps")
	if framed:
		((terrain_node as Node).get("stats") as Dictionary)["mask_frame_most_us"] = 0
	# The ground's main-thread work counted over the leg (ground_meter()), from here.
	var meter_horizon: Variant = window.get("horizon")
	var leg_meter: Variant = (meter_horizon as Node).get("meter") if meter_horizon is Node else null
	if leg_meter is RefCounted:
		(leg_meter as RefCounted).call("reset")
	var at: int = Time.get_ticks_usec()
	var moved: bool = bool(action.call()) if action.is_valid() else bool(app.navigator.request_room(target))
	var step_ms: float = ms_since(at)
	var frame_after: String = str(window.get("active_frame"))
	var storey_after: int = layout.storey_of(target) if layout.has_method("storey_of") and catalogue.rooms.has(target) else 0
	# Into an instance, out of one to the world, from one to another, up or down a storey of one frame, or a step.
	var kind: String = "step"
	if frame_after != frame_before:
		if frame_after.is_empty():
			kind = "out"
		elif frame_before.is_empty():
			kind = "in"
		else:
			kind = "across"
	elif storey_after != storey_before:
		kind = "storey"
	perf(tag + "target", target)
	perf(tag + "moved", moved)
	perf(tag + "kind", kind)
	perf(tag + "frame_after", "world" if frame_after.is_empty() else frame_after)
	perf(tag + "request_ms", step_ms)
	var frames: Array[float] = []
	var render_cpu: Array[float] = []
	var render_gpu: Array[float] = []
	var settled_ms: float = -1.0
	# The first view: every room the window held within its old reach (`radius` cells, before the whole storey of an
	# instance was built, MapWindow.storey_reach()) round the room arrived in is built and shown (near_ms, near_frames).
	var near: Array = []
	if window.has_method("window_rooms") and catalogue.rooms.has(target):
		for room: String in window.call("window_rooms", target, float(int(window.get("radius"))) * Grid.SIZE):
			if catalogue.drawn(room):
				near.append(room)
	var near_ms: float = -1.0
	var near_frames: int = -1
	var quiet: int = 0
	var started: int = Time.get_ticks_usec()
	while frames.size() < most and quiet < 30:
		var frame_started: int = Time.get_ticks_usec()
		await process_frame
		frames.append(ms_since(frame_started) + (step_ms if frames.is_empty() else 0.0))
		if near_ms < 0.0 and not near.is_empty():
			var views: Dictionary = window.get("views")
			var all_in: bool = true
			for room: String in near:
				if not views.has(room):
					all_in = false
					break
			if all_in:
				near_ms = ms_since(started) + step_ms
				near_frames = frames.size()
		if drawn:
			render_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport) + RenderingServer.get_frame_setup_time_cpu())
			render_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		if busy(window):
			quiet = 0
		else:
			if settled_ms < 0.0:
				settled_ms = ms_since(started) + step_ms
			quiet += 1
	var over_50: int = 0
	var over_100: int = 0
	var total: float = 0.0
	for each: float in frames:
		total += each
		over_50 += 1 if each > 50.0 else 0
		over_100 += 1 if each > 100.0 else 0
	perf(tag + "step_frame_ms", frames[0] if not frames.is_empty() else "n/a")
	perf(tag + "settled_ms", settled_ms)
	perf(tag + "near_rooms", near.size())
	perf(tag + "near_ms", near_ms)
	perf(tag + "near_frames", near_frames)
	var near_over_50: int = 0
	for index: int in range(maxi(0, near_frames)):
		near_over_50 += 1 if frames[index] > 50.0 else 0
	perf(tag + "near_frames_over_50", near_over_50)
	perf(tag + "frames", frames.size())
	perf(tag + "frames_sum_ms", total)
	perf(tag + "frames_over_50", over_50)
	perf(tag + "frames_over_100", over_100)
	spread(tag + "frame_ms", frames)
	var first: PackedStringArray = []
	for index: int in range(mini(12, frames.size())):
		first.append("%.1f" % frames[index])
	perf(tag + "first_frames", ",".join(first))
	perf(tag + "built", int(window.get("created_count")) - built_before)
	ground_meter(window, tag)
	var counted_after: Dictionary = ground_counters(window)
	perf(tag + "mask_frame_most_ms", int(((terrain_node as Node).get("stats") as Dictionary).get("mask_frame_most_us", 0)) / 1000.0 if framed else "n/a")
	for key: String in counted_after:
		var name: String = key.replace("_us", "_ms")
		if counted_after[key] == null or counted[key] == null:
			perf(tag + name, "n/a")
		elif key.ends_with("_us"):
			perf(tag + name, (int(counted_after[key]) - int(counted[key])) / 1000.0)
		else:
			perf(tag + name, int(counted_after[key]) - int(counted[key]))
	# Where the mask was worked out whole in the leg, how long its rooms and its footprints took, the last time.
	var builds_before: Variant = counted["mask_builds"]
	var builds_after: Variant = counted_after["mask_builds"]
	if builds_before != null and builds_after != null and int(builds_after) > int(builds_before):
		var terrain_stats: Dictionary = (app.get("world_terrain") as Node).get("stats")
		for key: String in ["build_rooms_ms", "build_spaces_ms"]:
			perf(tag + key, terrain_stats.get(key, "n/a"))
	if drawn:
		spread(tag + "render_cpu_ms", render_cpu)
		spread(tag + "render_gpu_ms", render_gpu)
		var cache_after: Dictionary[String, int] = shader_cache()
		for key: String in cache_after:
			perf(tag + key + "_added", cache_after[key] - cache_before[key])

## The counters of what the land's ground was made again by, as they stand: WorldTerrain.stats (mask_builds,
## paint_offsets_calls, offsets_worked_out, mask_updates, base_us, mask_us) and MapHorizon.level0_builds; null for one a
## commit has not got.
func ground_counters(window: Node) -> Dictionary:
	var result: Dictionary = {}
	var terrain: Variant = app.get("world_terrain")
	var counting: bool = terrain is Node and (terrain as Node).has_method("count")
	var stats: Dictionary = (terrain as Node).get("stats") if counting else {}
	for key: String in ["mask_builds", "paint_offsets_calls", "offsets_worked_out", "mask_updates", "base_us", "mask_us"]:
		result[key] = int(stats.get(key, 0)) if counting else null
	# The base worked out on a worker and taken up (step 7): asked for, taken up, let wait while the one kept is drawn.
	var worked: bool = counting and (terrain as Node).has_method("request_base")
	for key: String in ["base_jobs", "base_takeups", "base_deferred", "base_waits"]:
		result[key] = int(stats.get(key, 0)) if worked else null
	# The rooms seen from the eyes kept apart from the world mask (WorldTerrain.update_sight();
	# docs/current/world-streaming.md, "Level 0 residency"); before it they were laid into the world mask, and counted in mask_updates.
	var sight: bool = counting and (terrain as Node).has_method("update_sight")
	for key: String in ["sight_updates", "sight_us"]:
		result[key] = int(stats.get(key, 0)) if sight else null
	# The textures kept and the mask's mipmaps worked out on a worker (WorldTerrain.request_mipmaps();
	# docs/current/world-streaming.md, "Level 0 residency"): what an update hands over and makes, and the time it takes on the main thread and on
	# the workers.
	var resident: bool = counting and (terrain as Node).has_method("request_mipmaps")
	for key: String in ["upload_us", "mip_jobs", "mip_whole_jobs", "mip_us", "mask_uploads", "takeup_us", "grounds_uploads",
			"grounds_whole", "images_made", "textures_made"]:
		result[key] = int(stats.get(key, 0)) if resident else null
	var horizon: Variant = window.get("horizon")
	result["level0_builds"] = (horizon as Node).get("level0_builds") if horizon is Node else null
	return result

## --reveal=<id>[,<id>...]: Discovery mode on with every room of the map known but those (a profile's knowledge made
## here, nothing saved), the mode switched on as a leg (toggle_on_), each of those rooms then entered for the first
## time -- discovered as a live visit discovers it (DiscoveryPolicy.visit(), MapExplorer.queue_discovery_refresh()),
## the body left where it stands -- one leg each (reveal1_, ...), and the mode switched off again (toggle_off_).
func discovery_legs(reveals: PackedStringArray, window: Node, catalogue: MapCatalogue) -> void:
	var knowledge: Variant = app.get("knowledge")
	if not knowledge is Node or app.get("discovery") == null:
		perf("discovery_known", "n/a")
		return
	var hidden: Dictionary[String, bool] = {}
	for id: String in reveals:
		hidden[id.trim_prefix("local:")] = true
	var rooms: Dictionary = {}
	for id: String in catalogue.rooms:
		if not hidden.has(id):
			rooms[id] = {"src": "live"}
	var data: Dictionary = (knowledge as Node).get("data")
	data["rooms"] = rooms
	perf("discovery_known", rooms.size())
	# What reading that knowledge costs the switch, on a policy of its own (DiscoveryPolicy.configure()).
	var reading: int = Time.get_ticks_usec()
	DiscoveryPolicy.new().configure(catalogue, data, true)
	perf("discovery_configure_ms", ms_since(reading))
	await leg("toggle_on_", "", window, catalogue, func() -> bool:
		(app.get("profile") as Dictionary)["mode"] = "explorer"
		defer_base()
		app.discovery.refresh_discovery(true)
		return true)
	var look: String = HeadlessWorld.argument("look", "").trim_prefix("local:")
	if not look.is_empty():
		await look_legs(look, window, catalogue)
	for index: int in range(reveals.size()):
		var id: String = reveals[index].trim_prefix("local:")
		await leg("reveal%d_" % (index + 1), id, window, catalogue, func() -> bool:
			if not catalogue.rooms.has(id) or not catalogue.discovery.visit(id):
				return false
			var ids: Array[String] = [id]
			app.discovery.queue_discovery_refresh(ids)
			return true)
	await leg("toggle_off_", "", window, catalogue, func() -> bool:
		(app.get("profile") as Dictionary)["mode"] = "cartographer"
		defer_base()
		app.discovery.refresh_discovery(true)
		return true)

## As MapExplorer.toggle_discovery() says before it switches the mode (docs/current/world-streaming.md, "Level 0 residency"): the
## land's base for the other mode may come from a worker while the one kept stays drawn.
func defer_base() -> void:
	var terrain: Variant = app.get("world_terrain")
	if terrain is Node and (terrain as Node).has_method("defer_base"):
		(terrain as Node).call("defer_base")

## --look=<id>, with Discovery mode on (discovery_legs()): the body put in room <id> (look_at_) and taken for MUME's
## (MapExplorer.body_confirmed, as a position from MMapper sets it), then twice the view turned into the character's
## eyes (look_on1_), turned a quarter round in them (look_turn1_) and back to the map (look_off1_). The rooms the eyes
## see that were not entered (DiscoveryPolicy.look(), <tag>seen) come with the eyes and go with them; the land gives
## way to them. Each leg counts what the land's ground was made again by, as every leg does.
func look_legs(look: String, window: Node, catalogue: MapCatalogue) -> void:
	if not catalogue.rooms.has(look) or app.camera_controller == null:
		perf("look_at_target", "n/a")
		return
	await leg("look_at_", look, window, catalogue)
	app.body_view.confirm_body(true)
	for index: int in range(2):
		var tag: String = "look_%s%d_"
		await leg(tag % ["on", index + 1], "", window, catalogue, func() -> bool:
			app.camera_controller.set_first_person(true)
			return bool(app.get("first_person")))
		perf(tag % ["on", index + 1] + "seen", catalogue.discovery.seen.size())
		await leg(tag % ["turn", index + 1], "", window, catalogue, func() -> bool:
			var eyes: Variant = app.get("fps")
			if not eyes is Object:
				return false
			(eyes as Object).set("yaw", float((eyes as Object).get("yaw")) + PI * 0.5)
			(eyes as Object).call("orient")
			return true)
		await leg(tag % ["off", index + 1], "", window, catalogue, func() -> bool:
			app.camera_controller.set_first_person(false)
			return not bool(app.get("first_person")))
		perf(tag % ["off", index + 1] + "seen", catalogue.discovery.seen.size())

## What the renderer has compiled and kept in user://: the files and folders under shader_cache (a folder per
## shader, its variants' folders and files under it, on either renderer) and Vulkan's pipeline cache files
## (vulkan/pipelines.*, one per GPU) with their size. The pipeline cache is written in chunks
## (rendering/rendering_device/pipeline_cache/save_chunk_size_mb) and at exit, so a run's pipelines may show only
## in the next run's cache_start_*.
func shader_cache() -> Dictionary[String, int]:
	var counts: Dictionary[String, int] = {"shader_files": 0, "shader_folders": 0, "pipeline_files": 0, "pipeline_kb": 0}
	var folders: Array[String] = [OS.get_user_data_dir() + "/shader_cache"]
	if not DirAccess.dir_exists_absolute(folders[0]):
		folders.clear()
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		counts["shader_files"] += DirAccess.get_files_at(folder).size()
		for sub: String in DirAccess.get_directories_at(folder):
			counts["shader_folders"] += 1
			folders.append(folder + "/" + sub)
	var vulkan: String = OS.get_user_data_dir() + "/vulkan"
	if DirAccess.dir_exists_absolute(vulkan):
		for file: String in DirAccess.get_files_at(vulkan):
			if not file.begins_with("pipelines."):
				continue
			counts["pipeline_files"] += 1
			var opened: FileAccess = FileAccess.open(vulkan + "/" + file, FileAccess.READ)
			if opened != null:
				counts["pipeline_kb"] += roundi(opened.get_length() / 1024.0)
	return counts

## The renderer's caches as they stand (shader_cache()), one `PERF <tag><key>` line each.
func cache_report(tag: String) -> void:
	var counts: Dictionary[String, int] = shader_cache()
	for key: String in counts:
		perf(tag + key, counts[key])

## A room of the world on the start's storey with a way up or down to a room of the world on another, and that
## room, found by the exits from `start` nearest first: [foot, head], or [] where none is within 4,000 rooms.
func storey_pair(catalogue: MapCatalogue, start: String) -> Array:
	var layout: MapLayout = catalogue.layout
	if not layout.has_method("storey_of") or not catalogue.rooms.has(start):
		return []
	var level: int = layout.storey_of(start)
	var queue: Array[String] = [start]
	var seen: Dictionary[String, bool] = {start: true}
	var head: int = 0
	while head < queue.size() and head < 4000:
		var here: String = queue[head]
		head += 1
		for direction: String in DIRECTIONS:
			for there: String in ExitRule.of_room(catalogue.rooms, here, direction):
				if seen.has(there) or not catalogue.rooms.has(there) or not catalogue.mapped(there) \
						or MapPresentation.is_deathtrap(catalogue, there) or layout.frame_of(there) != MapLayout.WORLD:
					continue
				if direction in ["up", "down"] and layout.storey_of(here) == level and layout.storey_of(there) != level:
					return [here, there]
				seen[there] = true
				if layout.storey_of(there) == level:
					queue.append(there)
	return []

## Runs the window's streaming (MapWindow._process()) once a frame until nothing waits to be built or
## freed, or `most` frames: the work of the streaming alone, the frames it took and the wall time.
func stream(window: Node, most: int, per_frame: Array[float] = [], frame_times: Array[float] = []) -> Dictionary:
	var work: float = 0.0
	var frames: int = 0
	var wall: int = Time.get_ticks_usec()
	while frames < most and (not (window.get("pending") as Array).is_empty() or not (window.get("retiring") as Array).is_empty()):
		var frame_started: int = Time.get_ticks_usec()
		var at: int = Time.get_ticks_usec()
		window.call("_process", 0.016)
		var spent: float = ms_since(at)
		work += spent
		per_frame.append(spent)
		frames += 1
		await process_frame
		frame_times.append(ms_since(frame_started))
		distant_check(window)
	return {"work": work, "frames": frames, "wall": ms_since(wall)}

## Walks `steps` real exits from the room the game stands in, and times each step and its streaming.
func walk(catalogue: MapCatalogue, window: Node, steps: int) -> void:
	var visits: Dictionary[String, int] = {}
	var here: String = str(app.get("body_view").current)
	visits[here] = 1
	var heading: String = ""
	var step_ms: Array[float] = []
	var stream_frame_ms: Array[float] = []
	var stream_step_ms: Array[float] = []
	var frame_ms: Array[float] = []
	var stream_frames: Array[float] = []
	var built_before: int = int(window.get("created_count"))
	var stream_work: float = 0.0
	var walked: int = 0
	var slow: int = 0
	var storeys: Dictionary[int, bool] = {}
	for step: int in range(steps):
		var next: Array = choose(catalogue, here, heading, visits)
		if next.is_empty():
			break
		var target: String = next[1]
		var at: int = Time.get_ticks_usec()
		var moved: bool = bool(app.navigator.request_room(target))
		var spent: float = ms_since(at)
		if not moved:
			visits[target] = 99
			continue
		step_ms.append(spent)
		if spent > 50.0:
			slow += 1
		heading = next[0]
		here = target
		visits[here] = int(visits.get(here, 0)) + 1
		storeys[catalogue.coordinate(here).z] = true
		var frames_this: Array[float] = []
		var streamed: Dictionary = await stream(window, 600, frames_this, frame_ms)
		stream_frame_ms.append_array(frames_this)
		stream_step_ms.append(streamed["work"])
		stream_frames.append(float(streamed["frames"]))
		stream_work += streamed["work"]
		walked += 1
	perf("walk_steps", walked)
	perf("walk_end_room", here)
	perf("walk_storeys", storeys.size())
	perf("walk_slow_steps", slow)
	spread("step_ms", step_ms)
	spread("stream_step_ms", stream_step_ms)
	spread("stream_frame_ms", stream_frame_ms)
	spread("stream_frames", stream_frames)
	spread("walk_frame_ms", frame_ms)
	var built: int = int(window.get("created_count")) - built_before
	perf("walk_built", built)
	perf("walk_build_avg_ms", stream_work / maxf(1.0, built))

## The next exit to take from `here`: to a room walked least, and of those straight on where it can.
func choose(catalogue: MapCatalogue, here: String, heading: String, visits: Dictionary[String, int]) -> Array:
	var best: Array = []
	var best_score: int = 1 << 30
	for direction: String in DIRECTIONS:
		for target: String in ExitRule.of_room(catalogue.rooms, here, direction):
			if not catalogue.mapped(target) or MapPresentation.is_deathtrap(catalogue, target):
				continue
			var score: int = int(visits.get(target, 0)) * 10 + (0 if direction == heading else 1) + (2 if direction in ["up", "down"] else 0)
			if score < best_score:
				best_score = score
				best = [direction, target]
	return best

## What the window holds and what the whole scene draws: rooms, nodes, MeshInstances and visible surfaces.
func count(window: Node, scene: Node, tag: String = "") -> void:
	var views: Variant = window.get("views")
	perf("window_rooms" + tag, (views as Dictionary).size() if views is Dictionary else "n/a")
	var in_window: Dictionary = census(window)
	perf("window_nodes" + tag, in_window["nodes"])
	perf("window_meshes" + tag, in_window["meshes"])
	perf("window_surfaces" + tag, in_window["surfaces"])
	perf("window_materials" + tag, in_window["materials"])
	var surround: Variant = window.get("surround")
	if surround is Node:
		var around: Dictionary = census(surround)
		perf("surround_nodes" + tag, around["nodes"])
		perf("surround_surfaces" + tag, around["surfaces"])
		# Faces of every mesh under it (the rock, the ground; since 1.16's second pass the body is a Node3D
		# holding them, before that one MeshInstance3D), and how many of its geometry nodes cast a shadow.
		var faces: int = 0
		var casters: int = 0
		var cover_faces: int = 0
		var stack: Array[Node] = [surround]
		while not stack.is_empty():
			var at: Node = stack.pop_back()
			stack.append_array(at.get_children())
			if at is GeometryInstance3D and (at as GeometryInstance3D).is_visible_in_tree():
				if (at as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					casters += 1
			if at is MultiMeshInstance3D and (at as MultiMeshInstance3D).multimesh != null and (at as MultiMeshInstance3D).is_visible_in_tree():
				var multi: MultiMesh = (at as MultiMeshInstance3D).multimesh
				if multi.mesh != null:
					var each: int = 0
					for k: int in range(multi.mesh.get_surface_count()):
						var arrays: Array = multi.mesh.surface_get_arrays(k)
						var indices: Variant = arrays[Mesh.ARRAY_INDEX]
						each += (indices as PackedInt32Array).size() / 3 if indices is PackedInt32Array and not (indices as PackedInt32Array).is_empty() \
							else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
					cover_faces += each * (multi.instance_count if multi.visible_instance_count < 0 else multi.visible_instance_count)
			if at is MeshInstance3D and (at as MeshInstance3D).mesh != null and (at as MeshInstance3D).is_visible_in_tree():
				var mesh: Mesh = (at as MeshInstance3D).mesh
				for k: int in range(mesh.get_surface_count()):
					faces += mesh.surface_get_array_index_len(k) / 3 if mesh.surface_get_array_index_len(k) > 0 \
						else mesh.surface_get_array_len(k) / 3
		perf("surround_faces" + tag, faces)
		perf("surround_shadow_casters" + tag, casters)
		perf("surround_cover_faces" + tag, cover_faces)
		perf("surround_build" + tag, str(surround.get("stats")).replace(" ", ""))
	else:
		perf("surround_nodes" + tag, "n/a")
		perf("surround_surfaces" + tag, "n/a")
		perf("surround_faces" + tag, "n/a")
	var horizon: Variant = window.get("horizon")
	if horizon is Node:
		perf("horizon_surfaces" + tag, census(horizon)["surfaces"])
	var everything: Dictionary = census(scene)
	perf("scene_nodes" + tag, everything["nodes"])
	perf("scene_meshes" + tag, everything["meshes"])
	perf("scene_surfaces" + tag, everything["surfaces"])

## Nodes under `node`, its MeshInstance3Ds and MultiMeshInstance3Ds, and the surfaces of those visible.
func census(node: Node) -> Dictionary:
	var nodes: int = 0
	var meshes: int = 0
	var surfaces: int = 0
	var materials: Dictionary[RID, bool] = {}
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var at: Node = stack.pop_back()
		nodes += 1
		if at is MeshInstance3D:
			meshes += 1
			var mesh: Mesh = (at as MeshInstance3D).mesh
			if mesh != null and (at as MeshInstance3D).is_visible_in_tree():
				surfaces += mesh.get_surface_count()
				var instance := at as MeshInstance3D
				for k: int in range(mesh.get_surface_count()):
					var used: Material = instance.material_override
					if used == null:
						used = instance.get_active_material(k)
					if used != null:
						materials[used.get_rid()] = true
		elif at is MultiMeshInstance3D:
			meshes += 1
			var multi: MultiMesh = (at as MultiMeshInstance3D).multimesh
			if multi != null and multi.mesh != null and multi.visible_instance_count != 0 and (at as MultiMeshInstance3D).is_visible_in_tree():
				surfaces += multi.mesh.get_surface_count()
		for child: Node in at.get_children():
			stack.append(child)
	return {"nodes": nodes, "meshes": meshes, "surfaces": surfaces, "materials": materials.size()}

## What an instrumented build (a throwaway copy with Time.get_ticks_usec() round chosen calls, FIX.2) left
## in Engine meta since the last call: "pf_<key>" in microseconds and "pn_<key>" calls, printed as
## `PERF prof_<phase><key>_ms` and `_n`, then cleared. Prints nothing on a build that is not instrumented.
func profile(phase: String) -> void:
	for key: StringName in Engine.get_meta_list():
		var name: String = str(key)
		if name.begins_with("pf_"):
			if not phase.is_empty():
				perf("prof_%s%s_ms" % [phase, name.trim_prefix("pf_")], int(Engine.get_meta(key)) / 1000.0)
			Engine.remove_meta(key)
		elif name.begins_with("pn_"):
			if not phase.is_empty():
				perf("prof_%s%s_n" % [phase, name.trim_prefix("pn_")], int(Engine.get_meta(key)))
			Engine.remove_meta(key)

## With a renderer (an off-screen run under xvfb-run, never on the user's screen), 90 frames of the view as
## it stands: the frame's wall time, the renderer's measured CPU and GPU time, and the draw calls and primitives.
## `PERF render_*=n/a` headless, where nothing is drawn.
func rendered(tag: String) -> void:
	if DisplayServer.get_name() == "headless":
		perf("render_%sframe_ms_median" % tag, "n/a")
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var viewport: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	for frame: int in range(20):
		await process_frame
	var wall: Array[float] = []
	var cpu: Array[float] = []
	var gpu: Array[float] = []
	var draws: Array[float] = []
	var primitives: Array[float] = []
	for frame: int in range(90):
		var at: int = Time.get_ticks_usec()
		await process_frame
		wall.append(ms_since(at))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport) + RenderingServer.get_frame_setup_time_cpu())
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		draws.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		primitives.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
	spread("render_%sframe_ms" % tag, wall)
	spread("render_%scpu_ms" % tag, cpu)
	spread("render_%sgpu_ms" % tag, gpu)
	spread("render_%sdraws" % tag, draws)
	spread("render_%sprimitives" % tag, primitives)
	Engine.max_fps = int(HeadlessWorld.argument("fps", "0"))
