# ticket: P.13
extends SceneTree

# The spammed walk (TODO P.13, docs/current/world-streaming.md, "The reach preload"): "Imagine spamming on the road like 20e s 20e s 20e" (the
# user), a step every 250 ms by the clock whatever the window has built, along a line, a route or at random, with every
# step and every frame measured: what was built in the step's own frame, what the step cost, which frames after it
# were long and whose they were, and how much of what the window wants at the room arrived in was already built. It
# loads the map as the game does (MapExplorer.begin_load(), the shipped overlay layers alone, never
# data/world_overlay.json).
#
#   ./run.sh --headless --script tools/reach_probe.gd -- --map=$(tools/store_paths.py map) \
#       [--line=1917:20e,20s] [--route=17220>117094>120214>118010] [--random=1917:40:7] [--step-ms=250] \
#       [--stand-s=60] [--hint] [--reach=off] [--label=run] [--limit=840] [--steps-told]
#       [--bench] [--hidden-cost] [--ab] [--first-step=4951] [--fake-ram-gb=8]
#       [--phases=road:1917,town:117089,...]
#       [--theory-mobs]   (Game > Mobs where they belong on: a MOBS line a walk, RoomMobs' counters)
#
# Off screen, for the renderer's part too (never on the user's screen):
#
#   xvfb-run -n 219 -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --rendering-method forward_plus --script tools/reach_probe.gd -- --map=...
#
# --line: a start room and legs of so many steps a direction ("20e,20s": twenty east, a turn, twenty south), each
#   step the map's own exit; a leg ends early where the way does. The default is the East Road in the Shire.
# --route: rooms walked to in turn by the shortest way through the map's exits (the default goes along the Old East
#   Road, in at Bree's west gate, through the town and out at the east gate).
# --random: a start room, a number of steps and a seed: every step a way picked at random, not back where another is.
# Several walks run in the order line, route, random; "--line= --route=" (empty) leaves one out.
# --stand-s: the most seconds the body stands at the start before the walk, for the window to build what it wants
#   there (it walks on as soon as nothing waits).
# --hint: the moves of a leg are told to the navigator as sent to MUME (Navigator.move_sent(), whose MoveQueue gives
#   the window the rooms of their line: ReachPreload.hint_moves()), a leg at a time; without it the window knows only
#   where the body is.
# --fake-ram-gb: the room budget of a machine with so much RAM, six tenths of it free (MemoryBudget.plan()), set by
#   hand in place of this machine's: how far the reach goes there.
# --phases: where a room's build spends its time (RoomPhases), round each place named ("name:room", comma separated):
#   PHASES lines, the mean of each phase over the rooms the window builds there and the dearest rooms' own.
# --reach=off: the reach preload off (ReachPreload.reach_enabled), the window as it was before it.
#
# One line a step with --steps-told:
#   STEP label walk n room built_in_step=<rooms built in the step's own frame> step_ms=<the step's call>
#       work_ms=<the step frame's process step; -1 headless> frame_ms ready=<of the rooms the window wants at the room
#       arrived in, those built as the step ends>/<wanted> arrived_built=<the room stepped into stood before the step>
#       built_since=<rooms built in the frames since the last step> hitches=<in those frames>
# One line a walk:
#   WALK label walk steps built_in_step_frames=<sum> (most <in one>) step_ms=<median/p90/worst> step_work_ms=<median/
#       worst> step_frame_ms=<median/worst> base_ms=<the idle frame before the walk> frames hitches=<frames over 16 ms
#       and 8 ms over the base> hitch_ms=<their time over the base> owners=<whose they were: owner frames/ms>
#       ready=<median/least %> arrived_built=<steps whose room stood>/<steps> built=<rooms built in all> woken
#       held=<rooms drawn + at rest + kept in the cache> reach=<steps>/<rooms within it, built> static_mb rss_mb
#       stand_ms=<how long the start stood> stand_built=<rooms built standing> step_owners_ms=<the step frames'
#       owners, each its mean over the steps> long_frames=<frames the budget found long> phases_ms=<their phases,
#       each its mean: before, nodes, after the nodes' _process, what no owner claimed of each, and the drawing>
#       room_main_ms=<what a room built during the walk cost the main thread: mean/median/p90/worst> plans=<rooms built in steps:
#       handed to a worker/laid from its plan/finished on the main thread before it came/bands made again/waiting>
#       spaces=<roots of spaces built in all/of them in a step's frame/of them ahead, hidden/taken back from rest>
#       frame_ms=<every frame of the walk: median/p90/worst> over_33ms=<frames longer than that>
# The STAND line before it has room_main_ms and its phases for the rooms built standing (RoomPhases).
# Exit 0 always: a probe, not a test (tests/reach_preload_smoke.gd holds the bounds).

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]
const LETTERS: Dictionary = {"n": "north", "e": "east", "s": "south", "w": "west", "u": "up", "d": "down"}
const QUIET_FRAMES: int = 30

var app: MapExplorer
var label: String = "run"
var step_ms: int = 250
var hint: bool = false

func _initialize() -> void:
	call_deferred("run")

func rss_mb() -> float:
	var file := FileAccess.open("/proc/self/statm", FileAccess.READ)
	if file == null:
		return -1.0
	var parts: PackedStringArray = file.get_line().split(" ", false)
	return float(parts[1]) * 4096.0 / 1048576.0 if parts.size() > 1 else -1.0

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "840"))
	create_timer(limit).timeout.connect(func() -> void:
		push_error("reach_probe: out of time after %.0f s" % limit)
		quit(2))
	label = HeadlessWorld.argument("label", "run")
	step_ms = maxi(1, int(HeadlessWorld.argument("step-ms", "250")))
	hint = HeadlessWorld.flag("hint")
	OS.low_processor_usage_mode_sleep_usec = 0
	Engine.max_fps = int(HeadlessWorld.argument("fps", "0"))
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	root.size = Vector2i(1280, 800)
	app = HeadlessWorld.open_world(self, "reach_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.initial_reference = HeadlessWorld.argument("start", "local:117089")
	# --theory-mobs: Game > Mobs where they belong on (RoomMobs), to measure a walk with and without them.
	if HeadlessWorld.flag("theory-mobs"):
		app.set_theory_mobs(true)
	app.startup_watch.begin_load(map_path, "")
	while app.loading:
		await process_frame
	if app.catalogue == null:
		push_error("reach_probe: the map did not load: " + app.contexts.ui.notice())
		quit(1)
		return
	# The window is made by the load: switched off here, a frame after it began (INDEMMA_REACH=off in the environment
	# switches it off from the start, as run.sh does for a test).
	if HeadlessWorld.argument("reach", "on") == "off":
		app.window.reach_preload.reach_enabled = false
	# A machine of so much RAM, of which six tenths can be had: the budget MemoryBudget would give it, set by hand.
	var fake: float = float(HeadlessWorld.argument("fake-ram-gb", "0"))
	if fake > 0.0:
		app.window.follow_memory = false
		var planned: Dictionary = MemoryBudget.plan(int(fake * 1073741824.0), int(fake * 0.6 * 1073741824.0))
		MemoryBudget.apply(app.window.cache, planned)
		app.window.reach_preload.replan_reach()
		print("FAKE label=%s ram_gb=%.0f %s" % [label, fake, MemoryBudget.words(planned)])
	if HeadlessWorld.flag("bench"):
		bench()
		quit(0)
		return
	var phase_rooms: String = HeadlessWorld.argument("phases", "")
	if not phase_rooms.is_empty():
		await phases(phase_rooms.split(",", false))
		quit(0)
		return
	if HeadlessWorld.flag("ab"):
		await there_and_back()
		quit(0)
		return
	if HeadlessWorld.flag("hidden-cost"):
		await hidden_cost()
		quit(0)
		return
	var first_step: String = HeadlessWorld.argument("first-step", "")
	if not first_step.is_empty():
		await first_step_out(first_step)
		quit(0)
		return
	await HeadlessWorld.settle_quiet(self, app, 3000)
	var facts: Dictionary = MemoryBudget.read(app.window.cache.rooms_held + app.window.cache.reserved_rooms)
	print("ENV label=%s display=%s method=%s adapter=%s load=%s step_ms=%d hint=%s reach=%s budget_rooms=%d %s" % [label,
		DisplayServer.get_name(), RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name().replace(" ", "_"), HeadlessWorld.load_average(), step_ms, str(hint), reach_words(),
		app.window.cache.rooms_most, MemoryBudget.words(facts).replace(" ", "_")])
	var line: String = HeadlessWorld.argument("line", "1917:20e,20s")
	if not line.is_empty():
		await walk("line", line.get_slice(":", 0), line_legs(line))
	var route: String = HeadlessWorld.argument("route", "17220>117094>120214>118010")
	if not route.is_empty():
		var stops: PackedStringArray = route.split(">", false)
		await walk("route", stops[0], route_legs(stops))
	var random: String = HeadlessWorld.argument("random", "1917:40:7")
	if not random.is_empty():
		var parts: PackedStringArray = random.split(":", false)
		await walk("random", parts[0], random_legs(parts[0], int(parts[1]), int(parts[2]) if parts.size() > 2 else 7))
	quit(0)

## The same walk with the reach on and off by turns in one run, so that the machine's load of the hour is the same for
## both: from the line's start twelve steps along its first leg and back, a step every --step-ms, twice each way. Every
## frame's whole time, its process step (work) and the rest of it (the drawing and the wait for the display).
func there_and_back() -> void:
	var window: MapWindow = app.window
	var line: String = HeadlessWorld.argument("line", "1917:20e,20s")
	var start: String = line.get_slice(":", 0)
	var out: Array[String] = (line_legs(line)[0] as Array[String]).slice(0, 12)
	var path: Array[String] = out.duplicate()
	for index: int in range(out.size() - 2, -1, -1):
		path.append(out[index])
	path.append(start)
	for round: int in range(2):
		for on: bool in [true, false]:
			window.reach_preload.reach_enabled = on
			app.navigator.request_room(start, true)
			if not on:
				window.resting_pool.flush_resting()
				window.cache.drop_all()
			await HeadlessWorld.settle_quiet(self, app, 3000)
			var waited: int = Time.get_ticks_msec()
			while on and building_ahead() and Time.get_ticks_msec() - waited < 120000:
				await process_frame
			await HeadlessWorld.settle_quiet(self, app, 3000)
			var frames: PackedFloat64Array = []
			var works: PackedFloat64Array = []
			var draws: PackedFloat64Array = []
			var built0: int = window.created_count + window.reach_preload.ahead_count
			var in_steps: int = 0
			for id: String in path:
				var before: int = window.created_count + window.reach_preload.ahead_count
				var woken: int = window.resting_pool.woken_count
				var due: int = Time.get_ticks_msec() + step_ms
				app.navigator.request_room(id)
				var first: bool = true
				while first or Time.get_ticks_msec() < due:
					await process_frame
					var last: Dictionary = window.budget.last_frame
					if first:
						in_steps += window.created_count + window.reach_preload.ahead_count - before
						if HeadlessWorld.flag("steps-told"):
							print("ABSTEP %s reach=%s room=%s woken=%d frame_ms=%.1f work_ms=%.1f draw_ms=%.1f" % [label, "on" if on else "off", id,
								window.resting_pool.woken_count - woken, int(last.get("frame_usec", 0)) / 1000.0, int(last.get("work_usec", 0)) / 1000.0,
								(int(last.get("frame_usec", 0)) - int(last.get("work_usec", 0))) / 1000.0])
					if HeadlessWorld.flag("trace"):
						var port: RID = root.get_viewport_rid()
						RenderingServer.viewport_set_measure_render_time(port, true)
						print("ABFRAME %s reach=%s room=%s first=%s ran=%.0f queued=%.0f blocked=%.0f waking=%d nodes=%d cpu=%.1f gpu=%.1f setup=%.1f calls=%d objects=%d prims=%dk frame_ms=%.1f work_ms=%.1f draw_ms=%.1f built=%d views=%d resting=%d owners=%s noted=%s" % [label,
							"on" if on else "off", id, str(first), int(last.get("ran_usec", -1000)) / 1000.0, int(last.get("queued_usec", -1000)) / 1000.0,
							int(last.get("blocked_usec", -1000)) / 1000.0, window.resting_pool.waking.size(), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
							RenderingServer.viewport_get_measured_render_time_cpu(port),
							RenderingServer.viewport_get_measured_render_time_gpu(port), RenderingServer.get_frame_setup_time_cpu(),
							int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
							int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
							int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) / 1000,
							int(last.get("frame_usec", 0)) / 1000.0, int(last.get("work_usec", 0)) / 1000.0,
							(int(last.get("frame_usec", 0)) - int(last.get("work_usec", 0))) / 1000.0, window.created_count + window.reach_preload.ahead_count - before,
							window.views.size(), window.resting_pool.resting.size(), str(last.get("owners", {})), big(last.get("noted", {}))])
					first = false
					frames.append(int(last.get("frame_usec", 0)) / 1000.0)
					works.append(int(last.get("work_usec", -1)) / 1000.0)
					draws.append((int(last.get("frame_usec", 0)) - int(last.get("work_usec", 0))) / 1000.0)
			var over: int = 0
			for ms: float in frames:
				over += int(ms > 33.4)
			print("AB %s round=%d reach=%s steps=%d frames=%d frame_ms=%.1f/%.1f/%.1f work_ms=%.1f/%.1f/%.1f draw_ms=%.1f/%.1f over_33ms=%d built=%d in_step_frames=%d held=%d load=%s" % [
				label, round + 1, "on" if on else "off", path.size(), frames.size(), median(frames), median(frames, 0.9), median(frames, 1.0),
				median(works), median(works, 0.9), median(works, 1.0), median(draws), median(draws, 0.9), over,
				window.created_count + window.reach_preload.ahead_count - built0, in_steps, held(), HeadlessWorld.load_average()])

## The pipelines the renderer has been asked to compile so far, by kind: canvas/mesh/surface/draw/specialization.
func pipes() -> String:
	var parts: PackedStringArray = []
	for kind: int in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		parts.append(str(RenderingServer.get_rendering_info(kind)))
	return "/".join(parts)

## The owners of a frame that took a millisecond or more, as words.
func big(owners: Dictionary) -> String:
	var parts: PackedStringArray = []
	for owner: Variant in owners:
		if int(owners[owner]) >= 1000:
			parts.append("%s:%.1f" % [owner, int(owners[owner]) / 1000.0])
	return ",".join(parts)

## What the rooms kept built and hidden cost a frame (the cache's open question 2 (archive: instance-cache-design.md, git tag docs-archive-2026-10-21): thousands of
## rooms hidden in the tree were never tried): at the line's start, the frames standing still and with the camera
## turning, with the reach full, then with every room at rest let go of, then full again, twice over, so that the
## machine's load of the moment shows as the spread between the two measurements of one state.
func hidden_cost() -> void:
	var window: MapWindow = app.window
	app.navigator.request_room(HeadlessWorld.argument("line", "1917:20e,20s").get_slice(":", 0), true)
	for round: int in range(2):
		for full: bool in [true, false]:
			window.reach_preload.reach_enabled = full
			if not full:
				window.resting_pool.flush_resting()
			await HeadlessWorld.settle_quiet(self, app, 3000)
			var waited: int = Time.get_ticks_msec()
			while full and building_ahead() and Time.get_ticks_msec() - waited < 120000:
				await process_frame
			await HeadlessWorld.settle_quiet(self, app, 3000)
			for turning: bool in [false, true]:
				var frames: PackedFloat64Array = []
				var works: PackedFloat64Array = []
				for index: int in range(150):
					if turning:
						app.rig.yaw += 0.01
						app.rig.update_camera()
					await process_frame
					var last: Dictionary = window.budget.last_frame
					frames.append(int(last.get("frame_usec", 0)) / 1000.0)
					works.append(int(last.get("work_usec", -1)) / 1000.0)
				print("HIDDEN %s round=%d rooms_drawn=%d at_rest=%d kept=%d nodes=%d camera=%s frame_ms=%.1f/%.1f work_ms=%.1f/%.1f load=%s" % [label, round + 1,
					window.views.size(), window.resting_pool.resting.size(), window.cache.rooms_held, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
					"turning" if turning else "still", median(frames), median(frames, 0.9), median(works), median(works, 0.9), HeadlessWorld.load_average()])

## Where a room's build spends the main thread's time (RoomPhases), round each of `places` ("name:room"): the window
## relocated there with the reach off and let build what it draws, then the mean of each phase over those rooms, the
## dearest three with their own phases, and the room named built once more by itself.
func phases(places: PackedStringArray) -> void:
	var window: MapWindow = app.window
	window.reach_preload.reach_enabled = false
	for place: String in places:
		var name: String = place.get_slice(":", 0)
		var id: String = place.get_slice(":", 1)
		if not app.catalogue.rooms.has(id):
			print("PHASES %s %s: no room %s" % [label, name, id])
			continue
		window.resting_pool.flush_resting()
		window.cache.drop_all()
		var timer := RoomPhases.new()
		timer.keep_rooms = true
		window.room_phases = timer
		app.navigator.request_room(id, true)
		await HeadlessWorld.settle_quiet(self, app, 3000)
		window.room_phases = null
		var whole: PackedFloat64Array = []
		var ids: Array = timer.by_room.keys()
		var sums: Dictionary[String, int] = {}
		for room: String in ids:
			var sum: int = 0
			for usec: int in timer.by_room[room]:
				sum += usec
			sums[room] = sum
			whole.append(sum / 1000.0)
		ids.sort_custom(func(a: String, b: String) -> bool: return sums[a] > sums[b])
		print("PHASES %s %s room=%s terrain=%s rooms=%d room_ms=%.2f/%.2f/%.2f (median/p90/worst) mean_ms=[%s] load=%s" % [label, name, id,
			app.catalogue.field(id, "terrain", "FIELD"), timer.rooms, median(whole), median(whole, 0.9), median(whole, 1.0),
			timer.mean_words(), HeadlessWorld.load_average()])
		for room: String in ids.slice(0, 3):
			print("PHASES %s %s dear room=%s terrain=%s ms=%.2f [%s]" % [label, name, room, app.catalogue.field(room, "terrain", "FIELD"),
				sums[room] / 1000.0, RoomPhases.words(timer.by_room[room], 1)])
		if timer.by_room.has(id):
			print("PHASES %s %s own room=%s ms=%.2f [%s]" % [label, name, id, sums[id] / 1000.0, RoomPhases.words(timer.by_room[id], 1)])

## What the search of the rooms within reach costs (Reach), from the line's start and from Bree: the first search, which
## reads the rooms' exits, and the same again with them kept; by 40 steps and by 12.
func bench() -> void:
	for start: String in [HeadlessWorld.argument("line", "1917:20e,20s").get_slice(":", 0), "117089"]:
		for most: int in [40, 12]:
			var reach := Reach.new()
			var times: PackedStringArray = []
			for index: int in range(4):
				var began: int = Time.get_ticks_usec()
				reach.search(app.catalogue, start, most, most, 1 << 30)
				times.append("%.2f" % ((Time.get_ticks_usec() - began) / 1000.0))
			var frames: Dictionary = {}
			for id: String in reach.rooms:
				frames["%s@%d" % [app.catalogue.layout.frame_of(id), app.catalogue.layout.storey_of(id)]] = true
			print("REACH %s from=%s steps=%d rooms=%d frames_and_storeys=%d search_ms=%s" % [label, start, reach.steps, reach.rooms.size(),
				frames.size(), ",".join(times)])

## The step out of the place the load began in, three frames after the load (the retired world_surface_smoke's step to
## Weathertop's crown, 4951: 495-540 ms, body_room ~250 ms and before.other ~220 ms): the frame's owners and phases,
## and the frames after it while anything waits.
func first_step_out(id: String) -> void:
	for index: int in range(3):
		await process_frame
	var began: int = Time.get_ticks_usec()
	app.navigator.request_room(id, true)
	var took: float = (Time.get_ticks_usec() - began) / 1000.0
	await process_frame
	var budget: FrameBudget = app.window.budget
	var last: Dictionary = budget.last_frame
	print("FIRST %s room=%s call_ms=%.1f frame_ms=%.1f work_ms=%.1f owners=%s noted=%s phases=%s nodes=%+d" % [label, id, took,
		int(last.get("frame_usec", 0)) / 1000.0, int(last.get("work_usec", -1)) / 1000.0, str(last.get("owners", {})),
		str(last.get("noted", {})), str(last.get("phases", {})), int(last.get("nodes", 0))])
	for index: int in range(240):
		await process_frame
		last = budget.last_frame
		if int(last.get("frame_usec", 0)) > 30000:
			print("FIRST %s after=%d frame_ms=%.1f owners=%s noted=%s phases=%s" % [label, index + 1, int(last.get("frame_usec", 0)) / 1000.0,
				str(last.get("owners", {})), str(last.get("noted", {})), str(last.get("phases", {}))])

## The reach as the window tells it: the seconds, the steps and the rooms within them, and those of them built.
func reach_words() -> String:
	if not app.window.reach_preload.reach_enabled:
		return "off"
	var facts: Dictionary = app.window.reach_preload.reach_facts()
	return "%.1fs/%dsteps/%drooms/%dbuilt" % [float(facts.get("seconds", 0.0)), int(facts.get("steps", 0)),
		int(facts.get("rooms", 0)), int(facts.get("built", 0))]

## Whether the window still builds ahead (the reach preload).
func building_ahead() -> bool:
	return not app.window.reach_preload.reach_settled()

## The room a step from `from` leads to: the map's exit, the room the game's own step takes; "" for none.
func step_from(from: String, direction: String) -> String:
	var targets: Array[String] = ExitRule.of_room(app.catalogue.rooms, from, direction)
	for target: String in targets:
		if not MapPresentation.is_deathtrap(app.catalogue, target):
			return target
	return ""

## The legs of a line: each the rooms stepped to in turn.
func line_legs(line: String) -> Array:
	var legs: Array = []
	var at: String = line.get_slice(":", 0)
	for leg: String in line.get_slice(":", 1).split(",", false):
		var direction: String = str(LETTERS.get(leg.right(1), ""))
		var rooms: Array[String] = []
		for index: int in range(int(leg.left(leg.length() - 1))):
			var next: String = step_from(at, direction)
			if next.is_empty():
				break
			rooms.append(next)
			at = next
		legs.append(rooms)
	return legs

## The legs of a route: from each stop to the next by the shortest way; a leg is what one would type at once, so each
## run of steps one way is a leg.
func route_legs(stops: PackedStringArray) -> Array:
	var path: Array[String] = []
	for index: int in range(1, stops.size()):
		path.append_array(way_to(stops[index - 1], stops[index]))
	var legs: Array = []
	var at: String = stops[0]
	var way: String = ""
	for id: String in path:
		var taken: String = ""
		for direction: String in DIRECTIONS:
			if id in ExitRule.of_room(app.catalogue.rooms, at, direction):
				taken = direction
				break
		if taken != way or legs.is_empty():
			var fresh: Array[String] = []
			legs.append(fresh)
			way = taken
		(legs[legs.size() - 1] as Array[String]).append(id)
		at = id
	return legs

## A walk at random: each step a leg of its own (nothing is typed ahead of a walk whose way is not known).
func random_legs(start: String, steps: int, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var legs: Array = []
	var at: String = start
	var before: String = ""
	for index: int in range(steps):
		var choices: Array[String] = []
		for direction: String in DIRECTIONS:
			var next: String = step_from(at, direction)
			if not next.is_empty() and next != before and next != at:
				choices.append(next)
		if choices.is_empty() and not before.is_empty():
			choices.append(before)
		if choices.is_empty():
			break
		var chosen: String = choices[rng.randi_range(0, choices.size() - 1)]
		var leg: Array[String] = [chosen]
		legs.append(leg)
		before = at
		at = chosen
	return legs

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

## Whether a room stands built, drawn or kept hidden.
func stands(id: String) -> bool:
	var window: MapWindow = app.window
	return (window.views.has(id) and not window._stale.has(id)) or window.resting_pool.kept_view(id) != null

## The rooms the window holds built: drawn, at rest and in the frames kept.
func held() -> int:
	return app.window.views.size() + app.window.resting_pool.resting.size() + app.window.cache.rooms_held

## The owner a frame's time over the base is put down to: its largest owner, or the part no owner claimed.
func owner_of(last: Dictionary) -> String:
	var best: String = "draw_or_other"
	var most: int = 0
	var claimed: int = 0
	for group: String in ["owners", "noted"]:
		var owners: Dictionary = last.get(group, {})
		for owner: Variant in owners:
			claimed += int(owners[owner])
			if int(owners[owner]) > most:
				most = int(owners[owner])
				best = str(owner)
	# A frame whose owners explain less than a third of it was the renderer's, the display's or the machine's.
	return best if claimed * 3 >= int(last.get("frame_usec", 0)) else "draw_or_other"

static func median(values: PackedFloat64Array, share: float = 0.5) -> float:
	if values.is_empty():
		return 0.0
	var sorted: PackedFloat64Array = values.duplicate()
	sorted.sort()
	return sorted[mini(sorted.size() - 1, int(sorted.size() * share))]

func walk(name: String, start: String, legs: Array) -> void:
	var window: MapWindow = app.window
	if not app.catalogue.rooms.has(start):
		print("WALK %s %s: no room %s" % [label, name, start])
		return
	# What the rooms built from here on cost the main thread, each (RoomPhases): a room built in steps counts what the
	# main thread did of it when it was begun; what laying its plan cost is `fill`'s (the frames' owners).
	var timer := RoomPhases.new()
	timer.keep_rooms = true
	window.room_phases = timer
	app.navigator.request_room(start, true)
	var stood_at: int = Time.get_ticks_msec()
	var built_before: int = window.created_count + ahead_built()
	await HeadlessWorld.settle_quiet(self, app, 3000)
	var stand_most: int = int(float(HeadlessWorld.argument("stand-s", "60")) * 1000.0)
	while building_ahead() and Time.get_ticks_msec() - stood_at < stand_most:
		await process_frame
	var stand_ms: int = Time.get_ticks_msec() - stood_at
	var stand_built: int = window.created_count + ahead_built() - built_before
	# The idle frame: the lower quarter of the frames standing, so that a frame that still built something is left out.
	var idle: PackedFloat64Array = []
	for index: int in range(40):
		await process_frame
		idle.append(int(window.budget.last_frame.get("frame_usec", 0)) / 1000.0)
	var base: float = median(idle, 0.25)
	print("STAND %s %s room=%s stand_ms=%d stand_built=%d base_ms=%.1f held=%d reach=%s static_mb=%.0f rss_mb=%.0f room_main_ms=%s [%s] %s" % [label, name, start, stand_ms,
		stand_built, base, held(), reach_words(), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, rss_mb(),
		room_main_ms(timer), timer.mean_words(), plans_words()])
	timer.clear()
	var step_times: PackedFloat64Array = []
	var step_works: PackedFloat64Array = []
	var step_frames: PackedFloat64Array = []
	var ready: PackedFloat64Array = []
	var built_in_steps: int = 0
	var built_in_step_most: int = 0
	var arrived_built: int = 0
	var steps: int = 0
	var frames: int = 0
	var hitches: int = 0
	var hitch_ms: float = 0.0
	var owners: Dictionary = {}
	var step_owners: Dictionary = {}
	var phase_sums: Dictionary = {}
	var phase_frames: int = 0
	var built0: int = window.created_count + ahead_built()
	var woken0: int = window.resting_pool.woken_count
	var all_frames: PackedFloat64Array = []
	var over_33: int = 0
	for leg: Array[String] in legs:
		# The leg's moves typed at once, as the game hears of them (CommandSink.send() tells the navigator
		# of every line sent; its MoveQueue gives the window the rooms of their line).
		if hint:
			var from: String = app.body_view.body_room
			for id: String in leg:
				for direction: String in DIRECTIONS:
					if id in ExitRule.of_room(app.catalogue.rooms, from, direction):
						app.navigator.move_sent(direction)
						break
				from = id
		for id: String in leg:
			steps += 1
			var stood: bool = stands(id)
			arrived_built += int(stood)
			# The step: taken as the frame begins (this resumes on process_frame), so the frame it is in is the step's.
			var created: int = window.created_count + ahead_built()
			var began: int = Time.get_ticks_usec()
			app.navigator.request_room(id)
			var took: float = (Time.get_ticks_usec() - began) / 1000.0
			var wanted: int = window.desired.size()
			var there: int = 0
			# Built: drawn, or at rest and about to be taken back as it is (the window wakes those a few a frame).
			for room: String in window.desired:
				there += int((window.views.has(room) and not window._stale.has(room)) or window.resting_pool.resting.has(room))
			# The room stepped into is built by the step where it did not stand: it does not count as ready.
			if not stood:
				there -= 1
			var due: int = began / 1000 + step_ms
			await process_frame
			var last: Dictionary = window.budget.last_frame
			var in_step: int = window.created_count + ahead_built() - created
			built_in_steps += in_step
			built_in_step_most = maxi(built_in_step_most, in_step)
			step_times.append(took)
			for group: String in ["owners", "noted"]:
				var parts: Dictionary = last.get(group, {})
				for owner: Variant in parts:
					step_owners[str(owner)] = int(step_owners.get(str(owner), 0)) + int(parts[owner])
			step_works.append(int(last.get("work_usec", -1)) / 1000.0)
			step_frames.append(int(last.get("frame_usec", 0)) / 1000.0)
			ready.append(100.0 * there / maxi(wanted, 1))
			var since: int = window.created_count + ahead_built()
			var step_hitches: int = 0
			frames += 1
			var first: bool = true
			while first or Time.get_ticks_msec() < due:
				if not first:
					await process_frame
					last = window.budget.last_frame
					frames += 1
				first = false
				var ms: float = int(last.get("frame_usec", 0)) / 1000.0
				all_frames.append(ms)
				over_33 += int(ms > 33.4)
				if last.has("phases"):
					phase_frames += 1
					var parts: Dictionary = last["phases"]
					for part: String in parts:
						phase_sums[part] = int(phase_sums.get(part, 0)) + int(parts[part])
				if ms > 16.0 and ms > base + 8.0:
					hitches += 1
					step_hitches += 1
					hitch_ms += ms - base
					var owner: String = owner_of(last)
					var entry: Array = owners.get(owner, [0, 0.0])
					owners[owner] = [int(entry[0]) + 1, float(entry[1]) + ms - base]
			if HeadlessWorld.flag("steps-told"):
				print("STEP %s %s %d room=%s built_in_step=%d step_ms=%.2f work_ms=%.1f frame_ms=%.1f ready=%d/%d arrived_built=%d built_since=%d hitches=%d pending=%d" % [
					label, name, steps, id, in_step, took, step_works[step_works.size() - 1], step_frames[step_frames.size() - 1], there,
					wanted, int(stood), window.created_count + ahead_built() - since, step_hitches, window.pending.size()])
	var names: Array = owners.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return float(owners[a][1]) > float(owners[b][1]))
	var words: PackedStringArray = []
	for owner: String in names.slice(0, 6):
		words.append("%s:%d/%.0fms" % [owner, int(owners[owner][0]), float(owners[owner][1])])
	var step_names: Array = step_owners.keys()
	step_names.sort_custom(func(a: String, b: String) -> bool: return int(step_owners[a]) > int(step_owners[b]))
	var step_words: PackedStringArray = []
	for owner: String in step_names.slice(0, 9):
		step_words.append("%s:%.2f" % [owner, int(step_owners[owner]) / 1000.0 / maxi(steps, 1)])
	var phase_words: PackedStringArray = []
	for part: String in phase_sums:
		phase_words.append("%s:%.1f" % [part, int(phase_sums[part]) / 1000.0 / maxi(phase_frames, 1)])
	var least: float = 100.0
	for share: float in ready:
		least = minf(least, share)
	print("WALK %s %s steps=%d built_in_step_frames=%d (most %d) step_ms=%.2f/%.2f/%.2f step_work_ms=%.1f/%.1f step_frame_ms=%.1f/%.1f base_ms=%.1f frames=%d hitches=%d hitch_ms=%.0f owners=[%s] ready=%.0f/%.0f%% arrived_built=%d/%d built=%d woken=%d held=%d reach=%s static_mb=%.0f rss_mb=%.0f stand_ms=%d stand_built=%d load=%s step_owners_ms=[%s] long_frames=%d phases_ms=[%s] room_main_ms=%s %s frame_ms=%.1f/%.1f/%.1f over_33ms=%d" % [
		label, name, steps, built_in_steps, built_in_step_most, median(step_times), median(step_times, 0.9), median(step_times, 1.0),
		median(step_works), median(step_works, 1.0), median(step_frames), median(step_frames, 1.0), base, frames, hitches, hitch_ms,
		",".join(words), median(ready), least, arrived_built, steps, window.created_count + ahead_built() - built0,
		window.resting_pool.woken_count - woken0, held(), reach_words(), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, rss_mb(),
		stand_ms, stand_built, HeadlessWorld.load_average(), ",".join(step_words), phase_frames, ",".join(phase_words), room_main_ms(timer), plans_words(),
		median(all_frames), median(all_frames, 0.9), median(all_frames, 1.0), over_33])
	print("NODES %s %s nodes=%d objects=%d static_mb=%.0f rss_mb=%.0f" % [label, name, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_COUNT)), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, rss_mb()])
	if window.mobs != null:
		var counters: Dictionary = window.mobs.counters
		var groups: Array[Node] = get_nodes_in_group(RoomMobs.TREE_GROUP)
		var standing: int = 0
		var bodied: int = 0
		for group: Node in groups:
			for holder: Node in group.get_children():
				standing += 1
				bodied += 1 if holder.get_child_count() > 0 else 0
		print("MOBS %s %s rooms_with_mobs=%d holders=%d bodies=%d unplaced=%d plan_ms_per_room=%.3f body_ms=%.2f (most %.1f) standing_now=%d in %d rooms, bodied_now=%d waiting=%d rig_pool=%d" % [
			label, name, int(counters["rooms"]), int(counters["holders"]), int(counters["bodies"]), int(counters["unplaced"]),
			float(counters["build_usec"]) / 1000.0 / maxf(float(counters["rooms"]), 1.0),
			float(counters["body_usec"]) / 1000.0 / maxf(float(counters["bodies"]), 1.0), float(counters["body_most_usec"]) / 1000.0,
			standing, groups.size(), bodied, window.mobs.waiting(), window.mobs.rigs.held()])
	window.room_phases = null

## What a room cost the main thread, of those `timer` saw, in milliseconds: mean/median/p90/worst.
func room_main_ms(timer: RoomPhases) -> String:
	var sum: int = 0
	for usec: int in timer.total:
		sum += usec
	var each: PackedFloat64Array = []
	for id: String in timer.by_room:
		var room: int = 0
		for usec: int in timer.by_room[id]:
			room += usec
		each.append(room / 1000.0)
	var worst: String = ""
	var worst_usec: int = 0
	for id: String in timer.by_room:
		var room: int = 0
		for usec: int in timer.by_room[id]:
			room += usec
		if room > worst_usec:
			worst_usec = room
			worst = id
	return "%.2f/%.2f/%.2f/%.2f(%s)" % [sum / 1000.0 / maxi(timer.rooms, 1), median(each), median(each, 0.9), median(each, 1.0), worst]

## The rooms built in steps so far (RoomPlans): handed to a worker / laid from its plan / finished on the main thread
## before it came / bands made again for a piece of the kit / waiting now.
func plans_words() -> String:
	var plans: RoomPlans = app.window.plans
	var window: MapWindow = app.window
	return "plans=%d/%d/%d/%d/%d(most %d) spaces=%d/%d/%d/%d" % [plans.started, plans.laid, plans.finished_at_once, plans.missed_bands,
		plans.pending(), plans.waiting_most, window.local_spaces.spaces_built, window.local_spaces.spaces_in_steps, window.local_spaces.spaces_ahead_built, window.local_spaces.spaces_rested]

## The rooms the window built ahead and out of sight, which it counts apart from those it built to draw.
func ahead_built() -> int:
	return app.window.reach_preload.ahead_count
