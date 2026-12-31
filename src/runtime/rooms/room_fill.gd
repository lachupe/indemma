class_name RoomFill
extends RefCounted

const META: StringName = &"room_fill"
const IDLE: int = 0
const READING: int = 1
const MAKING: int = 2
const READY: int = 3
const MISSING: int = 4
const MAKE_USEC: int = 6000
const START_USEC: int = 90000
const CLOSE_LEAST: int = 8
const CLOSE_THREADS: int = 4
const CLOSE_SHARE: int = 128
const RECORD_TAGS: Array[int] = [TileStore.RECORDS_ONLY]
const TAGS: Array[int] = [TileStore.GEOMETRY]
const PLACED: StringName = &"placed"

class Batch:
	extends RefCounted
	var ids: Array[String] = []
	var made: Array = []
	var group: int = -1
	var kept: int = 0
	var _make: Callable
	var _lock := Mutex.new()
	var _idle := Semaphore.new()
	var _running: int = 0
	var _halted: bool = false

	func _init(rooms: Array[String], make_of: Callable) -> void:
		ids = rooms
		made.resize(rooms.size())
		_make = make_of

	func make(k: int) -> void:
		_lock.lock()
		var task: Callable = _make
		if not _halted:
			_running += 1
		_lock.unlock()
		if not task.is_valid():
			return
		made[k] = task.call(ids[k])
		_lock.lock()
		_running -= 1
		if _halted and _running == 0:
			_idle.post()
		_lock.unlock()

	func halt() -> void:
		_lock.lock()
		_halted = true
		_make = Callable()
		var busy: bool = _running > 0
		_lock.unlock()
		if busy:
			_idle.wait()

class WallBatch:
	extends Batch
	var folded: Array[WallColumns.Folded] = []
	var began_us: int = 0
	static var probe_first_us: int = 0
	var done_us: int = 0
	var fold_us: int = 0

	func _init(rooms: Array[String], make_of: Callable) -> void:
		super(rooms, make_of)
		folded.resize(ceili(rooms.size() / float(CLOSE_SHARE)))

	func make_share(share: int) -> void:
		var end: int = mini((share + 1) * CLOSE_SHARE, ids.size())
		var out := WallColumns.Folded.new()
		var probe_from: int = Time.get_ticks_usec()
		var probe_slow: int = 0
		var probe_id: String = ""
		for k: int in range(share * CLOSE_SHARE, end):
			if not made[k] is RoomWalls:
				var probe_room: int = Time.get_ticks_usec()
				make(k)
				probe_room = Time.get_ticks_usec() - probe_room
				if probe_room > probe_slow:
					probe_slow = probe_room
					probe_id = ids[k]
			if not made[k] is RoomWalls:
				return
			var walls: RoomWalls = made[k]
			var fold_from: int = Time.get_ticks_usec()
			out.add(walls)
			fold_us += Time.get_ticks_usec() - fold_from
			made[k] = null
		folded[share] = out
		done_us = maxi(done_us, Time.get_ticks_usec())
		if Time.get_ticks_usec() - probe_from > 400000 or began_us < probe_first_us:
			print("SHARE began=%d share=%d from=%d took=%d slowest=%s %d" % [began_us, share, probe_from, Time.get_ticks_usec() - probe_from, probe_id, probe_slow])

	func store(walls: WallColumns, k: int) -> void:
		@warning_ignore("integer_division")
		walls.keep_folded(ids[k], folded[k / CLOSE_SHARE], k % CLOSE_SHARE)

var store: TileStore = null
var stage: int = IDLE
var started_ms: int = -1
var took_ms: int = -1
var floors_made: int = 0
var _tiles: Array[Dictionary] = []
var _offsets := PackedInt32Array()
var _grouped := PackedInt32Array()
var _next_row: int = 0
var _ground_end: int = 0
var prepared_tiles: int = 0
var _deferred_tiles: Array[PackedByteArray] = []
var _sinks: Array = []
var _rooms: Dictionary[int, RoomSink] = {}
var _order := PackedInt32Array()
var _lock := Mutex.new()
var _task: int = -1
var _catalogue: WeakRef = null
var _overlay: MapOverlay = null
var _work_overlay: MapOverlay = null
var _looks: Dictionary[String, Dictionary] = {}
var _sequences: Dictionary[PackedByteArray, Dictionary] = {}
var look_times: Dictionary[String, int] = {}
var looks_made: int = 0
var shells: TileStore = null
var shells_made: int = 0
var _shell_keys: PackedStringArray = []
var _shell_rows: Array = []
var _shell_batches: Array = []
var _shell_meshes: Dictionary[String, Array] = {}
var _shell_task: int = -1
var _to_shell: Array[int] = []
var prepare: bool = false
var prepare_walls: bool = false
var prepare_pieces: bool = false
var _to_piece: Array[Callable] = []
var prepare_faces: bool = false
var kept_faces: Dictionary[String, Dictionary] = {}
var _face_floors: Dictionary[String, ArrayMesh] = {}
var face_batch: Batch = null
var faces_begun: bool = false
var faces_made: int = 0
var face_bytes: int = 0
var face_hits: int = 0
var face_misses: int = 0
var pieces_made: int = 0
var _formations: Dictionary[String, Array] = {}
var _dressings: Dictionary[int, ReadyDressing] = {}
var _dressing_key: Array = []
var _fill_key: Array = []
var _key_stored: bool = false
var dressings_made: int = 0
var dressing_instances: int = 0
var dressings_used: int = 0
var dressings_produced: int = 0
var _walls := WallColumns.new()
var _to_close: Array[String] = []
var _closed_at: int = -1
var _closed_configured: int = -1
var _closed_version: int = -1
var _facts: WallBatch = null
var _closing: WallBatch = null
var dropped_groups := PackedInt64Array()
var _buildings: WeakRef = null
var closures_made: int = 0
var closures_used: int = 0
var closures_produced: int = 0
var read_ms: int = -1
var slices: int = 0
var kit_waits: int = 0
var facts_from_ms: int = -1
var facts_ms: int = -1
var facts_batches: int = 0
var rooms_waiting: bool = false
var spent_usec: Dictionary[StringName, int] = {}
var probe_rows: Array[PackedInt64Array] = []
var probe_keep: int = 0
var props_ahead: PropsAhead = null

static func of(catalogue: Object) -> RoomFill:
	if catalogue == null:
		return RoomFill.new()
	var tiles: TileStore = RoomTiles.of(catalogue)
	var old: RoomFill = kept_on(catalogue)
	if old == null or old.store != tiles:
		if old != null:
			old.end_batches()
		var fill := RoomFill.new()
		fill.store = tiles
		catalogue.set_meta(META, fill)
	return catalogue.get_meta(META) as RoomFill

static func kept_on(catalogue: Object) -> RoomFill:
	return catalogue.get_meta(META) as RoomFill if catalogue != null and catalogue.has_meta(META) else null

static func halt_on(catalogue: Object) -> void:
	var fill: RoomFill = kept_on(catalogue)
	if fill != null:
		fill.halt_batches()

static func halt_knowledge_on(catalogue: Object) -> void:
	var fill: RoomFill = kept_on(catalogue)
	if fill != null:
		fill.halt_knowledge()

static func end_on(catalogue: Object) -> void:
	var fill: RoomFill = kept_on(catalogue)
	if fill != null:
		fill.end_batches()

func tile_count() -> int:
	return store.tile_rows.size() / TileStore.TILE_ROW if store != null else 0

func filling() -> bool:
	return stage == READING or stage == MAKING

func ready() -> bool:
	return stage == READY or stage == MISSING

func progress() -> Vector2i:
	if stage == READING:
		return Vector2i(0, tile_count())
	var done: int = floors_made + looks_made + shells_made + closures_made + pieces_made
	if stage == MAKING:
		return Vector2i(done, done + _grouped.size() - _next_row + _to_shell.size() + _to_close.size() + _facts_left() + _to_piece.size())
	return Vector2i(done, done)

func start(catalogue: MapCatalogue, overlay: MapOverlay, near: String, buildings: BuildingIndex = null, available_mb: int = -1, shared: bool = false) -> void:
	if stage != IDLE:
		return
	_buildings = weakref(buildings) if buildings != null else null
	var count: int = tile_count()
	if store == null or count == 0:
		stage = MISSING
		return
	started_ms = Time.get_ticks_msec()
	_catalogue = weakref(catalogue)
	_overlay = overlay
	prepare = PerformanceSwitches.live(PerformanceSwitches.PREPARE_WORLD)
	prepare_walls = PerformanceSwitches.live(PerformanceSwitches.PREPARE_WALL_FACTS)
	prepare_pieces = PerformanceSwitches.live(PerformanceSwitches.PREPARE_PIECES)
	var share: float = PerformanceSwitches.world_share(available_mb, shared, prepare, PerformanceSwitches.world_manual())
	prepare = share >= 1.0
	prepare_faces = prepare and PerformanceSwitches.live(PerformanceSwitches.PREPARE_FACES)
	_dressing_key = dressing_key(catalogue)
	_fill_key = _dressing_key
	_key_stored = dressing_stored(catalogue)
	_tiles.resize(count)
	_sinks.resize(count)
	var home: int = store.room_row(near)
	var from: int = _tile_of(home) if home >= 0 else -1
	var body: Object = BandBodies.native_if_wanted() if Threads.main() else null
	_order = tile_order(from, body)
	if share > 0.0:
		var trees: int = int(RoomTileKeys.TREES.get(str(_dressing_key[0]), 0)) if _key_stored else 0
		var groups: Array[PackedInt32Array] = tile_groups(_order, trees, body)
		_offsets = groups[0]
		_grouped = groups[1]
		prepared_tiles = nearest_groups(_offsets, _grouped, count, share)
		_ground_end = _offsets[count]
		if prepared_tiles < count:
			_deferred_tiles.resize(count)
	stage = READING
	_task = Workers.start_fan_out(_read_at, count, "RoomFill.read")
	if PropPrefabs.on():
		props_ahead = PropsAhead.new()
		props_ahead.plan(catalogue, overlay)
	if prepare:
		start_shells(TileStore.of(catalogue))
	if prepare_pieces:
		queue_pieces(WallPieces.prepare())
		var caves: TileStore = TileStore.of(catalogue)
		for kind: Variant in caves.formation_kinds if caves != null else []:
			_to_piece.append(formation.bind(str(kind)))
		queue_pieces(WayObject.prepare(catalogue))
		_to_piece.reverse()
	if prepare_faces and not prepare_walls:
		watch_knowledge(catalogue)
	if prepare_walls:
		settle_knowledge(catalogue)
		_queue_facts(catalogue)

static func nearest_groups(offsets: PackedInt32Array, rows: PackedInt32Array, count: int, share: float) -> int:
	if share >= 1.0:
		return count
	var limit: int = ceili(rows.size() * share)
	var kept: int = 0
	var split: int = offsets[count]
	while kept < count and offsets[kept] + offsets[count + kept] - split < limit:
		kept += 1
	var floors: int = offsets[kept]
	var dressing: PackedInt32Array = rows.slice(split, offsets[count + kept])
	rows.resize(floors)
	rows.append_array(dressing)
	for index: int in range(count, -1, -1):
		offsets[count + index] = floors + offsets[count + mini(index, kept)] - split
	for index: int in range(kept, count):
		offsets[index] = floors
	return kept

func queue_pieces(pieces: Array[Callable]) -> void:
	_to_piece.append_array(pieces)

func _queue_facts(catalogue: MapCatalogue) -> void:
	_to_close.assign(catalogue.room_table.ids())
	_to_close.reverse()

func start_shells(store_of_shells: TileStore) -> void:
	if shells != null or store_of_shells == null or stage not in [IDLE, READING]:
		return
	shells = store_of_shells
	if stage == IDLE:
		stage = READING
		started_ms = Time.get_ticks_msec()
	for frame: String in shells.frames:
		var storeys: Dictionary = shells.frames[frame].get("storeys", {})
		for storey: String in storeys:
			var cells: Dictionary = storeys[storey]
			for cell: String in cells:
				_shell_keys.append("%s|%d|%s" % [frame, int(storey), cell])
				_shell_rows.append(cells[cell])
	_shell_batches.resize(_shell_keys.size())
	if not _shell_keys.is_empty():
		_shell_task = Workers.start_fan_out(_read_shell, _shell_keys.size(), "RoomFill.shells")

func _read_shell(index: int) -> void:
	_shell_batches[index] = CaveShellMeshes.batches_of(shells, _shell_rows[index])

func shell_meshes(key: String) -> Array:
	return _shell_meshes.get(key, [])

func _join_reads() -> void:
	FanOut.wait(_task)
	_task = -1
	FanOut.wait(_shell_task)
	_shell_task = -1

func step(until: int, block: bool = false) -> void:
	if stage == READING:
		if not block and not (FanOut.finished(_task) and FanOut.finished(_shell_task)):
			return
		_join_reads()
		_to_shell.assign(range(_shell_keys.size() - 1, -1, -1))
		_offsets.clear()
		_order.clear()
		read_ms = Time.get_ticks_msec() - started_ms
		stage = MAKING
	if stage != MAKING:
		return
	slices += 1
	var at: int = Time.get_ticks_usec()
	while _next_row < _ground_end:
		var row: int = _grouped[_next_row]
		_next_row += 1
		ground_sink(row)
		var tile: int = _tile_of(row)
		if _sinks[tile] is Dictionary:
			(_sinks[tile] as Dictionary).erase(row)
		if until >= 0 and Time.get_ticks_usec() >= until:
			_spend(&"floors", at)
			return
	at = _spend(&"floors", at)
	while not _to_shell.is_empty():
		var index: int = _to_shell.pop_back()
		_shell_meshes[_shell_keys[index]] = CaveShellMeshes.meshes_of(_shell_batches[index])
		_shell_batches[index] = null
		shells_made += 1
		if until >= 0 and Time.get_ticks_usec() >= until:
			_spend(&"shells", at)
			return
	at = _spend(&"shells", at)
	_shell_batches.clear()
	_shell_rows.clear()
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue if _catalogue != null else null
	if not block and not rooms_waiting:
		close_some(catalogue, until, false)
		at = _spend(&"facts", at)
	if (_next_row < _grouped.size() or not _to_piece.is_empty()) and not block and KitLoad.models_awaited():
		kit_waits += 1
		return
	if prepare_faces and not faces_begun and catalogue != null:
		_start_faces(catalogue)
		at = _spend(&"faces", at)
	if _next_row < _grouped.size() and catalogue != null:
		_follow_dressing_key(dressing_key(catalogue), catalogue)
	while _next_row < _grouped.size() and catalogue != null:
		_look(_grouped[_next_row], catalogue)
		_next_row += 1
		if until >= 0 and Time.get_ticks_usec() >= until:
			_spend(&"looks", at)
			return
	at = _spend(&"looks", at)
	_grouped.clear()
	_next_row = 0
	_ground_end = 0
	_looks.clear()
	_sequences.clear()
	while not _to_piece.is_empty():
		_to_piece.pop_back().call()
		pieces_made += 1
		if until >= 0 and Time.get_ticks_usec() >= until:
			_spend(&"pieces", at)
			return
	at = _spend(&"pieces", at)
	if props_ahead != null and props_ahead.planning() and not block and KitLoad.models_awaited():
		kit_waits += 1
		return
	if props_ahead != null and not props_ahead.prepare_some(until, self):
		_spend(&"props", at)
		return
	at = _spend(&"props", at)
	if not close_some(catalogue, until, block):
		_spend(&"facts", at)
		return
	at = _spend(&"facts", at)
	if face_batch != null:
		if not block and not FanOut.finished(face_batch.group):
			return
		FanOut.wait(face_batch.group)
		var batch: Batch = face_batch
		face_batch = null
		for k: int in batch.ids.size():
			var made: Dictionary = batch.made[k]
			if not made.is_empty():
				kept_faces[batch.ids[k]] = made
				faces_made += made.size()
				for rows: FaceRows in made.values():
					face_bytes += rows.bytes()
		_face_floors.clear()
		_spend(&"faces", at)
	_overlay = null
	_work_overlay = null
	_sinks.clear()
	stage = READY
	took_ms = Time.get_ticks_msec() - started_ms
	probe_report()

func probe_report() -> void:
	var sums: Array[int] = [0, 0, 0, 0]
	for row: PackedInt64Array in probe_rows:
		sums[0] += row[1] - row[0]
		sums[1] += row[2] - row[1]
		sums[2] += row[3]
		sums[3] += row[4]
	print("FACTS took_ms=%d facts_ms=%d batches=%d rooms=%d compute_ms=%.0f lying_ms=%.0f fold_ms=%.0f keep_ms=%.0f slices=%d kit_waits=%d spent=%s records=%s" % [
		took_ms, facts_ms, probe_rows.size(), sums[3], sums[0] / 1000.0, sums[1] / 1000.0, sums[2] / 1000.0, probe_keep / 1000.0, slices, kit_waits,
		str(spent_usec), str([_walls._sides.held.size(), _walls._floors.held.size(), _walls._owns.held.size()])])
	for index: int in range(0, probe_rows.size(), 6):
		print("FACTSBATCH %d at_ms=%.0f compute_us=%d lying_us=%d" % [index, probe_rows[index][0] / 1000.0 - started_ms, probe_rows[index][1] - probe_rows[index][0],
			probe_rows[index][2] - probe_rows[index][1]])

func _batch_overlay() -> MapOverlay:
	if _work_overlay == null and _overlay != null:
		if _overlay.look_rule.is_valid():
			_work_overlay = _overlay.snapshot()
		else:
			_work_overlay = MapOverlay.new()
			_work_overlay.looks = _overlay.looks
			_work_overlay.seeding = _overlay.seeding
			_work_overlay.disown()
	return _work_overlay

func _start_faces(catalogue: MapCatalogue) -> void:
	faces_begun = true
	var ids: Array[String] = catalogue.room_table.ids()
	for id: String in ids:
		_face_floors[id] = _floor_of(id)
	var overlay: MapOverlay = _batch_overlay()
	var floors: Dictionary[String, ArrayMesh] = _face_floors
	var batch := Batch.new(ids, func(id: String) -> Dictionary: return faces_of(catalogue, overlay, id, floors[id]))
	batch.group = Workers.start_fan_out(func(k: int) -> void: batch.make(k), ids.size(), "RoomFill.faces")
	face_batch = batch

func _floor_of(id: String) -> ArrayMesh:
	var row: int = store.room_row(id)
	var sink_of_row: RoomSink = _rooms.get(row) if row >= 0 else null
	if sink_of_row == null:
		return null
	var found: ArrayMesh = null
	var batches: Array[Dictionary] = sink_of_row.of_part(RoomSink.GROUND)
	for k: int in mini(batches.size(), sink_of_row.floors.size()):
		if bool((batches[k]["record"] as Dictionary).get("relief", false)):
			found = sink_of_row.floors[k]
	return found

static func face_key(side: int, size: Vector2, frame: Transform3D, piece: Dictionary, step: Dictionary) -> String:
	return "%d|%s|%s|%s|%d" % [side, size, frame, piece, step.hash()]

static func faces_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, floor: ArrayMesh) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var kept: Dictionary = {}
	if layout.ground.surfaced(id):
		return kept
	var aloft: bool = BakedRooms.flag(catalogue, id, "aloft")
	var steps: Array[Dictionary] = []
	steps.assign(MapRoomView.steps_of(catalogue, overlay, id, layout.realised(id), aloft)[0])
	var wanted: bool = false
	for step: Dictionary in steps:
		wanted = wanted or bool(step.get("face", false)) or bool(step.get("lip", false))
	if not wanted:
		return kept
	var input: FaceInput = FaceInput.of_room(catalogue, overlay, id, steps, floor)
	var bridge: bool = BakedRooms.flag(catalogue, id, "bridge")
	var size: Vector2 = layout.dims_of(id)
	for side: int in range(4):
		var step: Dictionary = steps[side]
		var plane: Vector3 = FaceInput.NORMALS[side] * Grid.SIZE / 2
		var calls: Array[Dictionary] = []
		if bool(step.get("face", false)) and not bool(step.get("plinth", false)):
			calls.append(step)
			if bool(step.get("climb", false)):
				calls.append(RoomSides.unseen(step))
		if bool(step.get("lip", false)) and not aloft and not bridge and not calls.has(step):
			calls.append(step)
		for call: Dictionary in calls:
			var rows: FaceRows = RoomFaces.face_rows(input, side, plane, call)
			kept[face_key(side, size, Transform3D.IDENTITY, {}, call)] = rows
			var held: Dictionary = RoomSides.held_by_wall(call)
			kept[face_key(side, size, Transform3D.IDENTITY, {}, held)] = RoomFaces.face_rows(input, side, plane, held) if rows.looked else rows
	return kept

func face_rows(id: String, side: int, frame: Transform3D, piece: Dictionary, step: Dictionary) -> FaceRows:
	if not prepare_faces or stage != READY:
		return null
	var size: Vector2 = (_catalogue.get_ref() as MapCatalogue).layout.dims_of(id)
	var rows: FaceRows = (kept_faces.get(id, {}) as Dictionary).get(face_key(side, size, frame, piece, step))
	if rows == null:
		face_misses += 1
	else:
		face_hits += 1
	return rows

func formation(kind: String) -> Array:
	if _formations.has(kind):
		return _formations[kind]
	var shape: Array = CaveFormations.make(kind)
	if CaveFormations.kept(kind):
		_formations[kind] = shape
	return shape

func _spend(part: StringName, at: int) -> int:
	var now: int = Time.get_ticks_usec()
	spent_usec[part] = spent_usec.get(part, 0) + now - at
	return now

func held_buildings() -> BuildingIndex:
	return _buildings.get_ref() as BuildingIndex if _buildings != null else null

func close_some(catalogue: MapCatalogue, until: int, block: bool) -> bool:
	_reap(block)
	if catalogue != null and prepare_walls:
		settle_knowledge(catalogue)
	while catalogue != null and not (_to_close.is_empty() and _facts == null and _closing == null):
		settle_knowledge(catalogue)
		if _closing == null:
			if _facts == null:
				_facts = _next_facts(catalogue, block)
				if _facts == null and not _to_close.is_empty():
					return false
				continue
			if not block and not FanOut.finished(_facts.group):
				return false
			FanOut.wait(_facts.group)
			_closing = _facts
			probe_rows.append(PackedInt64Array([_facts.began_us, _facts.done_us, Time.get_ticks_usec(), _facts.fold_us, _facts.ids.size()]))
			_facts = _next_facts(catalogue, block)
		while _closing.kept < _closing.ids.size():
			var id: String = _closing.ids[_closing.kept]
			var keep_from: int = Time.get_ticks_usec()
			if not _walls.has(id):
				_closing.store(_walls, _closing.kept)
				closures_made += 1
			_closing.kept += 1
			probe_keep += Time.get_ticks_usec() - keep_from
			if until >= 0 and Time.get_ticks_usec() >= until:
				return false
		_closing = null
	if facts_ms < 0 and facts_from_ms >= 0:
		facts_ms = Time.get_ticks_msec() - facts_from_ms
	return dropped_groups.is_empty()

func _next_facts(catalogue: MapCatalogue, block: bool) -> WallBatch:
	return null if rooms_waiting and not block else _start_facts(catalogue)

func _start_facts(catalogue: MapCatalogue) -> WallBatch:
	var most: int = CLOSE_THREADS * CLOSE_SHARE if FanOut.may_fan_out() else CLOSE_LEAST
	var ids: Array[String] = []
	while not _to_close.is_empty() and ids.size() < most:
		var id: String = _to_close.pop_back()
		if catalogue.drawn(id) and not _walls.has(id):
			ids.append(id)
	if ids.is_empty():
		return null
	var overlay: MapOverlay = _batch_overlay()
	var buildings: BuildingIndex = held_buildings()
	facts_batches += 1
	if facts_from_ms < 0:
		facts_from_ms = Time.get_ticks_msec()
	var batch := WallBatch.new(ids, func(id: String) -> RoomWalls: return ShellFacts.of(catalogue, overlay, id, buildings))
	batch.began_us = Time.get_ticks_usec()
	if WallBatch.probe_first_us == 0:
		WallBatch.probe_first_us = batch.began_us + 8000000
	batch.make(0)
	print("BATCH began=%d first_room_us=%d" % [batch.began_us, Time.get_ticks_usec() - batch.began_us])
	batch.group = Workers.start_fan_out(func(share: int) -> void: batch.make_share(share), batch.folded.size(), "RoomFill.facts")
	return batch

func _facts_left() -> int:
	var left: int = _facts.ids.size() if _facts != null else 0
	return left + (_closing.ids.size() - _closing.kept if _closing != null else 0)

func halt_batches() -> void:
	_join_reads()
	halt_knowledge()

func halt_knowledge() -> void:
	_work_overlay = null
	if _facts != null:
		_drop(_facts)
		if _facts.group >= 0:
			dropped_groups.append(_facts.group)
		_facts = null
	if _closing != null:
		_drop(_closing)
		_closing = null
	if face_batch != null:
		face_batch.halt()
		if face_batch.group >= 0:
			dropped_groups.append(face_batch.group)
		face_batch = null
		_face_floors.clear()
		faces_begun = false

func _drop(batch: Batch) -> void:
	batch.halt()
	for k: int in range(batch.ids.size() - 1, batch.kept - 1, -1):
		_to_close.append(batch.ids[k])

func _reap(block: bool) -> void:
	for k: int in range(dropped_groups.size() - 1, -1, -1):
		if block or FanOut.finished(dropped_groups[k]):
			FanOut.wait(dropped_groups[k])
			dropped_groups.remove_at(k)

func end_batches() -> void:
	halt_batches()
	_reap(true)

func shell_facts(catalogue: MapCatalogue, overlay: MapOverlay, id: String, buildings: BuildingIndex) -> RoomWalls:
	var listed: Array[bool] = ShellFacts.listed_of(id)
	if listed.has(true) or not prepare_walls or buildings != held_buildings():
		closures_produced += 1
		return ShellFacts.of(catalogue, overlay, id, buildings, listed)
	settle_knowledge(catalogue)
	var kept: RoomWalls = _walls.walls(id)
	if kept != null:
		closures_used += 1
		return kept
	closures_produced += 1
	var made: RoomWalls = ShellFacts.of(catalogue, overlay, id, buildings)
	_walls.keep(id, made)
	return made

func settle_knowledge(catalogue: MapCatalogue) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	if _closed_configured != policy.configured_at or _closed_version != catalogue.layout.version:
		halt_knowledge()
		_walls.lay_out(catalogue.room_table.ids())
		_closed_configured = policy.configured_at
		_closed_version = catalogue.layout.version
		_closed_at = policy.map_revision
		watch_knowledge(catalogue)
		if prepare_walls and stage == MAKING:
			_queue_facts(catalogue)
		return
	if _closed_at == policy.map_revision:
		return
	var found: Array[String] = []
	for change: Array in policy.changes_since(_closed_at):
		var room: String = str(change[2])
		if not room in found:
			found.append(room)
	_closed_at = policy.map_revision
	forget_closures(catalogue, found)

func watch_knowledge(catalogue: MapCatalogue) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	_catalogue = weakref(catalogue)
	if not policy.secrets_changed.is_connected(_secret_found):
		policy.secrets_changed.connect(_secret_found)
	if not policy.changing.is_connected(halt_knowledge):
		policy.changing.connect(halt_knowledge)

func _secret_found(id: String, _direction: String) -> void:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue if _catalogue != null else null
	if id.is_empty() or catalogue == null:
		_walls.forget_all()
		return
	forget_closures(catalogue, [id])

func forget_closures(catalogue: MapCatalogue, found: Array[String]) -> void:
	for room: String in found:
		_walls.forget(room)
	for room: String in DiscoveryNeighbours.beside(catalogue, found):
		_walls.forget(room)

func fill_now() -> void:
	step(-1, true)

func tile_order(from: int, body: Object) -> PackedInt32Array:
	var count: int = tile_count()
	if body != null and body.has_method(&"tile_order"):
		var sorted: PackedInt32Array = Callable(body, &"tile_order").call(store.tile_rows, from)
		if sorted.size() == count:
			return sorted
	var order: Array[int] = []
	order.assign(range(count))
	if from >= 0 and from < count:
		var place: Vector4i = tile_place(from)
		var distances := PackedInt64Array()
		distances.resize(count)
		for at: int in count:
			distances[at] = tile_distance(at, place)
		order.sort_custom(func(a: int, b: int) -> bool: return distances[a] < distances[b])
	return PackedInt32Array(order)

func tile_groups(order: PackedInt32Array, trees: int, body: Object) -> Array[PackedInt32Array]:
	var count: int = order.size()
	if body != null and body.has_method(&"tile_groups"):
		var packed: Array = Callable(body, &"tile_groups").call(store.room_rows, order, RoomTileKeys.GROUND, trees)
		if packed.size() == 2:
			var groups: Array[PackedInt32Array] = []
			groups.assign(packed)
			return groups
	var by_tile: Array[PackedInt32Array] = []
	by_tile.resize(2 * count)
	for row: int in store.room_count():
		var at: int = _tile_of(row)
		if at >= count:
			continue
		var families: int = store.room_families(row)
		if families & RoomTileKeys.GROUND:
			by_tile[at].append(row)
		if families & trees:
			by_tile[count + at].append(row)
	var offsets := PackedInt32Array([0])
	var grouped := PackedInt32Array()
	for base: int in [0, count]:
		for at: int in order:
			grouped.append_array(by_tile[base + at])
			offsets.append(grouped.size())
	return [offsets, grouped]

func tile_place(at: int) -> Vector4i:
	var bytes: PackedByteArray = store.tile_rows
	var base: int = TileStore.TILE_ROW * at
	return Vector4i(bytes.decode_u16(base), bytes.decode_s16(base + 2), bytes.decode_s32(base + 4), bytes.decode_s32(base + 8))

func tile_distance(at: int, home: Vector4i) -> int:
	var place: Vector4i = tile_place(at)
	var far: int = absi(place.z - home.z) + absi(place.w - home.w)
	return far + (0 if place.x == home.x else 1 << 20) + absi(place.y - home.y) * 4

func tile(at: int) -> Dictionary:
	_lock.lock()
	var held: Dictionary = _tiles[at] if at < _tiles.size() else {}
	_lock.unlock()
	if not held.is_empty() or store == null:
		return held
	return _keep_light(at, _whole_tile(at))

func tile_of_room(row: int) -> Dictionary:
	return tile(_tile_of(row))

func sink(row: int, id: String) -> RoomSink:
	var kept: RoomSink = ground_sink(row)
	var made := RoomSink.new(id)
	made.prop_plan = kept.prop_plan
	for batch: Dictionary in kept.batches:
		made.batches.append(batch.duplicate())
	made.floors.assign(kept.floors)
	return made

func ground_sink(row: int) -> RoomSink:
	_lock.lock()
	var held: RoomSink = _rooms.get(row)
	_lock.unlock()
	if held != null:
		return held
	var source: RoomSink = _waiting_sink(row)
	for batch: Dictionary in source.of_part(RoomSink.GROUND):
		var record: Dictionary = batch["record"]
		var unseen: bool = bool(record.get("hidden", false)) and not bool(record.get("relief", false))
		source.floors.append(null if unseen else make_floor(batch))
	for batch: Dictionary in source.batches:
		batch["arrays"] = []
		batch.erase(GroundProducer.INPUTS)
	_lock.lock()
	if not _rooms.has(row):
		_rooms[row] = source
		floors_made += 1
	held = _rooms[row]
	_lock.unlock()
	return held

static func make_floor(batch: Dictionary) -> ArrayMesh:
	GroundProducer.complete(batch)
	var mesh := ArrayMesh.new()
	var arrays: Array = batch["arrays"]
	if not (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	if bool((batch["record"] as Dictionary).get("relief", false)):
		RoomRelief.keep_grid(mesh, arrays)
	return mesh

func _section_row(at: int) -> Array:
	var base: int = TileStore.TILE_ROW * at
	return [store.tile_rows.decode_u64(base + 12), store.tile_rows.decode_u32(base + 20), store.tile_rows.decode_u32(base + 24)]

func _tile_of(row: int) -> int:
	return store.room_rows.decode_u32(TileStore.ROOM_ROW * row + 4)

func _whole_tile(at: int, retain: bool = false) -> Dictionary:
	var unpack := Callable()
	if Threads.main():
		var body: Object = BandBodies.native_if_wanted()
		if body != null and body.has_method(&"tile_arrays"):
			unpack = Callable(body, &"tile_arrays")
	var raw := PackedByteArray()
	if not _deferred_tiles.is_empty():
		_lock.lock()
		raw = _deferred_tiles[at]
		_lock.unlock()
	if raw.is_empty():
		raw = store.section(_section_row(at))
		if retain:
			_lock.lock()
			_deferred_tiles[at] = raw
			_lock.unlock()
	var whole: Dictionary = TileStore.decode_tile(raw, store, RECORD_TAGS if retain else TAGS, unpack)
	whole[PLACED] = placed_bytes(raw)
	return whole

static func placed_bytes(raw: PackedByteArray) -> PackedByteArray:
	var at: int = 0
	while at + TileStore.SECTION_HEAD <= raw.size():
		var length: int = raw.decode_u32(at + 1)
		if raw[at] == TileStore.PLACEMENTS:
			return raw.slice(at + TileStore.SECTION_HEAD, at + TileStore.SECTION_HEAD + length)
		at += TileStore.SECTION_HEAD + length
	return PackedByteArray()

static func dressing_key(catalogue: MapCatalogue) -> Array:
	var dial: Dictionary = DistanceDial.numbers(catalogue)
	var build: Dictionary = GraphicsSettings.room_build()
	return [str(build["trees"]), DistanceDial.tier_of(dial), dial, NatureKit.trial_on(), bool(build["features"])]

func dressing_stored(catalogue: MapCatalogue) -> bool:
	return store != null and str(store.code.get(RoomTileKeys.DIAL, "")) == RoomTileKeys.dial_digest(catalogue)

func same_key(key: Array) -> bool:
	return _dressing_key.size() == 5 and key.size() == 5 and key[4] == _dressing_key[4] \
		and key[0] == _dressing_key[0] and key[1] == _dressing_key[1] and is_same(key[2], _dressing_key[2]) \
		and key[3] == _dressing_key[3]

func dressing_ready(row: int, key: Array) -> bool:
	_lock.lock()
	var held: bool = same_key(key) and _dressings.has(row)
	_lock.unlock()
	return held

func _follow_dressing_key(key: Array, catalogue: MapCatalogue) -> void:
	_lock.lock()
	var changed: bool = not same_key(key)
	_lock.unlock()
	if changed:
		var stored: bool = dressing_stored(catalogue)
		_lock.lock()
		if not same_key(key):
			_dressings.clear()
			_dressing_key = key
			_key_stored = stored
		_lock.unlock()

func dressing(row: int, key: Array, catalogue: MapCatalogue) -> ReadyDressing:
	_follow_dressing_key(key, catalogue)
	_lock.lock()
	var held: ReadyDressing = _dressings.get(row)
	var stored_now: bool = _key_stored
	_lock.unlock()
	if held != null or not stored_now:
		return held
	var at: int = _tile_of(row)
	var tile_held: Dictionary = tile(at)
	_make_dressings(tile_held, tile_held.get(PLACED, PackedByteArray()), PackedInt32Array([row]), 0, 1, key, catalogue)
	_lock.lock()
	held = _dressings.get(row)
	_lock.unlock()
	return held

func _look_time(part: String, start: int) -> int:
	var now: int = Time.get_ticks_usec()
	look_times[part] = look_times.get(part, 0) + now - start
	return now

func appearance_of(row: int, catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Array:
	var at: int = Time.get_ticks_usec()
	var region: String = overlay.region_of(catalogue, id) if overlay != null else ""
	if RoomTiles.matching_looks(catalogue, overlay, store):
		var geometry: Dictionary = _tiles[_tile_of(row)][TileStore.GEOMETRY]
		var held: Array = DressingStore.appearance_at(geometry, store.room_index(row))
		if not held.is_empty() and held[DressingStore.Look.REGION] == region \
				and held[DressingStore.Look.RAISED] == DressingSite.raised_tree(catalogue.layout, id) \
				and held[DressingStore.Look.STAND] == str(DressingSite.growth_of(catalogue.layout, id).get("stand", "")):
			look_times["baked"] = look_times.get("baked", 0) + 1
			_look_time("lookup_usec", at)
			return held
	at = _look_time("lookup_usec", at)
	var patch: Dictionary = overlay.resolve(catalogue, id) if overlay != null else {}
	at = _look_time("patch_usec", at)
	var site: DressingSite = DressingSite.laid_of(catalogue, id, patch, str(_fill_key[0]) == "light")
	site.region = region
	at = _look_time("site_usec", at)
	var result: Array = DressingStore.appearance(site)
	_look_time("palette_usec", at)
	look_times["live"] = look_times.get("live", 0) + 1
	return result

func _look(row: int, catalogue: MapCatalogue) -> void:
	_lock.lock()
	var ready: ReadyDressing = _dressings.get(row) if same_key(_fill_key) else null
	_lock.unlock()
	if ready == null:
		return
	var id: String = str(store.room_rows.decode_u32(TileStore.ROOM_ROW * row))
	var appearance: Array = appearance_of(row, catalogue, _overlay, id)
	var at: int = Time.get_ticks_usec()
	var wood: String = "" if NatureKit.is_default_wood(NatureKit.trial_wood(id)) else id
	_bind_looks(ready, id, appearance, wood, at)

func _bind_looks(ready: ReadyDressing, id: String, appearance: Array, wood: String, at: int) -> void:
	var sequence: PackedByteArray = ready.take_sequence(appearance, wood)
	if sequence.is_empty():
		look_times["sequence_skipped"] = look_times.get("sequence_skipped", 0) + 1
	elif _sequences.has(sequence):
		ready.looks = _sequences[sequence]
		looks_made += 1
		look_times["sequence_hits"] = look_times.get("sequence_hits", 0) + 1
		_look_time("key_usec", at)
		return
	var above: bool = appearance[DressingStore.Look.ABOVE]
	var prefix: String = appearance[DressingStore.Look.PREFIX]
	var suffix: String = appearance[DressingStore.Look.SUFFIX]
	var key: String = prefix + wood + suffix + str(_fill_key[0]) + "|"
	_look_time("key_usec", at)
	var made: Dictionary[String, Array] = {DressingStore.OWN: _looks_of(ready.own, id, appearance, above, key + str(above))}
	if ready.features != null:
		made[DressingStore.FEATURES] = _looks_of(ready.features, id, appearance, false, key + "false")
	at = Time.get_ticks_usec()
	for looks: Array in made.values():
		for look: Array in looks:
			var shown: Mesh = look[DressingLook.SHOWN]
			if ModelMeshes.is_stand_in(shown):
				look_times["sequence_stand_ins"] = look_times.get("sequence_stand_ins", 0) + 1
				_look_time("check_usec", at)
				return
		looks.make_read_only()
	made.make_read_only()
	if not sequence.is_empty():
		_sequences[sequence] = made
		look_times["sequences"] = look_times.get("sequences", 0) + 1
		look_times["sequence_bytes"] = look_times.get("sequence_bytes", 0) + sequence.size()
	ready.looks = made
	looks_made += 1
	_look_time("check_usec", at)

func _looks_of(laid: DressingPlan, id: String, appearance: Array, above: bool, key: String) -> Array[Array]:
	var out: Array[Array] = []
	var by_kind: Dictionary[String, Array]
	if _looks.has(key):
		by_kind = _looks[key]
	else:
		by_kind = {}
		_looks[key] = by_kind
	var tone: RoomTone = null
	for rows: DressingRows in laid.rows:
		if by_kind.has(rows.kind):
			out.append(by_kind[rows.kind])
		else:
			var at: int = Time.get_ticks_usec()
			if tone == null:
				tone = RoomTone.of_appearance(id, appearance)
				at = _look_time("tone_usec", at)
			var ground: Color = appearance[DressingStore.Look.GROUND]
			var look: Array = DressingLook.of(tone, rows.kind, above, ground)
			look.make_read_only()
			var shown: Mesh = look[DressingLook.SHOWN]
			if not ModelMeshes.is_stand_in(shown):
				by_kind[rows.kind] = look
				look_times["unique"] = look_times.get("unique", 0) + 1
			out.append(look)
			_look_time("resources_usec", at)
	return out

func note_dressing(ready: bool) -> void:
	_lock.lock()
	if ready:
		dressings_used += 1
	else:
		dressings_produced += 1
	_lock.unlock()

func dressing_counts() -> Dictionary:
	return {"made": dressings_made, "looks": looks_made, "shells": shells_made, "instances": dressing_instances, "used": dressings_used, "produced": dressings_produced}

func _make_dressings(whole: Dictionary, placed: PackedByteArray, rows: PackedInt32Array, first: int, end: int, key: Array, catalogue: MapCatalogue, for_fill: bool = false) -> void:
	if first == end or not is_instance_valid(catalogue):
		return
	var kit: String = key[0]
	var dial: Dictionary = key[2]
	var slot: int = 1 + DressingStore.TREE_KITS.find(kit)
	var by_room: Dictionary[int, Array] = {}
	for group: Dictionary in TileStore.placements(placed, 0, placed.size(), store) if not placed.is_empty() else []:
		var index: int = int(group["room"])
		if not by_room.has(index):
			by_room[index] = []
		by_room[index].append(group)
	var kinds: Array = (whole.get(TileStore.KEYS, [[], []]) as Array)[1]
	var geometry: Dictionary = whole.get(TileStore.GEOMETRY, {})
	var made: Dictionary[int, ReadyDressing] = {}
	var instances: int = 0
	for k: int in range(first, end):
		var row: int = rows[k]
		var index: int = store.room_index(row)
		var id: String = str(store.room_rows.decode_u32(TileStore.ROOM_ROW * row))
		var dialled: bool = DressingSite.dialled(catalogue, id, dial, catalogue.layout.realised(id), BakedRooms.word(catalogue, id, "floor_terrain"))
		var ready: ReadyDressing = ReadyDressing.of(TileStore.room_record(geometry, index, slot), by_room.get(index, []), kinds, kit, dial, dialled, bool(key[4]))
		if is_instance_valid(ready):
			made[row] = ready
			instances += ready.prepare_rows(kit, DressingStore.appearance_at(geometry, index) if for_fill else [])
	_lock.lock()
	if same_key(key):
		for row: int in made:
			if not _dressings.has(row):
				_dressings[row] = made[row]
				dressings_made += 1
		dressing_instances += instances
	_lock.unlock()

func _keep_light(at: int, whole: Dictionary) -> Dictionary:
	var light: Dictionary = whole.duplicate()
	var geometry: Dictionary = whole.get(TileStore.GEOMETRY, {})
	light[TileStore.GEOMETRY] = {"records": geometry.get("records", {}), "batches": []}
	_lock.lock()
	if at >= _tiles.size():
		_tiles.resize(at + 1)
	if _tiles[at].is_empty():
		_tiles[at] = light
	light = _tiles[at]
	_lock.unlock()
	return light

func _waiting_sink(row: int) -> RoomSink:
	var at: int = _tile_of(row)
	_lock.lock()
	var made: Variant = (_sinks[at] as Dictionary).get(row) if at < _sinks.size() and _sinks[at] is Dictionary else null
	_lock.unlock()
	if made is RoomSink:
		return made
	var whole: Dictionary = _whole_tile(at)
	_keep_light(at, whole)
	return RoomSink.from_tile(whole, store.room_index(row), store, "")

func _read_at(index: int) -> void:
	var at: int = _order[index]
	var deferred: bool = index >= prepared_tiles
	var whole: Dictionary = _whole_tile(at, deferred and not _deferred_tiles.is_empty())
	_keep_light(at, whole)
	if deferred:
		return
	var trees: int = _order.size() + index
	_make_dressings(whole, whole[PLACED], _grouped, _offsets[trees], _offsets[trees + 1], _fill_key, _catalogue.get_ref() as MapCatalogue, true)
	var first: int = _offsets[index]
	var end: int = _offsets[index + 1]
	if first == end:
		return
	var ranges: Dictionary[int, Vector2i] = {}
	if end - first > 1:
		ranges = RoomSink.batch_ranges(whole)
	var made: Dictionary[int, RoomSink] = {}
	for k: int in range(first, end):
		var row: int = _grouped[k]
		var source := RoomSink.from_tile(whole, store.room_index(row), store, "", ranges)
		for batch: Dictionary in source.of_part(RoomSink.GROUND):
			GroundProducer.complete(batch)
		made[row] = source
	_lock.lock()
	_sinks[at] = made
	_lock.unlock()
