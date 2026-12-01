extends SceneTree

# Pictures at eye level of the room's people on the ground (tools/figures_ground_probe.gd measures it): for each room
# asked, the body put there and a crowd sent in, then the view goes to the eyes and the crowd walks to the places ahead
# of them; a picture at each of --times= seconds after the switch (mid-walk, then at rest). Run inside a virtual
# display, so nothing opens on the desktop:
#
#   xvfb-run -a -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/figures_ground_capture.gd -- --map=/path/to/adra.xml --out=DIR --tag=after \
#       [--rooms=8248,8288] [--relief=LAYER.json] [--crowd=10] [--times=0.5,1.0,3.0] [--bearings=0,90] [--pitch=-0.05]
#
# Files: <room>-camera-<tag>.png (the map camera once the crowd stands), <room>-eyes-<bearing>-<seconds>-<tag>.png, for each of --bearings= (degrees, 0 north, 90 east).

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const Probe = preload("res://tools/figures_ground_probe.gd")

var app: Node3D

func _initialize() -> void: call_deferred("run")

func run() -> void:
	create_timer(float(HeadlessWorld.argument("limit", "600"))).timeout.connect(func() -> void: quit(2))
	var out: String = HeadlessWorld.argument("out", "res://build/fg/captures")
	var tag: String = HeadlessWorld.argument("tag", "now")
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.link.attached = false
	app.link.driving = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty(): quit(1); return
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	while app.loading: await process_frame
	if app.catalogue == null: quit(1); return
	for layer: Node in app.hud.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	app.window.tooltip.visible = false
	if not HeadlessWorld.argument("relief").is_empty():
		await Probe.merge_relief(self, app, HeadlessWorld.argument("relief"))
	var times: Array[float] = []
	for word: String in HeadlessWorld.argument("times", "0.5,1.0,3.0").split(",", false):
		times.append(float(word))
	var count: int = int(HeadlessWorld.argument("crowd", "10"))
	for id: String in HeadlessWorld.argument("rooms", "8248,8288").split(",", false):
		if app.first_person: app.camera_controller.set_first_person(false)
		app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
		app.navigator.request_room(id, true)
		await Probe.settle(self, app)
		app.world_clock.set_preview(12.5, 0.0)
		for step: int in range(3):
			app.lighting.advance(30.0)
		var crowd: Array = []
		for k: int in range(mini(count, Probe.CROWD.size())):
			crowd.append({"id": 41 + k, "name": Probe.CROWD[k], "type": "npc"})
		app.link.feed([[Protocol.ROOM_CHARS_SET, crowd]])
		await Probe.still(self, app)
		# The map camera as the game leaves it (its default distance and pitch).
		await create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		var camera_path: String = "%s/%s-camera-%s.png" % [out, id, tag]
		root.get_texture().get_image().save_png(camera_path)
		print("figures_ground_capture: %s" % ProjectSettings.globalize_path(camera_path))
		# Bearings as tools/relief_capture.gd turns the eyes: 270, 0, 90, 180 for west, north, east, south.
		for bearing: String in HeadlessWorld.argument("bearings", "0").split(",", false):
			app.camera_controller.set_first_person(true)
			app.fps.yaw = -deg_to_rad(float(bearing))
			app.fps.pitch = float(HeadlessWorld.argument("pitch", "-0.05"))
			app.fps.orient()
			var started: int = Time.get_ticks_msec()
			for at: float in times:
				var left: float = at - (Time.get_ticks_msec() - started) / 1000.0
				if left > 0.0:
					await create_timer(left).timeout
				await RenderingServer.frame_post_draw
				var path: String = "%s/%s-eyes-%s-%.1f-%s.png" % [out, id, bearing, at, tag]
				root.get_texture().get_image().save_png(path)
				print("figures_ground_capture: %s" % ProjectSettings.globalize_path(path))
			app.camera_controller.set_first_person(false)
			await Probe.still(self, app)
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
	quit(0)
