class_name BakedMapLoad
extends RefCounted

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")


class Options:
	extends RefCounted
	var surface: WorldSurfaceScript = null
	var folder: String = ""
	var progress: StartupMonitor = null
	var seeding: Callable
	var ground_prep: Callable
	var edges_read: Callable
	var land_prep: Callable


class Loaded:
	extends RefCounted
	var catalogue: MapCatalogue = null
	var overlay: MapOverlay = null
	var layout: MapLayout = null
	var surface: WorldSurfaceScript = null
	var ground: RefCounted = null
	var land_inputs: LandInputsFile = null
	var land_pictures: Dictionary = {}
	var timings: Dictionary[String, int] = {}
	var error: String = ""


static func open_map(map_path: String, opts: Options = null) -> Loaded:
	if opts == null:
		opts = Options.new()
	var started: int = Time.get_ticks_usec()
	var progress: StartupMonitor = opts.progress
	var loaded := Loaded.new()
	loaded.catalogue = MapCatalogue.new()
	loaded.overlay = MapOverlay.new()
	loaded.overlay.claim()
	loaded.overlay.seeding = opts.seeding
	var catalogue: MapCatalogue = loaded.catalogue
	var at: int = _begin(progress, "map")
	var heights: String = TreeHeights.refused()
	if not heights.is_empty():
		push_error(heights)
		return _failed(loaded, progress, "map", heights)
	var counter: Callable = Callable()
	if progress != null:
		counter = func(read: int) -> void: progress.count("map", read)
	var parsed: String = BakedWorld.parse(catalogue, map_path, counter)
	if not parsed.is_empty():
		return _failed(loaded, progress, "map", parsed)
	if not opts.folder.is_empty():
		catalogue.bake_folder = opts.folder
	loaded.layout = catalogue.layout
	_end(loaded, progress, "map", "parse_ms", at, {"done": catalogue.room_table.size()})
	at = _begin(progress, "overlay")
	var baked_overlay: String = BakedWorld.read_overlay(loaded.overlay, catalogue)
	if not baked_overlay.is_empty():
		return _failed(loaded, progress, "overlay", baked_overlay)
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
	if MapBake.fits(surface, catalogue):
		loaded.land_inputs = LandInputsFile.new()
		var refused: String = loaded.land_inputs.read_in(surface.bake_dir)
		if not refused.is_empty():
			return _failed(loaded, progress, "land", refused)
		catalogue.land_inputs = loaded.land_inputs
	at = _begin(progress, "layout")
	var why: String = BakedWorld.lay(catalogue, loaded.overlay, surface)
	if why.is_empty():
		why = BakedEdges.of(catalogue).refused
	if why.is_empty():
		var walls_at: int = Time.get_ticks_usec()
		why = WallFacts.open(catalogue)
		loaded.timings["wall_facts_ms"] = _ms_since(walls_at)
	if not why.is_empty():
		return _failed(loaded, progress, "layout", why)
	if surface.loaded and MapBake.fits(surface, catalogue):
		SettledLand.settle(loaded.layout, surface)
	Prof.begin("load.people_floors")
	var floors_at: int = Time.get_ticks_usec()
	PeopleFloor.read_ahead(catalogue)
	loaded.timings["people_floors_ms"] = _ms_since(floors_at)
	Prof.end("load.people_floors")
	_end(loaded, progress, "layout", "layout_ms", at, {"done": loaded.layout.frames.spaces.size(), "people_floors_ms": loaded.timings["people_floors_ms"],
		"wall_facts_ms": loaded.timings["wall_facts_ms"]})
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
		var made: Variant = opts.land_prep.call(surface, loaded.land_inputs)
		loaded.land_pictures = made if made is Dictionary else {}
	loaded.timings["total_ms"] = _ms_since(started)
	return loaded


static func commit(overlay: MapOverlay) -> void:
	assert(Threads.main(), "BakedMapLoad.commit() runs on the main thread")
	overlay.claim()
	overlay.forget_resolved()
	ProcessMemory.ledger("load.commit")


static func _begin(progress: StartupMonitor, id: String) -> int:
	Prof.begin("load." + id)
	if progress != null:
		progress.begin(id)
	return Time.get_ticks_usec()


static func _end(loaded: Loaded, progress: StartupMonitor, id: String, key: String, started: int, extra: Dictionary) -> void:
	loaded.timings[key] = _ms_since(started)
	Prof.end("load." + id)
	ProcessMemory.ledger("load." + id)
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
