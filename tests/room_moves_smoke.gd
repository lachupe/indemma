# tier: parked
extends "res://tests/test_support.gd"

# Moving rooms in Indemma's own coordinates, headless, on a made-up map: the layout's hand `position` over MMapper's cell,
# the rules' moves (a lone room put across the side it opens onto, a platform put over its way up), MMapper's grid left
# as it is where no rule is applied, the room panel's Type, X, Y and Z, the offline step on the command line, how far the
# window builds rooms through the eyes, and Hobbiton's square as a group. (The typed geometry editor this once drove is
# gone; the operations are tested in geometry_ops_smoke and geo_tool_smoke.)
#
#   ./run.sh --headless --script tests/room_moves_smoke.gd

var failed: bool = false
var app: Node
var scratch: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, room_name: String = "") -> void:
	map.index_room({"room_id": id, "server_id": str(5000 + int(id)), "name": room_name if not room_name.is_empty() else "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func link(map: MapCatalogue, id: String, direction: String, target: String) -> void:
	map.rooms[id]["exits"][direction] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [target]}

func both(map: MapCatalogue, a: String, direction: String, b: String) -> void:
	link(map, a, direction, b)
	link(map, b, MapPresentation.opposite(direction), a)

func frames(count: int) -> void:
	for i: int in range(count):
		await process_frame
		check_stale_has_views()

## FIX.254: the window never holds a stale mark for a room without a view, whatever streamed in or out meanwhile.
func check_stale_has_views() -> void:
	if app == null or app.window == null:
		return
	var orphans: Array[String] = app.window.stale_without_view()
	if not orphans.is_empty() and not stale_reported:
		stale_reported = true
		check(false, "Every stale room has a view; these have none: %s" % [orphans])

var stale_reported: bool = false


## Hobbiton's square made a group (R4, docs/current/map-layout.md, "Groups, macros and the relax solver"), on the real map given with --map and the shipped
## layers only. Since 2026-10-02 Hobbiton ships as the user laid it out: seven hand miniatures, the one round Hobbiton
## Central (space:mume:13574054, "hobbitonsquare") holding the Small Street. `sdraw group` on it, on a copy of the
## overlay, writes what the miniature drew as lines of the world, and laid out again every room of the square and of
## its Small Street stands on the same rectangle at the same scale, a room of the world, in the group; no line is left
## in the miniature's frame; the Small Street's footprint is written in the world's units; and the group's small rooms
## have no lids (MapBuildings.lidless()). Skipped without a map.
## The Small Street's footprint after `sdraw group` on the square, in the world's units (measured 2026-10-02).
const STREET_AT := Vector2(8.0, 0.0)
const STREET_SIZE := Vector2(8.0, 12.0)

func hobbiton_group() -> void:
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty() or not FileAccess.file_exists(map_path):
		print("Hobbiton as a group: skipped, no --map")
		return
	var tool: Object = load("res://tools/geo_tool.gd").new()
	var stack: Dictionary = tool.call("stack_for", PackedStringArray(["--shipped"]))
	var trouble: String = tool.call("load_world", map_path, stack["layers"], stack["edited"])
	check(trouble.is_empty(), "The real map loads with the shipped layers: %s" % trouble)
	if not trouble.is_empty():
		return
	var ops: GeometryOps = tool.get("ops")
	var layout: MapLayout = ops.layout
	var village: StringName = space_holding(layout, "mume:4824327")
	var street: StringName = space_holding(layout, "mume:8135276")
	check(str(layout.space(village).get("display", "")) == "miniature" and layout.space(street).get("parent", &"") == village,
		"Hobbiton's square ships as a miniature with its Small Street inside it")
	var before: Dictionary = {}
	for space: StringName in [village, street]:
		for room: String in SpaceNesting.members_of(layout, space):
			before[room] = [layout.rect_of(room), layout.scale_of(room)]
	var trial: GeometryOps = ops.copy_on(ops.overlay.snapshot())
	var chosen: GeometryOps.Selection = trial.run("sselect " + str(village), GeometryOps.Selection.new()).selection
	var result: GeometryOps.OpResult = trial.run("sdraw group", chosen)
	check(result.ok and result.message.begins_with("Done: Draw hobbitonsquare as a group"), "sdraw group makes Hobbiton's square a group: %s" % result.message)
	if not result.ok:
		return
	trial.write(result.diff)
	var framed: Array[String] = []
	for room: String in before:
		var entry: Dictionary = trial.overlay.room_entry(room)
		if SpaceSchema.place_frame(entry) == str(village):
			framed.append("%s local" % room)
		if SpaceSchema.size_frame(entry) == str(village):
			framed.append("%s size" % room)
	check(framed.is_empty(), "No line of the square's rooms is left in the miniature's frame: %s" % [framed])
	var fresh: MapLayout = trial.fresh_layout()
	# Written absolute in the world (FEAT.83, OpsPortals: the front Portal's `at`, its size in cells), laid out round its
	# way in as before.
	var footprint: Dictionary = SpaceSchema.front_said(trial.overlay.space_entry(str(street)))
	var laid: Dictionary = LayoutPlacement.fit_in_units(fresh.space(street))
	var size: Array = footprint.get("size", [0, 0])
	check(footprint.get("at") is Array and (laid.get("at", Vector2.ZERO) as Vector2).is_equal_approx(STREET_AT)
		and (Vector2(float(size[0]), float(size[1])) * SpaceSchema.UNITS).is_equal_approx(STREET_SIZE),
		"The Small Street's footprint is written in the world's units, 0.5 by 0.75 of the miniature's [16, 0] and [16, 16]: %s, laid out %s" % [footprint, laid])
	var moved: Array[String] = []
	var wrong: Array[String] = []
	for room: String in before:
		var rect: Rect2 = fresh.rect_of(room)
		var was: Rect2 = before[room][0]
		if (rect.position - was.position).length() > MapLayout.RECT_EPSILON or (rect.size - was.size).length() > MapLayout.RECT_EPSILON \
				or absf(fresh.scale_of(room) - float(before[room][1])) > MapLayout.RECT_EPSILON:
			moved.append("%s %s at %s -> %s at %s" % [room, was, before[room][1], rect, fresh.scale_of(room)])
		var in_village: bool = room in SpaceNesting.members_of(layout, village)
		if fresh.frame_of(room) != MapLayout.WORLD or fresh.realised(room) != not in_village \
				or (in_village and (fresh.group_of(room) != village or fresh.space_of(room) != MapLayout.WORLD)):
			wrong.append("%s: frame %s, space %s, group %s, realised %s" % [room, fresh.frame_of(room), fresh.space_of(room), fresh.group_of(room), fresh.realised(room)])
	check(moved.is_empty(), "Laid out again, the square's %d rooms and its Small Street's stand where they stood: %s" % [before.size(), moved])
	check(wrong.is_empty() and fresh.is_group(village) and SpaceNesting.space_ids(fresh).find(village) < 0 and fresh.space(street).get("parent", &"x") == MapLayout.WORLD,
		"The square's rooms are rooms of the world in the group, and the Small Street a miniature of the world: %s" % [wrong])
	# No building's mass in a cell a room of the village left, inside the rectangle the village fills: its ground, as the
	# miniature's footprint was (MapLayout.holes()).
	var bounds: Rect2 = fresh.rect_of(SpaceNesting.members_of(fresh, village)[0])
	for room: String in SpaceNesting.members_of(fresh, village):
		bounds = bounds.merge(fresh.rect_of(room))
	var masses: Array[Vector3i] = SpaceNesting.holes(fresh, MapLayout.WORLD).filter(func(cell: Vector3i) -> bool: return bounds.has_point(Vector2(cell.x, cell.y)))
	check(masses.is_empty(), "No hole is drawn as a building inside the square's rectangle %s: %s" % [bounds, masses])
	# No lid over a group's rooms drawn smaller than a cell: a village-sized roof over a row of cells otherwise.
	var buildings := MapBuildings.new()
	buildings.configure(ops.catalogue, trial.overlay)
	ops.catalogue.layout = fresh
	var lids: Array[String] = []
	for room: String in SpaceNesting.members_of(fresh, village):
		if not buildings.key_of(room).is_empty():
			lids.append(room)
	ops.catalogue.layout = layout
	check(lids.is_empty(), "No room of the group has a lid: %s" % [lids])
	print("Hobbiton's square as a group: %d rooms where they stood, %s; the street's footprint %s" % [before.size(), result.message, footprint])

func make_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	# A street, west to east, and a room north of its west end with a small house of two rooms north of it.
	add_room(map, "1", Vector3i(0, 0, 0), "ROAD", "West End")
	add_room(map, "2", Vector3i(1, 0, 0), "ROAD", "At the Old Oak")
	add_room(map, "3", Vector3i(2, 0, 0), "ROAD", "East End")
	both(map, "1", "east", "2")
	both(map, "2", "east", "3")
	add_room(map, "5", Vector3i(0, 1, 0), "FIELD", "A Garden")
	both(map, "1", "north", "5")
	add_room(map, "40", Vector3i(0, 2, 0), "INDOORS", "Front Room")
	add_room(map, "41", Vector3i(1, 2, 0), "INDOORS", "Back Room")
	both(map, "5", "north", "40")
	both(map, "40", "east", "41")
	# A backyard drawn six cells off, whose only way is west to the street's east end, and a platform up
	# the oak drawn four cells east and three south: further than the three cells within which the raised
	# rooms lift the room a way up leads to, and nearer than the ten at which a place drawn elsewhere is a
	# space of its own.
	add_room(map, "10", Vector3i(8, 3, 0), "FIELD", "Backyard")
	both(map, "3", "east", "10")
	add_room(map, "20", Vector3i(5, -3, 0), "FOREST", "Up in a Tree")
	both(map, "2", "up", "20")
	return map


func run() -> void:
	var map: MapCatalogue = make_map()
	# MMapper's grid where no rule is applied, and the rules' moves where they are.
	var plain := MapLayout.new(map)
	plain.apply_spaces({})
	check(plain.cell_of("10") == Vector3i(8, 3, 0) and plain.cell_of("20") == Vector3i(5, -3, 0) and plain.moved_rooms().is_empty(),
		"With no rules applied every room stands on MMapper's grid")
	var user_file: String = "user://room-moves-user-%d.json" % OS.get_process_id()
	AtomicFile.write_text(user_file, JSON.stringify({"schema": 2, "world": "mume", "rooms": {}}))
	scratch.append(user_file)
	var overlay := MapOverlay.new()
	check(OverlayIO.load_files(overlay, [MapOverlay.REGIONS, user_file], map), overlay.error)
	var rules: SpaceRules = SpaceRulesLoad.derive(map, overlay, false)
	map.layout.apply_spaces(overlay.spaces(), rules, overlay.room_positions())
	check(map.layout.cell_of("10") == Vector3i(3, 0, 0), "The backyard stands across the east end's side: %s" % map.layout.cell_of("10"))
	check(str(map.layout.moved("10").get("rule", "")) == "across the side it opens onto", "and says why: %s" % map.layout.moved("10"))
	check(map.layout.cell_of("20") == Vector3i(1, 0, 1), "The platform stands over the oak's way up: %s" % map.layout.cell_of("20"))
	check(str(map.layout.moved("20").get("rule", "")) == "over its way up", "and says why: %s" % map.layout.moved("20"))
	check(map.layout.mmapper_cell("20") == Vector3i(5, -3, 0), "MMapper's cell is left as it is")
	check(map.layout.beside("3", 2) == ["10"], "The backyard is the east end's neighbour now")
	check(RectIndex.above(map.layout, "2") == ["20"], "and the platform is over the oak")

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	app.overlay_path = user_file
	app.window.configure(map, overlay, "2")
	app.navigator.confirm_room("2", true)
	await frames(30)

	# The room panel: MMapper's coordinates, and Indemma's after an arrow where they differ. The place column is a
	# developer's since the room card (docs/current/hud-and-input.md, "Room card, thing card and examine dialog"): not there without the Developer menu.
	check(app.hud.info.place_text().is_empty() and not app.hud.info.place_column.visible, "Without the Developer menu the room panel has no place column")
	app.hud.menu.registry.set_developer(true)
	app.navigator.confirm_room("20", true)
	await frames(5)
	var column: String = app.hud.info.place_text()
	check("Type  World" in column and "X  5 → 1" in column and "Y  -3 → 0" in column and "Z  0 → 1" in column,
		"The room panel's column says where the platform stands: " + column)
	app.navigator.confirm_room("2", true)
	await frames(5)
	check("X  1 |" in app.hud.info.place_text(), "A room where MMapper has it shows its cell alone: " + app.hud.info.place_text())
	check(not "In  " in app.hud.info.place_text(), "and a room of the world names no space: " + app.hud.info.place_text())
	check(not "Space  " in app.hud.info.place_text(), "nor a Space line (FIX.72): " + app.hud.info.place_text())

	# With no session attached a direction typed on the command line is the explorer's own step.
	app.session_controller.run_line("w")
	await frames(3)
	check(str(app.body_view.current) == "1", "w typed on the command line walks west from the oak: %s" % app.body_view.current)
	app.session_controller.run_line("North")
	await frames(3)
	check(str(app.body_view.current) == "5", "and North, whole and in capitals, on to the garden: %s" % app.body_view.current)


	# Through the eyes the window builds rooms only as far as they see (MapWindow.EYES_REACH), a little way under a
	# roof or rock, and as far as the map camera again after: "There are some extreme slowdowns, when i entered
	# 117184 in FPS".
	app.navigator.confirm_room("2", true)
	await frames(30)
	# A way on out of a miniature from a room under the sky -- the west end's east into the oak -- is open across half
	# its side, the kit's middle pieces left out; one under a roof keeps a doorway's width. "why are openings
	# sometimes so small".
	check(CaveKit.segments(true, false, false, CaveKit.DEFAULT_FAMILY, true).size() == 2 and CaveKit.segments(true).size() == 4,
		"A wide way leaves the kit's two middle pieces out")
	var west_end: MapRoomView = app.window.view_of("1")
	check(west_end != null and bool(west_end.wide_sides[2]), "The west end's way east out of its miniature is wide: %s" % [
		west_end.wide_sides if west_end != null else "not built"])
	app.camera_controller.set_first_person(true)
	await frames(5)
	var outdoors: int = app.window.reach_for("2")
	var indoors: int = app.window.reach_for("40")
	check(app.window.view_regime() == ViewRegime.EYES and outdoors == mini(app.window.radius, MapWindow.EYES_REACH)
		and indoors == mini(app.window.radius, MapWindow.EYES_REACH_INSIDE),
		"Through the eyes rooms are built %d rooms out in the open and %d under a roof" % [outdoors, indoors])
	app.camera_controller.set_first_person(false)
	await frames(5)
	check(app.window.view_regime() != ViewRegime.EYES and app.window.reach_for("2") == app.window.radius, "and as far as ever for the map")
	hobbiton_group()
	for path: String in scratch:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Room moves smoke: %s" % ("FAILED" if failed else "passed"))
	end_test(1 if failed else 0)
