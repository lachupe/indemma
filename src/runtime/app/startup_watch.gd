class_name StartupWatch
extends RefCounted

# The explorer's (src/runtime/app/map_explorer.gd) map load and the watch over what it makes afterwards: the load begun on
# the loader thread (begin_load()), taken up once the monitor lets the view open (finish_load()), and the steps made
# over the frames after it -- the rooms round the body, the distant map, the land's mask, the horizon, the graphics'
# warm-up -- followed for the start-up monitor (StartupMonitor) and its panel. Moved out of the explorer as it was
# (docs/current/architecture.md, "Split files"), with the state only it keeps. The loader thread itself (`worker`) and
# `loading` stay the explorer's, which the rest reads.

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")

## The explorer's ports (Contexts, ARCH.17): the map, the body, the HUD, the session and the load's own state.
var ports: Contexts
## The peers it calls and the monitor it feeds, set once by ExplorerRoot.wire_controllers().
var map_match: MapMatch
var startup: StartupMonitor
var session_controller: SessionController
var navigator: Navigator
var discovery: DiscoveryController
var camera_controller: CameraController
var editor: OverlayEditor
var zones: ZoneController
var mob_panel: MobPanel
var room_menu: RoomMenu

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports

## Lets go of the peers and the ports, which hold the lifecycle that holds this (a cycle otherwise).
func release() -> void:
	map_match = null
	startup = null
	session_controller = null
	navigator = null
	discovery = null
	camera_controller = null
	editor = null
	zones = null
	mob_panel = null
	room_menu = null
	ports = null

## The shader warm-up of the RenderingDevice renderers (ShaderWarmup: the pass and its record of the kinds play
## draws), a node of the explorer's from the first load on.
var warmup := ShaderWarmup.new()

## What the distant map's step says of this load: made at once, the ground floor made ahead (watch_startup()).
var _distant_note: String = ""

func begin_load(path: String, visual_path: String = "") -> void:
	if ports.map.loading(): return
	room_menu.close()
	ports.map.set_loading(true)
	begin_warmup()
	ports.ui.tell("Loading map and overlay…")
	ports.ui.update_status()
	var known_surface: WorldSurfaceScript = ports.map.world_surface()
	# The monitor hears of each step from the loader thread, between the steps (StartupMonitor).
	var monitor: StartupMonitor = startup
	monitor.start_run(path)
	# The layout in the game's order (LayoutPipeline.load()): the map, the overlay's stack under the file edited, the
	# land (read the first time only), the decks and the rooms on the land, the spaces, the raised rooms, the water's
	# way and the check of the hand's changes, each stage told to the monitor. The options are made here and only read
	# on the thread.
	var opts := LayoutPipeline.Options.new()
	opts.edited_path = visual_path
	opts.surface = known_surface
	opts.progress = monitor
	# The region's accents scattered in its rooms, which the overlay asks of the rooms layer (MapOverlay.seeding).
	opts.seeding = RoomSeeding.seeded_items
	# The ground's input (the roads' offsets of level 0 and the level's table), made on the loader thread from the
	# laid-out layout, which the pipeline's layer may not name (LayoutPipeline.Options.ground_prep).
	opts.ground_prep = GroundModel.prepare
	# Its way through the map's shared code run once on the loader thread before the pool takes the stage up
	# (godot#124010; LayoutPipeline.Options.ground_warm).
	opts.ground_warm = GroundModel.warm_stage
	# The ways into the spaces entered by a way up or down, worked out on the thread rather than in finish_load()'s
	# frame: not with Discovery mode on, which the setting says, since the fresh catalogue's is always off until
	# finish_load() configures it. The rules they read are made here first, on this thread (LayoutPipeline.warm()).
	opts.prepare_vertical = not discovery.discovery_enabled()
	opts.edges_read = func(on_map: MapCatalogue, laid: MapLayout, on_overlay: MapOverlay) -> bool:
		var ways: EdgeWays = EdgeWays.read_ahead(on_map, on_overlay, laid)
		if ways == null:
			return false
		SidePieces.read_ahead(ways)
		return true
	# The land's two pictures of the map (the mountains' country, the regions' rock), 180 ms in the view's frame before (PERF.54).
	opts.land_prep = func(on_map: MapCatalogue, laid: MapLayout, on_overlay: MapOverlay, on_surface: WorldSurfaceScript) -> Dictionary:
		return WorldTerrainScript.land_pictures(on_map, laid, on_overlay, on_surface)
	LayoutPipeline.warm()
	ports.start.set_worker(Workers.thread(func() -> Dictionary:
		var none: Array[String] = []
		Prof.begin("map_load")   # the loader thread's whole load, a Tracy zone when profiling (src/shared/core/prof.gd)
		var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(path, none, opts)
		Prof.end("map_load")
		if not laid.error.is_empty():
			return {"error": laid.error}
		laid.overlay.features()
		return {"catalogue": laid.catalogue, "overlay": laid.overlay, "map_path": path, "overlay_path": visual_path,
			"stale": laid.stale, "dead_positions": laid.dead, "surface": laid.surface, "laid": laid,
			"landmarks": MapExplorer.read_places(laid.catalogue)}
	))
	if not ports.start.worker().is_started():
		ports.map.set_loading(false)
		ports.start.set_worker(null)
		ports.ui.tell("Could not start map loader")
		startup.fail("map", ports.ui.notice())
		# No view is coming: the warm-up is told so, and ends (its rest in the tail), else online Play waits on it
		# for the whole session (MapContext.world_ready()).
		warmup.view_opening(null)

## Starts the shader warm-up with the first load (ShaderWarmup.begin(): where it is wanted, once per run), beside the
## loader thread. On Forward+ and Mobile this is the only pass: MapLighting's own, which draws each piece in the frame
## it makes it, is the Compatibility renderer's and never queues there (MapLighting.warm_wanted()).
## What the warm-up compiles beside the shaders of the project's files: MapLighting's (the shaders made in code) and,
## where Graphics > Land detail bakes, the land bake's two variants of the land's shader (LandBake.warm_materials()).
func warm_materials() -> Array[Material]:
	var found: Array[Material] = WarmMaterials.all()
	if GraphicsSettings.live_land_detail() != "off":
		for made: ShaderMaterial in LandBakeScript.warm_materials():
			found.append(made)
	return found

func begin_warmup() -> void:
	if warmup.get_parent() == null:
		warmup.materials_provider = warm_materials
		ports.ui.add_node(warmup)
	# The hold and the chunk this adapter has by default (an Intel one: the hidden hold, a larger chunk), under the flags.
	warmup.adopt_device()
	# The pipeline cache's save chunk for the start (the adapter's, or `--pipeline-cache-chunk`), with the warm-up or
	# without it.
	warmup.raise_chunk()
	warmup.begin()
	# The modes asked for and what the sentinel found of the last start, for the log's graphics line.
	startup.graphics_extra = warmup.graphics_extra()

func finish_load(result: Dictionary) -> void:
	ports.map.set_loading(false)
	startup.view_held = false
	if result.has("error"):
		ports.ui.tell(str(result["error"]))
		ports.ui.update_status()
		# As where the loader could not start: the warm-up ends without a view, so Play is not held behind it.
		warmup.view_opening(null)
		return
	startup.begin("view")
	# On a cold start the view opens with the root's 3D off, until what its rooms are drawn in is compiled.
	warmup.view_opening(ports.ui.viewport())
	FrameBudget.begin(&"view.adopt")
	ports.ui.results.clear()
	var loaded_catalogue: MapCatalogue = result["catalogue"]
	ports.map.set_catalogue(loaded_catalogue)
	# The profile's rooms without a MUME id brought up to this map, which may number them afresh.
	if ports.session.knowledge() != null: ports.session.knowledge().rekey(ports.map.catalogue())
	ports.map.catalogue().discovery.configure(ports.map.catalogue(), ports.session.knowledge().data if ports.session.knowledge() != null else {}, discovery.discovery_enabled())
	# The Zones of the rooms found before count silently (FEAT.6, decision 8).
	zones.count_found(ports.map.catalogue(), ports.session.knowledge())
	mob_panel.discovery_mode = ports.map.catalogue().discovery.enabled
	FrameBudget.end(&"view.adopt")
	var loaded_overlay: MapOverlay = result["overlay"]
	var loaded_map_path: String = result["map_path"]
	var loaded_overlay_path: String = result["overlay_path"]
	ports.map.set_overlay(loaded_overlay)
	ports.map.set_map_path(loaded_map_path)
	ports.map.set_overlay_path(loaded_overlay_path)
	# The spaces entered by a way up or down stand where their two ways meet (LayoutPipeline.commit()): on the main
	# thread, which RoomWays wants, once the layout is the catalogue's and the raised rooms are applied. A result
	# made by hand (the demo studio, the probes) holds no pipeline's result: one is made of what it holds.
	var laid: LayoutPipeline.LayoutResult = result.get("laid")
	if laid == null:
		laid = LayoutPipeline.LayoutResult.new()
		laid.catalogue = ports.map.catalogue()
		laid.overlay = ports.map.overlay()
		laid.layout = ports.map.catalogue().layout
	FrameBudget.begin(&"view.commit")
	LayoutPipeline.commit(laid)
	FrameBudget.end(&"view.commit")
	# The built-in MMapper core's position sync reads this map (FEAT.414); a separate MMapper is told nothing.
	FrameBudget.begin(&"view.link")
	ports.session.link_now().use_map(ports.map.catalogue())
	FrameBudget.end(&"view.link")
	# A new window for the new map, which keeps what was asked of the old one: the grid, and the
	# pile on the floor among what its tooltip names.
	var previous_grid: String = ports.map.window().grid_mode
	var previous_targets: Array[Node3D] = ports.map.window().extra_tooltip_targets
	var previous_mobs: bool = ports.ui.theory_mobs()
	FrameBudget.begin(&"view.window")
	var fresh := MapWindow.new()
	fresh.grid_mode = previous_grid
	fresh.extra_tooltip_targets = previous_targets
	ports.map.replace_window(fresh)
	FrameBudget.end(&"view.window")
	# Game > Mobs where they belong, as it was: before the window's first room is built.
	ports.ui.set_theory_mobs(previous_mobs)
	# The level the load starts on is made over the next frames (MapHorizon.build_level()): the land and the
	# camera's bounds follow it once made.
	ports.map.window().horizon.level_made.connect(distant_level_made)
	var first: String = navigator.resolve_reference(ports.start.initial_reference())
	# A live position outranks the offline default: if MMapper already told us where the
	# player is, starting anywhere else would only be corrected a moment later.
	var live: String = map_match.resolve_room(ports.map.catalogue(), ports.session.last_position()) if not ports.session.last_position().is_empty() else ""
	# With Discovery mode on a room asked for that has not been discovered is not gone to, and without
	# MMapper's word the map opens in the room discovered last, or waits over the land of the first.
	if not first.is_empty() and not ports.map.catalogue().mapped(first): first = ""
	if first.is_empty(): first = live
	if first.is_empty(): first = discovery.latest_discovered()
	if first.is_empty(): first = "1" if ports.map.catalogue().rooms.has("1") else ports.map.catalogue().rooms.keys()[0]
	# The ground floor's rooms as a table, made on the loader thread: the distant map makes its level 0 from it on a worker.
	var ground_input := laid.ground as GroundModel.GroundInput
	ports.map.window().horizon.take_ground(ground_input)
	FrameBudget.begin(&"view.configure")
	ports.map.window().configure(ports.map.catalogue(), ports.map.overlay(), first)
	FrameBudget.end(&"view.configure")
	# The misty places' ground mist reads the hour, the weather's fog and the player's setting there (TODO Y.11).
	ports.map.window().maze_mist.lighting = ports.ui.lighting
	FrameBudget.begin(&"view.horizon")
	ports.map.horizon_view.build(ports.map.catalogue(), ports.map.overlay()) # horizon: once per map, its meshes on a worker
	FrameBudget.end(&"view.horizon")
	# The land around and between the rooms, and the heights the distant map and the horizon
	# stand on: the window and its distant map are new with every map.
	var loaded_surface: WorldSurfaceScript = result.get("surface")
	ports.map.set_world_surface(loaded_surface)
	# Only the map the land was baked for gets it: a made-up map or another world stays as it was.
	var fitting: WorldSurfaceScript = ports.map.world_surface() if ports.map.world_surface() != null and ports.map.world_surface().fits(ports.map.catalogue()) else null
	ports.map.terrain.take_pictures(laid.land_pictures)
	FrameBudget.begin(&"view.terrain")
	ports.map.terrain.configure(fitting, ports.map.window(), [ports.map.window().horizon.material, ports.map.horizon_view.material])
	FrameBudget.end(&"view.terrain")
	# The roads' offsets of level 0, worked out on the loader thread (LayoutResult.ground).
	ports.map.terrain.take_ground(ground_input)
	# With the rooms on the land the mountains are there at every distance; the horizon's own ranges,
	# which sink as they are approached, would only stand beside them.
	ports.map.horizon_view.set_ranges(not ports.map.terrain.absolute)
	FrameBudget.begin(&"view.cover")
	ports.ui.ground_cover.window = ports.map.window()
	ports.ui.ground_cover.set_catalogue(ports.map.catalogue())
	FrameBudget.end(&"view.cover")
	FrameBudget.begin(&"view.body")
	ports.body_view.forget()
	ports.body.ghost.visible = false
	ports.body_view.confirm_body(ports.session.link_open() and not live.is_empty() and live == first)
	session_controller.update_body_look()
	FrameBudget.end(&"view.body")
	FrameBudget.begin(&"view.minimap")
	var places: Dictionary = TypedRead.dict(result, "landmarks") if result.has("landmarks") else MapExplorer.read_places(ports.map.catalogue())
	ports.ui.hud.minimap.registry = ports.map.take_landmarks(places)
	ports.ui.hud.minimap.show_map(ports.map.catalogue(), ports.map.overlay())
	FrameBudget.end(&"view.minimap")
	FrameBudget.begin(&"view.confirm")
	navigator.confirm_room(first, true)
	FrameBudget.end(&"view.confirm")
	# The orbit mode shown, at the tilt and zoom it was left at (the profile's, FEAT.291).
	FrameBudget.begin(&"view.camera")
	camera_controller.set_view_mode(camera_controller.orbit_mode())
	FrameBudget.end(&"view.camera")
	if not ports.session.game_away().is_empty():
		ports.body_view.confirm_body(false)
		session_controller.update_body_look()
		ports.ui.show_away()
	print("Loaded %d map rooms in %d ms; neighborhood radius %d" % [ports.map.catalogue().rooms.size(), ports.map.catalogue().load_ms, ports.map.window().radius])
	ports.ui.tell("Loaded %s in %d ms. Offline exploration." % [ports.map.map_path().get_file(), ports.map.catalogue().load_ms])
	if not ports.start.initial_reference().is_empty() and navigator.resolve_reference(ports.start.initial_reference()).is_empty():
		ports.ui.tell(ports.ui.notice() + (" Requested room was not found."))
	ports.start.set_initial_reference("")
	if not ports.map.overlay().warnings.is_empty(): ports.ui.tell(ports.ui.notice() + (" %d unresolved overlay references." % ports.map.overlay().warnings.size()))
	ports.ui.tell(ports.ui.notice() + (OverlayDocument.stale_notice(TypedRead.dict(result, "stale"))))
	var start_mode: StringName = ports.start.start_view_mode()
	if not start_mode.is_empty():
		ports.start.set_start_view_mode(&"")
		camera_controller.set_view_mode(start_mode)
	FrameBudget.begin(&"view.settle")
	ports.ui.remember_settings()
	editor.forget()
	editor.offer_recovery()
	ports.ui.update_room_details()
	FrameBudget.end(&"view.settle")
	startup.end("view", {"done": ports.map.catalogue().rooms.size()})
	begin_settling()

## The steps made over frames after a load that are already under way once the view is open, begun for the
## monitor; watch_startup() follows them, and the land's mask, which starts with the distant map's ground floor
## (distant_level_made()), to their end. A step with nothing to do ends at once, saying why.
func begin_settling() -> void:
	startup.begin("rooms")
	# The distant map: the level drawn, made over frames where it is large, and then the world's ground floor made
	# ahead where the body is elsewhere (MapWindow.make_distant()), once the rooms round it are built.
	startup.begin("distant")
	_distant_note = "" if ports.map.window().horizon.building else "the level drawn made at once with the view"
	if ports.map.horizon_view.building:
		startup.begin("horizon")
	elif ports.map.horizon_view.built:
		startup.end("horizon", {"note": "made at once"})
	else:
		startup.skip("horizon", "no landmarks to draw")

## A level of the world's distant map made over frames (MapHorizon.make_some()) is there: the land, which draws the
## rooms of level 0 from it and waited for it, comes with it, and the camera's bounds take in the level drawn as
## view_room() sets them.
func distant_level_made(made_frame: StringName, made_level: int) -> void:
	if ports.map.catalogue() == null or ports.body_view.current.is_empty() or made_frame != MapLayout.WORLD:
		return
	ports.map.terrain.follow(ports.map.catalogue(), ports.map.window(), ports.body_view.current)
	# The ground floor made ahead, with the body elsewhere: its land's mask is worked out ahead too.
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

## Whether a map is loaded and the body can move, but what a load makes over frames -- the rooms round the body,
## the distant map, the land's mask, the graphics, the horizon -- is not all made yet, so that a frame may still
## hitch (StartupMonitor). `loading` is over by then.
func settling() -> bool:
	return not ports.map.loading() and startup.settling()

## The start-up progress monitor's frame: the frame's length counted, the steps made over frames followed from
## what they leave in public (MapWindow.pending and drawn_whole(), MapHorizon.progress(), WorldTerrain.progress(), HorizonView.building,
## MapLighting.warm_progress()), the run ended once they are all done, and the panel told what changed.
func watch_startup() -> void:
	# The view waits for the shader warm-up's set (StartupMonitor.may_open_view()); held with its 3D off, it is told
	# when the window's rooms are all built.
	startup.view_held = ports.map.loading() and warmup.holding_load()
	# Nothing is built ahead while the view is held: the warm-up waits for the worker threads to stand still, and the
	# reach's plans run on them (ReachPreload.reach_waits).
	if ports.map.window() != null:
		ports.map.window().hold_reach(warmup.holding_view())
	if warmup.holding_view():
		warmup.view_built(ports.map.window() != null and ports.map.window().drawn_whole())
	if startup.is_active():
		watch_graphics(startup.note_frame())
		if startup.settling():
			if startup.state_of("rooms") == "running":
				# The rooms begun, less those built in steps that are not laid and shown yet (RestingPool.waking).
				var made: int = ports.map.window().created_count
				if ports.map.window().drawn_whole():
					startup.end("rooms", {"done": made, "total": made})
				else:
					startup.count("rooms", made - ports.map.window().waking_count(), made + ports.map.window().pending.size())
			if startup.state_of("distant") == "running":
				var distant: Vector2i = ports.map.window().horizon.progress()
				if ports.map.window().horizon.making_any():
					startup.count("distant", distant.x, distant.y)
					if not ports.map.window().horizon.building and not "ground floor" in _distant_note:
						_distant_note += ("; " if not _distant_note.is_empty() else "") + "the ground floor made ahead"
				# Over once nothing is being made and nothing can start: the ground floor is made ahead only once the
				# window has nothing waiting or retiring, and that is looked at after the rooms in the same frame.
				elif not ports.map.window().horizon.building and ports.map.window().pending.is_empty() and ports.map.window().retiring.is_empty():
					startup.end("distant", {"note": _distant_note})
			match startup.state_of("mask"):
				"running":
					var mask: Vector2i = ports.map.terrain.progress()
					if mask.y > 0:
						startup.count("mask", mask.x, mask.y)
					else:
						startup.end("mask")
				"waiting":
					# Begun by distant_level_made() as the distant map's ground floor is made, or not needed.
					if startup.state_of("distant") in ["done", "skipped"]:
						startup.skip("mask", mask_skipped())
			if startup.state_of("horizon") == "running" and not ports.map.horizon_view.building:
				startup.end("horizon", {"note": "" if ports.map.horizon_view.built else "not built"})
			startup.settle_if_done()
	if not startup.is_active():
		# The start has settled (or failed): the project's own chunk again.
		warmup.restore_chunk()
	startup.poll()

## Why the land's mask was not worked out ahead after this load, in the panel's words.
func mask_skipped() -> String:
	if ports.map.world_surface() == null or not ports.map.world_surface().loaded or ports.map.catalogue() == null or not ports.map.world_surface().fits(ports.map.catalogue()):
		return "no land under this map"
	if ports.map.terrain.visible:
		return "the land in view works its mask out as it is drawn"
	return "nothing to work out ahead"

## Follows the warm-up for the monitor (StartupMonitor.follow_graphics()): ShaderWarmup's where it runs (Mobile, or
## asked for), MapLighting's on Compatibility, or, on Forward+ without one, the pipelines the renderer compiles by
## itself (MapLighting.warm_progress()).
func watch_graphics(frame_ms: float) -> void:
	startup.follow_graphics(warmup.progress() if warmup.begun else ports.ui.lighting.warm_progress(), frame_ms,
		ports.map.loading())
