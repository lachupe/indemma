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

var chunks: SideChunks = null
var pieces: SidePieces = null
var posed: Dictionary[Vector4i, Dictionary] = {}
var stage: int = IDLE
var started_ms: int = -1
var took_ms: int = -1
var _keys: Array[Vector4i] = []
var _games: Array[Vector4i] = []
var _decoded: Array = []
var _made: Array = []
var _files: Dictionary = {}
var _facts: Dictionary = {}
var _dial: Dictionary = {}
var _looks: Dictionary = {}
var _task: int = -1
var _to_learn: PackedStringArray = PackedStringArray()
var _to_make: Array[Callable] = []

func filling() -> bool:
	return stage == NAMING or stage == LEARNING or stage == POSING or stage == MAKING

func ready() -> bool:
	return stage == READY

func start(file: String, table: SidePieces, near: Vector2, frame: int, files: Dictionary, dial: Dictionary, looks: Dictionary) -> void:
	reset()
	pieces = table
	chunks = SideChunks.new()
	if file.is_empty() or not FileAccess.file_exists(file) or not chunks.read(file):
		push_warning("SideFill: no side chunks at %s: nothing side-drawn until the bake writes %s" % [file, SideChunks.FILE])
		stage = MISSING
		return
	_files = files
	_dial = dial
	_looks = looks
	for key: Vector4i in chunks.where.keys():
		var game: int = table.frames.find(chunks.frames[key.x]) if key.x < chunks.frames.size() else -1
		if game < 0:
			continue
		_keys.append(key)
		_games.append(Vector4i(game, key.y, key.z, key.w))
	var order: Array = range(_keys.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var first: Vector4i = _games[a]
		var second: Vector4i = _games[b]
		if (first.x == frame) != (second.x == frame):
			return first.x == frame
		return SideDraw.centre_of(first).distance_squared_to(near) < SideDraw.centre_of(second).distance_squared_to(near))
	_keys.assign(order.map(func(at: int) -> Vector4i: return _keys[at]))
	_games.assign(order.map(func(at: int) -> Vector4i: return _games[at]))
	_decoded.resize(_keys.size())
	_made.resize(_keys.size())
	started_ms = Time.get_ticks_msec()
	stage = NAMING
	_task = FanOut.start(_name_one, _keys.size(), "SideFill.name")

func step(draw: SideDraw, block: bool = false) -> bool:
	if stage == LEARNING:
		learn_some(draw, -1 if block else Time.get_ticks_usec() + LEARN_USEC)
		return false
	if stage == MAKING:
		return make_some(-1 if block else Time.get_ticks_usec() + LEARN_USEC)
	if not filling() or not (block or FanOut.finished(_task)):
		return false
	FanOut.wait(_task)
	_task = -1
	if stage == NAMING:
		var wanted: Dictionary[String, bool] = {}
		for decoded: Dictionary in _decoded:
			for fact: String in decoded.get("needs", PackedStringArray()) as PackedStringArray:
				wanted[fact] = true
		_to_learn = PackedStringArray(wanted.keys())
		stage = LEARNING
		return false
	for at: int in _keys.size():
		posed[_games[at]] = _made[at]
		_to_make.append_array(draw.makes_of(_made[at]))
	_to_make.reverse()
	_decoded.clear()
	_made.clear()
	stage = MAKING
	return false

func make_some(until: int) -> bool:
	while not _to_make.is_empty():
		_to_make.pop_back().call()
		if until >= 0 and Time.get_ticks_usec() >= until:
			return false
	stage = READY
	took_ms = Time.get_ticks_msec() - started_ms
	return true

func learn_some(draw: SideDraw, until: int) -> void:
	while not _to_learn.is_empty():
		draw.learn(PackedStringArray([_to_learn[_to_learn.size() - 1]]))
		_to_learn.resize(_to_learn.size() - 1)
		if until >= 0 and Time.get_ticks_usec() >= until:
			return
	_facts = draw.shared_facts()
	stage = POSING
	_task = FanOut.start(_pose_one, _keys.size(), "SideFill.pose")

func fill_now(draw: SideDraw) -> void:
	while filling():
		step(draw, true)

func reset() -> void:
	if _task >= 0:
		FanOut.wait(_task)
	_task = -1
	stage = IDLE
	_to_learn.clear()
	_to_make.clear()
	posed.clear()
	_keys.clear()
	_games.clear()
	_decoded.clear()
	_made.clear()
	chunks = null
	took_ms = -1

func _name_one(at: int) -> void:
	var decoded: Dictionary = SideChunks.decode(chunks.blob(_keys[at]))
	if decoded.is_empty():
		_decoded[at] = {}
		return
	var names: PackedStringArray = decoded["names"]
	var game_edges := PackedInt32Array()
	for key: String in decoded["edges"] as PackedStringArray:
		game_edges.append(pieces.edge_index.get(key, -1))
	var rows: PackedByteArray = decoded["rows"]
	var drawn := PackedStringArray()
	var needs: Dictionary[String, bool] = {}
	for n: int in int(decoded["count"]):
		var row: Dictionary = SideChunks.row(rows, n)
		var mesh_name: String = names[int(row["mesh"])]
		var flags: int = row["flags"]
		if flags & SideChunks.TREE_ROW:
			var tree: String = NatureKit.trial_swap(_looks, SideDraw.TREES[int(row["tree"]) % SideDraw.TREES.size()], int(row["pick"]))
			drawn.append(tree)
			needs[SideDraw.FACT_TREE + tree] = true
			needs[tree] = true
			continue
		var pick: int = SideDraw.linear_pick(game_edges[int(row["edge"])]) if flags & SideChunks.LINEAR_ROW else int(row["pick"])
		var name: String = SideDraw.variant_at(mesh_name, pick, bool(flags & SideChunks.CLOSES), _files.get(mesh_name, SideDraw.NO_FILE))
		drawn.append(name)
		needs[name] = true
	decoded["game_edges"] = game_edges
	decoded["drawn"] = drawn
	decoded["needs"] = PackedStringArray(needs.keys())
	_decoded[at] = decoded

func _pose_one(at: int) -> void:
	var decoded: Dictionary = _decoded[at]
	_made[at] = SideDraw.pose_chunk(decoded, pieces, _facts, _files, _dial) if not decoded.is_empty() else SideDraw.EMPTY_POSED
