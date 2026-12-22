extends SceneTree

# The long frames near the bigger places (archive: tasks/igpu-rerun/TASK.md (git tag docs-archive-2026-10-21), "followups: the long frames, 2026-10-02"): a
# walk up to each place, in, round it and out again, at a runner's pace and without waiting for the window to settle,
# with every frame timed and each frame over --frame-ms named by its owners (FrameBudget's attribution: the step and
# its parts, the window's fill, the spaces, the surround, the land, the crowd, the cache's evictions, what no owner
# claimed of each phase). It loads the map as the game does (MapExplorer.begin_load(), the shipped overlay layers
# alone, never data/world_overlay.json).
#
#   INDEMMA_ROOM_BUDGET_GB=0.5 ./run.sh --headless --script tools/long_frames_probe.gd -- --map=$(tools/store_paths.py map) \
#       [--places=bree,fornost,havens,moria,rivendell,weathertop] [--approach=25] [--inside=60] [--pace=8] \
#       [--frame-ms=50] [--live] [--discovery] [--crowd=0] [--rounds=1] [--limit=840] [--label=run] \
#       [--route=1877>101422>101423>101424,1906>1908>2346,1578>1577] [--start=local:117089] [--warm-up=on|off]
#       [--land-mesh=4|adaptive|2|1] [--gpu]
#
# Off screen, for the renderer's part too (never on the user's screen):
#
#   xvfb-run -a -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --rendering-method mobile --script tools/long_frames_probe.gd -- --map=...
#
# --route: rooms walked to in turn and back ("a>b>c", several separated by commas), in place of --places: the rooms
# of the ThinkPad's long frames of 2026-10-01 are the example above (into Anton's tower and up it, out of Waymeet,
# by Elostirion). INDEMMA_SHADER_KEEP=0 switches MaterialLibrary's keeping off, for the before and after.
# --start: the room the game opens in (Bree by default; "local:1578" is a wood by the White Towers, so that a town
# is a first sight). --places: names of the table below, or space ids. --approach: how many steps out in the world the walk starts.
# --inside: steps walked inside the place. --pace: frames between two steps (8 is a run at 30 frames a second: no
# step waits for the window). --live: the steps come as a session's would (MMapper.Map.Position after a Room.Info,
# through a link that sends nothing), so the body is confirmed, visits are live and the session's handlers run;
# --discovery: with --live, Discovery mode on for a character who has been nowhere, so every room walked is found;
# --crowd=N: with --live, N figures listed in every room entered (Room.Chars.Set), by names of the mob database.
# --digest=FILE: after the walk, one line a room the window holds of what was built in it (write_digest()), to compare
# two runs of the same walk room by room.
#
# One line a frame over --frame-ms:
#   FRAME label place leg step=<n> room=<id> frame=<engine frame> ms=<whole frame> work_ms mode
#       top=<owner ms, ...> nodes=<gained or lost> mem_mb=<static memory gained or lost> built=<rooms built in it>
#       freed=<nodes the cache freed in it> pending=<rooms waiting> readbacks=<GPU read backs made in it (GpuReadback:
#       each one waits for the GPU; their time is the owner gpu.readback)> copies=<meshes copied (GpuReadback.copy())>
#       copy_reads=<surfaces those copies read back from the GPU> gpu_new_mb=<GPU buffer and texture memory made since the
#       frame before (GpuReadback.gpu_bytes(); frees subtract)> dressing_mb kit_mb=<of it under room.dressing, kit.mesh>
# One line UPLOAD a frame (long or not) that made over 4 MB of GPU memory, or over 1 MB in room.dressing: what made it.
# One line a place:
#   PLACE label place rooms=<the space's> steps frames ms_median ms_p99 ms_worst over50 over250 over1000 built
#       woken evicted=<entries> freed=<nodes> freed_most=<nodes in one frame> built_most=<rooms in one frame>
#       cache=<entries>/<rooms held>+<reserved> of <budget> static_mb rss_mb work_worst=<the longest process step>
#       work_blocked_worst=<the most the main thread slept in one> pipelines=<the renderer was asked to compile>
#       asked=<those a frame may wait for: by a mesh, a surface, a draw> at_draw=<those no surface had asked for before
#       it was drawn> new_kinds=<kinds of surface drawn but not held (ShaderWarmup.unheld), all met under --warm-record>
#       resources=<gained or lost> see_through_copies=<made with INDEMMA_SHADER_KEEP=0> twins kept pinned
#       worst=<the worst frame's top owners>
# START after the load: the start-up monitor's times and worst frame and what the shader warm-up did (--warm-up=on|off);
# and SUMMARY for the run (readbacks= and readback_frames= the walk's GPU read backs and the frames with any,
# readbacks_all= since the start; panel= the room panel's step.panel with its parts on every frame that had it:
# frames/median/p90/max/sum ms; copies=, copy_reads=, copy_frames= the walk's mesh copies, copies_all= since the start;
# sources=, source_frames=, source_ms= what the walk read from imported files or from what run-time meshes were made from
# instead of the GPU (ImportedSource, GpuReadback.made()),
# sources_all= since the start;
# uploads= <the largest frame's new GPU MB>/<frames over 4 MB>/<the largest frame's room.dressing MB>/<room.dressing MB
# over the walk>). INDEMMA_READBACK_LOG=1 also prints each read back, each copy read back, and a DRESS line a room
# dressed (its ms, GPU MB made, copies). KITLOAD: the walk's frames that read a kit's file on the main thread (kit.load):
# frames=<with any> over50=<with 50 ms or more of it> worst_ms sum_ms reads=<KitLoad.counts() since the start: how
# its reads came: real, stand_ins, swapped, pending, late_ms>. Exit 0 always: a probe, not a test (tests/long_frames_smoke.gd holds the bounds).
#
# Headless Godot draws nothing: the times are the scripts' alone.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]
const QUIET_FRAMES: int = 30
## The places by name: the space's id.
const PLACES: Dictionary = {
	"bree": "patch:mume:15286448",
	"fornost": "patch:mume:1685212",
	"havens": "patch:mume:10231973",
	"moria": "patch:mume:1399634",
	"rivendell": "patch:mume:10085070",
	"weathertop": "patch:mume:16715582",
}

## A room of each town, which finds its space where the id above went stale (tests/long_frames_smoke.gd's rooms).
const PLACE_ROOMS: Dictionary = {"bree": "mume:5449420", "fornost": "mume:2205711", "moria": "mume:14605767"}

var app: MapExplorer
var link: MumeLink
var label: String = "run"
var live: bool = false
var crowd: int = 0
var pace: int = 8
var frame_ms: float = 50.0
var mob_names: Array[String] = []
var _char_id: int = 1000
## Every frame's time of the place being walked, and its counters.
var times: PackedFloat64Array = []
var stats: Dictionary = {}
var all_times: PackedFloat64Array = []
## Every frame's window fill (the budget's "fill" owner, forced included), and the owners noted inside the fill summed
## over the run (fill.*, kit.load): the fill-stalls measure (2026-10-11).
var all_fill: PackedFloat64Array = []
var fill_parts: Dictionary = {}
var worst_all: Dictionary = {}
## GPU read backs (GpuReadback.count(), meshes' surfaces and pictures together, FEAT.154): the count at the last frame,
## those made in the walk's frames, and the frames that made any (each one waited for the GPU).
var _readbacks_seen: int = -1
var _readbacks_walk: int = 0
var _readback_frames: int = 0
## The upload ledger (GpuReadback.copy(), gpu_bytes(), charged()): what each frame made on the GPU.
var _copies_seen: Array[int] = [-1, 0]
## What was read from imported files instead of the GPU (GpuReadback "sources", "source_images", "source_copies"):
## the count at the last frame; in the walk: the reads, the frames with any, their time (usec, "readback.source").
var _sources_seen: int = -1
var _sources_walk: Array[int] = [0, 0, 0]
var _copies_walk: Array[int] = [0, 0, 0]
## The kits' files read on the main thread in the walk (kit.load, NatureKit/CaveKit/TownKit through KitLoad): the frames
## with any, those with 50 ms or more of it, its worst frame and its sum (usec).
var _kit_load_walk: Array[int] = [0, 0, 0, 0]
## When the walk's first frame was timed (msec): KitLoad's slow reads since then are the walk's.
var _walk_msec: int = -1
var _gpu_seen: int = -1
var _charged_seen: Dictionary = {}
var gpu_new: PackedFloat64Array = []
var dressing_new: PackedFloat64Array = []
## The room panel's time on every frame that updated it (step.panel with its parts, FEAT.154), every frame, not only long ones.
var panel_times: PackedFloat64Array = []
## How many times each room was built, and the frame it was last wanted from without a gap (for `rebuilt`).
var _seen_created: int = 0
var _seen_freed: int = 0

func _initialize() -> void:
	call_deferred("run")

## The most the process has held (VmHWM), in megabytes (ProcessMemory, the one reader).
func peak_mb() -> float:
	return float(ProcessMemory.read()["peak_mb"])

func rss_mb() -> float:
	return float(ProcessMemory.read()["rss_mb"])

## Loads the map as the game does, opening in the room `start`, lets the start settle and prints ENV and START
## (tools/perf_tour.gd too). False where the map did not load (the tree is quitting).
## When the map's load began (usec), for LOADED.
var started: int = 0

func load_world(start: String) -> bool:
	label = HeadlessWorld.argument("label", "run")
	live = HeadlessWorld.flag("live")
	crowd = int(HeadlessWorld.argument("crowd", "0"))
	pace = maxi(1, int(HeadlessWorld.argument("pace", "8")))
	frame_ms = float(HeadlessWorld.argument("frame-ms", "50"))
	gpu_lines = HeadlessWorld.flag("gpu")
	if gpu_lines:
		RenderingServer.viewport_set_measure_render_time(get_root().get_viewport_rid(), true)
	# --land-mesh=4|adaptive|2|1: ring 0's cut (Graphics > Land mesh) for the walk; the setting stored otherwise.
	if not HeadlessWorld.argument("land-mesh", "").is_empty():
		ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.LAND_MESH_KEY], HeadlessWorld.argument("land-mesh", ""))
	OS.low_processor_usage_mode_sleep_usec = 0
	Engine.max_fps = int(HeadlessWorld.argument("fps", "0"))
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	print("ENV label=%s display=%s method=%s adapter=%s load=%s live=%s discovery=%s crowd=%d pace=%d budget_gb=%s" % [label,
		DisplayServer.get_name(), RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name().replace(" ", "_"), HeadlessWorld.load_average(), str(live), str(HeadlessWorld.flag("discovery")), crowd, pace,
		OS.get_environment(MemoryBudget.CEILING_ENV)])
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return false
	root.size = Vector2i(1280, 800)
	app = HeadlessWorld.open_world(self, "long_frames_probe")
	if app == null:
		return false
	app.auto_load = false
	app.persist_settings = false
	if live:
		app.link.free()
		link = OfflineLink.new()
		app.link = link
	root.add_child(app)
	current_scene = app
	await process_frame
	if live:
		app.profile = {"name": "Prober", "slug": "long-frames-probe",
			"mode": "explorer" if HeadlessWorld.flag("discovery") else "cartographer"}
		app.vitals.character = "Prober"
	app.initial_reference = start
	started = Time.get_ticks_usec()
	app.startup_watch.begin_load(map_path, "")
	while app.loading:
		await process_frame
	if app.catalogue == null:
		push_error("long_frames_probe: the map did not load: " + app.contexts.ui.notice())
		quit(1)
		return false
	if not HeadlessWorld.require_land(app, "long_frames_probe"):
		quit(1)
		return false
	if live:
		link.session_state_changed.emit({"upstream": "connected", "role": "driving", "echo": true})
	await HeadlessWorld.settle_quiet(self, app, 3000)
	# The start itself, as the start-up monitor counted it (its `settled` line), and what the shader warm-up did.
	var waited: int = 0
	while app.startup.is_active() and waited < 3000:
		await process_frame
		waited += 1
	var shot: Dictionary = app.startup.snapshot()
	var warmup: ShaderWarmup = app.startup_watch.warmup
	print("START label=%s loading_ms=%d settled_ms=%d worst_frame_ms=%.0f frames_over_100ms=%d pipelines=%d warm_up=%s kinds=%d/%d skipped=%d set_ms=%d view_held_ms=%d cold=%s warm_worst_frame_ms=%.0f warm_script_ms=%.1f" % [
		label, int(shot["loaded_ms"]), int(shot["settled_ms"]), float(shot["worst_ms"]), int(shot["slow_frames"]), pipelines(),
		"on" if warmup.begun else "off", warmup.shown, warmup.total, warmup.skipped, warmup.set_ms, warmup.held_ms, str(warmup.cold),
		warmup.worst_frame_ms, warmup.worst_script_usec / 1000.0])
	return true

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "840"))
	create_timer(limit).timeout.connect(func() -> void:
		push_error("long_frames_probe: out of time after %.0f s" % limit)
		summary()
		quit(2))
	if not await load_world(HeadlessWorld.argument("start", "local:117089")):
		return
	for name: String in app.mob_db.mobs:
		mob_names.append(name)
	if mob_names.is_empty():
		mob_names = ["a hobbit", "a dwarven guard", "a brown horse", "an orc", "a wolf", "a ranger", "a crow", "a guard"]
	# --phases: each room's build timed by phase (RoomPhases), summed in FILLSTATS.
	if HeadlessWorld.flag("phases"):
		app.window.room_phases = RoomPhases.new()
	# --clock: BuildClock's finer laps of the sides and the data accessors, the dearest printed in CLOCK.
	if HeadlessWorld.flag("clock"):
		BuildClock.clear()
		BuildClock.on = true
	print("LOADED label=%s ms=%.0f rooms=%d cache=%s static_mb=%.0f rss_mb=%.0f peak_mb=%.0f vram_mb=%.0f mobs=%d" % [label, (Time.get_ticks_usec() - started) / 1000.0,
		app.window.views.size(), cache_words(), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, rss_mb(), peak_mb(),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, mob_names.size()])
	if HeadlessWorld.flag("warm-record") or HeadlessWorld.flag("fx"):
		await play_effects()
	var rounds: int = int(HeadlessWorld.argument("rounds", "1"))
	var routes: PackedStringArray = HeadlessWorld.argument("route", "").split(",", false)
	for round: int in range(rounds):
		for route: String in routes:
			await walk_route(route, round + 1)
		for place: String in HeadlessWorld.argument("places", "" if not routes.is_empty() else "bree,fornost,havens,moria,rivendell,weathertop").split(",", false):
			await visit(place, round + 1)
	summary()
	if not HeadlessWorld.argument("digest", "").is_empty():
		await HeadlessWorld.settle_quiet(self, app, 3000)
		write_digest(HeadlessWorld.argument("digest", ""))
	quit(0)

func play_effects() -> void:
	if app.combat == null or app.combat.actor == null:
		print("FX label=%s no figure to play the effects on" % label)
		return
	app.combat.fx.play_every(app.combat.actor)
	for index: int in range(90):
		await process_frame
	print("FX label=%s played=%s" % [label, app.combat.fx.played])

## --digest=FILE: each room the window holds at the end, one line "<id> <hash> <nodes>" of everything built in it (each
## node's class, place in the room's tree, transform to the room, mesh bounds, a MultiMesh's instances, rounded to a
## millimetre), so that two runs of the same walk can be compared room by room (a memo or a preload must build the same).
func write_digest(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("long_frames_probe: cannot write " + path)
		return
	# Its nodes' own lines beside it (FILE.lines), to see what differs in a room whose hash does.
	var every := FileAccess.open(path + ".lines", FileAccess.WRITE)
	var ids: Array = app.window.views.keys()
	ids.sort()
	for id: Variant in ids:
		var view: Node3D = app.window.views[id] as Node3D
		if view == null or not is_instance_valid(view):
			continue
		var lines := PackedStringArray()
		digest_node(view, view, "", lines)
		for batch: DrawnBatch in (view as MapRoomView).dressing.batches:
			var poses := PackedStringArray()
			for pose: Transform3D in batch.poses():
				poses.append(rounded_transform(pose))
			lines.append("%s n=%d %s %s" % [batch.label, batch.count(), rounded_aabb(batch.mesh.get_aabb()) if batch.mesh != null else "-",
				"|".join(poses).sha256_text().substr(0, 12)])
		file.store_line("%s %s %d" % [str(id), "\n".join(lines).sha256_text().substr(0, 16), lines.size()])
		if every != null:
			for line: String in lines:
				every.store_line("%s %s" % [str(id), line])
	file.close()
	if every != null:
		every.close()
	print("DIGEST label=%s rooms=%d file=%s" % [label, ids.size(), path])

func digest_node(room: Node3D, node: Node, at: String, lines: PackedStringArray) -> void:
	var words: String = at + " " + node.get_class()
	if node is Node3D:
		words += " " + rounded_transform((room.global_transform.affine_inverse() * (node as Node3D).global_transform)) \
			+ (" v" if (node as Node3D).visible else " h")
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		words += " " + rounded_aabb((node as MeshInstance3D).mesh.get_aabb())
	if node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
		var many: MultiMesh = (node as MultiMeshInstance3D).multimesh
		words += " n=%d" % many.instance_count
		if many.mesh != null:
			words += " " + rounded_aabb(many.mesh.get_aabb())
		var poses := PackedStringArray()
		for k: int in range(many.instance_count):
			poses.append(rounded_transform(many.get_instance_transform(k)))
		words += " " + "|".join(poses).sha256_text().substr(0, 12)
	lines.append(words)
	var index: int = 0
	for child: Node in node.get_children():
		digest_node(room, child, at + "/" + str(index), lines)
		index += 1

static func rounded_transform(t: Transform3D) -> String:
	var parts := PackedStringArray()
	for v: Vector3 in [t.basis.x, t.basis.y, t.basis.z, t.origin]:
		parts.append("%.3f,%.3f,%.3f" % [v.x, v.y, v.z])
	return ";".join(parts)

static func rounded_aabb(box: AABB) -> String:
	return "%.3f,%.3f,%.3f+%.3f,%.3f,%.3f" % [box.position.x, box.position.y, box.position.z, box.size.x, box.size.y, box.size.z]

## The pipelines the renderer has been asked to compile so far, of every kind (it counts what it starts, not what
## it finishes; 0 headless and on the Compatibility renderer).
func pipelines() -> int:
	var total: int = 0
	for kind: int in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		total += RenderingServer.get_rendering_info(kind)
	return total

func cache_words() -> String:
	var counters: Dictionary = app.window.cache.counters()
	return "%d/%d+%d of %d" % [int(counters["entries"]), int(counters["rooms_held"]), int(counters["reserved"]), int(counters["rooms_most"])]

## The way from one room to another through the map's exits, the rooms stepped to in turn.
func way_to(from: String, to: String) -> Array[String]:
	var catalogue: MapCatalogue = app.catalogue
	var came: Dictionary[String, String] = {from: ""}
	var queue: Array[String] = [from]
	var head: int = 0
	while head < queue.size() and not came.has(to):
		var here: String = queue[head]
		head += 1
		for direction: String in DIRECTIONS:
			for target: String in ExitRule.of_room(catalogue.rooms, here, direction):
				if not came.has(target) and not MapPresentation.is_deathtrap(catalogue, target):
					came[target] = here
					queue.append(target)
	var path: Array[String] = []
	if not came.has(to):
		return path
	var at: String = to
	while at != from:
		path.push_front(at)
		at = came[at]
	return path

## A room of the world `steps` steps from `anchor` by the map's exits (the furthest found where none is that far), and
## not through the place itself.
func far_room(anchor: String, steps: int, space: StringName) -> String:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var depth: Dictionary[String, int] = {anchor: 0}
	var queue: Array[String] = [anchor]
	var head: int = 0
	var best: String = anchor
	while head < queue.size():
		var here: String = queue[head]
		head += 1
		if depth[here] > depth[best]:
			best = here
		if depth[here] >= steps:
			return here
		for direction: String in ["north", "east", "south", "west"]:
			for target: String in ExitRule.of_room(catalogue.rooms, here, direction):
				if depth.has(target) or MapPresentation.is_deathtrap(catalogue, target) or layout.frame_of(target) != MapLayout.WORLD \
						or layout.space_of(target) == space or not here in way_targets(target):
					continue
				depth[target] = depth[here] + 1
				queue.append(target)
	return best

## The rooms a room's exits lead to.
func way_targets(id: String) -> Array[String]:
	var result: Array[String] = []
	for direction: String in DIRECTIONS:
		result.append_array(ExitRule.of_room(app.catalogue.rooms, id, direction))
	return result

## Up to the place, in, round it, out and away again.
func visit(place: String, round: int) -> void:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var space := StringName(str(PLACES.get(place, place)))
	var record: Dictionary = layout.space(space)
	if record.is_empty() and PLACE_ROOMS.has(place):
		space = HeadlessWorld.space_holding(catalogue, str(PLACE_ROOMS[place]))
		record = layout.space(space)
	if record.is_empty():
		print("PLACE %s %s: no such space" % [label, place])
		return
	var anchor: String = SpaceSchema.front_room(record)
	var entrance: String = SpaceSchema.front_into(record)
	var start: String = far_room(anchor, int(HeadlessWorld.argument("approach", "25")), space)
	var approach: Array[String] = way_to(start, anchor)
	# Put there by a relocation, the window let settle: the walk begins from a place at rest.
	await go(start, true)
	await HeadlessWorld.settle_quiet(self, app, 3000)
	begin_stats()
	for id: String in approach:
		await step(place, "approach", id)
	if app.body_view.body_room == anchor and not entrance.is_empty():
		await step(place, "enter", entrance)
		var visits: Dictionary[String, int] = {entrance: 1}
		for index: int in range(int(HeadlessWorld.argument("inside", "60"))):
			var next: String = choose_inside(app.body_view.body_room, visits, space)
			if next.is_empty():
				break
			visits[next] = int(visits.get(next, 0)) + 1
			await step(place, "inside", next)
		for id: String in way_to(app.body_view.body_room, entrance):
			await step(place, "back", id)
		await step(place, "leave", anchor)
	approach.reverse()
	for id: String in approach.slice(1, 1 + approach.size() / 2):
		await step(place, "away", id)
	for index: int in range(60):
		await frame(place, "after", "")
	end_stats(place, round, SpaceRead.members_of(layout, space).size())

func begin_stats() -> void:
	times = []
	stats = {"steps": 0, "over50": 0, "over250": 0, "over1000": 0, "worst": 0.0, "worst_top": "", "built0": app.window.created_count,
		"woken0": app.window.resting_pool.woken_count, "evicted0": app.window.cache.evicted, "freed0": app.window.cache.freed, "freed_most": 0,
		"built_most": 0, "pipelines0": pipelines(), "resources0": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"copies0": MaterialLibrary.copies(), "work_worst": 0.0, "work_blocked_worst": 0.0, "asked0": CompileWait.pipelines_asked(),
		"draw0": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW),
		"kinds0": new_kinds()}
	_seen_created = app.window.created_count
	_seen_freed = app.window.cache.freed

## The barrier sides the window holds now (FEAT.91 package 1): built against shown. A shared side is built by both rooms and
## one copy hidden (MapWindow.update_owners()); `sides_hidden` is the double build, `pieces_*` count the drawn nodes under the
## barrier sides' frames. `flips` are the owner changes update_owners() made since the last line, over `steps`.
var _flips0: int = 0
var _flips_barrier0: int = 0
var _flips_shown0: int = 0
var _updates0: int = 0
## The sides update_owners() freed and the rooms built again for a side freed that came to show (ARCH.15), since the last line.
var _freed0: int = 0
var _rebuilt0: int = 0

func new_kinds() -> int:
	var warmup: ShaderWarmup = app.startup_watch.warmup
	return warmup.unheld + warmup.met.size()

func barrier_census(place: String, steps: int) -> void:
	var sides: int = 0
	var shown_sides: int = 0
	var pieces: int = 0
	var shown_pieces: int = 0
	var multi: int = 0
	for view: MapRoomView in app.window.views.values():
		for side: int in range(view.wall_groups.size()):
			var group: Node3D = view.wall_groups[side]
			if not group.is_in_group(RoomBorders.BARRIER):
				continue
			var shown: bool = view.wall_shells[side].visible
			sides += 1
			shown_sides += int(shown)
			var stack: Array[Node] = [group]
			while not stack.is_empty():
				var node: Node = stack.pop_back()
				stack.append_array(node.get_children())
				if node is MultiMeshInstance3D:
					multi += 1
				if node is GeometryInstance3D:
					pieces += 1
					shown_pieces += int(shown)
	# The window's edge layer (EdgeLayer, FEAT.91 package 11): each closed edge's barrier once, shown while a claiming room shows.
	var edges: int = 0
	var shared: int = 0
	var layer: EdgeLayer = app.window.edges
	if layer != null:
		var counted: Dictionary = layer.counters(app.window.views)
		edges = int(counted["edges"])
		shared = int(counted["shared"])
		for node: Node in counted["nodes"]:
			var shown: bool = (node as Node3D).visible
			for child: Node in node.find_children("*", "GeometryInstance3D", true, false):
				pieces += 1
				shown_pieces += int(shown)
				multi += int(child is MultiMeshInstance3D)
	print("BARRIERS %s %s rooms=%d sides_built=%d sides_shown=%d sides_hidden=%d pieces_built=%d pieces_shown=%d pieces_hidden=%d multimeshes=%d edges=%d edges_shared=%d steps=%d owner_updates=%d flips=%d flips_shown=%d flips_barrier=%d sides_freed=%d rebuilt_for_sides=%d" % [
		label, place, app.window.views.size(), sides, shown_sides, sides - shown_sides, pieces, shown_pieces, pieces - shown_pieces, multi, edges, shared,
		steps, app.window.owner_updates - _updates0, app.window.owner_flips - _flips0, app.window.owner_flips_shown - _flips_shown0,
		app.window.owner_flips_barrier - _flips_barrier0, app.window.sides_freed - _freed0, app.window.rebuilt_for_sides - _rebuilt0])
	_freed0 = app.window.sides_freed
	_rebuilt0 = app.window.rebuilt_for_sides
	_updates0 = app.window.owner_updates
	_flips0 = app.window.owner_flips
	_flips_barrier0 = app.window.owner_flips_barrier
	_flips_shown0 = app.window.owner_flips_shown

func end_stats(place: String, round: int, rooms: int) -> void:
	var sorted: PackedFloat64Array = times.duplicate()
	sorted.sort()
	var counters: Dictionary = app.window.cache.counters()
	barrier_census(place, int(stats["steps"]))
	print("PLACE %s %s round=%d rooms=%d steps=%d frames=%d ms_median=%.1f ms_p99=%.1f ms_worst=%.1f over50=%d over250=%d over1000=%d built=%d woken=%d evicted=%d freed=%d freed_most=%d built_most=%d cache=%s static_mb=%.0f rss_mb=%.0f work_worst=%.1f work_blocked_worst=%.1f pipelines=+%d asked=+%d at_draw=+%d new_kinds=%d resources=%+d see_through_copies=%d twins=%d kept=%d pinned=%d worst=%s" % [
		label, place, round, rooms, int(stats["steps"]), sorted.size(),
		sorted[sorted.size() / 2] if not sorted.is_empty() else 0.0, sorted[int(sorted.size() * 0.99)] if not sorted.is_empty() else 0.0,
		float(stats["worst"]), int(stats["over50"]), int(stats["over250"]), int(stats["over1000"]),
		app.window.created_count - int(stats["built0"]), app.window.resting_pool.woken_count - int(stats["woken0"]),
		int(counters["evicted"]) - int(stats["evicted0"]), int(counters["freed"]) - int(stats["freed0"]), int(stats["freed_most"]),
		int(stats["built_most"]), cache_words(), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, rss_mb(),
		float(stats["work_worst"]), float(stats["work_blocked_worst"]), pipelines() - int(stats["pipelines0"]),
		CompileWait.pipelines_asked() - int(stats["asked0"]),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW) - int(stats["draw0"]),
		new_kinds() - int(stats["kinds0"]),
		int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)) - int(stats["resources0"]),
		MaterialLibrary.copies() - int(stats["copies0"]), MaterialLibrary.twins(), MaterialLibrary.kept(), MaterialLibrary.pinned(),
		str(stats["worst_top"])])
	all_times.append_array(times)

## A route of rooms: "a>b>c" walks from --approach steps before a to a, then to b and c by the map's exits, and back
## the same way.
func walk_route(route: String, round: int) -> void:
	var stops: PackedStringArray = []
	for token: String in route.split(">", false):
		# A map id, or an overlay key as the profile's knowledge has them ("mume:4394113", "local:101424").
		var stop: String = token if app.catalogue.rooms.has(token) else app.navigator.resolve_reference(token)
		if not app.catalogue.rooms.has(stop):
			print("PLACE %s: no room %s" % [label, token])
			return
		stops.append(stop)
	var name: String = "%s..%s(%d)" % [stops[0], stops[stops.size() - 1], stops.size()]
	route = name
	var approach: int = int(HeadlessWorld.argument("approach", "25"))
	# Not &"": a room of the world is of the space &"", so none would be stepped to.
	var start: String = far_room(stops[0], approach, &"-") if approach > 0 else stops[0]
	await go(start, true)
	await HeadlessWorld.settle_quiet(self, app, 3000)
	begin_stats()
	var path: Array[String] = way_to(start, stops[0])
	for index: int in range(1, stops.size()):
		path.append_array(way_to(stops[index - 1], stops[index]))
	for id: String in path:
		await step(route, "route", id)
	if not HeadlessWorld.flag("one-way"):
		path.reverse()
		for id: String in path.slice(1):
			await step(route, "back", id)
	for index: int in range(60):
		await frame(route, "after", "")
	end_stats(route, round, path.size())

## The next room of a walk inside the place: by an exit, in the place, the room walked least.
func choose_inside(here: String, visits: Dictionary[String, int], space: StringName) -> String:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var best: String = ""
	var least: int = 1 << 30
	for direction: String in DIRECTIONS:
		for target: String in ExitRule.of_room(catalogue.rooms, here, direction):
			if MapPresentation.is_deathtrap(catalogue, target) or not here in way_targets(target):
				continue
			# In the place, or in a space of it (a house of the town).
			var at: StringName = layout.space_of(target)
			if at != space and not SpaceRead.within(layout, at, space):
				continue
			var count: int = int(visits.get(target, 0))
			if count < least:
				least = count
				best = target
	return best

## Takes the body to a room: a session's position (after its Room.Info, with the room's crowd), or the explorer's own
## step.
func go(id: String, relocate: bool = false) -> void:
	if not live:
		app.navigator.request_room(id, relocate)
		return
	# As MumeLink's own frame would name it (its _process is the "session" scope).
	FrameBudget.begin(&"session")
	var server: String = str(app.catalogue.rooms[id].get("server_id", ""))
	if not server.is_empty():
		link.package_received.emit(Protocol.ROOM_INFO, {"id": int(server), "exits": {}})
	if crowd > 0:
		var list: Array = []
		for index: int in range(crowd):
			_char_id += 1
			list.append({"id": _char_id, "name": mob_names[(_char_id * 7919) % mob_names.size()], "type": "npc", "position": "standing"})
		link.package_received.emit(Protocol.ROOM_CHARS_SET, list)
	# The room by MUME's id alone (ADR 0169): a room the map gives none is a position that places no body.
	link.position_changed.emit({"serverId": int(server)} if not server.is_empty() else {"name": str(id)})
	FrameBudget.end()

func step(place: String, leg: String, id: String) -> void:
	stats["steps"] = int(stats["steps"]) + 1
	go(id)
	for index: int in range(pace):
		await frame(place, leg, id)
	land_inputs(id)

var _revision: int = -1
var _near_version: int = -1
func land_inputs(id: String) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(app.catalogue)
	if policy.enabled and policy.map_revision != _revision:
		_revision = policy.map_revision
		print("DISCOVERED %s room=%s cells=%s frame=%d" % [label, id, app.catalogue.layout.rect_of(id),
			Engine.get_frames_drawn()])
	var ground: GroundHeight = app.world_terrain.near_ground()
	if ground != null and NearWindow.of(ground).version != _near_version:
		_near_version = NearWindow.of(ground).version
		print("NEAR %s rect=%s frame=%d" % [label, NearWindow.of(ground).rect(), Engine.get_frames_drawn()])

## --gpu (FIX.580): one line LAND a frame, long or not: its whole time, the GPU's time of the main view
## (RenderingServer's measure), and how the land draws: hidden or shown, ring 0 live or from its bake (LandBake), the
## bake's variants' stage and how many chunks its coarsest level holds of its square.
var gpu_lines: bool = false
func land_line(place: String, leg: String, id: String, engine_frame: int, ms: float) -> void:
	var terrain: Node3D = app.world_terrain
	var bake: Node = terrain.land_bake
	var held: int = -1
	var warm: int = -1
	if bake != null:
		warm = int(bake.warm_stage)
		if not bake.levels.is_empty():
			held = (bake.levels[-1].held as Dictionary).size()
	var gpu: float = RenderingServer.viewport_get_measured_render_time_gpu(get_root().get_viewport_rid())
	print("LAND %s %s %s room=%s frame=%d ms=%.1f gpu_ms=%.1f land=%s warm=%d coarse_held=%d" % [label, place, leg,
		id, engine_frame, ms, gpu, "shown" if terrain.visible else "hidden", warm, held])

## One frame, timed; told where it was long.
func frame(place: String, leg: String, id: String) -> void:
	await process_frame
	# The frame just closed is the budget's last (it rolls at process_frame, before this resumes): its whole time,
	# the step taken at its start included.
	var last: Dictionary = app.window.budget.last_frame
	var ms: float = int(last.get("frame_usec", 0)) / 1000.0
	times.append(ms)
	if gpu_lines:
		land_line(place, leg, id, int(last.get("frame", -1)), ms)
	all_fill.append(int((last.get("owners", {}) as Dictionary).get(&"fill", 0)) / 1000.0)
	var noted: Dictionary = last.get("noted", {})
	for owner: StringName in noted:
		if String(owner).begins_with("fill.") or String(owner).begins_with("room.") or String(owner).begins_with("kit.") or String(owner).begins_with("gpu.") or owner == &"map_filler":
			fill_parts[String(owner)] = float(fill_parts.get(String(owner), 0.0)) + int(noted[owner]) / 1000.0
	if noted.has(&"step.panel"):
		var panel_usec: int = 0
		for owner: StringName in noted:
			if String(owner).begins_with("step.panel") or String(owner).begins_with("info."):
				panel_usec += int(noted[owner])
		panel_times.append(panel_usec / 1000.0)
	var counted: Dictionary = GpuReadback.count()
	var readbacks_now: int = int(counted["meshes"]) + int(counted["images"])
	var readbacks: int = readbacks_now - _readbacks_seen if _readbacks_seen >= 0 else 0
	_readbacks_seen = readbacks_now
	_readbacks_walk += readbacks
	_readback_frames += int(readbacks > 0)
	var sources_now: int = int(counted["sources"]) + int(counted["source_images"]) + int(counted["source_copies"]) \
		+ int(counted["held"]) + int(counted["held_images"])
	var sources: int = sources_now - _sources_seen if _sources_seen >= 0 else 0
	_sources_seen = sources_now
	_sources_walk[0] += sources
	_sources_walk[1] += int(sources > 0)
	_sources_walk[2] += int(noted.get(&"readback.source", 0))
	if _walk_msec < 0:
		_walk_msec = Time.get_ticks_msec()
	var kit_usec: int = int(noted.get(&"kit.load", 0))
	if kit_usec > 0:
		_kit_load_walk[0] += 1
		_kit_load_walk[1] += int(kit_usec >= 50000)
		_kit_load_walk[2] = maxi(_kit_load_walk[2], kit_usec)
		_kit_load_walk[3] += kit_usec
	var copies_now: Array[int] = [int(counted["copies"]), int(counted["copy_reads"])]
	var copies: int = copies_now[0] - _copies_seen[0] if _copies_seen[0] >= 0 else 0
	var copy_reads: int = copies_now[1] - _copies_seen[1] if _copies_seen[0] >= 0 else 0
	_copies_seen = copies_now
	_copies_walk[0] += copies
	_copies_walk[1] += copy_reads
	_copies_walk[2] += int(copies > 0)
	var gpu_now: int = GpuReadback.gpu_bytes()
	var new_mb: float = (gpu_now - _gpu_seen) / 1048576.0 if _gpu_seen >= 0 else 0.0
	_gpu_seen = gpu_now
	gpu_new.append(new_mb)
	var charged: Dictionary = GpuReadback.charged()
	var dressing_mb: float = (int(charged.get(&"room.dressing", 0)) - int(_charged_seen.get(&"room.dressing", 0))) / 1048576.0
	var kit_mb: float = (int(charged.get(&"kit.mesh", 0)) - int(_charged_seen.get(&"kit.mesh", 0))) / 1048576.0
	var load_mb: float = (int(charged.get(&"kit.load", 0)) - int(_charged_seen.get(&"kit.load", 0))) / 1048576.0
	_charged_seen = charged
	if new_mb > 4.0 or dressing_mb > 1.0:
		var owners: Dictionary = last.get("noted", {})
		var names: Array = owners.keys()
		names.sort_custom(func(a: Variant, b: Variant) -> bool: return int(owners[a]) > int(owners[b]))
		var parts: PackedStringArray = []
		for name: Variant in names.slice(0, 6):
			parts.append("%s %.0f" % [name, int(owners[name]) / 1000.0])
		print("UPLOAD %s %s %s frame=%d ms=%.1f gpu_new_mb=%+.1f dressing_mb=%+.1f kit_mesh_mb=%+.1f kit_load_mb=%+.1f copies=%d noted=[%s]" % [
			label, place, leg, int(last.get("frame", -1)), ms, new_mb, dressing_mb,
			kit_mb, load_mb, copies, ", ".join(parts)])
	dressing_new.append(dressing_mb)
	var built: int = app.window.created_count - _seen_created
	var freed: int = app.window.cache.freed - _seen_freed
	_seen_created = app.window.created_count
	_seen_freed = app.window.cache.freed
	stats["freed_most"] = maxi(int(stats["freed_most"]), freed)
	stats["built_most"] = maxi(int(stats["built_most"]), built)
	stats["work_worst"] = maxf(float(stats["work_worst"]), int(last.get("work_usec", -1)) / 1000.0)
	stats["work_blocked_worst"] = maxf(float(stats["work_blocked_worst"]), int(last.get("work_blocked_usec", 0)) / 1000.0)
	if ms > 50.0:
		stats["over50"] = int(stats["over50"]) + 1
	if ms > 250.0:
		stats["over250"] = int(stats["over250"]) + 1
	if ms > 1000.0:
		stats["over1000"] = int(stats["over1000"]) + 1
	if ms < frame_ms and ms <= float(stats["worst"]):
		return
	var top: Array = last.get("top", [])
	if top.is_empty():
		top = app.window.budget.top_owners(last.get("phases", {}))
	var words: String = FrameBudget.told(top) if not top.is_empty() else owners_words(last)
	if ms > float(stats["worst"]):
		stats["worst"] = ms
		stats["worst_top"] = words.replace(" ", "_")
	if ms > float(worst_all.get("ms", 0.0)):
		worst_all = {"ms": ms, "place": place, "leg": leg, "room": id, "top": words}
	if ms >= frame_ms:
		print("FRAME %s %s %s step=%d room=%s frame=%d ms=%.1f work_ms=%.1f mode=%s top=[%s] ran_ms=%.0f queued_ms=%.0f blocked_ms=%.0f nodes=%+d mem_mb=%+.1f built=%d freed=%d pending=%d readbacks=%d copies=%d copy_reads=%d gpu_new_mb=%+.1f dressing_mb=%+.1f kit_mb=%+.1f" % [
			label, place, leg, int(stats["steps"]), id, int(last.get("frame", -1)), ms, int(last.get("work_usec", -1)) / 1000.0,
			str(last.get("mode", "?")), words, int(last.get("ran_usec", -1000)) / 1000.0, int(last.get("queued_usec", -1000)) / 1000.0,
			int(last.get("blocked_usec", -1000)) / 1000.0, int(last.get("nodes", 0)), int(last.get("memory", 0)) / 1048576.0, built, freed,
			app.window.pending.size(), readbacks, copies, copy_reads, new_mb, dressing_mb, kit_mb])

## The owners of a frame the budget did not find long, as words.
func owners_words(last: Dictionary) -> String:
	var parts: PackedStringArray = []
	for group: String in ["owners", "noted"]:
		var owners: Dictionary = last.get(group, {})
		for owner: Variant in owners:
			if int(owners[owner]) >= 500:
				parts.append("%s %.0f ms" % [owner, int(owners[owner]) / 1000.0])
	return ", ".join(parts)

func summary() -> void:
	var sorted: PackedFloat64Array = all_times.duplicate()
	sorted.sort()
	if sorted.is_empty():
		return
	var over50: int = 0
	var over250: int = 0
	for ms: float in sorted:
		over50 += int(ms > 50.0)
		over250 += int(ms > 250.0)
	print("SUMMARY %s frames=%d ms_median=%.1f ms_p90=%.1f ms_p99=%.1f ms_worst=%.1f over50=%d over250=%d worst_at=%s/%s/%s worst_top=[%s] cache=%s static_mb=%.0f rss_mb=%.0f peak_mb=%.0f vram_mb=%.0f load=%s readbacks=%d readback_frames=%d readbacks_all=%d panel=%s copies=%d copy_reads=%d copy_frames=%d copies_all=%d uploads=%s sources=%d source_frames=%d source_ms=%.1f sources_all=%d" % [
		label, sorted.size(), sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.9)], sorted[int(sorted.size() * 0.99)],
		sorted[sorted.size() - 1], over50, over250, str(worst_all.get("place", "")), str(worst_all.get("leg", "")),
		str(worst_all.get("room", "")), str(worst_all.get("top", "")), cache_words(),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, rss_mb(), peak_mb(),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, HeadlessWorld.load_average(), _readbacks_walk, _readback_frames,
		int(GpuReadback.count()["meshes"]) + int(GpuReadback.count()["images"]), panel_words(), _copies_walk[0], _copies_walk[1],
		_copies_walk[2], int(GpuReadback.count()["copies"]), upload_words(), _sources_walk[0], _sources_walk[1],
		_sources_walk[2] / 1000.0, int(GpuReadback.count()["sources"]) + int(GpuReadback.count()["source_images"]) + int(GpuReadback.count()["source_copies"])
		+ int(GpuReadback.count()["held"]) + int(GpuReadback.count()["held_images"])])
	# The game's own footprint at the walk's end (FIX.821): resident, swapped, peak, and the engine's pipeline counters.
	var own: Dictionary = ProcessMemory.read()
	var counters: Array[String] = []
	for counter: String in ShaderWarmup.COUNTERS:
		counters.append("%s=%d" % [counter, RenderingServer.get_rendering_info(ShaderWarmup.COUNTERS[counter])])
	print("MEM %s rss_mb=%d swap_mb=%d peak_mb=%d static_mb=%.0f video_mb=%.0f pipelines=[%s]" % [label, int(own["rss_mb"]),
		int(own["swap_mb"]), int(own["peak_mb"]), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, " ".join(counters)])

	var over100: int = 0
	for ms: float in sorted:
		over100 += int(ms > 100.0)
	var fills: PackedFloat64Array = all_fill.duplicate()
	fills.sort()
	var fill_sum: float = 0.0
	for ms: float in fills:
		fill_sum += ms
	var parts: Array[String] = []
	for owner: String in fill_parts:
		parts.append("%s=%.0f" % [owner, float(fill_parts[owner])])
	print("FILLSTATS %s frames=%d ms_p95=%.1f ms_worst=%.1f over100=%d fill_worst=%.1f fill_p95=%.1f fill_sum=%.0f parts=[%s] warmer=%s preload=%s" % [
		label, sorted.size(), sorted[int(sorted.size() * 0.95)], sorted[sorted.size() - 1], over100,
		fills[fills.size() - 1] if not fills.is_empty() else 0.0, fills[int(fills.size() * 0.95)] if not fills.is_empty() else 0.0,
		fill_sum, ",".join(parts), str(app.window.warmer.counters()).replace(" ", ""),
		str(app.window.barrier_preload.counters()).replace(" ", "")])
	var reads: Dictionary = KitLoad.counts()
	print("KITLOAD %s frames=%d over50=%d worst_ms=%.1f sum_ms=%.0f reads=%s" % [label, _kit_load_walk[0], _kit_load_walk[1],
		_kit_load_walk[2] / 1000.0, _kit_load_walk[3] / 1000.0, str(reads).replace(" ", "")])
	var timer: RoomPhases = app.window.room_phases
	if timer != null:
		var words: Array[String] = []
		for phase: int in range(RoomPhases.COUNT):
			words.append("%s=%.0f" % [RoomPhases.NAMES[phase], timer.total[phase] / 1000.0])
		print("PHASES %s rooms=%d %s" % [label, timer.rooms, " ".join(words)])
	if BuildClock.on:
		var names: Array = BuildClock.usec.keys()
		names.sort_custom(func(a: StringName, b: StringName) -> bool: return BuildClock.usec[a] > BuildClock.usec[b])
		var laps: Array[String] = []
		for name: StringName in names.slice(0, 30):
			laps.append("%s=%.0f/%d" % [name, BuildClock.usec[name] / 1000.0, BuildClock.calls[name]])
		print("CLOCK %s data_ms=%.0f %s" % [label, BuildClock.data_usec / 1000.0, " ".join(laps)])

## The walk's upload ledger as "<largest frame's new GPU MB>/<frames over 4 MB>/<largest frame's room.dressing MB>/
## <room.dressing MB over the walk>": gpu_new (GpuReadback.gpu_bytes() frame to frame) and dressing_new (charged()).
func upload_words() -> String:
	var most: float = 0.0
	var over: int = 0
	for mb: float in gpu_new:
		most = maxf(most, mb)
		over += int(mb > 4.0)
	var dressing_most: float = 0.0
	var dressing_sum: float = 0.0
	for mb: float in dressing_new:
		dressing_most = maxf(dressing_most, mb)
		dressing_sum += mb
	return "%.1f/%d/%.1f/%.0f" % [most, over, dressing_most, dressing_sum]

## The room panel's times (panel_times) as "<frames>/<median>/<p90>/<max>/<sum>" in ms.
func panel_words() -> String:
	var sorted: PackedFloat64Array = panel_times.duplicate()
	sorted.sort()
	if sorted.is_empty():
		return "0/0/0/0/0"
	var total: float = 0.0
	for ms: float in sorted:
		total += ms
	return "%d/%.1f/%.1f/%.1f/%.0f" % [sorted.size(), sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.9)], sorted[sorted.size() - 1], total]
