# tier: fast
extends "res://tests/test_support.gd"

const LandBakePlan = preload("res://src/runtime/world/land_bake_plan.gd")
const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")
const TILE := Vector2i(2, 2)
const STALE := Vector2i(3, 3)

var failed: bool = false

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
	print("land_bake_held_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
