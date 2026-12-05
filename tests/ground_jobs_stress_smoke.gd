# tier: nightly
extends "res://tests/test_support.gd"

# The ground's jobs of level 0 against the engine's race in an operator's first run (godot#124010; CHANGELOG
# 2026-10-01, src/runtime/ground/ground_jobs.gd), in the spirit of tests/parse_stress_smoke.gd.
#
# A crash here is the process dying: Godot prints "Program crashed with signal 11" and a backtrace, no PASS line comes,
# and tests/run_all.sh reports the test as failed with the signal's exit code (139, or 134 for an abort). That is the
# regression this test is for; the checks below are what can be said short of it.
#
#   ./run.sh --headless --script tests/ground_jobs_stress_smoke.gd -- --map=/path/to/arda.xml [--rounds=400] [--whole=6]
#       [--room=4657] [--seed=7] [--unguarded]
#
# Without a map:
# - GroundJobs' lane: jobs wrapped by guarded() never run two at once (a counter the jobs keep), and their results
#   come as they would bare;
# - GroundJobs.warm() gives the same answer run again, and from a worker.
# On the map given, the game's own load (MapExplorer.finish_load() with the pipeline's result):
# - the distant map's batch and the land's base, made again from the load's table while the lane is held by a thread
#   of the test, do not come until it is let go, and then come from the workers (no base worked out on the main
#   thread): both are in the lane, and it is one lane. The same for the mask's mipmaps and the index of the rooms by
#   cell;
# - GroundModel.warm_stage() runs over the map's first rooms and changes nothing;
# - cold rounds: GroundModel, GroundRaster, RoadFacts and GroundJobs are compiled again in place (every operator's
#   cache empty, as in a process just started), a GroundJobs is made as a new distant map makes one, and the batch, a
#   base dropped by a bump with the base asked for after it, the index, the mipmaps whole and the mipmaps by tile are
#   started together through it, on rooms of the map round the start with Discovery mode on, half of them known and
#   half of the secret doors found; meanwhile the main thread runs the same functions (GroundJobs.warm()). Every
#   result's md5 is that of the same work done alone on warm bytecode. --rounds of them on a box of 64 cells (a few
#   ms each), and --whole more over the whole level, as the load asks for them.
#
# --unguarded starts the same jobs bare, with no lane and no warm-up: what the guard is for, to be tried by hand. It
# may crash or give a wrong md5, and proves nothing where it does not: the window is a few machine instructions wide.

const MapSource = preload("res://tests/map_source.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const SCRIPTS: Array[String] = ["res://src/shared/ground/road_facts.gd", "res://src/shared/ground/ground_model.gd",
	"res://src/runtime/ground/ground_raster.gd", "res://src/runtime/ground/ground_jobs.gd"]
const BOX: int = 64

var failed: bool = false
var app: Node3D
var rng := RandomNumberGenerator.new()
var unguarded: bool = false

func _initialize() -> void: call_deferred("run")

func argument(name: String, fallback: String) -> String:
	for entry: String in OS.get_cmdline_user_args():
		if entry.begins_with("--%s=" % name):
			return entry.trim_prefix("--%s=" % name)
	return fallback

static func md5(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_MD5)
	context.update(bytes)
	return context.finish().hex_encode()

func run() -> void:
	unguarded = "--unguarded" in OS.get_cmdline_user_args()
	OS.low_processor_usage_mode_sleep_usec = 0
	lane_excludes()
	warm_repeats()
	var map_path: String = argument("map", "")
	if map_path.is_empty():
		print("  no --map: the map's jobs are not run")
	else:
		await check_map(map_path)
	print("Ground jobs stress smoke: " + ("FAILED" if failed else "ok"))
	print("PASS: the ground's jobs" if not failed else "FAIL: the ground's jobs")
	end_test(1 if failed else 0)

# --- The lane ---------------------------------------------------------------------------------------------------------

## What the probe jobs share: how many are inside, the most there were at once, how many ran.
class Gauge:
	extends RefCounted
	var lock := Mutex.new()
	var inside: int = 0
	var most: int = 0
	var ran: int = 0

## A probe job: notes itself inside, spins a while, notes itself out. Returns its number.
static func probe(gauge: Gauge, number: int) -> int:
	gauge.lock.lock()
	gauge.inside += 1
	gauge.most = maxi(gauge.most, gauge.inside)
	gauge.ran += 1
	gauge.lock.unlock()
	var until: int = Time.get_ticks_usec() + 1500
	while Time.get_ticks_usec() < until:
		pass
	gauge.lock.lock()
	gauge.inside -= 1
	gauge.lock.unlock()
	return number

func lane_excludes() -> void:
	var guard := GroundJobs.new()
	var queue := JobQueue.new()
	var gauge := Gauge.new()
	var got: Array[int] = []
	for number: int in range(12):
		queue.run(StringName("probe%d" % number), 0, guard.guarded(probe.bind(gauge, number)),
			func(result: Variant) -> void: got.append(int(result)))
	queue.drain()
	queue.poll(1 << 30)
	got.sort()
	check(gauge.ran == 12 and got == Array(range(12), TYPE_INT, &"", null), "twelve jobs in the lane all ran and answered: %s" % [got])
	check(gauge.most == 1, "no two of them ran at once (the most inside at a time: %d)" % gauge.most)
	# Bare, for the gauge's own sake: the pool does run them side by side where it has the threads.
	var bare := Gauge.new()
	for number: int in range(12):
		queue.run(StringName("bare%d" % number), 0, probe.bind(bare, number), func(_result: Variant) -> void: pass)
	queue.drain()
	queue.poll(1 << 30)
	print("  bare, the same twelve ran up to %d at once (%d processors)" % [bare.most, OS.get_processor_count()])

func warm_repeats() -> void:
	var first: int = GroundJobs.warm()
	var started: int = Time.get_ticks_usec()
	var second: int = GroundJobs.warm()
	var took: int = Time.get_ticks_usec() - started
	var holder: Dictionary = {}
	var task: int = WorkerThreadPool.add_task(func() -> void: holder["hash"] = GroundJobs.warm())
	WorkerThreadPool.wait_for_task_completion(task)
	check(first == second and first == int(holder.get("hash", 0)) and first != 0,
		"GroundJobs.warm() answers the same again and from a worker (%d, %.2f ms)" % [first, took / 1000.0])

# --- The game's own jobs ----------------------------------------------------------------------------------------------

## Frames until the window and the distant map have nothing left to make.
func settle(frames: int = 4) -> void:
	for i: int in range(frames):
		await process_frame
	var waited: int = 0
	await await_frames_until(func() -> bool: return not (app.window.horizon.building or app.window.horizon.making_any() or not app.window.drawn_whole()))
	for i: int in range(2):
		await process_frame

## On a thread of the test: the lane held for `msec`, `held` posted once it is.
static func hold(lane: Mutex, held: Semaphore, msec: int) -> void:
	lane.lock()
	held.post()
	OS.delay_msec(msec)
	lane.unlock()

func check_map(map_path: String) -> void:
	rng.seed = int(argument("seed", "7"))
	var opts := LayoutPipeline.Options.new()
	opts.seeding = RoomSeeding.seeded_items
	# The ground's input as the game's load makes it (LayoutPipeline.Options.ground_prep, ground_warm).
	opts.check_edits = false
	var loader := Thread.new()
	loader.start(func() -> LayoutPipeline.LayoutResult: return LayoutPipeline.load(map_path, MapSource.stack([MapSource.OVERLAY]), opts))
	var laid: LayoutPipeline.LayoutResult = loader.wait_to_finish()
	var input: GroundModel.GroundInput = GroundModel.prepare(laid.catalogue, laid.layout, laid.overlay)
	check(laid.error.is_empty() and input != null and input.table != null, "the map is laid out with its ground %s" % laid.error)
	if not laid.error.is_empty() or input == null or input.table == null:
		return
	var catalogue: MapCatalogue = laid.catalogue
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.initial_reference = "local:" + argument("room", "4657")
	app.startup_watch.finish_load({"catalogue": catalogue, "overlay": laid.overlay, "map_path": map_path, "overlay_path": MapSource.OVERLAY,
		"stale": {}, "dead_positions": [], "surface": laid.surface, "ground": GroundModel.prepare(laid.catalogue, laid.layout, laid.overlay)})
	var horizon: MapHorizon = app.window.horizon
	var terrain: Node3D = app.world_terrain
	check(is_same(terrain.takeup.ground_jobs, horizon.ground_jobs) and horizon.ground_jobs._warm,
		"the land's jobs are in the distant map's lane, and the ground's code ran on the main thread before the first")
	await settle()
	check(horizon.level0_batches == 1 and int(terrain.stats.get("base_takeups", 0)) == 1 and int(terrain.stats.get("mask_builds", 0)) == 0,
		"the load's level 0 and base came from the workers")
	# What the ground's stage asks of the map, asked of its first rooms on this thread (for LayoutPipeline's call site).
	var version: int = catalogue.layout.version
	var warming: int = Time.get_ticks_usec()
	GroundModel.warm_stage(catalogue, catalogue.layout, laid.overlay)
	check(catalogue.layout.version == version, "GroundModel.warm_stage() reads the map's first %d rooms and changes nothing (%.2f ms)" % [
		GroundModel.WARM_ROOMS, (Time.get_ticks_usec() - warming) / 1000.0])
	if not unguarded:
		await held_level(input)
		await held_textures()
	await cold_rounds(catalogue, input)

## The level 0 and the base made again from the table (tests/ground_build_smoke.gd's worker_level()) while the lane
## is held: neither comes before it is let go.
func held_level(input: GroundModel.GroundInput) -> void:
	var horizon: MapHorizon = app.window.horizon
	var terrain: Node3D = app.world_terrain
	var batches: int = horizon.level0_batches
	var takeups: int = int(terrain.stats.get("base_takeups", 0))
	var held := Semaphore.new()
	var holder := Thread.new()
	holder.start(hold.bind(horizon.ground_jobs.lane(), held, 400))
	held.wait()
	var started: int = Time.get_ticks_msec()
	horizon.take_ground(input)
	terrain.takeup._mask_base_key = ""
	terrain._mask_key = ""
	terrain.takeup._base_table = null
	terrain.ways._offsets_known.clear()
	terrain.ways._sensitive.clear()
	app.window.spread_distant = true
	app.window.reload_visuals(false)
	check(horizon.level0_batches == batches + 1 and terrain.takeup.jobs.busy(GroundTakeup.GROUND_BASE),
		"the level 0 and the base are asked of the workers again")
	var early: bool = false
	var frames: int = 0
	while Time.get_ticks_msec() - started < 250:
		await process_frame
		frames += 1
		if Time.get_ticks_msec() - started < 250 and (not horizon.building or not horizon.jobs.busy(MapHorizon.LEVEL_JOBS)
				or not terrain.takeup.jobs.busy(GroundTakeup.GROUND_BASE) or not terrain.takeup._built.is_empty()
				or int(terrain.stats.get("base_takeups", 0)) != takeups):
			early = true
	check(not early, "while the lane is held neither the batch nor the base comes (%d frames, 250 ms)" % frames)
	holder.wait_to_finish()
	await settle()
	check(not horizon.building and int(terrain.stats.get("base_takeups", 0)) == takeups + 1 and int(terrain.stats.get("mask_builds", 0)) == 0,
		"let go, both come from the workers: %d base take-ups, %d bases worked out here" % [
			int(terrain.stats.get("base_takeups", 0)), int(terrain.stats.get("mask_builds", 0))])

## The mask's mipmaps and the index of the rooms by cell asked for while the lane is held: neither comes before it is
## let go, and then the chain is Image.generate_mipmaps()'s over the base and the index is made.
func held_textures() -> void:
	var horizon: MapHorizon = app.window.horizon
	var terrain: Node3D = app.world_terrain
	terrain.settle_ground()
	await process_frame
	var held := Semaphore.new()
	var holder := Thread.new()
	holder.start(hold.bind(horizon.ground_jobs.lane(), held, 400))
	held.wait()
	var started: int = Time.get_ticks_msec()
	terrain.takeup.forget_index()
	terrain.takeup.request_index()
	terrain.takeup._mask_whole = true
	terrain.takeup.request_mipmaps()
	check(terrain.takeup.jobs.busy(GroundTakeup.GROUND_INDEX) and terrain.takeup.jobs.busy(GroundTakeup.GROUND_JOBS),
		"the index and the mipmaps are asked of the workers")
	var early: bool = false
	while Time.get_ticks_msec() - started < 250:
		await process_frame
		if Time.get_ticks_msec() - started < 250 and (not terrain.takeup.jobs.busy(GroundTakeup.GROUND_INDEX)
				or not terrain.takeup.jobs.busy(GroundTakeup.GROUND_JOBS) or terrain.takeup._index_ready):
			early = true
	check(not early, "while the lane is held neither the index nor the mipmaps come")
	holder.wait_to_finish()
	terrain.settle_ground()
	var surface: Variant = terrain.surface
	var width: int = surface.width * WorldTerrainScript.MASK_TEXELS
	var height: int = surface.height * WorldTerrainScript.MASK_TEXELS
	check(terrain.takeup._index_ready and terrain.takeup._mask_ready and md5(terrain.textures._mask_image.get_data()) == md5(GroundRaster.chain_of(terrain.takeup.base.mask, width, height)),
		"let go, the index is made and the mask's image holds the base with its mipmaps")

# --- Cold rounds ------------------------------------------------------------------------------------------------------

## What a round's jobs are made from, as plain data: the objects are made anew each round, of the classes as compiled
## then (make()).
var rows: Dictionary = {}
var whole_rows: Dictionary = {}

## The rows `picked` of `table` as plain columns, with the box and the footprints `given` has (a BaseInput).
func rows_of(table: GroundModel.GroundTable, picked: PackedInt32Array, given: GroundRaster.BaseInput, box: Rect2i) -> Dictionary:
	var ids := PackedStringArray()
	var rects := PackedVector2Array()
	var colours := PackedColorArray()
	var kinds := PackedByteArray()
	var roads := PackedColorArray()
	var secret := PackedByteArray()
	var sides := PackedByteArray()
	var ranks := PackedInt32Array()
	for row: int in picked:
		ids.append(table.ids[row])
		rects.append(table.rects[row * 2])
		rects.append(table.rects[row * 2 + 1])
		colours.append(table.colours[row])
		kinds.append(table.kinds[row])
		roads.append(table.roads[row])
		secret.append(table.secret[row])
		sides.append(table.secret_sides[row])
		ranks.append(table.ranks[row])
	var feet: Array[Dictionary] = []
	for foot: Dictionary in given.feet:
		for cell: Vector3i in foot["cells"]:
			if box.has_point(Vector2i(cell.x, cell.y)):
				feet.append(foot)
				break
	return {"ids": ids, "rects": rects, "colours": colours, "kinds": kinds, "roads": roads, "secret": secret, "sides": sides,
		"ranks": ranks, "rank_count": table.rank_count, "feet": feet, "west": box.position.x, "north": box.end.y - 1,
		"width": box.size.x, "height": box.size.y}

## A table and a base's input of the classes as they are compiled now, from `data` (rows_of()), the load's offsets
## `ground` copied into an input of today's class, and what is discovered.
func make(data: Dictionary, ground: Dictionary, visited: Dictionary, secrets: Dictionary) -> GroundRaster.BaseInput:
	var table := GroundModel.GroundTable.new()
	table.ids = data["ids"]
	table.rects = data["rects"]
	table.colours = data["colours"]
	table.kinds = data["kinds"]
	table.roads = data["roads"]
	table.secret = data["secret"]
	table.secret_sides = data["sides"]
	table.ranks = data["ranks"]
	table.rank_count = data["rank_count"]
	for row: int in range(table.ids.size()):
		table.rows[table.ids[row]] = row
	var offsets := GroundModel.GroundInput.new()
	offsets.offsets.assign(ground["offsets"])
	offsets.cells.assign(ground["cells"])
	offsets.sensitive.assign(ground["sensitive"])
	var input := GroundRaster.BaseInput.new()
	input.table = table
	input.west = data["west"]
	input.north = data["north"]
	input.width = data["width"]
	input.height = data["height"]
	input.enabled = true
	input.visited = visited
	input.secrets = secrets
	input.ground = offsets
	input.feet.assign(data["feet"])
	return input

## The md5s of a base job's result.
func base_digest(result: Variant) -> String:
	if not result is Dictionary or not (result as Dictionary).has("base"):
		return "no base"
	var base: GroundRaster.Base = result["base"]
	return "%s %s %s %s %s %d %d" % [md5(base.mask), md5(base.grounds), md5(base.roads), md5(base.offsets), md5(result["chain"]),
		base.texels, [base.left, base.sensitive, base.partial, base.foot_cover, base.road_owner, base.offset_owner].hash()]

func batch_digest(result: Variant) -> String:
	if not result is Dictionary or not (result as Dictionary).has("buffer"):
		return "no batch"
	return "%s %d %d" % [md5((result["buffer"] as PackedFloat32Array).to_byte_array()), int(result["digest"]),
		[result["fogged"], result["secret_roads"], result["rects"], result["low"], result["high"], result["minimum"], result["maximum"]].hash()]

func index_digest(result: Variant) -> String:
	if not result is Dictionary or not (result as Dictionary).has("cells"):
		return "no index"
	return "%d %d" % [(result["cells"] as Dictionary).hash(), (result["rects"] as Dictionary).hash()]

func chain_digest(result: Variant) -> String:
	if not result is Dictionary or not (result as Dictionary).has("chain"):
		return "no chain"
	return md5(result["chain"])

## One round's six jobs over `data`, started together through `queue`: wrapped by `guard`'s lane, or bare where it is
## null. `into` takes each one's digest by name as it is taken up ("stale" is the base dropped by the bump: never
## taken up, as in the game). `layout` is what the index reads.
func start_jobs(queue: JobQueue, guard: GroundJobs, data: Dictionary, ground: Dictionary, visited: Dictionary, secrets: Dictionary,
		layout: MapLayout, mask: PackedByteArray, chain: PackedByteArray, into: Dictionary) -> void:
	var input: GroundRaster.BaseInput = make(data, ground, visited, secrets)
	var dropped: GroundRaster.BaseInput = make(data, ground, visited, secrets)
	var table: GroundModel.GroundTable = input.table
	var across: int = int(data["width"]) * GroundRaster.MASK_TEXELS
	var down: int = int(data["height"]) * GroundRaster.MASK_TEXELS
	var tiles: Array[Vector2i] = [Vector2i(0, 0), Vector2i((across - 1) / GroundRaster.MIP_TILE, (down - 1) / GroundRaster.MIP_TILE)]
	var none: Array[Vector2i] = []
	var works: Array = [
		[&"level0", GroundModel.batch.bind(table, Vector3i(int(data["west"]), int(data["north"]), 0), true, visited, secrets),
			func(result: Variant) -> void: into["batch"] = batch_digest(result)],
		[&"ground_base", GroundRaster.build.bind(dropped), func(result: Variant) -> void: into["stale"] = base_digest(result)],
		[&"ground_base", GroundRaster.build.bind(input), func(result: Variant) -> void: into["base"] = base_digest(result)],
		[&"ground_index", GroundRaster.index_work.bind(layout, table.ids), func(result: Variant) -> void: into["index"] = index_digest(result)],
		[&"ground", GroundRaster.mipmap_work.bind(mask.duplicate(), PackedByteArray(), across, down, none),
			func(result: Variant) -> void: into["mipmaps"] = chain_digest(result)],
		[&"ground_tiles", GroundRaster.mipmap_work.bind(mask.duplicate(), chain, across, down, tiles),
			func(result: Variant) -> void: into["tiles"] = chain_digest(result)],
	]
	for each: Array in works:
		var owner: StringName = each[0]
		var work: Callable = each[1]
		# The base's owner is bumped for each, as WorldTerrain.request_base() bumps it: the first is dropped, and runs on.
		var stamp: int = queue.bump(owner) if owner == &"ground_base" else queue.stamp(owner)
		queue.run(owner, stamp, guard.guarded(work) if guard != null else work, each[2])

## The same jobs done alone on this thread, one after the other: what each must give.
func alone(data: Dictionary, ground: Dictionary, visited: Dictionary, secrets: Dictionary, layout: MapLayout) -> Dictionary:
	var input: GroundRaster.BaseInput = make(data, ground, visited, secrets)
	var table: GroundModel.GroundTable = input.table
	var built: Dictionary = GroundRaster.build(input)
	var mask: PackedByteArray = (built["base"] as GroundRaster.Base).mask
	var across: int = int(data["width"]) * GroundRaster.MASK_TEXELS
	var down: int = int(data["height"]) * GroundRaster.MASK_TEXELS
	var chain: PackedByteArray = GroundRaster.chain_of(mask, across, down)
	return {"batch": batch_digest(GroundModel.batch(table, Vector3i(int(data["west"]), int(data["north"]), 0), true, visited, secrets)),
		"base": base_digest(built), "index": index_digest(GroundRaster.index_work(layout, table.ids)),
		"mipmaps": md5(chain), "tiles": md5(chain), "mask": mask, "chain": chain}

func cold_rounds(catalogue: MapCatalogue, load_ground: GroundModel.GroundInput) -> void:
	var rounds: int = int(argument("rounds", "400"))
	var whole_rounds: int = int(argument("whole", "6"))
	var terrain: Node3D = app.world_terrain
	var layout: MapLayout = catalogue.layout
	var table: GroundModel.GroundTable = load_ground.table
	var given: GroundRaster.BaseInput = terrain.takeup.base_input(catalogue, table)
	# Discovery mode on: a random half of the level's rooms known, half of the secret doors found.
	var visited: Dictionary = {}
	var secrets: Dictionary = {}
	for id: String in table.ids:
		if rng.randf() < 0.5:
			visited[id] = true
		var exits: Dictionary = catalogue.rooms[id]["exits"]
		for direction: String in exits:
			if MapPresentation.secret_door(exits[direction]) and rng.randf() < 0.5:
				if not secrets.has(id):
					secrets[id] = {}
				secrets[id][direction] = true
	var ground: Dictionary = {"offsets": load_ground.offsets, "cells": load_ground.cells, "sensitive": load_ground.sensitive}
	# The rooms in a box of BOX cells round the start, and the whole level.
	var start: Rect2 = layout.rect_of(app.body_view.current)
	var box := Rect2i(roundi(start.get_center().x) - BOX / 2, roundi(start.get_center().y) - BOX / 2, BOX, BOX)
	var picked := PackedInt32Array()
	var every := PackedInt32Array()
	var with_roads: int = 0
	var apart: int = 0
	for row: int in range(table.ids.size()):
		every.append(row)
		var rect: Rect2 = table.rect(row)
		if Rect2(box).intersects(rect):
			picked.append(row)
			with_roads += 1 if table.roads[row] != Color(0, 0, 0, 0) else 0
			apart += 1 if rect.size != Vector2.ONE or table.secret[row] != 0 else 0
	rows = rows_of(table, picked, given, box)
	whole_rows = rows_of(table, every, given, Rect2i(given.west, given.north - given.height + 1, given.width, given.height))
	check(picked.size() > 200 and with_roads > 10, "the box round %s holds %d rooms of level 0: %d with roads, %d painted apart, %d footprints" % [
		app.body_view.current, picked.size(), with_roads, apart, (rows["feet"] as Array).size()])
	var wanted: Dictionary = alone(rows, ground, visited, secrets, layout)
	var wanted_whole: Dictionary = alone(whole_rows, ground, visited, secrets, layout)
	var warm_hash: int = GroundJobs.warm()
	var good: int = 0
	var wrong: PackedStringArray = []
	var started: int = Time.get_ticks_msec()
	var compile_usec: int = 0
	for round_index: int in range(rounds + whole_rounds):
		var is_whole: bool = round_index >= rounds
		var data: Dictionary = whole_rows if is_whole else rows
		var want: Dictionary = wanted_whole if is_whole else wanted
		# Compiled again in place: every operator's cache empty, as in a process just started.
		var compiling: int = Time.get_ticks_usec()
		for path: String in SCRIPTS:
			ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		compile_usec += Time.get_ticks_usec() - compiling
		# As a new distant map: its GroundJobs runs the code once here before its first job.
		var guard: GroundJobs = null if unguarded else GroundJobs.new()
		var queue := JobQueue.new()
		var got: Dictionary = {}
		start_jobs(queue, guard, data, ground, visited, secrets, layout, want["mask"], want["chain"], got)
		# Meanwhile, here: the same functions on the main thread.
		var meanwhile: int = GroundJobs.warm()
		queue.drain()
		queue.poll(1 << 30)
		var same: bool = meanwhile == warm_hash and not got.has("stale")
		for key: String in ["batch", "base", "index", "mipmaps", "tiles"]:
			if str(got.get(key, "none")) != str(want[key]):
				same = false
				if wrong.size() < 8:
					wrong.append("round %d %s: %s, not %s" % [round_index, key, got.get(key, "none"), want[key]])
		if same:
			good += 1
		elif wrong.size() < 8 and meanwhile != warm_hash:
			wrong.append("round %d: the main thread's own run gave %d, not %d" % [round_index, meanwhile, warm_hash])
	check(good == rounds + whole_rounds, "every round's batch, base, index and mipmaps are those made alone: %d of %d %s" % [
		good, rounds + whole_rounds, "; ".join(wrong)])
	print("  %d cold rounds on %d rooms and %d on the whole level (%d rooms) in %d ms, %.1f ms a round compiling; %s" % [
		rounds, picked.size(), whole_rounds, every.size(), Time.get_ticks_msec() - started,
		compile_usec / 1000.0 / maxi(rounds + whole_rounds, 1), "bare, no lane and no warm-up" if unguarded else "in the lane"])
