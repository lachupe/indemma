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
	map.room_table.set_exit(id, direction, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [target]})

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


const STREET_AT := Vector2(8.0, 0.0)
const STREET_SIZE := Vector2(8.0, 12.0)

func hobbiton_group() -> void:
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty() or not MapSeed.is_seed(map_path):
		print("Hobbiton as a group: skipped, no --map")
		return
	var tool: Object = load("res://tools/geo_tool.gd").new()
	var stack: Dictionary = tool.call("stack_for", PackedStringArray())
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
		for room: String in SpaceRead.members_of(layout, space):
			before[room] = [layout.rect_of(room), layout.scale_of(room)]
	var trial: GeometryOps = ops.copy_on(ops.overlay.snapshot())
	var chosen: EditSelection = trial.run("sselect " + str(village), EditSelection.new()).selection
	var result: GeometryOps.OpResult = trial.run("sdraw group", chosen)
	check(result.ok and result.message.begins_with("Done: Draw hobbitonsquare as a group"), "sdraw group makes Hobbiton's square a group: %s" % result.message)
	if not result.ok:
		return
	var warned: String = trial.warning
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
	var footprint: Dictionary = SpaceSchema.front_said(trial.overlay.space_entry(str(street)))
	var laid: Dictionary = LayoutPlacement.fit_in_units(fresh.space(street))
	var size: Array = footprint.get("size", [0, 0])
	check(footprint.get("at") is Array and (laid.get("at", Vector2.ZERO) as Vector2).is_equal_approx(STREET_AT)
		and (Vector2(float(size[0]), float(size[1])) * SpaceSchema.UNITS).is_equal_approx(STREET_SIZE),
		"The Small Street's footprint is written in the world's units, 0.5 by 0.75 of the miniature's [16, 0] and [16, 16]: %s, laid out %s" % [footprint, laid])
	var foreseen: Vector3 = OpsGroups.fitted_basis(trial, fresh.space(street), Vector2(float(size[0]), float(size[1])), float(footprint.get("facing", 0.0)))
	var drawn: Basis = RectIndex.frame_in(fresh, street, fresh.drawn_frame(street)).basis
	check(foreseen.distance_to(Vector3(drawn.x.length(), drawn.y.length(), drawn.z.length())) < 0.001,
		"The size the tool foresees is the size it is drawn at: %s, drawn %s" % [foreseen, drawn])
	check(warned.contains("%.3f by %.3f where it was" % [foreseen.x, foreseen.z]), "and its words name that size: %s" % warned)
	var max_stretch: float = RuleSettings.of_map(trial.catalogue).max_stretch
	var street_rooms: Array[String] = SpaceRead.members_of(layout, street)
	var moved: Array[String] = []
	var wrong: Array[String] = []
	var street_low := Vector2(INF, INF)
	for room: String in street_rooms:
		street_low = street_low.min((before[room][0] as Rect2).position)
	for room: String in before:
		var rect: Rect2 = fresh.rect_of(room)
		var was: Rect2 = before[room][0]
		var scale: float = float(before[room][1])
		var expected: Rect2 = was
		if room in street_rooms:
			var held: Vector2 = was.size.min(Vector2.ONE * scale * max_stretch)
			expected = Rect2(street_low + (was.position - street_low) * held / was.size, held)
		if (rect.position - expected.position).length() > MapLayout.RECT_EPSILON or (rect.size - expected.size).length() > MapLayout.RECT_EPSILON \
				or absf(fresh.scale_of(room) - scale) > MapLayout.RECT_EPSILON:
			moved.append("%s %s at %s -> %s at %s" % [room, was, before[room][1], rect, fresh.scale_of(room)])
		var in_village: bool = room in SpaceRead.members_of(layout, village)
		if fresh.frame_of(room) != MapLayout.WORLD or fresh.realised(room) != not in_village \
				or (in_village and (fresh.group_of(room) != village or fresh.space_of(room) != MapLayout.WORLD)):
			wrong.append("%s: frame %s, space %s, group %s, realised %s" % [room, fresh.frame_of(room), fresh.space_of(room), fresh.group_of(room), fresh.realised(room)])
	check(moved.is_empty(), "Laid out again, the square's %d rooms and its Small Street's stand where they stood, the street's stretched no further than the limit from its low corner: %s" % [before.size(), moved])
	check(wrong.is_empty() and fresh.is_group(village) and SpaceRead.space_ids(fresh).find(village) < 0 and fresh.space(street).get("parent", &"x") == MapLayout.WORLD,
		"The square's rooms are rooms of the world in the group, and the Small Street a miniature of the world: %s" % [wrong])
	var bounds: Rect2 = fresh.rect_of(SpaceRead.members_of(fresh, village)[0])
	for room: String in SpaceRead.members_of(fresh, village):
		bounds = bounds.merge(fresh.rect_of(room))
	var masses: Array[Vector3i] = SpaceNesting.holes(fresh, MapLayout.WORLD).filter(func(cell: Vector3i) -> bool: return bounds.has_point(Vector2(cell.x, cell.y)))
	check(masses.is_empty(), "No hole is drawn as a building inside the square's rectangle %s: %s" % [bounds, masses])
	var buildings := MapBuildings.new()
	buildings.configure(ops.catalogue, trial.overlay)
	ops.catalogue.layout = fresh
	var lids: Array[String] = []
	for room: String in SpaceRead.members_of(fresh, village):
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
	var plain := MapLayout.new(map)
	LayoutSpaces.apply_spaces(plain, {})
	check(plain.cell_of("10") == Vector3i(8, 3, 0) and plain.cell_of("20") == Vector3i(5, -3, 0) and plain.moved_rooms().is_empty(),
		"With no rules applied every room stands on MMapper's grid")
	var user_file: String = "user://room-moves-user-%d.json" % OS.get_process_id()
	AtomicFile.write_text(user_file, JSON.stringify({"schema": 2, "world": "mume", "rooms": {}}))
	scratch.append(user_file)
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, [MapOverlay.REGIONS, user_file], map), overlay.error)
	var rules: SpaceRules = SpaceRulesLoad.derive(map, overlay, false)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), rules, OverlayPositions.room_positions(overlay))
	check(map.layout.cell_of("10") == Vector3i(3, 0, 0), "The backyard stands across the east end's side: %s" % map.layout.cell_of("10"))
	check(str(map.layout.moved("10").get("rule", "")) == "across the side it opens onto", "and says why: %s" % map.layout.moved("10"))
	check(map.layout.cell_of("20") == Vector3i(1, 0, 1), "The platform stands over the oak's way up: %s" % map.layout.cell_of("20"))
	check(str(map.layout.moved("20").get("rule", "")) == "over its way up", "and says why: %s" % map.layout.moved("20"))
	check(map.layout.mmapper_cell("20") == Vector3i(5, -3, 0), "MMapper's cell is left as it is")
	check(map.layout.beside("3", 2) == ["10"], "The backyard is the east end's neighbour now")
	check(RectIndex.above(map.layout, "2") == ["20"], "and the platform is over the oak")
	bake_made_up(map, overlay)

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

	check(app.hud.info.place_text().is_empty() and not app.hud.info.place_column.visible, "without the developer options the room panel has no place column")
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

	app.session_controller.run_line("w")
	await frames(3)
	check(str(app.body_view.current) == "1", "w typed on the command line walks west from the oak: %s" % app.body_view.current)
	app.session_controller.run_line("North")
	await frames(3)
	check(str(app.body_view.current) == "5", "and North, whole and in capitals, on to the garden: %s" % app.body_view.current)


	app.navigator.confirm_room("2", true)
	await frames(30)
	check(CaveKit.segments(true, "", true).size() == 2 and CaveKit.segments(true).size() == 4,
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
