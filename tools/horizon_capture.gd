extends SceneTree

# Pictures of the horizon (docs/current/water-sky-weather.md, "The horizon") from the first-person view, to look at
# without a session -- and, run inside a virtual display, without anything opening on the desktop:
#
#   xvfb-run -a -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/horizon_capture.gd -- \
#       --map=$(tools/store_paths.py map) --out=/tmp/horizon [--only=noon,rain] [--views=fornost-road]
#       [--baseline] [--limit=90]
#
# Each picture is one of the design's views -- the Road to Fornost at the gate (116640) and thirty
# rooms south of it (116804) looking north, the Sloping Path in the Lhun valley (586) looking west
# and the fields south of the Lhun (383) looking north -- at noon, at dusk, at night and in rain,
# held until the light has settled. --baseline also takes each view with the horizon hidden, to
# compare. The draw calls, primitives and frame time of each view are printed with and without the
# horizon. The HUD is hidden so the world fills the frame, nothing is written to the player's
# settings, and the run quits by itself after --limit seconds whatever happens.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

## name, room, and the compass bearing looked along.
const VIEWS: Array[Dictionary] = [
	{"name": "fornost-gate", "room": "116640", "look": "north"},
	{"name": "fornost-road", "room": "116804", "look": "north"},
	{"name": "lhun-west", "room": "586", "look": "west"},
	{"name": "harlindon-north", "room": "383", "look": "north"},
]
## name, hour, moonlight and sky, as the Sky menu's previews take them.
const SHOTS: Array[Dictionary] = [
	{"name": "noon", "hour": 12.5},
	{"name": "dusk", "hour": 18.5, "moon": 0.3},
	{"name": "night", "hour": 1.0, "moon": 0.6},
	{"name": "rain", "hour": 12.5, "sky": "rain"},
]
## The compass as the first-person view turns: yaw 0 looks north (-Z), and turning right makes it
## smaller.
const YAWS: Dictionary = {"north": 0.0, "west": PI * 0.5, "south": PI, "east": -PI * 0.5}

var app: Node3D
var out: String = "user://horizon_capture"

func _initialize() -> void: call_deferred("run")

func run() -> void:
	# Never left running: a real-window run must close itself.
	var limit: float = float(HeadlessWorld.argument("limit", "90"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("Horizon capture: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 800)
	app = HeadlessWorld.open_world(self, "horizon_capture")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty(): quit(1); return
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading: await process_frame
	if app.catalogue == null:
		push_error("The map did not load")
		quit(1)
		return
	for layer: Node in app.hud.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var view: Node3D = app.horizon_view
	while not view.built: await process_frame
	print("Horizon capture: built in %s; renderer %s on %s" % [view.stats, RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor()])
	var only: PackedStringArray = HeadlessWorld.argument("only").split(",", false)
	var views: PackedStringArray = HeadlessWorld.argument("views").split(",", false)
	var baseline: bool = HeadlessWorld.flag("baseline")
	for place: Dictionary in VIEWS:
		if not views.is_empty() and not str(place["name"]) in views: continue
		app.navigator.confirm_room(str(place["room"]), true)
		await HeadlessWorld.drawn_and_rested(self, app.window, 20.0)
		if not app.first_person: app.camera_controller.set_first_person(true)
		app.fps.yaw = float(YAWS[str(place["look"])])
		app.fps.pitch = -0.02
		app.fps.orient()
		for shot: Dictionary in SHOTS:
			if not only.is_empty() and not str(shot["name"]) in only: continue
			await take(place, shot, true)
			if baseline:
				await take(place, shot, false)
	app.world_clock.stop_preview()
	app.weather.stop_preview()
	print("Horizon capture: done, pictures in %s" % ProjectSettings.globalize_path(out))
	quit(0)

## Waits for the rooms around the character to be built in detail, or for a while at most.
func take(place: Dictionary, shot: Dictionary, with_horizon: bool) -> void:
	app.world_clock.set_preview(float(shot.get("hour", 12.5)), float(shot.get("moon", 0.0)))
	app.weather.set_preview(str(shot.get("sky", "clear")), str(shot.get("fog", "none")), "none")
	for step: int in range(3):
		app.lighting.advance(30.0)
	app.lighting._next_strike = 1000.0
	var view: Node3D = app.horizon_view
	await create_timer(1.2).timeout
	view.visible = with_horizon
	# The frame counters: a few frames' worth, after the switch has reached the renderer.
	for i: int in range(3): await process_frame
	var calls: float = 0.0
	var primitives: float = 0.0
	var started: int = Time.get_ticks_usec()
	var frames: int = 10
	for i: int in range(frames):
		await RenderingServer.frame_post_draw
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var frame_ms: float = (Time.get_ticks_usec() - started) / 1000.0 / frames
	var shown: PackedStringArray = []
	for key: String in view.pieces:
		if view.pieces[key].visible: shown.append(key)
	if view.relief.visible: shown.append("relief")
	var path: String = "%s/%s_%s%s.png" % [out, place["name"], shot["name"], "" if with_horizon else "_without"]
	root.get_texture().get_image().save_png(path)
	view.show_chosen()
	print("  %s  draw calls %.0f, primitives %.0f, %.1f ms/frame, horizon %s" % [path, calls / frames, primitives / frames, frame_ms,
		", ".join(shown) if with_horizon else "hidden"])
