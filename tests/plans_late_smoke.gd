# tier: map own
extends "res://tests/test_support.gd"

# FIX.62: standing in Dense Grove of Trees (110643, east of the Grey Havens) only the body's own cell was drawn, the
# rooms round it bare land for 9 s and more (the user's screenshot, 2026-10-04 01:26). Headless, every room round it is
# built, on today's code and on the code of that night, by a relocation and by the user's own walk (the profile's
# visits); with the worker pool's low-priority threads held busy -- which the engine's pipeline compiles share with the
# rooms' plans (RoomPlans, JobQueue) -- the body's cell alone was drawn and 109 rooms waited at rest for plans that did
# not come. A room the window draws is now finished on the main thread once the plans' worker is stalled
# (RestingPool.PLAN_STALL_MSEC, RoomPlans.stalled_msec()).
# The map and the shipped overlay layers alone (MapSource), never data/world_overlay.json.
#
#   ./run.sh --headless --script tests/plans_late_smoke.gd -- --map=$(tools/store_paths.py map)
#
#   - free: the pool as it is, the load's own work done, a relocation into the grove: its three ways' rooms on its
#     storey and those beside them stand drawn, as they did before the fix, laid from the worker's plans, none finished
#     for a stall;
#   - starved: the pool's low-priority threads held busy, a relocation into the grove: the same rooms stand drawn within
#     STARVED_SECONDS, finished on the main thread (late_count), and every room the window draws stands in the end;
#     then, the pool still held, the storey over the grove (the Treetop Enclave) is built ahead and a step up draws it.
#
# 082648103 (FIX.111) moved the Treetop Enclave (110653), up from the grove, from MMapper's cell beside it (raised, on
# the grove's storey) to a storey over the grove, in the world. The window draws the body's storey and those under it
# (MapWindow.window_rooms()), so from the grove the enclave is no longer one of the window's views: it is built ahead,
# hidden, at rest beside the grove's rooms (a storey of the world over the ground is kept under the ground's,
# MapWindow.key_storey()), and drawn once the body steps up. Both are checked here, with the pool starved, instead of
# the enclave among the grove's rooms. FIX.211: standing on the enclave the window drew it alone, the grove and the
# forest round it put away under storey 0; from the enclave they stand drawn under it (the free pool's step up).

const MapSource = preload("res://tests/map_source.gd")
## Dense Grove of Trees, and the rooms round it on its storey: its ways north, east and west, and the rooms beside it.
const GROVE: String = "110643"
const NEAR: Array[String] = ["110642", "110647", "110644", "110641", "110655", "110676", "110645", "110646"]
## The Treetop Enclave, the grove's way up: a storey over the grove since 082648103 (FIX.111).
const ENCLAVE: String = "110653"
## How many tasks hold the pool's low-priority threads: more than it has (30 % of the cores, 4 of 14 here).
const BLOCKERS: int = 16
## The most a starved relocation may take to draw the rooms round the body: a room a frame once the worker is stalled,
## and a headless frame of rooms built is slow.
const STARVED_SECONDS: float = 60.0

var failed: bool = false
var app: MapExplorer
var window: MapWindow

func _initialize() -> void:
	call_deferred("run")

## The rooms of NEAR not drawn (not in the window's views).
func missing() -> Array[String]:
	var result: Array[String] = []
	for id: String in [GROVE] + NEAR:
		if not window.views.has(id):
			result.append(id)
	return result

## Whether the enclave is built ahead, hidden, at rest among the grove's rooms: its storey kept under the grove's
## (MapWindow.key_storey(), FIX.211).
func enclave_ahead() -> bool:
	var layout: MapLayout = app.catalogue.layout
	return window.resting_pool.resting.has(ENCLAVE) and window.active_frame == layout.frame_of(GROVE) \
		and window.key_storey(ENCLAVE) == window.drawn_storey

## On a worker: holds its thread until `holder` says stop (30 s at the most).
static func hold(holder: Dictionary) -> void:
	var since: int = Time.get_ticks_msec()
	while not bool(holder.get("stop", false)) and Time.get_ticks_msec() - since < 30000:
		OS.delay_msec(10)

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
	check(app.catalogue != null and app.catalogue.rooms.has(GROVE), "The explorer loaded the map, with Dense Grove of Trees")
	if app.catalogue == null or not app.catalogue.rooms.has(GROVE):
		end_test(1)
		return
	window = app.window
	if not window.plans_enabled:
		skip("rooms are not built in steps (%s=off)" % MapWindow.PLANS_ENV)
		return
	await free_pool()
	await starved_pool()
	print("plans_late_smoke: %s" % ("FAILED" if failed else "passed"))
	end_test(1 if failed else 0)

## The pool as it is.
func free_pool() -> void:
	print("A relocation into the grove, the pool free")
	# The load's own work on the pool done first (the land, the ground floor, the reach of the start).
	await await_frames_until(func() -> bool: return window.settled() and window.reach_preload.reach_settled(), 120.0)
	var late_before: int = window.resting_pool.late_count
	app.navigator.request_room(GROVE, true)
	var drawn: bool = await await_frames_until(func() -> bool: return missing().is_empty() and window.drawn_whole(), 120.0)
	check(drawn, "the grove and the rooms round it stand drawn (missing: %s)" % [missing()])
	var layout: MapLayout = app.catalogue.layout
	check(layout.frame_of(ENCLAVE) == layout.frame_of(GROVE) and layout.storey_of(ENCLAVE) == layout.storey_of(GROVE) + 1,
		"the Treetop Enclave stands a storey over the grove, in its frame (FIX.111): storey %d over %d" % [layout.storey_of(ENCLAVE), layout.storey_of(GROVE)])
	check(window.resting_pool.late_count == late_before, "no room was finished for a stalled worker with the pool free (%d)" % (window.resting_pool.late_count - late_before))
	# FIX.211: up on the enclave, the grove under it and the rooms round it stay drawn, the window drawing from the
	# ground's storey up (MapWindow.key_storey(), floor_storey()).
	app.navigator.request_room(ENCLAVE, false)
	var under: bool = await await_frames_until(func() -> bool: return window.views.has(ENCLAVE) and missing().is_empty() and window.drawn_whole(), 120.0)
	check(under and window.lowest_storey == layout.storey_of(GROVE) and window.drawn_storey == layout.storey_of(GROVE),
		"up on the enclave the grove and the rooms round it stand drawn under it (missing: %s, %d views, lowest storey %d)" % [
		missing(), window.views.size(), window.lowest_storey])
	app.navigator.request_room(GROVE, false)
	await await_frames_until(func() -> bool: return window.drawn_whole(), 120.0)

## The pool's low-priority threads held busy, as a new place's pipeline compiles hold them in play.
func starved_pool() -> void:
	print("A relocation into the grove, the pool's low-priority threads held busy")
	# Away first, far enough that nothing of the grove stays drawn or at rest: the Shire's East Road.
	app.navigator.request_room("1917", true)
	await await_frames_until(func() -> bool: return window.drawn_whole(), 120.0)
	window.resting_pool.flush_resting()
	var holder: Dictionary = {"stop": false}
	var tasks: Array[int] = []
	for index: int in range(BLOCKERS):
		tasks.append(WorkerThreadPool.add_task(hold.bind(holder), false, "plans_late_smoke blocker"))
	var late_before: int = window.resting_pool.late_count
	var started: int = Time.get_ticks_msec()
	app.navigator.request_room(GROVE, true)
	check(window.views.has(GROVE), "the body's own room is drawn in the step")
	var drawn: bool = await await_frames_until(func() -> bool: return missing().is_empty(), STARVED_SECONDS)
	var waited: float = (Time.get_ticks_msec() - started) / 1000.0
	var missing_then: Array[String] = missing()
	var whole: bool = await await_frames_until(func() -> bool: return window.drawn_whole(), STARVED_SECONDS)
	var late: int = window.resting_pool.late_count - late_before
	var still: int = window.plans.pending()
	# The storey over the grove, the pool still held: built ahead, and drawn by the step up.
	var ahead: bool = await await_frames_until(enclave_ahead, STARVED_SECONDS)
	app.navigator.request_room(ENCLAVE, false)
	var up_in_step: bool = window.views.has(ENCLAVE)
	var up: bool = await await_frames_until(func() -> bool: return window.views.has(ENCLAVE) and window.drawn_whole(), STARVED_SECONDS)
	holder["stop"] = true
	for task: int in tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	check(drawn, "with no plan coming, the rooms round the grove stand drawn within %.0f s: %.1f s (missing: %s)" % [STARVED_SECONDS, waited, missing_then])
	check(late >= NEAR.size(), "they were finished on the main thread, the worker stalled: %d rooms" % late)
	check(whole, "and every room the window draws stands in the end (%d plans still waiting, of rooms at rest)" % still)
	check(ahead, "the Treetop Enclave, a storey over the grove, is built ahead, at rest among the grove's rooms")
	check(up_in_step and up, "a step up draws it: in the step %s, the window whole %s" % [up_in_step, up])
