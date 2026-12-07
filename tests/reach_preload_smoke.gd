# tier: nightly serial
extends "res://tests/test_support.gd"

# The reach preload (TODO P.13, docs/current/world-streaming.md, "The reach preload"), in the game itself on the real map: "I would try to
# preload and stream as much as possible in advance. Imagine spamming on the road like 20e s 20e s 20e"; "You have to
# preload a radius of rooms where you can land within the next X seconds." (the user). The map and the shipped overlay
# layers alone (MapSource), never data/world_overlay.json.
#
#   ./run.sh --headless --script tests/reach_preload_smoke.gd -- --map=$(tools/store_paths.py map) [--cases=a,b]
#
# By counts, and once by the clock (the test is `serial` in tests/tiers.txt). The reach is on for the test's window
# whatever the environment says (INDEMMA_REACH=off switches it off for a run) and the budget is set by hand, small: a
# full reach is a thousand rooms and more.
#   - search: Reach by itself on the map -- nearest first, a step is an exit, a one-way exit leads on and not back, a
#     door is passable, no deathtrap, cut by the rooms given and never under the least;
#   - queue: MoveQueue -- the moves sent are the rooms of their line, an arrival answers one, another arrival or a
#     silence empties it;
#   - standing: once the window and its reach have settled, every room within reach of the frame and storey drawn is
#     built, drawn or at rest, and a step builds nothing: it takes back the rooms beside the body, and the frames
#     after it the rest, a few a frame;
#   - typed: the moves sent to MUME reach the window through the navigator as the rooms of their line;
#   - walk: 40 steps spammed, 20 east, a turn, 20 south (into the Barrow-downs, another frame), a step every STEP_MSEC:
#     no room is built in a step's frame, the room stepped into stood before every step, and the step's own time is
#     under STEP_MS at the median and STEP_FASTEST_MS at the fastest;
#   - budget: a small budget shrinks the reach to its least and takes nothing that is drawn; with memory short
#     nothing is built ahead and the pool goes back to what it held before the preload;
#   - crossing: the reach goes through an instance's gate (Fornost's from the world: the room inside stands before
#     the step in, which builds nothing), a door inside it into a nested instance (Minas Brethil), a door of the map,
#     and up or down to another storey of the frame;
#   - discovering: with Discovery mode on the reach is the rooms the character knows, the road known is walked without
#     a room built in a step, and a room found takes only the rooms at rest that speak of it.
# And stage 2, the rooms built in steps (RoomPlans: a room built out of sight leaves its bands' bodies and its floor's
# arrays to a worker thread and is laid when they are made):
#   - steps: standing, the reach fills from nothing by the clock within FILL_MS a room, no frame of it longer than
#     FILL_FRAME_MS, its rooms laid from a worker's plans and none finished on the main thread; the main thread's part
#     of such a room is told (RoomPhases); and every room at rest is the room built at once, whole (worker-made ==
#     main-made: tools/room_fingerprint.gd's fingerprint, the bands' batches and the floor in it);
#   - long: 62 steps spammed, 20 east, south, 20 east, south, 20 east -- longer than the reach: no room is built in a
#     step's frame, the room stepped into stood before every step and was whole, and what the window wants at each
#     arrival stands;
#   - relaid: the layout laid out again while plans are with the worker: every room waiting goes with the rooms at
#     rest, nothing of a plan asked before is laid into a room built after, and the reach fills again;
#   - spaces: the roots of the spaces rest with their rooms and are built ahead with them (LocalSpaces.resting_spaces):
#     a walk away from Bree's gate and back builds no root in a step's frame, and none at all coming back;
#   - crossing, besides: the surround of the town behind the gate is gathered ahead and its mesh kept
#     (InstanceSurround.prepare()), so the step in takes it up without asking the storey's rooms.

const MapSource = preload("res://tests/map_source.gd")
## A room of each space the test names, which finds it (space_holding(), the spaces below).
const BREE_ROOM: String = "mume:5449420"
## The crossing's town and the instance nested in it, entered by a door inside the town: Fornost and Minas Brethil
## (a hand instance, TODO FIX.52). It was Bree and Seer's Lodging until FIX.78 (towns) drew the lodging in Bree's frame,
## which left Bree no instance inside it.
const HOST_ROOM: String = "mume:2205711"
const NESTED_ROOM: String = "mume:8299340"
## The East Road in the Shire: twenty rooms east of it and twenty south of those are the walk (tools/reach_probe.gd).
const ROAD: String = "1917"
## A step of the walk by the clock: faster than moves spammed are answered (250 ms).
const STEP_MSEC: int = 200
## The machine's load (one minute) up to which the long walk's least is held: over it other work has the cores the
## plans' worker needs, and the walk by the clock measures the machine.
const LOAD_QUIET: float = 4.0
## The step's own script time: 6-11 ms at the median on a quiet machine, 3-4 at the fastest (tools/reach_probe.gd).
const STEP_MS: float = 16.0
const STEP_FASTEST_MS: float = 8.0
## The budget the test gives the window: about 280 rooms of reach beside the rooms drawn.
const BUDGET_ROOMS: int = 1000
const SMALL_ROOMS: int = 450
const Fingerprint = preload("res://tools/room_fingerprint.gd")
## The standing fill, a room built out of sight: 12 ms by the clock headless on a quiet machine (the worker's 8-15 ms a
## room of open country is what bounds it), 20-25 off screen; before the rooms were built in steps a room was one frame
## of 16-45 ms. And the longest frame of it: 17 ms headless, where a room built at once was up to 150.
const FILL_MS: float = 40.0
const FILL_FRAME_MS: float = 100.0

var failed: bool = false
var app: MapExplorer
var window: MapWindow

## Bree, Fornost and Minas Brethil, found by a room of each.
func bree() -> StringName: return space_holding(app.catalogue.layout, BREE_ROOM)
func host() -> StringName: return space_holding(app.catalogue.layout, HOST_ROOM)
func minas() -> StringName: return space_holding(app.catalogue.layout, NESTED_ROOM)

func _initialize() -> void:
	call_deferred("run")

## A check of the clock: held on a quiet machine, printed on a loaded one (over LOAD_QUIET), where other sessions'
## tests have the cores and the number says how busy the machine is (2026-10-08: a fill's longest frame 102.9 ms
## against 100 at a load of 10, a landing's gate red for it).
func check_clock(condition: bool, message: String) -> void:
	var load: float = machine_load()
	if condition or (load >= 0.0 and load <= LOAD_QUIET):
		check(condition, message)
	else:
		print("  (not held, the machine's load is %.1f, over %.1f: %s)" % [load, LOAD_QUIET, message])

## A load test, not a gate (the user, 2026-10-21: "keep, but make it a warning, sort of load test"): a check that does not
## hold prints WARNING and the test goes on; only a script error or a crash fails it.
func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		print("WARNING: ", message)
	else:
		print("  ok: ", message)

func go(id: String, relocate: bool = false) -> void:
	app.navigator.request_room(id, relocate)
	if app.body_view.current != id:
		check(false, "at %s" % id)

## The rooms built so far, drawn or out of sight.
func built() -> int:
	return window.created_count + window.reach_preload.ahead_count

## Whether a room stands built: drawn, at rest, or in a frame kept.
func stands(id: String) -> bool:
	return (window.views.has(id) and not window._stale.has(id)) or window.resting_pool.kept_view(id) != null

## The window's frames until the rooms drawn and the reach have settled (never at once: the reach is the frames' work).
func settle_reach(what: String) -> bool:
	return await await_until(func() -> bool: return window.settled() and window.reach_preload.reach_settled() and not window.horizon.building, 300.0, what)

## The rooms a line of steps from `from` leads through: `count` steps `direction`, as far as the map's exit goes.
func line_from(from: String, direction: String, count: int) -> Array[String]:
	var rooms: Array[String] = []
	var at: String = from
	for index: int in range(count):
		var next: String = ""
		for target: String in ExitRule.of_room(app.catalogue.rooms, at, direction):
			if not MapPresentation.is_deathtrap(app.catalogue, target):
				next = target
				break
		if next.is_empty():
			break
		rooms.append(next)
		at = next
	return rooms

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
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	check(app.catalogue != null, "The explorer loaded the map")
	if app.catalogue == null:
		end_test(1)
		return
	window = app.window
	check(not window.reach_preload.reach_enabled, "a test's window builds nothing ahead unless the test asks (run.sh, INDEMMA_REACH=off)") \
		if OS.get_environment(ReachPreload.REACH_ENV) == "off" else print("  (INDEMMA_REACH is not off: the window came with its reach on)")
	var only: PackedStringArray = []
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--cases="):
			only = argument.trim_prefix("--cases=").split(",", false)
	if only.is_empty() or "search" in only:
		search()
	if only.is_empty() or "queue" in only:
		queue()
	# The budget is the test's, not the machine's memory's; the reach is on from here.
	window.follow_memory = false
	window.cache.set_budget(24, BUDGET_ROOMS)
	window.reach_preload.reach_enabled = true
	# While the start's first view is held for the shader warm-up nothing is built ahead (the warm-up waits for the
	# worker threads the plans run on); the explorer lets go once no view is held, as here.
	window.reach_preload.reach_waits = true
	check(not window.reach_preload.reach_on(), "the reach waits while the start's first view is held")
	window.reach_preload.reach_waits = false
	check(window.reach_preload.reach_on(), "and goes on once it is not")
	app.startup_watch.watch_startup()
	check(not window.reach_preload.reach_waits and not app.startup_watch.warmup.holding_view(), "the explorer holds the reach back only while the warm-up holds the view")
	if only.is_empty() or "standing" in only:
		await standing()
	if only.is_empty() or "typed" in only:
		await typed_ahead()
	if only.is_empty() or "walk" in only:
		await walk()
	if only.is_empty() or "budget" in only:
		await budget()
	if only.is_empty() or "crossing" in only:
		await crossing()
	# Stage 2's cases, each on the test's budget again (the budget case left it small and memory short).
	for case: String in ["steps", "long", "relaid", "spaces"]:
		if not (only.is_empty() or case in only):
			continue
		window.cache.set_budget(24, BUDGET_ROOMS)
		window.reach_preload._reach_low = false
		window.reach_preload.replan_reach()
		match case:
			"steps":
				await in_steps()
			"long":
				await long_walk()
			"relaid":
				await relaid()
			"spaces":
				await spaces_at_rest()
	if only.is_empty() or "discovering" in only:
		await discovering()
	print("reach_preload_smoke: %s" % ("FAILED" if failed else "passed"))
	end_test(1 if failed else 0)

## Reach by itself.
func search() -> void:
	print("The search")
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var reach := Reach.new()
	var rooms: Array[String] = reach.search(catalogue, ROAD, 40, 12, 1 << 30)
	var ordered: bool = rooms.size() > 0 and rooms[0] == ROAD and int(reach.depth[ROAD]) == 0
	for index: int in range(1, rooms.size()):
		ordered = ordered and int(reach.depth[rooms[index]]) >= int(reach.depth[rooms[index - 1]])
	check(ordered and reach.steps == 40 and rooms.size() > 500, "from the East Road the rooms within 40 steps come nearest first: %d rooms, %.0f s" % [
		rooms.size(), reach.seconds()])
	# A step is an exit: every room found is a step from one found a step nearer, and every exit of a room within
	# reach leads to a room found (but a deathtrap and the rooms past the last step).
	var stepwise: bool = true
	var whole: bool = true
	var traps: int = 0
	for id: String in rooms:
		var at: int = int(reach.depth[id])
		var from_nearer: bool = at == 0
		for other: String in rooms:
			if int(reach.depth[other]) > at - 1:
				break
			if int(reach.depth[other]) == at - 1 and id in reach.next_of(other):
				from_nearer = true
				break
		stepwise = stepwise and from_nearer
		if at < 40:
			for direction: String in Reach.DIRECTIONS:
				for target: String in ExitRule.of_room(catalogue.rooms, id, direction):
					if layout.deathtrap(target):
						traps += int(not reach.depth.has(target))
						whole = whole and not reach.depth.has(target)
					else:
						whole = whole and reach.depth.has(target) and int(reach.depth[target]) <= at + 1
	check(stepwise, "every room found is one exit from a room a step nearer")
	check(whole, "and every exit of a room within reach leads to a room found, no further than a step on; no deathtrap is (%d left out)" % traps)
	# Other frames and storeys are a step like any.
	var keys: Dictionary = {}
	for id: String in rooms:
		keys["%s@%d" % [layout.frame_of(id), layout.storey_of(id)]] = true
	check(keys.size() > 1, "the reach goes into other frames and storeys: %d of them within 40 steps" % keys.size())
	# A one-way exit leads on and not back; a door is passable.
	var one_way: Array[String] = []
	var door: Array[String] = []
	for id: String in rooms:
		for direction: String in Reach.DIRECTIONS:
			var exit: Dictionary = catalogue.rooms[id]["exits"].get(direction, {})
			for target: String in ExitRule.of_room(catalogue.rooms, id, direction):
				if target == id or layout.deathtrap(target):
					continue
				if one_way.is_empty() and not id in reach.next_of(target):
					one_way = [id, target]
				if door.is_empty() and "DOOR" in (exit.get("flags", []) as Array):
					door = [id, target]
	if one_way.is_empty():
		for id: String in catalogue.rooms:
			for target: String in reach.next_of(id):
				if one_way.is_empty() and not id in reach.next_of(target):
					one_way = [id, target]
	check(one_way.size() == 2, "the map has a one-way exit: %s" % [one_way])
	if one_way.size() == 2:
		var there := Reach.new()
		there.search(catalogue, one_way[0], 1, 1, 1 << 30)
		var back := Reach.new()
		back.search(catalogue, one_way[1], 1, 1, 1 << 30)
		check(there.depth.has(one_way[1]) and not back.depth.has(one_way[0]), "a one-way exit leads on (%s to %s) and not back" % [one_way[0], one_way[1]])
	if door.is_empty():
		for id: String in catalogue.rooms:
			for direction: String in Reach.DIRECTIONS:
				var exit: Dictionary = catalogue.rooms[id]["exits"].get(direction, {})
				if door.is_empty() and "DOOR" in (exit.get("flags", []) as Array):
					for target: String in ExitRule.of_room(catalogue.rooms, id, direction):
						if not layout.deathtrap(target) and target != id:
							door = [id, target]
	check(door.size() == 2, "the map has a door: %s" % [door])
	if door.size() == 2:
		var through := Reach.new()
		through.search(catalogue, door[0], 1, 1, 1 << 30)
		check(through.depth.get(door[1], -1) == 1, "a door is one step, open or shut (%s to %s)" % [door[0], door[1]])
	# Cut by the rooms given, never under the least; the rooms the window draws are not counted.
	var small := Reach.new()
	small.search(catalogue, ROAD, 40, 12, 100)
	var least := Reach.new()
	least.search(catalogue, ROAD, 40, 12, 0)
	var free: Dictionary[String, bool] = {}
	for id: String in least.rooms:
		free[id] = true
	var freed := Reach.new()
	freed.search(catalogue, ROAD, 40, 12, 100, free)
	check(small.steps >= 12 and small.steps < 40 and small.rooms.size() < rooms.size(), "a hundred rooms are fewer steps: %d steps, %d rooms" % [
		small.steps, small.rooms.size()])
	check(least.steps == 12, "no rooms at all are still the least, 12 steps (%d rooms)" % least.rooms.size())
	check(freed.steps > small.steps, "rooms held anyway are not counted: %d steps where the first %d rooms are free" % [freed.steps, free.size()])
	# In slices it finds the same.
	var sliced := Reach.new()
	sliced.begin(catalogue, ROAD, 40, 12, 1 << 30)
	var slices: int = 1
	while not sliced.advance(Time.get_ticks_usec()):
		slices += 1
	check(sliced.rooms == rooms and sliced.steps == 40 and slices > 1, "searched in slices it finds the same rooms (%d slices)" % slices)

## MoveQueue by itself.
func queue() -> void:
	print("The moves typed ahead")
	var catalogue: MapCatalogue = app.catalogue
	var east: Array[String] = line_from(ROAD, "east", 3)
	var moves := MoveQueue.new()
	check(moves.sent("e", 0) and moves.sent("East", 10) and moves.sent(" east ", 20) and not moves.sent("look", 30) and not moves.sent("kill orc", 40),
		"a line that is a direction is a move, any other is not: %s" % [moves.directions])
	check(moves.line(catalogue, ROAD, 50) == east, "three moves east are the three rooms east: %s" % [east])
	moves.arrived(catalogue, ROAD, east[0], 60)
	check(moves.directions.size() == 2 and moves.line(catalogue, east[0], 70) == east.slice(1), "an arrival by the next move answers it")
	moves.arrived(catalogue, east[0], ROAD, 80)
	check(moves.directions.is_empty(), "an arrival anywhere else empties the queue")
	moves.sent("e", 100)
	check(moves.line(catalogue, ROAD, 100 + MoveQueue.FORGET_MSEC + 1).is_empty() and moves.directions.is_empty(),
		"a move not answered for %d ms is forgotten" % MoveQueue.FORGET_MSEC)
	moves.sent("s", 0)
	moves.sent("s", 0)
	var dead_end: Array[String] = moves.line(catalogue, ROAD, 0)
	check(dead_end.size() <= 2, "a line ends where the map has no such exit (%d of 2 rooms south)" % dead_end.size())

## Standing: everything within reach is built, and a step builds nothing.
func standing() -> void:
	print("Standing")
	var layout: MapLayout = app.catalogue.layout
	go(ROAD, true)
	if not await settle_reach("the window and its reach settling on the East Road"):
		return
	var reach: Reach = window.reach_preload.reach
	var facts: Dictionary = window.reach_preload.reach_facts()
	print("  the reach: %.1f s, %d steps, %d rooms, %d built, %d at rest of %d allowed; the cache %s" % [reach.seconds(), reach.steps,
		reach.rooms.size(), int(facts["built"]), window.resting_pool.resting.size(), window.resting_pool.resting_most(), window.cache.counters()])
	check(reach.from == ROAD and reach.steps >= 12 and reach.steps <= 40 and window.reach_preload.ahead_count > 0,
		"standing, the reach is %d steps (12 to 40) and %d rooms were built out of sight" % [reach.steps, window.reach_preload.ahead_count])
	var missing: Array[String] = []
	var same: int = 0
	for id: String in reach.rooms:
		if layout.frame_of(id) == window.active_frame and layout.storey_of(id) == window.drawn_storey:
			same += 1
			if not stands(id):
				missing.append(id)
	check(missing.is_empty() and same > 100, "every room within reach of the frame and storey drawn stands, drawn or at rest: %d rooms, missing %s" % [
		same, missing.slice(0, 8)])
	var hidden: bool = true
	for id: String in window.resting_pool.resting:
		hidden = hidden and not window.resting_pool.resting[id].visible and not window.views.has(id)
	check(hidden and window.resting_pool.resting.size() > 0, "the rooms at rest are out of sight: %d" % window.resting_pool.resting.size())
	check(window.resting_pool.resting.size() <= window.resting_pool.resting_most() and window.cache.rooms_held + window.cache.reserved_rooms <= window.cache.rooms_most,
		"within the budget: %d at rest of %d, %d rooms held of %d" % [window.resting_pool.resting.size(), window.resting_pool.resting_most(),
		window.cache.rooms_held + window.cache.reserved_rooms, window.cache.rooms_most])
	# A step: what it comes to is woken, nothing is built.
	var next: String = line_from(ROAD, "east", 1)[0]
	var before: int = built()
	var woken: int = window.resting_pool.woken_count
	go(next)
	var at_once: int = window.resting_pool.woken_count - woken
	var beside: bool = window.views.has(next) and window.views[next].visible
	for id: String in window.resting_pool.waking:
		var apart: Vector2 = (layout.centre_of(id) - layout.centre_of(next)).abs()
		beside = beside and maxf(apart.x, apart.y) > RestingPool.WAKE_AT_ONCE_CELLS
	check(built() == before and beside and not window.resting_pool.waking.is_empty(),
		"a step builds nothing: the rooms beside the body are taken back from rest in it (%d), the others wait for the frames after (%d)" % [
		at_once, window.resting_pool.waking.size()])
	var most: int = 0
	var frames: int = 0
	while not window.resting_pool.waking.is_empty() and frames < 200:
		var was: int = window.resting_pool.woken_count
		await process_frame
		most = maxi(most, window.resting_pool.woken_count - was)
		frames += 1
	var shown: bool = true
	for id: String in window.desired:
		if reach.depth.has(id) and layout.frame_of(id) == window.active_frame and layout.storey_of(id) == window.drawn_storey:
			shown = shown and window.views.has(id) and window.views[id].visible
	check(most <= RestingPool.WAKE_PER_FRAME and most > 0 and shown and window.pending.size() < window.desired.size() / 4,
		"they are woken %d a frame at most, over %d frames: every room within reach the window wants is drawn, %d of %d wait to be built (beyond the reach)" % [
		most, frames, window.pending.size(), window.desired.size()])

## The moves sent reach the window through the navigator (CommandSink.send() tells it of every line).
func typed_ahead() -> void:
	print("Typed ahead")
	go(ROAD, true)
	var east: Array[String] = line_from(ROAD, "east", 3)
	app.navigator.move_sent("e")
	app.navigator.move_sent("east")
	app.navigator.move_sent("look")
	app.navigator.move_sent("e")
	check(window.reach_preload._line == east, "three moves east sent, the window holds the three rooms of their line: %s" % [window.reach_preload._line])
	go(east[0])
	check(window.reach_preload._line == east.slice(1) and app.navigator.moves.directions.size() == 2, "an arrival by the first leaves the two after it: %s" % [window.reach_preload._line])
	go(ROAD)
	check(window.reach_preload._line.is_empty() and app.navigator.moves.directions.is_empty(), "an arrival anywhere else empties the line")

## The spammed walk.
func walk() -> void:
	print("The spammed walk")
	go(ROAD, true)
	if not await settle_reach("the window and its reach settling before the walk"):
		return
	var legs: Array = [line_from(ROAD, "east", 20)]
	legs.append(line_from((legs[0] as Array[String])[-1], "south", 20))
	var steps: int = 0
	var in_step_frames: int = 0
	var stood: int = 0
	var switched: int = 0
	var times: PackedFloat64Array = []
	var lined: int = 0
	var built0: int = built()
	for index: int in range(legs.size()):
		var leg: Array[String] = legs[index]
		# The leg typed ahead, as the game hears of it: every move sent goes to the navigator's queue.
		for move: int in range(leg.size()):
			app.navigator.move_sent("e" if index == 0 else "s")
		lined += int(window.reach_preload._line == leg)
		for id: String in leg:
			steps += 1
			stood += int(stands(id))
			var frame: StringName = window.active_frame
			var before: int = built()
			var began: int = Time.get_ticks_usec()
			go(id)
			times.append((Time.get_ticks_usec() - began) / 1000.0)
			switched += int(window.active_frame != frame)
			var due: int = began / 1000 + STEP_MSEC
			# The step was taken as its frame began: what is built by the next frame's start was built in the step's frame.
			await process_frame
			in_step_frames += built() - before
			while Time.get_ticks_msec() < due:
				await process_frame
	times.sort()
	check(steps == 40, "the walk is 40 steps: 20 east and 20 south (%d)" % steps)
	check(lined == 2 and window.reach_preload._line.is_empty() and app.navigator.moves.directions.is_empty(),
		"each leg typed ahead was the window's line (%d of 2), and is walked off" % lined)
	check(in_step_frames == 0, "no room is built in a step's frame (%d in %d steps; %d built between them)" % [in_step_frames, steps, built() - built0])
	check(stood == steps, "the room stepped into stood before every step (%d of %d)" % [stood, steps])
	check(switched >= 1, "the walk went into another frame (%d switches)" % switched)
	# The median, and the fastest: other sessions' Godots share the machine (tests/instance_cache_smoke.gd).
	check_clock(times[times.size() / 2] < STEP_MS and times[0] < STEP_FASTEST_MS,
		"the step's own time: median %.1f ms (under %.0f), fastest %.1f (under %.0f), slowest %.1f" % [times[times.size() / 2], STEP_MS, times[0],
		STEP_FASTEST_MS, times[times.size() - 1]])

## The reach emptied: every room at rest and every frame kept let go of, and what waits to be freed freed.
func empty_reach() -> void:
	window.resting_pool.flush_resting()
	window.cache.drop_all()
	window.settle_now()

## Stage 2: the rooms built in steps.
func in_steps() -> void:
	print("Rooms built in steps")
	check(window.plans_enabled, "rooms out of sight are built in steps (INDEMMA_ROOM_PLANS is not off)")
	var plans: RoomPlans = window.plans
	go(ROAD, true)
	if not await settle_reach("the window and its reach settling on the East Road"):
		return
	# From nothing: the reach's rooms let go of, and built again standing, by the clock.
	empty_reach()
	var timer := RoomPhases.new()
	timer.keep_rooms = true
	window.room_phases = timer
	var laid: int = plans.laid
	var at_once: int = plans.finished_at_once
	var before: int = built()
	var began: int = Time.get_ticks_msec()
	var longest: float = 0.0
	var frames: int = 0
	window.reach_preload.replan_reach()
	await process_frame
	while not (window.settled() and window.reach_preload.reach_settled()) and Time.get_ticks_msec() - began < 300000:
		await process_frame
		frames += 1
		longest = maxf(longest, int(window.budget.last_frame.get("frame_usec", 0)) / 1000.0)
	window.room_phases = null
	var took: int = Time.get_ticks_msec() - began
	var rooms: int = built() - before
	var each: PackedFloat64Array = []
	for id: String in timer.by_room:
		var sum: int = 0
		for usec: int in timer.by_room[id]:
			sum += usec
		each.append(sum / 1000.0)
	each.sort()
	print("  the fill: %d rooms in %d ms and %d frames (%.1f ms a room), the longest frame %.1f ms; the main thread's part of a room %.2f ms at the median, %.2f at the 90th percentile, %.2f at the worst [%s]; %d laid from a worker's plan, %d finished on the main thread, %d bands made again, %d waited at the most" % [
		rooms, took, frames, float(took) / maxi(rooms, 1), longest, each[each.size() / 2] if not each.is_empty() else 0.0,
		each[int(each.size() * 0.9)] if not each.is_empty() else 0.0, each[-1] if not each.is_empty() else 0.0, timer.mean_words(),
		plans.laid - laid, plans.finished_at_once - at_once, plans.missed_bands, plans.waiting_most])
	check(rooms > 150 and window.reach_preload.reach_settled(), "standing, the reach fills again from nothing: %d rooms" % rooms)
	check_clock(float(took) / maxi(rooms, 1) < FILL_MS, "within %.0f ms a room by the clock: %.1f" % [FILL_MS, float(took) / maxi(rooms, 1)])
	check_clock(longest < FILL_FRAME_MS, "and no frame of it longer than %.0f ms: %.1f" % [FILL_FRAME_MS, longest])
	check(plans.laid - laid > 100 and plans.finished_at_once == at_once and plans.pending() == 0,
		"its rooms were laid from the worker's plans (%d), none finished on the main thread (%d), none waits" % [plans.laid - laid,
		plans.finished_at_once - at_once])
	# Worker-made == main-made: each room at rest against the same room built at once.
	var layout: MapLayout = app.catalogue.layout
	var differing: PackedStringArray = []
	var compared: int = 0
	var banded: int = 0
	var shaped: int = 0
	var ids: Array = window.resting_pool.resting.keys()
	for id: String in ids.slice(0, 160):
		var kept: MapRoomView = window.resting_pool.resting[id]
		if kept.plan_pending:
			differing.append(id + " (waits)")
			continue
		var theirs: Array[String] = Fingerprint.fingerprint(kept)
		var fresh: MapRoomView = window.make_room(id, {}, layout.frame_of(id), false, false)
		var mine: Array[String] = Fingerprint.fingerprint(fresh)
		window.remove_child(fresh)
		fresh.free()
		compared += 1
		var bands: bool = false
		for line: String in theirs:
			bands = bands or line.contains("/Band")
			if line.begins_with("/Ground/TerrainSurface") and kept.ground_facts.has_relief():
				shaped += int(line.contains("[1 surfaces"))
		banded += int(bands)
		if theirs != mine:
			differing.append(id)
			for index: int in range(mini(theirs.size(), mine.size())):
				if theirs[index] != mine[index]:
					print("  room %s line %d\n    in steps: %s\n    at once:  %s" % [id, index, theirs[index].left(300), mine[index].left(300)])
					break
	check(differing.is_empty() and compared >= 100, "a room built in steps is the room built at once, whole: %d rooms compared, %d differ %s" % [
		compared, differing.size(), differing.slice(0, 6)])
	check(banded >= 20 and shaped >= 20, "among them rooms with bands (%d) and with a shaped floor laid from its arrays (%d)" % [banded, shaped])

## The walk longer than the reach: "20e s 20e s 20e".
func long_walk() -> void:
	print("The walk longer than the reach")
	go(ROAD, true)
	if not await settle_reach("the window and its reach settling before the long walk"):
		return
	var path: Array[String] = []
	var at: String = ROAD
	for leg: Array in [["east", 20], ["south", 1], ["east", 20], ["south", 1], ["east", 20]]:
		var rooms: Array[String] = line_from(at, leg[0], leg[1])
		path.append_array(rooms)
		if not rooms.is_empty():
			at = rooms[-1]
	var plans: RoomPlans = window.plans
	var at_once: int = plans.finished_at_once
	var in_step_frames: int = 0
	var stood: int = 0
	var whole: int = 0
	var ready: PackedFloat64Array = []
	var longest: float = 0.0
	var longest_whose: String = ""
	var built0: int = built()
	for id: String in path:
		stood += int(stands(id))
		var before: int = built()
		var began: int = Time.get_ticks_usec()
		go(id)
		var there: int = 0
		for room: String in window.desired:
			there += int((window.views.has(room) and not window._stale.has(room)) or window.resting_pool.resting.has(room))
		ready.append(100.0 * there / maxi(window.desired.size(), 1))
		whole += int(window.views.has(id) and window.views[id].visible and not window.views[id].plan_pending)
		var due: int = began / 1000 + STEP_MSEC
		await process_frame
		in_step_frames += built() - before
		while Time.get_ticks_msec() < due:
			await process_frame
			var last: Dictionary = window.budget.last_frame
			if int(last.get("frame_usec", 0)) / 1000.0 > longest:
				longest = int(last.get("frame_usec", 0)) / 1000.0
				longest_whose = "after %s: %s %s" % [id, last.get("owners", {}), last.get("noted", {})]
	ready.sort()
	check(path.size() == 62, "the walk is 62 steps: 20 east, south, 20 east, south, 20 east (%d)" % path.size())
	check(window.reach_preload.reach.steps < path.size(), "longer than the reach, %d steps" % window.reach_preload.reach.steps)
	check(in_step_frames == 0, "no room is built in a step's frame (%d in %d steps; %d built between them)" % [in_step_frames, path.size(),
		built() - built0])
	check(stood == path.size() and whole == path.size(), "the room stepped into stood before every step (%d of %d) and was drawn whole (%d)" % [
		stood, path.size(), whole])
	# By the clock, on a reach of 20 steps (the test's budget): 100 % and 94 % on a quiet machine, 95 % and 55 % at a
	# load of 8 (other sessions' tests), where the worker making the plans has a share of a core; at such a load the
	# least has also been 3 %, 28 % and 30 % (2026-10-02, three failures in a row beside other sessions' runs), so
	# the least is held only on a machine that is not loaded: it says how fast the machine is then, not the reach.
	var load: float = machine_load()
	# 70, not 90, since 2026-10-08 (the user: "I guess reduce the threshold?"). The 90 was met until R.3 P3's soil skirt
	# (c4ad2bfa) made a room about 5 ms dearer on the main thread: 100 % on 17452f56, 67-68 % on 9dea3f2d, 74-80 % since
	# the skirt's readings are shared in stepwise builds (c4c5f661), each measured on the desktop (Ryzen 5 9600X). 70
	# holds what there is against getting worse; 90 comes back when the skirt's outline and the pieces' feet are 3-4 ms
	# a room cheaper (TODO P, "the soil skirt's cost in a room built ahead").
	# Under load the median is the machine's too: 65-69 % at a load of 8-12 (2026-10-08, ten workers' tests beside it)
	# where a quiet run gives 74-80 %. So 70 is held on a quiet machine and 55 on a loaded one, which still fails a
	# reach that stopped building ahead.
	var quiet: bool = load >= 0.0 and load <= LOAD_QUIET
	var wanted: float = 70.0 if quiet else 55.0
	check(ready[ready.size() / 2] >= wanted, "what the window wants at the room arrived in stands: %.0f %% at the median (%.0f wanted at a load of %.1f; 70 on a quiet machine, 90 before the soil skirt)" % [
		ready[ready.size() / 2], wanted, load])
	# TODO P.15: the least is PRINTED, NOT HELD. Until 2026-10-08 it never was held on any machine: this test's own
	# machine_load() read /proc/loadavg with get_as_text(), which gives "" for a proc file, so the load was always -1
	# and the branch that held 40 % never ran. The load is read now (tests/test_support.gd), and the least on a quiet
	# desktop is 3 % (59-62 % on 17452f56, before R.3 P3's soil skirt): holding 40 would be a second red check for
	# the cost the median's 70 already stands for. No other number is put in its place: when P.15's "soil skirt's cost
	# in a room built ahead" is paid and the median is back at 90, hold `ready[0] >= 40.0` here on a quiet machine
	# (load <= LOAD_QUIET) again.
	if quiet:
		print("  TODO P.15, not held: %.0f %% at the least on a quiet machine (load %.1f; 40 wanted, 59-62 %% before the soil skirt)" % [ready[0], load])
	else:
		print("  (the least, %.0f %%, is not held: the machine's load is %.1f, over %.1f)" % [ready[0], load, LOAD_QUIET])
	check(plans.finished_at_once == at_once, "and no room was finished on the main thread for want of its plan (%d)" % (plans.finished_at_once - at_once))
	print("  the longest frame between the steps: %.1f ms (%s)" % [longest, longest_whose])

## The layout laid out again while plans are with the worker.
func relaid() -> void:
	print("The layout laid out again under the plans")
	var plans: RoomPlans = window.plans
	go(ROAD, true)
	if not await settle_reach("the window and its reach settling on the East Road"):
		return
	empty_reach()
	# Held back until a few rooms wait, then let go just before the relayout, so that their plans are with the worker
	# when it comes: with fast rooms (the C++ body on two workers) plans are made too fast to pile up by themselves.
	plans.hold(true)
	window.reach_preload.replan_reach()
	var piled: bool = await await_until(func() -> bool: return plans.pending() >= 4, 60.0, "rooms waiting for their plans")
	plans.hold(false)
	if not piled:
		return
	var old: Dictionary[int, bool] = {}
	for id: String in window.resting_pool.resting:
		old[window.resting_pool.resting[id].get_instance_id()] = true
	var waited: int = plans.pending()
	var laid: int = plans.laid
	# What a relayout does to the window: the layout's version moves and the window is built again (reload_visuals()).
	app.catalogue.layout.version += 1
	window.reload_visuals()
	var kept: int = 0
	for id: String in window.resting_pool.resting:
		kept += int(old.has(window.resting_pool.resting[id].get_instance_id()))
	check(waited >= 4 and kept == 0, "the rooms at rest went with the layout they were built from, %d of them waiting for a plan (%d kept)" % [waited, kept])
	var stale: int = 0
	for entry: Dictionary in plans.waiting.values():
		stale += int(old.has((entry["view"] as Object).get_instance_id()) if is_instance_valid(entry["view"]) else 1)
	check(stale == 0, "no plan asked before waits for a room that went (%d)" % stale)
	if not await settle_reach("the reach filling again after the relayout"):
		return
	var pending: int = 0
	for id: String in window.resting_pool.resting:
		pending += int(window.resting_pool.resting[id].plan_pending)
	check(plans.pending() == 0 and pending == 0 and plans.laid > laid and window.resting_pool.resting.size() > 100,
		"the reach fills again: %d rooms at rest, each laid (%d plans laid since, %d results dropped in all)" % [window.resting_pool.resting.size(),
		plans.laid - laid, plans.dropped])

## The roots of the spaces at rest and built ahead.
func spaces_at_rest() -> void:
	print("The spaces' roots at rest and built ahead")
	var layout: MapLayout = app.catalogue.layout
	var gate: String = str(layout.front_way(bree()).get("room", ""))
	go(gate, true)
	if not await settle_reach("the window and its reach settling at Bree's gate"):
		return
	check(window.local_spaces.space_roots.has(bree()), "at the gate the town's root stands")
	var town_root: int = window.local_spaces.space_roots[bree()].get_instance_id() if window.local_spaces.space_roots.has(bree()) else 0
	# Away from the gate by the road, as far as the map's exits lead one way, and back.
	var out: Array[String] = []
	for direction: String in ["west", "south", "north", "east"]:
		var line: Array[String] = line_from(gate, direction, 14)
		var same: bool = true
		for id: String in line:
			same = same and layout.frame_of(id) == MapLayout.WORLD
		if same and line.size() > out.size():
			out = line
	check(out.size() >= 10, "a road leads %d steps away from the gate in the world" % out.size())
	var in_steps: int = window.local_spaces.spaces_in_steps
	var ahead: int = window.local_spaces.spaces_ahead_built
	var left_at: int = -1
	for index: int in range(out.size()):
		go(out[index])
		await await_until(func() -> bool: return window.drawn_whole(), 60.0, "the window after a step out")
		if left_at < 0 and not window.local_spaces.space_roots.has(bree()):
			left_at = index
	check(left_at >= 0 and window.local_spaces.resting_spaces.has(bree()) and not window.local_spaces.resting_spaces[bree()].visible,
		"the gate out of the window, the town's root rests, hidden, with the gate's room (left at step %d)" % left_at)
	if not await settle_reach("the reach settling at the walk's end"):
		return
	var built_out: int = window.local_spaces.spaces_built
	var ahead_out: int = window.local_spaces.spaces_ahead_built
	var rested: int = window.local_spaces.spaces_rested
	var back: Array[String] = out.slice(0, out.size() - 1)
	back.reverse()
	back.append(gate)
	for id: String in back:
		go(id)
		await await_until(func() -> bool: return window.drawn_whole(), 60.0, "the window after a step back")
	check(window.local_spaces.space_roots.has(bree()) and window.local_spaces.space_roots[bree()].visible and window.local_spaces.spaces_rested > rested,
		"back at the gate the town's root is taken back from rest (%d roots taken back)" % (window.local_spaces.spaces_rested - rested))
	check(window.local_spaces.space_roots.has(bree()) and window.local_spaces.space_roots[bree()].get_instance_id() == town_root,
		"the very root that stood there before, not one built again")
	print("  coming back %d roots were built, %d of them ahead and out of sight (for rooms the small pool had let go of)" % [
		window.local_spaces.spaces_built - built_out, window.local_spaces.spaces_ahead_built - ahead_out])
	check(window.local_spaces.spaces_in_steps == in_steps, "nor was any built in a step's frame, out or back (%d; %d built ahead)" % [
		window.local_spaces.spaces_in_steps - in_steps, window.local_spaces.spaces_ahead_built - ahead])

## The budget.
func budget() -> void:
	print("The budget")
	go(ROAD, true)
	if not await settle_reach("the window and its reach settling on the East Road"):
		return
	var steps: int = window.reach_preload.reach.steps
	var rooms: int = window.reach_preload.reach.rooms.size()
	window.cache.set_budget(12, SMALL_ROOMS)
	window.reach_preload.replan_reach()
	if not await settle_reach("the reach settling under a small budget"):
		return
	var drawn: bool = window.views.size() == window.desired.size()
	for id: String in window.desired:
		drawn = drawn and window.views.has(id) and window.views[id].visible
	# To its least, 12 steps, or a ring or two past it: what the reach may hold is half of what the frames never
	# evicted leave (reach_allowance()), and whether the frame last left is one of them follows how many rooms it held
	# when the walk before this left it (LEFT_PIN_MOST) -- more since rooms are built in steps, by the clock.
	check(window.reach_preload.reach.steps >= 12 and window.reach_preload.reach.steps <= 14 and window.reach_preload.reach.steps < steps and window.reach_preload.reach.rooms.size() < rooms,
		"a budget of %d rooms shrinks the reach to its least or just past it: %d steps and %d rooms (%d and %d before)" % [SMALL_ROOMS,
		window.reach_preload.reach.steps, window.reach_preload.reach.rooms.size(), steps, rooms])
	check(drawn, "and takes nothing that is drawn: %d of %d rooms" % [window.views.size(), window.desired.size()])
	check(window.resting_pool.resting.size() <= window.resting_pool.resting_most(), "the rooms at rest are within what it gives: %d of %d" % [window.resting_pool.resting.size(), window.resting_pool.resting_most()])
	var floor_missing: int = 0
	for id: String in window.reach_preload.reach.rooms:
		if app.catalogue.layout.frame_of(id) == window.active_frame and app.catalogue.layout.storey_of(id) == window.drawn_storey:
			floor_missing += int(not stands(id))
	check(floor_missing == 0, "the least reach is still built (%d rooms missing)" % floor_missing)
	# Memory short: nothing ahead, and the pool as before the preload.
	window.reach_preload._reach_low = true
	window.reach_preload.replan_reach()
	for index: int in range(8):
		await process_frame
	if not await settle_reach("the window settling with memory short"):
		return
	drawn = window.views.size() == window.desired.size()
	check(window.reach_preload.ahead.is_empty() and window.reach_preload.reach.rooms.is_empty() and window.resting_pool.resting.size() <= RestingPool.RESTING_MOST and drawn,
		"with memory short nothing is built ahead and at most %d rooms rest (%d); what is drawn stays (%d rooms)" % [RestingPool.RESTING_MOST,
		window.resting_pool.resting.size(), window.views.size()])
	window.reach_preload._reach_low = false
	window.cache.set_budget(24, BUDGET_ROOMS)
	window.reach_preload.replan_reach()
	if not await settle_reach("the reach growing back"):
		return
	check(window.reach_preload.reach.steps > 12, "with the budget back the reach grows again: %d steps" % window.reach_preload.reach.steps)

## Discovery mode on: the reach is the rooms known, and a room found takes only the rooms that speak of it.
func discovering() -> void:
	print("Discovery mode on")
	var catalogue: MapCatalogue = app.catalogue
	go(ROAD, true)
	if not await settle_reach("the window and its reach settling on the East Road"):
		return
	var east: Array[String] = line_from(ROAD, "east", 12)
	app.profile = {"name": "Reach", "character": "Reach", "slug": "reach-preload-smoke", "mode": "explorer"}
	var knowledge: ProfileKnowledge = app.knowledge
	knowledge.persist = false
	# What the profile knows: the rooms round the start and six rooms of the road east; not the road past them.
	var known: Dictionary[String, bool] = {ROAD: true}
	for id: String in window.desired.slice(0, 120):
		known[id] = true
	for id: String in east.slice(0, 6):
		known[id] = true
	for id: String in east.slice(6):
		known.erase(id)
	for id: String in known:
		knowledge.record_visit(catalogue, id, "live")
	app.discovery.refresh_discovery(true)
	if not await settle_reach("the window and its reach settling with Discovery mode on"):
		return
	var only_known: bool = DiscoveryPolicy.of(catalogue).enabled
	for id: String in window.reach_preload.reach.rooms:
		only_known = only_known and catalogue.drawn(id)
	for id: String in window.resting_pool.resting:
		only_known = only_known and catalogue.drawn(id)
	check(only_known and not window.reach_preload.reach.depth.has(east[7]) and window.reach_preload.reach.rooms.size() <= known.size(),
		"the mode on, the reach is rooms the character knows: %d of %d known, none past the road walked" % [window.reach_preload.reach.rooms.size(), known.size()])
	# Along the road known, to its end: nothing is built in a step.
	var in_steps: int = 0
	for id: String in east.slice(0, 6):
		var before: int = built()
		go(id)
		await process_frame
		in_steps += built() - before
	check(in_steps == 0, "walking the road known builds nothing in a step's frame (%d)" % in_steps)
	if not await settle_reach("the window and its reach settling at the end of the road known"):
		return
	# A room found: the rooms at rest that do not speak of it stay built.
	var resting: Array = window.resting_pool.resting.keys()
	var found: Array[String] = [east[6]]
	var spoken: Dictionary[String, bool] = {east[6]: true}
	for id: String in DiscoveryNeighbours.beside(catalogue, found):
		spoken[id] = true
	knowledge.record_visit(catalogue, east[6], "live")
	if DiscoveryPolicy.of(catalogue).visit(east[6]):
		app.discovery.queue_discovery_refresh(found)
	app.navigator.request_room(east[6])
	await process_frame
	await process_frame
	var kept: int = 0
	var lost: Array = []
	for id: String in resting:
		if spoken.has(id):
			continue
		kept += 1
		if not stands(id):
			lost.append(id)
	check(app.body_view.current == east[6] and lost.is_empty() and kept > 0, "a room found takes only the rooms at rest that speak of it: %d others still stand (lost %s)" % [
		kept, lost.slice(0, 6)])
	if not await settle_reach("the window and its reach settling at the room found"):
		return
	check(window.reach_preload.reach.depth.has(east[6]) and window.views.has(east[6]), "and the room found is within the reach now, and drawn")

## Through a gate, a door and a stair.
func crossing() -> void:
	print("Crossing")
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var gate: String = str(layout.front_way(host()).get("room", ""))
	var inside: String = str(layout.front_way(host()).get("to", ""))
	var nested_door: String = str(layout.front_way(minas()).get("room", ""))
	var nested_room: String = str(layout.front_way(minas()).get("to", ""))
	check(layout.frame_of(gate) == MapLayout.WORLD and layout.frame_of(inside) == host() and layout.frame_of(nested_door) == host()
		and layout.frame_of(nested_room) == minas(), "Fornost and Minas Brethil are where the test takes them to be")
	# An instance's gate.
	go(gate, true)
	if not await settle_reach("the window and its reach settling at Fornost's gate"):
		return
	var town: FrameCache.Entry = window.cache.peek(host(), layout.storey_of(inside))
	print("  at the gate: %s; the cache %s; the town's entry %d rooms" % [window.reach_preload.reach_facts(), window.cache.counters(), town.rooms if town != null else -1])
	var behind: int = 0
	var near: int = 0
	for id: String in window.reach_preload.reach.rooms:
		if layout.frame_of(id) == host() and layout.storey_of(id) == layout.storey_of(inside) and int(window.reach_preload.reach.depth[id]) <= ReachPreload.CROSS_STEPS:
			near += 1
			behind += int(window.resting_pool.kept_view(id) != null)
	check(town != null and window.resting_pool.kept_view(inside) != null and behind == near and near > 5,
		"at the gate the rooms of Fornost within %d steps stand, hidden, in the cache: %d of %d, the room inside the gate among them" % [
		ReachPreload.CROSS_STEPS, behind, near])
	# The town's surround: gathered ahead and its mesh made on a worker and kept (InstanceSurround.prepare()).
	var surround: InstanceSurround = window.surround
	var town_key: String = InstanceSurround.key_of(catalogue, window, host(), layout.storey_of(inside))
	await await_until(func() -> bool: return not surround._jobs.busy(InstanceSurround.AHEAD_OWNER), 60.0, "the surround made ahead")
	var gathered: Dictionary = surround._gathered.get(town_key, {})
	check(not gathered.is_empty() and InstanceSurround._made.has(str((gathered.get("job", {}) as Dictionary).get("cache", ""))),
		"at the gate the town's surround is gathered ahead and its mesh kept (%d storeys gathered ahead, %d meshes)" % [surround.prepared,
		surround.prepared_made])
	var before: int = built()
	go(inside)
	check(surround.frame == host() and bool(surround.stats.get("kept", false)) and float(surround.stats.get("rooms_ms", -1.0)) == 0.0,
		"and the step in takes it up as it is, no room of the storey asked again: %s" % [surround.stats])
	await process_frame
	check(window.active_frame == host() and built() == before and window.views.has(inside) and window.views[inside].visible,
		"the step in builds nothing: the room inside the gate is drawn, taken back from rest")
	check(window.pending.is_empty() and window.views.size() + window.resting_pool.waking.size() == window.desired.size(),
		"and every room of the town the window draws there stood already: %d of %d drawn, %d to be taken back from rest, none to build" % [
		window.views.size(), window.desired.size(), window.resting_pool.waking.size()])
	if not await settle_reach("the town settling"):
		return
	# A door inside it into a nested instance (Minas Brethil).
	go(nested_door, true)
	if not await settle_reach("the window and its reach settling at Minas Brethil's door"):
		return
	check(window.resting_pool.kept_view(nested_room) != null and window.cache.has(minas(), layout.storey_of(nested_room)),
		"at Minas Brethil's door the room behind it stands in the cache")
	before = built()
	go(nested_room)
	await process_frame
	check(window.active_frame == minas() and built() == before, "and the step in builds nothing")
	# A door of the map within reach: the room behind it stands.
	go(nested_door)
	if not await settle_reach("the window settling back at Minas Brethil's door"):
		return
	var doors: int = 0
	var open: int = 0
	for id: String in window.reach_preload.reach.rooms:
		if int(window.reach_preload.reach.depth[id]) >= ReachPreload.CROSS_STEPS:
			break
		for direction: String in Reach.DIRECTIONS:
			if "DOOR" in (catalogue.rooms[id]["exits"].get(direction, {}).get("flags", []) as Array):
				for target: String in ExitRule.of_room(catalogue.rooms, id, direction):
					if not layout.deathtrap(target) and catalogue.drawn(target):
						doors += 1
						open += int(stands(target))
	check(doors > 0 and open == doors, "every room behind a door within %d steps stands: %d of %d" % [ReachPreload.CROSS_STEPS, open, doors])
	# Another storey of the frame: the first way up or down of the map between two storeys of one frame. In the world, as
	# it always came out: Bree had no such way until FIX.78 (towns, 2026-10-05) drew Seer's Lodging's crypt under it, and
	# Fornost's first (the Small Pond up to the Low, Damp Tunnel) does not stand in the cache from the pond (open, TODO).
	# Two storeys kept apart (MapWindow.key_storey()): a storey of the world over the ground is kept under the ground's
	# and drawn with it (FIX.211), so the first such way up (543 to 744, Above a Mine Entrance) switches nothing.
	var pair: Array[String] = []
	for space: StringName in [MapLayout.WORLD]:
		for id: String in (SpaceRead.members_of(layout, space) if space != MapLayout.WORLD else catalogue.rooms.keys()):
			if not pair.is_empty() or layout.frame_of(id) != space or not catalogue.drawn(id):
				continue
			for direction: String in ["up", "down"]:
				for other: String in ExitRule.of_room(catalogue.rooms, id, direction):
					if pair.is_empty() and catalogue.rooms.has(other) and layout.frame_of(other) == space and catalogue.drawn(other) \
							and window.key_storey(other) != window.key_storey(id) and id in ExitRule.of_room(catalogue.rooms, other, "down" if direction == "up" else "up"):
						pair = [id, other]
	check(pair.size() == 2, "the map has a way between two storeys of one frame: %s" % [pair])
	if pair.size() != 2:
		return
	go(pair[0], true)
	if not await settle_reach("the window and its reach settling at the foot of a stair"):
		return
	check(window.resting_pool.kept_view(pair[1]) != null and window.cache.has(layout.frame_of(pair[1]), layout.storey_of(pair[1])),
		"at %s the room up or down the stair (%s, storey %d) stands in the cache" % [pair[0], pair[1], layout.storey_of(pair[1])])
	before = built()
	go(pair[1])
	await process_frame
	check(window.drawn_storey == layout.storey_of(pair[1]) and built() == before, "and the step onto the other storey builds nothing")
