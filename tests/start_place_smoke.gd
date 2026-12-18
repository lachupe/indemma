# tier: map
extends "res://tests/test_support.gd"

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_choice()
	await check_entry()
	print("start_place_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)

func made_room(id: String, area: String, flags: Array, x: int) -> Dictionary:
	return {"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {}, "map_position_enu": [x, 0, 0],
		"fields": {"terrain": ["FIELD"], "area": [area], "mobflag": flags}, "exits": {}}

func check_choice() -> void:
	var map := MapCatalogue.new()
	map.index_room(made_room("7", "the Blue Mountains", [], 0))
	map.index_room(made_room("12", "Bree", [], 1))
	map.index_room(made_room("15", "Bree", ["RENT"], 2))
	map.index_room(made_room("9", "Bree", ["SHOP"], 3))
	map.index_room(made_room("20", "Bree", ["RENT"], 4))
	check_eq(StartPlace.in_area(map, "Bree", ""), "15", "a zone's start is its first room with an inn (RENT)")
	check_eq(StartPlace.in_area(map, "bree", "12"), "12", "the character's last room in the game wins where it lies in the zone")
	check_eq(StartPlace.in_area(map, "Bree", "7"), "15", "a last room in another zone does not")
	check_eq(StartPlace.in_area(map, "Blue Mountains", ""), "7", "a zone without an inn starts at its first room; a leading 'the' does not matter")
	check_eq(StartPlace.in_area(map, "Mordor", ""), "", "a zone the map does not hold names no start place")
	check_eq(StartPlace.in_area(map, "", "12"), "", "an account row without a zone names none")

func check_entry() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	link.attached = false
	link.driving = false
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle()
	app.startup_watch.begin_load(map_path, MapOverlay.REGIONS)
	var deadline: int = Time.get_ticks_msec() + 600000
	while (app.catalogue == null or app.startup.is_active()) and Time.get_ticks_msec() < deadline:
		await process_frame
	check(not app.startup.is_active(), "the start settles")
	var watch: StartupWatch = app.startup_watch
	var window: MapWindow = app.window
	check(not watch.loaded_room.is_empty() and app.body_view.body_room == watch.loaded_room and window.drawn_whole(),
		"the Loading builds the window at the load's start room (%s) before Play opens" % watch.loaded_room)
	check_eq(app.catalogue.field(watch.loaded_room, "area"), "the Blue Mountains", "the offline start lies in the Blue Mountains")
	var start: StartController = app.start_controller
	start.setup()
	var account: AccountScreenScript = app.account_screen
	var target: String = StartPlace.in_area(app.catalogue, "Bree", "")
	check(not target.is_empty() and target != watch.loaded_room, "Bree has a start room (%s)" % target)
	account.chars = {"chars": [{"name": "Wanderer", "area": "Bree"}]}
	var sent: Array[String] = []
	var early: Array[String] = []
	account.enter = func(text: String) -> bool:
		if not (app.body_view.body_room == target and window.drawn_whole() and app.contexts.map.world_ready()):
			early.append(text)
		sent.append(text)
		return true
	var began: int = Time.get_ticks_msec()
	account.play_now("Wanderer")
	check(sent.is_empty(), "the login waits while the zone's rooms are built")
	check_eq(app.startup.again(), "rooms", "the Loading step runs again for the start place")
	check(not app.contexts.map.world_ready(), "and Play says the world is being prepared meanwhile")
	await process_frame
	check(app.loading_panel.visible and "Building the start place" in app.loading_panel.line.text,
		"the loading line shows the start place being built (%s)" % app.loading_panel.line.text)
	deadline = Time.get_ticks_msec() + 120000
	while sent.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	var took: int = Time.get_ticks_msec() - began
	check_eq(sent, ["play Wanderer"], "the character is logged in once its place is built")
	check(early.is_empty(), "never before the place's rooms are built: %s" % str(early))
	print("start_place_smoke: the start place %s (Bree) built in %d ms, %d rooms in the window" % [target, took, window.created_count])
	start.phase = "offline"
	start.set_in_game(false)
	start.enter_offline()
	check(not start.in_game and app.startup.again() == "rooms", "an offline character after an online one waits for the Blue Mountains to be built")
	deadline = Time.get_ticks_msec() + 120000
	while not start.in_game and Time.get_ticks_msec() < deadline:
		await process_frame
	check(start.in_game and app.body_view.body_room == watch.loaded_room and window.drawn_whole(),
		"and comes in at the load's start room once it is built")
	app.queue_free()
	await settle()
