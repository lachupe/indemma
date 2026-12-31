class_name RoomFill
extends RefCounted
const LapSpy_room_fill = preload("res://tools/lap_spy.gd")

const META: StringName = &"room_fill"
const IDLE: int = 0
const READING: int = 1
const MAKING: int = 2
const READY: int = 3
const MISSING: int = 4
const MAKE_USEC: int = 6000
const START_USEC: int = 90000
const CLOSE_LEAST: int = 8
const CLOSE_MOST: int = 512
const CLOSE_FRAMED: int = 128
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
var _facts: Batch = null
var _closing: Batch = null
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
var props_ahead: PropsAhead = null

static func of(catalogue: Object) -> RoomFill:
	LapSpy_room_fill.lap("room_fill:138")
	if catalogue == null:
		LapSpy_room_fill.lap("room_fill:139")
		return RoomFill.new()
	LapSpy_room_fill.lap("room_fill:140")
	var tiles: TileStore = RoomTiles.of(catalogue)
	LapSpy_room_fill.lap("room_fill:141")
	var old: RoomFill = kept_on(catalogue)
	LapSpy_room_fill.lap("room_fill:142")
	if old == null or old.store != tiles:
		LapSpy_room_fill.lap("room_fill:143")
		if old != null:
			LapSpy_room_fill.lap("room_fill:144")
			old.end_batches()
		LapSpy_room_fill.lap("room_fill:145")
		var fill := RoomFill.new()
		LapSpy_room_fill.lap("room_fill:146")
		fill.store = tiles
		LapSpy_room_fill.lap("room_fill:147")
		catalogue.set_meta(META, fill)
	LapSpy_room_fill.lap("room_fill:148")
	return catalogue.get_meta(META) as RoomFill

static func kept_on(catalogue: Object) -> RoomFill:
	LapSpy_room_fill.lap("room_fill:151")
	return catalogue.get_meta(META) as RoomFill if catalogue != null and catalogue.has_meta(META) else null

static func halt_on(catalogue: Object) -> void:
	LapSpy_room_fill.lap("room_fill:154")
	var fill: RoomFill = kept_on(catalogue)
	LapSpy_room_fill.lap("room_fill:155")
	if fill != null:
		LapSpy_room_fill.lap("room_fill:156")
		fill.halt_batches()

static func halt_knowledge_on(catalogue: Object) -> void:
	LapSpy_room_fill.lap("room_fill:159")
	var fill: RoomFill = kept_on(catalogue)
	LapSpy_room_fill.lap("room_fill:160")
	if fill != null:
		LapSpy_room_fill.lap("room_fill:161")
		fill.halt_knowledge()

static func end_on(catalogue: Object) -> void:
	LapSpy_room_fill.lap("room_fill:164")
	var fill: RoomFill = kept_on(catalogue)
	LapSpy_room_fill.lap("room_fill:165")
	if fill != null:
		LapSpy_room_fill.lap("room_fill:166")
		fill.end_batches()

func tile_count() -> int:
	LapSpy_room_fill.lap("room_fill:169")
	return store.tile_rows.size() / TileStore.TILE_ROW if store != null else 0

func filling() -> bool:
	LapSpy_room_fill.lap("room_fill:172")
	return stage == READING or stage == MAKING

func ready() -> bool:
	LapSpy_room_fill.lap("room_fill:175")
	return stage == READY or stage == MISSING

func progress() -> Vector2i:
	LapSpy_room_fill.lap("room_fill:178")
	if stage == READING:
		LapSpy_room_fill.lap("room_fill:179")
		return Vector2i(0, tile_count())
	LapSpy_room_fill.lap("room_fill:180")
	var done: int = floors_made + looks_made + shells_made + closures_made + pieces_made
	LapSpy_room_fill.lap("room_fill:181")
	if stage == MAKING:
		LapSpy_room_fill.lap("room_fill:182")
		return Vector2i(done, done + _grouped.size() - _next_row + _to_shell.size() + _to_close.size() + _facts_left() + _to_piece.size())
	LapSpy_room_fill.lap("room_fill:183")
	return Vector2i(done, done)

func start(catalogue: MapCatalogue, overlay: MapOverlay, near: String, buildings: BuildingIndex = null, available_mb: int = -1, shared: bool = false) -> void:
	LapSpy_room_fill.lap("room_fill:186")
	if stage != IDLE:
		LapSpy_room_fill.lap("room_fill:187")
		return
	LapSpy_room_fill.lap("room_fill:188")
	_buildings = weakref(buildings) if buildings != null else null
	LapSpy_room_fill.lap("room_fill:189")
	var count: int = tile_count()
	LapSpy_room_fill.lap("room_fill:190")
	if store == null or count == 0:
		LapSpy_room_fill.lap("room_fill:191")
		stage = MISSING
		LapSpy_room_fill.lap("room_fill:192")
		return
	LapSpy_room_fill.lap("room_fill:193")
	started_ms = Time.get_ticks_msec()
	LapSpy_room_fill.lap("room_fill:194")
	_catalogue = weakref(catalogue)
	LapSpy_room_fill.lap("room_fill:195")
	_overlay = overlay
	LapSpy_room_fill.lap("room_fill:196")
	prepare = PerformanceSwitches.live(PerformanceSwitches.PREPARE_WORLD)
	LapSpy_room_fill.lap("room_fill:197")
	prepare_walls = PerformanceSwitches.live(PerformanceSwitches.PREPARE_WALL_FACTS)
	LapSpy_room_fill.lap("room_fill:198")
	prepare_pieces = PerformanceSwitches.live(PerformanceSwitches.PREPARE_PIECES)
	LapSpy_room_fill.lap("room_fill:199")
	var share: float = PerformanceSwitches.world_share(available_mb, shared, prepare, PerformanceSwitches.world_manual())
	LapSpy_room_fill.lap("room_fill:200")
	prepare = share >= 1.0
	LapSpy_room_fill.lap("room_fill:201")
	prepare_faces = prepare and PerformanceSwitches.live(PerformanceSwitches.PREPARE_FACES)
	LapSpy_room_fill.lap("room_fill:202")
	_dressing_key = dressing_key(catalogue)
	LapSpy_room_fill.lap("room_fill:203")
	_fill_key = _dressing_key
	LapSpy_room_fill.lap("room_fill:204")
	_key_stored = dressing_stored(catalogue)
	LapSpy_room_fill.lap("room_fill:205")
	_tiles.resize(count)
	LapSpy_room_fill.lap("room_fill:206")
	_sinks.resize(count)
	LapSpy_room_fill.lap("room_fill:207")
	var home: int = store.room_row(near)
	LapSpy_room_fill.lap("room_fill:208")
	var from: int = _tile_of(home) if home >= 0 else -1
	LapSpy_room_fill.lap("room_fill:209")
	var body: Object = BandBodies.native_if_wanted() if Threads.main() else null
	LapSpy_room_fill.lap("room_fill:210")
	_order = tile_order(from, body)
	LapSpy_room_fill.lap("room_fill:211")
	if share > 0.0:
		LapSpy_room_fill.lap("room_fill:212")
		var trees: int = int(RoomTileKeys.TREES.get(str(_dressing_key[0]), 0)) if _key_stored else 0
		LapSpy_room_fill.lap("room_fill:213")
		var groups: Array[PackedInt32Array] = tile_groups(_order, trees, body)
		LapSpy_room_fill.lap("room_fill:214")
		_offsets = groups[0]
		LapSpy_room_fill.lap("room_fill:215")
		_grouped = groups[1]
		LapSpy_room_fill.lap("room_fill:216")
		prepared_tiles = nearest_groups(_offsets, _grouped, count, share)
		LapSpy_room_fill.lap("room_fill:217")
		_ground_end = _offsets[count]
		LapSpy_room_fill.lap("room_fill:218")
		if prepared_tiles < count:
			LapSpy_room_fill.lap("room_fill:219")
			_deferred_tiles.resize(count)
	LapSpy_room_fill.lap("room_fill:220")
	stage = READING
	LapSpy_room_fill.lap("room_fill:221")
	_task = Workers.start_fan_out(_read_at, count, "RoomFill.read")
	LapSpy_room_fill.lap("room_fill:222")
	if PropPrefabs.on():
		LapSpy_room_fill.lap("room_fill:223")
		props_ahead = PropsAhead.new()
		LapSpy_room_fill.lap("room_fill:224")
		props_ahead.plan(catalogue, overlay)
	LapSpy_room_fill.lap("room_fill:225")
	if prepare:
		LapSpy_room_fill.lap("room_fill:226")
		start_shells(TileStore.of(catalogue))
	LapSpy_room_fill.lap("room_fill:227")
	if prepare_pieces:
		LapSpy_room_fill.lap("room_fill:228")
		queue_pieces(WallPieces.prepare())
		LapSpy_room_fill.lap("room_fill:229")
		var caves: TileStore = TileStore.of(catalogue)
		LapSpy_room_fill.lap("room_fill:230")
		for kind: Variant in caves.formation_kinds if caves != null else []:
			LapSpy_room_fill.lap("room_fill:231")
			_to_piece.append(formation.bind(str(kind)))
		LapSpy_room_fill.lap("room_fill:232")
		queue_pieces(WayObject.prepare(catalogue))
		LapSpy_room_fill.lap("room_fill:233")
		_to_piece.reverse()
	LapSpy_room_fill.lap("room_fill:234")
	if prepare_faces and not prepare_walls:
		LapSpy_room_fill.lap("room_fill:235")
		watch_knowledge(catalogue)
	LapSpy_room_fill.lap("room_fill:236")
	if prepare_walls:
		LapSpy_room_fill.lap("room_fill:237")
		settle_knowledge(catalogue)
		LapSpy_room_fill.lap("room_fill:238")
		_queue_facts(catalogue)

static func nearest_groups(offsets: PackedInt32Array, rows: PackedInt32Array, count: int, share: float) -> int:
	LapSpy_room_fill.lap("room_fill:241")
	if share >= 1.0:
		LapSpy_room_fill.lap("room_fill:242")
		return count
	LapSpy_room_fill.lap("room_fill:243")
	var limit: int = ceili(rows.size() * share)
	LapSpy_room_fill.lap("room_fill:244")
	var kept: int = 0
	LapSpy_room_fill.lap("room_fill:245")
	var split: int = offsets[count]
	LapSpy_room_fill.lap("room_fill:246")
	while kept < count and offsets[kept] + offsets[count + kept] - split < limit:
		LapSpy_room_fill.lap("room_fill:247")
		kept += 1
	LapSpy_room_fill.lap("room_fill:248")
	var floors: int = offsets[kept]
	LapSpy_room_fill.lap("room_fill:249")
	var dressing: PackedInt32Array = rows.slice(split, offsets[count + kept])
	LapSpy_room_fill.lap("room_fill:250")
	rows.resize(floors)
	LapSpy_room_fill.lap("room_fill:251")
	rows.append_array(dressing)
	LapSpy_room_fill.lap("room_fill:252")
	for index: int in range(count, -1, -1):
		LapSpy_room_fill.lap("room_fill:253")
		offsets[count + index] = floors + offsets[count + mini(index, kept)] - split
	LapSpy_room_fill.lap("room_fill:254")
	for index: int in range(kept, count):
		LapSpy_room_fill.lap("room_fill:255")
		offsets[index] = floors
	LapSpy_room_fill.lap("room_fill:256")
	return kept

func queue_pieces(pieces: Array[Callable]) -> void:
	LapSpy_room_fill.lap("room_fill:259")
	_to_piece.append_array(pieces)

func _queue_facts(catalogue: MapCatalogue) -> void:
	LapSpy_room_fill.lap("room_fill:262")
	_to_close.assign(catalogue.room_table.ids())
	LapSpy_room_fill.lap("room_fill:263")
	_to_close.reverse()

func start_shells(store_of_shells: TileStore) -> void:
	LapSpy_room_fill.lap("room_fill:266")
	if shells != null or store_of_shells == null or stage not in [IDLE, READING]:
		LapSpy_room_fill.lap("room_fill:267")
		return
	LapSpy_room_fill.lap("room_fill:268")
	shells = store_of_shells
	LapSpy_room_fill.lap("room_fill:269")
	if stage == IDLE:
		LapSpy_room_fill.lap("room_fill:270")
		stage = READING
		LapSpy_room_fill.lap("room_fill:271")
		started_ms = Time.get_ticks_msec()
	LapSpy_room_fill.lap("room_fill:272")
	for frame: String in shells.frames:
		LapSpy_room_fill.lap("room_fill:273")
		var storeys: Dictionary = shells.frames[frame].get("storeys", {})
		LapSpy_room_fill.lap("room_fill:274")
		for storey: String in storeys:
			LapSpy_room_fill.lap("room_fill:275")
			var cells: Dictionary = storeys[storey]
			LapSpy_room_fill.lap("room_fill:276")
			for cell: String in cells:
				LapSpy_room_fill.lap("room_fill:277")
				_shell_keys.append("%s|%d|%s" % [frame, int(storey), cell])
				LapSpy_room_fill.lap("room_fill:278")
				_shell_rows.append(cells[cell])
	LapSpy_room_fill.lap("room_fill:279")
	_shell_batches.resize(_shell_keys.size())
	LapSpy_room_fill.lap("room_fill:280")
	if not _shell_keys.is_empty():
		LapSpy_room_fill.lap("room_fill:281")
		_shell_task = Workers.start_fan_out(_read_shell, _shell_keys.size(), "RoomFill.shells")

func _read_shell(index: int) -> void:
	LapSpy_room_fill.lap("room_fill:284")
	_shell_batches[index] = CaveShellMeshes.batches_of(shells, _shell_rows[index])

func shell_meshes(key: String) -> Array:
	LapSpy_room_fill.lap("room_fill:287")
	return _shell_meshes.get(key, [])

func _join_reads() -> void:
	LapSpy_room_fill.lap("room_fill:290")
	FanOut.wait(_task)
	LapSpy_room_fill.lap("room_fill:291")
	_task = -1
	LapSpy_room_fill.lap("room_fill:292")
	FanOut.wait(_shell_task)
	LapSpy_room_fill.lap("room_fill:293")
	_shell_task = -1

func step(until: int, block: bool = false) -> void:
	LapSpy_room_fill.lap("room_fill:296")
	if stage == READING:
		LapSpy_room_fill.lap("room_fill:297")
		if not block and not (FanOut.finished(_task) and FanOut.finished(_shell_task)):
			LapSpy_room_fill.lap("room_fill:298")
			return
		LapSpy_room_fill.lap("room_fill:299")
		_join_reads()
		LapSpy_room_fill.lap("room_fill:300")
		_to_shell.assign(range(_shell_keys.size() - 1, -1, -1))
		LapSpy_room_fill.lap("room_fill:301")
		_offsets.clear()
		LapSpy_room_fill.lap("room_fill:302")
		_order.clear()
		LapSpy_room_fill.lap("room_fill:303")
		read_ms = Time.get_ticks_msec() - started_ms
		LapSpy_room_fill.lap("room_fill:304")
		stage = MAKING
	LapSpy_room_fill.lap("room_fill:305")
	if stage != MAKING:
		LapSpy_room_fill.lap("room_fill:306")
		return
	LapSpy_room_fill.lap("room_fill:307")
	slices += 1
	LapSpy_room_fill.lap("room_fill:308")
	var at: int = Time.get_ticks_usec()
	LapSpy_room_fill.lap("room_fill:309")
	while _next_row < _ground_end:
		LapSpy_room_fill.lap("room_fill:310")
		var row: int = _grouped[_next_row]
		LapSpy_room_fill.lap("room_fill:311")
		_next_row += 1
		LapSpy_room_fill.lap("room_fill:312")
		ground_sink(row)
		LapSpy_room_fill.lap("room_fill:313")
		var tile: int = _tile_of(row)
		LapSpy_room_fill.lap("room_fill:314")
		if _sinks[tile] is Dictionary:
			LapSpy_room_fill.lap("room_fill:315")
			(_sinks[tile] as Dictionary).erase(row)
		LapSpy_room_fill.lap("room_fill:316")
		if until >= 0 and Time.get_ticks_usec() >= until:
			LapSpy_room_fill.lap("room_fill:317")
			_spend(&"floors", at)
			LapSpy_room_fill.lap("room_fill:318")
			return
	LapSpy_room_fill.lap("room_fill:319")
	at = _spend(&"floors", at)
	LapSpy_room_fill.lap("room_fill:320")
	while not _to_shell.is_empty():
		LapSpy_room_fill.lap("room_fill:321")
		var index: int = _to_shell.pop_back()
		LapSpy_room_fill.lap("room_fill:322")
		_shell_meshes[_shell_keys[index]] = CaveShellMeshes.meshes_of(_shell_batches[index])
		LapSpy_room_fill.lap("room_fill:323")
		_shell_batches[index] = null
		LapSpy_room_fill.lap("room_fill:324")
		shells_made += 1
		LapSpy_room_fill.lap("room_fill:325")
		if until >= 0 and Time.get_ticks_usec() >= until:
			LapSpy_room_fill.lap("room_fill:326")
			_spend(&"shells", at)
			LapSpy_room_fill.lap("room_fill:327")
			return
	LapSpy_room_fill.lap("room_fill:328")
	at = _spend(&"shells", at)
	LapSpy_room_fill.lap("room_fill:329")
	_shell_batches.clear()
	LapSpy_room_fill.lap("room_fill:330")
	_shell_rows.clear()
	LapSpy_room_fill.lap("room_fill:331")
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue if _catalogue != null else null
	LapSpy_room_fill.lap("room_fill:332")
	if not block and not rooms_waiting:
		LapSpy_room_fill.lap("room_fill:333")
		close_some(catalogue, until, false)
		LapSpy_room_fill.lap("room_fill:334")
		at = _spend(&"facts", at)
	LapSpy_room_fill.lap("room_fill:335")
	if (_next_row < _grouped.size() or not _to_piece.is_empty()) and not block and KitLoad.models_awaited():
		LapSpy_room_fill.lap("room_fill:336")
		kit_waits += 1
		LapSpy_room_fill.lap("room_fill:337")
		return
	LapSpy_room_fill.lap("room_fill:338")
	if prepare_faces and not faces_begun and catalogue != null:
		LapSpy_room_fill.lap("room_fill:339")
		_start_faces(catalogue)
		LapSpy_room_fill.lap("room_fill:340")
		at = _spend(&"faces", at)
	LapSpy_room_fill.lap("room_fill:341")
	if _next_row < _grouped.size() and catalogue != null:
		LapSpy_room_fill.lap("room_fill:342")
		_follow_dressing_key(dressing_key(catalogue), catalogue)
	LapSpy_room_fill.lap("room_fill:343")
	while _next_row < _grouped.size() and catalogue != null:
		LapSpy_room_fill.lap("room_fill:344")
		_look(_grouped[_next_row], catalogue)
		LapSpy_room_fill.lap("room_fill:345")
		_next_row += 1
		LapSpy_room_fill.lap("room_fill:346")
		if until >= 0 and Time.get_ticks_usec() >= until:
			LapSpy_room_fill.lap("room_fill:347")
			_spend(&"looks", at)
			LapSpy_room_fill.lap("room_fill:348")
			return
	LapSpy_room_fill.lap("room_fill:349")
	at = _spend(&"looks", at)
	LapSpy_room_fill.lap("room_fill:350")
	_grouped.clear()
	LapSpy_room_fill.lap("room_fill:351")
	_next_row = 0
	LapSpy_room_fill.lap("room_fill:352")
	_ground_end = 0
	LapSpy_room_fill.lap("room_fill:353")
	_looks.clear()
	LapSpy_room_fill.lap("room_fill:354")
	_sequences.clear()
	LapSpy_room_fill.lap("room_fill:355")
	while not _to_piece.is_empty():
		LapSpy_room_fill.lap("room_fill:356")
		_to_piece.pop_back().call()
		LapSpy_room_fill.lap("room_fill:357")
		pieces_made += 1
		LapSpy_room_fill.lap("room_fill:358")
		if until >= 0 and Time.get_ticks_usec() >= until:
			LapSpy_room_fill.lap("room_fill:359")
			_spend(&"pieces", at)
			LapSpy_room_fill.lap("room_fill:360")
			return
	LapSpy_room_fill.lap("room_fill:361")
	at = _spend(&"pieces", at)
	LapSpy_room_fill.lap("room_fill:362")
	if props_ahead != null and props_ahead.planning() and not block and KitLoad.models_awaited():
		LapSpy_room_fill.lap("room_fill:363")
		kit_waits += 1
		LapSpy_room_fill.lap("room_fill:364")
		return
	LapSpy_room_fill.lap("room_fill:365")
	if props_ahead != null and not props_ahead.prepare_some(until, self):
		LapSpy_room_fill.lap("room_fill:366")
		_spend(&"props", at)
		LapSpy_room_fill.lap("room_fill:367")
		return
	LapSpy_room_fill.lap("room_fill:368")
	at = _spend(&"props", at)
	LapSpy_room_fill.lap("room_fill:369")
	if not close_some(catalogue, until, block):
		LapSpy_room_fill.lap("room_fill:370")
		_spend(&"facts", at)
		LapSpy_room_fill.lap("room_fill:371")
		return
	LapSpy_room_fill.lap("room_fill:372")
	at = _spend(&"facts", at)
	LapSpy_room_fill.lap("room_fill:373")
	if face_batch != null:
		LapSpy_room_fill.lap("room_fill:374")
		if not block and not FanOut.finished(face_batch.group):
			LapSpy_room_fill.lap("room_fill:375")
			return
		LapSpy_room_fill.lap("room_fill:376")
		FanOut.wait(face_batch.group)
		LapSpy_room_fill.lap("room_fill:377")
		var batch: Batch = face_batch
		LapSpy_room_fill.lap("room_fill:378")
		face_batch = null
		LapSpy_room_fill.lap("room_fill:379")
		for k: int in batch.ids.size():
			LapSpy_room_fill.lap("room_fill:380")
			var made: Dictionary = batch.made[k]
			LapSpy_room_fill.lap("room_fill:381")
			if not made.is_empty():
				LapSpy_room_fill.lap("room_fill:382")
				kept_faces[batch.ids[k]] = made
				LapSpy_room_fill.lap("room_fill:383")
				faces_made += made.size()
				LapSpy_room_fill.lap("room_fill:384")
				for rows: FaceRows in made.values():
					LapSpy_room_fill.lap("room_fill:385")
					face_bytes += rows.bytes()
		LapSpy_room_fill.lap("room_fill:386")
		_face_floors.clear()
		LapSpy_room_fill.lap("room_fill:387")
		_spend(&"faces", at)
	LapSpy_room_fill.lap("room_fill:388")
	_overlay = null
	LapSpy_room_fill.lap("room_fill:389")
	_work_overlay = null
	LapSpy_room_fill.lap("room_fill:390")
	_sinks.clear()
	LapSpy_room_fill.lap("room_fill:391")
	stage = READY
	LapSpy_room_fill.lap("room_fill:392")
	took_ms = Time.get_ticks_msec() - started_ms

func _batch_overlay() -> MapOverlay:
	LapSpy_room_fill.lap("room_fill:395")
	if _work_overlay == null and _overlay != null:
		LapSpy_room_fill.lap("room_fill:396")
		if _overlay.look_rule.is_valid():
			LapSpy_room_fill.lap("room_fill:397")
			_work_overlay = _overlay.snapshot()
		else:
			LapSpy_room_fill.lap("room_fill:399")
			_work_overlay = MapOverlay.new()
			LapSpy_room_fill.lap("room_fill:400")
			_work_overlay.looks = _overlay.looks
			LapSpy_room_fill.lap("room_fill:401")
			_work_overlay.seeding = _overlay.seeding
			LapSpy_room_fill.lap("room_fill:402")
			_work_overlay.disown()
	LapSpy_room_fill.lap("room_fill:403")
	return _work_overlay

func _start_faces(catalogue: MapCatalogue) -> void:
	LapSpy_room_fill.lap("room_fill:406")
	faces_begun = true
	LapSpy_room_fill.lap("room_fill:407")
	var ids: Array[String] = catalogue.room_table.ids()
	LapSpy_room_fill.lap("room_fill:408")
	for id: String in ids:
		LapSpy_room_fill.lap("room_fill:409")
		_face_floors[id] = _floor_of(id)
	LapSpy_room_fill.lap("room_fill:410")
	var overlay: MapOverlay = _batch_overlay()
	LapSpy_room_fill.lap("room_fill:411")
	var floors: Dictionary[String, ArrayMesh] = _face_floors
	LapSpy_room_fill.lap("room_fill:412")
	var batch := Batch.new(ids, func(id: String) -> Dictionary: return faces_of(catalogue, overlay, id, floors[id]))
	LapSpy_room_fill.lap("room_fill:413")
	batch.group = Workers.start_fan_out(func(k: int) -> void: batch.make(k), ids.size(), "RoomFill.faces")
	LapSpy_room_fill.lap("room_fill:414")
	face_batch = batch

func _floor_of(id: String) -> ArrayMesh:
	LapSpy_room_fill.lap("room_fill:417")
	var row: int = store.room_row(id)
	LapSpy_room_fill.lap("room_fill:418")
	var sink_of_row: RoomSink = _rooms.get(row) if row >= 0 else null
	LapSpy_room_fill.lap("room_fill:419")
	if sink_of_row == null:
		LapSpy_room_fill.lap("room_fill:420")
		return null
	LapSpy_room_fill.lap("room_fill:421")
	var found: ArrayMesh = null
	LapSpy_room_fill.lap("room_fill:422")
	var batches: Array[Dictionary] = sink_of_row.of_part(RoomSink.GROUND)
	LapSpy_room_fill.lap("room_fill:423")
	for k: int in mini(batches.size(), sink_of_row.floors.size()):
		LapSpy_room_fill.lap("room_fill:424")
		if bool((batches[k]["record"] as Dictionary).get("relief", false)):
			LapSpy_room_fill.lap("room_fill:425")
			found = sink_of_row.floors[k]
	LapSpy_room_fill.lap("room_fill:426")
	return found

static func face_key(side: int, size: Vector2, frame: Transform3D, piece: Dictionary, step: Dictionary) -> String:
	LapSpy_room_fill.lap("room_fill:429")
	return "%d|%s|%s|%s|%d" % [side, size, frame, piece, step.hash()]

static func faces_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, floor: ArrayMesh) -> Dictionary:
	LapSpy_room_fill.lap("room_fill:432")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_fill.lap("room_fill:433")
	var kept: Dictionary = {}
	LapSpy_room_fill.lap("room_fill:434")
	if layout.ground.surfaced(id):
		LapSpy_room_fill.lap("room_fill:435")
		return kept
	LapSpy_room_fill.lap("room_fill:436")
	var aloft: bool = BakedRooms.flag(catalogue, id, "aloft")
	LapSpy_room_fill.lap("room_fill:437")
	var steps: Array[Dictionary] = []
	LapSpy_room_fill.lap("room_fill:438")
	steps.assign(MapRoomView.steps_of(catalogue, overlay, id, layout.realised(id), aloft)[0])
	LapSpy_room_fill.lap("room_fill:439")
	var wanted: bool = false
	LapSpy_room_fill.lap("room_fill:440")
	for step: Dictionary in steps:
		LapSpy_room_fill.lap("room_fill:441")
		wanted = wanted or bool(step.get("face", false)) or bool(step.get("lip", false))
	LapSpy_room_fill.lap("room_fill:442")
	if not wanted:
		LapSpy_room_fill.lap("room_fill:443")
		return kept
	LapSpy_room_fill.lap("room_fill:444")
	var input: FaceInput = FaceInput.of_room(catalogue, overlay, id, steps, floor)
	LapSpy_room_fill.lap("room_fill:445")
	var bridge: bool = BakedRooms.flag(catalogue, id, "bridge")
	LapSpy_room_fill.lap("room_fill:446")
	var size: Vector2 = layout.dims_of(id)
	LapSpy_room_fill.lap("room_fill:447")
	for side: int in range(4):
		LapSpy_room_fill.lap("room_fill:448")
		var step: Dictionary = steps[side]
		LapSpy_room_fill.lap("room_fill:449")
		var plane: Vector3 = FaceInput.NORMALS[side] * Grid.SIZE / 2
		LapSpy_room_fill.lap("room_fill:450")
		var calls: Array[Dictionary] = []
		LapSpy_room_fill.lap("room_fill:451")
		if bool(step.get("face", false)) and not bool(step.get("plinth", false)):
			LapSpy_room_fill.lap("room_fill:452")
			calls.append(step)
			LapSpy_room_fill.lap("room_fill:453")
			if bool(step.get("climb", false)):
				LapSpy_room_fill.lap("room_fill:454")
				calls.append(RoomSides.unseen(step))
		LapSpy_room_fill.lap("room_fill:455")
		if bool(step.get("lip", false)) and not aloft and not bridge and not calls.has(step):
			LapSpy_room_fill.lap("room_fill:456")
			calls.append(step)
		LapSpy_room_fill.lap("room_fill:457")
		for call: Dictionary in calls:
			LapSpy_room_fill.lap("room_fill:458")
			var rows: FaceRows = RoomFaces.face_rows(input, side, plane, call)
			LapSpy_room_fill.lap("room_fill:459")
			kept[face_key(side, size, Transform3D.IDENTITY, {}, call)] = rows
			LapSpy_room_fill.lap("room_fill:460")
			var held: Dictionary = RoomSides.held_by_wall(call)
			LapSpy_room_fill.lap("room_fill:461")
			kept[face_key(side, size, Transform3D.IDENTITY, {}, held)] = RoomFaces.face_rows(input, side, plane, held) if rows.looked else rows
	LapSpy_room_fill.lap("room_fill:462")
	return kept

func face_rows(id: String, side: int, frame: Transform3D, piece: Dictionary, step: Dictionary) -> FaceRows:
	LapSpy_room_fill.lap("room_fill:465")
	if not prepare_faces or stage != READY:
		LapSpy_room_fill.lap("room_fill:466")
		return null
	LapSpy_room_fill.lap("room_fill:467")
	var size: Vector2 = (_catalogue.get_ref() as MapCatalogue).layout.dims_of(id)
	LapSpy_room_fill.lap("room_fill:468")
	var rows: FaceRows = (kept_faces.get(id, {}) as Dictionary).get(face_key(side, size, frame, piece, step))
	LapSpy_room_fill.lap("room_fill:469")
	if rows == null:
		LapSpy_room_fill.lap("room_fill:470")
		face_misses += 1
	else:
		LapSpy_room_fill.lap("room_fill:472")
		face_hits += 1
	LapSpy_room_fill.lap("room_fill:473")
	return rows

func formation(kind: String) -> Array:
	LapSpy_room_fill.lap("room_fill:476")
	if _formations.has(kind):
		LapSpy_room_fill.lap("room_fill:477")
		return _formations[kind]
	LapSpy_room_fill.lap("room_fill:478")
	var shape: Array = CaveFormations.make(kind)
	LapSpy_room_fill.lap("room_fill:479")
	if CaveFormations.kept(kind):
		LapSpy_room_fill.lap("room_fill:480")
		_formations[kind] = shape
	LapSpy_room_fill.lap("room_fill:481")
	return shape

func _spend(part: StringName, at: int) -> int:
	LapSpy_room_fill.lap("room_fill:484")
	var now: int = Time.get_ticks_usec()
	LapSpy_room_fill.lap("room_fill:485")
	spent_usec[part] = spent_usec.get(part, 0) + now - at
	LapSpy_room_fill.lap("room_fill:486")
	return now

func held_buildings() -> BuildingIndex:
	LapSpy_room_fill.lap("room_fill:489")
	return _buildings.get_ref() as BuildingIndex if _buildings != null else null

func close_some(catalogue: MapCatalogue, until: int, block: bool) -> bool:
	LapSpy_room_fill.lap("room_fill:492")
	_reap(block)
	LapSpy_room_fill.lap("room_fill:493")
	if catalogue != null and prepare_walls:
		LapSpy_room_fill.lap("room_fill:494")
		settle_knowledge(catalogue)
	LapSpy_room_fill.lap("room_fill:495")
	while catalogue != null and not (_to_close.is_empty() and _facts == null and _closing == null):
		LapSpy_room_fill.lap("room_fill:496")
		settle_knowledge(catalogue)
		LapSpy_room_fill.lap("room_fill:497")
		if _closing == null:
			LapSpy_room_fill.lap("room_fill:498")
			if _facts == null:
				LapSpy_room_fill.lap("room_fill:499")
				_facts = _next_facts(catalogue, block)
				LapSpy_room_fill.lap("room_fill:500")
				if _facts == null and not _to_close.is_empty():
					LapSpy_room_fill.lap("room_fill:501")
					return false
				LapSpy_room_fill.lap("room_fill:502")
				continue
			LapSpy_room_fill.lap("room_fill:503")
			if not block and not FanOut.finished(_facts.group):
				LapSpy_room_fill.lap("room_fill:504")
				return false
			LapSpy_room_fill.lap("room_fill:505")
			FanOut.wait(_facts.group)
			LapSpy_room_fill.lap("room_fill:506")
			_closing = _facts
			LapSpy_room_fill.lap("room_fill:507")
			_facts = _next_facts(catalogue, block)
		LapSpy_room_fill.lap("room_fill:508")
		while _closing.kept < _closing.ids.size():
			LapSpy_room_fill.lap("room_fill:509")
			var id: String = _closing.ids[_closing.kept]
			LapSpy_room_fill.lap("room_fill:510")
			if not _walls.has(id):
				LapSpy_room_fill.lap("room_fill:511")
				_walls.keep(id, _closing.made[_closing.kept])
				LapSpy_room_fill.lap("room_fill:512")
				closures_made += 1
			LapSpy_room_fill.lap("room_fill:513")
			_closing.kept += 1
			LapSpy_room_fill.lap("room_fill:514")
			if until >= 0 and Time.get_ticks_usec() >= until:
				LapSpy_room_fill.lap("room_fill:515")
				return false
		LapSpy_room_fill.lap("room_fill:516")
		_closing = null
	LapSpy_room_fill.lap("room_fill:517")
	if facts_ms < 0 and facts_from_ms >= 0:
		LapSpy_room_fill.lap("room_fill:518")
		facts_ms = Time.get_ticks_msec() - facts_from_ms
	LapSpy_room_fill.lap("room_fill:519")
	return dropped_groups.is_empty()

func _next_facts(catalogue: MapCatalogue, block: bool) -> Batch:
	LapSpy_room_fill.lap("room_fill:522")
	return null if rooms_waiting and not block else _start_facts(catalogue, block)

func _start_facts(catalogue: MapCatalogue, block: bool) -> Batch:
	LapSpy_room_fill.lap("room_fill:525")
	var most: int = CLOSE_LEAST if not FanOut.may_fan_out() else CLOSE_MOST if block else CLOSE_FRAMED
	LapSpy_room_fill.lap("room_fill:526")
	var ids: Array[String] = []
	LapSpy_room_fill.lap("room_fill:527")
	while not _to_close.is_empty() and ids.size() < most:
		LapSpy_room_fill.lap("room_fill:528")
		var id: String = _to_close.pop_back()
		LapSpy_room_fill.lap("room_fill:529")
		if catalogue.drawn(id) and not _walls.has(id):
			LapSpy_room_fill.lap("room_fill:530")
			ids.append(id)
	LapSpy_room_fill.lap("room_fill:531")
	if ids.is_empty():
		LapSpy_room_fill.lap("room_fill:532")
		return null
	LapSpy_room_fill.lap("room_fill:533")
	var overlay: MapOverlay = _batch_overlay()
	LapSpy_room_fill.lap("room_fill:534")
	var buildings: BuildingIndex = held_buildings()
	LapSpy_room_fill.lap("room_fill:535")
	facts_batches += 1
	LapSpy_room_fill.lap("room_fill:536")
	if facts_from_ms < 0:
		LapSpy_room_fill.lap("room_fill:537")
		facts_from_ms = Time.get_ticks_msec()
	LapSpy_room_fill.lap("room_fill:538")
	var batch := Batch.new(ids, func(id: String) -> RoomWalls: return ShellFacts.of(catalogue, overlay, id, buildings))
	LapSpy_room_fill.lap("room_fill:539")
	batch.make(0)
	LapSpy_room_fill.lap("room_fill:540")
	batch.group = Workers.start_fan_out(func(k: int) -> void: batch.make(k + 1), ids.size() - 1, "RoomFill.facts")
	LapSpy_room_fill.lap("room_fill:541")
	return batch

func _facts_left() -> int:
	LapSpy_room_fill.lap("room_fill:544")
	var left: int = _facts.ids.size() if _facts != null else 0
	LapSpy_room_fill.lap("room_fill:545")
	return left + (_closing.ids.size() - _closing.kept if _closing != null else 0)

func halt_batches() -> void:
	LapSpy_room_fill.lap("room_fill:548")
	_join_reads()
	LapSpy_room_fill.lap("room_fill:549")
	halt_knowledge()

func halt_knowledge() -> void:
	LapSpy_room_fill.lap("room_fill:552")
	_work_overlay = null
	LapSpy_room_fill.lap("room_fill:553")
	if _facts != null:
		LapSpy_room_fill.lap("room_fill:554")
		_drop(_facts)
		LapSpy_room_fill.lap("room_fill:555")
		if _facts.group >= 0:
			LapSpy_room_fill.lap("room_fill:556")
			dropped_groups.append(_facts.group)
		LapSpy_room_fill.lap("room_fill:557")
		_facts = null
	LapSpy_room_fill.lap("room_fill:558")
	if _closing != null:
		LapSpy_room_fill.lap("room_fill:559")
		_drop(_closing)
		LapSpy_room_fill.lap("room_fill:560")
		_closing = null
	LapSpy_room_fill.lap("room_fill:561")
	if face_batch != null:
		LapSpy_room_fill.lap("room_fill:562")
		face_batch.halt()
		LapSpy_room_fill.lap("room_fill:563")
		if face_batch.group >= 0:
			LapSpy_room_fill.lap("room_fill:564")
			dropped_groups.append(face_batch.group)
		LapSpy_room_fill.lap("room_fill:565")
		face_batch = null
		LapSpy_room_fill.lap("room_fill:566")
		_face_floors.clear()
		LapSpy_room_fill.lap("room_fill:567")
		faces_begun = false

func _drop(batch: Batch) -> void:
	LapSpy_room_fill.lap("room_fill:570")
	batch.halt()
	LapSpy_room_fill.lap("room_fill:571")
	for k: int in range(batch.ids.size() - 1, batch.kept - 1, -1):
		LapSpy_room_fill.lap("room_fill:572")
		_to_close.append(batch.ids[k])

func _reap(block: bool) -> void:
	LapSpy_room_fill.lap("room_fill:575")
	for k: int in range(dropped_groups.size() - 1, -1, -1):
		LapSpy_room_fill.lap("room_fill:576")
		if block or FanOut.finished(dropped_groups[k]):
			LapSpy_room_fill.lap("room_fill:577")
			FanOut.wait(dropped_groups[k])
			LapSpy_room_fill.lap("room_fill:578")
			dropped_groups.remove_at(k)

func end_batches() -> void:
	LapSpy_room_fill.lap("room_fill:581")
	halt_batches()
	LapSpy_room_fill.lap("room_fill:582")
	_reap(true)

func shell_facts(catalogue: MapCatalogue, overlay: MapOverlay, id: String, buildings: BuildingIndex) -> RoomWalls:
	LapSpy_room_fill.lap("room_fill:585")
	var listed: Array[bool] = ShellFacts.listed_of(id)
	LapSpy_room_fill.lap("room_fill:586")
	if listed.has(true) or not prepare_walls or buildings != held_buildings():
		LapSpy_room_fill.lap("room_fill:587")
		closures_produced += 1
		LapSpy_room_fill.lap("room_fill:588")
		return ShellFacts.of(catalogue, overlay, id, buildings, listed)
	LapSpy_room_fill.lap("room_fill:589")
	settle_knowledge(catalogue)
	LapSpy_room_fill.lap("room_fill:590")
	var kept: RoomWalls = _walls.walls(id)
	LapSpy_room_fill.lap("room_fill:591")
	if kept != null:
		LapSpy_room_fill.lap("room_fill:592")
		closures_used += 1
		LapSpy_room_fill.lap("room_fill:593")
		return kept
	LapSpy_room_fill.lap("room_fill:594")
	closures_produced += 1
	LapSpy_room_fill.lap("room_fill:595")
	var made: RoomWalls = ShellFacts.of(catalogue, overlay, id, buildings)
	LapSpy_room_fill.lap("room_fill:596")
	_walls.keep(id, made)
	LapSpy_room_fill.lap("room_fill:597")
	return made

func settle_knowledge(catalogue: MapCatalogue) -> void:
	LapSpy_room_fill.lap("room_fill:600")
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	LapSpy_room_fill.lap("room_fill:601")
	if _closed_configured != policy.configured_at or _closed_version != catalogue.layout.version:
		LapSpy_room_fill.lap("room_fill:602")
		halt_knowledge()
		LapSpy_room_fill.lap("room_fill:603")
		_walls.lay_out(catalogue.room_table.ids())
		LapSpy_room_fill.lap("room_fill:604")
		_closed_configured = policy.configured_at
		LapSpy_room_fill.lap("room_fill:605")
		_closed_version = catalogue.layout.version
		LapSpy_room_fill.lap("room_fill:606")
		_closed_at = policy.map_revision
		LapSpy_room_fill.lap("room_fill:607")
		watch_knowledge(catalogue)
		LapSpy_room_fill.lap("room_fill:608")
		if prepare_walls and stage == MAKING:
			LapSpy_room_fill.lap("room_fill:609")
			_queue_facts(catalogue)
		LapSpy_room_fill.lap("room_fill:610")
		return
	LapSpy_room_fill.lap("room_fill:611")
	if _closed_at == policy.map_revision:
		LapSpy_room_fill.lap("room_fill:612")
		return
	LapSpy_room_fill.lap("room_fill:613")
	var found: Array[String] = []
	LapSpy_room_fill.lap("room_fill:614")
	for change: Array in policy.changes_since(_closed_at):
		LapSpy_room_fill.lap("room_fill:615")
		var room: String = str(change[2])
		LapSpy_room_fill.lap("room_fill:616")
		if not room in found:
			LapSpy_room_fill.lap("room_fill:617")
			found.append(room)
	LapSpy_room_fill.lap("room_fill:618")
	_closed_at = policy.map_revision
	LapSpy_room_fill.lap("room_fill:619")
	forget_closures(catalogue, found)

func watch_knowledge(catalogue: MapCatalogue) -> void:
	LapSpy_room_fill.lap("room_fill:622")
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	LapSpy_room_fill.lap("room_fill:623")
	_catalogue = weakref(catalogue)
	LapSpy_room_fill.lap("room_fill:624")
	if not policy.secrets_changed.is_connected(_secret_found):
		LapSpy_room_fill.lap("room_fill:625")
		policy.secrets_changed.connect(_secret_found)
	LapSpy_room_fill.lap("room_fill:626")
	if not policy.changing.is_connected(halt_knowledge):
		LapSpy_room_fill.lap("room_fill:627")
		policy.changing.connect(halt_knowledge)

func _secret_found(id: String, _direction: String) -> void:
	LapSpy_room_fill.lap("room_fill:630")
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue if _catalogue != null else null
	LapSpy_room_fill.lap("room_fill:631")
	if id.is_empty() or catalogue == null:
		LapSpy_room_fill.lap("room_fill:632")
		_walls.forget_all()
		LapSpy_room_fill.lap("room_fill:633")
		return
	LapSpy_room_fill.lap("room_fill:634")
	forget_closures(catalogue, [id])

func forget_closures(catalogue: MapCatalogue, found: Array[String]) -> void:
	LapSpy_room_fill.lap("room_fill:637")
	for room: String in found:
		LapSpy_room_fill.lap("room_fill:638")
		_walls.forget(room)
	LapSpy_room_fill.lap("room_fill:639")
	for room: String in DiscoveryNeighbours.beside(catalogue, found):
		LapSpy_room_fill.lap("room_fill:640")
		_walls.forget(room)

func fill_now() -> void:
	LapSpy_room_fill.lap("room_fill:643")
	step(-1, true)

func tile_order(from: int, body: Object) -> PackedInt32Array:
	LapSpy_room_fill.lap("room_fill:646")
	var count: int = tile_count()
	LapSpy_room_fill.lap("room_fill:647")
	if body != null and body.has_method(&"tile_order"):
		LapSpy_room_fill.lap("room_fill:648")
		var sorted: PackedInt32Array = Callable(body, &"tile_order").call(store.tile_rows, from)
		LapSpy_room_fill.lap("room_fill:649")
		if sorted.size() == count:
			LapSpy_room_fill.lap("room_fill:650")
			return sorted
	LapSpy_room_fill.lap("room_fill:651")
	var order: Array[int] = []
	LapSpy_room_fill.lap("room_fill:652")
	order.assign(range(count))
	LapSpy_room_fill.lap("room_fill:653")
	if from >= 0 and from < count:
		LapSpy_room_fill.lap("room_fill:654")
		var place: Vector4i = tile_place(from)
		LapSpy_room_fill.lap("room_fill:655")
		var distances := PackedInt64Array()
		LapSpy_room_fill.lap("room_fill:656")
		distances.resize(count)
		LapSpy_room_fill.lap("room_fill:657")
		for at: int in count:
			LapSpy_room_fill.lap("room_fill:658")
			distances[at] = tile_distance(at, place)
		LapSpy_room_fill.lap("room_fill:659")
		order.sort_custom(func(a: int, b: int) -> bool: return distances[a] < distances[b])
	LapSpy_room_fill.lap("room_fill:660")
	return PackedInt32Array(order)

func tile_groups(order: PackedInt32Array, trees: int, body: Object) -> Array[PackedInt32Array]:
	LapSpy_room_fill.lap("room_fill:663")
	var count: int = order.size()
	LapSpy_room_fill.lap("room_fill:664")
	if body != null and body.has_method(&"tile_groups"):
		LapSpy_room_fill.lap("room_fill:665")
		var packed: Array = Callable(body, &"tile_groups").call(store.room_rows, order, RoomTileKeys.GROUND, trees)
		LapSpy_room_fill.lap("room_fill:666")
		if packed.size() == 2:
			LapSpy_room_fill.lap("room_fill:667")
			var groups: Array[PackedInt32Array] = []
			LapSpy_room_fill.lap("room_fill:668")
			groups.assign(packed)
			LapSpy_room_fill.lap("room_fill:669")
			return groups
	LapSpy_room_fill.lap("room_fill:670")
	var by_tile: Array[PackedInt32Array] = []
	LapSpy_room_fill.lap("room_fill:671")
	by_tile.resize(2 * count)
	LapSpy_room_fill.lap("room_fill:672")
	for row: int in store.room_count():
		LapSpy_room_fill.lap("room_fill:673")
		var at: int = _tile_of(row)
		LapSpy_room_fill.lap("room_fill:674")
		if at >= count:
			LapSpy_room_fill.lap("room_fill:675")
			continue
		LapSpy_room_fill.lap("room_fill:676")
		var families: int = store.room_families(row)
		LapSpy_room_fill.lap("room_fill:677")
		if families & RoomTileKeys.GROUND:
			LapSpy_room_fill.lap("room_fill:678")
			by_tile[at].append(row)
		LapSpy_room_fill.lap("room_fill:679")
		if families & trees:
			LapSpy_room_fill.lap("room_fill:680")
			by_tile[count + at].append(row)
	LapSpy_room_fill.lap("room_fill:681")
	var offsets := PackedInt32Array([0])
	LapSpy_room_fill.lap("room_fill:682")
	var grouped := PackedInt32Array()
	LapSpy_room_fill.lap("room_fill:683")
	for base: int in [0, count]:
		LapSpy_room_fill.lap("room_fill:684")
		for at: int in order:
			LapSpy_room_fill.lap("room_fill:685")
			grouped.append_array(by_tile[base + at])
			LapSpy_room_fill.lap("room_fill:686")
			offsets.append(grouped.size())
	LapSpy_room_fill.lap("room_fill:687")
	return [offsets, grouped]

func tile_place(at: int) -> Vector4i:
	LapSpy_room_fill.lap("room_fill:690")
	var bytes: PackedByteArray = store.tile_rows
	LapSpy_room_fill.lap("room_fill:691")
	var base: int = TileStore.TILE_ROW * at
	LapSpy_room_fill.lap("room_fill:692")
	return Vector4i(bytes.decode_u16(base), bytes.decode_s16(base + 2), bytes.decode_s32(base + 4), bytes.decode_s32(base + 8))

func tile_distance(at: int, home: Vector4i) -> int:
	LapSpy_room_fill.lap("room_fill:695")
	var place: Vector4i = tile_place(at)
	LapSpy_room_fill.lap("room_fill:696")
	var far: int = absi(place.z - home.z) + absi(place.w - home.w)
	LapSpy_room_fill.lap("room_fill:697")
	return far + (0 if place.x == home.x else 1 << 20) + absi(place.y - home.y) * 4

func tile(at: int) -> Dictionary:
	LapSpy_room_fill.lap("room_fill:700")
	_lock.lock()
	LapSpy_room_fill.lap("room_fill:701")
	var held: Dictionary = _tiles[at] if at < _tiles.size() else {}
	LapSpy_room_fill.lap("room_fill:702")
	_lock.unlock()
	LapSpy_room_fill.lap("room_fill:703")
	if not held.is_empty() or store == null:
		LapSpy_room_fill.lap("room_fill:704")
		return held
	LapSpy_room_fill.lap("room_fill:705")
	return _keep_light(at, _whole_tile(at))

func tile_of_room(row: int) -> Dictionary:
	LapSpy_room_fill.lap("room_fill:708")
	return tile(_tile_of(row))

func sink(row: int, id: String) -> RoomSink:
	LapSpy_room_fill.lap("room_fill:711")
	var kept: RoomSink = ground_sink(row)
	LapSpy_room_fill.lap("room_fill:712")
	var made := RoomSink.new(id)
	LapSpy_room_fill.lap("room_fill:713")
	made.prop_plan = kept.prop_plan
	LapSpy_room_fill.lap("room_fill:714")
	for batch: Dictionary in kept.batches:
		LapSpy_room_fill.lap("room_fill:715")
		made.batches.append(batch.duplicate())
	LapSpy_room_fill.lap("room_fill:716")
	made.floors.assign(kept.floors)
	LapSpy_room_fill.lap("room_fill:717")
	return made

func ground_sink(row: int) -> RoomSink:
	LapSpy_room_fill.lap("room_fill:720")
	_lock.lock()
	LapSpy_room_fill.lap("room_fill:721")
	var held: RoomSink = _rooms.get(row)
	LapSpy_room_fill.lap("room_fill:722")
	_lock.unlock()
	LapSpy_room_fill.lap("room_fill:723")
	if held != null:
		LapSpy_room_fill.lap("room_fill:724")
		return held
	LapSpy_room_fill.lap("room_fill:725")
	var source: RoomSink = _waiting_sink(row)
	LapSpy_room_fill.lap("room_fill:726")
	for batch: Dictionary in source.of_part(RoomSink.GROUND):
		LapSpy_room_fill.lap("room_fill:727")
		var record: Dictionary = batch["record"]
		LapSpy_room_fill.lap("room_fill:728")
		var unseen: bool = bool(record.get("hidden", false)) and not bool(record.get("relief", false))
		LapSpy_room_fill.lap("room_fill:729")
		source.floors.append(null if unseen else make_floor(batch))
	LapSpy_room_fill.lap("room_fill:730")
	for batch: Dictionary in source.batches:
		LapSpy_room_fill.lap("room_fill:731")
		batch["arrays"] = []
		LapSpy_room_fill.lap("room_fill:732")
		batch.erase(GroundProducer.INPUTS)
	LapSpy_room_fill.lap("room_fill:733")
	_lock.lock()
	LapSpy_room_fill.lap("room_fill:734")
	if not _rooms.has(row):
		LapSpy_room_fill.lap("room_fill:735")
		_rooms[row] = source
		LapSpy_room_fill.lap("room_fill:736")
		floors_made += 1
	LapSpy_room_fill.lap("room_fill:737")
	held = _rooms[row]
	LapSpy_room_fill.lap("room_fill:738")
	_lock.unlock()
	LapSpy_room_fill.lap("room_fill:739")
	return held

static func make_floor(batch: Dictionary) -> ArrayMesh:
	LapSpy_room_fill.lap("room_fill:742")
	GroundProducer.complete(batch)
	LapSpy_room_fill.lap("room_fill:743")
	var mesh := ArrayMesh.new()
	LapSpy_room_fill.lap("room_fill:744")
	var arrays: Array = batch["arrays"]
	LapSpy_room_fill.lap("room_fill:745")
	if not (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		LapSpy_room_fill.lap("room_fill:746")
		GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	LapSpy_room_fill.lap("room_fill:747")
	if bool((batch["record"] as Dictionary).get("relief", false)):
		LapSpy_room_fill.lap("room_fill:748")
		RoomRelief.keep_grid(mesh, arrays)
	LapSpy_room_fill.lap("room_fill:749")
	return mesh

func _section_row(at: int) -> Array:
	LapSpy_room_fill.lap("room_fill:752")
	var base: int = TileStore.TILE_ROW * at
	LapSpy_room_fill.lap("room_fill:753")
	return [store.tile_rows.decode_u64(base + 12), store.tile_rows.decode_u32(base + 20), store.tile_rows.decode_u32(base + 24)]

func _tile_of(row: int) -> int:
	LapSpy_room_fill.lap("room_fill:756")
	return store.room_rows.decode_u32(TileStore.ROOM_ROW * row + 4)

func _whole_tile(at: int, retain: bool = false) -> Dictionary:
	LapSpy_room_fill.lap("room_fill:759")
	var unpack := Callable()
	LapSpy_room_fill.lap("room_fill:760")
	if Threads.main():
		LapSpy_room_fill.lap("room_fill:761")
		var body: Object = BandBodies.native_if_wanted()
		LapSpy_room_fill.lap("room_fill:762")
		if body != null and body.has_method(&"tile_arrays"):
			LapSpy_room_fill.lap("room_fill:763")
			unpack = Callable(body, &"tile_arrays")
	LapSpy_room_fill.lap("room_fill:764")
	var raw := PackedByteArray()
	LapSpy_room_fill.lap("room_fill:765")
	if not _deferred_tiles.is_empty():
		LapSpy_room_fill.lap("room_fill:766")
		_lock.lock()
		LapSpy_room_fill.lap("room_fill:767")
		raw = _deferred_tiles[at]
		LapSpy_room_fill.lap("room_fill:768")
		_lock.unlock()
	LapSpy_room_fill.lap("room_fill:769")
	if raw.is_empty():
		LapSpy_room_fill.lap("room_fill:770")
		raw = store.section(_section_row(at))
		LapSpy_room_fill.lap("room_fill:771")
		if retain:
			LapSpy_room_fill.lap("room_fill:772")
			_lock.lock()
			LapSpy_room_fill.lap("room_fill:773")
			_deferred_tiles[at] = raw
			LapSpy_room_fill.lap("room_fill:774")
			_lock.unlock()
	LapSpy_room_fill.lap("room_fill:775")
	var whole: Dictionary = TileStore.decode_tile(raw, store, RECORD_TAGS if retain else TAGS, unpack)
	LapSpy_room_fill.lap("room_fill:776")
	whole[PLACED] = placed_bytes(raw)
	LapSpy_room_fill.lap("room_fill:777")
	return whole

static func placed_bytes(raw: PackedByteArray) -> PackedByteArray:
	LapSpy_room_fill.lap("room_fill:780")
	var at: int = 0
	LapSpy_room_fill.lap("room_fill:781")
	while at + TileStore.SECTION_HEAD <= raw.size():
		LapSpy_room_fill.lap("room_fill:782")
		var length: int = raw.decode_u32(at + 1)
		LapSpy_room_fill.lap("room_fill:783")
		if raw[at] == TileStore.PLACEMENTS:
			LapSpy_room_fill.lap("room_fill:784")
			return raw.slice(at + TileStore.SECTION_HEAD, at + TileStore.SECTION_HEAD + length)
		LapSpy_room_fill.lap("room_fill:785")
		at += TileStore.SECTION_HEAD + length
	LapSpy_room_fill.lap("room_fill:786")
	return PackedByteArray()

static func dressing_key(catalogue: MapCatalogue) -> Array:
	LapSpy_room_fill.lap("room_fill:789")
	var dial: Dictionary = DistanceDial.numbers(catalogue)
	LapSpy_room_fill.lap("room_fill:790")
	var build: Dictionary = GraphicsSettings.room_build()
	LapSpy_room_fill.lap("room_fill:791")
	return [str(build["trees"]), DistanceDial.tier_of(dial), dial, NatureKit.trial_on(), bool(build["features"])]

func dressing_stored(catalogue: MapCatalogue) -> bool:
	LapSpy_room_fill.lap("room_fill:794")
	return store != null and str(store.code.get(RoomTileKeys.DIAL, "")) == RoomTileKeys.dial_digest(catalogue)

func same_key(key: Array) -> bool:
	LapSpy_room_fill.lap("room_fill:797")
	return _dressing_key.size() == 5 and key.size() == 5 and key[4] == _dressing_key[4] \
		and key[0] == _dressing_key[0] and key[1] == _dressing_key[1] and is_same(key[2], _dressing_key[2]) \
		and key[3] == _dressing_key[3]

func dressing_ready(row: int, key: Array) -> bool:
	LapSpy_room_fill.lap("room_fill:802")
	_lock.lock()
	LapSpy_room_fill.lap("room_fill:803")
	var held: bool = same_key(key) and _dressings.has(row)
	LapSpy_room_fill.lap("room_fill:804")
	_lock.unlock()
	LapSpy_room_fill.lap("room_fill:805")
	return held

func _follow_dressing_key(key: Array, catalogue: MapCatalogue) -> void:
	LapSpy_room_fill.lap("room_fill:808")
	_lock.lock()
	LapSpy_room_fill.lap("room_fill:809")
	var changed: bool = not same_key(key)
	LapSpy_room_fill.lap("room_fill:810")
	_lock.unlock()
	LapSpy_room_fill.lap("room_fill:811")
	if changed:
		LapSpy_room_fill.lap("room_fill:812")
		var stored: bool = dressing_stored(catalogue)
		LapSpy_room_fill.lap("room_fill:813")
		_lock.lock()
		LapSpy_room_fill.lap("room_fill:814")
		if not same_key(key):
			LapSpy_room_fill.lap("room_fill:815")
			_dressings.clear()
			LapSpy_room_fill.lap("room_fill:816")
			_dressing_key = key
			LapSpy_room_fill.lap("room_fill:817")
			_key_stored = stored
		LapSpy_room_fill.lap("room_fill:818")
		_lock.unlock()

func dressing(row: int, key: Array, catalogue: MapCatalogue) -> ReadyDressing:
	LapSpy_room_fill.lap("room_fill:821")
	_follow_dressing_key(key, catalogue)
	LapSpy_room_fill.lap("room_fill:822")
	_lock.lock()
	LapSpy_room_fill.lap("room_fill:823")
	var held: ReadyDressing = _dressings.get(row)
	LapSpy_room_fill.lap("room_fill:824")
	var stored_now: bool = _key_stored
	LapSpy_room_fill.lap("room_fill:825")
	_lock.unlock()
	LapSpy_room_fill.lap("room_fill:826")
	if held != null or not stored_now:
		LapSpy_room_fill.lap("room_fill:827")
		return held
	LapSpy_room_fill.lap("room_fill:828")
	var at: int = _tile_of(row)
	LapSpy_room_fill.lap("room_fill:829")
	var tile_held: Dictionary = tile(at)
	LapSpy_room_fill.lap("room_fill:830")
	_make_dressings(tile_held, tile_held.get(PLACED, PackedByteArray()), PackedInt32Array([row]), 0, 1, key, catalogue)
	LapSpy_room_fill.lap("room_fill:831")
	_lock.lock()
	LapSpy_room_fill.lap("room_fill:832")
	held = _dressings.get(row)
	LapSpy_room_fill.lap("room_fill:833")
	_lock.unlock()
	LapSpy_room_fill.lap("room_fill:834")
	return held

func _look_time(part: String, start: int) -> int:
	LapSpy_room_fill.lap("room_fill:837")
	var now: int = Time.get_ticks_usec()
	LapSpy_room_fill.lap("room_fill:838")
	look_times[part] = look_times.get(part, 0) + now - start
	LapSpy_room_fill.lap("room_fill:839")
	return now

func appearance_of(row: int, catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Array:
	LapSpy_room_fill.lap("room_fill:842")
	var at: int = Time.get_ticks_usec()
	LapSpy_room_fill.lap("room_fill:843")
	var region: String = overlay.region_of(catalogue, id) if overlay != null else ""
	LapSpy_room_fill.lap("room_fill:844")
	if RoomTiles.matching_looks(catalogue, overlay, store):
		LapSpy_room_fill.lap("room_fill:845")
		var geometry: Dictionary = _tiles[_tile_of(row)][TileStore.GEOMETRY]
		LapSpy_room_fill.lap("room_fill:846")
		var held: Array = DressingStore.appearance_at(geometry, store.room_index(row))
		LapSpy_room_fill.lap("room_fill:847")
		if not held.is_empty() and held[DressingStore.Look.REGION] == region \
				and held[DressingStore.Look.RAISED] == DressingSite.raised_tree(catalogue.layout, id) \
				and held[DressingStore.Look.STAND] == str(DressingSite.growth_of(catalogue.layout, id).get("stand", "")):
			LapSpy_room_fill.lap("room_fill:850")
			look_times["baked"] = look_times.get("baked", 0) + 1
			LapSpy_room_fill.lap("room_fill:851")
			_look_time("lookup_usec", at)
			LapSpy_room_fill.lap("room_fill:852")
			return held
	LapSpy_room_fill.lap("room_fill:853")
	at = _look_time("lookup_usec", at)
	LapSpy_room_fill.lap("room_fill:854")
	var patch: Dictionary = overlay.resolve(catalogue, id) if overlay != null else {}
	LapSpy_room_fill.lap("room_fill:855")
	at = _look_time("patch_usec", at)
	LapSpy_room_fill.lap("room_fill:856")
	var site: DressingSite = DressingSite.laid_of(catalogue, id, patch, str(_fill_key[0]) == "light")
	LapSpy_room_fill.lap("room_fill:857")
	site.region = region
	LapSpy_room_fill.lap("room_fill:858")
	at = _look_time("site_usec", at)
	LapSpy_room_fill.lap("room_fill:859")
	var result: Array = DressingStore.appearance(site)
	LapSpy_room_fill.lap("room_fill:860")
	_look_time("palette_usec", at)
	LapSpy_room_fill.lap("room_fill:861")
	look_times["live"] = look_times.get("live", 0) + 1
	LapSpy_room_fill.lap("room_fill:862")
	return result

func _look(row: int, catalogue: MapCatalogue) -> void:
	LapSpy_room_fill.lap("room_fill:865")
	_lock.lock()
	LapSpy_room_fill.lap("room_fill:866")
	var ready: ReadyDressing = _dressings.get(row) if same_key(_fill_key) else null
	LapSpy_room_fill.lap("room_fill:867")
	_lock.unlock()
	LapSpy_room_fill.lap("room_fill:868")
	if ready == null:
		LapSpy_room_fill.lap("room_fill:869")
		return
	LapSpy_room_fill.lap("room_fill:870")
	var id: String = str(store.room_rows.decode_u32(TileStore.ROOM_ROW * row))
	LapSpy_room_fill.lap("room_fill:871")
	var appearance: Array = appearance_of(row, catalogue, _overlay, id)
	LapSpy_room_fill.lap("room_fill:872")
	var at: int = Time.get_ticks_usec()
	LapSpy_room_fill.lap("room_fill:873")
	var wood: String = "" if NatureKit.is_default_wood(NatureKit.trial_wood(id)) else id
	LapSpy_room_fill.lap("room_fill:874")
	_bind_looks(ready, id, appearance, wood, at)

func _bind_looks(ready: ReadyDressing, id: String, appearance: Array, wood: String, at: int) -> void:
	LapSpy_room_fill.lap("room_fill:877")
	var sequence: PackedByteArray = ready.take_sequence(appearance, wood)
	LapSpy_room_fill.lap("room_fill:878")
	if sequence.is_empty():
		LapSpy_room_fill.lap("room_fill:879")
		look_times["sequence_skipped"] = look_times.get("sequence_skipped", 0) + 1
	elif _sequences.has(sequence):
		LapSpy_room_fill.lap("room_fill:881")
		ready.looks = _sequences[sequence]
		LapSpy_room_fill.lap("room_fill:882")
		looks_made += 1
		LapSpy_room_fill.lap("room_fill:883")
		look_times["sequence_hits"] = look_times.get("sequence_hits", 0) + 1
		LapSpy_room_fill.lap("room_fill:884")
		_look_time("key_usec", at)
		LapSpy_room_fill.lap("room_fill:885")
		return
	LapSpy_room_fill.lap("room_fill:886")
	var above: bool = appearance[DressingStore.Look.ABOVE]
	LapSpy_room_fill.lap("room_fill:887")
	var prefix: String = appearance[DressingStore.Look.PREFIX]
	LapSpy_room_fill.lap("room_fill:888")
	var suffix: String = appearance[DressingStore.Look.SUFFIX]
	LapSpy_room_fill.lap("room_fill:889")
	var key: String = prefix + wood + suffix + str(_fill_key[0]) + "|"
	LapSpy_room_fill.lap("room_fill:890")
	_look_time("key_usec", at)
	LapSpy_room_fill.lap("room_fill:891")
	var made: Dictionary[String, Array] = {DressingStore.OWN: _looks_of(ready.own, id, appearance, above, key + str(above))}
	LapSpy_room_fill.lap("room_fill:892")
	if ready.features != null:
		LapSpy_room_fill.lap("room_fill:893")
		made[DressingStore.FEATURES] = _looks_of(ready.features, id, appearance, false, key + "false")
	LapSpy_room_fill.lap("room_fill:894")
	at = Time.get_ticks_usec()
	LapSpy_room_fill.lap("room_fill:895")
	for looks: Array in made.values():
		LapSpy_room_fill.lap("room_fill:896")
		for look: Array in looks:
			LapSpy_room_fill.lap("room_fill:897")
			var shown: Mesh = look[DressingLook.SHOWN]
			LapSpy_room_fill.lap("room_fill:898")
			if ModelMeshes.is_stand_in(shown):
				LapSpy_room_fill.lap("room_fill:899")
				look_times["sequence_stand_ins"] = look_times.get("sequence_stand_ins", 0) + 1
				LapSpy_room_fill.lap("room_fill:900")
				_look_time("check_usec", at)
				LapSpy_room_fill.lap("room_fill:901")
				return
		LapSpy_room_fill.lap("room_fill:902")
		looks.make_read_only()
	LapSpy_room_fill.lap("room_fill:903")
	made.make_read_only()
	LapSpy_room_fill.lap("room_fill:904")
	if not sequence.is_empty():
		LapSpy_room_fill.lap("room_fill:905")
		_sequences[sequence] = made
		LapSpy_room_fill.lap("room_fill:906")
		look_times["sequences"] = look_times.get("sequences", 0) + 1
		LapSpy_room_fill.lap("room_fill:907")
		look_times["sequence_bytes"] = look_times.get("sequence_bytes", 0) + sequence.size()
	LapSpy_room_fill.lap("room_fill:908")
	ready.looks = made
	LapSpy_room_fill.lap("room_fill:909")
	looks_made += 1
	LapSpy_room_fill.lap("room_fill:910")
	_look_time("check_usec", at)

func _looks_of(laid: DressingPlan, id: String, appearance: Array, above: bool, key: String) -> Array[Array]:
	LapSpy_room_fill.lap("room_fill:913")
	var out: Array[Array] = []
	LapSpy_room_fill.lap("room_fill:914")
	var by_kind: Dictionary[String, Array]
	LapSpy_room_fill.lap("room_fill:915")
	if _looks.has(key):
		LapSpy_room_fill.lap("room_fill:916")
		by_kind = _looks[key]
	else:
		LapSpy_room_fill.lap("room_fill:918")
		by_kind = {}
		LapSpy_room_fill.lap("room_fill:919")
		_looks[key] = by_kind
	LapSpy_room_fill.lap("room_fill:920")
	var tone: RoomTone = null
	LapSpy_room_fill.lap("room_fill:921")
	for rows: DressingRows in laid.rows:
		LapSpy_room_fill.lap("room_fill:922")
		if by_kind.has(rows.kind):
			LapSpy_room_fill.lap("room_fill:923")
			out.append(by_kind[rows.kind])
		else:
			LapSpy_room_fill.lap("room_fill:925")
			var at: int = Time.get_ticks_usec()
			LapSpy_room_fill.lap("room_fill:926")
			if tone == null:
				LapSpy_room_fill.lap("room_fill:927")
				tone = RoomTone.of_appearance(id, appearance)
				LapSpy_room_fill.lap("room_fill:928")
				at = _look_time("tone_usec", at)
			LapSpy_room_fill.lap("room_fill:929")
			var ground: Color = appearance[DressingStore.Look.GROUND]
			LapSpy_room_fill.lap("room_fill:930")
			var look: Array = DressingLook.of(tone, rows.kind, above, ground)
			LapSpy_room_fill.lap("room_fill:931")
			look.make_read_only()
			LapSpy_room_fill.lap("room_fill:932")
			var shown: Mesh = look[DressingLook.SHOWN]
			LapSpy_room_fill.lap("room_fill:933")
			if not ModelMeshes.is_stand_in(shown):
				LapSpy_room_fill.lap("room_fill:934")
				by_kind[rows.kind] = look
				LapSpy_room_fill.lap("room_fill:935")
				look_times["unique"] = look_times.get("unique", 0) + 1
			LapSpy_room_fill.lap("room_fill:936")
			out.append(look)
			LapSpy_room_fill.lap("room_fill:937")
			_look_time("resources_usec", at)
	LapSpy_room_fill.lap("room_fill:938")
	return out

func note_dressing(ready: bool) -> void:
	LapSpy_room_fill.lap("room_fill:941")
	_lock.lock()
	LapSpy_room_fill.lap("room_fill:942")
	if ready:
		LapSpy_room_fill.lap("room_fill:943")
		dressings_used += 1
	else:
		LapSpy_room_fill.lap("room_fill:945")
		dressings_produced += 1
	LapSpy_room_fill.lap("room_fill:946")
	_lock.unlock()

func dressing_counts() -> Dictionary:
	LapSpy_room_fill.lap("room_fill:949")
	return {"made": dressings_made, "looks": looks_made, "shells": shells_made, "instances": dressing_instances, "used": dressings_used, "produced": dressings_produced}

func _make_dressings(whole: Dictionary, placed: PackedByteArray, rows: PackedInt32Array, first: int, end: int, key: Array, catalogue: MapCatalogue, for_fill: bool = false) -> void:
	LapSpy_room_fill.lap("room_fill:952")
	if first == end or not is_instance_valid(catalogue):
		LapSpy_room_fill.lap("room_fill:953")
		return
	LapSpy_room_fill.lap("room_fill:954")
	var kit: String = key[0]
	LapSpy_room_fill.lap("room_fill:955")
	var dial: Dictionary = key[2]
	LapSpy_room_fill.lap("room_fill:956")
	var slot: int = 1 + DressingStore.TREE_KITS.find(kit)
	LapSpy_room_fill.lap("room_fill:957")
	var by_room: Dictionary[int, Array] = {}
	LapSpy_room_fill.lap("room_fill:958")
	for group: Dictionary in TileStore.placements(placed, 0, placed.size(), store) if not placed.is_empty() else []:
		LapSpy_room_fill.lap("room_fill:959")
		var index: int = int(group["room"])
		LapSpy_room_fill.lap("room_fill:960")
		if not by_room.has(index):
			LapSpy_room_fill.lap("room_fill:961")
			by_room[index] = []
		LapSpy_room_fill.lap("room_fill:962")
		by_room[index].append(group)
	LapSpy_room_fill.lap("room_fill:963")
	var kinds: Array = (whole.get(TileStore.KEYS, [[], []]) as Array)[1]
	LapSpy_room_fill.lap("room_fill:964")
	var geometry: Dictionary = whole.get(TileStore.GEOMETRY, {})
	LapSpy_room_fill.lap("room_fill:965")
	var made: Dictionary[int, ReadyDressing] = {}
	LapSpy_room_fill.lap("room_fill:966")
	var instances: int = 0
	LapSpy_room_fill.lap("room_fill:967")
	for k: int in range(first, end):
		LapSpy_room_fill.lap("room_fill:968")
		var row: int = rows[k]
		LapSpy_room_fill.lap("room_fill:969")
		var index: int = store.room_index(row)
		LapSpy_room_fill.lap("room_fill:970")
		var id: String = str(store.room_rows.decode_u32(TileStore.ROOM_ROW * row))
		LapSpy_room_fill.lap("room_fill:971")
		var dialled: bool = DressingSite.dialled(catalogue, id, dial, catalogue.layout.realised(id), BakedRooms.word(catalogue, id, "floor_terrain"))
		LapSpy_room_fill.lap("room_fill:972")
		var ready: ReadyDressing = ReadyDressing.of(TileStore.room_record(geometry, index, slot), by_room.get(index, []), kinds, kit, dial, dialled, bool(key[4]))
		LapSpy_room_fill.lap("room_fill:973")
		if is_instance_valid(ready):
			LapSpy_room_fill.lap("room_fill:974")
			made[row] = ready
			LapSpy_room_fill.lap("room_fill:975")
			instances += ready.prepare_rows(kit, DressingStore.appearance_at(geometry, index) if for_fill else [])
	LapSpy_room_fill.lap("room_fill:976")
	_lock.lock()
	LapSpy_room_fill.lap("room_fill:977")
	if same_key(key):
		LapSpy_room_fill.lap("room_fill:978")
		for row: int in made:
			LapSpy_room_fill.lap("room_fill:979")
			if not _dressings.has(row):
				LapSpy_room_fill.lap("room_fill:980")
				_dressings[row] = made[row]
				LapSpy_room_fill.lap("room_fill:981")
				dressings_made += 1
		LapSpy_room_fill.lap("room_fill:982")
		dressing_instances += instances
	LapSpy_room_fill.lap("room_fill:983")
	_lock.unlock()

func _keep_light(at: int, whole: Dictionary) -> Dictionary:
	LapSpy_room_fill.lap("room_fill:986")
	var light: Dictionary = whole.duplicate()
	LapSpy_room_fill.lap("room_fill:987")
	var geometry: Dictionary = whole.get(TileStore.GEOMETRY, {})
	LapSpy_room_fill.lap("room_fill:988")
	light[TileStore.GEOMETRY] = {"records": geometry.get("records", {}), "batches": []}
	LapSpy_room_fill.lap("room_fill:989")
	_lock.lock()
	LapSpy_room_fill.lap("room_fill:990")
	if at >= _tiles.size():
		LapSpy_room_fill.lap("room_fill:991")
		_tiles.resize(at + 1)
	LapSpy_room_fill.lap("room_fill:992")
	if _tiles[at].is_empty():
		LapSpy_room_fill.lap("room_fill:993")
		_tiles[at] = light
	LapSpy_room_fill.lap("room_fill:994")
	light = _tiles[at]
	LapSpy_room_fill.lap("room_fill:995")
	_lock.unlock()
	LapSpy_room_fill.lap("room_fill:996")
	return light

func _waiting_sink(row: int) -> RoomSink:
	LapSpy_room_fill.lap("room_fill:999")
	var at: int = _tile_of(row)
	LapSpy_room_fill.lap("room_fill:1000")
	_lock.lock()
	LapSpy_room_fill.lap("room_fill:1001")
	var made: Variant = (_sinks[at] as Dictionary).get(row) if at < _sinks.size() and _sinks[at] is Dictionary else null
	LapSpy_room_fill.lap("room_fill:1002")
	_lock.unlock()
	LapSpy_room_fill.lap("room_fill:1003")
	if made is RoomSink:
		LapSpy_room_fill.lap("room_fill:1004")
		return made
	LapSpy_room_fill.lap("room_fill:1005")
	var whole: Dictionary = _whole_tile(at)
	LapSpy_room_fill.lap("room_fill:1006")
	_keep_light(at, whole)
	LapSpy_room_fill.lap("room_fill:1007")
	return RoomSink.from_tile(whole, store.room_index(row), store, "")

func _read_at(index: int) -> void:
	LapSpy_room_fill.lap("room_fill:1010")
	var at: int = _order[index]
	LapSpy_room_fill.lap("room_fill:1011")
	var deferred: bool = index >= prepared_tiles
	LapSpy_room_fill.lap("room_fill:1012")
	var whole: Dictionary = _whole_tile(at, deferred and not _deferred_tiles.is_empty())
	LapSpy_room_fill.lap("room_fill:1013")
	_keep_light(at, whole)
	LapSpy_room_fill.lap("room_fill:1014")
	if deferred:
		LapSpy_room_fill.lap("room_fill:1015")
		return
	LapSpy_room_fill.lap("room_fill:1016")
	var trees: int = _order.size() + index
	LapSpy_room_fill.lap("room_fill:1017")
	_make_dressings(whole, whole[PLACED], _grouped, _offsets[trees], _offsets[trees + 1], _fill_key, _catalogue.get_ref() as MapCatalogue, true)
	LapSpy_room_fill.lap("room_fill:1018")
	var first: int = _offsets[index]
	LapSpy_room_fill.lap("room_fill:1019")
	var end: int = _offsets[index + 1]
	LapSpy_room_fill.lap("room_fill:1020")
	if first == end:
		LapSpy_room_fill.lap("room_fill:1021")
		return
	LapSpy_room_fill.lap("room_fill:1022")
	var ranges: Dictionary[int, Vector2i] = {}
	LapSpy_room_fill.lap("room_fill:1023")
	if end - first > 1:
		LapSpy_room_fill.lap("room_fill:1024")
		ranges = RoomSink.batch_ranges(whole)
	LapSpy_room_fill.lap("room_fill:1025")
	var made: Dictionary[int, RoomSink] = {}
	LapSpy_room_fill.lap("room_fill:1026")
	for k: int in range(first, end):
		LapSpy_room_fill.lap("room_fill:1027")
		var row: int = _grouped[k]
		LapSpy_room_fill.lap("room_fill:1028")
		var source := RoomSink.from_tile(whole, store.room_index(row), store, "", ranges)
		LapSpy_room_fill.lap("room_fill:1029")
		for batch: Dictionary in source.of_part(RoomSink.GROUND):
			LapSpy_room_fill.lap("room_fill:1030")
			GroundProducer.complete(batch)
		LapSpy_room_fill.lap("room_fill:1031")
		made[row] = source
	LapSpy_room_fill.lap("room_fill:1032")
	_lock.lock()
	LapSpy_room_fill.lap("room_fill:1033")
	_sinks[at] = made
	LapSpy_room_fill.lap("room_fill:1034")
	_lock.unlock()
