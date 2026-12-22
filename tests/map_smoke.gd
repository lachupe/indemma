# tier: map own
extends "res://tests/test_support.gd"

const CaptureDir = preload("res://tests/capture_dir.gd")
const MapSource = preload("res://tests/map_source.gd")
const SeedMaps = preload("res://tests/seed_maps.gd")
const LayoutRules = preload("res://tests/layout_rules.gd")
var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func write_file(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)

## The overlay being laid out on its thread taken up, and the rooms it builds again over frames built.
func settle_scene() -> void:
	if await await_frames_until(func() -> bool: return app.window.drawn_whole()):
		return
	check(false, "Neighborhood did not settle")

func run() -> void:
	var fixture: String = "user://map-test-%d" % OS.get_process_id()
	var text: String = SeedMaps.join(["room mume:999\nid 1\nname A & B\ncoord 1 -2 0\nterrain FOREST\narea The Shire\n"
		+ "description Preserve <prose>\nfuture one\nfuture two\nexit east\n  doorname gate\n  to 2\n  to 3\n  exitflag ROAD\n"
		+ "  exitflag DOOR\n  doorflag NO_PICK\nexit west\n  exitflag NO_EXIT\nexit north\n",
		"room mm:2\nid 2\ncoord 2 -2 0\n", "room mume:888\nid 3\ncoord 1 -2 1\n"])
	SeedMaps.write(fixture, text)
	var small := MapCatalogue.new()
	check(small.load_map(fixture), small.error)
	if not small.error.is_empty(): end_test(1); return
	check(small.rooms.size() == 3 and small.server_ids.size() == 2, "Identity indices")
	check(small.rooms["1"]["name"] == "A & B", "A name as written")
	check(small.field("1", "description") == "Preserve <prose>", "A text field as written")
	check(small.rooms["1"]["fields"]["future"] == ["one", "two"], "Repeated unknown fields")
	check(ExitRule.of_room(small.rooms, "1", "east") == ["2", "3"], "Multiple destinations retained")
	check(ExitRule.of_room(small.rooms, "2", "west").is_empty(), "No invented reverse exits")
	check(not "EXIT" in small.rooms["1"]["exits"]["west"]["flags"], "NO_EXIT inverted correctly")
	check("EXIT" in small.rooms["1"]["exits"]["north"]["flags"], "Empty exit normalized")
	check(small.rooms["1"]["exits"]["east"]["door_name"] == "gate" and small.rooms["1"]["exits"]["east"]["door_flags"] == ["NO_PICK"], "Door information preserved")
	check(small.neighborhood("1") == ["1", "2"], "Neighborhood stays on selected level")
	SeedMaps.write(fixture, text.replace("room mume:888", "room mume:999"))
	check(not MapCatalogue.new().load_map(fixture), "Duplicate remote IDs rejected")
	SeedMaps.write(fixture, text.replace("coord 1 -2 1\n", ""))
	check(not MapCatalogue.new().load_map(fixture), "A room without coordinates rejected")
	SeedMaps.write(fixture, text.replace("id 3\n", "id 1\n"))
	check(not MapCatalogue.new().load_map(fixture), "Duplicate local IDs rejected")
	SeedMaps.write(fixture, text.replace("room mm:2\n", "room mm:5\n"))
	check(not MapCatalogue.new().load_map(fixture), "A room keyed mm: by another id rejected")
	SeedMaps.write(fixture, text)

	var overlay_file: String = "user://map-test-overlay-%d.json" % OS.get_process_id()
	var local_file: String = "user://map-test-local-%d.json" % OS.get_process_id()

	# Four levels compose: terrain, then the region the room's area names, then the room.
	write_file(overlay_file, JSON.stringify({
		"schema": 2, "world": "mume",
		"terrain": {"FOREST": {"tree_scale": 0.5, "vegetation": 1.0, "ground_color": "223344"}},
		"regions": {"shire": {"vegetation": 1.6, "ground_color": "558844"}},
		"areas": {"The Shire": {"region": "shire"}},
		"rooms": {"1": {"ground_color": "ffaa00", "server_id": "999"}},
	}))
	var visuals: MapOverlay = RoomLook.adopt(MapOverlay.new())
	check(OverlayMerge.load_file(visuals, overlay_file, small), visuals.error)
	var resolved: Dictionary = visuals.resolve(small, "1")
	check(resolved["tree_scale"] == 0.5, "Terrain level applies")
	check(resolved["vegetation"] == 1.6, "Region overrides terrain")
	check(resolved["ground_color"] == "ffaa00", "Room overrides region")
	check(visuals.region_of(small, "1") == "shire", "Region is reached through the room's area")
	check(visuals.resolve(small, "2").is_empty(), "A room in no region and no terrain entry resolves empty")

	# A later file changes one field without restating the entry it belongs to.
	write_file(local_file, JSON.stringify({
		"schema": 2, "world": "mume",
		"terrain": {}, "regions": {"shire": {"vegetation": 0.2}}, "areas": {}, "rooms": {},
	}))
	check(OverlayMerge.load_files(visuals, [overlay_file, local_file], small), visuals.error)
	check(visuals.resolve(small, "1")["vegetation"] == 0.2, "A later file overrides one field")
	check(visuals.data["regions"]["shire"]["ground_color"] == "558844", "and leaves the rest alone")
	check(visuals.sources.size() == 2, "Both sources are recorded")

	# Reimporting renumbers map-file ids. Overrides are keyed by those ids, so the recorded
	# server id is what reveals that an override has landed on a different room.
	var reimport := MapCatalogue.new()
	SeedMaps.write(fixture, text.replace("room mume:999", "room mume:777"))
	check(reimport.load_map(fixture), "Reimport with a changed server id")
	check(OverlayMerge.load_files(visuals, [overlay_file], reimport), visuals.error)
	check(visuals.warnings.size() == 1 and "777" in visuals.warnings[0], "Moved room is reported, not silently applied")
	SeedMaps.write(fixture, text)

	# Authored files are validated rather than partially applied.
	write_file(local_file, '{"schema":2,"world":"mume","rooms":{"1":{"tree_scale":999}}}')
	check(not OverlayMerge.load_file(visuals, local_file, small), "Out-of-range value rejected")
	write_file(local_file, '{"schema":2,"world":"mume","rooms":{"1":{"colour":"ff0000"}}}')
	check(not OverlayMerge.load_file(visuals, local_file, small), "Unknown field rejected")
	check(visuals.resolve(small, "1")["ground_color"] == "ffaa00", "A rejected file does not replace loaded data")

	# Schema 1 keyed rooms by server id, which cannot be rewritten into map-file ids here.
	write_file(local_file, '{"schema_version":1,"world":"mume","profiles":{"FOREST":{"tree_scale":1.5}},"rooms":{"mume:999":{"note":"old"}}}')
	check(OverlayMerge.load_file(visuals, local_file, small), visuals.error)
	check(visuals.resolve(small, "1")["tree_scale"] == 1.5, "Schema 1 terrain profiles still load")
	check(visuals.data["rooms"].is_empty(), "Schema 1 room keys are not guessed at")
	check(visuals.warnings.size() == 1 and "schema-1" in visuals.warnings[0], "and the loss is reported")

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	var deadline: int = Time.get_ticks_msec() + 30000
	while app.loading and Time.get_ticks_msec() < deadline:
		await process_frame
	check(not app.loading and app.catalogue != null, "Full map loaded asynchronously: " + app.contexts.ui.notice())
	mem("world loaded")
	if app.catalogue == null: end_test(1); return
	check(not app.catalogue.rooms.is_empty() and not app.catalogue.server_ids.is_empty(), "Full catalogue indexed")
	if app.catalogue.server_ids.is_empty(): end_test(1); return
	check(app.catalogue.server_ids.size() <= app.catalogue.rooms.size(), "Remote IDs index a subset of rooms")
	for failure: String in LayoutRules.failures(app.layout, app.catalogue):
		check(false, failure)
	mem("layout rules")
	check(app.objects_view.pile in app.window.extra_tooltip_targets, "The pile on the floor keeps its tooltip in the window a load builds")
	var loaded_rooms: int = app.catalogue.rooms.size()
	var remote_id: String = app.catalogue.server_ids.keys()[0]
	check(app.navigator.resolve_reference(remote_id) == app.catalogue.server_ids[remote_id] and app.navigator.resolve_reference("local:1") == "1", "Search identities")
	await settle_scene()
	check(app.window.views.size() <= app.window.limit, "Only bounded neighborhood instantiated")
	var original: MapRoomView = app.window.views["1"]
	check(app.navigator.confirm_room("5", false, 1000), "Adjacent confirmation")
	check(app.window.views["1"] == original, "Retained rooms reuse scene instances")
	check(app.body_view.current == "5", "Logical state immediate")
	app.actor.move_to(app.window.center("5"), 1.0)
	await process_frame
	app.navigator.confirm_room("1", false, 1100)
	check(is_equal_approx(app.timing.duration, 0.1 * MovementTiming.SHARE), "100 ms animation budget: %f" % app.timing.duration)
	app.navigator.confirm_room("5", false, 1350)
	check(is_equal_approx(app.timing.duration, 0.25 * MovementTiming.SHARE), "250 ms animation budget: %f" % app.timing.duration)
	check(app.actor.target_position.is_equal_approx(app.walker.player_spot("5", "west")), "Latest confirmation replaces movement target")
	check(app.walker.player_spot("5", "west").is_equal_approx(app.window.center("5") + Vector3(-3, 0, 0)),
		"A player who walked in stands a little short of the middle, on the side they came in by")
	var far: String = ""
	for id: String in app.catalogue.rooms:
		if app.catalogue.coordinate(id).distance_to(app.catalogue.coordinate("1")) > 300:
			far = id
			break
	check(not far.is_empty(), "Distant teleport test destination")
	app.navigator.confirm_room(far, true)
	var landing: Vector3 = app.walker.player_spot(far, "")
	check(app.actor.position.is_equal_approx(landing), "Teleport snaps actor to the room's stand spot")
	check(app.rig.focus.is_equal_approx(app.actor.position + OrbitRig.FOLLOW_OFFSET), "Teleport snaps camera")
	await create_timer(0.25).timeout
	check(app.actor.position.is_equal_approx(landing), "Cancelled tween cannot move actor after teleport")
	check(not app.window.views.has("1"), "Old distant rooms unloaded")
	check(await await_frames_until(func() -> bool: return app.window.views.has(far)), "The room a teleport ends in is built")
	app.navigator.confirm_room("258", true)
	app.navigator.confirm_room("90", true)
	await settle_scene()
	for id: String in app.window.views:
		check(id in app.window.desired, "No stale generation geometry after rapid teleports")
	check(app.window.views["90"].terrain == "FOREST", "Terrain classification")
	var roads: int = 0
	for room: MapRoomView in app.window.views.values(): roads += room.paths.size()
	check(roads > 0, "Real ROAD exit flags generate paths")
	app.window.toggle_grid()
	var generated_before: int = app.window.created_count
	app.navigator.confirm_room("90")
	check(app.window.created_count == generated_before, "Repeated room observation does not rebuild")
	check(not app.navigator.confirm_room("not-a-room", true) and app.body_view.current == "90", "Unknown destination preserves current room")
	var before: Dictionary = app.overlay.room_entry("90")
	app.document.cycle_environment()
	var edited: String = str(app.overlay.room_entry("90").get("environment", ""))
	check(edited in ["outdoor", "interior"] and edited != str(before.get("environment", "")), "The editor's room look change is held in the overlay")
	app.document.save_overlay(overlay_file)
	var saved: Variant = JsonFile.read_quiet(overlay_file)
	var saved_rooms: Dictionary = TypedRead.dict(TypedRead.dict_of(saved), "rooms")
	check(saved_rooms.values().any(func(entry: Variant) -> bool: return str(TypedRead.dict_of(entry).get("environment", "")) == edited),
		"The saved layer holds the change for the next bake")
	app.document.load_overlay(MapSource.OVERLAY)
	check(OverlayIO.same(app.overlay.room_entry("90"), before), "Another layer chosen drops the unsaved changes: the map is the baked one")
	app.startup_watch.begin_load("/missing-map.xml", "")
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	check(app.body_view.current == "90" and app.catalogue.rooms.size() == loaded_rooms, "Failed map load preserves active world")
	app.contexts.ui.tell("Full map loaded · separate overlay · offline exploration")
	await settle_scene()
	check(app.lighting.settings_changed.is_connected(app.remember_settings), "A flashes setting chosen from the Sky menu is remembered")
	await pile_checks()
	await fight_zoom_checks()
	await moving_wheel_checks()
	# By hand only (docs/current/world-streaming.md, "Loading a map": with a window, for three pictures): no run of the suite passes --capture.
	if "--capture" in OS.get_cmdline_user_args():
		root.size = Vector2i(1400, 900)
		app.camera_controller.nearby_view()
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(CaptureDir.path("map-neighborhood.png"))
		app.camera_controller.focus_room()
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(CaptureDir.path("map-room.png"))
		app.navigator.confirm_room("1", true)
		await settle_scene()
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(CaptureDir.path("map-interior.png"))
	print("Map load: %d ms; %d records; %d active scene rooms" % [app.catalogue.load_ms, app.catalogue.rooms.size(), app.window.views.size()])
	print("PASS: XML/identity/overlay roundtrip, bounded reuse, 100/250 ms movement, teleport cancellation, terrain/roads, error recovery, overlay changes reach the light and the minimap, a bare floor has no tooltip, a fight on the move keeps the player's zoom and hand" if not failed else "FAIL: map checks")
	SeedMaps.remove(fixture)
	for path: String in [overlay_file]: DirAccess.remove_absolute(path)
	end_test(1 if failed else 0)

## A fight begun on the move. The pace has the camera out, the combat camera closes in on the fight
## and eases back once it is over, straight to the zoom the player chose rather than out to the
## pace's size first, and that zoom comes through it untouched: the two used to take each other's
## sizes for the player's hand, and a fight after a run left the camera closed in on the character.
func fight_zoom_checks() -> void:
	app.navigator.confirm_room("1", true)
	app.camera_controller.focus_room()
	await process_frame
	for id: String in ["5", "1", "5", "1"]:
		app.navigator.confirm_room(id)
	await create_timer(0.3).timeout
	# Camera: pacing between two rooms now frames just those two and half a room around them (see
	# tests/travel_zoom_smoke.gd), no longer the several rooms each way it went out to.
	check(app.travel_zoom.scale > 1.2, "Quick steps take the camera out: %f" % app.travel_zoom.scale)
	app.vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await create_timer(1.0).timeout
	check(app.combat_camera.framing, "The fight is framed")
	check(is_equal_approx(app.zoom_base, 21.0), "and the player's zoom is not taken from the framing: %f" % app.zoom_base)
	check(app.rig.camera.size >= CombatCamera.MIN_SIZE - 0.01, "which closes in no further than its own tightest: %f" % app.rig.camera.size)
	# From the framing on, through the rest of the fight and after it, the camera is never wider
	# than the player's own zoom: it used to ease out to the size the pace had it at when the fight
	# began, and only then back in.
	var framed: float = app.rig.camera.size
	var widest: float = await widest_over(0.5)
	app.vitals.receive("Char.Vitals", {"opponent": null})
	widest = maxf(widest, await widest_over(4.5))
	check(widest <= maxf(21.0, framed) + 0.5, "The camera does not go out to the pace's size after the fight: %f" % widest)
	check(not app.combat_camera.framing and is_equal_approx(app.zoom_base, 21.0),
		"After the fight the zoom is the player's own: %f" % app.zoom_base)
	check(absf(app.rig.camera.size - 21.0) < 0.5, "and the camera comes back in to it: %f" % app.rig.camera.size)

	# The wheel during a fight begun on the move: the size the player chose is theirs afterwards,
	# and the pace starts over from it instead of dividing it by how far out it had the camera.
	for id: String in ["5", "1", "5", "1"]:
		app.navigator.confirm_room(id)
	await create_timer(0.3).timeout
	check(app.travel_zoom.scale > 1.2, "Quick steps take the camera out again: %f" % app.travel_zoom.scale)
	app.vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await create_timer(1.0).timeout
	app.rig.camera.size = 16.0
	app.rig.update_camera()
	# The combat camera sees the hand on the wheel on a frame of its own, as it would a real one.
	await process_frame
	await process_frame
	app.vitals.receive("Char.Vitals", {"opponent": null})
	await create_timer(1.5).timeout
	check(not app.combat_camera.framing and is_equal_approx(app.zoom_base, 16.0),
		"A zoom chosen during the fight is the player's own afterwards: %f" % app.zoom_base)
	check(absf(app.rig.camera.size - 16.0) < 0.5, "and the camera stays at it: %f" % app.rig.camera.size)
	app.navigator.confirm_room("5")
	await create_timer(0.3).timeout
	check(app.rig.follow_target == app.actor and app.rig.follow_enabled, "and the next step is followed")
	check(absf(app.rig.camera.size - 16.0) < 0.5, "at that zoom: %f" % app.rig.camera.size)

	# A pan during the fight: the view stays where the player took it, and the next step picks the
	# character up again rather than the fight's middle.
	app.vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await create_timer(1.0).timeout
	check(app.combat_camera.framing, "Another fight is framed")
	app.rig.pan(Vector2(80.0, 0.0))
	app.rig.update_camera()
	await process_frame
	await process_frame
	app.vitals.receive("Char.Vitals", {"opponent": null})
	await create_timer(1.5).timeout
	check(not app.rig.follow_enabled, "A pan during the fight is left where the player took it")
	app.navigator.confirm_room("1")
	await process_frame
	check(app.rig.follow_target == app.actor and app.rig.follow_enabled,
		"and the next step follows the character, not the fight's middle")

	# Two fights back to back: a zoom chosen during the first is still the player's when the second
	# begins before the pace has taken it up.
	# The second begins 0.3 s after the first ended, counted from the frame the first was no longer framed, and must
	# find the pace still waiting on the first (CameraController.FIGHT_EASE_MS, 750 ms after the last frame it was
	# framed). Until 2026-10-08 a timer of 0.3 s stood here and the wait was checked once: on a machine whose frames
	# run to a second (the overlays adopted above leave some) one long frame took the 450 ms to spare and the check
	# failed, though nothing it holds had gone wrong. Now a first fight whose window a long frame took is fought
	# again, three times at the most; the second fight is still only begun inside the window, and that it was is
	# still checked.
	var in_time: bool = false
	var spare: int = 0
	for attempt: int in range(3):
		app.camera_controller.focus_room()
		await process_frame
		app.vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
		await create_timer(1.0).timeout
		app.rig.camera.size = 16.0
		app.rig.update_camera()
		await process_frame
		await process_frame
		app.vitals.receive("Char.Vitals", {"opponent": null})
		await await_frames_until(func() -> bool: return not app.combat_camera.framing, 2.0)
		var ended: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - ended < 300:
			await process_frame
		spare = app.camera_controller.fight_over_ms - Time.get_ticks_msec()
		in_time = spare > 0
		if in_time:
			break
		print("map smoke: a long frame took the wait after the first fight (%d ms over, attempt %d); fought again" % [-spare, attempt + 1])
		await create_timer(1.5).timeout
	print("map smoke: the second fight begins %d ms before the pace would take up the first's zoom" % spare)
	check(in_time, "the second fight begins while the pace still waits on the first")
	app.vitals.receive("Char.Vitals", {"opponent": "the one-eyed orc"})
	await create_timer(1.0).timeout
	app.vitals.receive("Char.Vitals", {"opponent": null})
	await create_timer(1.5).timeout
	check(is_equal_approx(app.zoom_base, 16.0) and absf(app.rig.camera.size - 16.0) < 0.5,
		"a zoom chosen in the first fight survives a second begun straight after: %f, %f" % [app.zoom_base, app.rig.camera.size])

func moving_wheel_checks() -> void:
	app.navigator.confirm_room("1", true)
	app.camera_controller.focus_room()
	await process_frame
	var resting: float = app.zoom_base
	for id: String in ["5", "1", "5", "1"]:
		app.navigator.confirm_room(id)
	await create_timer(0.4).timeout
	check(app.travel_zoom.scale > 1.2, "Quick steps take the camera out before the wheel is turned: %f" % app.travel_zoom.scale)
	app.rig.wheel(false)
	await process_frame
	await process_frame
	var turned_to: float = app.rig.camera.size
	for id: String in ["5", "1"]:
		app.navigator.confirm_room(id)
	await create_timer(0.4).timeout
	check(absf(app.rig.camera.size - turned_to) < 0.5, "A notch in on the move stays on screen: %f, %f" % [turned_to, app.rig.camera.size])
	check(is_equal_approx(app.zoom_base, resting), "and leaves the resting zoom alone: %f, %f" % [app.zoom_base, resting])
	await create_timer(TravelZoom.HOLD_MS / 1000.0 + 1.5).timeout
	check(absf(app.rig.camera.size - resting) < 0.5, "which the camera is back at after the stop: %f" % app.rig.camera.size)
	app.rig.wheel(false)
	await process_frame
	await process_frame
	check(is_equal_approx(app.zoom_base, resting * 0.9), "At rest a notch in is the resting zoom's: %f" % app.zoom_base)

	app.zoom_base = OrbitRig.CLOSEST
	app.travel_zoom.forget_choice()
	for id: String in ["5", "1", "5", "1"]:
		app.navigator.confirm_room(id)
	await create_timer(TravelZoom.HOLD_MS / 1000.0 + 0.1).timeout
	check(app.travel_zoom.scale > 1.05, "The camera is on its way back in to the closest zoom: %f" % app.travel_zoom.scale)
	app.rig.wheel(false)
	await process_frame
	await process_frame
	check(app.zoom_base >= OrbitRig.CLOSEST - 0.001, "A notch in while the camera comes back leaves the resting zoom at the wheel's limit: %f" % app.zoom_base)

	app.camera_controller.focus_room()
	app.zoom_base = 40.0
	app.travel_zoom.choose(18.0, INF)
	for id: String in ["5", "1", "5", "1"]:
		app.navigator.confirm_room(id)
	await create_timer(0.8).timeout
	check(absf(app.rig.camera.size - 18.0) < 1.5, "With the resting zoom further out, a run goes in to its own size: %f" % app.rig.camera.size)
	app.rig.wheel(false)
	await process_frame
	await process_frame
	check(app.travel_zoom.chosen < 17.5 and is_equal_approx(app.zoom_base, 40.0), "a notch in there is the run's too: %f, %f" % [app.travel_zoom.chosen, app.zoom_base])
	await create_timer(TravelZoom.HOLD_MS / 1000.0 + 1.5).timeout
	check(absf(app.rig.camera.size - 40.0) < 0.5, "and the camera goes back out after the stop: %f" % app.rig.camera.size)
	app.navigator.confirm_room("5", true)
	await process_frame
	check(is_finite(app.travel_zoom.chosen), "A relocation keeps the size on the move")
	app.camera_controller.reset_view()
	check(is_inf(app.travel_zoom.chosen) and is_equal_approx(app.travel_zoom.past_limit, 1.0) and is_equal_approx(app.zoom_base, resting),
		"Reset view puts both sizes back: %f, %f" % [app.travel_zoom.chosen, app.zoom_base])
	app.navigator.confirm_room("1", true)
	app.camera_controller.focus_room()
	await process_frame

## The widest the map camera stands, frame by frame, over the next `seconds`.
func widest_over(seconds: float) -> float:
	var widest: float = app.rig.camera.size
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame
		widest = maxf(widest, app.rig.camera.size)
	return widest

## The pile on the floor names what is lying there, and nothing once the room's floor is bare: the
## tooltip picks by the pile's extent whether it is shown or not, and a leftover one would name
## the last room's things wherever the pile next stood.
func pile_checks() -> void:
	app.objects_view.show_items(PackedStringArray(["a sword"]))
	await process_frame
	var pile: Node3D = app.objects_view.pile
	var point: Vector2 = app.rig.camera.unproject_position(pile.global_position)
	var found: Dictionary = PropTooltip.pick(app.rig.camera, {}, point, app.window.extra_tooltip_targets)
	check(found.get("holder") == pile, "The pile names what lies on the floor")
	app.objects_view.show_items(PackedStringArray())
	check(not pile.has_meta("extent") and not pile.has_meta("tooltip"), "A bare floor leaves the pile no extent or words")
	check(PropTooltip.pick(app.rig.camera, {}, point, app.window.extra_tooltip_targets).is_empty(),
		"and the tooltip finds nothing where it stood")
