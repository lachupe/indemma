extends SceneTree

# The capture console's runner (FEAT.355): the game booted off-screen once, then a queue of set-up and screenshot commands
# (tools/lib/capture_console.gd for the commands, capture_events.gd for readiness). Run inside a virtual display,
# never on the user's screen (tools/verify_capture.sh does this):
#
#   ./run.sh --display-driver x11 --script tools/capture_console.gd -- --map=$(tools/store_paths.py map) --out=DIR \
#       (--capture-script=FILE | --capture-inbox=DIR) [--overlay=PATH ... | --shipped] [--size=1280x800] [--watchdog=120]
#       [--offline-link]   (for #feed: the game then acts as with a character in it, see run())
#
# --capture-script=FILE: one command a line, "# " or "##" lines are comments; run top to bottom, then the run quits
# (unless #stay). --capture-inbox=DIR: files NNN.cmd (CaptureInbox: in the order of their number, replies in NNN.reply);
# the run ends at #quit. Both: the script first, then the inbox.
# At the start: the HUD and the prop tooltip hidden (#hud show brings them back), noon, a clear sky, nothing
# written to the player's settings, the user's overlay unless --overlay or --shipped.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const REFUSED_SETUP_EXIT_CODE: int = 6
const REPLAYED_SETUP_MARKER: String = "## replayed set-up lines"
const SETUP_VERBS: Array[String] = ["cam", "hour", "season", "weather", "graphics", "size", "hud", "mode", "open", "close",
	"mobs", "ground", "profile", "feed", "discovery", "doors", "hide", "dial", "fine", "atlas", "water", "grid", "accent"]

var app: MapExplorer
var console: CaptureConsole

func _initialize() -> void:
	# FEAT.381: no smoothing of the frame steps, so under --fixed-fps every step is exactly 1/fps from the first frame
	# and the game and shader time of frame N is the same in every run (the engine smooths the first frames otherwise).
	OS.delta_smoothing = false
	Engine.physics_jitter_fix = 0.0
	call_deferred("run")

func run() -> void:
	var out: String = HeadlessWorld.argument("out", "user://capture_console")
	DirAccess.make_dir_recursive_absolute(out)
	var size: PackedStringArray = HeadlessWorld.argument("size", "1280x800").split("x")
	root.size = Vector2i(int(size[0]), int(size[1])) if size.size() == 2 else Vector2i(1280, 800)
	var script_path: String = HeadlessWorld.argument("capture-script")
	var inbox: String = HeadlessWorld.argument("capture-inbox")
	if script_path.is_empty() and inbox.is_empty():
		push_error("Capture console: give --capture-script=FILE or --capture-inbox=DIR")
		quit(1)
		return
	# --fixed-fps is an engine flag (not in OS.get_cmdline_args()): under it every frame's step is exactly the same
	# (frames 9 to 12 compared, clear of any start-up frame).
	var steps: Array[float] = []
	for i: int in 12:
		await process_frame
		steps.append(root.get_process_delta_time())
	var fixed: bool = steps.slice(8).all(func(s: float) -> bool: return s == steps[8])
	if fixed:
		# Shader TIME wraps every SHOT_ALIGN_FRAMES frames, so a shot on such a boundary sees the same TIME in every run
		# (water, waterfalls, sway), whichever boundary each run reached (the renderer reads the setting every frame).
		ProjectSettings.set_setting("rendering/limits/time/time_rollover_secs", CaptureConsole.SHOT_ALIGN_FRAMES * steps[8])
		print("Capture console: fixed step %.4f s (--fixed-fps): shots on a pinned clock" % steps[8])
	else:
		push_warning("Capture console: no --fixed-fps; pictures differ from run to run (FEAT.381)")
	if not HeadlessWorld.apply_preset(root, HeadlessWorld.argument("preset", "")): quit(1); return
	app = HeadlessWorld.open_world(self, "capture_console")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	var offline: OfflineLink = OfflineLink.new() if HeadlessWorld.flag("offline-link") else null
	if offline != null:
		app.link.free()
		app.link = offline
	root.add_child(app)
	if offline != null:
		app.readers.use_clock(offline.clock)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty(): quit(1); return
	var plan: Dictionary = HeadlessWorld.overlay_plan(OS.get_cmdline_user_args())
	for layer: String in HeadlessWorld.stack(plan["layers"]):
		if not FileAccess.file_exists(layer):
			push_error("Overlay not found: " + layer)
			quit(1)
			return
	var booted: int = Time.get_ticks_msec()
	app.startup_watch.begin_load(map_path, str(plan["load"]))
	while app.loading: await process_frame
	if app.catalogue == null or app.world_surface == null or not app.world_surface.loaded:
		push_error("The map or the world surface did not load")
		quit(1)
		return
	if not (plan["adopt"] as Array).is_empty():
		var layers: Array[String] = []
		layers.assign(plan["adopt"])
		var folder: String = BakedFixture.folder_for("capture")
		var why: String = BakedFixture.bake(map_path, "", folder, layers)
		if not why.is_empty():
			push_error(why)
			quit(1)
			return
		await BakedFixture.within(folder, serve.bind(map_path, plan, out, fixed, booted, script_path, inbox, true))
		return
	await serve(map_path, plan, out, fixed, booted, script_path, inbox, false)

func serve(map_path: String, plan: Dictionary, out: String, fixed: bool, booted: int, script_path: String, inbox: String, reload: bool) -> void:
	if reload:
		app.startup_watch.begin_load(map_path, str(plan["load"]))
		while app.loading: await process_frame
	console = CaptureConsole.new(app, self, out)
	console.watchdog_seconds = float(HeadlessWorld.argument("watchdog", "120"))
	console.fixed_step = fixed
	app.render_scale.set_dynamic(RenderScale.dynamic_from(OS.get_cmdline_user_args()) == "on")
	print("Capture console: ready in %d ms" % (Time.get_ticks_msec() - booted))
	for line: String in ["#hud hide", "#hour 12.5", "#weather clear"]:
		var reply: Dictionary = await console.run(line)
		if setup_stops_run(line, reply, false, false):
			_stop_refused_setup(line, reply)
			return
	if not script_path.is_empty():
		var file := FileAccess.open(script_path, FileAccess.READ)
		if file == null:
			push_error("Capture console: no script %s" % script_path)
			quit(1)
			return
		var first_view_seen: bool = false
		var replayed_setup: bool = false
		for line: String in file.get_as_text().split("\n"):
			var text: String = line.strip_edges()
			if text == REPLAYED_SETUP_MARKER:
				replayed_setup = true
				continue
			if CaptureConsole.is_command(text):
				if text.get_slice(" ", 0) == "#view":
					first_view_seen = true
					replayed_setup = false
				var reply: Dictionary = await console.run(text)
				if setup_stops_run(text, reply, first_view_seen, replayed_setup):
					_stop_refused_setup(text, reply)
					return
			if console.quit_asked:
				break
	if not inbox.is_empty() and not console.quit_asked:
		console.stay = true
		await CaptureInbox.new(console, inbox).serve(self)
	print("Capture console: done, pictures in %s" % ProjectSettings.globalize_path(out))
	quit(0)

static func setup_stops_run(line: String, reply: Dictionary, first_view_seen: bool, replayed: bool) -> bool:
	if first_view_seen or replayed or bool(reply.get("ok", true)):
		return false
	var verb: String = line.strip_edges().get_slice(" ", 0).trim_prefix("#")
	return verb in SETUP_VERBS

func _stop_refused_setup(line: String, reply: Dictionary) -> void:
	push_error("Capture console: refused set-up line %s: %s" % [line, str(reply.get("error", ""))])
	quit(REFUSED_SETUP_EXIT_CODE)
