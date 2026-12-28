class_name ModelPreload
extends RefCounted

const LIST: String = "res://data/render/placed_models.json"
const ROOM_ART: String = "res://data/places/room_art.json"
const GUIDE: String = "res://data/guide/pages.json"
const STEP: String = "models"
const ASSETS: String = "res://assets/"
const EXTENSIONS: PackedStringArray = ["glb", "gltf", "fbx", "obj", "tscn", "scn"]
const PICTURES: PackedStringArray = ["webp", "png", "jpg"]

var models: PackedStringArray = []
var files: PackedStringArray = []
var _rss_before_mb: int = -1
var _video_before: int = 0

static func listed_placed() -> PackedStringArray:
	return TypedRead.strings(TypedRead.dict_of(JsonFile.read(LIST)), "models")

static func listed(shipped_files: PackedStringArray = PackedStringArray(), played: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	if shipped_files.is_empty():
		shipped_files = model_files()
	var order: Dictionary[String, bool] = {}
	for path: String in listed_placed():
		order[path] = true
	var record: Dictionary = TypedRead.dict_of(TypedRead.dict_of(JsonFile.read(KitLoad.RECORD)).get("models", {}))
	var kit_files: Array = record.keys()
	kit_files.sort()
	for path: Variant in kit_files:
		order[str(path)] = true
	var pictures: Array[String] = []
	gather(JsonFile.read(ROOM_ART), pictures, PICTURES)
	gather(JsonFile.read(PlaceBook.PATH), pictures, PICTURES)
	gather(JsonFile.read(GUIDE), pictures, PICTURES)
	pictures.sort()
	for path: String in pictures:
		order[path] = true
	for path: String in played:
		order[path] = true
	var variants: Dictionary[String, bool] = variant_files()
	for path: String in shipped_files:
		if not variants.has(path):
			order[path] = true
	var found := PackedStringArray()
	for path: String in order:
		if ResourceLoader.exists(path):
			found.append(path)
	return found

static func model_files() -> PackedStringArray:
	var files := PackedStringArray(shipped(ASSETS))
	for path: String in OverlaySchema.house_designs():
		if path.begins_with("res://src/runtime/houses/") and path.ends_with(".tscn"):
			files.append(path)
	return files

static func shipped(folder: String) -> Array[String]:
	var found: Array[String] = []
	_collect_files(folder, found)
	found.sort()
	return found

static func _collect_files(folder: String, found: Array[String]) -> void:
	for name: String in ResourceLoader.list_directory(folder):
		if name.ends_with("/"):
			_collect_files(folder + name, found)
		elif name.get_extension().to_lower() in EXTENSIONS:
			found.append(folder + name)

static func variant_files() -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	var low: Variant = ModelTextures.INDEX.data
	if low is Dictionary:
		for path: Variant in (low as Dictionary).values():
			found[str(path)] = true
	var tiers: Variant = ModelTextures.TIERS.data
	var bodies: Dictionary = TypedRead.dict_of((tiers as Dictionary).get("bodies", {})) if tiers is Dictionary else {}
	for row: Variant in bodies.values():
		if row is Dictionary:
			for key: String in ["medium", "high"]:
				if (row as Dictionary).has(key):
					found[str((row as Dictionary)[key])] = true
	return found

static func gather(value: Variant, into: Array[String], extensions: PackedStringArray = EXTENSIONS) -> void:
	var seen: Dictionary[String, bool] = {}
	for path: String in into:
		seen[path] = true
	_gather(value, into, extensions, seen)

static func _gather(value: Variant, into: Array[String], extensions: PackedStringArray, seen: Dictionary[String, bool]) -> void:
	if value is Dictionary:
		for key: Variant in value:
			_gather(key, into, extensions, seen)
			_gather((value as Dictionary)[key], into, extensions, seen)
	elif value is Array:
		for each: Variant in value:
			_gather(each, into, extensions, seen)
	elif value is String:
		var text: String = value
		if text.begins_with(ASSETS) and text.get_extension().to_lower() in extensions and not seen.has(text):
			seen[text] = true
			into.append(text)

func begin(monitor: StartupMonitor, given: PackedStringArray = PackedStringArray(), played: PackedStringArray = PackedStringArray()) -> void:
	KitLoad.open()
	files = model_files()
	models = given if not given.is_empty() else listed(files, played)
	if models.is_empty():
		KitLoad.models_ready()
		monitor.skip(STEP, "no models listed")
		return
	if not KitLoad.playing():
		monitor.skip(STEP, "models are read as the rooms ask for them")
		return
	monitor.begin(STEP)
	_rss_before_mb = TypedRead.int_of(ProcessMemory.read(), "rss_mb", -1)
	_video_before = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	for model: String in models:
		KitLoad.keep(model)

func follow(monitor: StartupMonitor, rooms_ready: bool) -> void:
	if monitor.state_of(STEP) != "running":
		return
	var progress: Vector2i = KitLoad.kept_in()
	monitor.count(STEP, progress.x, progress.y)
	if progress.x < progress.y or not rooms_ready or KitLoad.pending() > 0 or ModelMeshes.waiting() > 0:
		return
	KitLoad.models_ready(files, monitor.note_late_read)
	var rss_mb: int = TypedRead.int_of(ProcessMemory.read(), "rss_mb", -1)
	var video: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	monitor.end(STEP, {"done": progress.x, "total": progress.y, "rss_mb": rss_mb, "video_mb": video >> 20,
		"note": "%d models kept; the game holds %s GB of RAM (%s GB more than before the step) and %s GB of video memory" % [
			progress.x, String.num(rss_mb / 1024.0, 1), String.num(maxi(rss_mb - _rss_before_mb, 0) / 1024.0, 1),
			String.num(video / 1073741824.0, 1)]})
