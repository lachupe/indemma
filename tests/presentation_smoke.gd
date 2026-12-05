# tier: fast
extends "res://tests/test_support.gd"
const CaptureDir = preload("res://tests/capture_dir.gd")

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")
func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String = "CAVERN") -> void:
	map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": "Cave " + id, "map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func link(map: MapCatalogue, id: String, direction: String, target: String) -> void:
	map.rooms[id]["exits"][direction] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [target]}

## A picture through the capture console (FEAT.355): the view read afresh where the body stands, taken once settled, no sleep.
var console: CaptureConsole
func capture(path: String) -> void:
	if console == null:
		console = CaptureConsole.new(app as MapExplorer, self, path.get_base_dir())
	console.out = path.get_base_dir()
	console.events.room = str(app.body_view.current)
	console.events.mark()
	var taken: Dictionary = await console.run("#shot %s" % path.get_file().get_basename())
	check(bool(taken["ok"]), "The console took %s: %s" % [path.get_file(), taken.get("error", "")])

func run() -> void:
	# Rock used to be a hand-built cliff whose faces had to be checked for winding. It comes
	# from a pack now, so what matters instead is that a piece is asked for at the size it
	# is meant to be: sizing a wide flat rock by its height is what made mountains bare.
	var sized: Dictionary[String, Array] = {}
	TerrainDressing.strew(sized, "outcrop", Vector3(6.0, 0, 6.0), 2.0, 0.0)
	check(sized.has("outcrop") and sized["outcrop"].size() == 1, "A rock is placed by width")
	var width: Vector3 = (sized["outcrop"][0] as Transform3D).basis.get_scale()
	check(is_equal_approx(width.x * NatureKit.radius_of("outcrop") * 2.0, 2.0), "and comes out the width asked for")

	var tall: Dictionary[String, Array] = {}
	TerrainDressing.plant(tall, "tree_conifer", Vector3(6.0, 0, 6.0), 4.0, 0.0)
	check(tall.has("tree_conifer"), "A tree is placed by height")
	var grown: Vector3 = (tall["tree_conifer"][0] as Transform3D).basis.get_scale()
	check(is_equal_approx(grown.y * NatureKit.height_of("tree_conifer"), 4.0), "and stands the height asked for")
	# A wall piece is a flat rectangle on one side and rock on the other, and only one of
	# those belongs facing the room. The carved side is at local -Z, so local +Z is what
	# must point out of the boundary; rotated the other way the walls come out carved on the
	# outside and blank everywhere anyone stands.
	if WallKits.available():
		var wall: Mesh = CaveKit.mesh("wall")
		var span: AABB = wall.get_aabb()
		check(span.position.z < -0.1 and span.end.z <= 0.01, "The rock reaches away along local -Z")
		check(absf(absf(span.position.z) - CaveKit.WALL_DEPTH) < 0.05,
			"CaveKit.WALL_DEPTH matches the mesh it describes")
		for side: int in range(4):
			var normal: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]
			var turned: Vector3 = Basis(Vector3.UP, CaveKit.facing(normal)) * Vector3.BACK
			check(turned.dot(normal) > 0.99, "The flat back faces out of the room on every side")
			var rock: Vector3 = Basis(Vector3.UP, CaveKit.facing(normal)) * Vector3.FORWARD
			check(rock.dot(normal) < -0.99, "and the carved side faces in")

	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	for y: int in range(3):
		for x: int in range(3): add_room(map, str(y * 3 + x), Vector3i(x, y, 0))
	for id: String in map.rooms:
		for side: int in range(4):
			var neighbors: Array = map.cells.get(map.coordinate(id) + MapPresentation.OFFSETS[side], [])
			if not neighbors.is_empty(): link(map, id, MapPresentation.SIDES[side], str(neighbors[0]))
	for side: int in range(4):
		check(MapPresentation.boundary(map, overlay, "4", side)["kind"] == "none", "Connected cave center has no internal walls")
	check(MapPresentation.boundary(map, overlay, "0", 0)["kind"] == "rock", "Cave outside edge stays enclosed")
	# A hand switches a closed side's border off (`boundaries` {side: "none"}, MapPresentation.hand_none()): from either room's
	# copy, whatever the room across would draw unstated; another kind stated on it, or a way through it, keeps its own rules.
	var fields := MapCatalogue.new()
	var hand := MapOverlay.new()
	add_room(fields, "1", Vector3i(0, 0, 0), "MOUNTAINS")
	add_room(fields, "2", Vector3i(1, 0, 0), "FIELD")
	hand.set_room_entry("2", {"boundaries": {"west": "none"}})
	check(MapPresentation.boundary(fields, hand, "1", 2)["kind"] == "none" and MapPresentation.boundary(fields, hand, "2", 0)["kind"] == "none",
		"A hand's none on the field's copy switches the side off from both rooms: %s, %s" % [MapPresentation.boundary(fields, hand, "1", 2)["kind"],
		MapPresentation.boundary(fields, hand, "2", 0)["kind"]])
	hand.set_room_entry("1", {"boundaries": {"east": "hedge"}})
	check(MapPresentation.boundary(fields, hand, "1", 2)["kind"] == "hedge", "Another kind stated on the side keeps it")
	hand.set_room_entry("1", {})
	hand.set_room_entry("2", {})
	check(MapPresentation.boundary(fields, hand, "1", 2)["kind"] != "hedge", "Taking the entry out undoes it")
	map.rooms["5"]["exits"].erase("west")
	RoomFactFixture.bake(map, overlay)
	check(ExitSigns.warning(map, "4", "east") == "ONE WAY", "Directed connection warns at departure")
	check(ExitSigns.warning(map, "5", "west") == "NO RETURN", "Incoming-only opening warns against reverse movement")
	check(MapPresentation.boundary(map, overlay, "5", 0)["kind"] == "none", "One-way opening is physically shared")
	check(ExitRule.of_room(map.rooms, "5", "west").is_empty(), "Visual opening does not invent a reverse exit")
	add_room(map, "10", Vector3i(3, 2, 0))
	link(map, "8", "east", "10")
	link(map, "10", "west", "8")
	map.rooms["8"]["exits"]["east"].merge({"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "moonstone"}, true)
	link(map, "10", "down", "8")
	map.rooms["10"]["exits"]["down"].merge({"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "stonehatch"}, true)
	check(MapPresentation.secret_door(MapPresentation.door_entry(map, "10", 0)), "Mapped secret door style is shared from both sides")
	add_room(map, "11", Vector3i(3, 1, 0))
	map.rooms["11"]["fields"]["loadflag"] = ["TREASURE", "DEATHTRAP"]
	link(map, "5", "east", "11")
	RoomFactFixture.bake(map, overlay)
	check(ExitSigns.warning(map, "5", "east") == "DEATH", "Death warning takes priority over one way")
	# An exit the map gives two rooms, a stray one far off with no way back first: the step takes the
	# one beside with a way back, and the exit is not called one way (the Old East Road into Bree).
	add_room(map, "12", Vector3i(9, 9, 0))
	map.rooms["7"]["exits"]["west"]["outgoing"].push_front("12")
	check(MapPresentation.ranked_targets(map, "7", "west") == ["6", "12"], "The room with a way back comes first")
	check(MapPresentation.step_target(map, "7", "west") == "6" and not MapPresentation.step_tied(map, "7", "west"),
		"and a step takes it without asking")
	RoomFactFixture.bake(map, overlay)
	check(ExitSigns.warning(map, "7", "west") == "", "A stray destination does not make the exit one way")
	# How a way is gone, from its flags, and the marks it gets.
	check(MapPresentation.exit_manner({"flags": ["EXIT", "CLIMB"]}) == "climb", "A climb is named")
	check(MapPresentation.exit_manner({"flags": ["EXIT", "FALL"]}) == "fall", "and a fall")
	check(MapPresentation.exit_manner({"flags": ["EXIT", "DAMAGE"]}) == "hurts", "and a way that hurts")
	check(MapPresentation.exit_manner({"flags": ["EXIT", "CLIMB", "FALL", "DAMAGE"]}) == "climb, may fall", "and a climb one may fall from")
	check(MapPresentation.exit_manner({"flags": ["EXIT"]}) == "" and MapPresentation.exit_manner({"flags": ["CLIMB"]}) == "",
		"but not a walk, nor a way that is no exit")
	map.rooms["1"]["exits"]["east"]["flags"].append("CLIMB")
	map.rooms["3"]["exits"]["east"]["flags"].append("FALL")
	# A way MUME has that nobody has mapped (the way down beside the Brandywine Bridge): drawn, named,
	# and listed on the room panel, with nowhere to go.
	map.rooms["2"]["exits"]["down"] = {"flags": ["EXIT", "NO_MATCH", "UNMAPPED"], "door_flags": [], "door_name": "", "outgoing": []}
	RoomFactFixture.bake(map, overlay)
	check(ExitSigns.warning(map, "2", "down") == "NOT MAPPED", "A way nobody has mapped is named as such")
	check(ExitSigns.flag_words(map, "2", "down") == PackedStringArray(["unmapped"]),
		"and the room panel's flags line calls it unmapped")
	# The flags line's words for a way (InfoBar.flag_line()).
	check("climb" in ExitSigns.flag_words(map, "1", "east"), "A climb is flagged climb")
	check("deathtrap" in ExitSigns.flag_words(map, "5", "east") and not "oneway" in ExitSigns.flag_words(map, "5", "east"),
		"a way into a deathtrap deathtrap, and not one way as well")
	check("oneway" in ExitSigns.flag_words(map, "4", "east"), "a way with no way back oneway")
	check(ExitSigns.flag_words(map, "8", "east").has("hidden"), "and a secret door hidden")
	check(ExitSigns.flag_words(map, "7", "west").has("2 rooms"), "and an exit the map gives two rooms says so")
	map.rooms["0"]["fields"]["ridable"] = ["RIDABLE"]
	map.rooms["1"]["fields"]["ridable"] = ["NOT_RIDABLE"]
	RoomFactFixture.bake(map, overlay)
	check(ExitSigns.flag_words(map, "0", "east").has("noride") and not ExitSigns.flag_words(map, "1", "west").has("noride"),
		"From a room a horse is ridden in to one it is not: noride; the other way round, nothing")
	# Which way a climb goes, from the heights the rooms stand at.
	LayoutLand.apply_elevation(map.layout, {"heights": {"2": 3.0}})
	check(MapPresentation.climb_way(map, "1", "east") == "up", "A climb to a room standing higher goes up")
	check(MapPresentation.climb_way(map, "2", "west") == "down", "and back from it, down")
	check(MapPresentation.climb_way(map, "3", "east") == "", "and a way between rooms level with each other neither")
	check(MapPresentation.climb_way(map, "10", "down") == "down", "A way down goes down")
	LayoutLand.apply_elevation(map.layout, {})
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, overlay, "4")
	app.navigator.confirm_room("4", true)
	for frame: int in range(30): await process_frame
	for side: int in range(4):
		check(app.window.views["4"].wall_groups[side].get_child_count() == 0, "Cave center renders no wall panels")
	# A secret door's look (its cover until found, then the surround's own door, never a built frame: the user, 2026-11-08) is
	# WayObject's, the one side drawer since FIX.794 slice 2c, and held by door_words_smoke and way_object_smoke; the wall
	# shells' old DoorFrame node is no more.
	check(app.window.views["10"].has_node("Hatch_down"), "Vertical mapped door receives a hatch")
	check(app.window.views["5"].has_node("ExitWarning_east"), "Dangerous approach has a world marker")
	check(app.window.views["1"].has_node("ExitManner_east"), "A climb across a side has a mark")
	if app.window.views["1"].has_node("ExitManner_east"):
		var climb_label: Label3D = app.window.views["1"].get_node("ExitManner_east").find_children("*", "Label3D", true, false)[0]
		check(climb_label.text == "CLIMB", "A level climb says CLIMB, with no compass arrow on a label turned to the camera: %s" % climb_label.text)
		check(climb_label is SteadyLabel, "and holds its size on the screen")
	check(app.window.views["2"].has_node("ExitWarning_down") \
		and app.window.views["2"].get_node("ExitWarning_down").get_child_count() == 1, "A way nobody has mapped gets a label, and no floor mark")
	check(app.window.views["3"].has_node("ExitManner_east") \
		and str(app.window.views["3"].get_node("ExitManner_east").get_meta("manner")) == "fall", "and so has a fall")
	check(not app.window.views["7"].has_node("ExitWarning_west"), "A stray destination gets no one-way mark")
	app.navigator.confirm_room("7", true)
	app.navigator.request_direction("west")
	check(app.body_view.current == "6", "A step along an exit with a stray destination goes to the room beside: %s" % app.body_view.current)
	app.navigator.confirm_room("5", true)
	check(app.window.views["5"].exit_labels.all(func(label: Label3D) -> bool: return label.visible), "Current room explains its exit directions")
	check(app.window.views["4"].exit_labels.all(func(label: Label3D) -> bool: return not label.visible), "Opposite-side warning text cannot overlap")
	app.navigator.request_direction("east")
	check(app.body_view.current == "5" and "DEATHTRAP" in app.contexts.ui.notice(), "Keyboard entry into deathtrap is blocked")
	app.room_menu.room_id = "11"
	app.room_menu.go_to_context_room(0)
	check(app.body_view.current == "5", "Context relocation into deathtrap is blocked")
	app.results.clear()
	app.main_menu.add_search_result("11")
	app.results.select(0)
	app.main_menu.go_to_result()
	check(app.body_view.current == "5", "Search relocation into deathtrap is blocked")
	app.camera_controller.focus_room()
	app.rig.update_camera()
	app.room_menu.show_room_context(app.rig.camera.unproject_position(app.window.center("11")))
	check(app.room_context.is_item_disabled(1), "Deathtrap context action is disabled")
	app.room_context.hide()
	# Authoritative future game events still reconcile state, even after an actual fatal arrival.
	check(app.navigator.confirm_room("11", true), "Confirmed game state is not filtered as a navigation request")
	app.navigator.confirm_room("0", true)
	app.camera_controller.focus_room()
	app.rig.update_camera()
	var room: MapRoomView = app.window.views["0"]
	room.update_wall_visibility(app.rig.camera, app.actor.global_position)
	check(room.is_wall_faded(3), "Nearby foreground wall is translucent")
	app.rig.camera.size = 340
	app.rig.update_camera()
	room.update_wall_visibility(app.rig.camera, app.actor.global_position)
	check(not room.is_wall_faded(3), "Distant foreground wall becomes opaque")
	if "--capture" in OS.get_cmdline_user_args():
		app.navigator.confirm_room("4", true)
		app.camera_controller.focus_room()
		app.rig.camera.size = 70
		await capture(CaptureDir.path("presentation-cave.png"))
		app.navigator.confirm_room("8", true)
		app.camera_controller.focus_room()
		await capture(CaptureDir.path("presentation-secret.png"))
		app.navigator.confirm_room("5", true)
		app.camera_controller.focus_room()
		await capture(CaptureDir.path("presentation-death.png"))
	# From here the made-up map's rooms are rewritten in place (terrain, exits), which the room data cache
	# (RoomDataCache, MapLayout.data_cache) cannot see: its stamp follows the layout's, the overlay's and Discovery's
	# counts of changes, never a hand writing a catalogue's rooms. With "fast rooms" on by default (f0503e3b,
	# 2026-10-10) it answered MapPresentation.boundary() for room 0 as the windows built it before the captures (the
	# @capture variant's frames), and "A river's bank by a field is a hedge" read a side the rewrite had changed. The
	# rules are asked afresh from here.
	map.layout.data_cache = null
	# Logical neighborhood context remains stable independently of streaming.
	for id: String in map.rooms: map.rooms[id]["fields"]["terrain"] = ["FOREST"]
	check(is_equal_approx(MapPresentation.biome_density(map, "4", "FOREST"), 1.0), "Forest interior has maximum neighborhood density")
	check(MapPresentation.biome_density(map, "0", "FOREST") < 1.0, "Forest edge has lower density")
	for id: String in map.rooms: map.rooms[id]["fields"]["terrain"] = ["WATER"]
	check(MapPresentation.water_edges(map, "4") == Vector4.ONE, "Contiguous water has no internal bank")
	check(MapPresentation.water_edges(map, "0").x == 0.0, "Land-facing water has a shoreline")
	map.rooms["4"]["exits"]["east"]["flags"].append("FLOW")
	WaterFlow.forget(map)
	check(MapPresentation.water_flow(map, "4").normalized().is_equal_approx(Vector2.RIGHT), "Flow flag determines current direction")
	check(MapPresentation.water_flow(map, "3").x > 0.0 and MapPresentation.water_flow(map, "5").x > 0.0,
		"and carries on up and down the stream")
	check(MapPresentation.water_flow(map, "1").x > 0.0 and MapPresentation.water_flow(map, "7").x > 0.0, "and alongside it")
	check(WaterFlow.flow(map, "0").length() > WaterFlow.flow(map, "4").length(),
		"Water with water all round runs slower than water between banks")
	# A pace the room's words give it (the overlay's `water_pace`, TODO Y.9) sets how fast, never which way.
	var own_pace: Vector2 = WaterFlow.flow(map, "4")
	WaterFlow.give_paces(map.layout, {"4": 2.0})
	var swift: Vector2 = WaterFlow.flow(map, "4")
	check(swift.length() > own_pace.length() * 1.5 and swift.normalized().is_equal_approx(Vector2.RIGHT),
		"A room read as a torrent runs faster, the way its FLOW exit says: %s against %s" % [str(swift), str(own_pace)])
	WaterFlow.give_paces(map.layout, {"4": 0.15})
	var calm: Vector2 = WaterFlow.flow(map, "4")
	check(calm.length() < own_pace.length() * 0.5 and calm.normalized().is_equal_approx(Vector2.RIGHT),
		"and one read as still runs slower, still the FLOW exit's way: %s" % str(calm))
	WaterFlow.give_paces(map.layout, {})
	check(WaterFlow.flow(map, "4").is_equal_approx(own_pace), "and given none, at its terrain's pace again")
	check(WaterFlow.corners(map, "4")[1].is_equal_approx(WaterFlow.corners(map, "5")[0]),
		"Two rooms meet the same flow at the corner they share")
	check(MapPresentation.water_kind(map, "4") == "swim", "A body swims in a river")
	# Between a river and the bottom of it the way is open water: nothing built, no hole in the surface.
	map.rooms["8"]["fields"]["terrain"] = ["UNDERWATER"]
	check(MapPresentation.water_kind(map, "8") == "dive", "and dives at the bottom of it")
	check(str(RoomWays.derive(map, "10", "down")["kind"]) == "water", "The way down from a river to its bottom is open water")
	check(not WayShape.hole({"way": "water"}).has_area(), "which cuts no hole in the water")
	# A river's bank with a field across it and no way between is the field's hedge, not boulders.
	map.rooms["0"]["exits"].erase("north")
	map.rooms["3"]["exits"].erase("south")
	map.rooms["3"]["fields"]["terrain"] = ["FIELD"]
	check(MapPresentation.boundary(map, overlay, "0", 1)["kind"] == "hedge", "A river's bank by a field is a hedge")
	print("PASS: open caves, actual/secret doors, one-way topology, exits with several rooms, climbs and falls, deathtrap navigation, distance fading and biome/water context and flow" if not failed else "FAIL: presentation")
	end_test(1 if failed else 0)
