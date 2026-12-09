class_name LayoutPipeline
extends RefCounted


const MapElevationScript = preload("res://bake/ground/map_elevation.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

class Options:
	extends RefCounted
	var edited_path: String = ""
	var space_ids: Variant = null
	var surface: WorldSurfaceScript = null
	var share_from: MapLayout = null
	var check_edits: bool = true
	var use_rules_cache: bool = true
	var use_found: bool = true
	var search_placements: bool = false
	var found_land: Dictionary = {}
	var apply_story: bool = true
	var plan_ledges: bool = false
	var rules: SpaceRules = null
	var live_edits: bool = false
	var hand_spaces: bool = true
	var parallel: bool = true
	var prepare_vertical: bool = false
	var seeding: Callable
	var edge_table: Dictionary = {}

class LayoutResult:
	extends RefCounted
	var catalogue: MapCatalogue = null
	var overlay: MapOverlay = null
	var layout: MapLayout = null
	var surface: WorldSurfaceScript = null
	var rules: SpaceRules = null
	var moves: Dictionary = {}
	var placed: Dictionary = {}
	var stale: Dictionary = {}
	var dead: Array[Dictionary] = []
	var base_moved: Array[Dictionary] = []
	var timings: Dictionary[String, int] = {}
	var vertical: Dictionary = {}
	var error: String = ""
	var world_key: Array = []
	var held: bool = false

static func load(map_path: String, overlay_paths: Array[String], opts: Options = null) -> LayoutResult:
	if opts == null:
		opts = Options.new()
	var started: int = Time.get_ticks_usec()
	var layers: Array[String] = overlay_paths if not overlay_paths.is_empty() else OverlayMerge.stack(opts.edited_path)
	var world_key: Array = _world_key(map_path, layers, opts) if shared_world() else []
	var kept: LayoutResult = _held_for(world_key)
	if kept != null:
		return kept
	var result := LayoutResult.new()
	result.world_key = world_key
	var parsed: MapCatalogue = _parsed_once(map_path) if shared_parse() else null
	result.catalogue = parsed.sibling() if parsed != null else MapCatalogue.new()
	result.overlay = RoomLook.adopt(MapOverlay.new())
	result.overlay.claim()
	result.overlay.seeding = opts.seeding
	result.overlay.space_ids = opts.space_ids
	var catalogue: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	if not opts.edge_table.is_empty():
		EdgeDoors.install(catalogue, opts.edge_table)
	var parallel: bool = opts.parallel and FanOut.may_fan_out()
	var reading_land: int = -1
	var land: Dictionary = {}
	if opts.surface == null and parallel:
		land["surface"] = WorldSurfaceScript.new()
		reading_land = Workers.start(LayoutPipeline._read_land.bind(land), null, true, "LayoutPipeline land")
	var at: int = _begin("map")
	var counter: Callable = Callable()
	var read: bool = true if parsed != null else catalogue.load_map(map_path, counter, parallel)
	WayRecords.mark_laid(catalogue)
	if read and parsed == null and shared_parse():
		_keep_parsed(map_path, catalogue)
	if reading_land >= 0:
		WorkerThreadPool.wait_for_task_completion(reading_land)
	if not read:
		return _failed(result, "map", catalogue.error)
	result.layout = catalogue.layout
	GroundChoice.of(result.layout)
	result.layout.plan_ledges = opts.plan_ledges
	_end(result, "map", "parse_ms", at)
	at = _begin("overlay")
	if not OverlayMerge.load_files(overlay, layers, catalogue, not opts.edited_path.is_empty()):
		return _failed(result, "overlay", overlay.error)
	_end(result, "overlay", "overlay_ms", at)
	catalogue.open_skies = RoomLook.open_skies(overlay)
	catalogue.house_floors = overlay.house_models(catalogue)
	catalogue.rock_floors = RoomLook.rock_floors(overlay)
	var surface: WorldSurfaceScript = opts.surface
	if surface == null:
		at = _begin("land")
		if reading_land >= 0:
			surface = land["surface"]
			if not bool(land["loaded"]):
				push_warning(surface.error)
			_end(result, "land", "land_ms", at)
			result.timings["land_ms"] = int(land["ms"])
		else:
			surface = WorldSurfaceScript.new()
			if not surface.load_file():
				push_warning(surface.error)
			_end(result, "land", "land_ms", at)
	result.surface = surface
	at = _begin("place")
	_set_decks(result, opts)
	var on_land: bool = surface.loaded and surface.fits(catalogue)
	if on_land:
		LayoutLand.set_land(result.layout, surface.height_at)
	_end(result, "place", "place_ms", at)
	_lay_out(result, opts)
	if opts.prepare_vertical:
		warm()
		at = _begin("seat")
		result.vertical = Storeys.prepare_vertical(catalogue, overlay)
		_end(result, "seat", "seat_ms", at)
	result.timings["total_ms"] = _ms_since(started)
	return result

static func shared_parse() -> bool:
	return OS.get_environment("INDEMMA_SHARE_PARSE") == "1"

static var _parsed: Dictionary = {}
static var _parsed_lock := Mutex.new()

static func _stamp(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	return "" if file == null else "%d|%d" % [FileAccess.get_modified_time(path), file.get_length()]

static func _parsed_once(path: String) -> MapCatalogue:
	_parsed_lock.lock()
	var kept: Dictionary = _parsed.get(path, {})
	_parsed_lock.unlock()
	if kept.is_empty() or str(kept["stamp"]) != _stamp(path):
		return null
	return kept["catalogue"]

static func _keep_parsed(path: String, catalogue: MapCatalogue) -> void:
	var stamp: String = _stamp(path)
	if stamp.is_empty():
		return
	for room: Dictionary in catalogue.rooms.values():
		_read_only(room)
	catalogue.rooms.make_read_only()
	catalogue.cells.make_read_only()
	catalogue.server_ids.make_read_only()
	_parsed_lock.lock()
	_parsed[path] = {"stamp": stamp, "catalogue": catalogue}
	_parsed_lock.unlock()

static func _read_only(value: Variant) -> void:
	if value is Dictionary:
		for inner: Variant in (value as Dictionary).values():
			_read_only(inner)
		(value as Dictionary).make_read_only()
	elif value is Array:
		for inner: Variant in value as Array:
			_read_only(inner)
		(value as Array).make_read_only()

static func shared_world() -> bool:
	return OS.get_environment("INDEMMA_SHARE_WORLD") == "1"

static var _held: LayoutResult = null
static var _held_seal: String = ""
static var _held_lock := Mutex.new()

static func held_world() -> LayoutResult:
	_held_lock.lock()
	var kept: LayoutResult = _held
	_held_lock.unlock()
	return kept

static func release_held() -> void:
	_held_lock.lock()
	_held = null
	_held_seal = ""
	_held_lock.unlock()

static func held_change() -> String:
	var kept: LayoutResult = held_world()
	if kept == null or fingerprint(kept) == _held_seal:
		return ""
	release_held()
	return "the world held read-only was changed (# world: readonly): a test that moves a room, a space or a height loads a world of its own"

static func _world_key(map_path: String, layers: Array[String], opts: Options) -> Array:
	var key: Array = [map_path, _stamp(map_path), BakeFolder.folder()]
	for layer: String in layers:
		key.append([layer, _stamp(layer)])
	for property: Dictionary in opts.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			key.append(opts.get(str(property["name"])))
	return key

static func _held_for(world_key: Array) -> LayoutResult:
	if world_key.is_empty():
		return null
	var kept: LayoutResult = held_world()
	return kept if kept != null and kept.world_key == world_key else null

static func _hold(result: LayoutResult) -> void:
	result.held = true
	result.overlay.sealed = true
	result.catalogue.open_skies.make_read_only()
	result.catalogue.house_floors.make_read_only()
	result.catalogue.rock_floors.make_read_only()
	var seal: String = fingerprint(result)
	_held_lock.lock()
	_held = result
	_held_seal = seal
	_held_lock.unlock()

static func _holds(catalogue: MapCatalogue) -> bool:
	var kept: LayoutResult = held_world()
	return kept != null and kept.catalogue == catalogue

static func relayout(catalogue: MapCatalogue, overlay: MapOverlay, opts: Options = null) -> LayoutResult:
	assert(not _holds(catalogue), "relayout() of the world held read-only (# world: readonly): a test that lays out again loads a world of its own")
	if opts == null:
		opts = Options.new()
	var started: int = Time.get_ticks_usec()
	var old: MapLayout = opts.share_from if opts.share_from != null else catalogue.layout
	var result := LayoutResult.new()
	result.catalogue = catalogue
	result.overlay = RoomLook.adopt(overlay)
	overlay.claim()
	catalogue.open_skies = RoomLook.open_skies(overlay)
	catalogue.house_floors = overlay.house_models(catalogue)
	catalogue.rock_floors = RoomLook.rock_floors(overlay)
	result.layout = MapLayout.new(catalogue)
	GroundChoice.of(result.layout)
	result.layout.plan_ledges = opts.plan_ledges
	result.surface = opts.surface
	result.layout.share_caches(old)
	result.layout.story = old.story if old != null else null
	var at: int = _begin("place")
	var land: Callable = LandRead.land_sampler(old) if old != null else Callable()
	_set_decks(result, opts)
	if land.is_valid():
		LayoutLand.use_land(result.layout, land)
	_end(result, "place", "place_ms", at)
	_lay_out(result, opts)
	if opts.prepare_vertical:
		warm()
		at = _begin("seat")
		result.vertical = Storeys.prepare_vertical(catalogue, overlay, result.layout)
		_end(result, "seat", "seat_ms", at)
	result.timings["total_ms"] = _ms_since(started)
	return result

static func commit(result: LayoutResult) -> void:
	assert(Threads.main(), "LayoutPipeline.commit() runs on the main thread")
	if result == null or not result.error.is_empty() or result.layout == null or result.held:
		return
	if result.catalogue.layout != result.layout:
		result.catalogue.layout = result.layout
	result.overlay.claim()
	result.overlay.forget_resolved()
	LayoutSeat.seat_vertical(result.layout, result.catalogue, result.overlay, result.vertical)
	MazeRule.of(result.catalogue).adopt(result.overlay)
	LayoutFacts.fill(result.catalogue, result.overlay)
	if not result.world_key.is_empty() and shared_world():
		_hold(result)

static func warm() -> void:
	RoomWays.warm()
	RoomProps.warm()

static func fingerprint(result: LayoutResult) -> String:
	if result == null or result.layout == null:
		return ""
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	for line: String in fingerprint_lines(result):
		hashing.update((line + "\n").to_utf8_buffer())
	return hashing.finish().hex_encode()

static func fingerprint_lines(result: LayoutResult, rename: Callable = Callable()) -> PackedStringArray:
	var lines: PackedStringArray = []
	if result == null or result.layout == null:
		return lines
	var layout: MapLayout = result.layout
	var named: bool = rename.is_valid()
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		var parent: Variant = record.get("parent", "")
		lines.append("s|%s|%s|%s|%s" % [rename.call(str(id)) if named else id, rename.call(str(parent)) if named else parent,
			record.get("display", ""), transform_text(layout.frame_transform(id))])
	var rooms: Array = result.catalogue.rooms.keys()
	rooms.sort()
	for room: Variant in rooms:
		var id: String = str(room)
		var frame: Variant = layout.frame_of(id)
		lines.append("r|%s|%s|%s|%.3f|%.3f|%s|%.3f|%s" % [id, rename.call(str(frame)) if named else frame, layout.cell_of(id),
			layout.ground.room_floor(id), layout.ground.raise_of(id), layout.is_deck(id), layout.deck_water(id) if layout.is_deck(id) else 0.0,
			transform_text(RectIndex.room_transform(layout, id))])
	return lines


static func _set_decks(result: LayoutResult, opts: Options) -> void:
	result.layout.set_bridges(LayoutLand.bridges_among(result.catalogue, result.overlay))
	var banks: Variant = LayoutLand.stored_banks(result.catalogue, result.overlay) if opts.use_found else null
	if banks is Dictionary:
		result.layout.set_decks(LayoutLand.decks_among(result.catalogue, result.overlay, banks))
	else:
		result.layout.set_decks(LayoutLand.find_decks(result.layout, result.catalogue, result.overlay))

static func _lay_out(result: LayoutResult, opts: Options) -> void:
	var parallel: bool = opts.parallel and FanOut.may_fan_out()
	var catalogue: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	var layout: MapLayout = result.layout
	if layout.story == null and opts.apply_story:
		layout.story = HeightStory.read()
	var at: int = _begin("spaces")
	var rules: SpaceRules = opts.rules
	if rules == null:
		rules = SpaceRulesLoad.for_load(catalogue, overlay, opts.use_rules_cache, opts.live_edits) if opts.use_found \
			else SpaceRulesLoad.derive(catalogue, overlay, opts.use_rules_cache)
	result.rules = rules
	if bool(rules.found_state.get("warn", false)):
		push_warning("found.json: %s" % SpaceRulesLoad.joined([str(rules.found_state["state"]), str(rules.found_state["why"])]))
	var moves: Dictionary = LayoutSpaces.stored_moves(catalogue, overlay, rules, opts.live_edits) if opts.use_found and opts.hand_spaces \
		else {"state": "computed", "why": "found.json not read", "warn": false}
	if bool(moves.get("warn", false)) and not bool(rules.found_state.get("warn", false)):
		push_warning("found.json, the rule's moves: %s; %s" % [moves["state"], moves["why"]])
	layout.found_moves = {"detached": moves["detached"], "under": moves["under"]} if moves["state"] == "stored" else {}
	result.moves = {"state": moves["state"], "why": moves["why"]}
	var placed: Dictionary = FoundLayer.stored_placements(overlay, moves, opts.live_edits, FoundLayer.bound_land(opts.found_land, catalogue) if not opts.found_land.is_empty() else {}) if opts.use_found and opts.hand_spaces and not opts.search_placements \
		else {"state": "computed", "why": "found.json not read", "warn": false}
	if bool(placed.get("warn", false)) and not bool(moves.get("warn", false)) and not bool(rules.found_state.get("warn", false)):
		push_warning("found.json, the placements: %s; %s" % [placed["state"], placed["why"]])
	layout.found_placed = {"fits": placed["fits"]} if placed["state"] == "stored" else {}
	result.placed = {"state": placed["state"], "why": placed["why"]}
	if opts.hand_spaces:
		LayoutSpaces.apply_spaces(layout, overlay.spaces(), rules, OverlayPositions.room_positions(overlay))
	else:
		LayoutSpaces.apply_spaces(layout, {}, rules, {})
	ReliefScale.apply(layout, overlay)
	result.base_moved = layout.places.base_moved.duplicate()
	result.timings["rules_ms"] = roundi(rules.elapsed_ms)
	_end(result, "spaces", "spaces_ms", at)
	at = _begin("elevation")
	GroundChoice.write_elevation(layout, SpaceElevation.solve(catalogue, overlay, layout, parallel))
	_end(result, "elevation", "elevation_ms", at)
	at = Time.get_ticks_usec()
	PathRules.find_all(layout, catalogue, overlay, result.surface)
	result.timings["paths_ms"] = _ms_since(at)
	at = _begin("water")
	WaterFlow.give_paces(layout, WaterFlow.paces(catalogue, overlay))
	WaterFlow.field(catalogue, layout)
	_end(result, "water", "water_ms", at)
	_check(result, opts)

static func _check(result: LayoutResult, opts: Options) -> void:
	var catalogue: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	var layout: MapLayout = result.layout
	if not opts.check_edits:
		return
	var at: int = _begin("edits")
	result.stale = overlay.check_edits(catalogue)
	result.dead = OverlayPositions.dead_positions(overlay, layout)
	if not result.dead.is_empty():
		print(RoomPositions.dead_notice(result.dead))
	_end(result, "edits", "edits_ms", at)


static func _read_land(into: Dictionary) -> void:
	var started: int = Time.get_ticks_usec()
	var surface: WorldSurfaceScript = into["surface"]
	into["loaded"] = surface.load_file()
	into["ms"] = _ms_since(started)

static func _begin(id: String) -> int:
	Prof.begin("load." + id)
	return Time.get_ticks_usec()

static func _end(result: LayoutResult, id: String, key: String, started: int) -> void:
	result.timings[key] = _ms_since(started)
	Prof.end("load." + id)

static func _failed(result: LayoutResult, id: String, why: String) -> LayoutResult:
	result.error = why
	Prof.end("load." + id)
	return result

static func _ms_since(started: int) -> int:
	return roundi((Time.get_ticks_usec() - started) / 1000.0)

static func transform_text(transform: Transform3D) -> String:
	var o: Vector3 = transform.origin
	var b: Basis = transform.basis
	return "%.3f,%.3f,%.3f;%.3f,%.3f,%.3f;%.3f,%.3f,%.3f;%.3f,%.3f,%.3f" % [o.x, o.y, o.z, b.x.x, b.x.y, b.x.z,
		b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z]
