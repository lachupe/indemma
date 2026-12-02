# ticket: FIX.150
extends SceneTree

# FIX.150 probe: what closes the view underground at the end of the drawn rooms. Headless, off screen:
# it draws into a hidden compositor and prints the window's state, the distant map's own parameters and
# pictures of several views for a pixel reading. Nothing is written outside --out.
#
#   tools/godot_slot.sh tools/headless_gpu_run.sh --out=/tmp/opencode/fix150 --method=forward_plus \
#       --display=cage --size=1280x800 --timeout=1200 -- --script res://tools/fix150_probe.gd -- \
#       --map=$(tools/store_paths.py map) --room=33

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const RoomSky = preload("res://src/shared/map/room_sky.gd")

## name, yaw in degrees (0 north, positive to the west), the view, and what to hide.
const SHOTS: Array[Dictionary] = [
	{"name": "fpv-west", "yaw": 90.0, "view": "fpv"},
	{"name": "fpv-west-horizon-off", "yaw": 90.0, "view": "fpv", "hide": "horizon"},
	{"name": "fpv-west-surround-off", "yaw": 90.0, "view": "fpv", "hide": "surround"},
	{"name": "fpv-north", "yaw": 0.0, "view": "fpv"},
	{"name": "room-west", "yaw": 90.0, "view": "room"},
]

var app: Node3D
var out: String = HeadlessWorld.scratch().path_join("fix150")

func _initialize() -> void: call_deferred("run")

func say(text: String) -> void:
	print("FIX150 " + text)

func run() -> void:
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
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
		quit(1); return
	var home: String = HeadlessWorld.argument("room", app.body_view.current)
	say("room %s (%s)" % [home, app.catalogue.rooms[home].get("name", "")])
	app.navigator.confirm_room(home, true)
	await settle_window()
	for layer: Node in app.hud.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	report("loaded")
	for shot: Dictionary in SHOTS:
		await take(str(shot["name"]), float(shot["yaw"]), str(shot["view"]), str(shot.get("hide", "")))
	say("done, pictures in %s" % out)
	quit(0)

func settle_window() -> void:
	await HeadlessWorld.drawn_whole(self, app.window, 30.0)
	for _step: int in range(4):
		app.lighting.advance(20.0)
	await create_timer(0.5).timeout

func report(when: String) -> void:
	var window: Node = app.window
	var catalogue: MapCatalogue = app.catalogue as MapCatalogue
	var layout: MapLayout = catalogue.layout
	var home: String = window.current
	say("[%s] current %s frame %s storey %d space %s" % [when, home, str(layout.frame_of(home)),
		layout.storey_of(home), str(layout.space_of(home))])
	say("[%s] window: radius %d eyes %s ceilings %s storey_reach %d reach_for %d views %d pending %d" % [when,
		window.radius, str(window.view_regime()), str(window.roofing.ceilings), window.storey_reach(home),
		window.reach_for(home), window.views.size(), window.pending.size()])
	say("[%s] sky of %s: %s / look %s" % [when, home, RoomSky.sky_of(catalogue, app.overlay, home),
		RoomSky.look_sky_of(catalogue, app.overlay, home)])
	var shown: Dictionary = app.lighting.shown
	for key: String in ["background", "exposure", "darkness", "fog", "fog_color", "ambient", "lantern", "mist"]:
		if shown.has(key): say("[%s] shown[%s] = %s" % [when, key, str(shown[key])])
	say("[%s] darkness() %s darkness_reach(size %s) = %s world_terrain visible %s" % [when,
		str(app.lighting.darkness()), str(app.rig.camera.size),
		str(MapLighting.darkness_reach(app.rig.camera.size)), str(app.world_terrain.visible)])
	var material: ShaderMaterial = window.horizon.material
	for key: String in ["darkness", "reach", "focus", "sky_tint", "lit_share", "world_on"]:
		say("[%s] horizon.%s = %s" % [when, key, str(material.get_shader_parameter(key))])
	say("[%s] horizon: built %s frame %s level %d instances %d visible %s" % [when, str(window.horizon.built),
		str(window.horizon.frame), window.horizon.level, window.horizon.multimesh.instance_count,
		str(window.horizon.visible)])
	say("[%s] surround visible %s children %d" % [when, str(window.surround.visible),
		window.surround.get_child_count()])

func take(name: String, yaw_deg: float, view: String, hide: String) -> void:
	if view == "fpv":
		if not app.first_person: app.camera_controller.set_first_person(true)
		app.fps.pitch = -0.1
		app.fps.yaw = deg_to_rad(yaw_deg)
		app.fps.orient()
	else:
		if app.first_person: app.camera_controller.set_first_person(false)
		app.camera_controller.focus_room()
		app.rig.pitch = 0.8
		app.rig.yaw = 0.0
		app.rig.update_camera()
	app.window.horizon.visible = hide != "horizon"
	app.window.surround.visible = hide != "surround"
	await create_timer(1.5).timeout
	var camera: Camera3D = app.fps.camera if app.first_person else app.rig.camera
	say("[%s] camera at %s looking %s" % [name, str(camera.global_position),
		str(-camera.global_transform.basis.z.normalized())])
	report(name)
	await RenderingServer.frame_post_draw
	var path: String = "%s/%s.png" % [out, name]
	root.get_texture().get_image().save_png(path)
	profile(name, path)
	say("[%s] wrote " % [name] + path)

## The rows' mean brightness across the middle of the frame, and the brightest pixel of each row.
func profile(name: String, path: String) -> void:
	var image: Image = Image.load_from_file(path)
	var width: int = image.get_width()
	var height: int = image.get_height()
	for step: int in range(16):
		var y: int = int(lerpf(0.30, 0.75, float(step) / 15.0) * height)
		var total: float = 0.0
		var most: float = 0.0
		for x: int in range(int(width * 0.25), int(width * 0.75), 4):
			var colour: Color = image.get_pixel(x, y)
			var value: float = (colour.r + colour.g + colour.b) / 3.0 * 255.0
			total += value
			most = maxf(most, value)
		say("[%s] row %4d mean %6.1f max %6.1f" % [name, y, total / float(int(width * 0.5) / 4), most])
