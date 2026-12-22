extends SceneTree

# A timing probe of the steps into and out of the local spaces drawn as instances, and of a walk, with the game's own
# frames running (docs/current/world-streaming.md, "The frame cache"; the sibling of tools/perf_probe.gd, which times the load).
# It loads the map as the game does (MapExplorer.begin_load(), the shipped overlay layers alone, never
# data/world_overlay.json), puts the body in --start, and then takes the legs as the explorer's own steps
# (MapExplorer.request_room(): a walk where the rooms join, a cut across a space's boundary, as a session's room
# changes are taken), the window streaming in its own _process():
#
#   ./run.sh --headless --script tools/crossing_probe.gd -- --map=$(tools/store_paths.py map) \
#       --label=dimcave --start=116702 --legs=117184,116702 [--rounds=10] [--gap=0] [--walk=100] [--stay] \
#       [--bench] [--spike=<room of another frame>] [--fps=0] [--limit=800] [--find=<space id>,...]
#
# Off screen, for the renderer's time too (Forward+ under xvfb; never on the user's screen):
#
#   xvfb-run -a -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --rendering-method forward_plus --script tools/crossing_probe.gd -- --map=... --start=... --legs=...
#
# --start is a local room id; the body is put there by a relocation and the window let settle. --legs is the list of
# rooms stepped to in turn, taken --rounds times over (10): an inside room and the room outside its door make an entry
# and the way out. A leg written ~<id> is walked to by the shortest way through the map's exits, a step a leg. With
# --gap=N the next leg is taken N frames after the last, whatever the window still has to build (a flight in and out);
# without it each leg waits until the window has settled and 30 frames more.
#
# One line a leg:
#
#   LEG label round leg kind from>to frame=<frame after> base_ms request_ms f0_ms work0_ms render0_ms max30_ms over30_ms
#       work30_ms render30_ms settle_frames built nodes=<before>/<least>/<most>/<after>
#       kept=<frames/rooms the window keeps hidden, the cache's hits, misses and evictions, the rooms at rest and taken
#       back from rest, the passes over every room> mem_mb vram_mb
#       owners=<the window's FrameBudget owners over the leg's first 31 frames, ms> first=<the first 8 frames, ms>
#
# base is the median of the 12 idle frames before the step: off screen under xvfb a frame costs 13-15 ms to present
# whatever is drawn, so the leg's frames are read against it. f0 is the whole frame the step is taken in (the step,
# every node's _process and, off screen, the drawing), work0 the scripts' part of it (the process step, as FrameBudget
# measures it; off screen only) and render0 the renderer's CPU time; max30 the worst of it and the 30 frames after;
# over30 the time those 31 frames ran past the base (16.7 ms where the base is less) each, summed; work30 and render30
# the scripts' and the renderer's CPU time over them. `built` is the rooms built (MapWindow.created_count). Each frame
# over 16 ms and 8 ms over the base also prints a HITCH line with what the window's budget charged in it
# (FrameBudget.last_frame) and, off screen, the renderer's CPU and GPU time. With a throwaway copy of
# src/ that keeps Time.get_ticks_usec() accumulators in Engine meta ("pf_<name>" microseconds, "pn_<name>" calls, as
# tools/perf_probe.gd's header describes), each HITCH line and each leg's PROF line name where the time went.
#
# SUMMARY lines put the rounds side by side for each leg of the cycle: the first round, and the median and the worst
# of the rounds after it. SPACE lines count what a frame costs to keep: the nodes, meshes, surfaces and vertices of
# the frame drawn and of the frames kept hidden, and the memory before the first entry, inside and outside again.
#
# --walk=N then walks N real exits from where the legs ended (preferring rooms not walked, then roads, then straight
# on; with --stay never out of the frame), each step and its frames timed the same way: WALK and HITCH lines.
#
# --bench then times three ways of keeping the frame drawn out of sight and bringing it back, five rounds each, on
# the frame the body stands in: hidden in the tree (MapWindow.hide_frame() / show_frame(), what the window does
# today), hidden with processing off besides, and taken out of the tree; the call, the frame it is in and the two
# after, and 60 idle frames in each state (BENCH lines).
#
# --spike=<room> then takes a crossing's other parts one at a time (spike(), SPIKE lines).
#
# --find prints, for each space named, how it is drawn, its anchor (the room outside its door) and its entrance (the
# room inside): the two rooms of an entry (FIND lines; tools/find_spaces.gd lists the spaces).
#
# Headless Godot draws nothing: the times are the scripts' work alone, and lower bounds. The machine is usually
# shared: compare counts first, and times as medians.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]
const HITCH_MS: float = 16.0
const FRAME_MS: float = 16.7
const QUIET_FRAMES: int = 30
## The idle frames timed before each leg, whose median the leg's frames are read against.
const BASE_FRAMES: int = 12
## A frame is a hitch past HITCH_MS and this much over the idle frames before it.
const HITCH_OVER_BASE_MS: float = 8.0

var app: MapExplorer
var drawn: bool = false
var label: String = "run"
## Each leg's record, for the summary: {"round", "leg", "kind", "f0", "max30", "over30", "built", "request"}.
var records: Array[Dictionary] = []
## The median of the idle frames last timed (frames_after()).
var last_base: float = 0.0

func _initialize() -> void:
	call_deferred("run")

func ms_since(started_usec: int) -> float:
	return (Time.get_ticks_usec() - started_usec) / 1000.0

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "800"))
	create_timer(limit).timeout.connect(func() -> void:
		push_error("crossing_probe: out of time after %.0f s" % limit)
		quit(2))
	label = HeadlessWorld.argument("label", "run")
	drawn = DisplayServer.get_name() != "headless"
	OS.low_processor_usage_mode_sleep_usec = 0
	Engine.max_fps = int(HeadlessWorld.argument("fps", "0"))
	if drawn:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	print("ENV label=%s display=%s method=%s driver=%s adapter=%s load=%s fps_cap=%d" % [label, DisplayServer.get_name(),
		RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name(),
		RenderingServer.get_video_adapter_name().replace(" ", "_"), HeadlessWorld.load_average(), Engine.max_fps])
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	root.size = Vector2i(1280, 800)
	app = HeadlessWorld.open_world(self, "crossing_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	var start: String = HeadlessWorld.argument("start", "117089")
	app.initial_reference = "local:" + start
	var started: int = Time.get_ticks_usec()
	# The shipped layers alone: no file edited.
	app.startup_watch.begin_load(map_path, "")
	while app.loading:
		await process_frame
	if app.catalogue == null:
		push_error("crossing_probe: the map did not load: " + app.contexts.ui.notice())
		quit(1)
		return
	await HeadlessWorld.settle_quiet(self, app, 3000)
	var catalogue: MapCatalogue = app.catalogue
	print("LOADED label=%s ms=%.0f start=%s name=%s frame=%s discovery=%s rooms=%d" % [label, ms_since(started), app.body_view.current,
		room_name(app.body_view.current), frame_name(app.window.active_frame), str(DiscoveryPolicy.of(catalogue).enabled), app.window.views.size()])
	for space: String in HeadlessWorld.argument("find", "").split(",", false):
		var record: Dictionary = catalogue.layout.space(StringName(space))
		print("FIND %s display=%s anchor=%s(%s) entrance=%s(%s) rooms=%d parent=%s" % [space, str(record.get("display", "?")),
			SpaceSchema.front_room(record), room_name(SpaceSchema.front_room(record)), SpaceSchema.front_into(record),
			room_name(SpaceSchema.front_into(record)), SpaceRead.members_of(catalogue.layout, StringName(space)).size(),
			frame_name(StringName(str(record.get("parent", MapLayout.WORLD))))])
	if app.body_view.current != start:
		app.navigator.request_room(start, true)
		await HeadlessWorld.settle_quiet(self, app, 3000)
	space_line("start")
	var legs: PackedStringArray = HeadlessWorld.argument("legs", "").split(",", false)
	var rounds: int = int(HeadlessWorld.argument("rounds", "10"))
	var gap: int = int(HeadlessWorld.argument("gap", "0"))
	# With --gap no leg waits to time idle frames first: they are timed once, here.
	last_base = (await idle(BASE_FRAMES))[0]
	for round: int in range(rounds if not legs.is_empty() else 0):
		for index: int in range(legs.size()):
			var target: String = legs[index]
			if target.begins_with("~"):
				for step: String in way_to(app.body_view.body_room, target.trim_prefix("~")):
					await leg(round + 1, index, step, gap)
			else:
				await leg(round + 1, index, target, gap)
			if round == 0:
				space_line("after_leg%d" % index)
	if not legs.is_empty():
		await HeadlessWorld.settle_quiet(self, app, 3000)
		space_line("end")
		summary(legs.size())
	var steps: int = int(HeadlessWorld.argument("walk", "0"))
	if steps > 0:
		await walk(steps, HeadlessWorld.flag("stay"))
	if HeadlessWorld.flag("bench"):
		await HeadlessWorld.settle_quiet(self, app, 3000)
		await bench()
	var other: String = HeadlessWorld.argument("spike", "")
	if not other.is_empty():
		await HeadlessWorld.settle_quiet(self, app, 3000)
		await spike(other)
	await kept_cost()
	quit(0)

## What a crossing does besides showing and hiding the rooms, a piece at a time, each four times with 20 frames
## after it: the rooms built in detail shown again in the distant map's batch and hidden again
## (MapHorizon.sync_details()), the light of a room of another frame (`other`) taken and the body's own again
## (MapLighting.enter()), the land hidden and shown, the instance surround's visibility turned about (it has a body once
## an instance was entered), and the rooms' own (MapWindow.set_details_shown()). For each: the call, the worst frame after it, the renderer's
## CPU time summed over the 20 frames and its worst frame (SPIKE lines) -- to tell which of them the frames of
## renderer time after a crossing belong to.
func spike(other: String) -> void:
	var window: MapWindow = app.window
	var here: String = app.body_view.current
	var none: Dictionary[String, MapRoomView] = {}
	var parts: Dictionary[String, Array] = {
		"idle": [func() -> bool: return true, func() -> bool: return true],
		"horizon_details": [func() -> bool:
			window.horizon.sync_details(none)
			return true, func() -> bool:
			window.horizon.sync_details(window.views)
			return true],
		"lighting": [func() -> bool:
			app.lighting.enter(app.catalogue, app.overlay, other, false)
			return true, func() -> bool:
			app.lighting.enter(app.catalogue, app.overlay, here, false)
			return true],
		"land": [func() -> bool:
			app.world_terrain.visible = false
			return true, func() -> bool:
			app.world_terrain.visible = true
			return true],
		"surround": [func() -> bool:
			window.surround.visible = not window.surround.visible
			return true, func() -> bool:
			window.surround.visible = not window.surround.visible
			return true],
		"rooms": [func() -> bool:
			window.set_details_shown(false)
			return true, func() -> bool:
			window.set_details_shown(true)
			return true],
	}
	for name: String in parts:
		for half: int in range(2):
			var calls: Array[float] = []
			var worst: Array[float] = []
			var render_sum: Array[float] = []
			var render_worst: Array[float] = []
			for round: int in range(4):
				var taken: Dictionary = await frames_after(parts[name][half], 20, 20, true)
				calls.append(float(taken["request"]))
				worst.append(most(taken["frames"]))
				var total: float = 0.0
				var peak: float = 0.0
				for detail: Dictionary in taken["details"]:
					total += float(detail["cpu"])
					peak = maxf(peak, float(detail["cpu"]))
				render_sum.append(total)
				render_worst.append(peak)
				if half == 0:
					# Put back before the next round.
					await frames_after(parts[name][1], 20, 20, true)
				else:
					await frames_after(parts[name][0], 20, 20, true)
			if half == 1:
				await frames_after(parts[name][1], 20, 20, true)
			print("SPIKE %s %s %s call_ms=%.2f/%.2f worst_frame_ms=%.1f/%.1f render_cpu_20_ms=%.1f/%.1f render_cpu_worst_ms=%.1f/%.1f (median/worst of 4; base %.1f)" % [
				label, name, "away" if half == 0 else "back", median(calls), most(calls), median(worst), most(worst),
				median(render_sum), most(render_sum), median(render_worst), most(render_worst), last_base])

## What the frame the window put away last (its cache, MapWindow.cache) costs to keep: the memory and the nodes given
## back when it is freed -- a room's cost as static and video memory, which is MemoryBudget.ROOM_BYTES, and what the
## process's resident memory fell by -- and the frames it is freed in (KEPT lines). Last, since it frees it.
func kept_cost() -> void:
	var window: MapWindow = app.window
	var order: Array[String] = window.cache.order()
	if order.is_empty():
		return
	await HeadlessWorld.settle_quiet(self, app, 3000)
	var entry: FrameCache.Entry = window.cache.entries[order[-1]]
	var found: Dictionary = census(frame_nodes(entry.state))
	var rooms: int = entry.rooms
	var frame: StringName = entry.frame
	var before_mb: float = OS.get_static_memory_usage() / 1048576.0
	var before_rss: float = rss_mb()
	var before_video: float = video_mb()
	var before_nodes: int = node_count()
	var before_objects: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var free: Callable = func() -> bool:
		window.cache.discard(entry)
		window.cache.step(-1)
		return true
	var taken: Dictionary = await frames_after(free, QUIET_FRAMES + 1, 3000)
	await HeadlessWorld.settle_quiet(self, app, 3000)
	var freed_mb: float = before_mb - OS.get_static_memory_usage() / 1048576.0
	print("KEPT %s frame=%s rooms=%d per_room_mb=%.2f (static %.2f + video %.2f) freed_rss_mb=%.1f" % [label, frame_name(frame), rooms,
		(freed_mb + before_video - video_mb()) / maxi(rooms, 1), freed_mb / maxi(rooms, 1), (before_video - video_mb()) / maxi(rooms, 1),
		before_rss - rss_mb()])
	print("KEPT %s frame=%s rooms=%d %s freed_mem_mb=%.1f freed_vram_mb=%.1f freed_nodes=%d freed_objects=%d free_call_ms=%.1f free_frames=%d free_worst_ms=%.1f base_ms=%.1f" % [
		label, frame_name(frame), rooms, census_text(found), before_mb - OS.get_static_memory_usage() / 1048576.0, before_video - video_mb(),
		before_nodes - node_count(), before_objects - int(Performance.get_monitor(Performance.OBJECT_COUNT)), float(taken["request"]),
		int(taken["settle"]), most(taken["frames"]), float(taken["base"])])

## The process's resident memory in MB (ProcessMemory), 0 where it is not told.
func rss_mb() -> float:
	return float(maxi(TypedRead.int_of(ProcessMemory.read(), "rss_mb", 0), 0))

func room_name(id: String) -> String:
	return str(app.catalogue.rooms[id].get("name", "")).replace(" ", "_") if app.catalogue.rooms.has(id) else "?"

func frame_name(frame: StringName) -> String:
	return "world" if frame == MapLayout.WORLD else str(frame)

## What an instrumented copy of src/ left in Engine meta since the last call ("pf_<name>" microseconds, "pn_<name>"
## calls), cleared: {name: [microseconds, calls]}. Empty on the game as it is.
func take_profile() -> Dictionary:
	var found: Dictionary = {}
	for key: StringName in Engine.get_meta_list():
		var name: String = str(key)
		if name.begins_with("pf_"):
			var entry: Array = found.get(name.trim_prefix("pf_"), [0, 0])
			entry[0] = int(Engine.get_meta(key))
			found[name.trim_prefix("pf_")] = entry
			Engine.remove_meta(key)
		elif name.begins_with("pn_"):
			var entry: Array = found.get(name.trim_prefix("pn_"), [0, 0])
			entry[1] = int(Engine.get_meta(key))
			found[name.trim_prefix("pn_")] = entry
			Engine.remove_meta(key)
	return found

## A profile as text, dearest first: name=ms/calls, those of at least `least_ms`.
func profile_text(profile: Dictionary, least_ms: float = 0.2) -> String:
	var names: Array = profile.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return int(profile[a][0]) > int(profile[b][0]))
	var parts: PackedStringArray = []
	for name: String in names:
		if int(profile[name][0]) / 1000.0 >= least_ms:
			parts.append("%s=%.1f/%d" % [name, int(profile[name][0]) / 1000.0, int(profile[name][1])])
	return ",".join(parts)

func add_profile(into: Dictionary, profile: Dictionary) -> void:
	for name: String in profile:
		var entry: Array = into.get(name, [0, 0])
		entry[0] = int(entry[0]) + int(profile[name][0])
		entry[1] = int(entry[1]) + int(profile[name][1])
		into[name] = entry

func owners_text(owners: Dictionary) -> String:
	var parts: PackedStringArray = []
	for owner: Variant in owners:
		parts.append("%s=%.1f" % [str(owner), int(owners[owner]) / 1000.0])
	return ",".join(parts) if not parts.is_empty() else "-"

func node_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))

func video_mb() -> float:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0 if drawn else 0.0

## Runs `action` at the start of a frame and then the game's frames: at least `least`, and until nothing has been busy
## for QUIET_FRAMES frames (or, with `fixed`, exactly `least`), at most `most`. Each frame's whole time, what the
## window's budget charged in it and the profile it left. The first frame is the one the action ran in.
func frames_after(action: Callable, least: int, most: int, fixed: bool = false) -> Dictionary:
	var window: MapWindow = app.window
	var viewport: RID = root.get_viewport_rid()
	# The frames as they come with nothing asked: off screen under xvfb a frame costs 13-15 ms to present whatever is
	# drawn, so a leg's frames are read against these.
	if fixed:
		await process_frame
	else:
		last_base = (await idle(BASE_FRAMES))[0]
	var base: float = last_base
	take_profile()
	var built_before: int = window.created_count
	var nodes_before: int = node_count()
	var at: int = Time.get_ticks_usec()
	var moved: bool = bool(action.call())
	var request_ms: float = ms_since(at)
	var frames: Array[float] = []
	var details: Array[Dictionary] = []
	var quiet: int = 0
	var settle_frames: int = -1
	var nodes_least: int = nodes_before
	var nodes_most: int = nodes_before
	while frames.size() < most and (frames.size() < least or (not fixed and quiet < QUIET_FRAMES)):
		await process_frame
		var now: int = Time.get_ticks_usec()
		frames.append((now - at) / 1000.0)
		at = now
		var last: Dictionary = app.window.budget.last_frame
		var charged: Dictionary = last if int(last.get("frame", -1)) == Engine.get_process_frames() - 1 else {}
		details.append({"owners": (charged.get("owners", {}) as Dictionary).duplicate(), "forced": (charged.get("forced", {}) as Dictionary).duplicate(),
			"mode": str(charged.get("mode", "?")), "work": int(charged.get("work_usec", -1)), "profile": take_profile(),
			"cpu": RenderingServer.viewport_get_measured_render_time_cpu(viewport) + RenderingServer.get_frame_setup_time_cpu() if drawn else 0.0,
			"gpu": RenderingServer.viewport_get_measured_render_time_gpu(viewport) if drawn else 0.0,
			"pending": app.window.pending.size()})
		var nodes: int = node_count()
		nodes_least = mini(nodes_least, nodes)
		nodes_most = maxi(nodes_most, nodes)
		if HeadlessWorld.busy(app):
			quiet = 0
			settle_frames = -1
		else:
			if settle_frames < 0:
				settle_frames = frames.size()
			quiet += 1
	return {"moved": moved, "request": request_ms, "base": base, "frames": frames, "details": details, "settle": settle_frames,
		"built": app.window.created_count - built_before, "nodes": [nodes_before, nodes_least, nodes_most, node_count()]}

## The worst of the first 31 frames, the time they ran past FRAME_MS each, and the budget's owners and the profile
## summed over them.
func digest(taken: Dictionary) -> Dictionary:
	var frames: Array[float] = taken["frames"]
	var worst: float = 0.0
	var over: float = 0.0
	var work: float = 0.0
	var render: float = 0.0
	var owners: Dictionary = {}
	var profile: Dictionary = {}
	var allowed: float = maxf(FRAME_MS, float(taken["base"]))
	for index: int in range(mini(QUIET_FRAMES + 1, frames.size())):
		worst = maxf(worst, frames[index])
		over += maxf(0.0, frames[index] - allowed)
		var detail: Dictionary = taken["details"][index]
		work += maxf(0.0, int(detail["work"]) / 1000.0)
		render += float(detail["cpu"])
		for owner: Variant in detail["owners"]:
			owners[owner] = int(owners.get(owner, 0)) + int(detail["owners"][owner])
		add_profile(profile, detail["profile"])
	return {"max30": worst, "over30": over, "work30": work, "render30": render, "owners": owners, "profile": profile}

## The HITCH lines of a leg or a step: every frame over HITCH_MS, with what was charged in it.
func hitches(tag: String, taken: Dictionary) -> int:
	var frames: Array[float] = taken["frames"]
	var count: int = 0
	var threshold: float = maxf(HITCH_MS, float(taken["base"]) + HITCH_OVER_BASE_MS)
	for index: int in range(frames.size()):
		if frames[index] <= threshold:
			continue
		count += 1
		var detail: Dictionary = taken["details"][index]
		print("HITCH %s frame=%d ms=%.1f base=%.1f mode=%s work_ms=%.1f render_cpu=%.1f render_gpu=%.1f pending=%d owners=%s forced=%s prof=%s" % [
			tag, index, frames[index], float(taken["base"]), detail["mode"], int(detail["work"]) / 1000.0, float(detail["cpu"]), float(detail["gpu"]),
			int(detail["pending"]), owners_text(detail["owners"]), owners_text(detail["forced"]), profile_text(detail["profile"])])
	return count

## What the window keeps built and hidden: the frames put away and their rooms, the cache's hits, misses and
## evictions so far, the rooms at rest beside the frame drawn and those taken back from rest so far, and how many
## times the pass over every room ran.
func kept_text() -> String:
	var window: MapWindow = app.window
	var cache: FrameCache = window.cache
	return "%d/%d hits=%d misses=%d evicted=%d resting=%d woken=%d passes=%d" % [cache.entries.size(), cache.rooms_held, cache.hits,
		cache.misses, cache.evicted, window.resting_pool.resting.size(), window.resting_pool.woken_count, window.owner_passes]

## One leg: the step to `target` and the frames after it.
func leg(round: int, index: int, target: String, gap: int) -> void:
	var window: MapWindow = app.window
	var from: String = app.body_view.body_room
	var frame_before: StringName = window.active_frame
	var storey_before: int = app.catalogue.layout.storey_of(from) if app.catalogue.rooms.has(from) else 0
	var step: Callable = func() -> bool: return app.navigator.request_room(target)
	var taken: Dictionary = await frames_after(step, gap if gap > 0 else QUIET_FRAMES + 1, gap if gap > 0 else 3000, gap > 0)
	var frame_after: StringName = window.active_frame
	var kind: String = "step"
	if frame_after != frame_before:
		kind = "out" if frame_after == MapLayout.WORLD else ("in" if app.catalogue.layout.parent_of(frame_after) == frame_before else
			("out" if app.catalogue.layout.parent_of(frame_before) == frame_after else "across"))
	elif app.catalogue.layout.storey_of(target) != storey_before:
		kind = "storey"
	var frames: Array[float] = taken["frames"]
	var summed: Dictionary = digest(taken)
	var first: PackedStringArray = []
	for at: int in range(mini(8, frames.size())):
		first.append("%.1f" % frames[at])
	var nodes: Array = taken["nodes"]
	var tag: String = "%s r%d leg%d %s %s>%s" % [label, round, index, kind, from, target]
	var detail0: Dictionary = taken["details"][0]
	print("LEG %s frame=%s moved=%s base_ms=%.1f request_ms=%.1f f0_ms=%.1f work0_ms=%.1f render0_ms=%.1f max30_ms=%.1f over30_ms=%.1f work30_ms=%.1f render30_ms=%.1f settle_frames=%d built=%d nodes=%d/%d/%d/%d kept=%s mem_mb=%.1f vram_mb=%.1f owners=%s first=%s" % [
		tag, frame_name(frame_after), str(taken["moved"]), float(taken["base"]), float(taken["request"]), frames[0], int(detail0["work"]) / 1000.0,
		float(detail0["cpu"]), float(summed["max30"]), float(summed["over30"]), float(summed["work30"]), float(summed["render30"]),
		int(taken["settle"]), int(taken["built"]), nodes[0], nodes[1], nodes[2], nodes[3], kept_text(),
		OS.get_static_memory_usage() / 1048576.0, video_mb(), owners_text(summed["owners"]), ",".join(first)])
	if not (summed["profile"] as Dictionary).is_empty():
		print("PROF %s f0=%s || 31=%s" % [tag, profile_text(taken["details"][0]["profile"]), profile_text(summed["profile"])])
	hitches(tag, taken)
	records.append({"round": round, "leg": index, "kind": kind, "target": target, "f0": frames[0], "max30": summed["max30"],
		"base": float(taken["base"]), "work0": int(detail0["work"]) / 1000.0, "work30": summed["work30"], "render30": summed["render30"],
		"over30": summed["over30"], "built": int(taken["built"]), "request": float(taken["request"]), "frames": frames.size()})

func median(values: Array[float]) -> float:
	if values.is_empty():
		return -1.0
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2]

func most(values: Array[float]) -> float:
	var worst: float = -1.0
	for each: float in values:
		worst = maxf(worst, each)
	return worst

## For each leg of the cycle (the legs taken straight, not the walked ones): the first round, and the rounds after it.
func summary(legs: int) -> void:
	for index: int in range(legs):
		var first: Dictionary = {}
		var series: Dictionary[String, Array] = {"base": [], "request": [], "work0": [], "f0": [], "max30": [], "over30": [], "work30": [],
			"render30": [], "built": []}
		var kind: String = ""
		for record: Dictionary in records:
			if int(record["leg"]) != index:
				continue
			kind = str(record["kind"])
			if int(record["round"]) == 1:
				if first.is_empty():
					first = record
				continue
			for key: String in series:
				series[key].append(float(record[key]))
		if first.is_empty():
			continue
		var parts: PackedStringArray = []
		for key: String in series:
			var values: Array[float] = []
			values.assign(series[key])
			parts.append("%s=%.1f/%.1f/%.1f" % [key, float(first[key]), median(values), most(values)])
		print("SUMMARY %s leg%d %s >%s (first/median of the rest/worst of the rest) %s" % [label, index, kind, str(first["target"]), " ".join(parts)])

## Nodes, meshes, visible surfaces, vertices (every instance's mesh counted) and distinct meshes under `nodes`.
func census(nodes: Array) -> Dictionary:
	var count: int = 0
	var meshes: int = 0
	var surfaces: int = 0
	var vertices: int = 0
	var lights: int = 0
	var distinct: Dictionary[RID, int] = {}
	var stack: Array = nodes.duplicate()
	while not stack.is_empty():
		var at: Node = stack.pop_back()
		if not is_instance_valid(at):
			continue
		count += 1
		stack.append_array(at.get_children(true))
		if at is Light3D:
			lights += 1
		if at is MapRoomView:
			for batch: DrawnBatch in (at as MapRoomView).dressing.batches:
				if batch.mesh == null:
					continue
				meshes += 1
				surfaces += batch.mesh.get_surface_count()
				if not distinct.has(batch.mesh.get_rid()):
					distinct[batch.mesh.get_rid()] = vertices_of(batch.mesh)
				vertices += distinct[batch.mesh.get_rid()] * batch.count()
		var mesh: Mesh = null
		var times: int = 1
		if at is MeshInstance3D:
			mesh = (at as MeshInstance3D).mesh
		elif at is MultiMeshInstance3D and (at as MultiMeshInstance3D).multimesh != null:
			mesh = (at as MultiMeshInstance3D).multimesh.mesh
			times = (at as MultiMeshInstance3D).multimesh.instance_count
		if mesh == null:
			continue
		meshes += 1
		surfaces += mesh.get_surface_count()
		if not distinct.has(mesh.get_rid()):
			distinct[mesh.get_rid()] = vertices_of(mesh)
		vertices += distinct[mesh.get_rid()] * times
	var unique: int = 0
	for own: int in distinct.values():
		unique += own
	return {"nodes": count, "meshes": meshes, "surfaces": surfaces, "vertices": vertices, "distinct_meshes": distinct.size(),
		"distinct_vertices": unique, "lights": lights}

func vertices_of(mesh: Mesh) -> int:
	if not mesh is ArrayMesh:
		return mesh.get_faces().size()
	var own: int = 0
	for k: int in range(mesh.get_surface_count()):
		own += (mesh as ArrayMesh).surface_get_array_len(k)
	return own

## What the window holds of the frame drawn, as a state (the dictionaries themselves, not copies).
func drawn_state(window: MapWindow) -> FrameState:
	var drawn := FrameState.new(window.active_frame)
	window.stash(drawn)
	return drawn

func frame_nodes(kept: FrameState) -> Array:
	var nodes: Array = []
	nodes.append_array(kept.views.values())
	nodes.append_array(kept.roofs.values())
	nodes.append_array(kept.space_roots.values())
	nodes.append_array(kept.masses.values())
	return nodes

func census_text(found: Dictionary) -> String:
	return "nodes=%d meshes=%d surfaces=%d vertices=%d distinct_meshes=%d distinct_vertices=%d lights=%d" % [found["nodes"], found["meshes"],
		found["surfaces"], found["vertices"], found["distinct_meshes"], found["distinct_vertices"], found["lights"]]

## What the window holds now: the frame drawn, the frames kept hidden, the surround, and the memory.
func space_line(tag: String) -> void:
	var window: MapWindow = app.window
	var drawn_frame: FrameState = drawn_state(window)
	print("SPACE %s %s active=%s rooms=%d %s mem_mb=%.1f vram_mb=%.1f tree_nodes=%d" % [label, tag, frame_name(window.active_frame),
		window.views.size(), census_text(census(frame_nodes(drawn_frame))), OS.get_static_memory_usage() / 1048576.0, video_mb(), node_count()])
	if window.surround.visible:
		print("SPACE %s %s surround %s stats=%s" % [label, tag, census_text(census([window.surround])), str(window.surround.stats).replace(" ", "")])
	for key: String in window.cache.order():
		var entry: FrameCache.Entry = window.cache.entries[key]
		print("SPACE %s %s kept=%s rooms=%d pinned=%s %s" % [label, tag, key.replace(str(MapLayout.WORLD) + "@", "world@"), entry.rooms,
			str(window.cache.is_pinned(entry)), census_text(census(frame_nodes(entry.state)))])
	print("SPACE %s %s cache=%s resting=%d" % [label, tag, str(window.cache.counters()).replace(" ", ""), window.resting_pool.resting.size()])

## The shortest way from one room to another through the map's exits, as the rooms stepped to in turn; [] for none.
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
				if not came.has(target) and catalogue.mapped(target) and not MapPresentation.is_deathtrap(catalogue, target):
					came[target] = here
					queue.append(target)
	var path: Array[String] = []
	if not came.has(to):
		push_error("crossing_probe: no way from %s to %s" % [from, to])
		return path
	var at: String = to
	while at != from:
		path.push_front(at)
		at = came[at]
	return path

## The next exit of a walk: to a room walked least, then along a road, then straight on; with `stay`, not out of
## the frame the walk began in.
func choose(here: String, heading: String, visits: Dictionary[String, int], stay: bool, frame: StringName) -> Array:
	var catalogue: MapCatalogue = app.catalogue
	var best: Array = []
	var best_score: int = 1 << 30
	var exits: Dictionary = catalogue.exits_of(here)
	for direction: String in DIRECTIONS:
		var road: bool = ((exits.get(direction, {}) as Dictionary).get("flags", []) as Array).has("ROAD")
		for target: String in ExitRule.of_room(catalogue.rooms, here, direction):
			if not catalogue.mapped(target) or MapPresentation.is_deathtrap(catalogue, target):
				continue
			if stay and catalogue.layout.frame_of(target) != frame:
				continue
			var score: int = int(visits.get(target, 0)) * 100 + (0 if road else 10) + (0 if direction == heading else 1) \
				+ (2 if direction in ["up", "down"] else 0)
			if score < best_score:
				best_score = score
				best = [direction, target]
	return best

## A walk of `steps` real exits, each step's own frame and the frames after it timed.
func walk(steps: int, stay: bool) -> void:
	var window: MapWindow = app.window
	var visits: Dictionary[String, int] = {app.body_view.body_room: 1}
	var heading: String = ""
	var frame: StringName = window.active_frame
	var step_frames: Array[float] = []
	var bases: Array[float] = []
	var works: Array[float] = []
	var all_frames: Array[float] = []
	var hitch_count: int = 0
	var hitch_steps: int = 0
	var built: int = 0
	var walked: int = 0
	var names: PackedStringArray = []
	for step: int in range(steps):
		var next: Array = choose(app.body_view.body_room, heading, visits, stay, frame)
		if next.is_empty():
			break
		var target: String = next[1]
		var from: String = app.body_view.body_room
		var request: Callable = func() -> bool: return app.navigator.request_room(target)
		# At least 12 frames a step, as a walk's steps come a fifth of a second apart at 60 frames a second.
		var taken: Dictionary = await frames_after(request, 12, 600)
		if not bool(taken["moved"]):
			visits[target] = 99
			continue
		heading = next[0]
		visits[target] = int(visits.get(target, 0)) + 1
		walked += 1
		var frames: Array[float] = taken["frames"]
		step_frames.append(frames[0])
		bases.append(float(taken["base"]))
		works.append(int(taken["details"][0]["work"]) / 1000.0)
		# The frames while the window streamed; the quiet ones after are idle frames.
		var counted: int = maxi(12, int(taken["settle"]) if int(taken["settle"]) > 0 else frames.size())
		for index: int in range(mini(counted, frames.size())):
			all_frames.append(frames[index])
		built += int(taken["built"])
		var summed: Dictionary = digest(taken)
		var tag: String = "%s step%d %s %s>%s(%s)" % [label, walked, heading, from, target, room_name(target)]
		print("WALK %s frame=%s base_ms=%.1f f0_ms=%.1f work0_ms=%.1f max_ms=%.1f settle_frames=%d built=%d owners=%s" % [tag,
			frame_name(window.active_frame), float(taken["base"]), frames[0], int(taken["details"][0]["work"]) / 1000.0, most(frames), int(taken["settle"]), int(taken["built"]), owners_text(summed["owners"])])
		var found: int = hitches(tag, taken)
		hitch_count += found
		hitch_steps += 1 if found > 0 else 0
		if names.size() < 400:
			names.append(room_name(target))
	var sorted: Array[float] = step_frames.duplicate()
	sorted.sort()
	var every: Array[float] = all_frames.duplicate()
	every.sort()
	print("WALKSUM %s steps=%d built=%d base_ms median=%.1f | step_work_ms median=%.1f max=%.1f | step_frame_ms median=%.1f p90=%.1f max=%.1f | all_frames n=%d median=%.1f p90=%.1f p99=%.1f max=%.1f | hitches=%d in %d steps" % [
		label, walked, built, median(bases), median(works), most(works), median(step_frames), sorted[mini(sorted.size() - 1, int(sorted.size() * 0.9))] if not sorted.is_empty() else -1.0,
		most(step_frames), every.size(), median(all_frames), every[mini(every.size() - 1, int(every.size() * 0.9))] if not every.is_empty() else -1.0,
		every[mini(every.size() - 1, int(every.size() * 0.99))] if not every.is_empty() else -1.0, most(all_frames), hitch_count, hitch_steps])

## `count` frames as they come: the median and the worst, ms.
func idle(count: int) -> Array[float]:
	var frames: Array[float] = []
	await process_frame
	var at: int = Time.get_ticks_usec()
	for _each: int in range(count):
		await process_frame
		var now: int = Time.get_ticks_usec()
		frames.append((now - at) / 1000.0)
		at = now
	return [median(frames), most(frames)]

## Three ways of keeping the frame drawn out of sight, and of bringing it back (the header).
func bench() -> void:
	var window: MapWindow = app.window
	var shown: Array[float] = await idle(60)
	print("BENCH %s frame=%s rooms=%d %s idle_shown_ms=%.2f/%.2f" % [label, frame_name(window.active_frame), window.views.size(),
		census_text(census(frame_nodes(drawn_state(window)))),
		shown[0], shown[1]])
	for method: String in ["hidden", "hidden_no_process", "out_of_tree"]:
		var away_call: Array[float] = []
		var away_frame: Array[float] = []
		var back_call: Array[float] = []
		var back_frame: Array[float] = []
		var back_worst: Array[float] = []
		var idles: Array[float] = []
		for round: int in range(5):
			# A lambda keeps its own copy of a local: what the two share goes through this.
			var state: Dictionary = {}
			var away: Callable = func() -> bool:
				state["kept"] = window.hide_frame()
				state["nodes"] = frame_nodes(state["kept"])
				if method == "hidden_no_process":
					for node: Node in state["nodes"]:
						node.process_mode = Node.PROCESS_MODE_DISABLED
				elif method == "out_of_tree":
					for node: Node in state["nodes"]:
						window.remove_child(node)
				return true
			var taken: Dictionary = await frames_after(away, 3, 3, true)
			away_call.append(float(taken["request"]))
			away_frame.append((taken["frames"] as Array[float])[0])
			var still: Array[float] = await idle(60)
			idles.append(still[0])
			var back: Callable = func() -> bool:
				if method == "hidden_no_process":
					for node: Node in state["nodes"]:
						node.process_mode = Node.PROCESS_MODE_INHERIT
				elif method == "out_of_tree":
					for node: Node in state["nodes"]:
						window.add_child(node)
				var entry := FrameCache.Entry.new()
				entry.frame = window.active_frame
				entry.storey = window.drawn_storey
				entry.state = state["kept"]
				entry.stamp = window.stamp()
				var all: Dictionary[String, bool] = {}
				for id: Variant in (state["kept"] as FrameState).views:
					all[str(id)] = true
				window.show_frame(entry, all)
				return true
			taken = await frames_after(back, 3, 3, true)
			back_call.append(float(taken["request"]))
			back_frame.append((taken["frames"] as Array[float])[0])
			back_worst.append(most(taken["frames"]))
			await idle(10)
		print("BENCH %s method=%s away_call_ms=%.2f/%.2f away_frame_ms=%.2f/%.2f idle_away_ms=%.2f back_call_ms=%.2f/%.2f back_frame_ms=%.2f/%.2f back_worst3_ms=%.2f/%.2f (median/worst of 5)" % [
			label, method, median(away_call), most(away_call), median(away_frame), most(away_frame), median(idles),
			median(back_call), most(back_call), median(back_frame), most(back_frame), median(back_worst), most(back_worst)])
