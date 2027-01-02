class_name StartupWatch
extends RefCounted


const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const TreeFoliage = preload("res://src/runtime/rooms/tree_foliage.gd")

var ports: Contexts
var map_match: MapMatch
var startup: StartupMonitor
var session_controller: SessionController
var navigator: Navigator
var discovery: DiscoveryController
var camera_controller: CameraController
var zones: ZoneController
var mob_panel: MobPanel
var room_menu: RoomMenu

func _init(explorer_ports: Contexts) -> void:
	HeldNodes.own(self)
	ports = explorer_ports

func release() -> void:
	map_match = null
	startup = null
	session_controller = null
	navigator = null
	discovery = null
	camera_controller = null
	zones = null
	mob_panel = null
	room_menu = null
	ports = null

var warmup := ShaderWarmup.new()
var models_ahead := ModelPreload.new()
var heap_return := HeapReturn.new()

var _distant_note: String = ""
var mask_wait_most_ms: int = 90000
var _mask_since_ms: int = 0
var _load_held: bool = false
var warm_wanted: Callable = ShaderWarmup.wanted
var _load_decided: bool = false
var _play_begun: bool = false
var _figures_kept: bool = false

func holds_link() -> bool:
	return not _play_begun and (warmup.holds_play() or pass_coming(ports.start.auto_load(), _load_decided, warm_wanted))

static func pass_coming(loads_by_itself: bool, decided: bool, wanted: Callable) -> bool:
	if not loads_by_itself or decided:
		return false
	var comes: bool = wanted.call()
	return comes

func no_load() -> void:
	_load_decided = true

func note_session(payload: Dictionary) -> void:
	if SessionState.of(payload).in_game:
		_play_begun = true

func begin_load(path: String, visual_path: String = "") -> void:
	if ports.map.loading(): return
	room_menu.close()
	ports.map.set_loading(true)
	begin_warmup()
	_load_decided = true
	var known_surface: WorldSurfaceScript = ports.map.world_surface()
	var monitor: StartupMonitor = startup
	monitor.start_run(path)
	ports.map.window().budget.history.begin(monitor.run_key())
	_figures_kept = false
	models_ahead.begin(monitor, PackedStringArray(), played_files())
	Watchdog.busy(&"load", "loading a map and warming the shaders", Watchdog.LOAD_MOST_S)
	_load_held = true
	var opts := BakedMapLoad.Options.new()
	opts.surface = known_surface
	opts.progress = monitor
	opts.seeding = RoomSeeding.seeded_items
	opts.ground_prep = GroundInput.of
	opts.edges_read = func(on_map: MapCatalogue, laid: MapLayout, on_overlay: MapOverlay) -> bool:
		var ways: BakedEdges = BakedEdges.of(on_map)
		if ways == null or not ways.loaded():
			return false
		SidePieces.of(ways, laid)
		return true
	opts.land_prep = func(on_surface: WorldSurfaceScript, inputs: LandInputsFile) -> Dictionary:
		return WorldTerrainScript.land_pictures(on_surface, inputs)
	var book: ZoneBook = zones.book
	ports.start.set_worker(Workers.thread(func() -> Dictionary:
		Prof.begin("map_load")
		var laid: BakedMapLoad.Loaded = BakedMapLoad.open_map(path, opts)
		Prof.end("map_load")
		if not laid.error.is_empty():
			return {"error": laid.error}
		FeatureLayer.of(laid.catalogue)
		return prepared(load_result(laid.catalogue, laid.overlay, path, visual_path, laid.surface, laid.ground, laid.land_pictures), book)
	))
	if not ports.start.worker().is_started():
		ports.map.set_loading(false)
		ports.start.set_worker(null)
		ports.ui.tell("Could not start map loader")
		startup.fail("map", ports.ui.notice())
		warmup.view_opening(null)

static func load_result(catalogue: MapCatalogue, overlay: MapOverlay, map_path: String, overlay_path: String,
		surface: WorldSurfaceScript = null, ground: RefCounted = null, land_pictures: Dictionary = {}) -> Dictionary:
	return {"catalogue": catalogue, "overlay": overlay, "map_path": map_path, "overlay_path": overlay_path,
		"surface": surface, "ground": ground, "land_pictures": land_pictures, "landmarks": LandmarkRegistry.read()}

static func played_files() -> PackedStringArray:
	var out := PackedStringArray()
	for path: String in SoundCatalogue.shipped().every_file(ZoneBook.load_from()):
		if path.begins_with("res://"):
			out.append(path)
	var drawn: PackedStringArray = CultureFloors.pictures() + CaveShellDraw.pictures() + RockSkin.pictures() + CaveWallArt.pictures() + LandMaterials.pictures()
	drawn += WallSurfaces.pictures() + MallornCity.pictures() + HouseScans.pictures() + PackedStringArray(LandTable.GROUND_MAPS.values()) + TreeFoliage.files()
	for path: String in drawn:
		if path.begins_with("res://") and not path in out:
			out.append(path)
	return out

static func prepared(result: Dictionary, book: ZoneBook) -> Dictionary:
	var catalogue: MapCatalogue = result["catalogue"]
	var registry: LandmarkRegistry = result["landmarks"]
	HouseKitRoofs.read_ahead()
	if catalogue.layout != null and not catalogue.bake_folder.is_empty() and WayRecords.held(catalogue):
		HouseReach.read_ahead(catalogue, HouseKitCrown.wall_plans(catalogue))
	result["places"] = place_candidates(catalogue, registry)
	result["prepared_for"] = layout_mark(catalogue)
	if catalogue.layout == null:
		result["zone_rows"] = null
		return result
	var held: Object = result.get("ground")
	var ground: GroundInput = held as GroundInput
	var table: GroundTable = ground.table if ground != null else null
	var fits: bool = table != null and is_same(table.catalogue, catalogue) and is_same(table.layout, catalogue.layout) \
		and table.version == catalogue.layout.version
	var level: PackedStringArray = table.ids if fits else ZoneController.world_rooms(catalogue)
	result["zone_rows"] = ZoneController.lay(catalogue, level, book)
	return result

static func layout_mark(catalogue: MapCatalogue) -> Array:
	return [catalogue.layout.get_instance_id(), catalogue.layout.version] if catalogue.layout != null else []

static func prepared_fits(result: Dictionary) -> bool:
	var catalogue: MapCatalogue = result["catalogue"]
	return result.has("prepared_for") and result["prepared_for"] == layout_mark(catalogue)

static func committed(result: Dictionary, book: ZoneBook) -> Dictionary:
	return result if prepared_fits(result) else prepared(result, book)

static func place_candidates(catalogue: MapCatalogue, registry: LandmarkRegistry) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if catalogue == null or catalogue.layout == null:
		return none
	return PlaceLabels.candidates(registry if registry != null else LandmarkRegistry.new(), catalogue)

static func warm_groups(method: String) -> PackedStringArray:
	if method != "forward_plus":
		return []
	var groups: PackedStringArray = FeatureGroups.scope_groups(GraphicsSettings.warm_scope())
	for group: String in FeatureGroups.groups_of(GraphicsSettings.live_lighting()):
		if not group in groups:
			groups.append(group)
	return groups

func begin_warmup() -> void:
	if warmup.get_parent() == null:
		ports.ui.add_node(warmup)
	warmup.adopt_device()
	warmup.raise_chunk()
	warmup.feature_groups = warm_groups(RenderingServer.get_current_rendering_method())
	warmup.features_compiled = ports.ui.lighting.feature_warm.see
	warmup.materials_compiled = ports.ui.lighting.feature_warm.see
	warmup.begin()
	startup.graphics_extra = warmup.graphics_extra()
	startup.graphics_extra["scene_at_warmup"] = RenderSnapshot.scene_settings(ports.ui.lighting.environment, ports.ui.lighting.sun)
	var root := ports.ui.viewport() as Window
	if root != null:
		startup.graphics_extra["display_at_warmup"] = RenderHistory.display(root).merged(RenderSnapshot.preferences(root))
	startup.graphics_extra["warm_groups"] = warmup.feature_groups
	startup.graphics_extra["warm_features"] = warmup.features_on
	startup.graphics_extra["warm_enabled"] = warmup.begun

func finish_load(result: Dictionary) -> void:
	ports.map.set_loading(false)
	startup.view_held = false
	if result.has("error"):
		ports.ui.tell(str(result["error"]))
		warmup.view_opening(null)
		return
	startup.begin("view")
	warmup.view_opening(ports.ui.viewport())
	FrameBudget.begin(&"view.adopt")
	ports.ui.results.clear()
	var loaded_catalogue: MapCatalogue = result["catalogue"]
	ports.map.set_catalogue(loaded_catalogue)
	if ports.session.knowledge() != null: ports.session.knowledge().rekey(ports.map.catalogue())
	DiscoveryPolicy.of(ports.map.catalogue()).configure(ports.map.catalogue(), ports.session.knowledge().data if ports.session.knowledge() != null else {}, discovery.discovery_enabled())
	zones.count_found(ports.map.catalogue(), ports.session.knowledge())
	mob_panel.discovery_mode = DiscoveryPolicy.of(ports.map.catalogue()).enabled
	FrameBudget.end(&"view.adopt")
	var loaded_overlay: MapOverlay = result["overlay"]
	var loaded_map_path: String = result["map_path"]
	var loaded_overlay_path: String = result["overlay_path"]
	ports.map.set_overlay(loaded_overlay)
	ports.map.set_map_path(loaded_map_path)
	ports.map.set_overlay_path(loaded_overlay_path)
	FrameBudget.begin(&"view.commit")
	BakedMapLoad.commit(ports.map.overlay())
	FrameBudget.end(&"view.commit")
	FrameBudget.begin(&"view.link")
	ports.session.link_now().use_map(ports.map.catalogue())
	FrameBudget.end(&"view.link")
	var previous_grid: String = ports.map.window().grid_mode
	var previous_targets: Array[Node3D] = ports.map.window().extra_tooltip_targets
	var previous_mobs: bool = ports.ui.theory_mobs()
	FrameBudget.begin(&"view.window")
	var fresh := MapWindow.new()
	fresh.grid_mode = previous_grid
	fresh.extra_tooltip_targets = previous_targets
	ports.map.replace_window(fresh)
	FrameBudget.end(&"view.window")
	ports.ui.set_theory_mobs(previous_mobs)
	ports.map.window().horizon.level_made.connect(distant_level_made)
	var first: String = navigator.resolve_reference(ports.start.initial_reference())
	var live: String = map_match.resolve_room(ports.map.catalogue(), ports.session.last_position()) if not ports.session.last_position().is_empty() else ""
	if live.is_empty() and not ports.session.last_position().is_empty():
		map_match.note_unplaced(ports.map.catalogue(), ports.session.last_position())
	if not first.is_empty() and not ports.map.catalogue().mapped(first): first = ""
	if first.is_empty(): first = live
	if first.is_empty(): first = discovery.latest_discovered()
	if first.is_empty(): first = "1" if ports.map.catalogue().room_table.has("1") else ports.map.catalogue().room_table.ids()[0]
	var ground_held: Object = result.get("ground")
	var ground_input: GroundInput = ground_held as GroundInput
	ports.map.window().horizon.take_ground(ground_input)
	FrameBudget.begin(&"view.configure")
	ports.map.window().configure(ports.map.catalogue(), ports.map.overlay(), first)
	FrameBudget.end(&"view.configure")
	ports.map.window().maze_mist.lighting = ports.ui.lighting
	FrameBudget.begin(&"view.horizon")
	ports.map.horizon_view.build(ports.map.catalogue())
	FrameBudget.end(&"view.horizon")
	var loaded_surface: WorldSurfaceScript = result.get("surface")
	ports.map.set_world_surface(loaded_surface)
	var fitting: WorldSurfaceScript = ports.map.world_surface() if ports.map.world_surface() != null and MapBake.fits(ports.map.world_surface(), ports.map.catalogue()) else null
	ports.map.terrain.take_pictures(TypedRead.dict(result, "land_pictures"))
	FrameBudget.begin(&"view.terrain")
	ports.map.terrain.configure(fitting, ports.map.window(), [ports.map.window().horizon.material, ports.map.horizon_view.material])
	FrameBudget.end(&"view.terrain")
	ports.map.terrain.take_ground(ground_input)
	ports.map.horizon_view.set_ranges(not ports.map.terrain.absolute)
	FrameBudget.begin(&"view.cover")
	ports.ui.ground_cover.window = ports.map.window()
	ports.ui.ground_cover.set_catalogue(ports.map.catalogue())
	FrameBudget.end(&"view.cover")
	FrameBudget.begin(&"view.body")
	ports.body_view.forget()
	session_controller.navigator.stop_route(Navigator.RELOADED)
	ports.body.ghost.visible = false
	ports.body_view.confirm_body(ports.session.link_open() and not live.is_empty() and live == first)
	session_controller.update_body_look()
	FrameBudget.end(&"view.body")
	FrameBudget.begin(&"view.minimap")
	committed(result, zones.book)
	var candidates: Array[Dictionary] = result["places"]
	ports.map.take_places(candidates)
	ports.ui.hud.minimap.show_map(ports.map.catalogue(), ports.map.overlay(), candidates)
	FrameBudget.end(&"view.minimap")
	FrameBudget.begin(&"view.zones")
	var zone_rows: ZoneController.Rows = result["zone_rows"]
	zones.prepare(ports.map.catalogue(), zone_rows, ports.map.terrain.surface)
	FrameBudget.end(&"view.zones")
	FrameBudget.begin(&"view.confirm")
	navigator.confirm_room(first, true)
	FrameBudget.end(&"view.confirm")
	FrameBudget.begin(&"view.camera")
	camera_controller.set_view_mode(camera_controller.orbit_mode())
	FrameBudget.end(&"view.camera")
	if not ports.session.game_away().is_empty():
		ports.body_view.confirm_body(false)
		session_controller.update_body_look()
		ports.ui.show_away()
	print("Loaded %d map rooms from %s in %d ms; neighborhood radius %d" % [ports.map.catalogue().room_table.size(),
		ports.map.catalogue().loaded_from, ports.map.catalogue().load_ms, ports.map.window().radius])
	if not ports.start.initial_reference().is_empty() and navigator.resolve_reference(ports.start.initial_reference()).is_empty():
		ports.ui.tell("Requested room was not found.")
	ports.start.set_initial_reference("")
	if not ports.map.overlay().warnings.is_empty(): ports.ui.tell("%d unresolved overlay references." % ports.map.overlay().warnings.size())
	var start_mode: StringName = ports.start.start_view_mode()
	if not start_mode.is_empty():
		ports.start.set_start_view_mode(&"")
		camera_controller.set_view_mode(start_mode)
	FrameBudget.begin(&"view.settle")
	ports.ui.remember_settings()
	ports.ui.update_room_details()
	FrameBudget.end(&"view.settle")
	startup.end("view", {"done": ports.map.catalogue().room_table.size()})
	begin_settling()

func begin_settling() -> void:
	startup.begin("minimap")
	ports.ui.hud.minimap.prepare_map()
	startup.begin("rooms")
	startup.begin("tiles")
	_mask_since_ms = 0
	ready_land_base()
	startup.begin("distant")
	_distant_note = "" if ports.map.window().horizon.building else "the level drawn made at once with the view"
	if ports.map.horizon_view.building:
		startup.begin("horizon")
	elif ports.map.horizon_view.built:
		startup.end("horizon", {"note": "made at once"})
	else:
		startup.skip("horizon", "no landmarks to draw")

func ready_land_base() -> void:
	var window: MapWindow = ports.map.window()
	if not window.horizon.prefetch(ports.map.catalogue(), ports.map.overlay(), window.origin, 0):
		ports.map.terrain.prepare_base(ports.map.catalogue(), window)

func follow_mask_stage() -> void:
	var waits: Vector2i = ports.map.terrain.progress()
	match startup.state_of("mask"):
		"running":
			if _mask_since_ms == 0:
				_mask_since_ms = Time.get_ticks_msec()
			if waits.y == 0:
				startup.end("mask")
			elif Time.get_ticks_msec() - _mask_since_ms >= mask_wait_most_ms:
				startup.skip("mask", "not ready in %d s: the land shows no rooms until it is" % (mask_wait_most_ms / 1000))
			else:
				startup.count("mask", waits.x, waits.y)
		"waiting":
			if waits.y > 0:
				startup.begin("mask")
			elif startup.state_of("distant") in ["done", "skipped"]:
				startup.skip("mask", mask_skipped())

func distant_level_made(made_frame: StringName, made_level: int) -> void:
	if ports.map.catalogue() == null or ports.body_view.current.is_empty() or made_frame != MapLayout.WORLD:
		return
	ports.map.terrain.follow(ports.map.catalogue(), ports.map.window(), ports.body_view.current)
	if made_level == 0:
		ports.map.terrain.prepare_base(ports.map.catalogue(), ports.map.window())
		if ports.map.terrain.progress().y > 0:
			startup.begin("mask")
	if ports.map.window().horizon.frame != made_frame or ports.map.window().horizon.level != made_level:
		return
	var low := Vector2(ports.map.window().horizon.full_minimum.x, ports.map.window().horizon.full_minimum.z)
	var high := Vector2(ports.map.window().horizon.full_maximum.x, ports.map.window().horizon.full_maximum.z)
	ports.body.rig.pan_bounds = Rect2(low, high - low).grow(128)
	ports.body.rig.max_zoom = maxf(12000.0, maxf(high.x - low.x, high.y - low.y) * 2.5)

func settling() -> bool:
	return not ports.map.loading() and startup.settling()

func settle_when_done() -> void:
	startup.settle_if_done(heap_return.give_back.bind(in_fight()))

func give_back_after_fight() -> void:
	if heap_return.waiting and startup.is_settled():
		startup.note_after(HeapReturn.KEY, heap_return.give_back(in_fight()))

func in_fight() -> bool:
	return ports != null and ports.session.gate.in_fight_self()

func watch_startup() -> void:
	startup.view_held = ports.map.loading() and warmup.holding_load()
	startup.world_held = warmup.holding_view()
	if ports.map.window() != null:
		ports.map.window().hold_reach(warmup.holding_view())
		ports.map.window().starting = startup.is_active()
	if warmup.holding_view():
		var window: MapWindow = ports.map.window()
		warmup.view_built(first_view_built(window != null and window.drawn_whole(), land_compiled()), window.created_count if window != null else 0)
	if startup.is_active():
		watch_graphics(startup.note_frame())
		if not _figures_kept and startup.state_of(ModelPreload.STEP) == "running":
			_figures_kept = true
			session_controller.profiles_controller.keep_figures()
		var meshes_ready: bool = true
		if ports.map.window() != null and startup.state_of(ModelPreload.STEP) == "running":
			var kept: Vector2i = KitLoad.kept_in()
			if kept.x >= kept.y:
				ports.map.window().barrier_preload.poll()
				meshes_ready = not ports.map.window().barrier_preload.enabled or ports.map.window().barrier_preload.done
		models_ahead.follow(startup, startup.state_of("rooms") in ["done", "skipped"] and meshes_ready)
		if startup.settling():
			if startup.state_of("minimap") == "running":
				var minimap: Minimap = ports.ui.hud.minimap
				var progress: Vector2i = minimap.preparation_progress()
				if minimap.preparing():
					startup.count("minimap", progress.x, progress.y)
				else:
					startup.end("minimap", {"done": progress.x, "total": progress.y}.merged(minimap.preparation_times))
			if startup.state_of("rooms") == "running":
				var made: int = ports.map.window().created_count
				if ports.map.window().drawn_whole():
					startup.end("rooms", {"done": made, "total": made})
				else:
					startup.count("rooms", made - ports.map.window().waking_count(), made + ports.map.window().pending.size())
			if startup.state_of("tiles") == "running":
				var tiles: RoomFill = RoomFill.of(ports.map.catalogue())
				if tiles.ready():
					startup.end("tiles", {"done": tiles.floors_made, "total": tiles.floors_made,
						"main_usec_by_stage": tiles.spent_usec.duplicate(), "read_ms": tiles.read_ms,
						"props": tiles.props_ahead.counts() if tiles.props_ahead != null else {}, "look_times": tiles.look_times.duplicate(),
						"elapsed_ms": tiles.took_ms, "slices": tiles.slices, "kit_waits": tiles.kit_waits,
						"facts_ms": tiles.facts_ms, "facts_batches": tiles.facts_batches, "processors": OS.get_processor_count(),
						"note": "%d tiles in %d ms%s" % [tiles.tile_count(), tiles.took_ms, tiles.props_ahead.said() if tiles.props_ahead != null else ""]})
				else:
					var made: Vector2i = tiles.progress()
					startup.count("tiles", made.x, made.y)
					startup.tell("tiles", tiles.phase_label())
			if startup.state_of("distant") == "running":
				var distant: Vector2i = ports.map.window().horizon.progress()
				if ports.map.window().horizon.making_any():
					startup.count("distant", distant.x, distant.y)
					if not ports.map.window().horizon.building and not "ground floor" in _distant_note:
						_distant_note += ("; " if not _distant_note.is_empty() else "") + "the ground floor made ahead"
				elif not ports.map.window().horizon.building and ports.map.window().pending.is_empty() and ports.map.window().retiring.is_empty():
					startup.end("distant", {"note": _distant_note})
			follow_mask_stage()
			if startup.state_of("horizon") == "running" and not ports.map.horizon_view.building:
				startup.end("horizon", {"note": "" if ports.map.horizon_view.built else "not built"})
			settle_when_done()
	if not startup.is_active():
		warmup.restore_chunk()
		if _load_held:
			_load_held = false
			Watchdog.done(&"load")
		warmup.start_settled(land_compiled())
		give_back_after_fight()
	startup.poll()

static func first_view_built(rooms_whole: bool, land_done: bool) -> bool:
	return rooms_whole and land_done

func land_compiled() -> bool:
	var terrain: WorldTerrainScript = ports.map.terrain
	return terrain == null or terrain.place == null or terrain.rings.is_empty() or terrain.place.settled()

func mask_skipped() -> String:
	if ports.map.world_surface() == null or not ports.map.world_surface().loaded or ports.map.catalogue() == null or not MapBake.fits(ports.map.world_surface(), ports.map.catalogue()):
		return "no land under this map"
	if ports.map.terrain.visible:
		return "the land in view works its mask out as it is drawn"
	return "nothing to work out ahead"

func watch_graphics(frame_ms: float) -> void:
	startup.follow_graphics(warmup.progress() if warmup.begun else ports.ui.lighting.warm_progress(), frame_ms,
		ports.map.loading())
