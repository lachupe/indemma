extends RefCounted

# The one headless harness for the tools (ARCH.28; ARCH.21's probe kit, extended): the words after `--`, the overlay
# stack a tool lays over the map, the one loader (the game's own LayoutPipeline sequence) and the boot of the game's
# scene on an OfflineLink with the map loaded. What a tool did by copy (class FakeLink, load("res://scenes/world.tscn")
# and its flags, `while loading: await`, MapSource's tool half) is here once. Nothing under src/ depends on it, and it
# depends on nothing under tests/.

## The overlay file the explorer's begin_load() takes for "none": the shipped layers alone (MapOverlay.stack("")).
const OVERLAY: String = ""
## The baked land (src/shared/map/world_surface.gd), for require_land().
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

# -- The command line -----------------------------------------------------------------------------------------------

## The value of --NAME=VALUE among the words after `--`, or `fallback`; with `bare`, the bare word --NAME gives that.
static func argument(name: String, fallback: String = "", bare: String = "") -> String:
	for entry: String in OS.get_cmdline_user_args():
		if not bare.is_empty() and entry == "--" + name:
			return bare
		if entry.begins_with("--%s=" % name):
			return entry.trim_prefix("--%s=" % name)
	return fallback

## Whether the bare word --NAME is among the words after `--`.
static func flag(name: String) -> bool:
	return ("--" + name) in OS.get_cmdline_user_args()

## The comma-separated list in --NAME=a,b,c (empty items dropped), or `fallback` where --NAME= is not there.
static func list(name: String, fallback: PackedStringArray = []) -> PackedStringArray:
	var text: String = argument(name, "\u0001")
	return fallback if text == "\u0001" else text.split(",", false)

## Every value of --NAME=VALUE among the words after `--`, in order (a tool that takes the option more than once).
static func values(name: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for entry: String in OS.get_cmdline_user_args():
		if entry.begins_with("--%s=" % name):
			found.append(entry.trim_prefix("--%s=" % name))
	return found

## The words after `--` that are not options (do not begin with --), in order.
static func positional() -> PackedStringArray:
	var found: PackedStringArray = []
	for entry: String in OS.get_cmdline_user_args():
		if not entry.begins_with("--"):
			found.append(entry)
	return found

## The words most tools take: {"map": --map= ("" for none), "overlays": the --overlay= files (overlays()), "out": --out=,
## "shipped": whether --shipped is there (the shipped layers alone)}.
static func args() -> Dictionary:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	return {"map": argument("map"), "overlays": overlays(words), "out": argument("out"), "shipped": "--shipped" in words}

## The map named by --map=, or "" with a pushed error when none is named or the file is missing.
static func require() -> String:
	var selected: String = argument("map")
	if selected.is_empty():
		push_error("No map supplied. Add -- --map=/absolute/path/to/map.xml to the command.")
		return ""
	if not FileAccess.file_exists(selected):
		push_error("Map not found: " + selected)
		return ""
	return selected

## Whether this run draws frames, for a tool that takes pictures (FIX.913): under the headless display server the
## engine draws nothing, so RenderingServer.frame_post_draw never comes and a capture awaiting it waits for ever (the
## FEAT.503 sheet capture sat after "Built Bree" until its time ran out). False, with a pushed error naming the way
## that draws (tools/headless_gpu_run.sh), where nothing is drawn. Every tool that awaits frame_post_draw asks this
## first (tests/test_drawn_frames.py).
static func require_drawing(tool: String) -> bool:
	if DisplayServer.get_name() != "headless":
		return true
	push_error("%s takes pictures, and a --headless run draws no frame: run it through tools/headless_gpu_run.sh" % tool)
	return false

## Whether the game `app` (a MapExplorer, its load finished) stands on its baked land, for a tool that measures frames
## (PERF.45): a world whose land failed to load (data/world/height.bin not matching world.json: a pack pulled for another
## commit) draws no land rings, crags or ground and runs far faster, and the game says so only in a warning. The perf
## train of 2026-11-27 measured every "before" point that way and reported the land's cost as a +55 % regression. False,
## with a pushed error naming the land's own error, where there is no fitting land. Every tool that measures frames
## asks this after the load (tests/test_measured_land.py).
static func require_land(app: MapExplorer, tool: String) -> bool:
	var surface: WorldSurfaceScript = app.world_surface
	var why: String = ""
	if surface == null:
		why = "no land was read"
	elif not surface.loaded:
		why = surface.error
	elif not surface.fits(app.catalogue):
		why = "the land was baked for another map"
	if why.is_empty():
		return true
	push_error("%s measures the world on its land, and this load has none (%s): pull the store for this commit (tools/store.sh pull)" % [tool, why])
	return false

## The overlay files named by --overlay=PATH among `arguments` (the words after --), in the order given and each once,
## as paths the project reads (project_path()); `fallback` where none is named.
static func overlays(arguments: PackedStringArray, fallback: Array[String] = []) -> Array[String]:
	var named: Array[String] = []
	for entry: String in arguments:
		if entry.begins_with("--overlay="):
			var path: String = project_path(entry.trim_prefix("--overlay="))
			if not path.is_empty() and not named.has(path):
				named.append(path)
	return named if not named.is_empty() else fallback

## A path as the project reads it: one relative to the project, such as data/overlays/spaces.json, becomes
## res://data/overlays/spaces.json; res://, user:// and absolute paths stay as they are.
## How the overlay is loaded for the command line `arguments`: {"layers": the files laid over the
## shipped layers, "load": the file the game is told to load ("" for the shipped layers alone),
## "adopt": the whole stack to take up after the load where one file cannot say it, else []}. With no
## --overlay and no --shipped it is the game's own overlay (OverlaySchema.GAME_OVERLAY): a capture shows the world as
## the user has it. The tests load the shipped layers alone since 2026-10-01 (OVERLAY).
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

## The layers the game loads with `named` laid over the ones that ship with the project, as MapOverlay.stack() gives them
## for the one file the game edits: each shipped layer that is not itself named, then the named files in order, the last
## laid last. With none, the shipped layers alone; an empty path among them (OVERLAY) names none.
static func stack(named: Array[String]) -> Array[String]:
	var layers: Array[String] = []
	for path: String in MapOverlay.DEFAULTS:
		if not named.has(path):
			layers.append(path)
	for path: String in named:
		if not path.is_empty() and not layers.has(path):
			layers.append(path)
	return layers

## stack() of the one file `over` ("" for none): the shipped layers, then it.
static func layers(over: String = "") -> Array[String]:
	var named: Array[String] = []
	if not over.is_empty():
		named.append(over)
	return stack(named)

# -- The one loader -------------------------------------------------------------------------------------------------

## For load()'s `edited`: the last layer is the one being edited.
const LAST: String = "*"

## Reads the map and `layers` as the game does when it loads, by the game's own sequence (LayoutPipeline.load() and
## commit()): the catalogue, the layers merged in order, the land, the rules' spaces, the water. `edited` says which
## file the pipeline takes as the one being edited: "" for none, LAST for the last layer, or the file's path, which is
## the last layer while it exists and is left out of the layers while it does not (an apply makes it), every other layer
## having to exist; with "" or LAST the pipeline alone says what is missing. The
## check of the hand's prop changes is left out. Main thread. The result holds the WorldSurface the layout's land
## Callable does not keep alive: the caller keeps it as long as it uses the catalogue. `error` says why it failed.
static func load(map_path: String, layers: Array[String], edited: String = "") -> LayoutPipeline.LayoutResult:
	var laid: Array[String] = layers.duplicate()
	var editing: bool = not edited.is_empty()
	if editing and edited != LAST:
		# A named file: it is left out while it does not exist, and every other layer must.
		if not FileAccess.file_exists(edited):
			laid.erase(edited)
			editing = false
		for layer: String in laid:
			if not FileAccess.file_exists(layer):
				var missing := LayoutPipeline.LayoutResult.new()
				missing.error = "Overlay not found: " + layer
				return missing
	var options := LayoutPipeline.Options.new()
	if editing and not laid.is_empty():
		options.edited_path = laid[laid.size() - 1]
	options.check_edits = false
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, laid, options)
	if result.error.is_empty():
		LayoutPipeline.commit(result)
	return result

# -- The boot -------------------------------------------------------------------------------------------------------

## The game's scene in `tree` on `link` (an OfflineLink where none is given), its map and `overlay` loaded: no auto-load,
## nothing written to the player's settings, the readers on the link's clock. Awaited; the scene is the current one.
## A tool's run quits (exit FLOOD_EXIT) once it has raised FLOOD_MOST script errors: a game that failed to build (a script
## that does not parse leaves the explorer without its parts) raises the same error every frame until the tool's own limit,
## and five such probe runs of 2026-12-05 wrote 20-27 GB of log each and filled the test machine's disk. boot() adds it.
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
			# Nothing printed here (a print in a logger can raise again): the tool's last line names why.
			tree.call_deferred("quit", FLOOD_EXIT)
			(func() -> void: push_warning("headless run stopped: %d script errors (a flood; see the first above)" % FLOOD_MOST)).call_deferred()

## Adds the ErrorFlood logger to `tree`, once a run (the tree holds it, as its meta FLOOD_META).
const FLOOD_META: StringName = &"headless_error_flood"

static func guard_errors(tree: SceneTree) -> void:
	if tree.has_meta(FLOOD_META):
		return
	var flood := ErrorFlood.new()
	flood.tree = tree
	tree.set_meta(FLOOD_META, flood)
	OS.add_logger(flood)

static func boot(tree: SceneTree, map_path: String, overlay: String = OVERLAY, link: MumeLink = null) -> Node3D:
	guard_errors(tree)
	var app: MapExplorer = (ResourceLoader.load("res://scenes/world.tscn") as PackedScene).instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	var stand_in: MumeLink = link if link != null else OfflineLink.new()
	app.link.free()
	app.link = stand_in
	tree.root.add_child(app)
	tree.current_scene = app
	# After add_child(): the explorer makes its readers in _ready().
	if stand_in is OfflineLink:
		app.readers.use_clock((stand_in as OfflineLink).clock)
	await tree.process_frame
	app.startup_watch.begin_load(map_path, overlay)
	await settled(tree, app, 0)
	return app

## Waits while the map loads, then `frames` more frames.
static func settled(tree: SceneTree, app: MapExplorer, frames: int = 3) -> void:
	while app.loading:
		await tree.process_frame
	for _frame: int in frames:
		await tree.process_frame

# -- Waiting on the game ----------------------------------------------------------------------------------------------
# Each waits for one named thing; a tool takes the one that is the condition it measures.

## Whether anything is still being built, freed or made: the window's streaming (MapWindow.settled()), the surround's
## mesh, the distant map's level, the land's base worked out ahead, the overlay laid out again, the side tiles out with a worker.
static func busy(app: MapExplorer) -> bool:
	var window: MapWindow = app.window
	if not window.settled() or window.surround.building or window.horizon.building:
		return true
	var sides := window.get_node_or_null(^"SideDraw") as SideDraw
	if sides != null and sides.building():
		return true   # PERF.14: side tiles posed on workers, not yet taken up
	if app.world_terrain.progress().y > 0:
		return true
	return app.document.overlay_worker != null

## Lets the game's frames run until busy() has been false for `quiet_frames` frames running, or `most` frames.
static func settle_quiet(tree: SceneTree, app: MapExplorer, most: int, quiet_frames: int = 30) -> void:
	var quiet: int = 0
	var frames: int = 0
	while frames < most and quiet < quiet_frames:
		await tree.process_frame
		frames += 1
		quiet = 0 if busy(app) else quiet + 1

## FIX.556: why a speed probe must not measure yet, or "" when it may. `warming` is warming_reason() and `draws` the root
## viewport's visible draw calls this frame; with a window that draws (`draws_expected`), a view with no draws is never a
## measurement, it is the shader warm-up's hidden hold (or a camera that sees nothing).
static func empty_view_reason(warming: String, draws: int, draws_expected: bool = true) -> String:
	if not warming.is_empty():
		return warming
	if draws_expected and draws <= 0:
		return "the view has no draws (vis_draws 0): nothing to measure"
	return ""

## What the shader warm-up still does to the first view: "" once it holds neither the load nor the view and has closed.
static func warming_reason(app: MapExplorer) -> String:
	var warmup: ShaderWarmup = app.startup_watch.warmup
	if warmup.holding_view():
		return "the shader warm-up holds the view hidden"
	if warmup.holding_load():
		return "the shader warm-up holds the load"
	if warmup.stage != ShaderWarmup.Stage.OFF and warmup.stage != ShaderWarmup.Stage.CLOSE:
		return "the shader warm-up is at stage %s" % ShaderWarmup.Stage.find_key(warmup.stage)
	return ""

## Frame by frame until the warm-up has ended and the root viewport draws something (VIEWPORT_RENDER_INFO visible draw
## calls), at most `most_seconds` (the warm-up's own cap is 300 s: give a cold start that and more). Returns "" when the
## view can be measured, else the reason it never could; a probe prints it and exits non-zero, it never reports an empty
## view's numbers. Headless (no window to draw into) the draw count is not asked.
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

## Lets `count` frames run.
static func frames(tree: SceneTree, count: int) -> void:
	for _frame: int in count:
		await tree.process_frame

## What a capture or a probe of the land waits for before it reads: four frames, then until the document has nothing to
## lay out, the window has nothing pending and has drawn the whole view (quarter-second steps, `most_seconds` at most),
## then the land's ground worked out and three frames more.
static func settle_ground(tree: SceneTree, app: MapExplorer, most_seconds: float = 120.0) -> void:
	await frames(tree, 4)
	var waited: float = 0.0
	while waited < most_seconds and (app.document.busy() or not app.window.pending.is_empty() or not app.window.drawn_whole()):
		await tree.create_timer(0.25).timeout
		waited += 0.25
	app.world_terrain.settle_ground()
	await frames(tree, 3)

## drawn_whole() and then half a second more, which a capture of the lit sky takes as settled.
static func drawn_and_rested(tree: SceneTree, window: MapWindow, most_seconds: float, rest: float = 0.5) -> void:
	await drawn_whole(tree, window, most_seconds)
	await tree.create_timer(rest).timeout

## Waits in quarter-second timers until the window has drawn the whole view, at most `most_seconds`.
static func drawn_whole(tree: SceneTree, window: MapWindow, most_seconds: float) -> void:
	var waited: float = 0.0
	while waited < most_seconds and not window.drawn_whole():
		await tree.create_timer(0.25).timeout
		waited += 0.25

## Waits, a frame at a time, until the window has drawn the whole view, at most `most_frames` frames.
static func drawn_frames(tree: SceneTree, window: MapWindow, most_frames: int) -> void:
	var waited: int = 0
	while not window.drawn_whole() and waited < most_frames:
		await tree.process_frame
		waited += 1

## Waits in quarter-second steps until the window has drawn the whole view with the view of `room` standing and the
## surround not building, and that has held for `steady` seconds on end, at most `most_seconds`. For the first picture
## in a place whose frame nothing has built yet, which drawn_whole() alone answers before the window took the frame up.
static func view_drawn(tree: SceneTree, app: MapExplorer, room: String, most_seconds: float = 60.0, steady: float = 1.0) -> void:
	var waited: float = 0.0
	var held: float = 0.0
	while waited < most_seconds and held < steady:
		await tree.create_timer(0.25).timeout
		waited += 0.25
		var whole: bool = app.window.drawn_whole() and not app.window.surround.building and app.window.view_of(room) != null
		held = held + 0.25 if whole else 0.0

## The space that holds `room` itself (a tool names a space by a room of it, never by its id; tests/test_support.gd has the
## same for a test): `room` a key (`mume:<id>`, `fp:<fingerprint>`) or a map id; &"" where no space holds it.
static func space_holding(catalogue: MapCatalogue, room: String) -> StringName:
	var layout: MapLayout = catalogue.layout
	var id: String = room
	if not layout.rooms.has(id):
		id = SpaceNesting.resolve_key(layout, room)
		if id.is_empty():
			id = catalogue.room_of_key(room)
	return layout.space_of(id) if layout.rooms.has(id) else &""

## The folder a tool puts what it makes in when none is named: the machine's scratch (run.sh sets TMPDIR to it, tools/machine.sh).
static func scratch() -> String:
	var folder: String = OS.get_environment("TMPDIR")
	return folder if not folder.is_empty() else "/tmp"

## The 1-minute load average from /proc/loadavg as text, "n/a" where it is not told.
static func load_average() -> String:
	var file := FileAccess.open("/proc/loadavg", FileAccess.READ)
	return file.get_line().get_slice(" ", 0) if file != null else "n/a"
