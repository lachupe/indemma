extends RefCounted

const TILE_CHUNKS: Array[int] = [1, 2, 4]
const PIXEL_COST: float = 1.0
const VERTEX_COST: float = 12.0
const BLIND_PASSES: int = 6
const STOP_MEASURED: String = "measured"
const STOP_PREDICTED: String = "predicted"
const CHANGE_REACH: float = 32.0

class Cost:
	var last: float = 0.0
	var size: int = 0
	var rate: float = 0.0
	var previous: float = 0.0
	var previous_size: int = 0
	var previous_rate: float = 0.0
	var mean: float = 0.0
	var worst: float = 0.0
	var draws: int = 0
	var unmeasured: int = 0

	func measured() -> bool:
		return size > 0

	func blind() -> bool:
		return not measured() and unmeasured >= BLIND_PASSES

	func steady() -> bool:
		return previous_size > 0

	func steady_rate() -> float:
		return minf(rate, previous_rate)

class LevelState:
	var queue: Dictionary = {}
	var centre := Vector2.ZERO
	var chunks: int = 1
	var texels: int = 1
	var segments: int = 1
	var passes: int = 1
	var cost: Cost

	func _init(p_queue: Dictionary, p_centre: Vector2, p_chunks: int, p_texels: int, p_segments: int, p_passes: int,
			p_cost: Cost) -> void:
		queue = p_queue
		centre = p_centre
		chunks = p_chunks
		texels = p_texels
		segments = p_segments
		passes = p_passes
		cost = p_cost

class Plan:
	var level: int = -1
	var origin := Vector2i.ZERO
	var size: int = 0
	var pass_index: int = 0
	var passes: int = 1
	var bare: bool = true
	var stop: String = ""
	var ms: float = 0.0

	func next_pass() -> Plan:
		var made := Plan.new()
		made.level = level
		made.origin = origin
		made.size = size
		made.pass_index = pass_index + passes
		made.bare = bare
		return made

	func last_pass() -> int:
		return pass_index + passes - 1

static func work(level: LevelState, size: int) -> float:
	var pixels: float = float(size * level.texels)
	var vertices: float = float(size * level.segments + 1)
	return pixels * pixels * PIXEL_COST + vertices * vertices * VERTEX_COST

static func measured(level: LevelState, size: int, ms: float) -> void:
	var cost: Cost = level.cost
	cost.draws += 1
	cost.mean += (ms - cost.mean) / float(cost.draws)
	cost.worst = maxf(cost.worst, ms)
	cost.previous = cost.last
	cost.previous_size = cost.size
	cost.previous_rate = cost.rate
	cost.last = ms
	cost.size = size
	cost.rate = ms / work(level, size)

static func rate_of(levels: Array[LevelState], index: int, steady: bool = false) -> float:
	var own: Cost = levels[index].cost
	if own.measured():
		if not steady:
			return own.rate
		return own.steady_rate() if own.steady() else -1.0
	var rate: float = -1.0
	for level: LevelState in levels:
		if steady and level.cost.steady():
			rate = maxf(rate, level.cost.steady_rate())
		elif not steady and level.cost.measured():
			rate = maxf(rate, level.cost.rate)
	return rate

static func predicted(levels: Array[LevelState], index: int, size: int, steady: bool = false) -> float:
	var rate: float = rate_of(levels, index, steady)
	return INF if rate < 0.0 else rate * work(levels[index], size)

static func throughput(levels: Array[LevelState], index: int, size: int) -> float:
	var ms: float = predicted(levels, index, size) * float(levels[index].passes)
	return INF if ms <= 0.0 else float(size * size) / ms

static func known(level: LevelState) -> bool:
	return level.cost.measured() or level.cost.blind() or level.queue.is_empty()

static func any_measured(levels: Array[LevelState]) -> bool:
	return levels.any(func(level: LevelState) -> bool: return level.cost.measured())

static func blind(levels: Array[LevelState]) -> bool:
	return not any_measured(levels) and levels.any(func(level: LevelState) -> bool: return level.cost.blind())

static func admitted(levels: Array[LevelState], index: int, ceiling_ms: float) -> bool:
	if levels[index].cost.measured():
		return true
	if not any_measured(levels):
		return levels.slice(0, index).all(func(level: LevelState) -> bool: return known(level))
	return predicted(levels, index, TILE_CHUNKS[0]) <= ceiling_ms

static func can_learn(levels: Array[LevelState]) -> bool:
	return levels.any(func(level: LevelState) -> bool: return level.cost.measured() and not level.queue.is_empty())

static func sizes_for(chunks: int) -> Array[int]:
	var sizes: Array[int] = []
	for size: int in TILE_CHUNKS:
		if chunks % size == 0:
			sizes.append(size)
	return sizes

static func tile_size(levels: Array[LevelState], index: int, target_ms: float, passes: int = 1) -> int:
	var level: LevelState = levels[index]
	var sizes: Array[int] = sizes_for(level.chunks)
	var chosen: int = sizes[0]
	if not level.cost.measured():
		return chosen
	for size: int in sizes:
		if size <= level.cost.size * 2 and predicted(levels, index, size) * float(passes) <= target_ms:
			chosen = size
	return chosen

static func passes_for(levels: Array[LevelState], index: int, size: int, target_ms: float, left: int) -> int:
	if not levels[index].cost.measured():
		return 1
	var ms: float = predicted(levels, index, size)
	var fit: int = left if ms <= 0.0 else int(floor(target_ms / ms))
	return clampi(fit, 1, left)

static func block(chunk: Vector2i, size: int) -> Vector2i:
	return Vector2i(floori(float(chunk.x) / float(size)) * size, floori(float(chunk.y) / float(size)) * size)

static func tile_chunks(origin: Vector2i, size: int) -> Array[Vector2i]:
	var made: Array[Vector2i] = []
	for j: int in range(size):
		for i: int in range(size):
			made.append(origin + Vector2i(i, j))
	return made

static func grown(region: Array[Rect2], margin: float) -> Array[Rect2]:
	var made: Array[Rect2] = []
	for rect: Rect2 in region:
		made.append(rect.abs().grow(margin))
	return made

static func touches(chunk: Vector2i, unit: float, reach: Array[Rect2]) -> bool:
	var square := Rect2(Vector2(chunk) * unit, Vector2(unit, unit))
	return reach.any(func(rect: Rect2) -> bool: return rect.intersects(square))

static func units_touched(first: Vector2i, across: int, unit: float, held: Array[Vector2i], region: Array[Rect2],
		margin: float) -> Array[Vector2i]:
	var reach: Array[Rect2] = grown(region, margin)
	var made: Array[Vector2i] = []
	var square := Rect2i(first, Vector2i(across, across))
	for chunk: Vector2i in held:
		if square.has_point(chunk) and touches(chunk, unit, reach):
			made.append(chunk)
	return made

static func tile_touched(origin: Vector2i, size: int, unit: float, region: Array[Rect2], margin: float) -> bool:
	var reach: Array[Rect2] = grown(region, margin)
	return tile_chunks(origin, size).any(func(chunk: Vector2i) -> bool: return touches(chunk, unit, reach))

static func nearest(queue: Dictionary, centre: Vector2) -> Vector2i:
	var best := Vector2i.ZERO
	var best_distance: float = INF
	for chunk: Vector2i in queue:
		var distance: float = (Vector2(chunk) + Vector2(0.5, 0.5)).distance_squared_to(centre)
		if distance < best_distance or (distance == best_distance and (chunk.y < best.y or (chunk.y == best.y and chunk.x < best.x))):
			best_distance = distance
			best = chunk
	return best

static func pick_tile(level: LevelState, largest: int) -> Plan:
	var made := Plan.new()
	var seed: Vector2i = nearest(level.queue, level.centre)
	made.origin = seed
	made.size = TILE_CHUNKS[0]
	var size: int = largest
	while size > TILE_CHUNKS[0]:
		var origin: Vector2i = block(seed, size)
		if tile_chunks(origin, size).all(func(chunk: Vector2i) -> bool: return level.queue.has(chunk)):
			made.origin = origin
			made.size = size
			break
		size /= 2
	return made

static func stopping(reason: String, level: int, ms: float) -> Plan:
	var made := Plan.new()
	made.stop = reason
	made.level = level
	made.size = TILE_CHUNKS[0]
	made.ms = ms
	return made

static func over_ceiling(cost: Cost, ceiling_ms: float, hard_ms: float) -> bool:
	if cost.size != TILE_CHUNKS[0]:
		return false
	if cost.last > hard_ms:
		return true
	return cost.last > ceiling_ms and cost.previous_size == TILE_CHUNKS[0] and cost.previous > ceiling_ms

static func stop_reason(levels: Array[LevelState], ceiling_ms: float, hard_ms: float) -> Plan:
	for index: int in range(levels.size()):
		var cost: Cost = levels[index].cost
		if cost.measured() and over_ceiling(cost, ceiling_ms, hard_ms):
			return stopping(STOP_MEASURED, index, cost.last)
	if not any_measured(levels):
		return null
	for index: int in range(levels.size()):
		if levels[index].queue.is_empty() or admitted(levels, index, ceiling_ms):
			continue
		var steady: float = predicted(levels, index, TILE_CHUNKS[0], true)
		if steady < INF and steady > ceiling_ms:
			return stopping(STOP_PREDICTED, index, steady)
		if not can_learn(levels):
			return stopping(STOP_PREDICTED, index, predicted(levels, index, TILE_CHUNKS[0]))
	return null

static func frontier(levels: Array[LevelState]) -> int:
	for index: int in range(levels.size()):
		if not known(levels[index]):
			return index
	return -1

static func plan(flight: Plan, levels: Array[LevelState], order: Array[int], target_ms: float, ceiling_ms: float,
		hard_ms: float) -> Plan:
	var stop: Plan = stop_reason(levels, ceiling_ms, hard_ms)
	if stop != null:
		return stop
	if flight != null and flight.last_pass() < levels[flight.level].passes - 1:
		var next: Plan = flight.next_pass()
		next.passes = passes_for(levels, next.level, next.size, target_ms, levels[next.level].passes - next.pass_index)
		return next
	var first_unmeasured: int = frontier(levels)
	var tried: Array[int] = []
	if first_unmeasured >= 0 and admitted(levels, first_unmeasured, ceiling_ms):
		tried.append(first_unmeasured)
	for index: int in order:
		if first_unmeasured < 0 or index < first_unmeasured:
			tried.append(index)
	var finest_first: Array[int] = tried.duplicate()
	finest_first.sort()
	for bare: bool in [true, false]:
		for index: int in tried if bare else finest_first:
			var level: LevelState = levels[index]
			var units: Dictionary = units_of(level.queue, bare)
			if units.is_empty():
				continue
			var single: int = tile_size(levels, index, target_ms)
			var whole: int = tile_size(levels, index, target_ms, level.passes)
			var passes: int = passes_for(levels, index, whole, target_ms, level.passes)
			var whole_first: bool = passes == level.passes and throughput(levels, index, whole) >= throughput(levels, index, single)
			var made: Plan = pick_tile(LevelState.new(units, level.centre, level.chunks, level.texels, level.segments, level.passes,
				level.cost), whole if whole_first else single)
			made.level = index
			made.passes = passes_for(levels, index, made.size, target_ms, level.passes)
			made.bare = bare
			return made
	return null

static func units_of(queue: Dictionary, bare: bool) -> Dictionary:
	var made: Dictionary = {}
	for chunk: Vector2i in queue:
		if bool(queue[chunk]) == bare:
			made[chunk] = true
	return made

static func match_stamps(passes: PackedInt32Array, drawn: PackedInt64Array, offset: int, captured: int,
		times: Dictionary) -> Dictionary:
	var taken: Dictionary[int, float] = {}
	var learned: int = offset
	var relearned: int = 0
	for bake_pass: int in times:
		var mine: Array[int] = []
		for k: int in range(passes.size()):
			if passes[k] == bake_pass and drawn[k] <= captured:
				mine.append(k)
		if mine.is_empty():
			continue
		if learned < 0:
			var oldest: int = mine[0]
			for k: int in mine:
				if drawn[k] < drawn[oldest]:
					oldest = k
			learned = captured - drawn[oldest]
		elif mine.size() == 1 and captured - drawn[mine[0]] != learned:
			relearned += 1
			learned = captured - drawn[mine[0]]
	for bake_pass: int in times:
		if learned < 0:
			break
		for k: int in range(passes.size()):
			if passes[k] == bake_pass and drawn[k] == captured - learned:
				taken[k] = float(times[bake_pass])
	var lost: Array[int] = []
	if learned >= 0:
		for k: int in range(passes.size()):
			if not taken.has(k) and drawn[k] < captured - learned:
				lost.append(k)
	return {"taken": taken, "lost": lost, "offset": learned, "relearned": relearned}
