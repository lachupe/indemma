class_name KitWarmer
extends RefCounted

var enabled: bool = KitLoad.threaded()

const IN_FLIGHT_MOST: int = 6
const BACKGROUND: int = 2
const LOOK_AHEAD: int = 32
const ROOMS_MOST: int = 6000
const SHELL_STEP_USEC: int = 1000

var _rooms_queue: Array[String] = []
var _queue: Array[String] = []
var _queued: Dictionary[String, bool] = {}
var _room_paths: Dictionary[String, PackedStringArray] = {}
var _catalogue: MapCatalogue = null
var _overlay: MapOverlay = null
var _last_rooms: Array[String] = []
var _last_spaces: Array[StringName] = []
var _kit_warmed: bool = false
var _nature: Array = []
var _town: Array = []
var _sweep_started: bool = false
var _hot: Array = []
var _revision: int = -1
var _route: Array[String] = []
var _room_at: int = 0
var _file_at: int = 0
var route_reads: int = 0
var hot_reads: int = 0
var _kind_pieces: Dictionary[String, Array] = {}
var space_files: Dictionary[StringName, PackedStringArray] = {}
var shell_drafts: Dictionary[StringName, HouseDraft] = {}
var portal_drafts: Dictionary[StringName, HouseDraft] = {}
var outside_drafts: Dictionary[StringName, OutsideDraft] = {}
var split_tasks: Dictionary[StringName, int] = {}
var _splits: Dictionary[StringName, Array] = {}
var gems_left: Array[String] = []

var requested: int = 0
var scanned: int = 0
var scan_usec: int = 0
var _built: Dictionary[String, bool] = {}
var _scan_usec_of: Dictionary[String, int] = {}
var items_usec: int = 0
var poll_usec: int = 0

func follow(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if not enabled:
		return
	if is_same(catalogue, _catalogue) and is_same(overlay, _overlay) and _room_paths.size() < ROOMS_MOST:
		return
	if not is_same(catalogue, _catalogue) or not is_same(overlay, _overlay):
		_prioritize({}, true)
		keep_fronts({})
	_catalogue = catalogue
	_overlay = overlay
	gems_left = HouseKitCrown.warm_gems(_catalogue.gem_drafts, HouseKitCrown.gem_ids(), Time.get_ticks_usec())
	_route.clear()
	_room_at = 0
	_file_at = 0
	_room_paths.clear()
	_last_rooms.clear()
	_last_spaces.clear()
	space_files.clear()
	_kind_pieces.clear()
	_scan_usec_of.clear()
	_built.clear()

func warm_kit(until: int = -1) -> void:
	if not enabled or _kit_warmed:
		return
	if not _sweep_started:
		_sweep_started = true
		_nature = NatureKit.PIECES.keys()
		if TownKit.available():
			_town = TownKit.PIECES.keys()
	while not _nature.is_empty() and (until < 0 or Time.get_ticks_usec() < until):
		var piece: String = _nature.pop_front()
		want_piece(piece)
	while not _town.is_empty() and (until < 0 or Time.get_ticks_usec() < until):
		var piece: String = _town.pop_front()
		want(TownKit.path_of(piece))
	_kit_warmed = _nature.is_empty() and _town.is_empty()
	if _kit_warmed:
		_revision = -1

func waiting(nearby: bool, predict: bool) -> bool:
	if not enabled:
		return false
	var flight: int = KitLoad.in_flight()
	if nearby or not _rooms_queue.is_empty():
		return flight < IN_FLIGHT_MOST
	return predict and flight < BACKGROUND and (not _kit_warmed or not _queue.is_empty() or _room_at < _route.size())

func want_piece(piece: String) -> void:
	if piece.is_empty() or NatureMeshes.cached(piece):
		return
	want(NatureMeshes.model_path(piece))

func want(path: String, of_room: bool = false) -> void:
	if path.is_empty():
		return
	if KitLoad.requested(path):
		if of_room:
			KitLoad.hurry(path)
		return
	if _queued.has(path):
		if of_room and not _queued[path]:
			_queue.erase(path)
			_rooms_queue.append(path)
			_queued[path] = true
		return
	(_rooms_queue if of_room else _queue).append(path)
	_queued[path] = of_room

func arrive(ids: Array[String]) -> void:
	if not enabled or _catalogue == null or _overlay == null:
		return
	_last_rooms.clear()
	_last_spaces.clear()
	_order([], ids, -1)
	poll(-1, 0)

func _predicted(until: int) -> String:
	while _room_at < _route.size() and (until < 0 or Time.get_ticks_usec() < until):
		var id: String = _route[_room_at]
		if not _room_paths.has(id):
			_room_paths[id] = room_files(id)
			continue
		var paths: PackedStringArray = _room_paths[id]
		if _file_at < paths.size():
			_file_at += 1
			return paths[_file_at - 1]
		_room_at += 1
		_file_at = 0
	return ""

func poll(until: int = -1, background_limit: int = IN_FLIGHT_MOST, route: Array[String] = []) -> void:
	if not enabled or KitLoad.reader.closed():
		return
	var poll_at: int = Time.get_ticks_usec()
	if _route != route:
		_route = route.duplicate()
		_room_at = 0
		_file_at = 0
	while KitLoad.in_flight() < IN_FLIGHT_MOST:
		if until >= 0 and Time.get_ticks_usec() >= until:
			break
		var path: String
		var hot: bool = false
		if not _rooms_queue.is_empty():
			path = _rooms_queue.pop_front()
		else:
			if KitLoad.in_flight() >= background_limit:
				break
			path = _predicted(until)
			if not path.is_empty():
				if _queued.erase(path):
					_queue.erase(path)
				if KitLoad.ask(path):
					requested += 1
					route_reads += 1
				continue
			if _queue.is_empty() or (until >= 0 and Time.get_ticks_usec() >= until):
				break
			if _revision != KitLoad.history().revision:
				_revision = KitLoad.history().revision
				_hot = KitLoad.history().ranked()
			while not _hot.is_empty():
				var candidate: String = _hot.pop_front()
				if _queued.has(candidate) and not _queued[candidate]:
					path = candidate
					_queue.erase(candidate)
					hot = true
					break
			if not hot:
				path = _queue.pop_front()
		_queued.erase(path)
		if KitLoad.ask(path):
			requested += 1
			hot_reads += int(hot)
	if _catalogue != null and not gems_left.is_empty():
		gems_left = HouseKitCrown.warm_gems(_catalogue.gem_drafts, gems_left, Time.get_ticks_usec() + SHELL_STEP_USEC)
	poll_usec += Time.get_ticks_usec() - poll_at

func scan(spaces: Array[StringName], ids: Array[String], until: int) -> void:
	if not enabled or _catalogue == null or _overlay == null:
		return
	if spaces == _last_spaces and ids == _last_rooms:
		return
	if _order(spaces, ids, until):
		_last_spaces = spaces.duplicate()
		_last_rooms = ids.duplicate()

func _order(spaces: Array[StringName], ids: Array[String], until: int) -> bool:
	if until >= 0 and Time.get_ticks_usec() >= until:
		return false
	var ordered: Dictionary[String, bool] = {}
	for space: StringName in spaces:
		if not space_files.has(space) and until >= 0 and Time.get_ticks_usec() >= until:
			return _prioritize(ordered, false)
		for path: String in files_of(space):
			ordered[path] = true
	for id: String in ids:
		if not _room_paths.has(id):
			if until >= 0 and Time.get_ticks_usec() >= until:
				return _prioritize(ordered, false)
			_room_paths[id] = room_files(id)
		for path: String in _room_paths[id]:
			ordered[path] = true
	return _prioritize(ordered, true)

func _prioritize(ordered: Dictionary[String, bool], complete: bool) -> bool:
	if not complete:
		_last_spaces.clear()
		_last_rooms.clear()
		for path: String in _rooms_queue:
			ordered[path] = true
	for path: String in _rooms_queue:
		_queued.erase(path)
		if not ordered.has(path) and not _kit_warmed:
			want(path)
	_rooms_queue.clear()
	for path: String in ordered:
		want(path, true)
	return complete

func room_files(id: String) -> PackedStringArray:
	scanned += 1
	var started: int = Time.get_ticks_usec()
	var paths := PackedStringArray()
	if not _catalogue.room_table.has(id):
		return paths
	var pieces: Dictionary[String, bool] = {}
	var patch: Dictionary = _overlay.resolve(_catalogue, id)
	var items: Array[Dictionary] = _overlay.collect_items(_catalogue, id, patch, false)
	gather(patch.get("accents", []), pieces, 0)
	items_usec += Time.get_ticks_usec() - started
	for item: Dictionary in items:
		var name: String = str(item.get("prop", ""))
		var kind: String = PropNames.kind_of(name)
		if not _kind_pieces.has(kind):
			var of_kind: Dictionary[String, bool] = {}
			gather(PropNames.kind_row(kind), of_kind, 0)
			_kind_pieces[kind] = of_kind.keys()
		for piece: String in _kind_pieces[kind]:
			pieces[piece] = true
	for piece: String in pieces:
		if not NatureKit.has(piece):
			continue
		var path: String = NatureMeshes.model_path(piece)
		if not path.is_empty():
			paths.append(path)
	scan_usec += Time.get_ticks_usec() - started
	_scan_usec_of[id] = Time.get_ticks_usec() - started
	return paths

func files_of(space: StringName) -> PackedStringArray:
	if not space_files.has(space):
		space_files[space] = LocalSpaceRoot.model_files(_catalogue, space) if _catalogue != null else PackedStringArray()
	return space_files[space]

func space_read(space: StringName) -> bool:
	if not enabled:
		return true
	var read: bool = true
	for path: String in files_of(space):
		if not KitLoad.has(path):
			want(path, true)
			read = false
	return shell_ready(space) and read

func shell_ready(space: StringName) -> bool:
	if not enabled or _catalogue == null:
		return true
	var until: int = Time.get_ticks_usec() + SHELL_STEP_USEC
	var outside: bool = outside_ready(space, until)
	return shell_step(space, until) and outside

func outside_ready(key: StringName, until: int) -> bool:
	var space: StringName = key if LocalSpaces.side_door_room(key).is_empty() else StringName(str(key).get_slice("|", 0))
	if not outside_drafts.has(space):
		var record: Dictionary = _catalogue.layout.space(space)
		if str(record.get("display", "")) != "portal":
			return true
		var row: Dictionary = CampOutside.row_of(record)
		var quiet: bool = row.is_empty() and LocalSpaceRoot.stands_quiet_house(_catalogue, space)
		if row.is_empty() and not quiet:
			return split_ready(space, record)
		outside_drafts[space] = OutsideDraft.of_quiet_house(str(space)) if quiet else OutsideDraft.new(str(space), row)
	return outside_drafts[space].step(until)

func split_ready(space: StringName, record: Dictionary) -> bool:
	if split_tasks.has(space):
		var task: int = split_tasks[space]
		if task < 0:
			return true
		if not Workers.is_done(task):
			return false
		Workers.wait_and_forget(task)
		adopt_split(space)
		return true
	var path: String = str(record.get("model", ""))
	if str(record.get("icon", "")) != "village" or not path.ends_with(".glb") or not KitLoad.has(path):
		return true
	var found: Array[Array] = PortalIcon.model_parts(path)
	split_tasks[space] = -1
	if found.size() != 1 or (found[0][0] as Mesh).has_meta(SettlementHouses.SPLIT):
		return true
	var mesh: Mesh = found[0][0]
	var pose: Transform3D = found[0][1]
	var made: Array = [mesh]
	_splits[space] = made
	var read: Array[Dictionary] = SettlementHouses.read_of(mesh)
	var job: Callable = func() -> void: made.append(SettlementHouses.split(read, pose))
	if DisplayServer.get_name() == "headless":
		job.call()
		adopt_split(space)
		return true
	split_tasks[space] = Workers.start(job, null, true, "Village split")
	return false

func adopt_split(space: StringName) -> void:
	var made: Array = _splits[space]
	(made[0] as Mesh).set_meta(SettlementHouses.SPLIT, made[1])
	_splits.erase(space)
	split_tasks[space] = -1

func outside_houses(space: StringName) -> Array[OutsideHouse]:
	var none: Array[OutsideHouse] = []
	return outside_drafts[space].houses if outside_drafts.has(space) else none

func shell_step(space: StringName, until: int) -> bool:
	if not shell_drafts.has(space):
		var path: String = LocalSpaceRoot.shell_plan(_catalogue, space)
		if path.is_empty():
			return portal_step(space, until)
		shell_drafts[space] = HouseDraft.of_shell(path, str(space))
	return shell_drafts[space].step(until)

func portal_step(space: StringName, until: int) -> bool:
	if not portal_drafts.has(space):
		portal_drafts[space] = LocalSpaceRoot.front_draft(_catalogue, _overlay, space)
	var draft: HouseDraft = portal_drafts[space]
	return draft == null or draft.step(until)

func keep_fronts(awaited: Dictionary[StringName, bool]) -> void:
	for space: StringName in portal_drafts.keys():
		if awaited.has(space):
			continue
		if portal_drafts[space] != null:
			portal_drafts[space].let_go()
		portal_drafts.erase(space)

func drop_shells() -> void:
	for draft: HouseDraft in shell_drafts.values():
		if draft.task >= 0:
			draft.finish_task()
	shell_drafts.clear()
	keep_fronts({})
	for outside: OutsideDraft in outside_drafts.values():
		outside.let_go()
	outside_drafts.clear()
	for task: int in split_tasks.values():
		Workers.let_go(task)
	split_tasks.clear()
	_splits.clear()

static func gather(value: Variant, into: Dictionary[String, bool], depth: int) -> void:
	if depth > 6:
		return
	if value is String or value is StringName:
		if NatureKit.has(str(value)):
			into[str(value)] = true
	elif value is Dictionary:
		for each: Variant in (value as Dictionary).values():
			gather(each, into, depth + 1)
	elif value is Array:
		for each: Variant in value as Array:
			gather(each, into, depth + 1)

func note_built(id: String) -> void:
	if enabled:
		_built[id] = true

func busy() -> int:
	return KitLoad.in_flight() + _rooms_queue.size() + _queue.size()

func counters() -> Dictionary:
	var load_counts: Dictionary = KitLoad.counts()
	return {"requested": requested, "flight": KitLoad.in_flight(), "queued": _rooms_queue.size() + _queue.size(),
		"failed": int(load_counts["failed"]), "stand_ins": int(load_counts["stand_ins"]), "pending": int(load_counts["pending"]),
		"scanned": scanned, "scan_ms": scan_usec / 1000, "items_ms": items_usec / 1000, "built": _built.size(),
		"scanned_built": scanned_built(), "unbuilt_ms": unbuilt_usec() / 1000, "poll_ms": poll_usec / 1000}

func scanned_built() -> int:
	var count: int = 0
	for id: String in _scan_usec_of:
		count += int(_built.has(id))
	return count

func unbuilt_usec() -> int:
	var total: int = 0
	for id: String in _scan_usec_of:
		if not _built.has(id):
			total += _scan_usec_of[id]
	return total
