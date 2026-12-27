extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const OPPOSITE: Dictionary = {"west": "east", "south": "north", "north": "south", "east": "west"}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not HeadlessWorld.require_drawing("tools/track_marks_capture.gd"):
		quit(1)
		return
	var out: String = HeadlessWorld.argument("out", "user://track_marks_capture")
	var map_path: String = HeadlessWorld.argument("map", "")
	var wanted_room: String = HeadlessWorld.argument("room", "")
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(300.0).timeout.connect(func() -> void: quit(2))
	if map_path.is_empty():
		push_error("track_marks_capture: --map=... is required")
		quit(1)
		return
	var app: MapExplorer = await HeadlessWorld.boot(self, map_path) as MapExplorer
	if app == null:
		return
	root.size = Vector2i(1600, 900)
	var room_id: String = _pick_room(app.catalogue, wanted_room)
	if room_id.is_empty():
		push_error("track_marks_capture: no suitable room found")
		quit(1)
		return
	var prev_steps: Array[Dictionary] = _neighbor_chain(app.catalogue, room_id)
	var clock := SessionClock.frozen_at(100.0)
	app.readers.track.clock = clock.seconds
	var link: OfflineLink = app.link as OfflineLink
	link.feed([
		[Protocol.MMAPPER_SESSION_STATE, {"upstream": "connected", "game": "playing", "role": "driving", "echo": true}],
		[Protocol.CHAR_VITALS, {"hp": 100, "maxhp": 100, "mana": 60, "maxmana": 60, "mp": 80, "maxmp": 80, "opponent": "", "position": "standing"}],
	])
	app.body_view.confirm_body(true)
	for step_entry: Dictionary in prev_steps:
		var step_room: String = str(step_entry["room"])
		var step_dir: String = str(step_entry["dir"])
		app.navigator.confirm_room(step_room, true)
		app.readers.track.note_room(step_room)
		app.readers.track.apply_track({
			"kind": "trail",
			"who": "a wounded orc",
			"enemy": false,
			"quality": "clear",
			"bloody": true,
			"dir": step_dir,
			"from": false,
			"age": "less than 1 hour",
		})
		clock.advance(20.0)
	app.navigator.confirm_room(room_id, true)
	app.readers.track.note_room(room_id)
	var warm_problem: String = await HeadlessWorld.await_drawn_view(self, app)
	if not warm_problem.is_empty():
		push_error("track_marks_capture: view did not draw: " + warm_problem)
		quit(1)
		return
	await HeadlessWorld.view_drawn(self, app, room_id)
	app.rig.yaw = 0.45
	app.rig.pitch = 0.90
	app.rig.camera.size = 20.0
	app.rig.settle_keep()
	app.rig.update_camera()
	app.hud.minimap.visible = true
	app.hud.set_map_large(false)
	app.hud.layout(Vector2(root.size))
	app.readers.track.apply_track({
		"kind": "trail",
		"who": "a wounded orc",
		"enemy": false,
		"quality": "clear",
		"bloody": true,
		"dir": "east",
		"from": false,
		"age": "less than 1 hour",
	})
	app.session_controller.track_marks.refresh()
	await _wait_frames(10)
	_save(out + "/01-track-trail.png")

	app.hud.set_map_large(true)
	app.hud.layout(Vector2(root.size))
	await _wait_frames(12)
	_save(out + "/03-track-large-map.png")

	app.hud.set_map_large(false)
	app.hud.layout(Vector2(root.size))
	app.readers.track.apply_track({"kind": "end", "why": "stopped"})
	app.readers.track.dismiss_notice()
	app.readers.track.apply_track({
		"kind": "room",
		"tracks": [
			{"who": "a wounded orc", "enemy": false, "count": 2, "quality": "clear", "bloody": true, "dir": "east", "from": false, "age": "less than 1 hour"},
			{"who": "a goblin", "enemy": false, "count": 0, "quality": "plain", "bloody": false, "dir": "east", "from": true, "age": "less than 1 hour"},
			{"who": "*Elrond*", "enemy": true, "count": 1, "quality": "apparent", "bloody": false, "dir": "north", "from": false, "age": "less than 2 hours"},
		],
	})
	app.session_controller.track_marks.refresh()
	await _wait_frames(10)
	_save(out + "/02-track-bare-room.png")
	quit(0)

func _pick_room(catalogue: MapCatalogue, wanted: String) -> String:
	if not wanted.is_empty() and catalogue.room_table.has(wanted):
		return wanted
	for id: String in catalogue.room_table.ids():
		var exits: Dictionary = catalogue.exits_of(id)
		if exits.has("east") and exits.has("north") and exits.size() >= 3:
			return id
	for id: String in catalogue.room_table.ids():
		if catalogue.exits_of(id).size() >= 2:
			return id
	return ""

func _neighbor_chain(catalogue: MapCatalogue, room_id: String) -> Array[Dictionary]:
	var chain: Array[Dictionary] = []
	for dir: String in ["west", "south", "north"]:
		var targets: Array[String] = catalogue.known_targets(room_id, dir)
		if not targets.is_empty():
			var step_dir: String = str(OPPOSITE.get(dir, "east"))
			chain.append({"room": targets[0], "dir": step_dir})
			var deeper: Array[String] = catalogue.known_targets(targets[0], dir)
			if not deeper.is_empty() and deeper[0] != room_id:
				chain.push_front({"room": deeper[0], "dir": step_dir})
			break
	return chain

func _wait_frames(count: int) -> void:
	for _i: int in range(count):
		await process_frame

func _save(path: String) -> void:
	root.get_texture().get_image().save_png(path)
	print("track marks capture: ", path)
