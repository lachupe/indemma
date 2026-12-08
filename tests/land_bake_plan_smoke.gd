# tier: fast
extends "res://tests/test_support.gd"

const LandBakePlan = preload("res://src/runtime/world/land_bake_plan.gd")
const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")
const TARGET: float = 4.0
const CEILING: float = 250.0
const FIRST := Vector2i(-5, 3)

func levels_at(detail_texels: int) -> Array[LandBakePlan.LevelState]:
	var made: Array[LandBakePlan.LevelState] = []
	for index: int in range(LandBakeScript.LEVEL_UNITS.size()):
		var chunks: int = LandBakeScript.level_chunks(index, detail_texels)
		var queue: Dictionary[Vector2i, bool] = {}
		for j: int in range(chunks):
			for i: int in range(chunks):
				queue[FIRST + Vector2i(i, j)] = true
		made.append(LandBakePlan.LevelState.new(queue, Vector2(FIRST) + Vector2(chunks, chunks) * 0.37, chunks,
			LandBakeScript.CHUNK, LandBakeScript.chunk_subdivisions(index, detail_texels) + 1, LandBakePlan.Cost.new()))
	return made

func order() -> Array[int]:
	return LandBakeScript.bake_order(LandBakeScript.LEVEL_UNITS.size())

func plan(flight: LandBakePlan.Plan, levels: Array[LandBakePlan.LevelState]) -> LandBakePlan.Plan:
	return LandBakePlan.plan(flight, levels, order(), TARGET, CEILING)

func stop_of(made: LandBakePlan.Plan) -> String:
	return "" if made == null else made.stop

func cover_all(detail: String, levels: Array[LandBakePlan.LevelState]) -> void:
	var flight: LandBakePlan.Plan = null
	var plans: int = 0
	var started: Dictionary[int, bool] = {}
	while plans < 100000:
		var next: LandBakePlan.Plan = plan(flight, levels)
		if next == null:
			break
		plans += 1
		if not next.stop.is_empty():
			check(false, "%s: cheap passes never stop the bake: %s" % [detail, next.stop])
			break
		check(next.level >= 0 and next.size > 0 and next.pass_index >= 0 and next.pass_index < LandBakePlan.PASSES,
			"%s: a plan names one pass of one tile" % detail)
		if flight != null and flight.pass_index < LandBakePlan.PASSES - 1:
			check(next.pass_index == flight.pass_index + 1 and next.origin == flight.origin and next.size == flight.size
				and next.level == flight.level, "%s: a tile's passes follow one a plan, the next only after the last" % detail)
		else:
			check(next.pass_index == 0, "%s: a new tile starts at its first pass" % detail)
			if not started.has(next.level):
				var finer_ready: bool = true
				for finer: int in range(next.level):
					finer_ready = finer_ready and (levels[finer].cost.measured() or levels[finer].queue.is_empty())
				check(finer_ready, "%s: level %d is first drawn only after every finer level is measured" % [detail, next.level])
				started[next.level] = true
			var queue: Dictionary = levels[next.level].queue
			for chunk: Vector2i in LandBakePlan.tile_chunks(next.origin, next.size):
				check(queue.has(chunk), "%s: a tile covers only chunks still to bake, each once" % detail)
				queue.erase(chunk)
			if not levels[next.level].cost.measured():
				LandBakePlan.measured(levels[next.level], next.size, 0.01)
		flight = next
	for index: int in range(levels.size()):
		check(levels[index].queue.is_empty(), "%s: every chunk of level %d's square is covered by the tiles planned" % [detail, index])

func run() -> void:
	var count: int = LandBakeScript.LEVEL_UNITS.size()
	var smallest: int = LandBakePlan.TILE_CHUNKS[0]
	for detail: String in LandBakeScript.DETAIL_TEXELS:
		var texels: int = LandBakeScript.DETAIL_TEXELS[detail]
		var levels: Array[LandBakePlan.LevelState] = levels_at(texels)
		var first: LandBakePlan.Plan = plan(null, levels)
		check(first != null and first.level == 0 and first.size == smallest and first.pass_index == 0,
			"%s: the first plan is the first pass of the smallest tile of the finest level" % detail)
		levels[0].queue.erase(first.origin)
		var waiting: LandBakePlan.Plan = plan(null, levels)
		check(waiting != null and waiting.level == 0 and waiting.size == smallest,
			"%s: until a pass is measured only the finest level's smallest tiles are drawn" % detail)
		cover_all(detail, levels_at(texels))
		for index: int in range(count):
			var chunks: int = LandBakeScript.level_chunks(index, texels)
			for size: int in LandBakePlan.sizes_for(chunks):
				check(chunks % size == 0, "%s: level %d's tile of %d chunks divides its %d chunks, so an aligned tile never wraps" % [detail, index, size, chunks])
				var over: Array[LandBakePlan.LevelState] = levels_at(texels)
				LandBakePlan.measured(over[index], size, TARGET * 1.01)
				var next_size: int = LandBakePlan.tile_size(over, index, TARGET)
				check(next_size <= maxi(smallest, size / 2),
					"%s: a pass over the target at %d chunks across makes level %d's next tile at most half: %d" % [detail, size, index, next_size])
				var under: Array[LandBakePlan.LevelState] = levels_at(texels)
				LandBakePlan.measured(under[index], size, TARGET * 0.001)
				check(LandBakePlan.tile_size(under, index, TARGET) <= size * 2,
					"%s: level %d's tile grows at most to twice the size measured" % [detail, index])
			check(LandBakePlan.tile_size(levels_at(texels), index, TARGET) == smallest,
				"%s: level %d with no measured pass draws the smallest tile" % [detail, index])
			var slow: Array[LandBakePlan.LevelState] = levels_at(texels)
			LandBakePlan.measured(slow[index], smallest, CEILING * 1.01)
			var stopped: LandBakePlan.Plan = plan(null, slow)
			check(stop_of(stopped) == LandBakePlan.STOP_MEASURED and stopped.level == index and stopped.ms > CEILING,
				"%s: a pass of level %d's smallest tile over the ceiling stops the bake, naming the level and the ms" % [detail, index])
			var halfway := LandBakePlan.Plan.new()
			halfway.level = index
			halfway.size = smallest
			check(stop_of(plan(halfway, slow)) == LandBakePlan.STOP_MEASURED,
				"%s: once level %d is over the ceiling no pass is planned, not even the rest of a tile" % [detail, index])
			if index > 0:
				check(LandBakePlan.work(slow[index], smallest) >= LandBakePlan.work(slow[index - 1], smallest),
					"%s: a coarser level's tile is predicted no cheaper than a finer one's (more vertices, the same pixels)" % detail)
		var guarded: Array[LandBakePlan.LevelState] = levels_at(texels)
		var coarsest: int = count - 1
		var ratio: float = LandBakePlan.work(guarded[coarsest], smallest) / LandBakePlan.work(guarded[0], smallest)
		LandBakePlan.measured(guarded[0], smallest, CEILING / ratio * 1.01)
		for index: int in range(1, coarsest):
			guarded[index].queue.clear()
		var refused: LandBakePlan.Plan = plan(null, guarded)
		check(stop_of(refused) == LandBakePlan.STOP_PREDICTED and refused.level == coarsest and refused.ms > CEILING,
			"%s: a level whose first pass is predicted over the ceiling is never drawn: the bake stops" % detail)
	var silent: Array[LandBakePlan.LevelState] = levels_at(1024)
	silent[0].cost.unmeasured = LandBakePlan.UNMEASURED_LIMIT
	check(stop_of(plan(null, silent)) == LandBakePlan.STOP_NO_GPU_TIME,
		"a driver that gives no GPU time stops the bake rather than drawing blind, a reason of its own")
	end_test(0)
