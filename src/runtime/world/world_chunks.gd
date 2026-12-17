class_name WorldChunks
extends RefCounted

var chunks: Dictionary[Vector3i, WorldChunk] = {}
var columns: Dictionary[Vector2i, Array] = {}
var shown_chunks: Dictionary[Vector3i, WorldChunk] = {}
var scenario := RID()
var reach: float = 3.0 * WorldChunk.SIZE
var keep_margin: float = WorldChunk.SIZE
var ahead: float = 0.0
var budget_usec: int = 3000
var upload_usec: Array[int] = []
var release_usec: Array[int] = []

func _init(world_scenario: RID = RID()) -> void:
	scenario = world_scenario

func add(chunk: WorldChunk) -> void:
	chunks[chunk.key] = chunk
	var column := Vector2i(chunk.key.x, chunk.key.y)
	if not columns.has(column):
		columns[column] = []
	columns[column].append(chunk)

func ram_bytes() -> int:
	var total: int = 0
	for chunk: WorldChunk in chunks.values():
		total += chunk.ram_bytes()
	return total

func shown_bytes() -> int:
	var total: int = 0
	for chunk: WorldChunk in shown_chunks.values():
		total += chunk.ram_bytes()
	return total

func shown() -> int:
	return shown_chunks.size()

func wanted(focus: Vector3, heading: Vector3) -> Array[WorldChunk]:
	var found: Dictionary[Vector3i, WorldChunk] = {}
	_gather(focus, found)
	if heading.length() > 0.0 and ahead > 0.0:
		_gather(focus + heading.normalized() * ahead, found)
	var list: Array[WorldChunk] = found.values()
	list.sort_custom(func(a: WorldChunk, b: WorldChunk) -> bool:
		return _flat(a.centre(), focus) < _flat(b.centre(), focus))
	return list

func step(focus: Vector3, heading: Vector3) -> Dictionary:
	var began: int = Time.get_ticks_usec()
	var ahead_at: Vector3 = focus + heading.normalized() * ahead if heading.length() > 0.0 else focus
	var released: int = 0
	for chunk: WorldChunk in shown_chunks.values():
		if _flat(chunk.centre(), focus) > reach + keep_margin and _flat(chunk.centre(), ahead_at) > reach + keep_margin:
			var at: int = Time.get_ticks_usec()
			chunk.release()
			shown_chunks.erase(chunk.key)
			release_usec.append(Time.get_ticks_usec() - at)
			released += 1
	var uploaded: int = 0
	var waiting: int = 0
	for chunk: WorldChunk in wanted(focus, heading):
		if chunk.uploaded():
			continue
		if Time.get_ticks_usec() - began >= budget_usec:
			waiting += 1
			continue
		upload(chunk)
		uploaded += 1
	return {"uploaded": uploaded, "released": released, "waiting": waiting, "usec": Time.get_ticks_usec() - began}

func upload(chunk: WorldChunk) -> void:
	var at: int = Time.get_ticks_usec()
	chunk.upload(scenario)
	shown_chunks[chunk.key] = chunk
	upload_usec.append(Time.get_ticks_usec() - at)

func release_all() -> void:
	for chunk: WorldChunk in shown_chunks.values():
		chunk.release()
	shown_chunks.clear()

func _gather(centre: Vector3, found: Dictionary[Vector3i, WorldChunk]) -> void:
	var span: int = ceili(reach / WorldChunk.SIZE)
	var middle := Vector2i(floori(centre.x / WorldChunk.SIZE), floori(centre.z / WorldChunk.SIZE))
	for dx: int in range(-span, span + 1):
		for dz: int in range(-span, span + 1):
			var column: Vector2i = middle + Vector2i(dx, dz)
			if not columns.has(column):
				continue
			for chunk: WorldChunk in columns[column]:
				if _flat(chunk.centre(), centre) <= reach:
					found[chunk.key] = chunk

static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
