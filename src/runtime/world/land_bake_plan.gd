extends RefCounted

const TILE_CHUNKS: Array[int] = [1]
const PASSES: int = 3
const PIXEL_COST: float = 300.0
const VERTEX_COST: float = 214.0
const UNMEASURED_LIMIT: int = 6
const STOP_MEASURED: String = "measured"
const STOP_PREDICTED: String = "predicted"
const STOP_NO_GPU_TIME: String = "no_gpu_time"

class Cost:
	var last: float = 0.0
	var size: int = 0
	var rate: float = 0.0
	var mean: float = 0.0
	var worst: float = 0.0
	var draws: int = 0
	var unmeasured: int = 0

	func measured() -> bool:
		return size > 0

class LevelState:
	var queue: Dictionary = {}
	var centre := Vector2.ZERO
	var chunks: int = 1
	var texels: int = 1
	var segments: int = 1
	var cost: Cost

	func _init(p_queue: Dictionary, p_centre: Vector2, p_chunks: int, p_texels: int, p_segments: int, p_cost: Cost) -> void:
		queue = p_queue
		centre = p_centre
		chunks = p_chunks
		texels = p_texels
		segments = p_segments
		cost = p_cost

class Plan:
	var level: int = -1
	var origin := Vector2i.ZERO
	var size: int = 0
	var pass_index: int = 0
	var changed: int = 0
	var stop: String = ""
	var ms: float = 0.0

	func next_pass() -> Plan:
		var made := Plan.new()
		made.level = level
		made.origin = origin
		made.size = size
		made.pass_index = pass_index + 1
		made.changed = changed
		return made

static func work(level: LevelState, size: int) -> float:
	var pixels: float = float(size * level.texels)
	var vertices: float = float(size * level.segments + 1)
	return pixels * pixels * PIXEL_COST + vertices * vertices * VERTEX_COST

static func measured(level: LevelState, size: int, ms: float) -> void:
	var cost: Cost = level.cost
	cost.draws += 1
	cost.mean += (ms - cost.mean) / float(cost.draws)
	cost.worst = maxf(cost.worst, ms)
	cost.last = ms
	cost.size = size
	cost.rate = ms / work(level, size)

static func rate_of(levels: Array[LevelState], index: int) -> float:
	if levels[index].cost.measured():
		return levels[index].cost.rate
	var rate: float = -1.0
	for level: LevelState in levels:
		if level.cost.measured():
			rate = maxf(rate, level.cost.rate)
	return rate

static func predicted(levels: Array[LevelState], index: int, size: int) -> float:
	var rate: float = rate_of(levels, index)
	return INF if rate < 0.0 else rate * work(levels[index], size)

static func sizes_for(chunks: int) -> Array[int]:
	var sizes: Array[int] = []
	for size: int in TILE_CHUNKS:
		if chunks % size == 0:
			sizes.append(size)
	return sizes

static func tile_size(levels: Array[LevelState], index: int, target_ms: float) -> int:
	var level: LevelState = levels[index]
	var sizes: Array[int] = sizes_for(level.chunks)
	var chosen: int = sizes[0]
	if not level.cost.measured():
		return chosen
	for size: int in sizes:
		if size <= level.cost.size * 2 and predicted(levels, index, size) <= target_ms:
			chosen = size
	return chosen

static func block(chunk: Vector2i, size: int) -> Vector2i:
	return Vector2i(floori(float(chunk.x) / float(size)) * size, floori(float(chunk.y) / float(size)) * size)

static func tile_chunks(origin: Vector2i, size: int) -> Array[Vector2i]:
	var made: Array[Vector2i] = []
	for j: int in range(size):
		for i: int in range(size):
			made.append(origin + Vector2i(i, j))
	return made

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

static func stop_reason(levels: Array[LevelState], ceiling_ms: float) -> Plan:
	var any_measured: bool = false
	var unmeasured: int = 0
	for index: int in range(levels.size()):
		var cost: Cost = levels[index].cost
		unmeasured += cost.unmeasured
		if cost.measured():
			any_measured = true
			if cost.size == TILE_CHUNKS[0] and cost.last > ceiling_ms:
				return stopping(STOP_MEASURED, index, cost.last)
	if not any_measured:
		return stopping(STOP_NO_GPU_TIME, 0, 0.0) if unmeasured >= UNMEASURED_LIMIT else null
	for index: int in range(levels.size()):
		if levels[index].queue.is_empty():
			continue
		var first: float = predicted(levels, index, TILE_CHUNKS[0])
		if first > ceiling_ms:
			return stopping(STOP_PREDICTED, index, first)
	return null

static func frontier(levels: Array[LevelState]) -> int:
	for index: int in range(levels.size()):
		if not levels[index].cost.measured() and not levels[index].queue.is_empty():
			return index
	return -1

static func plan(flight: Plan, levels: Array[LevelState], order: Array[int], target_ms: float, ceiling_ms: float) -> Plan:
	var stop: Plan = stop_reason(levels, ceiling_ms)
	if stop != null:
		return stop
	if flight != null and flight.pass_index < PASSES - 1:
		return flight.next_pass()
	var first_unmeasured: int = frontier(levels)
	var tried: Array[int] = []
	if first_unmeasured >= 0:
		tried.append(first_unmeasured)
	for index: int in order:
		if first_unmeasured < 0 or index < first_unmeasured:
			tried.append(index)
	for index: int in tried:
		var level: LevelState = levels[index]
		if level.queue.is_empty():
			continue
		var made: Plan = pick_tile(level, tile_size(levels, index, target_ms))
		made.level = index
		return made
	return null
