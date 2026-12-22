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

func warm_bake() -> Node:
	var bake: Node = LandBakeScript.new()
	bake._bake_shader = LandBakeScript.variant("LAND_BAKE")
	bake._sampled_shader = LandBakeScript.variant("LAND_SAMPLED")
	return bake

func check_warm_ways() -> void:
	var shown_before: Dictionary[String, bool] = ShaderWarmup.shown_through.duplicate()
	var bake_path: String = LandBakeScript.variant("LAND_BAKE").resource_path
	var sampled_path: String = LandBakeScript.variant("LAND_SAMPLED").resource_path
	for each: Array in [[[], false, 1, "nothing compiled ahead"], [[bake_path], false, 1, "only the bake's variant compiled ahead"],
			[[bake_path, sampled_path], false, 2, "both variants shown by this start's warm-up"]]]:
		ShaderWarmup.shown_through.clear()
		for path: String in each[0]:
			ShaderWarmup.shown_through[path] = true
		var bake: Node = warm_bake()
		for step: int in range(4):
			bake.warm_step()
		check_eq(int(bake.warm_stage), int(each[1]), "%s: the land %s" % [each[2],
			"bakes at once" if each[1] == 2 else "shows its pieces and does not bake in the frame it shows them"])
		check((bake._warm_pieces as Array).is_empty() == (each[1] == 2), "%s: hidden pieces only where it waits" % each[2])
		bake.free()
	ShaderWarmup.shown_through.clear()
	var warmup := ShaderWarmup.new()
	warmup._wait = CompileWait.new()
	var kind: Dictionary = {"m": bake_path}
	warmup._wait.timed_out = true
	warmup._note_shown(kind)
	check(not ShaderWarmup.compiled_ahead(bake_path), "a kind the warm-up showed after a wait that timed out is not compiled ahead")
	warmup._wait.timed_out = false
	warmup._note_shown(kind)
	check(ShaderWarmup.compiled_ahead(bake_path), "one it showed after its wait went through is")
	warmup.free()
	await check_rounds(bake_path, sampled_path)
	ShaderWarmup.shown_through = shown_before

func marker_ran(wait: CompileWait) -> bool:
	return await await_until(func() -> bool:
		return wait._marker < 0 or WorkerThreadPool.is_task_completed(wait._marker), 10.0, "the round's marker")

func check_rounds(bake_path: String, sampled_path: String) -> void:
	ShaderWarmup.shown_through.clear()
	var bake: Node = warm_bake()
	bake._wait._clock = ThroughClock.new()
	bake.warm_step()
	bake._pieces_frame = Engine.get_frames_drawn() - LandBakeScript.PIECES_FRAMES
	bake.warm_step()
	check(bake._wait.begun(), "the wait begins once the pieces have been drawn")
	for done: int in range(LandBakeScript.WARM_ROUNDS):
		check(await marker_ran(bake._wait), "round %d's marker runs" % (done + 1))
		bake.warm_step()
		check_eq(int(bake.warm_stage), 1, "round %d's marker ran, its threads are not yet read" % (done + 1))
		bake.warm_step()
		var last: bool = done == LandBakeScript.WARM_ROUNDS - 1
		check_eq(int(bake.warm_stage), 2 if last else 1, "after round %d of %d the land %s" % [done + 1, LandBakeScript.WARM_ROUNDS,
			"bakes" if last else "still waits"])
	check_eq(LandBakeScript.WARM_ROUNDS, 2, "two rounds on every start, warm or cold")
	check_eq(str(bake.stats.get("warm_way", "")), "pieces", "the way is pieces")
	check((bake._warm_pieces as Array).is_empty(), "the pieces are freed")
	check_eq(int(bake._wait.markers_out()), 0, "no marker is left out")
	bake.free()
	var ahead: Node = warm_bake()
	ahead._wait._clock = ThroughClock.new()
	ahead.warm_step()
	ahead._pieces_frame = Engine.get_frames_drawn() - LandBakeScript.PIECES_FRAMES
	ahead.warm_step()
	ShaderWarmup.shown_through[bake_path] = true
	ShaderWarmup.shown_through[sampled_path] = true
	ahead.warm_step()
	check_eq(int(ahead.warm_stage), 2, "variants the warm-up shows while the land waits end its wait")
	check_eq(str(ahead.stats.get("warm_way", "")), "ahead", "by the warm-up's way")
	check((ahead._warm_pieces as Array).is_empty(), "and free its pieces")
	ahead.free()
	ShaderWarmup.shown_through.clear()
	await await_until(func() -> bool:
		CompileWait._collect()
		return CompileWait._let_go.is_empty(), 10.0, "the markers let go before")
	var capped := CompileWait.new()
	capped.cap_ms = 0
	var gate := Semaphore.new()
	var blockers: Array[int] = []
	for index: int in range(OS.get_processor_count() * 2):
		blockers.append(WorkerThreadPool.add_task(gate.wait, true, "land_bake_held_smoke blocker"))
	capped.begin_rounds(2, Time.get_ticks_msec() - 1, 0)
	check(capped.through(), "the cap holds while a round's marker is still queued")
	check(capped.timed_out and not capped.begun(), "and the wait ends timed out")
	check_eq(capped.markers_out(), 1, "the queued marker is let go, not waited on")
	gate.post(blockers.size())
	for task: int in blockers:
		WorkerThreadPool.wait_for_task_completion(task)
	await await_until(func() -> bool:
		CompileWait._collect()
		return capped.markers_out() == 0, 10.0, "the let-go marker")
	check_eq(capped.markers_out(), 0, "a marker let go is collected once it has run")
