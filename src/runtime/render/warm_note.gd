class_name WarmNote
extends RefCounted

const SAVES_PROVING: int = 2

var path: String = ""
var sealed: PackedStringArray = []
var _open: Array[PackedStringArray] = []
var _saves: Array[int] = []
var _seen: Array = [-1, 0]


static func path_of(stamp: String) -> String:
	return "" if stamp.is_empty() else stamp.get_basename() + "_note.json"


static func read(from: String) -> Dictionary:
	return {} if from.is_empty() else TypedRead.dict_of(IoQueue.read_json(from))


func add(ids: PackedStringArray, fields: Dictionary, file: String, count: Callable) -> void:
	_later(func() -> void:
		_look(file)
		_open.append(ids)
		_saves.append(0)
		_write(fields, count))


func seal(fields: Dictionary, bytes: int, count: Callable) -> void:
	_later(func() -> void:
		_seen = [bytes, 0]
		_take(_open.size())
		if not sealed.is_empty():
			_write(fields, count))


func drop() -> void:
	if path.is_empty():
		return
	_later(func() -> void:
		sealed.clear()
		_open.clear()
		_saves.clear()
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path))


func _later(work: Callable) -> void:
	IoQueue.in_order(work, path)
	IoQueue.hurry_shared()


func _look(file: String) -> void:
	var state: Array = PipelineCacheSeal.state_of(file)
	if state == _seen or int(state[0]) <= 0 or PipelineCacheSeal.cut_off(file):
		return
	_seen = state
	var proven: int = 0
	for index: int in range(_saves.size()):
		_saves[index] += 1
		if _saves[index] >= SAVES_PROVING:
			proven += 1
	_take(proven)


func _take(count: int) -> void:
	for index: int in range(count):
		sealed.append_array(_open[index])
	_open.assign(_open.slice(count))
	_saves.assign(_saves.slice(count))


func _write(fields: Dictionary, count: Callable) -> void:
	var note: Dictionary = fields.duplicate()
	var waiting: PackedStringArray = []
	for ids: PackedStringArray in _open:
		waiting.append_array(ids)
	note["shader_cache_files"] = int(count.call())
	note["pipeline_cache"] = "present" if int(_seen[0]) > 0 else "missing"
	note["pipeline_cache_bytes"] = int(_seen[0])
	note["sealed"] = sealed
	note["waiting"] = waiting
	IoQueue.write_replace(path, JsonFile.text(note))
