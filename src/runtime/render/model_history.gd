extends RefCounted

const PATH: String = "user://model_use.json"
const AREAS: int = 12
const MODELS: int = 32
const MAX_BYTES: int = 256 * 1024
const SAVE_MSEC: int = 30000

var _areas: Dictionary = {}
var _stamp: String = ""
var _load: IoJob
var _changed: bool = false
var _next_save: int = 0
var _area: String = ""
var revision: int = 0

func open(world_key: Callable) -> void:
	if _load == null and _stamp.is_empty() and IoQueue.shared() != null:
		var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
		_load = IoQueue.run(read.bind(version, world_key), PATH)

static func read(version: String, world_key: Callable) -> Dictionary:
	var stamp: String = "1|%s|%s" % [version, world_key.call()]
	var file := FileAccess.open(PATH, FileAccess.READ)
	var data: Variant = JsonFile.read_quiet(PATH) if file != null and file.get_length() <= MAX_BYTES else null
	return {"stamp": stamp, "data": data}

func poll() -> void:
	if _load != null and not _load.is_alive():
		var result: Dictionary = _load.wait_to_finish()
		_load = null
		restore(TypedRead.text(result, "stamp"), result.data)
	if _changed and Time.get_ticks_msec() >= _next_save:
		save()

func restore(stamp: String, data: Variant) -> void:
	_stamp = stamp
	_changed = false
	_next_save = Time.get_ticks_msec() + SAVE_MSEC
	_areas.clear()
	revision += 1
	if not data is Dictionary or data.get("stamp") != stamp or not data.get("areas") is Dictionary:
		return
	for area: Variant in data.areas:
		if _areas.size() >= AREAS:
			break
		if not area is String or area.length() != 64 or not data.areas[area] is Dictionary:
			continue
		var scores: Dictionary = {}
		for path: Variant in data.areas[area]:
			if scores.size() >= MODELS:
				break
			var score: Variant = data.areas[area][path]
			if path is String and path.length() <= 384 and path.begins_with("res://") and (score is float or score is int):
				scores[path] = clampi(ceili(TypedRead.num_of(score) * 0.75), 1, 255)
		_areas[area] = scores

func visit(region: String) -> void:
	var area: String = region.sha256_text() if not region.is_empty() else ""
	if _area == area:
		return
	_area = area
	revision += 1
	if _areas.has(area):
		var scores: Dictionary = _areas[area]
		_areas.erase(area)
		_areas[area] = scores

func used(path: String) -> void:
	if _stamp.is_empty() or _area.is_empty() or path.length() > 384 or not path.begins_with("res://"):
		return
	if not _areas.has(_area):
		if _areas.size() >= AREAS:
			_areas.erase(_areas.keys().front())
		_areas[_area] = {}
	var scores: Dictionary = _areas[_area]
	if not scores.has(path) and scores.size() >= MODELS:
		var least: String = scores.keys().front()
		for model: String in scores:
			if scores[model] < scores[least]:
				least = model
		scores.erase(least)
	scores[path] = mini(255, TypedRead.int_of(scores, path) + 1)
	_changed = true

func ranked() -> Array:
	var scores: Dictionary = _areas.get(_area, {})
	var paths: Array = scores.keys()
	paths.sort_custom(func(a: String, b: String) -> bool: return scores[a] > scores[b])
	return paths

func snapshot() -> Dictionary:
	return {"stamp": _stamp, "areas": _areas.duplicate(true)}

func save() -> void:
	if not _changed or IoQueue.shared() == null:
		return
	_next_save = Time.get_ticks_msec() + SAVE_MSEC
	_changed = false
	var record: Dictionary = snapshot()
	IoQueue.in_order(JsonFile.write.bind(PATH, record, JsonFile.Style.TAB_KEPT), PATH)
