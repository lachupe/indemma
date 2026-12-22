extends SceneTree

# Pictures of the sky and the weather, to look at without a session -- and, run inside a
# virtual display, without anything opening on the desktop:
#
#   xvfb-run -a -s "-screen 0 1280x800x24" ./run.sh --script tools/sky_capture.gd -- \
#       --map=$(tools/store_paths.py map) --out=/tmp/sky [--room=<id>] [--only=noon,rain] [--clouds=flat|volumetric]
#
# --clouds: Graphics > Sky clouds for this run only (FEAT.378), the running setting and never the player's file.
#
# Each picture is one of the Sky menu's previews, held until the light has settled, from up to
# five places: the room view the explorer opens with, a low view with the horizon in it, the
# first-person view, the first-person view turned to look at the moon or at a bearing ("sky"),
# and the survey view. The HUD is hidden so the world fills the frame. Nothing is written to
# the player's settings.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

## name, hour, moonlight, sky, fog, Darkness, whether a lightning flash is caught, and the views.
## `moon_preview` is [fullness, waxing] for the Sky menu's moon previews, which pick their own
## hour; `ground` is GroundCover's cover; `look` is where the "sky" view looks: "moon", or a
## compass bearing and a height in degrees.
const SHOTS: Array[Dictionary] = [
	# Soaked ground into the low sun (FEAT.382 B): where the wet land's highlight shows, and the dry view for the same angle.
	{"name": "light-wet-into-sun", "hour": 17.8, "ground": Vector4(0.0, 0.0, 0.0, 1.0), "look": "sun", "views": ["sky"]},
	{"name": "light-wet-sun-ahead", "hour": 17.8, "ground": Vector4(0.0, 0.0, 0.0, 1.0), "look": "sun-ground", "views": ["sky"]},
	{"name": "noon", "hour": 12.5, "views": ["room", "low", "fpv"]},
	{"name": "dawn", "hour": 6.5, "moon": 0.3, "views": ["room", "low", "fpv"]},
	{"name": "dusk", "hour": 18.5, "moon": 0.3, "views": ["room", "low", "fpv"]},
	{"name": "night-moon", "hour": 1.0, "moon": 1.0, "views": ["room", "low", "fpv"]},
	{"name": "night-dark", "hour": 1.0, "views": ["room", "low"]},
	{"name": "cloudy", "hour": 12.5, "sky": "cloudy", "views": ["room", "low"]},
	{"name": "rain", "hour": 12.5, "sky": "rain", "views": ["room", "low", "fpv"]},
	{"name": "storm", "hour": 15.0, "sky": "storm", "views": ["room", "low"]},
	{"name": "storm-flash", "hour": 15.0, "sky": "storm", "flash": true, "views": ["room", "fpv"]},
	{"name": "snow", "hour": 12.5, "sky": "snow", "views": ["room", "low", "fpv"]},
	{"name": "fog-light", "hour": 9.0, "fog": "light", "views": ["room", "low"]},
	{"name": "fog-dense", "hour": 9.0, "fog": "dense", "views": ["room", "low", "fpv"]},
	{"name": "darkness", "hour": 12.5, "darkness": "grow", "views": ["room", "low", "fpv"]},
	{"name": "night-rain", "hour": 1.0, "sky": "rain", "views": ["room"]},
	{"name": "survey-night", "hour": 1.0, "moon": 0.0, "views": ["survey"]},
	{"name": "moon-full", "moon_preview": [1.0, false], "look": "moon", "views": ["sky", "fpv"]},
	{"name": "moon-half", "moon_preview": [0.5, true], "look": "moon", "views": ["sky"]},
	{"name": "moon-crescent", "moon_preview": [0.25, true], "look": "moon", "views": ["sky"]},
	{"name": "moon-waning", "moon_preview": [0.25, false], "look": "moon", "views": ["sky"]},
	{"name": "stars", "hour": 1.0, "look": ["south", 35.0], "views": ["sky"]},
	{"name": "sunset", "hour": 18.6, "look": ["west", 6.0], "views": ["sky"]},
	{"name": "noon-sky", "hour": 12.5, "look": ["south", 25.0], "views": ["sky"]},
	{"name": "cloudy-sky", "hour": 12.5, "sky": "cloudy", "look": ["south", 20.0], "views": ["sky"]},
	{"name": "storm-sky", "hour": 15.0, "sky": "storm", "look": ["east", 15.0], "views": ["sky"]},
	{"name": "storm-sky-flash", "hour": 15.0, "sky": "storm", "flash": true, "look": ["east", 15.0], "views": ["sky"]},
	{"name": "darkness-sky", "hour": 12.5, "darkness": "grow", "look": ["south", 20.0], "views": ["sky"]},
	{"name": "blizzard", "hour": 12.5, "sky": "blizzard", "views": ["room", "fpv"]},
	{"name": "ground-snow", "hour": 12.5, "ground": Vector4(0.4, 0.0, 0.0, 0.0), "views": ["room", "low"]},
	{"name": "ground-deep", "hour": 12.5, "ground": Vector4(1.0, 0.3, 0.9, 0.0), "views": ["room", "fpv"]},
	{"name": "ground-frost", "hour": 8.0, "ground": Vector4(0.0, 0.8, 0.3, 0.0), "views": ["room"]},
	{"name": "ground-ice", "hour": 12.5, "ground": Vector4(0.3, 0.6, 1.0, 0.0), "room": "water", "views": ["room", "low"]},
	{"name": "ground-film", "hour": 12.5, "ground": Vector4(0.0, 0.3, 0.3, 0.0), "room": "water", "views": ["room"]},
	{"name": "ground-wet", "hour": 12.5, "sky": "rain", "ground": Vector4(0.0, 0.0, 0.0, 1.0), "views": ["room", "low"]},
	{"name": "snow-roofs", "hour": 11.0, "ground": Vector4(1.0, 0.2, 0.0, 0.0), "views": ["low", "fpv"]},
	{"name": "snow-some", "hour": 11.0, "ground": Vector4(0.4, 0.0, 0.0, 0.0), "views": ["low"]},
	# The light on woods, grass and ground (FEAT.382), best from a wood's edge (--room): play and map zoom by day and at a low
	# sun, dry and wet, and the first-person view into the low sun and with it behind.
	{"name": "light-noon", "hour": 12.5, "views": ["room", "low", "survey"]},
	{"name": "light-low-sun", "hour": 17.8, "views": ["room", "low", "survey"]},
	{"name": "light-wet-noon", "hour": 12.5, "sky": "rain", "ground": Vector4(0.0, 0.0, 0.0, 1.0), "views": ["room", "low", "survey"]},
	{"name": "light-wet-low-sun", "hour": 17.8, "sky": "cloudy", "ground": Vector4(0.0, 0.0, 0.0, 1.0), "views": ["room", "low"]},
	{"name": "light-into-sun", "hour": 17.8, "look": "sun", "views": ["sky"]},
	{"name": "light-sun-behind", "hour": 17.8, "look": "from-sun", "views": ["sky"]},
]
## `room` "water" takes the picture from a field beside water instead, for the ice.
## The compass for `look`, as the world has it: east is +X, south +Z.
const BEARINGS: Dictionary = {"north": Vector3(0, 0, -1), "south": Vector3(0, 0, 1), "east": Vector3(1, 0, 0), "west": Vector3(-1, 0, 0)}

## The orbit camera's tilt as the explorer starts, which the room and survey views keep.
const ROOM_PITCH: float = 0.8

var app: Node3D
var out: String = "user://sky_capture"
## The room the pictures are taken in, and the one the shots that ask for water use.
var home: String = ""
var water: String = ""
var standing: String = ""

func _initialize() -> void: call_deferred("run")

func run() -> void:
	out = HeadlessWorld.argument("out", out)
	var clouds: String = HeadlessWorld.argument("clouds")
	if clouds in GraphicsSettings.SKY_CLOUDS_CHOICES:
		ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.SKY_CLOUDS_KEY], clouds)
	# --land-light: Graphics > Land light for this run only (FEAT.382 C), never the player's file.
	var land_light: String = HeadlessWorld.argument("land-light")
	if land_light in GraphicsSettings.LAND_LIGHT_CHOICES:
		GraphicsSettings.set_live_land_light(land_light)
	# --lighting-off: the Lighting rows' switches (FEAT.373: SSAO, SSIL, SDFGI) off for this run, whatever the player's file says.
	if not HeadlessWorld.argument("lighting-off", "", "on").is_empty():
		for row: String in GraphicsSettings.LIGHTING_ROWS:
			if GraphicsSettings.LIGHTING_DEFAULTS[row] is bool:
				GraphicsSettings.set_live_lighting(row, false)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 800)
	app = HeadlessWorld.open_world(self, "sky_capture")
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
	var room: String = HeadlessWorld.argument("room", pick_room())
	home = room
	water = pick_water_room()
	print("Sky capture in room %s (%s); water shots in %s" % [room, app.catalogue.room_table.name_of(room), water])
	app.navigator.confirm_room(room, true)
	standing = room
	await HeadlessWorld.drawn_and_rested(self, app.window, 20.0)
	for layer: Node in app.hud.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var only: PackedStringArray = HeadlessWorld.argument("only").split(",", false)
	for shot: Dictionary in SHOTS:
		if not only.is_empty() and not str(shot["name"]) in only: continue
		var wanted: String = water if str(shot.get("room", "")) == "water" and not water.is_empty() else home
		if wanted != standing:
			app.navigator.confirm_room(wanted, true)
			standing = wanted
			await HeadlessWorld.drawn_and_rested(self, app.window, 20.0)
		for view: String in shot["views"]:
			await take(shot, view)
	app.world_clock.stop_preview()
	app.weather.stop_preview()
	app.ground_cover.stop_preview()
	print("Sky capture: done, pictures in %s" % ProjectSettings.globalize_path(out))
	quit(0)

## An outdoor room with open country around it: a field in the Shire, or else any field.
func pick_room() -> String:
	var fallback: String = ""
	for id: String in app.catalogue.room_table.ids():
		if app.catalogue.field(id, "terrain", "") != "FIELD": continue
		if fallback.is_empty(): fallback = id
		if app.catalogue.field(id, "area", "") == "the Shire": return id
	return fallback if not fallback.is_empty() else app.body_view.current

## A field or road beside open water, in the Shire if there is one, for the ice.
func pick_water_room() -> String:
	var fallback: String = ""
	for id: String in app.catalogue.room_table.ids():
		if not app.catalogue.field(id, "terrain", "") in ["FIELD", "ROAD"]: continue
		var beside: bool = false
		for direction: String in ["north", "east", "south", "west"]:
			for other: String in app.catalogue.room_table.leads(id, direction):
				if app.catalogue.room_table.has(other) and app.catalogue.field(other, "terrain", "") in Vocab.terrain("water_still"):
					beside = true
		if not beside: continue
		if fallback.is_empty(): fallback = id
		if app.catalogue.field(id, "area", "") == "the Shire": return id
	return fallback

## Waits for the rooms around the character to be built in detail, or for a while at most.
func take(shot: Dictionary, view: String) -> void:
	frame_view(view)
	if shot.has("moon_preview"):
		var moon: Array = shot["moon_preview"]
		app.world_clock.set_moon_preview(float(moon[0]), bool(moon[1]))
	else:
		app.world_clock.set_preview(float(shot.get("hour", 12.5)), float(shot.get("moon", 0.0)))
	app.weather.set_preview(str(shot.get("sky", "clear")), str(shot.get("fog", "none")),
		str(shot.get("darkness", "none")))
	if shot.has("ground"):
		app.ground_cover.set_preview(shot["ground"])
	else:
		app.ground_cover.stop_preview()
	# Let every easing arrive: the hour, the weather, the Darkness, the doorway blend, the dome's
	# sun and moon, and the snow settling on the floors.
	for step: int in range(3):
		app.lighting.advance(30.0)
		app.ground_cover.advance(30.0)
	if view == "sky":
		look(shot.get("look", ["south", 20.0]))
	app.lighting._next_strike = 1000.0
	# Rain and snow need a moment of real frames to fill the air.
	var wait: float = 2.5 if str(shot.get("sky", "")) == "snow" else 1.2
	await create_timer(wait).timeout
	if bool(shot.get("flash", false)):
		app.lighting._last_strike_msec = -MapLighting.STRIKE_GAP_MSEC
		app.lighting.strike()
		await process_frame
	await RenderingServer.frame_post_draw
	var path: String = "%s/%s_%s.png" % [out, view, shot["name"]]
	root.get_texture().get_image().save_png(path)
	print("  ", path)

## Turns the first-person view to look at the moon, or along a bearing at a height.
func look(where: Variant) -> void:
	var direction: Vector3 = Vector3.FORWARD
	if str(where) == "moon":
		direction = app.lighting.dome.moon_direction
	elif str(where) in ["sun", "from-sun"]:
		# Towards the sun (a light shines along its -Z) a little above the horizon, or away from it, looking a little down.
		var towards: Vector3 = app.lighting.sun.global_transform.basis.z
		var flat := Vector3(towards.x, 0.0, towards.z).normalized() * (1.0 if str(where) == "sun" else -1.0)
		direction = (flat + Vector3.UP * (0.12 if str(where) == "sun" else -0.08)).normalized()
	elif str(where) == "sun-ground":
		# Towards the sun, looking down at the ground ahead, where its highlight on wet land lies.
		var sun_way: Vector3 = app.lighting.sun.global_transform.basis.z
		direction = (Vector3(sun_way.x, 0.0, sun_way.z).normalized() + Vector3.DOWN * 0.45).normalized()
	elif where is Array:
		var bearing: Vector3 = BEARINGS.get(str(where[0]), Vector3.FORWARD)
		var height: float = deg_to_rad(float(where[1]))
		direction = (bearing * cos(height) + Vector3.UP * sin(height)).normalized()
	app.fps.yaw = atan2(-direction.x, -direction.z)
	app.fps.pitch = clampf(asin(clampf(direction.y, -1.0, 1.0)), -FirstPersonView.PITCH_LIMIT, FirstPersonView.PITCH_LIMIT)
	app.fps.orient()

func frame_view(view: String) -> void:
	if view == "fpv" or view == "sky":
		if not app.first_person: app.camera_controller.set_first_person(true)
		if view == "fpv":
			app.fps.pitch = -0.1
			app.fps.orient()
		return
	if app.first_person: app.camera_controller.set_first_person(false)
	app.camera_controller.focus_room()
	# focus_room() keeps the tilt, so every view sets its own.
	app.rig.pitch = ROOM_PITCH
	match view:
		"low":
			app.rig.pitch = 0.3
			app.rig.camera.size = 26.0
		"survey":
			app.rig.camera.size = MapLighting.FAR_ZOOM * 2.5
	app.rig.update_camera()
