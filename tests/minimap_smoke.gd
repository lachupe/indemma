# tier: map
extends "res://tests/test_support.gd"

# The minimap's line symbols, on a small made-up map: a wall along every side with no exit
# (drawn once where two rooms share it), a door as that line with a tick across it, a secret
# door drawn as a door, a one-way exit as a stroke with a triangle pointing the way it goes,
# and the radius it shows; ways up and down as a ring with a dot and a ring with a cross, shops and
# guilds as S and G, and the local spaces' names, none over another. Also the arrow that says which
# way the eyes look, the large map (M):
# squares of the size it is given, and as many rooms each way as reach its edges; the tiles it is
# drawn in, kept and moved rather than drawn again, with the lines on a layer over every square;
# and the pointer: a left drag pans it within the level's rooms, a double click or a move of the
# view brings it back, a right click asks for the room menu of the room under it, and the wheel
# zooms it. On a level other than MMapper's main one, z 0, the main level is drawn behind it, dimmed,
# on tiles of its own; a right click picks the level's room where it has one and the main level's
# otherwise; and a drag reaches as far as either level's rooms.
#
# Given a map, it also checks the case reported on it: Above a Mine Entrance (744), MMapper's z 1
# over the Blue Mountains' mine, with the main floor drawn behind it.
#
#   ./run.sh --headless --script tests/minimap_smoke.gd [-- --map=$(tools/store_paths.py map)]
#
#       5          "-" and "|" exits both ways, "=" a door, "#" a secret door,
#       #          "v" an exit south from 3 into 6 with no way back north
#   0 - 1 = 2
#       |
#   3 - 4
#   v
#   6

const SpaceFixture = preload("res://tests/space_fixture.gd")
var failed: bool = false

func _initialize() -> void: call_deferred("run")
func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["CITY"]}, "exits": {}})

func link(map: MapCatalogue, id: String, direction: String, target: String, flags: Array = [], door_flags: Array = []) -> void:
	var all: Array = ["EXIT"]
	all.append_array(flags)
	map.room_table.set_exit(id, direction, {"flags": all, "door_flags": door_flags, "door_name": "", "outgoing": [target]})

func both(map: MapCatalogue, a: String, direction: String, b: String, flags: Array = [], door_flags: Array = []) -> void:
	link(map, a, direction, b, flags, door_flags)
	link(map, b, MapPresentation.opposite(direction), a, flags, door_flags)

## How many strokes in a flat list of pairs run between these two points, either way round.
func count(pairs: PackedVector2Array, from: Vector2, to: Vector2) -> int:
	var found: int = 0
	for i: int in range(0, pairs.size(), 2):
		if (pairs[i].distance_to(from) < 0.5 and pairs[i + 1].distance_to(to) < 0.5) \
				or (pairs[i].distance_to(to) < 0.5 and pairs[i + 1].distance_to(from) < 0.5):
			found += 1
	return found

func run() -> void:
	var map := MapCatalogue.new()
	add_room(map, "0", Vector3i(0, 0, 0))
	add_room(map, "1", Vector3i(1, 0, 0))
	add_room(map, "2", Vector3i(2, 0, 0))
	add_room(map, "3", Vector3i(0, -1, 0))
	add_room(map, "4", Vector3i(1, -1, 0))
	add_room(map, "5", Vector3i(1, 1, 0))
	add_room(map, "6", Vector3i(0, -2, 0))
	both(map, "0", "east", "1")
	both(map, "1", "east", "2", ["DOOR"])
	both(map, "1", "south", "4")
	both(map, "3", "east", "4")
	both(map, "1", "north", "5", ["DOOR"], ["HIDDEN"])
	link(map, "3", "south", "6")
	# A way up from 2 and a way down from 0; a guild in 5 and a shop in 2.
	add_room(map, "8", Vector3i(2, 0, 1))
	add_room(map, "9", Vector3i(0, 0, -1))
	link(map, "2", "up", "8")
	link(map, "0", "down", "9")
	map.room_table.set_field("5", "mobflag", ["GUILD"])
	map.room_table.set_field("2", "mobflag", ["SHOP"])
	# Three named spaces: a hall of two rooms, a place with a long name north of it, and a hut whose
	# name would lie across both.
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({
		"hall": {"name": "The Hall", "rooms": ["3", "4"], "front": "1 south", "origin": "hand"},
		"a_long": {"name": "The Long Gallery of the Very Far North", "rooms": ["5"], "front": "1 north", "origin": "hand"},
		"b_hut": {"name": "A Hut", "rooms": ["0"], "front": "1 west", "origin": "hand"},
	}))
	bake_made_up(map)
	var minimap := Minimap.new()
	minimap.size = Vector2(170.0, 170.0)
	root.add_child(minimap)
	# FEAT.137 P5: one registry place, a tier-1 name at room 1, where the hut's name (a tier-4 one) would lie across it.
	var registry := LandmarkRegistry.new([{"id": "LM.gate", "name": "Gate Place", "tier": 1, "kind": "settlement", "rooms": ["1"],
		"facts": [{"kind": "label", "at": {"room": "1"}}]}])
	minimap.show_map(map, null, StartupWatch.place_candidates(map, registry))
	minimap.centre_on("1", "1")

	check(Minimap.RADIUS == 8, "the minimap shows eight rooms each way: %d" % Minimap.RADIUS)
	check(is_equal_approx(minimap.cell_size(), 10.0), "so seventeen squares across: %f" % minimap.cell_size())
	check(minimap.square("1").get_center().distance_to(minimap.size * 0.5) < 0.5, "with the body in the middle")

	var W: int = Minimap.EDGE_WALL
	var O: int = Minimap.EDGE_OPEN
	var D: int = Minimap.EDGE_DOOR
	check(minimap.edges("0") == [W, W, O, W], "room 0 is walled everywhere but east: %s" % [minimap.edges("0")])
	check(minimap.edges("1") == [O, D, D, O], "room 1 has a door east and a secret door north: %s" % [minimap.edges("1")])
	check(minimap.edges("2") == [D, W, W, W], "and room 2 sees the same door from the other side: %s" % [minimap.edges("2")])
	check(minimap.edges("6") == [W, O, W, W], "a room reached one way is open towards where it is reached from: %s" % [minimap.edges("6")])
	check(minimap.one_ways("3") == [false, false, false, true], "3's way south is one way: %s" % [minimap.one_ways("3")])
	check(not minimap.one_ways("1").has(true) and not minimap.one_ways("6").has(true), "and nothing else is")

	var lines: Dictionary = minimap.strokes()
	var step: float = minimap.cell_size()
	var box0: Rect2 = minimap.square("0")
	var box1: Rect2 = minimap.square("1")
	var box2: Rect2 = minimap.square("2")
	var box3: Rect2 = minimap.square("3")
	# Screen y grows downwards, so a room's north side is the top of its square.
	check(count(lines["walls"], box0.position, box0.position + Vector2(0, step)) == 1, "a wall on 0's west side")
	check(count(lines["walls"], box0.position, box0.position + Vector2(step, 0)) == 1, "and on its north side")
	check(count(lines["walls"], box0.end - Vector2(step, 0), box0.end) == 1,
		"its south side, shared with 3 and with no exit across it, is drawn once")
	check(count(lines["walls"], box1.position, box1.position + Vector2(0, step)) == 0, "no wall where 0 and 1 are joined")
	var door_side: Vector2 = Vector2(box1.end.x, box1.get_center().y)
	check(count(lines["walls"], box1.end - Vector2(0, step), box1.end) == 1, "the door east of 1 is a line, once")
	check(count(lines["ticks"], door_side - Vector2(step * 0.2, 0), door_side + Vector2(step * 0.2, 0)) == 1,
		"with a tick across its middle")
	var secret_side: Vector2 = Vector2(box1.get_center().x, box1.position.y)
	check(count(lines["ticks"], secret_side - Vector2(0, step * 0.2), secret_side + Vector2(0, step * 0.2)) == 1,
		"and the secret door north of 1 has one too")
	check(count(lines["walls"], box2.position + Vector2(step, 0), box2.end) == 1, "2's east side is a wall")
	check(lines["ticks"].size() == 4, "only the two doors have ticks: %d points" % lines["ticks"].size())
	check(lines["arrows"].size() == 1 and lines["stems"].size() == 2, "one one-way exit, one triangle and one stroke")
	if lines["arrows"].size() == 1:
		var arrow: PackedVector2Array = lines["arrows"][0]
		var tip: Vector2 = arrow[0]
		check(arrow.size() == 3 and tip.y > box3.get_center().y + step * 0.4 and absf(tip.x - box3.get_center().x) < 0.5,
			"the triangle points south, out of 3 towards 6: %s" % [arrow])
	var walls_before: int = lines["walls"].size()
	minimap.centre_on("0", "0")
	var moved: Dictionary = minimap.strokes()
	check(moved["walls"].size() == walls_before, "moving the view neither adds nor drops a wall while all rooms stay in sight")

	water_checks()
	sign_checks(minimap)
	arrow_checks(minimap)
	large_checks(map, minimap)
	pointer_checks(minimap)
	zoom_checks(minimap)
	await behind_checks(minimap)
	budget_checks(map)
	await preload_checks(map)
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		await mine_checks(map_path)

	print("PASS: minimap walls, doors, one-way exits, radius, the view arrow and the large map" if not failed else "FAIL: minimap")
	end_test(1 if failed else 0)

func preload_checks(map: MapCatalogue) -> void:
	var view := Minimap.new()
	view.size = Vector2(170, 170)
	root.add_child(view)
	view.show_map(map, null)
	view.centre_on("1", "1")
	view.prepare_map()
	check(view.preparing(), "a fresh minimap holds entry")
	await await_until(func() -> bool: return not view.preparing(), 10.0, "preparing the minimap")
	check(not view.preparing() and not view.get("_filling") and not view.tiles().is_empty(), "the initial tiles are ready at entry")
	var cached: Dictionary = view.get("_cells")
	check(cached.size() == map.room_table.size(), "rooms on other levels are ready too")
	check_eq(view.get("_extent"), view.source.extents(), "the first pan already knows all level bounds")
	view.restyle()
	view.centre_on("8", "8")
	fill(view)
	check(cached.size() == map.room_table.size() and int(view.get("_looks")) == 0, "palette and level changes use prepared rooms")
	view.reveal(["1"])
	check(not cached.has("1") and cached.has("6"), "discovery retires the affected rooms only")
	view.invalidate()
	check(view.preparing() and cached.is_empty(), "a changed map starts preparation again")
	view.show_source(null)
	check(not view.preparing(), "an unloaded map releases the hold")
	view.queue_free()

func budget_checks(map: MapCatalogue) -> void:
	var spent := Minimap.new()
	spent.size = Vector2(170.0, 170.0)
	root.add_child(spent)
	spent.tile_budget_usec = 0
	spent.show_map(map, null)
	spent.centre_on("1", "1")
	var worst: int = 0
	var frames: int = 0
	while frames < 200 and (spent.tiles().is_empty() or spent.get("_filling")):
		spent.make_tiles()
		worst = maxi(worst, int(spent.get("_looks")))
		frames += 1
	check(worst <= 1, "a frame with no budget left works out one room of a tile and no more: %d" % worst)
	check(not spent.tiles().is_empty() and not spent.get("_filling"), "and the tiles are all made in the end, over %d frames" % frames)
	spent.queue_free()

## Water in its own blues whatever ground the overlay lays under it -- its terrain's grey-green, a
## region's, a room's own -- and the land in its ground lightened, as before.
func water_checks() -> void:
	var map := MapCatalogue.new()
	var terrains: Array[String] = ["FIELD", "WATER", "SHALLOW", "RAPIDS", "UNDERWATER"]
	for index: int in range(terrains.size()):
		map.index_room({"room_id": str(index), "server_id": str(200 + index), "name": terrains[index],
			"map_position_enu": [index, 0, 0], "fields": {"terrain": [terrains[index]]}, "exits": {}})
	map.index_room({"room_id": "10", "server_id": "210", "name": "A river in the wood",
		"map_position_enu": [0, 1, 0], "fields": {"terrain": ["WATER"]}, "exits": {}})
	var overlay := MapOverlay.new()
	overlay.data["terrain"]["FIELD"] = {"ground_color": "666b5a"}
	for terrain: String in ["WATER", "SHALLOW", "RAPIDS"]:
		overlay.data["terrain"][terrain] = {"ground_color": "45514e"}
	overlay.data["regions"]["mirkwood"] = {"ground_color": "3a4234"}
	overlay.data["rooms"]["10"] = {"region": "mirkwood"}
	overlay.data["rooms"]["1"] = {"ground_color": "666b5a"}
	bake_made_up(map, overlay)
	var minimap := Minimap.new()
	minimap.size = Vector2(170.0, 170.0)
	root.add_child(minimap)
	minimap.show_map(map, overlay)
	minimap.centre_on("0", "0")
	check(minimap.look("0")["colour"].is_equal_approx(Color("666b5a").lightened(0.22)),
		"the land is its ground lightened: %s" % minimap.look("0")["colour"])
	for index: int in range(1, terrains.size()):
		var colour: Color = minimap.look(str(index))["colour"]
		check(colour == HudStyle.ink(null, Minimap.WATER_TOKENS[terrains[index]]), "%s is drawn in its own colour: %s" % [terrains[index], colour])
		check(colour.b > colour.g and colour.g > colour.r and colour.b - colour.r > 0.15,
			"and it is blue: %s" % colour)
	check(minimap.look("10")["colour"] == HudStyle.ink(null, &"map_water"), "a river in a region with a ground of its own is blue too")
	var deep: Color = HudStyle.ink(null, &"map_water")
	check(HudStyle.ink(null, &"map_underwater").get_luminance() < deep.get_luminance()
		and deep.get_luminance() < minimap.look("0")["colour"].get_luminance()
		and deep.get_luminance() < HudStyle.ink(null, &"map_shallow").get_luminance()
		and deep.get_luminance() < HudStyle.ink(null, &"map_rapids").get_luminance(),
		"deep water is darker than the land, the shallows and rapids, and the way under it darker still")
	minimap.place(Rect2(Vector2(10.0, 20.0), Vector2(170.0, 170.0)), false)
	var cache: SubViewport = minimap.get_node("Cache") as SubViewport
	check(cache != null, "minimap exposes its Cache SubViewport child")
	cache.render_target_update_mode = SubViewport.UPDATE_DISABLED
	minimap.place(Rect2(Vector2(10.0, 20.0), Vector2(170.0, 170.0)), false)
	check(cache.render_target_update_mode == SubViewport.UPDATE_DISABLED,
		"placing the minimap at the same rect does not re-render its cache viewport")
	minimap.place(Rect2(Vector2(14.0, 20.0), Vector2(170.0, 170.0)), false)
	check(cache.render_target_update_mode == SubViewport.UPDATE_DISABLED,
		"moving the minimap without resizing does not re-render its cache viewport")
	minimap.place(Rect2(Vector2(14.0, 20.0), Vector2(190.0, 190.0)), false)
	check(cache.render_target_update_mode == SubViewport.UPDATE_ONCE,
		"resizing the minimap marks its cache viewport stale")
	minimap.queue_free()

## The arrow: nothing until a heading is given, north up and east to the right, on the room the eyes
## are in -- the ghost's while one is out -- and gone again with NAN.
func arrow_checks(minimap: Minimap) -> void:
	minimap.centre_on("1", "1")
	var step: float = minimap.cell_size()
	var middle: Vector2 = minimap.square("1").get_center()
	check(minimap.view_arrow().is_empty(), "no arrow without a heading")
	minimap.look_towards(0.0)
	var north: PackedVector2Array = minimap.view_arrow()
	check(north.size() == 3 and north[0].y < middle.y - step * 0.5 and absf(north[0].x - middle.x) < 0.01,
		"looking north it points up: %s from %s" % [north, middle])
	minimap.look_towards(PI * 0.5)
	var east: PackedVector2Array = minimap.view_arrow()
	check(east.size() == 3 and east[0].x > middle.x + step * 0.5 and absf(east[0].y - middle.y) < 0.01,
		"looking east, to the right: %s" % [east])
	check(east[0].distance_to(middle) < step, "and it is small: the tip stays within a square of the middle")
	minimap.look_towards(PI * 0.75)
	var south_east: PackedVector2Array = minimap.view_arrow()
	check(south_east.size() == 3 and south_east[0].x > middle.x and south_east[0].y > middle.y,
		"it turns freely, not only to the four ways: %s" % [south_east])
	minimap.centre_on("2", "1")
	var ghost: PackedVector2Array = minimap.view_arrow()
	check(ghost.size() == 3 and ghost[0].distance_to(minimap.square("2").get_center()) < step,
		"with a ghost out it is on the ghost's room, whose eyes the view is: %s" % [ghost])
	var marks: Control = minimap.get_node_or_null("Marks")
	var ground: Node2D = minimap.layer("Ground")
	var lines: Node2D = minimap.layer("Lines")
	check(marks != null and ground != null and lines != null and marks.get_index() > minimap.get_node("Cached").get_index()
		and lines.get_index() > ground.get_index() and marks.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"drawn over the map's layers on a canvas item of its own, which takes no pointer")
	minimap.look_towards(NAN)
	check(minimap.view_arrow().is_empty() and is_nan(minimap.heading), "and NAN takes it away")
	minimap.centre_on("1", "1")

## Opened up large: the squares as large as it is told, as many rooms each way as reach its edges
## with the room being looked at in the middle, the symbols drawn in proportion, and back in the
## corner the small map as it was.
func large_checks(map: MapCatalogue, minimap: Minimap) -> void:
	# Ten rooms east of room 1: past the corner map's eight.
	add_room(map, "7", Vector3i(11, 0, 0))
	minimap.centre_on("1", "1")
	check(not minimap.square("7").has_area(), "a room ten east is off the corner map")
	minimap.look_towards(0.0)
	var small_arrow: float = minimap.view_arrow()[0].distance_to(minimap.square("1").get_center())
	minimap.look_towards(NAN)
	minimap.size = Vector2(500.0, 250.0)
	minimap.set_large(true, 15.0)
	check(is_equal_approx(minimap.cell_size(), 15.0), "large, the squares are as large as it is told: %f" % minimap.cell_size())
	check(minimap.reach() == Vector2i(17, 8), "with as many rooms each way as reach its edges: %s" % minimap.reach())
	check(minimap.square("1").get_center().distance_to(minimap.size * 0.5) < 0.5, "the room being looked at in the middle")
	check(minimap.square("7").has_area() and minimap.square("7").position.x > minimap.square("1").position.x,
		"and the room ten east on it, to the east")
	var box1: Rect2 = minimap.square("1")
	var door_side := Vector2(box1.end.x, box1.get_center().y)
	var lines: Dictionary = minimap.strokes()
	check(count(lines["ticks"], door_side - Vector2(3.0, 0.0), door_side + Vector2(3.0, 0.0)) == 1,
		"the symbols grow with the squares: the door's tick is still a fifth of a square each way")
	minimap.look_towards(0.0)
	var large_arrow: float = minimap.view_arrow()[0].distance_to(box1.get_center())
	check(is_equal_approx(large_arrow, small_arrow * 1.5), "and so does the arrow: %f from %f" % [large_arrow, small_arrow])
	minimap.look_towards(NAN)
	# The large map's frame (FEAT.437): the place, Find, Map ▾ and Close; Recenter only while dragged off the room.
	check(minimap.frame.visible and minimap.find_button.visible and minimap.map_button.visible and minimap.close_button.visible
		and not minimap.recentre_button.visible, "large, the frame shows Find, Map and Close, no Recenter on the room")
	minimap.set_pan(Vector2(3.0, 0.0))
	check(minimap.recentre_button.visible, "dragged off the room, Recenter shows")
	minimap.recentre_button.pressed.emit()
	check(minimap.pan == Vector2.ZERO and not minimap.recentre_button.visible, "and brings it back")
	var asked: Array[String] = []
	minimap.room_menu_requested.connect(func(id: String, _at: Vector2) -> void: asked.append(id))
	minimap.map_button.pressed.emit()
	check(asked == [""], "Map ▾ asks for the menu with no room: its View and Map sections")
	var closed: Array[bool] = []
	minimap.close_requested.connect(func() -> void: closed.append(true))
	minimap.close_button.pressed.emit()
	check(closed.size() == 1, "Close asks for the corner again")
	minimap.set_large(false)
	check(not minimap.frame.visible, "the corner map has no frame")
	minimap.size = Vector2(170.0, 170.0)
	check(minimap.reach() == Vector2i(Minimap.RADIUS, Minimap.RADIUS) and is_equal_approx(minimap.cell_size(), 10.0)
		and not minimap.square("7").has_area(), "back in the corner it is the small map again")
	check(count(minimap.strokes()["ticks"], Vector2(minimap.square("1").end.x, minimap.square("1").get_center().y) - Vector2(2.0, 0.0),
		Vector2(minimap.square("1").end.x, minimap.square("1").get_center().y) + Vector2(2.0, 0.0)) == 1,
		"with its strokes worked out again for it")

## A mouse button pressed or let go at a point of the minimap, as the GUI hands it over.
func button(minimap: Minimap, index: MouseButton, pressed: bool, at: Vector2, double: bool = false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = pressed
	event.double_click = double
	event.position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed and index == MOUSE_BUTTON_LEFT else 0
	pointer_at = at
	minimap._gui_input(event)

## Where the pointer is, for drag_by() to move it on from.
var pointer_at := Vector2.ZERO

## The pointer moved by `by` while the left button is held.
func drag_by(minimap: Minimap, by: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	pointer_at += by
	event.position = pointer_at
	event.relative = by
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	minimap._gui_input(event)

## The tiles: every one in sight drawn, each as a squares part under a lines part, and moved rather
## than drawn again as the map pans. A left drag pans the map, the land following the pointer, as far
## as the level's rooms reach, and draws the tiles that come into sight. A double click and a move
## of the view bring it back. A right click asks for the room menu of the room under it, when it is
## let go where it went down, and on an empty square the menu with no room
## (FEAT.59: its View and Map sections).
func pointer_checks(minimap: Minimap) -> void:
	minimap.centre_on("1", "1")
	fill(minimap)
	var step: float = minimap.cell_size()
	var ground: Node2D = minimap.layer("Ground")
	var lines: Node2D = minimap.layer("Lines")
	var drawn_tiles: Dictionary[Vector3i, Array] = minimap.tiles()
	# Room 1 at (1, 0) in a map 17 squares across, and a room more each way: cells -8 to 10, the
	# tiles -2 to 1 each way.
	check(drawn_tiles.size() == 16 and drawn_tiles.has(Vector3i(-2, -2, 0)) and drawn_tiles.has(Vector3i(1, 1, 0)),
		"the tiles in sight are drawn: %s" % str(drawn_tiles.keys()))
	var parts: Array = drawn_tiles.get(Vector3i(0, 0, 0), [])
	check(parts.size() == 2 and parts[0].get_parent() == ground and parts[1].get_parent() == lines,
		"each as its squares and, on the layer over every square, its lines")
	var before: Dictionary = {}
	for place: Vector3i in drawn_tiles:
		before[place] = drawn_tiles[place][0]
	var origin: Vector2 = ground.position
	var home: Vector2 = minimap.square("1").get_center()
	button(minimap, MOUSE_BUTTON_LEFT, true, home)
	drag_by(minimap, Vector2(-2.0 * step, 0.0))
	check(minimap.pan.is_equal_approx(Vector2(2.0, 0.0)), "dragged two squares left, it shows two rooms more of the east: %s" % minimap.pan)
	check(minimap.square("1").get_center().distance_to(home - Vector2(2.0 * step, 0.0)) < 0.01,
		"and the room looked at went with the pointer")
	var same: bool = ground.position.is_equal_approx(origin - Vector2(2.0 * step, 0.0)) and lines.position == ground.position
	for place: Vector3i in minimap.tiles():
		same = same and before.get(place) == minimap.tiles()[place][0]
	check(same, "by moving the tiles, none of them made again: %s" % ground.position)
	drag_by(minimap, Vector2(0.0, 1.0 * step))
	check(minimap.pan.is_equal_approx(Vector2(2.0, 1.0)), "dragged down, it shows more of the north: %s" % minimap.pan)
	# The level's rooms stand from x 0 to 11 and y -2 to 1, and room 1 at (1, 0): no further north.
	drag_by(minimap, Vector2(0.0, 5.0 * step))
	check(is_equal_approx(minimap.pan.y, 1.0), "no further than the level's rooms reach: %s" % minimap.pan)
	var looked: int = (minimap.get("_cells") as Dictionary).size()
	var made: int = minimap.tiles().size()
	for i: int in range(6):
		drag_by(minimap, Vector2(-1.0 * step, 0.0))
	check(is_equal_approx(minimap.pan.x, 8.0) and minimap.tiles().size() == made and (minimap.get("_cells") as Dictionary).size() == looked,
		"six pans in one frame only move the map: no tile made and no room looked up (%d tiles, %d rooms)" % [minimap.tiles().size(), looked])
	var reach: Dictionary = (minimap.get("_extent") as Dictionary).duplicate()
	minimap.reveal(["7"] as Array[String])
	check(not reach.is_empty() and minimap.get("_extent") == reach,
		"a room revealed widens the reach the pans keep to, not a scan of the whole map again: %s" % str(minimap.get("_extent")))
	minimap.make_tiles()
	check(minimap.tiles().has(Vector3i(2, 0, 0)) and not before.has(Vector3i(2, 0, 0)),
		"the frame makes the tiles that came into sight, once: %s" % str(minimap.tiles().keys()))
	var in_sight: int = 0
	for place: Vector3i in minimap.tiles():
		if minimap.tiles()[place][0].visible:
			in_sight += 1
	# The middle at (9, 1) now: the tiles -1 to 2 across and -2 to 1 down are in sight.
	check(not minimap.tiles()[Vector3i(-2, 0, 0)][0].visible and in_sight == 16 and minimap.tiles().size() == 20,
		"and those gone out of it are hidden, kept for coming back: %d in sight of %d" % [in_sight, minimap.tiles().size()])
	check(minimap.square("7").has_area() and minimap.room_at(minimap.square("7").get_center()) == "7",
		"a room ten east is in sight now, and under the pointer where its square is")
	button(minimap, MOUSE_BUTTON_LEFT, false, home)
	drag_by(minimap, Vector2(3.0 * step, 0.0))
	check(is_equal_approx(minimap.pan.x, 8.0), "let go, the pointer no longer pans it")
	button(minimap, MOUSE_BUTTON_LEFT, true, home, true)
	button(minimap, MOUSE_BUTTON_LEFT, false, home)
	check(minimap.pan == Vector2.ZERO and minimap.square("1").get_center().distance_to(home) < 0.01,
		"a double click brings it back to the room looked at")
	button(minimap, MOUSE_BUTTON_LEFT, true, home)
	drag_by(minimap, Vector2(-1.0 * step, 0.0))
	button(minimap, MOUSE_BUTTON_LEFT, false, home)
	minimap.centre_on("2", "2")
	check(minimap.pan == Vector2.ZERO and minimap.square("2").get_center().distance_to(minimap.size * 0.5) < 0.01,
		"and so does a move of the view, to where it moved")
	var asked: Array[Array] = []
	minimap.room_menu_requested.connect(func(id: String, at: Vector2) -> void: asked.append([id, at]))
	var four: Vector2 = minimap.square("4").get_center()
	button(minimap, MOUSE_BUTTON_RIGHT, true, four)
	check(asked.is_empty(), "a right press alone asks for nothing")
	button(minimap, MOUSE_BUTTON_RIGHT, false, four)
	check(asked.size() == 1 and asked[0][0] == "4" and (asked[0][1] as Vector2).distance_to(minimap.get_global_transform_with_canvas() * four) < 0.01,
		"let go where it went down, it asks for the room menu of the room under it, where the click was: %s" % str(asked))
	button(minimap, MOUSE_BUTTON_RIGHT, true, four)
	button(minimap, MOUSE_BUTTON_RIGHT, false, four + Vector2(3.0 * step, 0.0))
	check(asked.size() == 1, "let go somewhere else, nothing")
	var empty: Vector2 = minimap.square("2").get_center() + Vector2(0.0, 1.0 * step)
	button(minimap, MOUSE_BUTTON_RIGHT, true, empty)
	button(minimap, MOUSE_BUTTON_RIGHT, false, empty)
	# Since FEAT.59 (65f92f06e) a right click anywhere opens the minimap's menu (View and Map sections), with no room.
	check(asked.size() == 2 and minimap.room_at(empty).is_empty() and str(asked[1][0]).is_empty(),
		"and on an empty square, the menu with no room: %s" % str(asked))
	minimap.centre_on("1", "1")

## A way up is marked in a square's top right corner and a way down in its bottom left; a shop is an
## S and a guild a G. Each space's name is written over its rooms, the largest spaces first, cut
## when it is long, and left out where it would cover another name.
func sign_checks(minimap: Minimap) -> void:
	minimap.centre_on("1", "1")
	check(minimap.look("2")["up"] and not minimap.look("2")["down"] and minimap.look("0")["down"] and not minimap.look("1")["up"],
		"2 has a way up and 0 a way down, and 1 neither")
	var half := Vector2(50.0, 50.0)
	var up: Vector2 = Minimap.sign_centre("up", half, 10.0)
	var down: Vector2 = Minimap.sign_centre("down", half, 10.0)
	check(up.x > half.x and up.y < half.y and down.x < half.x and down.y > half.y and absf(up.x - half.x) < 5.0,
		"the way up's ring in the top right corner, the way down's in the bottom left, inside the square: %s, %s" % [up, down])
	check(Minimap.initial(minimap.look("2")) == "S" and Minimap.initial(minimap.look("5")) == "G" and Minimap.initial(minimap.look("1")).is_empty(),
		"a shop is an S, a guild a G, and a room that is neither has no letter")
	check(Minimap.initial({"shop": true, "guild": true}) == "S", "and a shop that is a guild as well is a shop")
	# The names of the spaces (tier 5) show only from a large enough square: zoom in until they do. The shop and the guild
	# are notable rooms (tier 4): written before the spaces, so a space's name across one is left out.
	minimap.corner_zoom = (PlaceLabels.MINIMAP_LEAST_CELL[PlaceLabels.TIER_SPACE] + 1.0) / (170.0 / float(Minimap.RADIUS * 2 + 1))
	var notable: Array = minimap.places().filter(func(p: Dictionary) -> bool: return int(p["tier"]) == PlaceLabels.TIER_NOTABLE)
	check(notable.map(func(p: Dictionary) -> String: return p["id"]) == ["room:2", "room:5"], "the shop and the guild are notable rooms: %s" % str(notable))
	var places: Array = minimap.places().filter(func(p: Dictionary) -> bool: return int(p["tier"]) != PlaceLabels.TIER_NOTABLE)
	check(places.size() >= 4 and places[0]["text"] == "Gate Place" and places[1]["text"] == "The Hall",
		"a tier-1 place comes before the larger space's name, then the spaces' by room count: %s" % str(places.map(func(p: Dictionary) -> String: return p["text"])))
	var all_written: Array = minimap.names_in_sight()
	var written: Array = all_written.filter(func(entry: Dictionary) -> bool: return entry["style"] != &"notable")
	var texts: Array = written.map(func(entry: Dictionary) -> String: return entry["text"])
	var hall: Rect2 = written[1]["box"] if written.size() > 1 else Rect2()
	var between: Vector2 = (minimap.square("3").get_center() + minimap.square("4").get_center()) * 0.5
	check(texts.size() == 2 and texts[0] == "Gate Place" and texts[1] == "The Hall" and hall.get_center().distance_to(between) < 0.5,
		"Gate Place is written first, The Hall between its two rooms: %s at %s" % [str(texts), hall])
	var every: Array = all_written.map(func(entry: Dictionary) -> String: return entry["text"])
	check("Room 5" in every and not every.any(func(text: String) -> bool: return text.ends_with("…")),
		"the guild's name (a notable room) is written, and the long space name across it is left out: %s" % str(every))
	check(not "A Hut" in texts, "and the hut's, which would lie across Gate Place, is left out")
	check(hall.size.y <= minimap.name_size() * 1.2 + 0.01 and minimap.name_size() <= 11, "written small: %s" % hall.size)
	minimap.corner_zoom = 1.0

## A notch of the wheel at a point of the minimap, as the GUI hands it over.
func wheel(minimap: Minimap, index: MouseButton, at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = index
		event.pressed = pressed
		event.position = at
		minimap._gui_input(event)

## The wheel zooms the map about its middle, a tenth a notch, within half and three times its own
## size. The squares and the rooms in sight follow, a drag is kept, the tiles are stretched at once
## and drawn afresh once the zoom settles, and the corner and the large map keep their own zooms.
func zoom_checks(minimap: Minimap) -> void:
	minimap.centre_on("1", "1")
	var step: float = minimap.cell_size()
	var middle: Vector2 = minimap.size * 0.5
	var kept: Node2D = minimap.tiles()[Vector3i(0, 0, 0)][0]
	wheel(minimap, MOUSE_BUTTON_WHEEL_UP, middle + Vector2(40.0, 20.0))
	check(is_equal_approx(minimap.cell_size(), step / Minimap.ZOOM_STEP) and is_equal_approx(minimap.corner_zoom, 1.0 / Minimap.ZOOM_STEP),
		"a notch of the wheel up zooms in a tenth: %f from %f" % [minimap.cell_size(), step])
	check(minimap.square("1").get_center().distance_to(middle) < 0.01, "about the middle, where the room looked at stays")
	check(is_equal_approx(kept.scale.x, 1.0 / Minimap.ZOOM_STEP) and minimap.tiles()[Vector3i(0, 0, 0)][0] == kept
		and is_equal_approx(kept.get("step"), step), "the tiles stretched to it, not drawn again yet: %s" % kept.scale)
	wheel(minimap, MOUSE_BUTTON_WHEEL_UP, middle)
	check(minimap.reach() == Vector2i(7, 7), "zoomed in, fewer rooms are in sight: %s" % minimap.reach())
	minimap._process(0.1)
	check(is_equal_approx(kept.get("step"), step), "and still while the wheel has not been still for long")
	minimap._process(Minimap.ZOOM_SETTLE)
	minimap._process(0.016)
	var fresh: bool = true
	for place: Vector3i in minimap.tiles():
		for part: Node2D in minimap.tiles()[place]:
			if part.visible:
				fresh = fresh and part.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(part.get("step"), minimap.cell_size())
	check(fresh and minimap.tiles()[Vector3i(0, 0, 0)][0] == kept,
		"once it has been, every tile in sight is drawn afresh at the new size, the same tiles")
	button(minimap, MOUSE_BUTTON_LEFT, true, middle)
	drag_by(minimap, Vector2(-1.0 * minimap.cell_size(), 0.0))
	button(minimap, MOUSE_BUTTON_LEFT, false, middle)
	wheel(minimap, MOUSE_BUTTON_WHEEL_DOWN, middle)
	check(minimap.pan.is_equal_approx(Vector2(1.0, 0.0)) and is_equal_approx(minimap.corner_zoom, 1.0 / Minimap.ZOOM_STEP),
		"a notch down zooms out again, and a drag is kept: %s, %f" % [minimap.pan, minimap.corner_zoom])
	for i: int in range(30):
		wheel(minimap, MOUSE_BUTTON_WHEEL_UP, middle)
	check(is_equal_approx(minimap.corner_zoom, Minimap.ZOOM_MOST), "no further in than three times: %f" % minimap.corner_zoom)
	for i: int in range(40):
		wheel(minimap, MOUSE_BUTTON_WHEEL_DOWN, middle)
	check(is_equal_approx(minimap.corner_zoom, Minimap.ZOOM_LEAST), "and no further out than half: %f" % minimap.corner_zoom)
	var corner: float = minimap.corner_zoom
	minimap.set_large(true, 15.0)
	check(is_equal_approx(minimap.zoom(), 1.0) and is_equal_approx(minimap.cell_size(), 15.0), "the large map has a zoom of its own")
	wheel(minimap, MOUSE_BUTTON_WHEEL_UP, middle)
	minimap.set_large(false)
	check(is_equal_approx(minimap.corner_zoom, corner) and is_equal_approx(minimap.large_zoom, 1.0 / Minimap.ZOOM_STEP),
		"and each is kept for when it is back: %f, %f" % [minimap.corner_zoom, minimap.large_zoom])
	minimap.corner_zoom = 1.0
	minimap.large_zoom = 1.0
	minimap.recentre()
	fill(minimap)
	minimap.settle_zoom()
	check(is_equal_approx(minimap.cell_size(), step) and minimap.tiles()[Vector3i(0, 0, 0)][0].scale.is_equal_approx(Vector2.ONE),
		"and back at its own size")

## Lets the minimap make, over a few frames, the tiles NEW_TILES a frame leaves for later: one of
## another level and z 0's behind it are twice as many as a frame makes.
func fill(minimap: Minimap) -> void:
	for frame: int in range(2000):
		minimap._process(0.016)
		if not minimap.get("_filling"):
			return

## Where a cell's square is on the minimap, in its own coordinates, whatever level it is on.
func cell_point(minimap: Minimap, cell: Vector2i) -> Vector2:
	var middle: Vector2 = minimap.focus()
	return minimap.size * 0.5 + Vector2(cell.x - middle.x, middle.y - cell.y) * minimap.cell_size()

## On any level but z 0 the main level is drawn behind it, dimmed, on layers of its own under the
## level's, with tiles of its own kept apart from z 0's own; a right click picks the level's room
## where it has one and z 0's where only z 0 has one; a drag reaches as far as either level's rooms;
## and on z 0 itself nothing is drawn behind.
func behind_checks(minimap: Minimap) -> void:
	minimap.centre_on("1", "1")
	var own: Dictionary = minimap.tiles().duplicate()
	var behind_ground: Node2D = minimap.layer("BehindGround")
	var behind_lines: Node2D = minimap.layer("BehindLines")
	var ground: Node2D = minimap.layer("Ground")
	check(not behind_ground.visible and not behind_lines.visible and minimap.tiles_behind().is_empty(),
		"on z 0 nothing is drawn behind it")
	# Room 8 stands alone on z 1, at (2, 0), over room 2.
	minimap.centre_on("8", "8")
	check(minimap.tiles_behind().size() < 12, "the tiles behind come after the level's own, NEW_TILES a frame: %d" % minimap.tiles_behind().size())
	fill(minimap)
	var step: float = minimap.cell_size()
	check(behind_ground.visible and behind_lines.visible and behind_ground.get_index() < behind_lines.get_index()
		and behind_lines.get_index() < ground.get_index(), "on z 1, z 0 is drawn behind, on two layers under the level's")
	check(behind_ground.modulate == HudStyle.ink(null, &"map_behind") and HudStyle.ink(null, &"map_behind").r < 1.0 and HudStyle.ink(null, &"map_behind").a < 1.0
		and behind_lines.modulate == HudStyle.ink(null, &"map_behind"), "dimmed: %s" % behind_ground.modulate)
	var tiles_behind: Dictionary[Vector3i, Array] = minimap.tiles_behind()
	var all_main: bool = not tiles_behind.is_empty()
	for place: Vector3i in tiles_behind:
		all_main = all_main and place.z == 0 and tiles_behind[place][0].get_parent() == behind_ground \
			and tiles_behind[place][1].get_parent() == behind_lines and tiles_behind[place][1].get("lines")
	check(all_main and tiles_behind.has(Vector3i(0, 0, 0)) and tiles_behind.has(Vector3i(-1, -1, 0)),
		"its tiles are z 0's, made for it: %s" % str(tiles_behind.keys()))
	check(minimap.tiles().has(Vector3i(0, 0, 1)) and minimap.tiles()[Vector3i(0, 0, 1)][0].get_parent() == ground
		and minimap.tiles().get(Vector3i(0, 0, 0), [null])[0] == own.get(Vector3i(0, 0, 0), [null])[0]
		and tiles_behind[Vector3i(0, 0, 0)][0] != own.get(Vector3i(0, 0, 0), [null])[0],
		"kept apart from z 0's own tiles and z 1's, which keep theirs")
	var visible_behind: int = 0
	for place: Vector3i in tiles_behind:
		visible_behind += 1 if tiles_behind[place][0].visible else 0
	var visible_own: int = 0
	for place: Vector3i in minimap.tiles():
		visible_own += 1 if place.z == 1 and minimap.tiles()[place][0].visible else 0
	# Room 8 at (2, 0): cells -7 to 11 across and -9 to 9 down, a room more each way, the tiles -1 to 1
	# across and -2 to 1 down.
	check(visible_behind == 12 and visible_own == 12, "every tile in sight is drawn behind as on z 1: %d, %d" % [visible_behind, visible_own])
	# A right click: on 8's square, where 2 stands behind, 8; on 1's, where z 1 has nothing, 1.
	var eight: Vector2 = minimap.square("8").get_center()
	check(eight.distance_to(cell_point(minimap, Vector2i(2, 0))) < 0.01 and minimap.room_at(eight) == "8",
		"a click where both levels have a room is for the level's")
	check(minimap.room_at(eight - Vector2(step, 0.0)) == "1" and minimap.room_at(eight + Vector2(-2.0 * step, step)) == "3",
		"and where only z 0 has one, for z 0's")
	check(minimap.room_at(eight + Vector2(0.0, -3.0 * step)).is_empty(), "and still nothing where neither has one")
	var asked: Array[String] = []
	minimap.room_menu_requested.connect(func(id: String, _at: Vector2) -> void: asked.append(id))
	var four: Vector2 = cell_point(minimap, Vector2i(1, -1))
	button(minimap, MOUSE_BUTTON_RIGHT, true, four)
	button(minimap, MOUSE_BUTTON_RIGHT, false, four)
	button(minimap, MOUSE_BUTTON_RIGHT, true, eight)
	button(minimap, MOUSE_BUTTON_RIGHT, false, eight)
	check(asked == ["4", "8"], "the room menu is asked for the room behind, and for the level's: %s" % str(asked))
	# z 1 has one room, so the pan went nowhere; z 0's rooms stand from x 0 to 11 and y -2 to 1.
	minimap.set_pan(Vector2(100.0, 100.0))
	check(minimap.pan.is_equal_approx(Vector2(9.0, 1.0)), "a drag reaches as far as z 0's rooms east and north: %s" % minimap.pan)
	minimap.set_pan(Vector2(-100.0, -100.0))
	check(minimap.pan.is_equal_approx(Vector2(-2.0, -2.0)), "and west and south: %s" % minimap.pan)
	fill(minimap)
	check(minimap.tiles_behind().has(Vector3i(-2, -2, 0)), "drawing z 0's tiles behind that come into sight")
	minimap.recentre()
	# A tile behind is drawn again with z 0's own when one of its rooms changes.
	var drawn_again: Array[int] = [0, 0]
	var behind_part: Node2D = minimap.tiles_behind()[Vector3i(0, 0, 0)][0]
	behind_part.draw.connect(func() -> void: drawn_again[0] += 1)
	var eight_part: Node2D = minimap.tiles()[Vector3i(0, 0, 1)][0]
	eight_part.draw.connect(func() -> void: drawn_again[1] += 1)
	await process_frame
	drawn_again[0] = 0
	drawn_again[1] = 0
	minimap.redraw_tile_of(Vector3i(1, 0, 0))
	await process_frame
	await process_frame
	check(drawn_again[0] == 1 and drawn_again[1] == 0, "redraw_tile_of() draws z 0's tile behind again, and not z 1's: %s" % str(drawn_again))
	minimap.redraw_tile_of(Vector3i(2, 0, 1))
	await process_frame
	await process_frame
	check(drawn_again[1] == 1, "and z 1's for a cell of z 1: %s" % str(drawn_again))
	minimap.invalidate()
	fill(minimap)
	check(minimap.tiles_behind().size() == 12 and minimap.tiles_behind()[Vector3i(0, 0, 0)][0] != behind_part,
		"invalidate() lets them go with the others, and they are made again: %d" % minimap.tiles_behind().size())
	# Room 9 is on z -1: z 0 is behind it as well.
	minimap.centre_on("9", "9")
	check(behind_ground.visible and minimap.room_at(minimap.square("9").get_center() + Vector2(step, 0.0)) == "1",
		"below z 0 too")
	minimap.centre_on("1", "1")
	check(not behind_ground.visible and not behind_lines.visible and minimap.room_at(minimap.square("1").get_center()) == "1",
		"and back on z 0 nothing is drawn behind")
	minimap.set_pan(Vector2(100.0, 100.0))
	check(minimap.pan.is_equal_approx(Vector2(10.0, 1.0)), "on z 0 a drag reaches the level's rooms, as before: %s" % minimap.pan)
	minimap.recentre()

## The case reported: at Above a Mine Entrance (744), MMapper's z 1 over the Blue Mountains' mine,
## the minimap drew the two rooms of z 1 there and nothing else. The main floor round it is drawn
## behind it now; a right click on one of its rooms picks that room, on 744 744; and a drag goes
## past where z 1's rooms stop.
func mine_checks(path: String) -> void:
	var laid: BakedMapLoad.Loaded = open_baked_map(path)
	if not laid.error.is_empty():
		return
	var world: MapCatalogue = laid.catalogue
	var visuals: MapOverlay = laid.overlay
	if not world.room_table.has("744"):
		check(false, "the map has no room 744")
		return
	var minimap := Minimap.new()
	minimap.size = Vector2(170.0, 170.0)
	root.add_child(minimap)
	minimap.show_map(world, visuals)
	minimap.centre_on("744", "744")
	fill(minimap)
	var cell: Vector3i = world.coordinate("744")
	check(cell.z == 1, "744 is on z 1: %s" % cell)
	var mine: Array[Vector2i] = []
	var main: Array[Vector2i] = []
	for y: int in range(cell.y - Minimap.RADIUS, cell.y + Minimap.RADIUS + 1):
		for x: int in range(cell.x - Minimap.RADIUS, cell.x + Minimap.RADIUS + 1):
			if not minimap.drawn(Vector3i(x, y, 1)).is_empty():
				mine.append(Vector2i(x, y))
			elif not minimap.drawn(Vector3i(x, y, 0)).is_empty():
				main.append(Vector2i(x, y))
	check(mine.size() <= 3 and main.size() > 200,
		"z 1 has %d rooms in sight, z 0 %d under the rest" % [mine.size(), main.size()])
	var drawn_behind: int = 0
	for at: Vector2i in main:
		var place := Vector3i(floori(float(at.x) / Minimap.TILE), floori(float(at.y) / Minimap.TILE), 0)
		if minimap.tiles_behind().has(place) and minimap.tiles_behind()[place][0].visible:
			drawn_behind += 1
	check(drawn_behind == main.size() and minimap.layer("BehindGround").visible,
		"z 0's rooms round it are drawn behind it: %d of %d" % [drawn_behind, main.size()])
	var home: Vector2 = minimap.square("744").get_center()
	check(minimap.room_at(home) == "744" and not minimap.drawn(Vector3i(cell.x, cell.y, 0)).is_empty(),
		"a right click on 744, over a room of z 0, is for 744")
	var near: Vector2i = main[0]
	for at: Vector2i in main:
		if Vector2(at).distance_to(Vector2(cell.x, cell.y)) < Vector2(near).distance_to(Vector2(cell.x, cell.y)):
			near = at
	var below: String = minimap.drawn(Vector3i(near.x, near.y, 0))
	check(minimap.room_at(cell_point(minimap, near)) == below and world.coordinate(below).z == 0,
		"and one on a room of z 0 behind it, for that room: %s at %s" % [below, near])
	# z 1's rooms stand as far north as y -50 and as far west as x 33 (744 is at 36, -51); z 0's go on.
	var extent: Dictionary[int, Rect2i] = minimap.source.extents(minimap.source.shown)
	var level: Rect2i = extent[1]
	minimap.set_pan(Vector2(-100.0, 100.0))
	check(minimap.pan.x < float(level.position.x - cell.x) and minimap.pan.y > float(level.end.y - 1 - cell.y),
		"a drag goes past z 1's rooms, west and north: %s, z 1 from %s to %s" % [minimap.pan, level.position, level.end])
	var union: Rect2i = level.merge(extent[0])
	check(minimap.pan.is_equal_approx(Vector2(maxf(-100.0, union.position.x - cell.x), minf(100.0, union.end.y - 1 - cell.y))),
		"as far as z 0's rooms: %s" % minimap.pan)
	print("744: z 1 has %d rooms in sight, z 0 %d drawn behind; right click %s -> %s; pan %s" % [mine.size(), drawn_behind, near, below, minimap.pan])
	minimap.queue_free()
	await process_frame
