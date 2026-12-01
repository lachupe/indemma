extends SceneTree

# FEAT.219/220: pictures of the start as the game shows it, offline (an online login cannot be reached without MUME): the
# start window over the map loading, with the loading panel (the shader warm-up's progress) on the screen; the list of
# stored profiles (character selection); character creation; and the map once a profile is played. A synthetic profile
# store, nothing is written to the player's settings. Run inside a virtual display, so nothing opens on the desktop:
#
#   xvfb-run -a -s "-screen 0 1920x1080x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/startup_states_capture.gd -- --map=/path/to/arda.xml --out=/path/out [--size=1280x800] [--limit=240]
#
# Saves start-loading.png, offline-list.png, creation.png, in-game.png in --out.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")

var app: Node3D
var out: String = "user://startup_states"

func _initialize() -> void:
	call_deferred("run")

func shot(name: String) -> void:
	for i: int in range(6):
		await process_frame
	var path: String = "%s/%s.png" % [out, name]
	root.get_texture().get_image().save_png(path)
	print("Startup states: %s" % path)

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "240"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("Startup states: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	var size: PackedStringArray = HeadlessWorld.argument("size", "1280x800").split("x")
	root.size = Vector2i(int(size[0]), int(size[1])) if size.size() == 2 else Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	await process_frame
	app.profiles = ProfileStoreScript.new("user://startup_states_nowhere", false)
	app.profiles.create({"name": "Idwar", "side": "free", "race": "man", "class": "warrior", "mode": "explorer"})
	app.profiles.create({"name": "Woland", "side": "shadow", "race": "orc", "class": "warrior"})
	app.startup.log_path = out + "/startup.jsonl"
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	var start: StartController = app.start_controller
	start.open_start()
	var monitor: StartupMonitor = app.startup
	while app.loading and monitor.state_of("spaces") == "pending":
		await process_frame
	await shot("start-loading")
	start.screen.offline_button.pressed.emit()
	await shot("offline-list")
	start.offline_screen.new_button.pressed.emit()
	await shot("creation")
	app.profile_screen.back_button.pressed.emit()
	await process_frame
	while app.loading or monitor.is_active():
		await process_frame
	start.offline_screen.play_button.pressed.emit()
	await shot("in-game")
	quit(0)
