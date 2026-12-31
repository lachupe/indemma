class_name SideFill
extends RefCounted

const IDLE: int = 0
const NAMING: int = 1
const LEARNING: int = 2
const POSING: int = 3
const MAKING: int = 4
const READY: int = 5
const MISSING: int = 6
const LEARN_USEC: int = 6000
const FIRST_WAVE: int = 16
const WAVE_MOST: int = 256
const AGAIN_MOST: int = 3
const PLANTED_KINDS: PackedStringArray = ["bush", "tree", "flowers"]
const GIVES_AT_MOST: float = 0.5

var chunks: SideChunks = null
var pieces: SidePieces = null
var posed: Dictionary[Vector4i, Dictionary] = {}
var stage: int = IDLE
var started_ms: int = -1
var took_ms: int = -1
var first_wave_ms: int = -1
var waves: int = 0
var stale_usec: int = 0
var stale_tiles: int = 0
var _keys: Array[Vector4i] = []
var _games: Array[Vector4i] = []
var _at: Dictionary[Vector4i, int] = {}
var _posed_again: Dictionary[int, int] = {}
var _facts_gen: int = 0
var _left: Array[int] = []
var _wave: Array[int] = []
var _wave_size: int = FIRST_WAVE
var _distances := PackedFloat64Array()
var _aim_frame: int = 0
var _aim_near := Vector2.ZERO
var _finished: Array[Vector4i] = []
var _decoded: Array = []
var _made: Array = []
var _stale: Array[bool] = []
var _facts: Dictionary = {}
var _dial: Dictionary = {}
var _looks: Dictionary = {}
var _leans: Dictionary = {}
var _task: int = -1
var _wave_needs: Dictionary[String, bool] = {}
var _to_learn: PackedStringArray = PackedStringArray()
var _to_make: Array[Callable] = []

func filling() -> bool:
	return stage == NAMING or stage == LEARNING or stage == POSING or stage == MAKING

func distance_bytes() -> int:
	return _distances.size() * 8

func ready() -> bool:
	return stage == READY

func aim(frame: int, near: Vector2) -> void:
	if near != _aim_near:
		_distances.clear()
	_aim_frame = frame
	_aim_near = near

func take_finished() -> Array[Vector4i]:
	var out: Array[Vector4i] = _finished
	_finished = []
	return out

func waiting_tiles() -> Array[Vector4i]:
	var out: Array[Vector4i] = []
	for at: int in _left:
		out.append(_games[at])
	for at: int in _wave:
		out.append(_games[at])
	return out

func start(file: String, table: SidePieces, near: Vector2, frame: int, dial: Dictionary, looks: Dictionary, leans: Dictionary, keep_posed: bool = false) -> void:
	reset(keep_posed)
	pieces = table
	chunks = SideChunks.new()
	if file.is_empty() or not FileAccess.file_exists(file) or not chunks.read(file):
		push_warning("SideFill: no side chunks at %s: nothing side-drawn until the bake writes %s" % [file, SideChunks.FILE])
		stage = MISSING
		return
	FrameBudget.probe_mark("chunks_read")
	_dial = dial
	_looks = looks
	_leans = leans
	_queue_tiles()
	FrameBudget.probe_mark("queue_tiles")
	aim(frame, near)
	FrameBudget.probe_mark("aim")
	started_ms = Time.get_ticks_msec()
	begin_wave()

func _queue_tiles() -> void:
	var first: Dictionary[String, int] = {}
	var frames := PackedInt32Array()
	frames.resize(chunks.frames.size())
	if pieces.frames == chunks.frames:
		for i: int in pieces.frames.size():
			frames[i] = first.get_or_add(pieces.frames[i], i)
	else:
		for i: int in pieces.frames.size():
			first.get_or_add(pieces.frames[i], i)
		for i: int in chunks.frames.size():
			frames[i] = first.get(chunks.frames[i], -1)
	for key: Vector4i in chunks.where.keys():
		if key.x < 0 or key.x >= frames.size():
			continue
		var game: int = frames[key.x]
		if game < 0:
			continue
		_left.append(_keys.size())
		_at[Vector4i(game, key.y, key.z, key.w)] = _keys.size()
		_keys.append(key)
		_games.append(Vector4i(game, key.y, key.z, key.w))

func _requeue(at: int) -> void:
	if not _distances.is_empty():
		_distances[at] = SideDraw.centre_of(_games[at]).distance_squared_to(_aim_near)
	_left.append(at)

func again(tile: Vector4i) -> void:
	var at: int = _at.get(tile, -1)
	if at < 0 or stage == IDLE or stage == MISSING or at in _wave or at in _left:
		return
	_requeue(at)
	if stage == READY:
		begin_wave()

func begin_wave() -> void:
	if _left.is_empty():
		_distances.clear()
		stage = READY
		if took_ms < 0:
			took_ms = Time.get_ticks_msec() - started_ms
		return
	_take_wave()
	_decoded.clear()
	_made.clear()
	_stale.clear()
	_decoded.resize(_wave.size())
	_made.resize(_wave.size())
	stage = NAMING
	_task = Workers.start_fan_out(_name_one, _wave.size(), "SideFill.name")

func _sort_tiles() -> void:
	var frame: int = _aim_frame
	if _distances.is_empty():
		_distances.resize(_games.size())
		for at: int in _left:
			_distances[at] = SideDraw.centre_of(_games[at]).distance_squared_to(_aim_near)
	_left.sort_custom(func(a: int, b: int) -> bool:
		var first: Vector4i = _games[a]
		var second: Vector4i = _games[b]
		if (first.x == frame) != (second.x == frame):
			return first.x == frame
		return _distances[a] < _distances[b])

func _take_wave() -> void:
	if _left.size() > 1:
		_sort_tiles()
	var size: int = mini(_wave_size, _left.size())
	_wave = _left.slice(0, size)
	_left = _left.slice(size)
	_wave_size = mini(_wave_size * 2, WAVE_MOST)

func step(draw: SideDraw, block: bool = false) -> bool:
	if stage == LEARNING:
		learn_some(draw, -1 if block else Time.get_ticks_usec() + LEARN_USEC)
		return false
	if stage == MAKING:
		var until: int = -1 if block else Time.get_ticks_usec() + LEARN_USEC
		if not make_some(until) or not draw.boxes_cut(until < 0) or not check_some(draw, until):
			return false
		finish_wave(draw)
		return true
	if not filling() or not (block or FanOut.finished(_task)):
		return false
	FanOut.wait(_task)
	_task = -1
	if stage == NAMING:
		_wave_needs.clear()
		for decoded: Dictionary in _decoded:
			for fact: String in decoded.get("needs", PackedStringArray()) as PackedStringArray:
				_wave_needs[fact] = true
		_to_learn = PackedStringArray(_wave_needs.keys())
		_facts_gen = draw.facts_gen
		stage = LEARNING
		return false
	for at: int in _wave.size():
		_to_make.append_array(draw.makes_of(_made[at]))
	_to_make.reverse()
	stage = MAKING
	return false

func check_some(draw: SideDraw, until: int) -> bool:
	while _stale.size() < _wave.size():
		var began: int = Time.get_ticks_usec()
		_stale.append(draw.facts_stale(_made[_stale.size()]))
		var now: int = Time.get_ticks_usec()
		stale_usec += now - began
		stale_tiles += 1
		if until >= 0 and now >= until:
			break
	return _stale.size() >= _wave.size()

func finish_wave(draw: SideDraw) -> void:
	for at: int in _wave.size():
		var tile: Vector4i = _games[_wave[at]]
		var tries: int = int(_posed_again.get(_wave[at], 0))
		_posed_again.erase(_wave[at])
		if _stale[at]:
			if tries < AGAIN_MOST:
				_posed_again[_wave[at]] = tries + 1
				_requeue(_wave[at])
				continue
			if draw.built.has(tile):
				continue
			_made[at]["gen"] = draw.facts_gen
		posed[tile] = _made[at]
		_finished.append(tile)
	_wave.clear()
	_decoded.clear()
	_made.clear()
	_stale.clear()
	waves += 1
	if first_wave_ms < 0:
		first_wave_ms = Time.get_ticks_msec() - started_ms
	begin_wave()

func make_some(until: int) -> bool:
	while not _to_make.is_empty():
		_to_make.pop_back().call()
		if until >= 0 and Time.get_ticks_usec() >= until:
			return _to_make.is_empty()
	return true

func learn_some(draw: SideDraw, until: int) -> void:
	while not _to_learn.is_empty():
		draw.learn(PackedStringArray([_to_learn[_to_learn.size() - 1]]))
		_to_learn.resize(_to_learn.size() - 1)
		if until >= 0 and Time.get_ticks_usec() >= until:
			return
	_facts = draw.shared_facts()
	if _facts_gen != draw.facts_gen:
		_facts_gen = draw.facts_gen
		for fact: String in _wave_needs:
			if not _facts.has(fact):
				_to_learn.append(fact)
		if not _to_learn.is_empty():
			return
	stage = POSING
	_task = Workers.start_fan_out(_pose_one, _wave.size(), "SideFill.pose")

func fill_now(draw: SideDraw) -> void:
	while filling():
		step(draw, true)

func reset(keep_posed: bool = false) -> void:
	if _task >= 0:
		FanOut.wait(_task)
	_task = -1
	stage = IDLE
	_wave_needs.clear()
	_to_learn.clear()
	_to_make.clear()
	if not keep_posed:
		posed.clear()
		_finished.clear()
	_keys.clear()
	_games.clear()
	_distances.clear()
	_at.clear()
	_posed_again.clear()
	_left.clear()
	_wave.clear()
	_wave_size = FIRST_WAVE
	_decoded.clear()
	_made.clear()
	_stale.clear()
	chunks = null
	took_ms = -1
	first_wave_ms = -1
	waves = 0

static func tree_for(looks: Dictionary, conifers: Dictionary[int, String], edge: int, slot: int, pick: int) -> String:
	var kind := SideDraw.TREES[slot % SideDraw.TREES.size()]
	if conifers.has(edge) and kind.begins_with("tree_pine"):
		return conifers[edge]
	return NatureKit.trial_swap(looks, kind, pick)

static func planted_spots(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var found: Dictionary = {}
	if catalogue == null or overlay == null:
		return found
	var rooms: Dictionary = TypedRead.dict(overlay.data, "rooms")
	for id: String in rooms:
		if not rooms[id] is Dictionary or not (rooms[id] as Dictionary).has("hand") or not catalogue.room_table.has(id):
			continue
		var centre: Vector2 = catalogue.layout.centre_of(id) * Grid.SIZE
		var spots: PackedVector3Array = planted_at(TypedRead.arr(rooms[id], "hand"), centre)
		if not spots.is_empty():
			found[id] = {"centre": centre, "half": catalogue.layout.dims_of(id) * Grid.SIZE * 0.5, "spots": spots}
	return found

static func planted_at(items: Array, centre: Vector2) -> PackedVector3Array:
	var spots := PackedVector3Array()
	for value: Variant in items:
		var item: Dictionary = MapOverlay.entry_of(value)
		var kind: String = PropNames.kind_of(str(item.get("prop", "")))
		if not PropAnchor.exact(item) or str(item["anchor"]) != "floor" or not kind in PLANTED_KINDS:
			continue
		var at: Array = item["at"]
		spots.append(Vector3(centre.x + float(at[0]), centre.y + float(at[1]), float(PropNames.kind_row(kind)["footprint"])))
	return spots

static func give_way(decoded: Dictionary, tile: Vector4i, planted: Dictionary) -> Dictionary[int, Dictionary]:
	var read: Dictionary[int, Dictionary] = {}
	if planted.is_empty():
		return read
	var names: PackedStringArray = decoded["names"]
	var edges: PackedStringArray = decoded["edges"]
	var rows: PackedByteArray = decoded["rows"]
	var faces: Array = []
	var touched: bool = false
	for key: String in edges:
		var held: Array = []
		for face: Array in SidePieces.sides_of(key):
			if planted.has(str(face[0])) and int(face[1]) >= 0 and Vector2(Grid.OFFSETS[face[1]].x, Grid.OFFSETS[face[1]].y) != Vector2.ZERO:
				held.append(face)
		faces.append(held)
		touched = touched or not held.is_empty()
	if not touched:
		return read
	var origin := Vector2(tile.z, tile.w) * SidePieces.TILE
	for n: int in int(decoded["count"]):
		var start: int = n * SideChunks.ROW_SIZE
		var held: Array = faces[rows.decode_u16(start + 4)]
		if held.is_empty():
			continue
		var row: Dictionary = SideChunks.row(rows, n)
		read[n] = row
		if int(row["flags"]) & SideChunks.TREE_ROW or not names[int(row["mesh"])] in SideDraw.LEAFY:
			continue
		var local: Vector3 = row["position"]
		var at := Vector2(origin.x + local.x, origin.y - local.z)
		var full: float = float(row["w"]) * 0.5
		var half: float = full
		var moved := Vector2.ZERO
		for face: Array in held:
			var room: Dictionary = planted[str(face[0])]
			var out := Vector2(Grid.OFFSETS[face[1]].x, Grid.OFFSETS[face[1]].y)
			var line: float = (room["centre"] as Vector2).dot(out) + (room["half"] as Vector2).dot(out.abs())
			for spot: Vector3 in room["spots"] as PackedVector3Array:
				var from: Vector2 = at + moved - Vector2(spot.x, spot.y)
				var allowed: float = line - Vector2(spot.x, spot.y).dot(out) - spot.z
				var deep: float = line - (at + moved).dot(out)
				if from.length() >= spot.z + half or deep + half <= allowed:
					continue
				half = clampf(allowed, minf(full * GIVES_AT_MOST, half), half)
				moved += out * maxf(deep - maxf(allowed - half, 0.0), 0.0)
		if moved == Vector2.ZERO and half == full:
			continue
		rows.encode_float(start + 8, local.x + moved.x)
		rows.encode_float(start + 16, local.z - moved.y)
		rows.encode_u16(start + 24, roundi(half * 200.0))
		rows.encode_u16(start + 26, roundi(float(row["h"]) * half / full * 100.0))
		row["w"] = rows.decode_u16(start + 24) / 100.0
	decoded["rows"] = rows
	return read

func _name_one(at: int) -> void:
	var decoded: Dictionary = SideChunks.decode(chunks.blob(_keys[_wave[at]]))
	if decoded.is_empty():
		_decoded[at] = {}
		return
	var names: PackedStringArray = decoded["names"]
	var game_edges := PackedInt32Array()
	var regions := PackedStringArray()
	var by_edge: PackedStringArray = _leans.get("regions", PackedStringArray())
	for key: String in decoded["edges"] as PackedStringArray:
		var game_edge: int = pieces.edge_index.get(key, -1)
		game_edges.append(game_edge)
		regions.append(SideDraw.region_in(by_edge, game_edge))
	decoded["regions"] = regions
	decoded["tints"] = _leans.get("tints", {})
	var gave := give_way(decoded, _games[_wave[at]], _leans.get("planted", {}))
	var rows: PackedByteArray = decoded["rows"]
	var conifers: Dictionary[int, String] = _leans["conifers"]
	var drawn := PackedStringArray()
	var needs: Dictionary[String, bool] = {}
	for n: int in int(decoded["count"]):
		var row: Dictionary = gave[n] if gave.has(n) else SideChunks.row(rows, n)
		var mesh_name: String = names[int(row["mesh"])]
		var flags: int = row["flags"]
		if flags & SideChunks.TREE_ROW:
			var edge: int = row["edge"]
			var tree := tree_for(_looks, conifers, game_edges[edge], int(row["tree"]), int(row["pick"]))
			drawn.append(tree)
			needs[SideDraw.FACT_TREE + tree] = true
			needs[tree] = true
			continue
		var name: String = SideDraw.drawn_of(mesh_name, int(row["pick"]), float(row["w"]))
		drawn.append(name)
		needs[name] = true
	decoded["game_edges"] = game_edges
	decoded["drawn"] = drawn
	decoded["needs"] = PackedStringArray(needs.keys())
	_decoded[at] = decoded

func _pose_one(at: int) -> void:
	var decoded: Dictionary = _decoded[at]
	if decoded.is_empty():
		_made[at] = SideDraw.EMPTY_POSED
		return
	var made: Dictionary = SideDraw.pose_chunk(decoded, pieces, _facts, _dial)
	made["gen"] = _facts_gen
	_made[at] = made
