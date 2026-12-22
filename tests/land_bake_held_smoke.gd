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
	check_warm_ways()
	print("land_bake_held_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func warm_bake() -> Node:
	var bake: Node = LandBakeScript.new()
	bake._bake_shader = LandBakeScript.variant("LAND_BAKE")
	bake._sampled_shader = LandBakeScript.variant("LAND_SAMPLED")
	return bake

func check_warm_ways() -> void:
	var shown_before: Dictionary[String, bool] = ShaderWarmup.shown_through.duplicate()
	var warm_before: bool = ShaderWarmup.started_warm
	var bake_path: String = LandBakeScript.variant("LAND_BAKE").resource_path
	var sampled_path: String = LandBakeScript.variant("LAND_SAMPLED").resource_path
	for each: Array in [[[], false, 1, "nothing compiled ahead"], [[bake_path], false, 1, "only the bake's variant compiled ahead"],
			[[bake_path, sampled_path], false, 2, "both variants shown by this start's warm-up"], [[], true, 1, "a start proven warm by its stamp"]]:
		ShaderWarmup.shown_through.clear()
		for path: String in each[0]:
			ShaderWarmup.shown_through[path] = true
		ShaderWarmup.started_warm = each[1]
		var bake: Node = warm_bake()
		for step: int in range(4):
			bake.warm_step()
		check_eq(int(bake.warm_stage), int(each[2]), "%s: the land %s" % [each[3],
			"bakes at once" if each[2] == 2 else "shows its pieces and does not bake in the frame it shows them"])
		check((bake._warm_pieces as Array).is_empty() == (each[2] == 2), "%s: hidden pieces only where it waits" % each[3])
		bake.free()
	ShaderWarmup.shown_through.clear()
	ShaderWarmup.started_warm = false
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
	check_rounds(bake_path, sampled_path)
	ShaderWarmup.shown_through = shown_before
	ShaderWarmup.started_warm = warm_before

func marker_ran(wait: CompileWait) -> bool:
	var until: int = Time.get_ticks_msec() + 2000
	while wait._marker >= 0 and not WorkerThreadPool.is_task_completed(wait._marker) and Time.get_ticks_msec() < until:
		pass
	return wait._marker >= 0 and WorkerThreadPool.is_task_completed(wait._marker)

func check_rounds(bake_path: String, sampled_path: String) -> void:
	for each: Array in [[false, 2, "pieces", "a cold start"], [true, 1, "stamp", "a start proven warm by its stamp"]]:
		ShaderWarmup.shown_through.clear()
		ShaderWarmup.started_warm = each[0]
		var bake: Node = warm_bake()
		bake._wait._clock = ThroughClock.new()
		bake.warm_step()
		bake._pieces_frame = Engine.get_frames_drawn() - LandBakeScript.PIECES_FRAMES
		bake.warm_step()
		check(bake._wait.begun(), "%s: the wait begins once the pieces have been drawn" % each[3])
		for done: int in range(int(each[1])):
			check(marker_ran(bake._wait), "%s: round %d's marker runs" % [each[3], done + 1])
			bake.warm_step()
			check_eq(int(bake.warm_stage), 1, "%s: the round's marker ran, its threads are not yet read" % each[3])
			bake.warm_step()
			var last: bool = done == int(each[1]) - 1
			check_eq(int(bake.warm_stage), 2 if last else 1, "%s: after round %d of %d the land %s" % [each[3], done + 1, each[1],
				"bakes" if last else "still waits"])
		check_eq(str(bake.stats.get("warm_way", "")), str(each[2]), "%s: the way is %s" % [each[3], each[2]])
		check((bake._warm_pieces as Array).is_empty(), "%s: the pieces are freed" % each[3])
		check_eq(int(bake._wait.markers_out()), 0, "%s: no marker is left out" % each[3])
		bake.free()
	ShaderWarmup.shown_through.clear()
	ShaderWarmup.started_warm = false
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
