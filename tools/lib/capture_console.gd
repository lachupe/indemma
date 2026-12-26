class_name CaptureConsole
extends RefCounted

# The capture console (FEAT.355): one running client takes a queue of set-up and screenshot commands, so one boot makes
# many pictures. Each command is a line of the `#` family; each answers one JSON line (reply()), printed with the prefix
# "Capture: " and handed to `replied` for a live channel. Readiness comes from CaptureEvents (the engine's own state, read
# once a frame), never from a clock; the watchdog only gives up when nothing has moved for `watchdog_seconds`.
#
#   #goto ROOM [toward ROOM2 SHARE]       the body in the room (map id or key); a frame of a walk toward ROOM2
#   #cam orbit BEARING PITCH SIZE         the orbit camera (bearing in degrees, 0 north, 90 east; pitch in radians)
#   #cam pose X Y Z BEARING DOWN         the orbit camera as a player's request recorded it (position in the display frame,
#                                         heading in degrees, looking down in degrees): the angles as recorded, the zoom from
#                                         the eye's distance to what the camera follows
#   #cam eyes BEARING [PITCH]             the character's eyes; #cam side DIR (facing a side, a little down)
#   #cam outside DIR [DISTANCE [ASIDE]]   the eyes outside that side looking back at it; #cam overview
#   #cam prop KIND / look DIRECTION       the eyes on the room's first prop of a kind (sign_trade) or on its way to
#                                         another storey (FarWays: up, down)
#   #cam way up|down                      the eyes on the room's own way up or down, aimed at its opening (FEAT.499)
#   #cam high / third / first             the view modes; #cam cut on|off (the land's cut along the sight line)
#   #hour H [MOON 0-1], #season NAME|default, #weather NAME [FOG none|light|dense [DARKNESS none|grow]],
#   #graphics ROW VALUE (a Lighting row, this run only)  the sky and the ground (the ground cover worked through to the new state)
#   #live                                 the game's own clock and weather again (the previews of #hour and #weather off)
#   #size WxH                             the picture's size
#   #shot NAME [ui] [png|jpg [QUALITY]] [crop X Y W H]   waits for settled (`ui`: only for the interface's laid-out
#                                         frame, ui_settled), then saves under the output folder
#   #view NAME:ROOM:CAMERA:...            one view spec (name:room:camera:...): goto, camera and shot
#   #wait EVENT [EVENT ...] [TIMEOUT]     until each event fired after the last command; #wait frames N
#   #on EVENT COMMAND                     a command run when the event fires; #on clear
#   #hud hide|show                        the interface's layers; #echo TEXT; #stay; #quit
#   #open inventory|map|zone KEY|shop KEEPER|guild KEEPER|settings [TAB]|room details|keys|menu (the Game menu)|program
#                                         (the data collection program's dialog)
#   #close all                            every open dialog (DialogStack) and window (AcceptDialog, popups), the large
#                                         map, the trade windows
#   #mobs theory|off                      Game > Mobs where they belong (RoomMobs) on or off
#   #ground NAME[, NAME ...]|off          what lies in the room, as MMapper.Room.Contents names it (the heap, its pictures,
#                                         the fixtures), laid again after every #goto/#view until #ground off (FIX.347)
#   #profile NAME|FOLDER                  play that profile (a folder is copied into user://profiles first)
#   #feed FILE                            MUME/MMapper packages ([name, payload], a JSON list or one a line) into the
#                                         offline link only (tools/capture_console.gd --offline-link; the game then acts as
#                                         with a character in it: no theory mobs, the game's clock over #hour)
#   #discovery on|off                     the profile's Discovery mode
#   #doors open|shut                      every door of the rooms built drawn open (each #shot opens those built since)
#   #hide, #dial, #fine, #atlas, #water, #grid, #accent, #stats, #dump   diagnostics: tools/lib/capture_looks.gd
#
# Not yet (FEAT.355's later steps): #clock, #anim.

signal replied(line: String)
signal frame_drawn

const PREFIX: String = "Capture: "
const SIDES: Array[String] = ["north", "east", "south", "west"]
## How many times #shot draws a near-black picture again and the frames before each.
const BLACK_RETRIES: int = 4
## FEAT.381: under a fixed step (--fixed-fps) a #shot snaps the camera onto its target and waits until the engine's
## frame count is a multiple of this; the runner makes shader TIME wrap at the same period, so two runs shoot at the same
## shader time (water, sway) and the same frame-indexed shadow noise (240 is a multiple of 16), though each needed
## another number of frames to settle. 240 frames are 8 s at 30 fps.
const SHOT_ALIGN_FRAMES: int = 240
const BLACK_WAIT_FRAMES: int = 90
const HIDDEN_FRAMES: int = 3

var app: MapExplorer
var tree: SceneTree
var events: CaptureEvents
## Where #shot writes; nothing is written anywhere else.
var out: String = ""
## Seconds with nothing moving before a wait gives up and says what is still busy.
var watchdog_seconds: float = 120.0
## #stay asked: a script's end does not quit.
var stay: bool = false
## #quit asked.
var quit_asked: bool = false
var hooks: Array[Dictionary] = []
var _hooked: Array[String] = []
var _id: int = 0
var _spots: Dictionary = {}
## #doors open asked: each #shot opens the doors of the rooms built since.
var doors_open: bool = false
## The run has a fixed step (--fixed-fps), set by the runner: shots are aligned to SHOT_ALIGN_FRAMES.
var fixed_step: bool = false
var looks: CaptureLooks
## #ground's objects ({"name": ...} rows), laid in every room the body is set down in; empty for none.
var _ground_rows: Array = []

func _init(explorer: MapExplorer, scene_tree: SceneTree, folder: String) -> void:
	app = explorer
	tree = scene_tree
	out = folder
	events = CaptureEvents.new(app)
	looks = CaptureLooks.new(app)
	events.fired.connect(_on_event)
	tree.process_frame.connect(events.poll)
	# Polled only while the game stands: a test frees its explorer, and the hub must not read a freed one.
	app.tree_exiting.connect(func() -> void:
		if tree.process_frame.is_connected(events.poll):
			tree.process_frame.disconnect(events.poll))

## Whether `line` is a command (a comment is "# " or "##" first, or empty).
static func is_command(line: String) -> bool:
	var text: String = line.strip_edges()
	return text.begins_with("#") and not text.begins_with("# ") and not text.begins_with("##") and text.length() > 1

## Runs one command line and returns its reply (also printed and handed to `replied`), then any hooks it fired.
func run(line: String) -> Dictionary:
	var result: Dictionary = await _run_one(line)
	while not _hooked.is_empty():
		await _run_one(_hooked.pop_front())
	return result

func _run_one(line: String) -> Dictionary:
	_id += 1
	var text: String = line.strip_edges()
	var started: int = Time.get_ticks_msec()
	var reply: Dictionary = {"id": _id, "cmd": text, "ok": true}
	var words: PackedStringArray = text.split(" ", false)
	var verb: String = words[0].trim_prefix("#") if not words.is_empty() else ""
	var args: PackedStringArray = words.slice(1)
	var error: String = ""
	match verb:
		"goto": error = await _goto(args)
		"cam": error = _cam(args)
		"hour": error = _hour(args)
		"season": error = _season(args)
		"weather": error = _weather(args)
		"live": error = _live()
		"graphics": error = _graphics(args)
		"size": error = _size(args)
		"shot": error = await _shot(args, reply)
		"view": error = await _view(args, reply)
		"wait": error = await _wait(args, reply)
		"on": error = _on(args, text)
		"hud": error = _hud(args)
		"mode": error = app.hud.set_view_mode(args[0] if not args.is_empty() else "", false)
		"open": error = _open(args)
		"close": error = _close(args)
		"mobs": error = _mobs(args)
		"ground": error = _ground_objects(text)
		"profile": error = _profile(args)
		"feed": error = _feed(args)
		"discovery": error = _discovery(args)
		"doors": error = _doors(args)
		"hide": error = looks.hide(args)
		"dial": error = looks.dial(args)
		"fine": error = looks.fine(args)
		"atlas": error = looks.atlas(args)
		"water": error = looks.water(args)
		"grid": error = looks.grid(args)
		"accent": error = looks.accent(args)
		"shell": error = looks.shell(args, reply)
		"stats": await looks.stats(tree, maxi(1, int(args[0])) if not args.is_empty() else 10, reply)
		"dump":
			var dumped: Variant = looks.dump(args)
			if dumped is String:
				error = dumped
			else:
				reply["lines"] = dumped
		"echo": reply["text"] = " ".join(args)
		"stay": stay = true
		"quit": quit_asked = true
		_: error = "unknown command %s" % verb
	if not error.is_empty():
		reply["ok"] = false
		reply["error"] = error
	reply["ms"] = Time.get_ticks_msec() - started
	reply["settled"] = events.summary()
	var json: String = JSON.stringify(reply)
	print(PREFIX + json)
	replied.emit(json)
	return reply

func _on_event(event: String, data: Dictionary) -> void:
	var line: Dictionary = {"event": event}
	line.merge(data)
	var json: String = JSON.stringify(line)
	print(PREFIX + json)
	replied.emit(json)
	for hook: Dictionary in hooks:
		if str(hook["event"]) == event:
			_hooked.append(str(hook["command"]))

func room_of(name: String) -> String:
	if app.catalogue.room_table.has(name):
		return name
	var id: String = app.catalogue.room_of_key(name)
	return id if app.catalogue.room_table.has(id) else ""

func _goto(args: PackedStringArray) -> String:
	if args.is_empty():
		return "#goto needs a room"
	var id: String = room_of(args[0])
	if id.is_empty():
		return "no room %s" % args[0]
	if app.first_person:
		app.camera_controller.set_first_person(false)
	events.room = id
	app.navigator.confirm_room(id, true)
	events.mark()
	var error: String = await wait_for(["goto_done", "rooms_ready"])
	if error.is_empty() and not _ground_rows.is_empty():
		app.room_objects.take_contents(_ground_rows)
	if error.is_empty() and args.size() >= 4 and args[1] == "toward":
		error = between(id, room_of(args[2]), float(args[3]))
		events.mark()
	return error

## The figure SHARE of the way from the room's spot to the same spot in `toward` (a frame of a walk).
func between(here: String, toward: String, share: float) -> String:
	if not app.window.views.has(here) or not app.window.views.has(toward):
		return "no room %s drawn beside %s" % [toward, here]
	if not _spots.has(here):
		_spots[here] = app.actor.global_position
	var from: Vector3 = _spots[here]
	var goal: Vector3 = app.window.views[toward].global_position + (from - app.window.views[here].global_position)
	app.actor.global_position = from.lerp(goal, clampf(share, 0.0, 1.0))
	app.rig.follow(app.actor, true)
	return ""

func _cam(args: PackedStringArray) -> String:
	if args.is_empty():
		return "#cam needs a mode"
	var number: Callable = func(index: int, fallback: float) -> float:
		return float(args[index]) if args.size() > index else fallback
	match args[0]:
		"orbit":
			if app.first_person:
				app.camera_controller.set_first_person(false)
			app.rig.yaw = -deg_to_rad(number.call(1, 0.0))
			app.rig.pitch = number.call(2, 0.7)
			app.rig.camera.size = number.call(3, 46.0)
			app.rig.settle_keep()
		"pose":
			if args.size() < 6:
				return "#cam pose needs X Y Z BEARING DOWN"
			if app.first_person:
				app.camera_controller.set_first_person(false)
			var eye := Vector3(number.call(1, 0.0), number.call(2, 0.0), number.call(3, 0.0))
			app.rig.yaw = -deg_to_rad(number.call(4, 0.0))
			app.rig.pitch = deg_to_rad(number.call(5, 40.0))
			var distance: float = eye.distance_to(app.rig.look_point())
			var viewport_size: Vector2 = app.rig.get_viewport().get_visible_rect().size
			var spread: float = maxf(1.0, 1.6 / (viewport_size.x / maxf(viewport_size.y, 1.0)))
			app.rig.camera.size = distance * 2.0 * tan(deg_to_rad(app.rig.camera.fov) / 2.0) / spread
			app.rig.settle_keep()
		"eyes", "side":
			var bearing: float = number.call(1, 0.0) if args[0] == "eyes" else 90.0 * SIDES.find(args[1] if args.size() > 1 else "")
			if args[0] == "side" and (args.size() < 2 or not args[1] in SIDES):
				return "#cam side needs north, east, south or west"
			app.camera_controller.set_first_person(true)
			app.fps.yaw = -deg_to_rad(bearing)
			app.fps.pitch = number.call(2, -0.03) if args[0] == "eyes" else -0.12
			app.fps.orient()
		"outside":
			if args.size() < 2 or not args[1] in SIDES:
				return "#cam outside needs north, east, south or west"
			var yaw: float = -deg_to_rad(90.0 * SIDES.find(args[1]))
			var stand := Node3D.new()
			tree.root.add_child(stand)
			var toward := Vector3(-sin(yaw), 0.0, -cos(yaw))
			stand.global_position = app.actor.global_position + toward * number.call(2, 7.0) + toward.cross(Vector3.UP) * number.call(3, 0.0)
			app.camera_controller.set_first_person(true)
			app.fps.target = stand
			app.fps.global_position = app.fps.eye_of(stand)
			app.fps.yaw = yaw + PI
			app.fps.pitch = -0.08
			app.fps.orient()
		"prop", "look":
			# The eyes on the first prop of a kind in the room (MapProps.mark()'s "kind", e.g. sign_trade), or on the room's
			# way to another storey (FarWays: up, down).
			if args.size() < 2:
				return "#cam %s needs a %s" % [args[0], "prop kind" if args[0] == "prop" else "direction"]
			var target: Node3D = prop_of(events.room, args[1]) if args[0] == "prop" else far_way(events.room, args[1])
			if target == null:
				return "no %s %s in room %s" % [args[0], args[1], events.room]
			var to: Vector3 = target.global_position - app.actor.global_position
			if args[0] == "look":
				to = target.global_transform * (target.get_meta("extent") as AABB).get_center() - app.actor.global_position
			app.camera_controller.set_first_person(true)
			app.fps.yaw = atan2(-to.x, -to.z)
			app.fps.pitch = -0.03
			app.fps.orient()
		"way":
			# FEAT.499: the eyes on the room's own way up or down, aimed at its opening (WayShape.hatch()'s centre in the way's frame, the
			# outline the throat is built on; facts.json way.lid): the piece in the room, where `look` finds only FarWays' way out.
			if args.size() < 2 or not args[1] in MapLayout.VERTICAL:
				return "#cam way needs up or down"
			var spot: Variant = way_spot(events.room, args[1])
			if spot == null:
				return "no way %s built in room %s" % [args[1], events.room]
			# The eyes brought to the way (FIX.879: from where the body stood, 15-20 away at a door, a trapdoor was a speck, and a pillar or a
			# hill stood between): a stand `#cam way DIR [DISTANCE]` from the opening (3.5 by default, at the room's drawn size), on the side the
			# body came from, on the floor or land there, the eyes at their height over it.
			var at: Vector3 = spot
			var away: Vector3 = app.actor.global_position - at
			away.y = 0.0
			if away.length() < 0.1:
				away = Vector3(0.0, 0.0, 1.0)
			var stand := Node3D.new()
			tree.root.add_child(stand)
			var foot: Vector3 = at + away.normalized() * number.call(2, 3.5) * app.window.drawn_scale(events.room)
			var floor_y: float = app.actor.global_position.y if args[1] == "up" else at.y
			foot.y = app.window.shaped.surface_at(foot, floor_y) if app.window.shaped != null else floor_y
			stand.global_position = foot
			app.camera_controller.set_first_person(true)
			app.fps.target = stand
			app.fps.global_position = app.fps.eye_of(stand)
			var to: Vector3 = at - app.fps.global_position
			app.fps.yaw = atan2(-to.x, -to.z)
			app.fps.pitch = atan2(to.y, Vector2(to.x, to.z).length())
			app.fps.orient()
		"overview":
			app.camera_controller.overview()
		"high":
			app.camera_controller.set_view_mode(CameraController.HIGH_VIEW)
		"third":
			app.camera_controller.set_view_mode(CameraController.THIRD_PERSON)
		"first":
			app.camera_controller.set_view_mode(CameraController.FIRST_PERSON)
		"cut":
			app.camera_controller.cut_forced = args.size() > 1 and args[1] == "on"
		_:
			return "no camera %s" % args[0]
	events.mark()
	return ""

func _hour(args: PackedStringArray) -> String:
	if args.is_empty() or not args[0].is_valid_float():
		return "#hour needs an hour"
	if args.size() > 1 and not args[1].is_valid_float():
		return "#hour's moon is a number from 0 to 1"
	app.world_clock.set_preview(float(args[0]), float(args[1]) if args.size() > 1 else 0.0)
	app.world_clock.set_process(false)
	for step: int in range(3):
		app.lighting.advance(30.0)
	events.mark()
	return ""

func _live() -> String:
	app.world_clock.stop_preview()
	app.world_clock.set_process(true)
	app.weather.stop_preview()
	for step: int in range(3):
		app.lighting.advance(30.0)
	_ground()
	return ""

func unmet(line: String) -> String:
	var words: PackedStringArray = line.strip_edges().split(" ", false)
	var verb: String = words[0].trim_prefix("#") if not words.is_empty() else ""
	var args: PackedStringArray = words.slice(1)
	if args.is_empty() and verb != "live":
		return ""
	match verb:
		"hour":
			if not app.world_clock.previewing():
				return "the clock is not on the preview"
			if absf(angle_difference(deg_to_rad(app.world_clock.hour * 15.0), deg_to_rad(float(args[0]) * 15.0))) > deg_to_rad(0.5):
				return "the clock reads %.2f, not %s" % [app.world_clock.hour, args[0]]
		"weather":
			var wanted: String = "snow" if args[0] == "blizzard" else args[0]
			if not app.weather.previewing() or app.weather.sky != wanted:
				return "the weather is %s (previewing %s), not %s" % [app.weather.sky, str(app.weather.previewing()), wanted]
			var fog: String = args[1] if args.size() > 1 else "none"
			var darkness: String = args[2] if args.size() > 2 else "none"
			if app.weather.fog != fog or app.weather.darkness != darkness:
				return "the fog is %s and the darkness %s, not %s and %s" % [app.weather.fog, app.weather.darkness, fog, darkness]
		"mobs":
			var wanted_mobs: bool = args[0] == "theory"
			if app.theory_mobs() != wanted_mobs:
				return "the mobs are %s, not %s" % ["on" if app.theory_mobs() else "off", args[0]]
			if wanted_mobs and app.window.mobs.waiting() > 0:
				return "%d mob figures still wait to stand" % app.window.mobs.waiting()
		"season":
			var season: String = "" if args[0] == "default" else args[0]
			if app.world_clock.season != season:
				return "the season is '%s', not '%s'" % [app.world_clock.season, season]
		"live":
			if app.world_clock.previewing() or app.weather.previewing():
				return "the clock or the weather is still on a preview"
		"cam":
			var first: bool = app.first_person
			var mode: StringName = app.camera_controller.mode()
			match args[0]:
				"high", "third":
					if first or mode != StringName(args[0]):
						return "the camera is %s, not %s" % [str(mode), args[0]]
				"orbit", "pose":
					if first:
						return "the camera is still in first person"
				"overview":
					if first or app.rig.follow_enabled:
						return "the camera did not leave the body for the overview"
				"first", "eyes", "side", "outside", "prop", "look", "way":
					if not first:
						return "the camera is not in first person"
	return ""

func _season(args: PackedStringArray) -> String:
	if args.is_empty() or not args[0] in ["spring", "summer", "autumn", "winter", "default"]:
		return "#season needs spring, summer, autumn, winter or default"
	app.world_clock.season = "" if args[0] == "default" else args[0]
	_ground()
	return ""

func _graphics(args: PackedStringArray) -> String:
	if args.size() != 2:
		return "#graphics needs a row and a value"
	var ok: bool = false
	if args[0] == GraphicsSettings.ATMOSPHERE_KEY:
		ok = GraphicsSettings.set_live_atmosphere(args[1])
	elif args[0] == GraphicsSettings.LAND_LIGHT_KEY:
		ok = GraphicsSettings.set_live_land_light(args[1])
	elif args[0] == GraphicsSettings.TREES_KEY:
		ok = GraphicsSettings.set_live_tree_kit(args[1])
	else:
		var value: Variant = args[1].to_float() if args[1].is_valid_float() else {"on": true, "off": false}.get(args[1], null)
		ok = value != null and GraphicsSettings.set_live_lighting(args[0], value)
	if not ok:
		return "#graphics: no row %s with the value %s (rows: %s, %s, %s, %s)" % [args[0], args[1],
			", ".join(GraphicsSettings.LIGHTING_ROWS), GraphicsSettings.ATMOSPHERE_KEY, GraphicsSettings.LAND_LIGHT_KEY, GraphicsSettings.TREES_KEY]
	app.lighting.refresh_lighting()
	for step: int in range(3):
		app.lighting.advance(30.0)
	events.mark()
	return ""

func _weather(args: PackedStringArray) -> String:
	if args.is_empty():
		return "#weather needs a sky"
	app.weather.set_preview(args[0], args[1] if args.size() > 1 else "none", args[2] if args.size() > 2 else "none")
	for step: int in range(3):
		app.lighting.advance(30.0)
	_ground()
	return ""

## The ground cover worked through to the new season or weather: its steps run now (it is
## worked out every few seconds and eased in otherwise).
func _ground() -> void:
	for step: int in range(40):
		app.ground_cover.advance(0.25)
	events.mark()

func _size(args: PackedStringArray) -> String:
	var parts: PackedStringArray = args[0].split("x") if not args.is_empty() else PackedStringArray()
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return "#size needs WIDTHxHEIGHT"
	tree.root.size = Vector2i(int(parts[0]), int(parts[1]))
	events.mark()
	return ""

func _hud(args: PackedStringArray) -> String:
	if args.is_empty() or not args[0] in ["hide", "show"]:
		return "#hud needs hide or show"
	for layer: Node in app.hud.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = args[0] == "show"
	app.window.tooltip.visible = args[0] == "show"
	events.ui_changed()
	events.mark()
	return ""

func _on(args: PackedStringArray, text: String) -> String:
	if not args.is_empty() and args[0] == "clear":
		hooks.clear()
		return ""
	if args.size() < 2 or not args[0] in CaptureEvents.PARTS + [CaptureEvents.SETTLED]:
		return "#on needs an event and a command"
	hooks.append({"event": args[0], "command": text.substr(text.find(args[1], text.find(args[0]) + args[0].length()))})
	return ""

func _wait(args: PackedStringArray, reply: Dictionary) -> String:
	if args.size() == 2 and args[0] == "frames" and args[1].is_valid_int():
		for frame: int in range(int(args[1])):
			await tree.process_frame
		return ""
	var wanted: Array[String] = []
	for word: String in args:
		if word.is_valid_float():
			watchdog_seconds = float(word)
		elif word in CaptureEvents.PARTS or word == CaptureEvents.SETTLED:
			wanted.append(word)
		else:
			return "no event %s" % word
	var error: String = await wait_for(wanted if not wanted.is_empty() else [CaptureEvents.SETTLED])
	if not error.is_empty():
		reply["busy"] = events.busy()
	return error

## Waits until each event in `wanted` fired since the last mark(). Gives up only when nothing moved for watchdog_seconds:
## the error then names what still waits.
func wait_for(wanted: Array[String]) -> String:
	while true:
		var missing: Array[String] = wanted.filter(func(event: String) -> bool: return not events.holds(event))
		if missing.is_empty():
			return ""
		if Time.get_ticks_msec() - events.moved_msec > int(watchdog_seconds * 1000.0):
			return "nothing moved for %.0f s; waiting for %s; busy %s" % [watchdog_seconds, ", ".join(missing), JSON.stringify(events.busy())]
		await tree.process_frame
	return ""

func _shot(args: PackedStringArray, reply: Dictionary) -> String:
	if args.is_empty():
		return "#shot needs a name"
	var name: String = args[0]
	if name.is_empty() or "/" in name or "\\" in name or ".." in name:
		return "a shot's name is a plain file name"
	var kind: String = "png"
	var quality: float = 0.9
	var crop := Rect2i()
	var ui_only: bool = false
	var index: int = 1
	while index < args.size():
		match args[index]:
			"ui":
				ui_only = true
			"png", "jpg":
				kind = args[index]
				if kind == "jpg" and index + 1 < args.size() and args[index + 1].is_valid_float():
					index += 1
					quality = clampf(float(args[index]) / (100.0 if float(args[index]) > 1.0 else 1.0), 0.05, 1.0)
			"crop":
				if index + 4 >= args.size():
					return "crop needs X Y W H"
				crop = Rect2i(int(args[index + 1]), int(args[index + 2]), int(args[index + 3]), int(args[index + 4]))
				index += 4
			_:
				return "unknown word %s" % args[index]
		index += 1
	if DisplayServer.get_name() == "headless":
		return "no picture: the renderer drew none (a headless run draws nothing)"
	# `ui`: a picture of the interface over the view as it stands (a popup mid-interaction): only a laid-out frame of it
	# (ui_settled), not the world's settled, which a test's next steps cannot wait for.
	if doors_open:
		open_doors(app.window)   # the rooms a #goto built since #doors open too
	var wanted: Array[String] = [CaptureEvents.UI if ui_only else CaptureEvents.SETTLED]
	var error: String = await wait_for(wanted)
	reply["waited_for"] = CaptureEvents.UI if ui_only else CaptureEvents.SETTLED
	reply["waited_for_settled"] = error.is_empty() and not ui_only
	if not error.is_empty():
		reply["busy"] = events.busy()
	var picture: Image = await take_picture(reply)
	if picture == null or picture.is_empty():
		return "no picture: the renderer drew none (a headless run draws nothing)"
	if app.world_clock.known():
		reply["hour"] = app.world_clock.hour
	if crop.has_area():
		picture = picture.get_region(crop.intersection(Rect2i(Vector2i.ZERO, picture.get_size())))
	DirAccess.make_dir_recursive_absolute(out)
	var path: String = "%s/%s.%s" % [out, name, kind]
	var saved: Error = picture.save_jpg(path, quality) if kind == "jpg" else picture.save_png(path)
	if saved != OK:
		return "could not save %s (%s)" % [path, error_string(saved)]
	reply["path"] = ProjectSettings.globalize_path(path)
	var line: String = JSON.stringify({"event": "shot", "name": name, "path": reply["path"]})
	print(PREFIX + line)
	replied.emit(line)
	return error

func take_picture(reply: Dictionary) -> Image:
	looks.apply()
	if fixed_step:
		var rig: OrbitRig = app.rig
		if not app.first_person and rig.follow_enabled and is_instance_valid(rig.follow_target):
			rig.follow(rig.follow_target, true)
		while Engine.get_process_frames() % SHOT_ALIGN_FRAMES != 0:
			await tree.process_frame
		reply["shot_frame"] = Engine.get_process_frames()
		for step: int in range(3):
			app.lighting.advance(30.0)
		app.lighting.snap(app.lighting.sky)
	await draw_frames(1 if looks.hidden.is_empty() and looks.pieces.is_empty() and looks.shell_space.is_empty() else 1 + HIDDEN_FRAMES)
	var picture: Image = drawn_picture()
	var tries: int = 0
	while near_black(picture) and tries < BLACK_RETRIES:
		tries += 1
		await draw_frames(BLACK_WAIT_FRAMES)
		picture = drawn_picture()
	if tries > 0:
		reply["black_retries"] = tries
	reply["clutter"] = looks.clutter()
	looks.show_all()
	return picture

func draw_frames(count: int) -> void:
	for frame: int in range(count):
		if DisplayServer.get_name() == "headless":
			await tree.process_frame
		else:
			await RenderingServer.frame_post_draw
		frame_drawn.emit()

func drawn_picture() -> Image:
	return null if DisplayServer.get_name() == "headless" else tree.root.get_texture().get_image()

## One view spec (name:room:camera:bearing:pitch:size[:toward@share]): the goto, the camera
## and the shot, so a view list moves over unchanged.
func _view(args: PackedStringArray, reply: Dictionary) -> String:
	if args.is_empty():
		return "#view needs name:room:camera..."
	var parts: PackedStringArray = args[0].split(":")
	if parts.size() < 2:
		return "#view needs name:room:camera..."
	var goto: PackedStringArray = [parts[1]]
	if parts.size() > 6 and "@" in parts[6]:
		goto.append_array(["toward", parts[6].get_slice("@", 0), parts[6].get_slice("@", 1)])
	var error: String = await _goto(goto)
	if not error.is_empty():
		return error
	var camera: String = parts[2] if parts.size() > 2 else "eyes"
	var cam: PackedStringArray = [camera]
	match camera:
		"orbit": cam.append_array([parts[3] if parts.size() > 3 else "0", parts[4] if parts.size() > 4 else "0.6", parts[5] if parts.size() > 5 else "60"])
		"pose": cam.append_array(parts.slice(3))
		"eyes": cam.append_array(parts.slice(3, 5) if parts.size() > 3 else PackedStringArray(["0"]))
		"side": cam.append(parts[3] if parts.size() > 3 else "")
		"outside": cam.append_array(parts.slice(3))
		"prop", "look", "way": cam.append(parts[3] if parts.size() > 3 else "")
		"overview": pass
		_: return "#view camera %s is not in the console" % camera
	error = _cam(cam)
	if not error.is_empty():
		return error
	var said: String = await _shot(PackedStringArray([parts[0]]), reply)
	_probe(parts[0])
	return said

func _probe(tag: String) -> void:
	var cam: Camera3D = app.get_viewport().get_camera_3d()
	var ahead: Vector3 = -cam.global_transform.basis.z
	for node: Node in app.get_tree().root.find_children("*", "VisualInstance3D", true, false):
		var seen := node as VisualInstance3D
		if not seen.is_visible_in_tree():
			continue
		var boxes: Array[AABB] = []
		var mesh: String = ""
		if seen is MultiMeshInstance3D:
			var many: MultiMesh = (seen as MultiMeshInstance3D).multimesh
			for i: int in many.instance_count:
				boxes.append(seen.global_transform * many.get_instance_transform(i) * many.mesh.get_aabb())
			mesh = many.mesh.resource_path + "#" + many.mesh.resource_name
		else:
			boxes.append(seen.global_transform * seen.get_aabb())
			if seen is MeshInstance3D and (seen as MeshInstance3D).mesh != null:
				mesh = (seen as MeshInstance3D).mesh.resource_path + "#" + (seen as MeshInstance3D).mesh.resource_name
		for box: AABB in boxes:
			var offset: Vector3 = box.get_center() - cam.global_position
			var depth: float = offset.dot(ahead)
			if depth < 2.0 or depth > 12.0 or absf(offset.dot(cam.global_transform.basis.x)) > 3.0 or box.size.y < 1.0 or box.size.length() > 30.0:
				continue
			print("PROBE ", tag, " d=", snappedf(depth, 0.1), " size=", box.size.snappedf(0.1), " x=", snappedf(offset.dot(cam.global_transform.basis.x), 0.01), " ", str(seen.get_path()).right(150), " mesh=", mesh.right(90))

## A feature of the explorer by its node name (Inventory, TradeWindows), or null.
func feature(name: String) -> Node:
	for node: Node in app.features:
		if node.name == name:
			return node
	return null

func _open(args: PackedStringArray) -> String:
	if args.is_empty():
		return "#open needs a window"
	var rest: String = " ".join(args.slice(1))
	match args[0]:
		"inventory":
			var inventory: Node = feature("Inventory")
			if inventory == null:
				return "no Inventory feature"
			inventory.call("open")
		"map":
			app.hud.set_map_large(true)
		"zone":
			if rest.is_empty():
				return "#open zone needs a zone key (bree, the-shire ...)"
			app.zones.open_card(rest)
		"shop", "guild":
			var trade: TradeWindows = feature("TradeWindows") as TradeWindows
			if trade == null:
				return "no TradeWindows feature"
			if args[0] == "shop":
				trade.open_shop(rest)
			else:
				trade.open_guild(rest)
		"settings":
			var tab: String = ""
			for name: String in SettingsWindow.TABS:
				if not rest.is_empty() and name.to_lower().begins_with(rest.to_lower()):
					tab = name
					break
			if not rest.is_empty() and tab.is_empty():
				return "no settings tab %s (%s)" % [rest, ", ".join(SettingsWindow.TABS)]
			app.main_menu.open_settings(tab)
		"room":
			app.hud.info.open_details()
		"keys":
			app.commands.open_dialog()
		"menu":
			app.hud.menu.open_game_menu()
		"program":
			var shares: Array[Node] = app.find_children("*", "FindsShare", true, false)
			if shares.is_empty():
				return "no FindsShare (the data collection program)"
			(shares[0] as FindsShare).open_program()
		_:
			return "no window %s" % args[0]
	events.ui_changed()
	events.mark()
	return ""

func _close(args: PackedStringArray) -> String:
	if args.is_empty() or args[0] != "all":
		return "#close takes all"
	for dialog: Control in DialogStack.open_dialogs(tree):
		if dialog.has_method("dismiss"):
			dialog.call("dismiss")
		dialog.hide()
	# Dialogs made as windows (AcceptDialog: the data collection program's), which DialogStack does not list, and popups.
	for window: Node in app.find_children("*", "Window", true, false):
		if (window as Window).visible:
			(window as Window).hide()
	app.hud.set_map_large(false)
	app.hud.menu.hide_popups()
	var trade: TradeWindows = feature("TradeWindows") as TradeWindows
	if trade != null:
		trade.close_all()
	events.ui_changed()
	events.mark()
	return ""

func _mobs(args: PackedStringArray) -> String:
	if args.is_empty() or not args[0] in ["theory", "off"]:
		return "#mobs takes theory or off"
	app.set_theory_mobs(args[0] == "theory")
	events.mark()
	return ""

## #doors open|shut: every door of the rooms built drawn open (a swung leaf, a wall kit's doorway standing open), and those
## a later #goto builds at each #shot; without a session every door is drawn shut.
func _doors(args: PackedStringArray) -> String:
	if args.is_empty() or not args[0] in ["open", "shut"]:
		return "#doors takes open or shut"
	doors_open = args[0] == "open"
	open_doors(app.window, doors_open)
	events.mark()
	return ""

func open_doors(node: Node, open: bool = true) -> void:
	if node is MapRoomView:
		WayObject.hold_open(node as MapRoomView, open)
		for direction: String in Grid.SIDES + ["up", "down"]:
			WayLid.set_door_open(node as MapRoomView, direction, open, false)
	for child: Node in node.get_children():
		open_doors(child, open)

## The first prop of `kind` in the room's view (MapProps.mark()'s "kind"), or null.
func prop_of(room: String, kind: String) -> Node3D:
	var view: Node3D = app.window.view_of(room)
	if view != null:
		for node: Node in view.find_children("*", "Node3D", true, false):
			if str(node.get_meta("kind", "")) == kind:
				return node as Node3D
	return null

## Where the opening of the room's own way `direction` lies, in the world (FEAT.499): WayShape.hatch()'s centre in the way's frame (the
## well the way's frame stands in, as RoomExits.build_vertical_door() lays the lid); null where the room's view built no way there.
func way_spot(room: String, direction: String) -> Variant:
	var view: MapRoomView = app.window.view_of(room) as MapRoomView
	if view == null or not view.stair_frames.has(direction):
		return null
	var frame: Node3D = view.stair_frames[direction]
	var well: Node3D = frame.get_parent() as Node3D
	var place: Dictionary = WayShape.hatch(view.anchors.get("exit:" + direction, {}), direction)
	return (well if well != null else frame).global_transform * (place["center"] as Vector3)

## The node FarWays keeps for the room's way to another storey, or null.
func far_way(room: String, direction: String) -> Node3D:
	for node: Node in app.features:
		if node is FarWays:
			for way: Dictionary in (node as FarWays).ways:
				if way["room"] == room and way["direction"] == direction:
					return way["node"]
	return null

## #ground NAME, NAME ... (the rest of `text`, split at commas) or off: what lies in the room, laid now and after every #goto.
func _ground_objects(text: String) -> String:
	var rest: String = text.strip_edges().substr(len("#ground")).strip_edges()
	if rest.is_empty():
		return "#ground takes names (NAME, NAME) or off"
	_ground_rows = []
	if rest == "off":
		app.room_objects.clear(true)
	else:
		for name: String in rest.split(",", false):
			if not name.strip_edges().is_empty():
				_ground_rows.append({"name": name.strip_edges()})
		app.room_objects.take_contents(_ground_rows)
	events.mark()
	return ""

func _discovery(args: PackedStringArray) -> String:
	if args.is_empty() or not args[0] in ["on", "off", "found", "unfound"]:
		return "#discovery takes on, off, found or unfound"
	if args[0] in ["found", "unfound"]:
		var error: String = _secrets_known(args[0] == "found")
		if not error.is_empty():
			return error
	elif app.discovery.discovery_enabled() != (args[0] == "on"):
		app.discovery.toggle_discovery()
	events.mark()
	return ""

func _secrets_known(found: bool) -> String:
	var fields: Dictionary = {"mode": "explorer", "prefs": app.settings.saved(Settings.CHARACTER, {})}
	var chosen: Dictionary = app.profiles.create_as(fields, "Capture", "capture-discovery")
	if chosen.is_empty():
		return "no capture profile: %s" % app.profiles.error
	app.profiles_controller.apply_profile(chosen)
	for id: String in app.catalogue.room_table.ids():
		if found or not id in ["11008", "2545", "1647", "9686", "12874", "9742", "11398", "11229", "101110", "116181", "11312", "11316", "106590"]:
			app.knowledge.record_visit(app.catalogue, id, "live")
		if found:
			for direction: String in app.catalogue.room_table.exits(id):
				app.knowledge.record_secret(app.catalogue, id, direction, "listed")
	app.discovery.refresh_discovery(true)
	events.ui_changed()
	return ""

## #profile NAME (a profile of this run's user://profiles) or FOLDER (copied there first): that profile played, as
## a player would (nothing of it is written back with persist_settings off).
func _profile(args: PackedStringArray) -> String:
	if args.is_empty():
		return "#profile needs a name or a folder"
	var name: String = " ".join(args)
	if DirAccess.dir_exists_absolute(name):
		var into: String = "user://profiles".path_join(name.trim_suffix("/").get_file())
		DirAccess.make_dir_recursive_absolute(into)
		for file: String in DirAccess.get_files_at(name):
			DirAccess.copy_absolute(name.path_join(file), into.path_join(file))
		name = name.trim_suffix("/").get_file()
	var chosen: Dictionary = app.profiles.load_profile(ProfileStore.slug_of(name))
	if chosen.is_empty():
		return "no profile %s in %s" % [name, ProjectSettings.globalize_path("user://profiles")]
	app.profiles_controller.apply_profile(chosen)
	app.discovery.flush_discovery_refresh()
	events.ui_changed()
	events.mark()
	return ""

## #feed FILE: packages read from a JSON list, or one JSON [name, payload] a line, fed to the offline link (never to MUME).
func _feed(args: PackedStringArray) -> String:
	if args.is_empty():
		return "#feed needs a file"
	if not app.link is OfflineLink:
		return "#feed works only on the offline link (tools/capture_console.gd --offline-link)"
	var path: String = " ".join(args)   # the rest of the line: a path may hold spaces
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		return "no packages in %s" % path
	var packages: Array = []
	var whole: Variant = JSON.parse_string(text)
	if whole is Array and not (whole as Array).is_empty() and (whole as Array)[0] is Array:
		packages = whole
	else:
		for line: String in text.split("\n", false):
			var row: Variant = JSON.parse_string(line)
			if not row is Array:
				return "not a package: %s" % line.left(60)
			packages.append(row)
	(app.link as OfflineLink).feed(packages)
	events.ui_changed()
	events.mark()
	return ""

## Whether `picture` is near black on the mean (under 0.06 of full brightness).
static func near_black(picture: Image) -> bool:
	if picture == null or picture.is_empty():
		return false
	var small: Image = picture.duplicate() as Image
	if small.is_compressed():
		small.decompress()
	small.resize(32, 18, Image.INTERPOLATE_BILINEAR)
	var sum: float = 0.0
	for y: int in range(18):
		for x: int in range(32):
			sum += small.get_pixel(x, y).get_luminance()
	return sum / (32.0 * 18.0) < 0.06
