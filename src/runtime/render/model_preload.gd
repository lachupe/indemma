class_name ModelPreload
extends RefCounted

const LIST: String = "res://data/render/placed_models.json"
const STEP: String = "models"

var models: PackedStringArray = []
var cache_bytes: int = 0
var full: bool = false
var _base_bytes: int = 0

static func listed(path: String = LIST) -> PackedStringArray:
	return TypedRead.strings(TypedRead.dict_of(JsonFile.read(path)), "models")

static func memory_bytes() -> int:
	return OS.get_static_memory_usage() + RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)

func begin(monitor: StartupMonitor, budget: Dictionary) -> void:
	models = listed()
	cache_bytes = TypedRead.int_of(budget, "models_cache", 0)
	full = false
	if models.is_empty():
		monitor.skip(STEP, "no list of placed models")
		return
	if not KitLoad.playing():
		monitor.skip(STEP, "models are read as the rooms ask for them")
		return
	monitor.begin(STEP)
	_base_bytes = memory_bytes()
	for model: String in models:
		KitLoad.keep(model)

func follow(monitor: StartupMonitor, rooms_ready: bool) -> void:
	if monitor.state_of(STEP) != "running":
		return
	var progress: Vector2i = KitLoad.kept_in()
	monitor.count(STEP, progress.x, progress.y)
	var grown: int = memory_bytes() - _base_bytes
	if not full and cache_bytes > 0 and grown > cache_bytes:
		full = true
		KitLoad.let_go()
	if progress.x < progress.y or not rooms_ready or KitLoad.pending() > 0 or ModelMeshes.waiting() > 0:
		return
	monitor.end(STEP, {"done": progress.x, "total": progress.y, "note": "%d models kept, %d MB of a %d MB models cache%s" % [
		progress.x, grown >> 20, cache_bytes >> 20, "; the cache filled up first" if full else ""]})
