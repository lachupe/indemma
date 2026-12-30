# tier: fast
extends "res://tests/test_support.gd"

const SmallWorld = preload("res://tests/small_world.gd")
const AfloatBob = preload("res://src/runtime/bodies/afloat_bob.gd")
const CoverClutter = preload("res://src/runtime/world/cover_clutter.gd")
const COMMANDS: Array[String] = ["#echo hello", "#goto 7", "#wait rooms_ready", "#cam orbit 0 0.8 40", "#hour 21",
	"#bogus", "#shot smoke-shot", "#open settings graphics", "#feed FEED", "#open program", "#close all", "#mobs off",
	"#doors open", "#cam prop no_such_kind", "#hide land,water", "#hide nowhere", "#dump near -5 -5 5 5", "#hide none", "#cam pose 18.06 15.04 0 90 45.8", "#cam pose 1 2"]

var failed: bool = false
var app: MapExplorer
var fired_moving: Array[String] = []
var fired_resting: int = 0

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var offline := OfflineLink.new()
	app.link.free()
	app.link = offline
	root.add_child(app)
	app.readers.use_clock(offline.clock)
	current_scene = app
	if not await SmallWorld.load_into(self, app):
		return
	var folder: String = ProjectSettings.globalize_path("user://capture_console_smoke_%d" % OS.get_process_id())
	var inbox: String = folder.path_join("inbox")
	for old: String in DirAccess.get_files_at(inbox):
		DirAccess.remove_absolute(inbox.path_join(old))
	for old: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(old))
	var console := CaptureConsole.new(app, self, folder)
	console.events.fired.connect(watch_fired)
	var channel := CaptureInbox.new(console, inbox)
	var feed: String = folder.path_join("feed.json")
	DirAccess.make_dir_recursive_absolute(folder)
	var packages := FileAccess.open(feed, FileAccess.WRITE)
	packages.store_string(JSON.stringify([ProtocolFrames.char_score({"reply": "info", "gold": 12, "silver": 40, "copper": 7})]))
	packages.close()
	var file := FileAccess.open(inbox.path_join("001.cmd"), FileAccess.WRITE)
	file.store_string("## the smoke's commands\n" + "\n".join(COMMANDS).replace("FEED", feed) + "\n")
	file.close()
	check(await channel.step(), "The inbox took its command file")
	check(FileAccess.file_exists(inbox.path_join("001.done")) and not FileAccess.file_exists(inbox.path_join("001.cmd")),
		"and renamed it 001.done")
	var replies: Array[Dictionary] = []
	var events: Array[String] = []
	var rooms_ready: Dictionary = {}
	for line: String in FileAccess.get_file_as_string(inbox.path_join("001.reply")).split("\n", false):
		var parsed: Variant = JSON.parse_string(line)
		check(parsed is Dictionary, "Each line of the reply is JSON: %s" % line.left(80))
		if not parsed is Dictionary:
			continue
		var row: Dictionary = parsed
		if row.has("cmd"):
			replies.append(row)
		elif row.has("event"):
			events.append(str(row["event"]))
			if str(row["event"]) == "rooms_ready" and rooms_ready.is_empty():
				rooms_ready = row
	check_eq(replies.size(), COMMANDS.size(), "One reply a command")
	for index: int in range(mini(replies.size(), COMMANDS.size())):
		var reply: Dictionary = replies[index]
		check(str(reply["cmd"]) == COMMANDS[index].replace("FEED", feed) and reply.has("id") and reply.has("ok") and reply.has("ms") and reply.has("settled"),
			"Reply %d answers %s with its id, ok, duration and settled state" % [index + 1, COMMANDS[index]])
	if replies.size() == COMMANDS.size():
		check(bool(replies[0]["ok"]) and str(replies[0].get("text", "")) == "hello", "#echo says its text")
		check(bool(replies[1]["ok"]) and bool(replies[2]["ok"]), "#goto and #wait rooms_ready end ok: %s" % [replies[1].get("error", "")])
		check(bool(replies[3]["ok"]) and bool(replies[4]["ok"]), "#cam and #hour end ok")
		check(not bool(replies[5]["ok"]) and "unknown" in str(replies[5].get("error", "")), "An unknown command is an error, and the run goes on")
		var shot: Dictionary = replies[6]
		if DisplayServer.get_name() == "headless":
			check(not bool(shot["ok"]) and "headless" in str(shot.get("error", "")), "A headless run says it drew no picture: %s" % [shot.get("error", "")])
		else:
			check(bool(shot["ok"]) and FileAccess.file_exists(str(shot.get("path", ""))) and str(shot["path"]).begins_with(folder),
				"#shot writes its picture under the output folder: %s" % [shot.get("path", "")])
			check(bool(shot.get("waited_for_settled", false)), "and took it once settled")
	if replies.size() == COMMANDS.size():
		check(bool(replies[7]["ok"]) and app.main_menu.settings.visible == false, "#open settings ends ok (and #close all closed it again): %s" % [replies[7].get("error", "")])
		check(bool(replies[8]["ok"]), "#feed plays a package into the offline link: %s" % [replies[8].get("error", "")])
		check(bool(replies[9]["ok"]), "#open program (the data collection program's dialog) ends ok: %s" % [replies[9].get("error", "")])
		var windows: Array = app.find_children("*", "Window", true, false).filter(func(w: Node) -> bool: return (w as Window).visible)
		check(bool(replies[10]["ok"]) and DialogStack.open_dialogs(self).is_empty() and windows.is_empty(),
			"#close all leaves no dialog or window open: %s" % [windows.map(func(w: Node) -> String: return str(w.name))])
		check(bool(replies[11]["ok"]), "#mobs off ends ok")
		check(bool(replies[12]["ok"]) and bool(replies[13]["ok"]) == false and "no prop" in str(replies[13].get("error", "")),
			"#doors open ends ok; #cam prop of a kind the room has not says so: %s" % [replies[13].get("error", "")])
		check(bool(replies[14]["ok"]) and not bool(replies[15]["ok"]) and "no layer" in str(replies[15].get("error", "")) and bool(replies[17]["ok"]),
			"#hide takes layers and none, and refuses a layer it does not know: %s" % [replies[15].get("error", "")])
		check(bool(replies[16]["ok"]) and replies[16].get("lines") is Array, "#dump near answers its lines: %s" % [replies[16].get("error", "")])
		check(bool(replies[18]["ok"]) and not bool(replies[19]["ok"]) and "needs" in str(replies[19].get("error", "")),
			"#cam pose takes the recorded position and angles and refuses a short line: %s" % [replies[19].get("error", "")])
		check(is_equal_approx(rad_to_deg(app.rig.pitch), 45.8) and is_equal_approx(rad_to_deg(-app.rig.yaw), 90.0),
			"#cam pose sets the orbit's heading and pitch as recorded")
		var pose: PackedStringArray = COMMANDS[18].split(" ")
		var eye := Vector3(float(pose[2]), float(pose[3]), float(pose[4]))
		check(app.rig.camera.global_position.distance_to(eye) < 0.1,
			"and its eye where recorded: %s for %s" % [app.rig.camera.global_position, eye])
	for frame: int in range(120):
		await process_frame
	check_eq(app.world_clock.hour, 21.0, "#hour holds the world's hour while frames pass")
	check(app.world_clock.moon_zenith == 540.0 and not app.world_clock.moon_up,
		"and the moon #hour 21 set, down with its zenith at 09:00: %s, up %s" % [app.world_clock.moon_zenith, app.world_clock.moon_up])
	await check_door_swing(console)
	await check_hidden(console)
	await check_clutter(console)
	await check_discovery(console)
	await check_settle(console)
	check_rooms_ready_busy(console)
	await check_features(console)
	await check_live(console)
	var goto_at: int = events.find("goto_done")
	var rooms_at: int = events.find("rooms_ready")
	check(goto_at >= 0 and rooms_at > goto_at, "The goto's events in order, goto_done before rooms_ready: %s" % [events])
	check(int(rooms_ready.get("built", 0)) > 0 and str(rooms_ready.get("room", "")) == "7",
		"rooms_ready names the room and the rooms built: %s" % [rooms_ready])
	for dir: String in [inbox, folder]:
		for left: String in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(left))
		DirAccess.remove_absolute(dir)
	print("Capture console smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_door_swing(console: CaptureConsole) -> void:
	var view: MapRoomView = app.window.views["7"]
	var side: int = range(4).filter(func(at: int) -> bool: return not view.freed_sides.has(at))[0]
	var direction: String = Grid.SIDES[side]
	var gate := Node3D.new()
	gate.name = Door.GEM_GATE + direction
	var leaf := MeshInstance3D.new()
	leaf.name = WayLid.LEAF_NAMES[0]
	leaf.mesh = BoxMesh.new()
	gate.add_child(leaf)
	view.add_child(gate)
	WayLid.hang_leaf(view, leaf, Transform3D.IDENTITY, Vector3.UP, Vector3(0.5, 0.0, 0.0), Vector3.ONE, Transform3D.IDENTITY, WayLid.DOOR_SWING)
	for pass_number: int in range(2):
		check(bool((await console.run("#doors open"))["ok"]) and Door.of(leaf).open and Door.of(leaf).away,
			"#doors open %d swings a door of the room looked from away from the figure, as the game does" % [pass_number + 1])
	check(bool((await console.run("#doors shut"))["ok"]) and not Door.of(leaf).open, "#doors shut shuts it")
	view.remove_child(gate)
	gate.queue_free()

func check_hidden(console: CaptureConsole) -> void:
	var sparks := CPUParticles3D.new()
	var boat: Node3D = AfloatBob.new()
	root.add_child(sparks)
	root.add_child(boat)
	var drawn: Array[Node] = drawn_parts()
	check(not drawn.is_empty(), "The figure stands drawn before #hide")
	check(bool((await console.run("#hide figure,particles,boats"))["ok"]), "#hide figure,particles,boats ends ok")
	var left_out: Callable = func() -> bool:
		return drawn_parts().is_empty() and app.actor.visible and not sparks.visible and not app.weather_view.visible and not boat.visible
	for shot: int in range(2):
		var frames: Array[bool] = await shot_frames(console, left_out)
		check(frames.size() >= 4 and not false in frames,
			"Shot %d leaves out the figure's drawn parts, the particles, the weather and the boats in every frame it draws: %s" % [shot + 1, frames])
		check(drawn_parts() == drawn and sparks.visible and app.weather_view.visible and boat.visible, "and puts each back after it")
	var come_back: Callable = func() -> void: sparks.visible = true
	console.frame_drawn.connect(come_back)
	check(false in await shot_frames(console, left_out), "A layer that comes back within a shot's frames is seen")
	console.frame_drawn.disconnect(come_back)
	console.looks.apply()
	check(bool((await console.run("#hide none"))["ok"]) and console.looks.hidden.is_empty(), "#hide none ends ok and names no layer")
	check(drawn_parts() == drawn and sparks.visible and app.weather_view.visible and boat.visible, "#hide none brings every layer back")
	console.looks.apply()
	check(drawn_parts() == drawn and sparks.visible and app.weather_view.visible and boat.visible, "and a shot after it leaves nothing out")
	console.looks.show_all()
	sparks.queue_free()
	boat.queue_free()

func shot_frames(console: CaptureConsole, holds: Callable, reply: Dictionary = {}) -> Array[bool]:
	var seen: Array[bool] = []
	var look: Callable = func() -> void: seen.append(holds.call())
	console.frame_drawn.connect(look)
	await console.take_picture(reply)
	console.frame_drawn.disconnect(look)
	return seen

func check_clutter(console: CaptureConsole) -> void:
	var layers: Array[CoverClutter] = console.looks.clutter_layers()
	var names: PackedStringArray = []
	for hook: CoverClutter in layers:
		names.append(hook.layer)
	names.sort()
	check(names == PackedStringArray(["cover", "grass"]), "The window holds both clutter layers, cover and grass: %s" % [names])
	if names.size() != 2:
		return
	check(shown_layers(layers) == 2, "Both clutter layers are shown before #hide cover")
	check(bool((await console.run("#hide cover"))["ok"]), "#hide cover ends ok")
	var reply: Dictionary = {}
	var frames: Array[bool] = await shot_frames(console, func() -> bool: return shown_layers(layers) == 0 and drawn_clutter(layers).is_empty(), reply)
	check(frames.size() >= 4 and not false in frames.slice(1),
		"A shot after #hide cover leaves out every clutter piece of both layers from its second frame on: %s" % [frames])
	check_clutter_report(TypedRead.dict(reply, "clutter"))
	check(shown_layers(layers) == 2, "and the shot puts both layers' shown back")
	check(bool((await console.run("#hide figure"))["ok"]), "#hide figure ends ok")
	console.looks.apply()
	check(shown_layers(layers) == 2, "A hide list without cover leaves both clutter layers shown")
	console.looks.show_all()
	check(bool((await console.run("#hide cover"))["ok"]), "#hide cover ends ok again")
	console.looks.apply()
	check(bool((await console.run("#hide none"))["ok"]) and shown_layers(layers) == 2, "#hide none brings both clutter layers back")
	for frame: int in range(3):
		await process_frame
	var open: bool = app.window.details_shown and app.window.active_frame == MapLayout.WORLD
	check(open and layers.all(func(hook: CoverClutter) -> bool: return hook.visible),
		"and their frame step draws both layers again, in the world frame with the window's details shown: open %s" % [open])
	if DisplayServer.get_name() != "headless":
		var shot: Dictionary = await console.run("#shot smoke-clutter")
		check(bool(shot["ok"]) and shot.get("clutter") is Dictionary, "A shot reply carries the clutter layers: %s" % [shot.get("error", "")])
		if shot.get("clutter") is Dictionary:
			check_clutter_report(shot["clutter"])

func check_clutter_report(report: Dictionary) -> void:
	var keys: Array = report.keys()
	keys.sort()
	check(keys == ["cover", "grass"], "The clutter report names both layers: %s" % [keys])
	for layer: String in keys:
		var row: Dictionary = report[layer] if report[layer] is Dictionary else {}
		var caps: Dictionary = row.get("caps", {}) if row.get("caps") is Dictionary else {}
		check(row.get("totals") is Dictionary and caps.has("fill_share") and caps.has("grass" if layer == "grass" else "clump"),
			"The %s layer's report carries its totals and the caps in force for its tier: %s" % [layer, row])

func shown_layers(layers: Array[CoverClutter]) -> int:
	var count: int = 0
	for hook: CoverClutter in layers:
		count += 1 if hook.shown else 0
	return count

func drawn_clutter(layers: Array[CoverClutter]) -> Array[String]:
	var drawn: Array[String] = []
	for hook: CoverClutter in layers:
		for node: Node in hook.find_children("*", "VisualInstance3D", true, false):
			if (node as VisualInstance3D).is_visible_in_tree():
				drawn.append(str(hook.get_path_to(node)))
	return drawn

func drawn_parts() -> Array[Node]:
	var parts: Array[Node] = []
	for node: Node in app.actor.find_children("*", "VisualInstance3D", true, false):
		if (node as VisualInstance3D).is_visible_in_tree():
			parts.append(node)
	return parts

func check_discovery(console: CaptureConsole) -> void:
	var secrets: int = 0
	for id: String in app.catalogue.room_table.ids():
		for direction: String in app.catalogue.room_table.exits(id):
			secrets += 1 if KnownWays.secret_of(app.catalogue, id, direction) else 0
	check(secrets > 0, "the map has secret exits")
	check(bool((await console.run("#cam third"))["ok"]), "#cam third ends ok")
	var kept: Dictionary = app.settings.saved(Settings.CHARACTER, {})
	check(bool((await console.run("#discovery unfound"))["ok"]), "#discovery unfound ends ok")
	check(app.discovery.discovery_enabled() and found_exits() == 0 and app.knowledge.room_count() == app.catalogue.room_table.size(),
		"#discovery unfound: Discovery mode on, every room entered, no secret exit found: %d found" % found_exits())
	check(bool((await console.run("#discovery found"))["ok"]), "#discovery found ends ok")
	check(app.discovery.discovery_enabled() and found_exits() == secrets,
		"#discovery found: Discovery mode on and every secret exit found: %d of %d" % [found_exits(), secrets])
	check(app.view_mode == CameraController.THIRD_PERSON and app.settings.saved(Settings.CHARACTER, {}) == kept,
		"#discovery keeps the view and every character setting: %s, before %s" % [app.settings.saved(Settings.CHARACTER, {}), kept])
	check(not "Playing as" in app.console.transcript.get_parsed_text() + app.console.status.text,
		"#discovery writes no profile notice where a picture shows it")
	check(bool((await console.run("#discovery off"))["ok"]) and not app.discovery.discovery_enabled(),
		"#discovery off ends Discovery mode after it was on")
	check(app.view_mode == CameraController.THIRD_PERSON and app.settings.saved(Settings.CHARACTER, {}) == kept,
		"#discovery off leaves the view and the character settings as they were")
	var refused: Dictionary = await console.run("#discovery maybe")
	check(not bool(refused["ok"]), "#discovery refuses another word: %s" % [refused.get("error", "")])

func watch_fired(event: String, _data: Dictionary) -> void:
	if event == "rooms_ready" and app.window.building():
		fired_moving.append("rooms_ready with the window still building")
	if event == "camera_settled" and not app.window.exit_lines.at_rest():
		fired_moving.append("camera_settled with the exit lines easing")
	if event == "camera_settled" and not app.camera_controller.land_cut_at_rest():
		fired_moving.append("camera_settled with the land's cut easing")
	if event in ["rooms_ready", "camera_settled"]:
		fired_resting += 1

func check_settle(console: CaptureConsole) -> void:
	console.events.mark()
	check(bool((await console.run("#wait rooms_ready camera_settled"))["ok"]), "#wait rooms_ready camera_settled ends ok")
	var lines := app.window.exit_lines
	lines.strength = lines.wanted_strength() + 0.5
	check(not lines.at_rest() and not console.events.parts()["camera_settled"], "Exit lines still easing hold camera_settled back")
	console.events.mark()
	check(bool((await console.run("#wait camera_settled"))["ok"]) and lines.at_rest(), "and it fires once they rest")
	for word: String in ["on", "off"]:
		check(bool((await console.run("#cam cut " + word))["ok"]) and bool((await console.run("#wait camera_settled"))["ok"])
			and app.camera_controller.land_cut_at_rest(), "#cam cut %s: camera_settled fires with the land's cut at rest" % word)
	check(fired_resting > 0 and fired_moving.is_empty(),
		"rooms_ready and camera_settled fire only with the window building nothing and the exit lines and the land's cut at rest: %s" % [fired_moving])

func check_rooms_ready_busy(console: CaptureConsole) -> void:
	var window: MapWindow = app.window
	var target: String = console.events.room
	check(console.events.parts()["rooms_ready"] and window.busy_reasons().is_empty(),
		"With the room settled, rooms_ready holds and busy_reasons is empty: %s" % [window.busy_reasons()])
	var view: MapRoomView = window.views.get(target)
	window.views.erase(target)
	check(not console.events.parts()["rooms_ready"] and bool(console.events.busy().get("rooms_ready", {}).get("view_missing", false)),
		"A desired room with no view holds rooms_ready back and busy names view_missing: %s" % [console.events.busy()])
	var kept_desired: Array[String] = window.desired.duplicate()
	window.desired.erase(target)
	check(console.events.parts()["rooms_ready"],
		"An undrawn room (such as a deathtrap, absent from desired) is ready without a view: %s" % [console.events.busy()])
	window.desired = kept_desired
	if view != null:
		window.views[target] = view
	console.events.room = "other"
	check(not console.events.parts()["rooms_ready"] and bool(console.events.busy().get("rooms_ready", {}).get("goto", false)),
		"A goto still on another room holds rooms_ready back and busy names goto: %s" % [console.events.busy()])
	console.events.room = target
	window.roofing.ceilings_pending.append(target)
	check(not console.events.parts()["rooms_ready"] and "ceilings" in console.events.busy().get("rooms_ready", {}).get("window", []),
		"Waiting ceilings hold rooms_ready back and busy names ceilings: %s" % [console.events.busy()])
	window.roofing.ceilings_pending.clear()
	window.roofing.roofs_dirty["smoke_lid"] = true
	check(not console.events.parts()["rooms_ready"] and "lids" in console.events.busy().get("rooms_ready", {}).get("window", []),
		"Waiting lids hold rooms_ready back and busy names lids: %s" % [console.events.busy()])
	window.roofing.roofs_dirty.erase("smoke_lid")
	window.pending.append(target)
	check(not console.events.parts()["rooms_ready"] and "pending" in console.events.busy().get("rooms_ready", {}).get("window", []),
		"Pending rooms hold rooms_ready back and busy names pending: %s" % [console.events.busy()])
	window.pending.clear()
	window.horizon.building = true
	check(not console.events.parts()["rooms_ready"] and "horizon" in console.events.busy().get("rooms_ready", {}).get("window", []),
		"A building horizon holds rooms_ready back and busy names horizon: %s" % [console.events.busy()])
	window.horizon.building = false
	check(console.events.parts()["rooms_ready"] and window.busy_reasons().is_empty(),
		"Clearing each blocker restores rooms_ready and empties busy_reasons: %s" % [window.busy_reasons()])

func check_features(console: CaptureConsole) -> void:
	var warm: FeatureWarm = app.lighting.feature_warm
	var method: String = RenderPath.method()
	var words: Dictionary = FeatureGroups.live_words()
	var key: String = ""
	var other: String = ""
	for row: String in FeatureGroups.CHOICES:
		if not row in [GraphicsSettings.ATMOSPHERE_KEY, GraphicsSettings.LAND_LIGHT_KEY]:
			continue
		for word: String in FeatureGroups.CHOICES[row]:
			if key.is_empty() and FeatureGroups.feature_of(row, word, method) != FeatureGroups.feature_of(row, str(words[row]), method):
				key = row
				other = word
	warm.see(FeatureGroups.live_chosen())
	if key.is_empty():
		check(method == "gl_compatibility", "Only Compatibility leaves a Graphics choice without a feature of its own, not %s" % method)
		check(bool((await console.run("#graphics %s natural" % GraphicsSettings.LAND_LIGHT_KEY))["ok"]) and console.events.features_idle(),
			"On Compatibility a land light change holds nothing and FeatureWarm stays idle")
		return
	var before: String = str(words[key])
	var ready_before: bool = console.events.parts()["shaders_ready"]
	warm.seen.erase(FeatureGroups.feature_of(key, other, method))
	check(console.events.features_idle(), "With nothing held and FeatureWarm idle the features wait for nothing")
	var set_live: bool = GraphicsSettings.set_live_atmosphere(other) if key == GraphicsSettings.ATMOSPHERE_KEY else GraphicsSettings.set_live_land_light(other)
	app.lighting.refresh_lighting()
	check(set_live and GraphicsSettings.is_held(key) and warm.running(), "A choice whose feature is not compiled is held at its old word while FeatureWarm compiles (%s %s)" % [key, other])
	check(not console.events.features_idle() and not console.events.parts()["shaders_ready"], "shaders_ready waits for the warm-up and the hold")
	check(key in console.events.busy().get("shaders_ready", {}).get("held", []), "and the busy reply names the held choice: %s" % [console.events.busy()])
	await settle_features(console)
	check(not warm.running() and not GraphicsSettings.is_held(key) and console.events.features_idle(),
		"shaders_ready's feature wait ends once the warm-up is through and the hold released")
	check_eq(console.events.parts()["shaders_ready"], ready_before, "and shaders_ready reads as it did before the change")
	var restored: bool = GraphicsSettings.set_live_atmosphere(before) if key == GraphicsSettings.ATMOSPHERE_KEY else GraphicsSettings.set_live_land_light(before)
	app.lighting.refresh_lighting()
	await settle_features(console)
	check(restored and console.events.features_idle() and str(FeatureGroups.live_words()[key]) == before, "The choice is put back to %s and nothing is held" % before)

func check_live(console: CaptureConsole) -> void:
	var hour: Dictionary = await console.run("#hour 22")
	var rain: Dictionary = await console.run("#weather rain")
	check(bool(hour["ok"]) and bool(rain["ok"]), "#hour and #weather end ok before #live")
	check_eq(console.unmet("#hour 22"), "", "A preview that took is not unmet")
	check_eq(console.unmet("#weather rain"), "", "and neither is a weather that took")
	check(console.unmet("#hour 3") != "", "An hour the clock does not read is unmet")
	check(console.unmet("#weather snow") != "", "and a weather the sky does not show")
	check(console.unmet("#weather rain light") != "", "and a fog the weather does not hold")
	check(console.unmet("#weather rain none grow") != "", "and a darkness the weather does not hold")
	var dense: Dictionary = await console.run("#weather rain dense grow")
	check(bool(dense["ok"]) and console.unmet("#weather rain dense grow") == "", "A fog and a darkness that took are not unmet")
	var mobs: Dictionary = await console.run("#mobs off")
	check(bool(mobs["ok"]) and console.unmet("#mobs off") == "", "Mobs turned off are not unmet")
	check(console.unmet("#mobs theory") != "", "and mobs asked for are unmet while they are off")
	app.rig.follow_enabled = true
	check(console.unmet("#cam overview") != "", "An overview with the camera still following the body is unmet")
	app.rig.follow_enabled = false
	check_eq(console.unmet("#cam overview"), "", "and met once the camera left the body")
	await console.run("#weather rain")
	check(app.world_clock.previewing() and app.weather.previewing(), "The clock and the weather are on their previews")
	var live: Dictionary = await console.run("#live")
	check(bool(live["ok"]), "#live ends ok")
	check(not app.world_clock.previewing() and not app.weather.previewing(), "#live ends both previews")
	check(app.world_clock.is_processing(), "and the clock runs again")
	check_eq(console.unmet("#live"), "", "and nothing is left on a preview")
	check(console.unmet("#season nonsense") != "", "A season the clock does not hold is unmet")

func settle_features(console: CaptureConsole) -> void:
	var until: int = Time.get_ticks_msec() + 130000
	while not console.events.features_idle() and Time.get_ticks_msec() < until:
		await process_frame

func found_exits() -> int:
	var count: int = 0
	for exits: Variant in TypedRead.dict(app.knowledge.data, "exits").values():
		for record: Variant in (exits as Dictionary).values():
			count += 1 if (record as Dictionary).has("found") else 0
	return count
