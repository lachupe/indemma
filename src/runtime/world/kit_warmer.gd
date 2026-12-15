class_name KitWarmer
extends RefCounted

var enabled: bool = KitLoad.threaded()

const IN_FLIGHT_MOST: int = 6
const LOOK_AHEAD: int = 32
const ROOMS_MOST: int = 6000

var _rooms_queue: Array[String] = []
var _queue: Array[String] = []
var _queued: Dictionary[String, bool] = {}
var _room_paths: Dictionary[String, PackedStringArray] = {}
var _catalogue: MapCatalogue = null
var _overlay: MapOverlay = null
var _last_rooms: Array[String] = []
var _last_spaces: Array[StringName] = []
var _kit_warmed: bool = false
var _kind_pieces: Dictionary[String, Array] = {}
var space_files: Dictionary[StringName, PackedStringArray] = {}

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
	_catalogue = catalogue
	_overlay = overlay
	_room_paths.clear()
	_last_rooms.clear()
	_last_spaces.clear()
	space_files.clear()
	_kind_pieces.clear()
	_scan_usec_of.clear()
	_built.clear()

func warm_kit() -> void:
	if not enabled or _kit_warmed:
		return
	_kit_warmed = true
	for piece: String in NatureKit.PIECES:
		want_piece(piece)
	if TownKit.available():
		for piece: String in TownKit.PIECES:
			want(TownKit.path_of(piece))

func want_piece(piece: String) -> void:
	if piece.is_empty() or NatureMeshes.cached(piece):
		return
	want(NatureKit.path_of(piece))

func want(path: String, of_room: bool = false) -> void:
	if path.is_empty() or KitLoad.requested(path):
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
	poll()

func poll(until: int = -1) -> void:
	if not enabled:
		return
	var poll_at: int = Time.get_ticks_usec()
	while KitLoad.in_flight() < IN_FLIGHT_MOST and not (_rooms_queue.is_empty() and _queue.is_empty()):
		if until >= 0 and Time.get_ticks_usec() >= until:
			break
		var path: String = _rooms_queue.pop_front() if not _rooms_queue.is_empty() else _queue.pop_front()
		_queued.erase(path)
		if KitLoad.ask(path):
			requested += 1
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
		if not ordered.has(path):
			want(path)
	_rooms_queue.clear()
	for path: String in ordered:
		want(path, true)
	return complete

func room_files(id: String) -> PackedStringArray:
	scanned += 1
	var started: int = Time.get_ticks_usec()
	var paths := PackedStringArray()
	if not _catalogue.rooms.has(id):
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
			var spec: Variant = PropNames.kinds().get(kind, {})
			if spec is Dictionary:
				gather(spec, of_kind, 0)
			_kind_pieces[kind] = of_kind.keys()
		for piece: String in _kind_pieces[kind]:
			pieces[piece] = true
	for piece: String in pieces:
		if not NatureKit.has(piece):
			continue
		var path: String = NatureKit.path_of(piece)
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
	return read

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
