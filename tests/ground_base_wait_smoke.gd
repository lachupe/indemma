# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const HOLD_MOST_MS: int = 8000
const LONG_JOB: StringName = &"test_long"

var failed: bool = false
var app: Node3D
var terrain: Node3D
var catalogue: MapCatalogue

func _initialize() -> void: call_deferred("run")

func argument(name: String, fallback: String) -> String:
	for entry: String in OS.get_cmdline_user_args():
		if entry.begins_with("--%s=" % name):
			return entry.trim_prefix("--%s=" % name)
	return fallback

func run() -> void:
	OS.low_processor_usage_mode_sleep_usec = 0
	var map_path: String = argument("map", "")
	if map_path.is_empty():
		print("  no --map: nothing is asked of the workers")
	else:
		await check_map(map_path)
	print("Ground base wait smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

static func held_until(release: Semaphore) -> void:
	var until: int = Time.get_ticks_msec() + HOLD_MOST_MS
	while Time.get_ticks_msec() < until and not release.try_wait():
		OS.delay_msec(2)

static func hold_lane(lane: Mutex, held: Semaphore, release: Semaphore) -> void:
	lane.lock()
	held.post()
	held_until(release)
	lane.unlock()

static func long_work(release: Semaphore, done: Semaphore) -> void:
	held_until(release)
	done.post()

func holding(release: Semaphore) -> Thread:
	var held := Semaphore.new()
	var holder := Thread.new()
	holder.start(hold_lane.bind(app.window.horizon.ground_jobs.lane(), held, release))
	held.wait()
	return holder

func let_go(release: Semaphore, holder: Thread) -> void:
	release.post()
	holder.wait_to_finish()

func stat(key: String) -> int:
	return int(terrain.stats.get(key, 0))

func follow() -> void:
	terrain.follow(catalogue, app.window, app.body_view.current)

func ask_as_the_level_does() -> void:
	terrain.seek_base(app.window.horizon.ground_table(catalogue))
	check(terrain.takeup.jobs.busy(GroundTakeup.GROUND_BASE), "the base is asked of a worker")

func arrived() -> void:
	await await_frames_until(func() -> bool:
		return terrain.mask_ready() and not terrain.takeup.jobs.busy(GroundTakeup.GROUND_BASE) and terrain.progress().y == 0)
	for i: int in range(4):
		await process_frame

func parts() -> Dictionary:
	var base: GroundRaster.Base = terrain.takeup.base
	return {"mask": base.mask.duplicate(), "grounds": base.grounds.duplicate(), "roads": base.roads.duplicate(),
		"offsets": base.offsets.duplicate(), "texels": base.texels, "drawn_rooms": base.drawn_rooms.duplicate()}

func equals_blocking_build(what: String) -> void:
	terrain.settle_ground()
	var taken: Dictionary = parts()
	terrain.ways.forget()
	terrain.build_mask_base(catalogue, app.window, true)
	terrain.settle_ground()
	var built: Dictionary = parts()
	var differing: PackedStringArray = []
	for key: String in taken:
		if taken[key] != built[key]:
			differing.append(key)
	check(differing.is_empty(), "%s: the base taken up is the one built at once: %s" % [what, ", ".join(differing)])

func nothing_drawn() -> bool:
	return not terrain.mask_ready() and terrain.takeup.base.mask.is_empty() and terrain.takeup.base.grounds.is_empty()

func knowing(share: int) -> Dictionary:
	var rooms: Dictionary = {}
	var index: int = 0
	for id: String in catalogue.room_table.ids():
		index += 1
		if index % share == 0 or id == app.body_view.current:
			rooms[id] = {"src": "live"}
	return {"rooms": rooms, "exits": {}}

func check_map(map_path: String) -> void:
	var opts := BakedMapLoad.Options.new()
	opts.seeding = RoomSeeding.seeded_items
	opts.ground_prep = GroundInput.of
	var loader := Thread.new()
	loader.start(func() -> BakedMapLoad.Loaded: return BakedMapLoad.open_map(map_path, opts))
	var laid: BakedMapLoad.Loaded = loader.wait_to_finish()
	var input: GroundInput = laid.ground as GroundInput
	check(laid.error.is_empty() and input != null and input.table != null, "the baked map is opened as the game opens it %s" % laid.error)
	if not laid.error.is_empty() or input == null or input.table == null:
		return
	catalogue = laid.catalogue
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.initial_reference = "local:" + argument("room", "4657")
	app.startup_watch.finish_load(StartupWatch.load_result(catalogue, laid.overlay, map_path, MapSource.OVERLAY, laid.surface, input))
	terrain = app.world_terrain
	await await_window(app.window, func() -> bool:
		return not (app.window.horizon.building or app.window.horizon.making_any() or not app.window.drawn_whole()))
	await arrived()
	check(terrain.visible and terrain.mask_ready(), "the land is in view with its mask")
	await held_base()
	await long_job_beside()
	await layout_changes_meanwhile()
	await policy_changes_meanwhile()
	await level_remade_meanwhile()
	bounded_stage()
	await started_inside(laid, input, map_path)

func held_base() -> void:
	terrain.reset_mask()
	var builds: int = stat("mask_builds")
	var takeups: int = stat("base_takeups")
	var release := Semaphore.new()
	var holder: Thread = holding(release)
	ask_as_the_level_does()
	var jobs: int = stat("base_jobs")
	follow()
	follow()
	check(terrain.takeup.jobs.busy(GroundTakeup.GROUND_BASE) and stat("base_takeups") == takeups
		and stat("mask_builds") == builds, "follow() comes back while the base job is held, nothing built here")
	check(nothing_drawn(), "with no mask held yet none is drawn")
	check(terrain.progress().y > 0, "the land says it still waits for its base")
	for i: int in range(5):
		await process_frame
		terrain.keep_base(catalogue, app.window)
	check(stat("base_jobs") == jobs and stat("base_takeups") == takeups, "one job is waited for, not asked again each time")
	let_go(release, holder)
	await arrived()
	check(stat("base_takeups") == takeups + 1 and stat("mask_builds") == builds, "the held base is taken up later")
	equals_blocking_build("held job")

func long_job_beside() -> void:
	terrain.reset_mask()
	var builds: int = stat("mask_builds")
	var takeups: int = stat("base_takeups")
	var release := Semaphore.new()
	var done := Semaphore.new()
	var queue: JobQueue = terrain.takeup.jobs
	queue.run(LONG_JOB, queue.stamp(LONG_JOB), long_work.bind(release, done), func(_result: Variant) -> void: pass)
	ask_as_the_level_does()
	follow()
	var returned_first: bool = queue.busy(LONG_JOB) and not done.try_wait()
	check(returned_first and stat("mask_builds") == builds, "follow() waits for no other job of the queue")
	terrain.visible = false
	await arrived()
	check(stat("base_takeups") == takeups + 1 and stat("mask_builds") == builds and not done.try_wait(),
		"the base is taken up, the land out of view, while the long job still runs")
	release.post()
	terrain.settle_ground()
	terrain.visible = true
	equals_blocking_build("long job beside")

func layout_changes_meanwhile() -> void:
	var layout: MapLayout = catalogue.layout
	terrain.reset_mask()
	var takeups: int = stat("base_takeups")
	var stale: int = stat("base_jobs_stale")
	var builds: int = stat("mask_builds")
	var release := Semaphore.new()
	var holder: Thread = holding(release)
	ask_as_the_level_does()
	var jobs: int = stat("base_jobs")
	follow()
	layout.paths_drawn = not layout.paths_drawn
	let_go(release, holder)
	await arrived()
	check(stat("base_jobs_stale") == stale + 1 and stat("base_jobs") == jobs + 1 and stat("base_takeups") == takeups + 1
		and stat("mask_builds") == builds, "the stale base is dropped and asked once more: %d jobs, %d stale" % [
			stat("base_jobs") - jobs, stat("base_jobs_stale") - stale])
	equals_blocking_build("paths switched meanwhile")
	layout.paths_drawn = not layout.paths_drawn

func policy_changes_meanwhile() -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	terrain.reset_mask()
	follow()
	await arrived()
	check(not policy.enabled and terrain.mask_ready(), "the whole map's mask is held")
	var builds: int = stat("mask_builds")
	var takeups: int = stat("base_takeups")
	var release := Semaphore.new()
	var holder: Thread = holding(release)
	policy.configure(catalogue, knowing(2), true)
	terrain.reset_mask()
	ask_as_the_level_does()
	follow()
	policy.configure(catalogue, knowing(3), true)
	follow()
	check(nothing_drawn() and stat("mask_builds") == builds, "no base yet, and nothing drawn")
	let_go(release, holder)
	await arrived()
	check(stat("base_takeups") == takeups + 1, "only the base for what is known now is taken up: %d" % (stat("base_takeups") - takeups))
	check(terrain.progress().y == 0 and terrain.mask_ready(), "nothing is left to wait for")
	equals_blocking_build("knowledge changed meanwhile")

	holder = holding(release)
	var known_mask: PackedByteArray = terrain.takeup.base.mask.duplicate()
	policy.configure(catalogue, knowing(2), false)
	follow()
	check(terrain.takeup.jobs.busy(GroundTakeup.GROUND_BASE) and terrain.mask_ready() and terrain.takeup.base.mask == known_mask
		and stat("mask_builds") == builds + 1, "Discovery off: the mask of what is known stays drawn until the whole map's comes")
	let_go(release, holder)
	await arrived()
	check(terrain.takeup.base.mask != known_mask, "the whole map's base arrives")

	var whole: PackedByteArray = terrain.takeup.base.mask.duplicate()
	builds = stat("mask_builds")
	holder = holding(release)
	policy.configure(catalogue, knowing(3), true)
	follow()
	check(not whole.is_empty() and nothing_drawn() and stat("mask_builds") == builds,
		"Discovery turned on: the whole map's mask is not drawn while the base is waited for")
	let_go(release, holder)
	await arrived()
	equals_blocking_build("Discovery turned on")

func level_remade_meanwhile() -> void:
	var horizon: MapHorizon = app.window.horizon
	terrain.reset_mask()
	var builds: int = stat("mask_builds")
	var takeups: int = stat("base_takeups")
	var release := Semaphore.new()
	var holder: Thread = holding(release)
	ask_as_the_level_does()
	follow()
	horizon.forget_levels()
	let_go(release, holder)
	await await_frames_until(func() -> bool: return terrain.progress().y == 0)
	follow()
	terrain.keep_base(catalogue, app.window)
	check(stat("mask_builds") == builds and stat("base_takeups") == takeups,
		"level 0 being made again: the base that came is kept, nothing built here")
	check(horizon.prefetch(catalogue, app.window.overlay, app.window.origin, 0), "level 0 is made again")
	horizon.make_some(-1)
	follow()
	await arrived()
	check(stat("mask_builds") == builds and stat("base_takeups") == takeups + 1, "and the base is taken up then")
	equals_blocking_build("level made again meanwhile")

func bounded_stage() -> void:
	var watch: StartupWatch = app.startup_watch
	app.startup.start_run(catalogue.source_path)
	for stage: Dictionary in StartupMonitor.STAGES:
		var id: String = stage["id"]
		if id != "mask" and id != StartupMonitor.GRAPHICS:
			app.startup.skip(id, "")
	var most: int = watch.mask_wait_most_ms
	watch.mask_wait_most_ms = 100
	terrain.reset_mask()
	var release := Semaphore.new()
	var holder: Thread = holding(release)
	ask_as_the_level_does()
	follow()
	watch.follow_mask_stage()
	check(app.startup.state_of("mask") == "running", "the load's mask stage waits for the base")
	check(not app.contexts.map.world_ready(), "and the world is not ready while it does")
	watch.follow_mask_stage()
	check(app.startup.state_of("mask") == "running", "and goes on waiting within its bound")
	OS.delay_msec(150)
	watch.follow_mask_stage()
	check(app.startup.state_of("mask") == "skipped" and nothing_drawn(), "past its bound the load goes on, no room drawn on the land")
	check(app.contexts.map.world_ready(), "and is ready then")
	terrain.hold_base(null)
	check(terrain.progress().y == 0, "a job that failed is waited for no longer")
	watch.mask_wait_most_ms = most
	let_go(release, holder)
	terrain.settle_ground()

func started_inside(laid: BakedMapLoad.Loaded, input: GroundInput, map_path: String) -> void:
	var layout: MapLayout = catalogue.layout
	var inside: String = ""
	for id: String in catalogue.room_table.ids():
		if layout.frame_of(id) != MapLayout.WORLD and catalogue.mapped(id):
			inside = id
			break
	check(not inside.is_empty(), "the map has a room inside")
	if inside.is_empty():
		return
	app.profile["mode"] = "cartographer"
	app.initial_reference = "local:" + inside
	app.startup.start_run(map_path)
	app.startup_watch.finish_load(StartupWatch.load_result(catalogue, laid.overlay, map_path, MapSource.OVERLAY, laid.surface, input))
	terrain = app.world_terrain
	check(not terrain.visible, "the load starts inside, the land out of view")
	var builds: int = stat("mask_builds")
	await await_frames_until(func() -> bool: return app.startup.state_of("mask") in ["done", "skipped", "failed"])
	check(app.startup.state_of("mask") == "done" and terrain.mask_ready() and stat("mask_builds") == builds,
		"the base is part of the load: %s, the mask %s" % [app.startup.state_of("mask"), terrain.mask_ready()])
