# tier: fast
extends "res://tests/test_support.gd"

const LandBakePlan = preload("res://src/runtime/world/land_bake_plan.gd")
const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")
const TILE := Vector2i(2, 2)
const STALE := Vector2i(3, 3)

var failed: bool = false

class ThroughClock extends WorkerClock:
	func readable() -> bool:
		return true

	func through() -> bool:
		return true

class PlantedClock extends WorkerClock:
	var busy: bool = false

	func readable() -> bool:
		return true

	func working() -> bool:
		return busy

	func through() -> bool:
		return not busy

class UnreadClock extends WorkerClock:
	func readable() -> bool:
		return false

	func through() -> bool:
		return true

class PlantedTerrain extends Node3D:
	var rings: Array = []
	var land_bake: Node = null
	var land_detail: String = ""


func run() -> void:
	var bake: Node = LandBakeScript.new()
	var level: LandBakeScript.Level = LandBakeScript.Level.new()
	level.units = LandBakeScript.LEVEL_UNITS[0]
	level.texels = LandBakeScript.DETAIL_TEXELS["low"]
	level.chunks = level.texels / LandBakeScript.CHUNK
	level.origin = Vector2.ZERO
	bake.levels.append(level)
	bake.warm_stage = 2
	bake.held_bits.resize(LandBakeScript.LEVEL_UNITS.size() * LandBakeScript.HELD_ROWS)
	bake.held_bits.fill(0)
	var stale_slot: Vector2i = level.slot(STALE)
	level.held[stale_slot] = STALE
	bake.hold(0, stale_slot, true)
	var held_before: PackedInt32Array = bake.held_bits.duplicate()
	for bake_pass: int in range(LandBakeScript.PASSES):
		bake.pass_viewports.append(SubViewport.new())
	var tile := LandBakePlan.Plan.new()
	tile.level = 0
	tile.origin = TILE
	tile.size = 2
	tile.passes = LandBakeScript.PASSES
	bake.flight = tile
	bake.begin_renders()
	bake.draw_pass(tile)
	var centre: Vector2 = Vector2.ONE * level.units * 0.5
	bake.update(centre)
	check(bake.flight == tile and bake.renders_out(), "a tile whose passes no drawn frame has rendered yet stays in flight, unheld and unplanned")
	check(bake.held_bits == held_before, "nothing is held before the renderer reports the passes drawn")
	var calls := PackedInt32Array()
	for bake_pass: int in range(LandBakeScript.PASSES):
		calls.append(0 if bake_pass == 2 else 1)
	bake.took_renders(calls)
	check(not bake.renders_out(), "a drawn frame answers every asked pass")
	bake.land_flight()
	check(bake.flight == null, "a tile with a pass that drew nothing leaves the flight")
	check(bake.held_bits == held_before, "a pass that drew nothing holds no slot: the held bits are as before")
	for chunk: Vector2i in LandBakePlan.tile_chunks(tile.origin, tile.size):
		var stale: bool = chunk == STALE
		check(level.holds(chunk) == stale, "chunk %s keeps what it showed before (held %s)" % [chunk, stale])
		check(level.queue.has(chunk) and bool(level.queue[chunk]) != stale,
			"chunk %s is queued again, %s" % [chunk, "as stale" if stale else "as bare"])
	check_eq(int(bake.stats["blank_tiles"]), 1, "the blank tile is counted")
	for viewport: SubViewport in bake.pass_viewports:
		viewport.free()
	bake.free()
	await check_warm_ways()
	print("land_bake_held_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func warm_bake(record: FeatureWarm, frame: Array[int]) -> Node:
	var bake: Node = LandBakeScript.new()
	bake.pick_variants(false)
	bake.materials_unseen = record.unseen
	bake.frames_drawn = func() -> int: return frame[0]
	bake.clock_ms = func() -> int: return 1000
	return bake

func check_warm_ways() -> void:
	var bake_path: String = LandBakeScript.variant("LAND_BAKE").resource_path
	var sampled_path: String = LandBakeScript.variant("LAND_SAMPLED").resource_path
	for each: Array in [[[], 1, "nothing compiled ahead"], [[bake_path], 1, "only the bake's variant compiled ahead"],
			[[bake_path, sampled_path], 2, "both variants shown by this start's warm-up"]]:
		var record := FeatureWarm.new()
		record.see(PackedStringArray(each[0]))
		var frame: Array[int] = [0]
		var bake: Node = warm_bake(record, frame)
		for step: int in range(4):
			bake.warm_step()
		check_eq(int(bake.warm_stage), int(each[1]), "%s: the land %s" % [each[2],
			"bakes at once" if each[1] == 2 else "shows its pieces and does not bake in the frame it shows them"])
		check((int(bake.pieces_out()) == 0) == (each[1] == 2), "%s: hidden pieces only where it waits" % each[2])
		bake.free()
		record.free()
	var unwired: Node = LandBakeScript.new()
	unwired.pick_variants(false)
	check(not unwired.compiled_ahead(), "a land bake given no record takes nothing as compiled ahead")
	unwired.free()
	var timed := CompileWait.new()
	timed.timed_out = true
	check(not ShaderWarmup.shown_compiled(false, timed), "a kind the warm-up showed after a wait that timed out is not compiled ahead")
	timed.timed_out = false
	check(ShaderWarmup.shown_compiled(false, timed), "one it showed after its wait went through is")
	await check_rounds(bake_path, sampled_path)

func marker_ran(wait: CompileWait) -> bool:
	return await await_until(wait.marker_ran, 10.0, "the round's marker")

func pieces_drawn(bake: Node, frame: Array[int], what: String) -> void:
	frame[0] += LandBakeScript.PIECES_FRAMES - 1
	bake.warm_step()
	check_eq(int(bake.wait.rounds_done), 0, "%s: one frame short of the pieces' frames no round has ended" % what)
	check(not bake.wait.begun() and int(bake.pieces_out()) > 0, "%s: nor has the wait begun, the pieces still out" % what)
	frame[0] += 1
	bake.warm_step()

func check_round_floor() -> void:
	var record := FeatureWarm.new()
	var frame: Array[int] = [0]
	var now: Array[int] = [1000]
	var bake: Node = warm_bake(record, frame)
	bake.clock_ms = func() -> int: return now[0]
	bake.wait = CompileWait.new(UnreadClock.new())
	bake.warm_step()
	pieces_drawn(bake, frame, "unread clocks")
	check(bake.wait.begun(), "unread clocks: the wait begins once the pieces have been drawn")
	check(await marker_ran(bake.wait), "unread clocks: round 1's marker runs")
	var marked: int = now[0]
	bake.warm_step()
	now[0] = marked + LandBakeScript.WARM_LEAST_MS - 1
	bake.warm_step()
	check_eq(int(bake.wait.rounds_done), 0, "where the threads' clocks cannot be read a round lasts its least: not ended 1 ms before")
	now[0] = marked + LandBakeScript.WARM_LEAST_MS
	bake.warm_step()
	check_eq(int(bake.wait.rounds_done), 1, "and ended at it")
	check_eq(int(bake.warm_stage), 1, "the land still waits for its second round")
	bake.wait.finish()
	bake.free()
	record.free()

func check_rounds(bake_path: String, sampled_path: String) -> void:
	var record := FeatureWarm.new()
	var frame: Array[int] = [0]
	var bake: Node = warm_bake(record, frame)
	bake.wait = CompileWait.new(ThroughClock.new())
	bake.warm_step()
	pieces_drawn(bake, frame, "readable clocks")
	check(bake.wait.begun(), "the wait begins once the pieces have been drawn")
	for done: int in range(LandBakeScript.WARM_ROUNDS):
		check(await marker_ran(bake.wait), "round %d's marker runs" % (done + 1))
		bake.warm_step()
		check_eq(int(bake.warm_stage), 1, "round %d's marker ran, its threads are not yet read" % (done + 1))
		bake.warm_step()
		var last: bool = done == LandBakeScript.WARM_ROUNDS - 1
		check_eq(int(bake.warm_stage), 2 if last else 1, "after round %d of %d the land %s" % [done + 1, LandBakeScript.WARM_ROUNDS,
			"bakes" if last else "still waits"])
	check_eq(LandBakeScript.WARM_ROUNDS, 2, "two rounds on every start, warm or cold")
	check_eq(str(bake.stats.get("warm_way", "")), "pieces", "the way is pieces")
	check_eq(int(bake.pieces_out()), 0, "the pieces are freed")
	check_eq(int(bake.wait.markers_out()), 0, "no marker is left out")
	bake.free()
	var ahead: Node = warm_bake(record, frame)
	ahead.wait = CompileWait.new(ThroughClock.new())
	ahead.warm_step()
	pieces_drawn(ahead, frame, "the warm-up's way")
	record.see(PackedStringArray([bake_path, sampled_path]))
	ahead.warm_step()
	check_eq(int(ahead.warm_stage), 2, "variants the warm-up shows while the land waits end its wait")
	check_eq(str(ahead.stats.get("warm_way", "")), "ahead", "by the warm-up's way")
	check_eq(int(ahead.pieces_out()), 0, "and free its pieces")
	ahead.free()
	record.free()
	await check_round_floor()
	await await_until(func() -> bool:
		Workers.collect_let_go()
		return Workers.let_go_out() == 0, 10.0, "the markers let go before")
	await check_gives_up()
	check_compiled_for()

func check_compiled_for() -> void:
	var terrain := PlantedTerrain.new()
	check(LandBakeScript.compiled_for(null) and LandBakeScript.compiled_for(terrain), "no terrain, or one with no land, has nothing to wait for")
	terrain.rings = [Node3D.new()]
	check(LandBakeScript.compiled_for(terrain) == (not LandBakeScript.available()), "a land whose bake is not made yet is waited for where one will be made")
	terrain.land_detail = "low"
	check(LandBakeScript.compiled_for(terrain), "one decided against (off, not allowed, stopped) is not")
	terrain.land_detail = ""
	var bake: Node = LandBakeScript.new()
	terrain.land_bake = bake
	check(not LandBakeScript.compiled_for(terrain), "a bake not through its variants is waited for")
	bake.warm_stage = 2
	check(LandBakeScript.compiled_for(terrain), "and not once they are")
	bake.free()
	for ring: Node in terrain.rings:
		ring.free()
	terrain.free()


func check_gives_up() -> void:
	var record := FeatureWarm.new()
	var frame: Array[int] = [0]
	var now: Array[int] = [1000]
	var threads := PlantedClock.new()
	threads.busy = true
	var bake: Node = warm_bake(record, frame)
	bake.clock_ms = func() -> int: return now[0]
	bake.wait = CompileWait.new(threads)
	var gate := Semaphore.new()
	var blockers: Array[int] = []
	for index: int in range(OS.get_processor_count() * 2):
		blockers.append(WorkerThreadPool.add_task(gate.wait, true, "land_bake_held_smoke blocker"))
	bake.warm_step()
	pieces_drawn(bake, frame, "a full pool")
	for minute: int in range(20):
		now[0] += 60000
		bake.warm_step()
	check(not bake.compiled() and bake.wait.begun(), "twenty minutes of compiling: the land still waits, and so does play")
	threads.busy = false
	now[0] += 1000
	bake.warm_step()
	check(not bake.compiled(), "a pool that stands still is waited for too")
	bake.draws = func() -> bool: return false
	bake.wait.stall.still_ms = CompileStall.MOST_MS
	now[0] += 1000
	bake.warm_step()
	check(not bake.compiled() and bake.wait.stall.still_ms == 0, "a window that is not drawn never counts towards the limit")
	bake.draws = func() -> bool: return true
	now[0] += 1000
	bake.warm_step()
	check(not bake.compiled(), "and drawing again starts the count afresh")
	bake.wait.stall.still_ms = CompileStall.MOST_MS
	now[0] += 1000
	bake.warm_step()
	check(bake.compiled() and bake.stopped and str(bake.stats["warm_way"]) == "hung",
		"past it the land draws live: it never draws with a variant that has not come through")
	check(bake.wait.timed_out and not bake.wait.begun(), "and the wait ends timed out")
	check_eq(int(bake.wait.markers_out()), 1, "the queued marker is let go to Workers, not waited on")
	gate.post(blockers.size())
	for task: int in blockers:
		WorkerThreadPool.wait_for_task_completion(task)
	await await_until(func() -> bool:
		Workers.collect_let_go()
		return int(bake.wait.markers_out()) == 0, 10.0, "the let-go marker")
	check_eq(int(bake.wait.markers_out()), 0, "a marker let go is collected by Workers once it has run")
	bake.free()
	record.free()
