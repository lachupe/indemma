extends RefCounted


const OVERLAY: String = ""
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")


static func argument(name: String, fallback: String = "", bare: String = "") -> String:
	for entry: String in OS.get_cmdline_user_args():
		if not bare.is_empty() and entry == "--" + name:
			return bare
		if entry.begins_with("--%s=" % name):
			return entry.trim_prefix("--%s=" % name)
	return fallback

static func flag(name: String) -> bool:
	return ("--" + name) in OS.get_cmdline_user_args()

static func list(name: String, fallback: PackedStringArray = []) -> PackedStringArray:
	var text: String = argument(name, "\u0001")
	return fallback if text == "\u0001" else text.split(",", false)

static func values(name: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for entry: String in OS.get_cmdline_user_args():
		if entry.begins_with("--%s=" % name):
			found.append(entry.trim_prefix("--%s=" % name))
	return found

static func positional() -> PackedStringArray:
	var found: PackedStringArray = []
	for entry: String in OS.get_cmdline_user_args():
		if not entry.begins_with("--"):
			found.append(entry)
	return found

static func args() -> Dictionary:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	return {"map": argument("map"), "overlays": overlays(words), "out": argument("out"), "shipped": "--shipped" in words}

static func require() -> String:
	var selected: String = argument("map")
	if selected.is_empty():
		push_error("No map supplied. Add -- --map=<a map seed folder, data/map> to the command.")
		return ""
	if not MapSeed.is_seed(selected):
		push_error("Map not found: " + selected)
		return ""
	return selected

static func require_drawing(tool: String) -> bool:
	if DisplayServer.get_name() != "headless":
		return true
	push_error("%s takes pictures, and a --headless run draws no frame: run it through tools/headless_gpu_run.sh" % tool)
	return false

static func require_land(app: MapExplorer, tool: String) -> bool:
	var surface: WorldSurfaceScript = app.world_surface
	var why: String = ""
	if surface == null:
		why = "no land was read"
	elif not surface.loaded:
		why = surface.error
	elif not MapBake.fits(surface, app.catalogue):
		why = "the land was baked for another map"
	if why.is_empty():
		return true
	push_error("%s measures the world on its land, and this load has none (%s): pull the store for this commit (tools/store.sh pull)" % [tool, why])
	return false

static func overlays(arguments: PackedStringArray, fallback: Array[String] = []) -> Array[String]:
	var named: Array[String] = []
	for entry: String in arguments:
		if entry.begins_with("--overlay="):
			var path: String = project_path(entry.trim_prefix("--overlay="))
			if not path.is_empty() and not named.has(path):
				named.append(path)
	return named if not named.is_empty() else fallback

static func overlay_plan(arguments: PackedStringArray) -> Dictionary:
	var layers: Array[String] = overlays(arguments)
	if layers.is_empty() and not "--shipped" in arguments:
		layers = [OverlaySchema.GAME_OVERLAY]
	var adopt: Array[String] = []
	if layers.size() > 1:
		adopt = stack(layers)
	return {"layers": layers, "load": layers[0] if layers.size() == 1 else "", "adopt": adopt}

static func project_path(path: String) -> String:
	var trimmed: String = path.strip_edges()
	if trimmed.is_empty():
		return ""
	return "res://" + trimmed.trim_prefix("./") if trimmed.is_relative_path() else trimmed

static func stack(named: Array[String]) -> Array[String]:
	var layers: Array[String] = []
	for path: String in MapOverlay.shipped():
		if not named.has(path):
			layers.append(path)
	for path: String in named:
		if not path.is_empty() and not layers.has(path):
			layers.append(path)
	return layers

static func layers(over: String = "") -> Array[String]:
	var named: Array[String] = []
	if not over.is_empty():
		named.append(over)
	return stack(named)


static func load(map_path: String, layers: Array[String], edited: String = "", seeding: Callable = Callable()) -> BakedMapLoad.Loaded:
	var laid: Array[String] = layers.duplicate()
	var editing: bool = not edited.is_empty()
	if editing and not FileAccess.file_exists(edited):
		laid.erase(edited)
		editing = false
	for layer: String in laid:
		if not FileAccess.file_exists(layer):
			var missing := BakedMapLoad.Loaded.new()
			missing.error = "Overlay not found: " + layer
			return missing
	var options := BakedMapLoad.Options.new()
	options.seeding = seeding
	if shipped(laid):
		var loaded: BakedMapLoad.Loaded = BakedMapLoad.open_map(map_path, options)
		if loaded.error.is_empty():
			return committed(loaded)
		var baked: Dictionary = OverlayCompiled.read(loaded.catalogue.bake_folder)
		if not OverlayCompiled.malformed(baked).is_empty() or OverlayCompiled.made_for(loaded.catalogue, baked):
			return loaded
	var made: Dictionary = BakedFixture.world(map_path, laid, edited if editing else "")
	if made.has("error"):
		var refused := BakedMapLoad.Loaded.new()
		refused.error = str(made["error"])
		return refused
	options.folder = str(made["folder"])
	return committed(BakedMapLoad.open_map(map_path, options))

static func shipped(laid: Array[String]) -> bool:
	var given: PackedStringArray = []
	for layer: String in laid:
		given.append(ProjectSettings.globalize_path(project_path(layer)).simplify_path())
	var own: PackedStringArray = []
	for layer: String in MapOverlay.shipped():
		own.append(ProjectSettings.globalize_path(layer).simplify_path())
	return given == own

static func committed(loaded: BakedMapLoad.Loaded) -> BakedMapLoad.Loaded:
	if loaded.error.is_empty():
		BakedMapLoad.commit(loaded.overlay)
	return loaded


const FLOOD_MOST: int = 200
const FLOOD_EXIT: int = 3

class ErrorFlood extends Logger:
	var tree: SceneTree
	var script_errors: int = 0
	var _mutex: Mutex = Mutex.new()
	var _quitting: bool = false

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_SCRIPT:
			return
		_mutex.lock()
		script_errors += 1
		var quit_now: bool = script_errors >= FLOOD_MOST and not _quitting
		if quit_now:
			_quitting = true
		_mutex.unlock()
		if quit_now and tree != null:
			tree.call_deferred("quit", FLOOD_EXIT)
			(func() -> void: push_warning("headless run stopped: %d script errors (a flood; see the first above)" % FLOOD_MOST)).call_deferred()

const FLOOD_META: StringName = &"headless_error_flood"

static func guard_errors(tree: SceneTree) -> void:
	if tree.has_meta(FLOOD_META):
		return
	var flood := ErrorFlood.new()
	flood.tree = tree
	tree.set_meta(FLOOD_META, flood)
	OS.add_logger(flood)

const ScriptCompiles = preload("res://tools/lib/script_compiles.gd")
const WORLD_SCENE: String = "res://scenes/world.tscn"

static func open_scene(tree: SceneTree, tool: String, path: String) -> Node:
	guard_errors(tree)
	var packed: PackedScene = load(path) as PackedScene
	var broken: PackedStringArray = ScriptCompiles.loaded_and_broken()
	if packed != null and broken.is_empty():
		return packed.instantiate()
	if packed == null:
		push_error("%s: the scene %s does not load, so the run stops" % [tool, path])
	else:
		push_error("%s: the scripts %s loads do not compile (%d broken, first %s): the scene would run without them, so the run stops" % [
			tool, path, broken.size(), broken[0]])
	tree.quit(1)
	return null

static func open_world(tree: SceneTree, tool: String) -> MapExplorer:
	return open_scene(tree, tool, WORLD_SCENE) as MapExplorer

static func stopped(tree: SceneTree) -> void:
	while true:
		await tree.process_frame

static func boot(tree: SceneTree, map_path: String, overlay: String = OVERLAY, link: MumeLink = null) -> Node3D:
	var app: MapExplorer = open_world(tree, (tree.get_script() as Script).resource_path.get_file().get_basename())
	if app == null:
		await stopped(tree)
	app.auto_load = false
	app.persist_settings = false
	var stand_in: MumeLink = link if link != null else OfflineLink.new()
	app.link.free()
	app.link = stand_in
	tree.root.add_child(app)
	tree.current_scene = app
	if stand_in is OfflineLink:
		app.readers.use_clock((stand_in as OfflineLink).clock)
	await tree.process_frame
	app.startup_watch.begin_load(map_path, overlay)
	await settled(tree, app, 0)
	return app

static func settled(tree: SceneTree, app: MapExplorer, frames: int = 3) -> void:
	while app.loading:
		await tree.process_frame
	for _frame: int in frames:
		await tree.process_frame


static func busy(app: MapExplorer) -> bool:
	return app.window.building() or app.world_terrain.progress().y > 0

static func settle_quiet(tree: SceneTree, app: MapExplorer, most: int, quiet_frames: int = 30) -> void:
	var quiet: int = 0
	var frames: int = 0
	while frames < most and quiet < quiet_frames:
		await tree.process_frame
		frames += 1
		quiet = 0 if busy(app) else quiet + 1

static func apply_preset(root: Window, name: String, cascades: int = 0) -> bool:
	if name.is_empty():
		return true
	var own: String = OS.get_environment("INDEMMA_TOUR_DATA")
	if own.is_empty() or not OS.get_user_data_dir().begins_with(own):
		push_error("apply_preset: only in the run's own user:// (INDEMMA_TOUR_DATA)")
		return false
	if not GraphicsSettings.store_preset(name):
		push_error("apply_preset: no preset " + name)
		return false
	if cascades > 0 and not GraphicsSettings.write_cascades(cascades):
		push_error("apply_preset: shadow cascades not written")
		return false
	RenderScale.choose(root, float(argument("scale", str(GraphicsSettings.PRESETS[name]["scale"]))))
	print("PRESET %s %s cascades=%d" % [name, JSON.stringify(GraphicsSettings.PRESETS[name]), GraphicsSettings.live_cascades()])
	return true

static func empty_view_reason(warming: String, draws: int, draws_expected: bool = true) -> String:
	if not warming.is_empty():
		return warming
	if draws_expected and draws <= 0:
		return "the view has no draws (vis_draws 0): nothing to measure"
	return ""

static func warming_reason(app: MapExplorer) -> String:
	var warmup: ShaderWarmup = app.startup_watch.warmup
	if warmup.holding_view():
		return "the shader warm-up holds the view hidden"
	if warmup.holding_load():
		return "the shader warm-up holds the load"
	if warmup.stage != ShaderWarmup.Stage.OFF and warmup.stage != ShaderWarmup.Stage.CLOSE:
		return "the shader warm-up is at stage %s" % ShaderWarmup.Stage.find_key(warmup.stage)
	return ""

static func await_drawn_view(tree: SceneTree, app: MapExplorer, most_seconds: float = 480.0) -> String:
	var until: int = Time.get_ticks_msec() + int(most_seconds * 1000.0)
	var expected: bool = DisplayServer.get_name() != "headless"
	var reason: String = "not started"
	while Time.get_ticks_msec() < until:
		await tree.process_frame
		var draws: int = int(RenderingServer.viewport_get_render_info(tree.root.get_viewport_rid(),
			RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		reason = empty_view_reason(warming_reason(app), draws, expected)
		if reason.is_empty():
			return ""
	return "%s, after %.0f s" % [reason, most_seconds]

static func frames(tree: SceneTree, count: int) -> void:
	for _frame: int in count:
		await tree.process_frame

static func settle_ground(tree: SceneTree, app: MapExplorer, most_seconds: float = 120.0) -> void:
	await frames(tree, 4)
	if not is_instance_valid(app):
		return
	var waited: float = 0.0
	while waited < most_seconds and (not app.window.pending.is_empty() or not app.window.drawn_whole()):
		await tree.create_timer(0.25).timeout
		waited += 0.25
		if not is_instance_valid(app):
			return
	app.world_terrain.settle_ground()
	await frames(tree, 3)

static func drawn_and_rested(tree: SceneTree, window: MapWindow, most_seconds: float, rest: float = 0.5) -> void:
	await drawn_whole(tree, window, most_seconds)
	await tree.create_timer(rest).timeout

static func drawn_whole(tree: SceneTree, window: MapWindow, most_seconds: float) -> void:
	var waited: float = 0.0
	while waited < most_seconds and not window.drawn_whole():
		await tree.create_timer(0.25).timeout
		waited += 0.25

static func drawn_frames(tree: SceneTree, window: MapWindow, most_frames: int) -> void:
	var waited: int = 0
	while not window.drawn_whole() and waited < most_frames:
		await tree.process_frame
		waited += 1

static func view_drawn(tree: SceneTree, app: MapExplorer, room: String, most_seconds: float = 60.0, steady: float = 1.0) -> void:
	var waited: float = 0.0
	var held: float = 0.0
	while waited < most_seconds and held < steady:
		await tree.create_timer(0.25).timeout
		waited += 0.25
		var whole: bool = app.window.drawn_whole() and not app.window.surround.building \
			and (not room in app.window.desired or app.window.view_of(room) != null)
		held = held + 0.25 if whole else 0.0

static func space_holding(catalogue: MapCatalogue, room: String) -> StringName:
	var layout: MapLayout = catalogue.layout
	var id: String = room
	if not layout.room_table.has(id):
		id = MapLayout.resolve_key(layout, room)
		if id.is_empty():
			id = catalogue.room_of_key(room)
	return layout.space_of(id) if layout.room_table.has(id) else &""

static func scratch() -> String:
	var folder: String = OS.get_environment("TMPDIR")
	return folder if not folder.is_empty() else "/tmp"

static func load_average() -> String:
	var file := FileAccess.open("/proc/loadavg", FileAccess.READ)
	return file.get_line().get_slice(" ", 0) if file != null else "n/a"
