# tier: fast
extends "res://tests/test_support.gd"

const LandBakePlan = preload("res://src/runtime/world/land_bake_plan.gd")
const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")
const TARGET: float = 4.0
const CEILING: float = 250.0
const HARD: float = 1000.0
const FIRST := Vector2i(-5, 3)
const STAMP_PASSES: int = 3

func levels_at(detail_texels: int, only: int = -1) -> Array[LandBakePlan.LevelState]:
	var made: Array[LandBakePlan.LevelState] = []
	for index: int in range(LandBakeScript.LEVEL_UNITS.size()):
		var chunks: int = LandBakeScript.level_chunks(index, detail_texels)
		var queue: Dictionary[Vector2i, bool] = {}
		for j: int in range(chunks if only < 0 or only == index else 0):
			for i: int in range(chunks):
				queue[FIRST + Vector2i(i, j)] = true
		made.append(LandBakePlan.LevelState.new(queue, Vector2(FIRST) + Vector2(chunks, chunks) * 0.37, chunks,
			LandBakeScript.CHUNK, LandBakeScript.chunk_subdivisions(index, detail_texels) + 1, LandBakeScript.level_passes(index),
			LandBakePlan.Cost.new()))
	return made

func order() -> Array[int]:
	return LandBakeScript.bake_order(LandBakeScript.LEVEL_UNITS.size())

func plan(flight: LandBakePlan.Plan, levels: Array[LandBakePlan.LevelState]) -> LandBakePlan.Plan:
	return LandBakePlan.plan(flight, levels, order(), TARGET, CEILING, HARD)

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
		check(next.level >= 0 and next.size > 0 and next.pass_index >= 0 and next.last_pass() < levels[next.level].passes,
			"%s: a plan names passes of one tile" % detail)
		var sum: float = LandBakePlan.predicted(levels, next.level, next.size) * float(next.passes)
		check(next.passes == 1 or (levels[next.level].cost.measured() and sum <= TARGET),
			"%s: the passes planned for one frame are one, unless the level is measured and their predicted sum is within the target (%d passes, %.2f ms)" % [detail, next.passes, sum])
		if flight != null and flight.last_pass() < levels[flight.level].passes - 1:
			check(next.pass_index == flight.last_pass() + 1 and next.origin == flight.origin and next.size == flight.size
				and next.level == flight.level, "%s: a tile's passes follow on, the next tile only after the last" % detail)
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

func held_bits_are_one_a_chunk() -> void:
	for detail: String in LandBakeScript.DETAIL_TEXELS:
		var texels: int = LandBakeScript.DETAIL_TEXELS[detail]
		var seen: Dictionary[Vector2i, Vector2i] = {}
		var own: bool = true
		var wraps: bool = true
		var fits: bool = true
		for index: int in range(LandBakeScript.LEVEL_UNITS.size()):
			var chunks: int = LandBakeScript.level_chunks(index, texels)
			fits = fits and chunks <= LandBakeScript.HELD_ROWS and chunks <= 32
			for j: int in range(chunks):
				for i: int in range(chunks):
					var chunk := FIRST + Vector2i(i, j)
					var at: Vector2i = LandBakeScript.held_bit(index, chunks, chunk)
					own = own and not seen.has(at)
					seen[at] = chunk
					fits = fits and at.y >= 0 and at.y < 32 and at.x >= index * LandBakeScript.HELD_ROWS \
						and at.x < (index + 1) * LandBakeScript.HELD_ROWS
					wraps = wraps and LandBakeScript.held_bit(index, chunks, chunk + Vector2i(chunks, -chunks)) == at
		check(own, "%s: every chunk of a level's window has its own bit, apart from every other level's" % detail)
		check(fits, "%s: a level's bits lie in its own rows of the held array, 32 to a row" % detail)
		check(wraps, "%s: a chunk a window away takes the same bit (the level wraps)" % detail)

func frame_holds_the_passes_that_fit(case: String, levels: Array[LandBakePlan.LevelState], made: LandBakePlan.Plan) -> void:
	var one: float = LandBakePlan.predicted(levels, made.level, made.size)
	var left: int = levels[made.level].passes - made.pass_index
	check(made.passes >= 1 and made.passes <= left, "%s: a frame plans between one pass and the passes left (%d of %d)" % [case, made.passes, left])
	check(made.passes == 1 or one * float(made.passes) <= TARGET,
		"%s: a frame's passes fit the target unless it is the single pass of the floor (%d at %.2f ms)" % [case, made.passes, one])
	check(made.passes == left or one * float(made.passes + 1) > TARGET,
		"%s: a frame takes as many of the tile's passes as fit the target (%d of %d at %.2f ms)" % [case, made.passes, left, one])

func chosen_tile_finishes_the_most_chunks_a_millisecond() -> void:
	for detail: String in LandBakeScript.DETAIL_TEXELS:
		var texels: int = LandBakeScript.DETAIL_TEXELS[detail]
		for index: int in range(LandBakeScript.LEVEL_UNITS.size()):
			for passes: int in range(1, 7):
				for size: int in LandBakePlan.sizes_for(LandBakeScript.level_chunks(index, texels)):
					for ms: float in [0.05, 0.3, 0.8, 1.5, 3.0]:
						var levels: Array[LandBakePlan.LevelState] = levels_at(texels, index)
						levels[index].passes = passes
						LandBakePlan.measured(levels[index], size, ms)
						var made: LandBakePlan.Plan = plan(null, levels)
						if made == null or made.stop != "":
							continue
						var options: Array[int] = [LandBakePlan.tile_size(levels, index, TARGET)]
						var whole: int = LandBakePlan.tile_size(levels, index, TARGET, passes)
						if LandBakePlan.passes_for(levels, index, whole, TARGET, passes) == passes:
							options.append(whole)
						var case: String = "%s: level %d at %d passes, a %d-chunk pass of %.2f ms" % [detail, index, passes, size, ms]
						frame_holds_the_passes_that_fit(case, levels, made)
						if made.last_pass() < passes - 1:
							var started := LandBakePlan.Plan.new()
							started.level = made.level
							started.origin = made.origin
							started.size = made.size
							frame_holds_the_passes_that_fit(case + ", the next frame of a tile begun with one pass", levels,
								plan(started, levels))
						var finished: float = LandBakePlan.throughput(levels, index, made.size)
						for option: int in options:
							check(finished >= LandBakePlan.throughput(levels, index, option),
								"%s: level %d at %d passes, a %d-chunk pass of %.2f ms: the tile chosen (%d) finishes no fewer chunks a predicted millisecond than %d"
								% [detail, index, passes, size, ms, made.size, option])

func run() -> void:
	held_bits_are_one_a_chunk()
	chosen_tile_finishes_the_most_chunks_a_millisecond()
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
			var spike: Array[LandBakePlan.LevelState] = levels_at(texels)
			LandBakePlan.measured(spike[index], smallest, CEILING * 1.5)
			check(stop_of(plan(null, spike)) == "", "%s: one reading of level %d over the ceiling alone does not stop the bake" % [detail, index])
			LandBakePlan.measured(spike[index], smallest, 1.0)
			check(stop_of(plan(null, spike)) == "", "%s: a spike then a normal reading of level %d: no stop" % [detail, index])
			var far: Array[LandBakePlan.LevelState] = levels_at(texels)
			LandBakePlan.measured(far[index], smallest, HARD * 1.01)
			check(stop_of(plan(null, far)) == LandBakePlan.STOP_MEASURED, "%s: one reading of level %d past the hard limit stops the bake" % [detail, index])
			var slow: Array[LandBakePlan.LevelState] = levels_at(texels)
			LandBakePlan.measured(slow[index], smallest, CEILING * 1.01)
			LandBakePlan.measured(slow[index], smallest, CEILING * 1.01)
			var stopped: LandBakePlan.Plan = plan(null, slow)
			check(stop_of(stopped) == LandBakePlan.STOP_MEASURED and stopped.level == index and stopped.ms > CEILING,
				"%s: two passes in a row of level %d's smallest tile over the ceiling stop the bake, naming the level and the ms" % [detail, index])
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
		LandBakePlan.measured(guarded[0], smallest, CEILING / ratio * 1.02)
		for index: int in range(1, coarsest):
			guarded[index].queue.clear()
		var refused: LandBakePlan.Plan = plan(null, guarded)
		check(stop_of(refused) == LandBakePlan.STOP_PREDICTED and refused.level == coarsest and refused.ms > CEILING,
			"%s: a level whose first pass is predicted over the ceiling is never drawn: the bake stops" % detail)
	var spiked: Array[LandBakePlan.LevelState] = levels_at(1024)
	var heavy: float = LandBakePlan.work(spiked[count - 1], smallest) / LandBakePlan.work(spiked[0], smallest)
	LandBakePlan.measured(spiked[0], smallest, 0.1)
	LandBakePlan.measured(spiked[0], smallest, CEILING / heavy * 1.5)
	for index: int in range(1, count - 1):
		spiked[index].queue.clear()
	check(stop_of(plan(null, spiked)) == "",
		"a level's first pass is predicted for a stop from the lower of the last two readings: one spike does not stop it")
	var cheap: Array[LandBakePlan.LevelState] = levels_at(1024)
	LandBakePlan.measured(cheap[0], smallest, TARGET * 0.001)
	for index: int in range(1, count):
		cheap[index].queue.clear()
	var whole: LandBakePlan.Plan = plan(null, cheap)
	check(whole != null and whole.passes == cheap[whole.level].passes,
		"a measured level whose passes fit the target draws all of a tile's passes in one frame, as before")
	for detail: String in LandBakeScript.DETAIL_TEXELS:
		var silent: Array[LandBakePlan.LevelState] = levels_at(LandBakeScript.DETAIL_TEXELS[detail])
		var flight: LandBakePlan.Plan = null
		var plans: int = 0
		var blind_ok: bool = true
		while plans < 100000:
			var next: LandBakePlan.Plan = plan(flight, silent)
			if next == null:
				break
			plans += 1
			if not next.stop.is_empty() or next.size != smallest or next.passes != 1:
				blind_ok = false
				break
			if next.pass_index == 0:
				for chunk: Vector2i in LandBakePlan.tile_chunks(next.origin, next.size):
					silent[next.level].queue.erase(chunk)
			silent[next.level].cost.unmeasured += 1
			flight = next
		check(blind_ok, "%s: with no GPU time every plan is one pass of the smallest tile and the bake never stops" % detail)
		check(silent.all(func(level: LandBakePlan.LevelState) -> bool: return level.queue.is_empty()),
			"%s: with no GPU time the levels still fill" % detail)
		check(LandBakePlan.blind(silent), "%s: a bake that never got a reading is known as blind" % detail)
	for offset: int in [0, 1, 2, 3]:
		for lost_frame: int in [-1, 13, 20]:
			var passes := PackedInt32Array()
			var drawn := PackedInt64Array()
			var learned: int = -1
			var readings: Dictionary[int, float] = {}
			var losses: Array[int] = []
			for frame: int in range(10, 40):
				if frame < 34:
					passes.append(frame % STAMP_PASSES)
					drawn.append(frame)
				var captured: int = frame
				var source: int = captured - offset
				var times: Dictionary[int, float] = {}
				if source >= 10 and source < 34 and source != lost_frame:
					times[source % STAMP_PASSES] = float(source)
				var found: Dictionary = LandBakePlan.match_stamps(passes, drawn, learned, captured, times)
				learned = int(found["offset"])
				var done: Array[int] = []
				for k: int in (found["taken"] as Dictionary):
					readings[int(drawn[k])] = float(found["taken"][k])
					done.append(k)
				for k: int in (found["lost"] as Array):
					losses.append(int(drawn[k]))
					done.append(k)
				done.sort()
				done.reverse()
				for k: int in done:
					passes.remove_at(k)
					drawn.remove_at(k)
			check(learned == offset, "stamps %d frames late: the offset is learnt from the exact case (%d)" % [offset, learned])
			var own: bool = true
			for frame: int in readings:
				own = own and is_equal_approx(readings[frame], float(frame))
			check(own, "stamps %d frames late, the stamp of frame %d lost: every reading goes to the draw it came from" % [offset, lost_frame])
			var expected_readings: int = 24 - (1 if lost_frame >= 10 else 0)
			check(readings.size() == expected_readings, "stamps %d frames late, frame %d lost: every other draw has its reading (%d of %d)" % [offset, lost_frame, readings.size(), expected_readings])
			check(lost_frame < 10 or losses == [lost_frame], "stamps %d frames late: the draw whose stamp was lost is counted unmeasured, and only it: %s" % [offset, losses])
	end_test(0)
