extends SceneTree

# Pictures of the start-up progress monitor (LoadingPanel) during a map load, beside the profile screen as the
# game's start shows them: a little into the load, as the local spaces are worked out, and while it settles.
# Run inside a virtual display, so nothing opens on the desktop:
#
#   xvfb-run -a -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/startup_capture.gd -- --map=/path/to/arda.xml --out=/tmp/startup [--limit=180]
#
# Saves loading-early.png, loading-spaces.png, loading-details.png (the same with its details open, F12),
# loading-view.png (the frame drawn before the view opens, which stands while the first sight's shaders compile),
# settling.png and settled.png in --out. Nothing is written to the player's
# settings (a test's user:// under run.sh), and the run quits by itself after --limit seconds.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var app: Node3D
var out: String = "user://startup_capture"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "180"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("Start-up capture: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	# At once, as the game's _ready() does: the graphics' warm-up, which starts in the frame after, runs only while a
	# map loads and once per run (MapLighting.warm_up()). The run's log lines go beside the pictures, not into the
	# game's log.
	app.startup.log_path = out + "/startup.jsonl"
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	# The profile screen, as a start with no --profile opens it while the map loads.
	app.profiles_controller.open_profiles()
	var monitor: StartupMonitor = app.startup
	var early: bool = false
	var spaces: bool = false
	var viewed: bool = false
	while app.loading:
		await process_frame
		if not early and monitor.state_of("map") == "done":
			early = true
			await shot("loading-early")
		if not spaces and monitor.state_of("spaces") in ["running", "done"]:
			spaces = true
			await shot("loading-spaces")
			app.loading_panel.toggle_details()
			await shot("loading-details")
			app.loading_panel.toggle_details()
		if not viewed and monitor.state_of("view") == "running":
			viewed = true
			var image: Image = root.get_texture().get_image()
			image.save_png("%s/loading-view.png" % out)
			print("Start-up capture: %s/loading-view.png" % out)
	for i: int in range(3):
		await process_frame
	if monitor.settling():
		await shot("settling")
	while monitor.is_active():
		await process_frame
	await shot("settled")
	print("Start-up capture: %s" % str(monitor.snapshot()["stages"].map(func(row: Dictionary) -> String:
		return "%s %s %s" % [row["id"], row["state"], StartupMonitor.describe(row)])))
	quit(0)

func shot(name: String) -> void:
	await process_frame
	var image: Image = root.get_texture().get_image()
	var path: String = "%s/%s.png" % [out, name]
	image.save_png(path)
	print("Start-up capture: %s" % path)
