class_name BakedMapLoad
extends RefCounted

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")


class Options:
	extends RefCounted
	var edited_path: String = ""
	var surface: WorldSurfaceScript = null
	var progress: StartupMonitor = null
	var seeding: Callable
	var ground_prep: Callable
	var edges_read: Callable
	var land_prep: Callable
	var layout_folder: String = ""


class Loaded:
	extends RefCounted
	var catalogue: MapCatalogue = null
	var overlay: MapOverlay = null
	var layout: MapLayout = null
	var surface: WorldSurfaceScript = null
	var ground: RefCounted = null
	var land_pictures: Dictionary = {}
	var timings: Dictionary[String, int] = {}
	var error: String = ""


static func load(map_path: String, opts: Options = null) -> Loaded:
	if opts == null:
		opts = Options.new()
	var started: int = Time.get_ticks_usec()
	var progress: StartupMonitor = opts.progress
	var loaded := Loaded.new()
	loaded.catalogue = MapCatalogue.new()
	loaded.catalogue.discovery = DiscoveryPolicy.new()
	loaded.overlay = MapOverlay.new()
	loaded.overlay.claim()
	loaded.overlay.seeding = opts.seeding
	var catalogue: MapCatalogue = loaded.catalogue
	var at: int = _begin(progress, "map")
	var counter: Callable = Callable()
	if progress != null:
		counter = func(read: int) -> void: progress.count("map", read)
	if not catalogue.load_map(map_path, counter, FanOut.may_fan_out()):
		return _failed(loaded, progress, "map", catalogue.error)
	WayRecords.mark_laid(catalogue)
	loaded.layout = catalogue.layout
	_end(loaded, progress, "map", "parse_ms", at, {"done": catalogue.rooms.size()})
	at = _begin(progress, "overlay")
	if opts.edited_path.is_empty():
		var baked_overlay: String = OverlayCompiled.fill(loaded.overlay, catalogue, OverlayCompiled.read(opts.layout_folder), opts.layout_folder)
		if not baked_overlay.is_empty():
			return _failed(loaded, progress, "overlay", baked_overlay)
	elif not OverlayIO.load_files(loaded.overlay, OverlayIO.stack(opts.edited_path), catalogue):
		return _failed(loaded, progress, "overlay", loaded.overlay.error)
	_end(loaded, progress, "overlay", "overlay_ms", at, {"done": loaded.overlay.sources.size(), "warnings": loaded.overlay.warnings.size()})
	var surface: WorldSurfaceScript = opts.surface
	if surface == null:
		at = _begin(progress, "land")
		surface = WorldSurfaceScript.new()
		if not surface.load_file():
			push_warning(surface.error)
		_end(loaded, progress, "land", "land_ms", at, {"source": "read", "note": "" if surface.loaded else "no land: " + surface.error})
	elif progress != null:
		progress.skip("land", "kept from the map loaded before in this run")
	loaded.surface = surface
	at = _begin(progress, "layout")
	if surface.loaded and surface.fits(catalogue):
		LandRead.take_land(loaded.layout, surface.height_at)
		SettledLand.settle(loaded.layout, surface)
	var why: String = BakedLayout.fill(catalogue, BakedLayout.read(opts.layout_folder))
	BakedRooms.of(catalogue)
	BakedEdges.of(catalogue)
	loaded.overlay.looks = BakedRooms.looks(catalogue)
	if not why.is_empty():
		return _failed(loaded, progress, "layout", why)
	_end(loaded, progress, "layout", "layout_ms", at, {"done": loaded.layout.frames.spaces.size()})
	if opts.ground_prep.is_valid():
		at = _begin(progress, "ground")
		loaded.ground = opts.ground_prep.call(catalogue, loaded.layout, loaded.overlay)
		var stats: Variant = loaded.ground.get("stats") if loaded.ground != null else null
		var told: Dictionary = TypedRead.dict_of(stats).duplicate()
		told["done"] = TypedRead.int_of(told, "rooms")
		_end(loaded, progress, "ground", "ground_ms", at, told)
	elif progress != null:
		progress.skip("ground", "not asked for")
	if opts.edges_read.is_valid():
		at = _begin(progress, "edges")
		var edges_held: bool = TypedRead.flag_of(opts.edges_read.call(catalogue, loaded.layout, loaded.overlay))
		_end(loaded, progress, "edges", "edges_ms", at, {"note": "" if edges_held else "no baked edge table"})
	if opts.land_prep.is_valid():
		var made: Variant = opts.land_prep.call(catalogue, loaded.layout, loaded.overlay, surface)
		loaded.land_pictures = made if made is Dictionary else {}
	loaded.timings["total_ms"] = _ms_since(started)
	return loaded


static func commit(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	assert(Threads.main(), "BakedMapLoad.commit() runs on the main thread")
	overlay.claim()
	overlay.forget_resolved()


static func _begin(progress: StartupMonitor, id: String) -> int:
	Prof.begin("load." + id)
	if progress != null:
		progress.begin(id)
	return Time.get_ticks_usec()


static func _end(loaded: Loaded, progress: StartupMonitor, id: String, key: String, started: int, extra: Dictionary) -> void:
	loaded.timings[key] = _ms_since(started)
	Prof.end("load." + id)
	if progress != null:
		progress.end(id, extra)


static func _failed(loaded: Loaded, progress: StartupMonitor, id: String, why: String) -> Loaded:
	loaded.error = why
	Prof.end("load." + id)
	if progress != null:
		progress.fail(id, why)
	return loaded


static func _ms_since(started: int) -> int:
	return roundi((Time.get_ticks_usec() - started) / 1000.0)
