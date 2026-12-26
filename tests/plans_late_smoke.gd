# tier: map own
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
## Dense Grove of Trees, and the rooms round it on its storey: its ways north, east and west, and the rooms beside it.
const GROVE: String = "110643"
const NEAR: Array[String] = ["110642", "110647", "110644", "110641", "110655", "110676", "110645", "110646"]
## The Treetop Enclave, the grove's way up: a storey over the grove since 082648103 (FIX.111).
const ENCLAVE: String = "110653"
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
	check(app.catalogue != null and app.catalogue.room_table.has(GROVE), "The explorer loaded the map, with Dense Grove of Trees")
	if app.catalogue == null or not app.catalogue.room_table.has(GROVE):
		end_test(1)
		return
	window = app.window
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

class GrovePlans extends RoomPlans:
	func end(view: MapRoomView, tail: Callable) -> bool:
		if view.id in NEAR:
			open_jobs(view).append(PlanJob.new())
		return super.end(view, tail)


class StalledPlans extends JobQueue:
	var paused: bool = true
	var held_jobs: int = 0

	func _start(job: JobQueue.Job, queued: bool = true) -> void:
		if paused and queued:
			job.held = true
			held_jobs += 1
		else:
			super._start(job, queued)


func starved_pool() -> void:
	print("A relocation into the grove, plan dispatch held")
	app.navigator.request_room("1917", true)
	await await_frames_until(func() -> bool: return window.drawn_whole(), 120.0)
	window.resting_pool.flush_resting()
	window.plans.finish_all()
	var stalled := StalledPlans.new()
	var grove := GrovePlans.new()
	grove.kit = window.plans.kit
	grove.queue = stalled
	window.plans = grove
	var late_before: int = window.resting_pool.late_count
	var started: int = Time.get_ticks_msec()
	app.navigator.request_room(GROVE, true)
	var drawn: bool = await await_frames_until(func() -> bool: return missing().is_empty(), STARVED_SECONDS)
	var waited: float = (Time.get_ticks_msec() - started) / 1000.0
	var missing_then: Array[String] = missing()
	var whole: bool = await await_frames_until(func() -> bool: return window.drawn_whole(), STARVED_SECONDS)
	var late: int = window.resting_pool.late_count - late_before
	var still: int = window.plans.pending()
	var ahead: bool = await await_frames_until(enclave_ahead, STARVED_SECONDS)
	app.navigator.request_room(ENCLAVE, false)
	var up_in_step: bool = window.views.has(ENCLAVE)
	var up: bool = await await_frames_until(func() -> bool: return window.views.has(ENCLAVE) and window.drawn_whole(), STARVED_SECONDS)
	stalled.paused = false
	check(stalled.held_jobs > 0, "the plan queue refused work while the grove loaded")
	check(drawn, "with no plan coming, the rooms round the grove stand drawn within %.0f s: %.1f s (missing: %s)" % [STARVED_SECONDS, waited, missing_then])
	check(late >= NEAR.size(), "they were finished on the main thread, the worker stalled: %d rooms" % late)
	check(whole, "and every room the window draws stands in the end (%d plans still waiting, of rooms at rest)" % still)
	check(ahead, "the Treetop Enclave, a storey over the grove, is built ahead, at rest among the grove's rooms")
	check(up, "a step up draws it: the window whole %s (in the step %s: the far ring stands in until its shell is laid)" % [up, up_in_step])
