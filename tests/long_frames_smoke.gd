# tier: nightly
extends "res://tests/test_support.gd"

# The long frames near the bigger places (archive: tasks/igpu-rerun/TASK.md (git tag docs-archive-2026-10-21), "followups: the long frames, 2026-10-02"):
# a walk up to Bree, in, round it and out, then the same at Fornost, then Bree again, in the game on adra.xml with the
# shipped layers, the window's own frames running, a step every PACE frames whatever the window still has to build,
# and a room budget set small by hand so that frames are evicted and built again on the way. It holds:
#
#   - no frame of the walk takes the main thread more than LONG_MS, and the median step's frame at most STEP_MS: by
#     the thread's own clock (the time it ran: /proc/thread-self/schedstat), so that a busy machine does not fail
#     it; by the wall clock where the system has no such clock;
#   - the eviction is spread: the budget did evict (the walk is made to), and no frame freed more than
#     MapWindow.FREE_MOST of the nodes evicted;
#   - an eviction rebuilds nothing still wanted: no room the window held and went on wanting was built a second time,
#     except the one case ARCH.15 owes: a room that freed a side the window did not show, and now shows it again, is built
#     again for that side (MapWindow.side_stale(), counted per room in rebuilt_for_sides_rooms); any other rebuild fails;
#   - nothing is built whole in a step: the step into a town not kept builds at most a few of its spaces' roots, the
#     rest left to the frames, and its level and rooms come over the frames after;
#   - a place built over many frames says so (MapWindow.building_place, place_built);
#   - the low-water drop: everything not pinned let go of at once is freed over frames, FREE_MOST nodes a frame at
#     most, the rooms drawn untouched and none built;
#   - the walk's longest frame, if it is a long one by FrameBudget's measure (LONG_FRAME_USEC), names an owner
#     (FrameBudget's attribution: its top owners, not "no owner").
#
#   ./run.sh --headless --script tests/long_frames_smoke.gd -- --map=$(tools/store_paths.py map)
#
# Map tier, serial (it reads clocks). The walk's route is tools/long_frames_probe.gd's, which gives the numbers.

const MapSource = preload("res://tests/map_source.gd")
const DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]
## A room of each town, which finds its space (space_holding()).
const BREE_ROOM: String = "mume:5449420"
const FORNOST_ROOM: String = "mume:2205711"
## Frames between two steps: a run, not waiting for the window.
const PACE: int = 6
## The most a frame may take the main thread, and the median step's frame, in milliseconds.
const LONG_MS: float = 250.0
const STEP_MS: float = 50.0
## The rooms the cache may hold with the window's own, set by hand: under the world's window and two towns' together.
const BUDGET_ROOMS: int = 400

var failed: bool = false
var app: MapExplorer
var window: MapWindow
var clocked: bool = FileAccess.file_exists(FrameBudget.SCHEDSTAT)
## Each frame's time on the main thread (ran, or the wall clock's), and the step frames' apart.
var frame_ms: PackedFloat64Array = []
var step_ms: PackedFloat64Array = []
var worst: Dictionary = {"ms": 0.0}
var freed_most: int = 0
var built_most: int = 0
var spaces_in_step_most: int = 0
var rebuilt_wanted: Array[String] = []
var notices: Array[String] = []
var built_notices: Array[String] = []
## The rooms the window held last frame, by id: the view's instance id.
var _held: Dictionary[String, int] = {}
var _freed_seen: int = 0
var _built_seen: int = 0

func _initialize() -> void:
	call_deferred("run")

func thread_ran_usec() -> int:
	var file := FileAccess.open(FrameBudget.SCHEDSTAT, FileAccess.READ)
	return file.get_line().get_slice(" ", 0).to_int() / 1000 if file != null else Time.get_ticks_usec()

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.initial_reference = "local:117089"
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	if app.catalogue == null:
		push_error("long_frames_smoke: the map did not load: " + app.contexts.ui.notice())
		end_test(1)
		return
	window = app.window
	window.budget.log_path = ""
	await settle_scene()
	# The budget by hand, small: the walk must evict.
	window.follow_memory = false
	window.cache.set_budget(48, BUDGET_ROOMS)
	window.building_place.connect(func(place: String, _rooms: int) -> void: notices.append(place))
	window.place_built.connect(func(place: String, _rooms: int, _ms: int) -> void: built_notices.append(place))
	var evicted_before: int = window.cache.evicted
	var bree: StringName = space_holding(app.catalogue.layout, BREE_ROOM)
	await visit(bree, 14, 40)
	await visit(space_holding(app.catalogue.layout, FORNOST_ROOM), 14, 40)
	await visit(bree, 14, 20)
	report()
	var counters: Dictionary = window.cache.counters()
	check(int(counters["evicted"]) > evicted_before and int(counters["waves"]) >= 1,
		"the walk evicted frames (%d, in %d evictions, the largest of %d rooms)" % [int(counters["evicted"]) - evicted_before,
		int(counters["waves"]), int(counters["wave_rooms_most"])])
	check(freed_most <= MapWindow.FREE_MOST, "no frame freed more than %d of the nodes evicted (%d)" % [MapWindow.FREE_MOST, freed_most])
	check(rebuilt_wanted.is_empty(), "no room the window held and went on wanting was built again: %s" % [rebuilt_wanted.slice(0, 6)])
	check(spaces_in_step_most <= 4, "a step builds only the spaces the body is at or whose room stands already, the rest in the frames after (%d at most)" % spaces_in_step_most)
	var sorted: PackedFloat64Array = frame_ms.duplicate()
	sorted.sort()
	var steps: PackedFloat64Array = step_ms.duplicate()
	steps.sort()
	check(float(worst["ms"]) <= LONG_MS, "no frame took the main thread more than %.0f ms (the worst %.1f ms, at %s: %s)" % [LONG_MS,
		float(worst["ms"]), str(worst.get("at", "")), str(worst.get("top", ""))])
	# The header's last line: a long frame by FrameBudget's own measure (LONG_FRAME_USEC) names what took it.
	var long_came: bool = float(worst["ms"]) * 1000.0 > FrameBudget.LONG_FRAME_USEC
	check(not long_came or (not str(worst.get("top", "")).is_empty() and str(worst.get("top", "")) != "no owner"),
		("the walk's longest frame, a long one (%.1f ms at %s), names an owner: %s" % [float(worst["ms"]), str(worst.get("at", "")), str(worst.get("top", ""))])
		if long_came else "no frame of the walk was long by FrameBudget's measure (the worst %.1f ms): no owner to name" % float(worst["ms"]))
	check(steps[steps.size() / 2] <= STEP_MS, "the median step's frame is at most %.0f ms (%.1f)" % [STEP_MS, steps[steps.size() / 2]])
	check(notices.has("Old East Road") or notices.size() >= 2, "a place built over many frames says so: %s" % [notices])
	check(built_notices.size() >= 1 and built_notices.size() <= notices.size(), "and says when it is built: %s" % [built_notices])
	await low_water()
	print("long_frames_smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func report() -> void:
	var sorted: PackedFloat64Array = frame_ms.duplicate()
	sorted.sort()
	var steps: PackedFloat64Array = step_ms.duplicate()
	steps.sort()
	print("WALK frames=%d clock=%s ms_median=%.1f ms_p99=%.1f ms_worst=%.1f step_median=%.1f step_worst=%.1f built_most=%d freed_most=%d spaces_in_step_most=%d cache=%s notices=%s" % [
		sorted.size(), "thread" if clocked else "wall", sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.99)],
		sorted[sorted.size() - 1], steps[steps.size() / 2], steps[steps.size() - 1], built_most, freed_most, spaces_in_step_most,
		str(window.cache.counters()), str(notices)])

func settle_scene() -> void:
	var quiet: int = 0
	var frames: int = 0
	while frames < 3000 and quiet < 30:
		await process_frame
		frames += 1
		var busy: bool = not window.settled() or window.surround.building or window.horizon.building \
			or app.world_terrain.progress().y > 0
		quiet = 0 if busy else quiet + 1

## The rooms a room's exits lead to.
func way_targets(id: String) -> Array[String]:
	var result: Array[String] = []
	for direction: String in DIRECTIONS:
		result.append_array(ExitRule.of_room(app.catalogue.rooms, id, direction))
	return result

func way_to(from: String, to: String) -> Array[String]:
	var catalogue: MapCatalogue = app.catalogue
	var came: Dictionary[String, String] = {from: ""}
	var queue: Array[String] = [from]
	var head: int = 0
	while head < queue.size() and not came.has(to):
		var here: String = queue[head]
		head += 1
		for target: String in way_targets(here):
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

## A room of the world `steps` steps from `anchor` by ways that lead back, not through the place itself.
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

func choose_inside(here: String, visits: Dictionary[String, int], space: StringName) -> String:
	var layout: MapLayout = app.catalogue.layout
	var best: String = ""
	var least: int = 1 << 30
	for target: String in way_targets(here):
		if MapPresentation.is_deathtrap(app.catalogue, target) or not here in way_targets(target):
			continue
		var at: StringName = layout.space_of(target)
		if at != space and not SpaceNesting.within(layout, at, space):
			continue
		if int(visits.get(target, 0)) < least:
			least = int(visits.get(target, 0))
			best = target
	return best

## Up to the place, in, round it, out and away.
func visit(space: StringName, approach_steps: int, inside_steps: int) -> void:
	var record: Dictionary = app.catalogue.layout.space(space)
	check(not record.is_empty(), "the space %s is laid out" % space)
	if record.is_empty():
		return
	var front: Dictionary = app.catalogue.layout.front_way(space)
	var anchor: String = str(front.get("room", ""))
	var entrance: String = str(front.get("to", ""))
	var start: String = far_room(anchor, approach_steps, space)
	var approach: Array[String] = way_to(start, anchor)
	# A relocation, and the window left to settle: not part of the walk's frames (the window is built anew there).
	app.navigator.request_room(start, true)
	await settle_scene()
	_held.clear()
	_freed_seen = window.cache.freed
	_built_seen = window.created_count
	for id: String in approach:
		await step(id)
	check(app.body_view.body_room == anchor, "the walk came to %s's anchor %s" % [space, anchor])
	if app.body_view.body_room != anchor:
		return
	await step(entrance)
	check(window.active_frame == space, "and into its frame")
	var visits: Dictionary[String, int] = {entrance: 1}
	for index: int in range(inside_steps):
		var next: String = choose_inside(app.body_view.body_room, visits, space)
		if next.is_empty():
			break
		visits[next] = int(visits.get(next, 0)) + 1
		await step(next)
	for id: String in way_to(app.body_view.body_room, entrance):
		await step(id)
	await step(anchor)
	approach.reverse()
	for id: String in approach.slice(1, 6):
		await step(id)
	for index: int in range(40):
		await frame("")

## One step, then PACE frames; the step's own frame told apart.
func step(id: String) -> void:
	var spaces_before: int = window.local_spaces.spaces_built
	var ran: int = thread_ran_usec()
	app.navigator.request_room(id)
	var step_usec: int = thread_ran_usec() - ran
	spaces_in_step_most = maxi(spaces_in_step_most, window.local_spaces.spaces_built - spaces_before)
	for index: int in range(PACE):
		await frame(id, step_usec if index == 0 else -1)

## One frame: its time on the main thread (with the step taken before it, `step_usec`), the nodes the cache freed
## in it, the rooms built in it, and whether a room still wanted was built again.
func frame(id: String, step_usec: int = -1) -> void:
	var ran: int = thread_ran_usec()
	var side_rebuilds_before: Dictionary = window.rebuilt_for_sides_rooms.duplicate()
	await process_frame
	var ms: float = (thread_ran_usec() - ran + maxi(step_usec, 0)) / 1000.0
	frame_ms.append(ms)
	if step_usec >= 0:
		step_ms.append(ms)
	if ms > float(worst["ms"]):
		var last: Dictionary = window.budget.last_frame
		var top: Array = last.get("top", [])
		if top.is_empty():
			top = window.budget.top_owners(last.get("phases", {}))
		worst = {"ms": ms, "at": id, "top": FrameBudget.told(top)}
	freed_most = maxi(freed_most, window.cache.freed - _freed_seen)
	_freed_seen = window.cache.freed
	built_most = maxi(built_most, window.created_count - _built_seen)
	_built_seen = window.created_count
	# A room held last frame and wanted still, whose view is another now, was built again though nothing asked for it.
	var wanted: Dictionary[String, bool] = {}
	for room: String in window.desired:
		wanted[room] = true
	var held: Dictionary[String, int] = {}
	for room: String in window.views:
		var view: int = window.views[room].get_instance_id()
		held[room] = view
		if _held.has(room) and _held[room] != view and wanted.has(room) and not room in rebuilt_wanted \
				and window.rebuilt_for_sides_rooms.get(room, 0) == side_rebuilds_before.get(room, 0):
			rebuilt_wanted.append(room)
	# Only within one frame and storey: another's rooms are other rooms.
	_held = held

## The machine short of memory: everything not pinned is let go of at once (MemoryBudget.apply() with `low`), and
## freed over the frames after, a bounded number a frame, with nothing the window draws touched.
func low_water() -> void:
	print("The low-water drop")
	# Something to drop: Fornost's frame and Bree's, kept from the walk, and a generous budget again first.
	window.cache.set_budget(48, 4000)
	var bree_front: Dictionary = app.catalogue.layout.front_way(space_holding(app.catalogue.layout, BREE_ROOM))
	app.navigator.request_room(str(bree_front.get("room", "")), true)
	await settle_scene()
	app.navigator.request_room(str(bree_front.get("to", "")))
	await settle_scene()
	var held_before: int = window.cache.rooms_held
	var views_before: int = window.views.size()
	var built_before: int = window.created_count
	var ids: Dictionary[String, int] = {}
	for room: String in window.views:
		ids[room] = window.views[room].get_instance_id()
	check(held_before > 100, "frames are kept before the drop (%d rooms)" % held_before)
	# With nothing pinned, as after a jump far away: the world's window kept goes too, some three hundred nodes.
	var none: Array[StringName] = []
	window.cache.pin(none)
	var done: Dictionary = MemoryBudget.apply(window.cache, {"rooms": 4000, "low": true})
	window._free_fast = bool(done["low"])
	var waiting: int = window.cache.evicting_count()
	check(int(done["evicted"]) >= 1 and waiting > 100, "under the low-water mark everything not pinned is let go of: %d frames, %d nodes to free" % [
		int(done["evicted"]), waiting])
	check(window.cache.entries.is_empty(), "nothing is kept any more")
	var most: int = 0
	var frames: int = 0
	var worst_ms: float = 0.0
	var seen: int = window.cache.freed
	while window.cache.evicting_count() > 0 and frames < 2000:
		var ran: int = thread_ran_usec()
		await process_frame
		worst_ms = maxf(worst_ms, (thread_ran_usec() - ran) / 1000.0)
		most = maxi(most, window.cache.freed - seen)
		seen = window.cache.freed
		frames += 1
	check(window.cache.evicting_count() == 0 and frames > waiting / MapWindow.FREE_MOST - 2,
		"they are freed over frames, not in one (%d nodes in %d frames)" % [waiting, frames])
	check(most <= MapWindow.FREE_MOST, "at most %d nodes a frame (%d)" % [MapWindow.FREE_MOST, most])
	check(worst_ms <= LONG_MS, "no frame of it took the main thread more than %.0f ms (%.1f)" % [LONG_MS, worst_ms])
	var same: bool = window.views.size() == views_before
	for room: String in ids:
		same = same and window.views.has(room) and window.views[room].get_instance_id() == ids[room]
	check(same and window.created_count == built_before, "the rooms drawn stand as they stood and none was built (%d rooms)" % views_before)
	window._free_fast = false
