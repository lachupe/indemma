# tier: nightly serial
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const FOREST: Dictionary[String, String] = {"old forest road": "8778", "old forest": "6321"}
const BREE_ROOM: String = "mume:5449420"
const ROUTE_STEPS: int = 24
const FRAMES_A_SECOND: int = 60
const WALK_FRAMES: int = 15
const RUN_FRAMES: int = 7
const SETTLE_SECONDS: float = 300.0
const LOAD_QUIET: float = 4.0

var failed: bool = false
var app: MapExplorer
var window: MapWindow

func check(condition: bool, message: String) -> void:
	checks_run += 1
	failed = failed or not condition
	print(("  ok: " if condition else "FAILED CHECK: ") + message)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, SETTLE_SECONDS, "the map load"):
		return
	window = app.window
	window.follow_memory = false
	window.reach_preload.reach_enabled = true
	Engine.max_fps = FRAMES_A_SECOND
	var places: Dictionary[String, String] = FOREST.duplicate()
	places["bree"] = str(app.catalogue.layout.front_way(space_holding(app.catalogue.layout, BREE_ROOM)).get("to", ""))
	for place: String in places:
		var start: String = places[place]
		if not await arrive(start, true):
			break
		standing(place)
		var route: Array[String] = route_from(start)
		check(route.size() >= ROUTE_STEPS / 2, "%s: a route of %d steps" % [place, route.size()])
		await settled_steps(place, route)
		await walk(place + ", settled, then walked", start, route, WALK_FRAMES, false, true)
		await walk(place + ", walked at once", start, route, WALK_FRAMES, false, false)
		await walk(place + ", settled, then a typed walk", start, route, WALK_FRAMES, true, true)
		await walk(place + ", settled, then a typed run", start, route, RUN_FRAMES, true, true)
		await walk(place + ", a typed run at once", start, route, RUN_FRAMES, true, false)
	print("reach_near_smoke: %s" % ("FAILED" if failed else "passed"))
	end_test(1 if failed else 0)

func settle_reach() -> bool:
	return await await_until(func() -> bool:
		return window.settled() and window.reach_preload.reach_settled() and not window.horizon.building, SETTLE_SECONDS, "the reach settling")

func arrive(start: String, whole: bool) -> bool:
	window.hint_line([])
	window.resting_pool.flush_resting()
	window.cache.drop_all()
	app.navigator.request_room(start, true)
	window.ladder.drop_all()
	window.resting_pool.flush_resting()
	window.cache.drop_all()
	window.reach_preload.replan_reach()
	if whole:
		return await settle_reach()
	return await await_until(func() -> bool: return window.settled(), SETTLE_SECONDS, "the window settling")

func shown_from(id: String) -> Array[String]:
	return window.window_rooms(id, window.reach_for(id) * Grid.SIZE).filter(func(room: String) -> bool:
		return app.catalogue.drawn(room) and StoreyRead.drawn_with(app.catalogue.layout, room, id))

func near_shown() -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	var reach: Reach = window.reach_preload.reach
	for id: String in reach.rooms:
		if reach.depth[id] > ReachPreload.CRITICAL_STEPS:
			break
		for room: String in shown_from(id):
			found[room] = true
	return found

func ready(id: String) -> bool:
	if window.views.has(id) and not window.stale(id):
		return true
	var kept: MapRoomView = window.resting_pool.kept_view(id)
	return kept != null and not kept.plan_pending

func held_ahead() -> Array[String]:
	var held: Array[String] = []
	held.assign(window.resting_pool.resting.keys())
	for entry: FrameCache.Entry in window.cache.entries.values():
		for id: String in entry.state.resting:
			held.append(id)
	return held

func standing(place: String) -> void:
	var near: Dictionary[String, bool] = near_shown()
	var missing: Array[String] = []
	for id: String in near:
		if not ready(id):
			missing.append(id)
	check(missing.is_empty() and near.size() >= window.desired.size(), "%s: every room a step within %d shows stands, %d rooms (missing %s)" % [
		place, ReachPreload.CRITICAL_STEPS, near.size(), missing.slice(0, 8)])
	var held: Array[String] = held_ahead()
	var beyond: int = 0
	for id: String in held:
		beyond += int(not near.has(id) and not window.reach_preload.entry_room(id))
	print("COUNT %s: %d rooms in reach, %d held ahead after the arrival, %d drawn" % [place, window.reach_preload.reach.rooms.size(), held.size(),
		window.views.size()])
	check(beyond == 0, "%s: no room is built ahead that no near step and no entry shows (%d of %d)" % [place, beyond, held.size()])

func route_from(start: String) -> Array[String]:
	var reach: Reach = window.reach_preload.reach
	var layout: MapLayout = app.catalogue.layout
	var before: Dictionary[String, String] = {start: ""}
	var steps: Dictionary[String, int] = {start: 0}
	var queue: Array[String] = [start]
	var last: String = start
	while not queue.is_empty():
		var here: String = queue.pop_front()
		if steps[here] >= ROUTE_STEPS:
			continue
		for target: String in reach.next_of(here):
			if not before.has(target) and layout.frame_of(target) == layout.frame_of(start) and window.key_storey(target) == window.key_storey(start):
				before[target] = here
				steps[target] = steps[here] + 1
				queue.append(target)
				if steps[target] > steps[last]:
					last = target
	var route: Array[String] = []
	while last != start:
		route.push_front(last)
		last = before[last]
	return route

func nearest_missing() -> float:
	var layout: MapLayout = app.catalogue.layout
	var nearest: float = INF
	for room: String in window.desired:
		if not ready(room):
			var apart: Vector2 = (layout.centre_of(room) - layout.centre_of(window.current)).abs()
			nearest = minf(nearest, maxf(apart.x, apart.y))
	return nearest

func not_ready_at(id: String) -> int:
	app.navigator.request_room(id, false)
	var missing: int = 0
	for room: String in window.desired:
		missing += int(not ready(room))
	return missing

func settled_steps(place: String, route: Array[String]) -> void:
	var missing: int = 0
	for id: String in route.slice(0, ReachPreload.CRITICAL_STEPS * 2):
		missing += not_ready_at(id)
		if not await settle_reach():
			return
	check(missing == 0, "%s: with the reach settled between the steps every room a step shows stood before it (%d not)" % [place, missing])

func walk(what: String, start: String, route: Array[String], frames: int, typed: bool, whole: bool) -> void:
	if not await arrive(start, whole):
		return
	if typed:
		window.hint_line(route)
	var missing: PackedInt32Array = []
	var stood: int = 0
	var total: int = 0
	var nearest: float = INF
	for id: String in route:
		stood += int(ready(id))
		missing.append(not_ready_at(id))
		total += missing[-1]
		nearest = minf(nearest, nearest_missing())
		for frame: int in range(frames):
			await process_frame
	window.hint_line([])
	print("COUNT %s: %d rooms not ready in %d steps, the nearest %.1f cells away, by step %s" % [what, total, route.size(), nearest, missing])
	var load: float = machine_load()
	if whole and frames == WALK_FRAMES:
		if load >= 0.0 and load <= LOAD_QUIET:
			check(total == 0, "%s: every room a step shows stood before it (%d not)" % [what, total])
		else:
			print("  (not held, the machine's load is %.1f: %d rooms not ready)" % [load, total])
	if not await settle_reach():
		return
	var undrawn: Array[String] = window.desired.filter(func(id: String) -> bool: return not window.views.has(id))
	check(undrawn.is_empty(), "%s: once settled every room the window wants is drawn (not %s)" % [what, undrawn])
	check(stood == route.size(), "%s: the room stepped into stood before every step (%d of %d)" % [what, stood, route.size()])
