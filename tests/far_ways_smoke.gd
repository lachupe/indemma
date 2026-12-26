# tier: fast
extends "res://tests/test_support.gd"


const SpaceFixture = preload("res://tests/space_fixture.gd")
const ExitLines = preload("res://src/runtime/world/exit_lines.gd")

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary, name: String, fields: Dictionary = {}) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	var all: Dictionary = {"terrain": ["CAVERN"]}
	all.merge(fields, true)
	map.index_room({"room_id": id, "server_id": "", "name": name, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": all, "exits": built})

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), {"east": "10", "up": "2"}, "The Road", {"terrain": ["ROAD"]})
	add_room(map, "2", Vector3i(6, 4, 3), {"down": "1"}, "A Crag", {"terrain": ["HILLS"]})
	add_room(map, "10", Vector3i(10, 0, 0), {"west": "1", "east": "11", "up": "20", "north": "30", "down": "40", "south": "50"}, "Inside the Gate")
	add_room(map, "11", Vector3i(11, 0, 0), {"west": "10", "up": "21"}, "A Side Room")
	add_room(map, "20", Vector3i(10, 0, 5), {"down": "10"}, "The Seventh Level")
	add_room(map, "21", Vector3i(11, 0, 1), {"down": "11"}, "A Loft")
	add_room(map, "30", Vector3i(10, 3, 2), {"south": "10"}, "A High Gallery")
	add_room(map, "40", Vector3i(10, 0, -3), {}, "A Pit", {"loadflag": ["DEATHTRAP"]})
	add_room(map, "50", Vector3i(13, -2, 0), {"north": "10"}, "A Cellar")
	var positions: Dictionary = {}
	var at: Dictionary = {"10": [0, 0, 0], "11": [1, 0, 0], "20": [0, 0, 5], "21": [1, 0, 1], "30": [0, 3, 2], "40": [0, 0, -3], "50": [3, -2, 0]}
	for id: String in at:
		positions[id] = {"local": {"space": "cave", "at": at[id], "origin": "hand"}}
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"cave": {"rooms": at.keys(), "front": "1 east",
		"origin": "hand", "display": "instance", "name": "The Cave"}}), null, positions)
	return map

func frames(count: int) -> void:
	for frame: int in range(count):
		await process_frame

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	await frames(4)

func lines_between(a: String, b: String) -> int:
	var found: int = 0
	for row: Dictionary in app.window.exit_lines.lines:
		if (row["from"] == a and row["to"] == b) or (row["from"] == b and row["to"] == a):
			found += 1
	return found

func far_ways() -> FarWays:
	for feature: Node in app.features:
		if feature is FarWays:
			return feature
	return null

func way_of(feature: FarWays, room: String, direction: String) -> Dictionary:
	for way: Dictionary in feature.ways:
		if way["room"] == room and way["direction"] == direction:
			return way
	return {}

func on_way_in(door: Vector3, spot: Vector3) -> bool:
	var at: Vector3 = app.actor.position
	return at.distance_to(door) + at.distance_to(spot) < door.distance_to(spot) + 0.6 and door.distance_to(spot) > 1.0

func walk_foot_checks(window: MapWindow) -> void:
	var figure: EntityView = app.actor
	for direction: String in ["up", "down"]:
		var anchor: Dictionary = window.places("10").get("exit:" + direction, {})
		check(anchor.has("way"), "The gate's way %s is drawn" % direction)
		if not anchor.has("way"):
			continue
		var kept: Dictionary = anchor.duplicate(true)
		var goal: Vector3 = window.spot("10", "player")
		for case: Array in [["seated on the land", -1.84], ["seated on an own floor", 0.6], ["aloft", 0.0], ["with a route over the ground", 1.5]]:
			var what: String = "A way %s %s" % [direction, case[0]]
			anchor[WayShape.FLOOR_RISE] = case[1]
			var at: Vector3 = WayShape.point(anchor)
			var routed: bool = case[0] == "with a route over the ground"
			if routed:
				anchor["ground_route"] = PackedVector3Array([at + Vector3(0.0, 2.0, 0.0), at + Vector3(0.0, 0.25, 1.0)])
			var foot: float = at.y if routed else WayShape.foot_of(anchor)
			var foot_y: float = window.in_ground("10", Vector3(at.x, foot, at.z)).y
			var mouth: Vector3 = app.walker.stair_point("10", direction)
			check(absf(mouth.y - foot_y) < 0.01, "%s: the walk's foot is the drawn stair's: %.2f against %.2f" % [what, mouth.y, foot_y])
			var start_y: float = foot_y + (2.0 if routed else WayShape.route(anchor, direction)[0].y)
			app.walker.come_out_of_way(figure, "10", direction, goal, 1.0)
			check(absf(figure.position.y - start_y) < 0.01, "%s: the figure comes out at the drawn stair's height: %.2f against %.2f" % [what, figure.position.y, start_y])
			figure.stop_moving()
			var way: Node3D = far_ways().target(window, "10", direction, "20" if direction == "up" else "40", direction + ": There")
			var words: Node3D = way.get_node_or_null("Words") as Node3D
			check(words != null and absf(words.position.y - foot - FarWays.OVER_WAY) < 0.01,
				"%s: its words stand over the drawn stair's foot: %.2f against %.2f" % [what, words.position.y if words != null else NAN, foot + FarWays.OVER_WAY])
			way.free()
			anchor.clear()
			anchor.merge(kept.duplicate(true))
		figure.snap(goal)

func flight_checks(feature: FarWays, window: MapWindow) -> void:
	var view: MapRoomView = window.views["10"]
	var before: Array = [view.masonry, view.hewn, view.wall_kit, view.bake_sides]
	view.masonry = "natural"
	check(not FarWays.built(view), "A natural cave room keeps its own steps")
	view.masonry = "worked"
	view.hewn = false
	check(FarWays.built(view), "A room of worked stone in the rock is built")
	for kit: String in ["dwarven", "elven", "numenorean", "mannish"]:
		view.wall_kit = kit
		for side: int in range(4):
			for hole: Vector2 in [Vector2(-2.0, 2.0), Vector2(1.0, 4.5)]:
				var sides: Array[Dictionary] = []
				for index: int in range(4):
					sides.append({"walled": true, "stretches": [{"kind": "wall", "from": -8.0, "to": hole.x}, {"kind": "gate", "from": hole.x, "to": hole.y},
						{"kind": "wall", "from": hole.y, "to": 8.0}]})
				view.bake_sides = sides
				for rising: bool in [true, false]:
					one_flight(feature, view, side, hole, rising, "%s %s %s %s" % [kit, Grid.SIDES[side], hole, "up" if rising else "down"])
	view.wall_kit = "dwarven"
	view.bake_sides = [] as Array[Dictionary]
	var open_side: Vector2 = FarWays.opening(view, 0, RectIndex.side_normal(0) * Grid.SIZE * 0.5)
	check(is_equal_approx(open_side.y - open_side.x, FarWays.PASSAGE_WIDTH), "Where no wall stands the flight keeps its width: %s" % open_side)
	view.set_meta(BedStair.SIDES, [1])
	for held: bool in [true, false]:
		if not held:
			view.remove_meta(BedStair.SIDES)
		var way: Node3D = feature.target(window, "10", "north", "30", "north: A High Gallery")
		check(way.has_node("Passage") != held and way.has_meta("extent"), "Where the ramp's stair stands no second flight is drawn: %s" % held)
		way.free()
	view.masonry = before[0]
	view.hewn = before[1]
	view.wall_kit = before[2]
	view.bake_sides = before[3]

func one_flight(feature: FarWays, view: MapRoomView, side: int, hole: Vector2, rising: bool, what: String) -> void:
	var normal: Vector3 = RectIndex.side_normal(side)
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var holder := Node3D.new()
	feature.build_flight(holder, view, side, normal * Grid.SIZE * 0.5, rising)
	var flight := holder.get_node("Passage") as Node3D
	var lowest: float = INF
	for part: Node in flight.get_children():
		var piece := part as MeshInstance3D
		var box: AABB = flight.transform * piece.transform * piece.get_aabb()
		var a: float = box.position.dot(tangent)
		var b: float = box.end.dot(tangent)
		check(minf(a, b) >= hole.x - 0.1 and maxf(a, b) <= hole.y + 0.1, "%s: no part stands out of the opening: %s" % [what, box])
		check(maxf(box.position.dot(normal), box.end.dot(normal)) <= Grid.SIZE * 0.5 + 0.01, "%s: no part goes over the side's line: %s" % [what, box])
		check(WayMaterial.textured(piece.material_override), "%s: every part wears a picture" % what)
		lowest = minf(lowest, box.position.y)
	var highest: float = -INF
	for row: int in range(13):
		var inward: float = lerpf(FarWays.PASSAGE_FROM - 0.03, 0.03, row / 12.0)
		var last: float = highest
		for column: int in range(9):
			var spot: Vector3 = normal * (Grid.SIZE * 0.5 - inward) + tangent * lerpf(hole.x + 0.02, hole.y - 0.02, column / 8.0)
			var floor_y: float = DrawnGround.in_room(view, spot)
			var top: float = top_at(flight, spot)
			check(top > floor_y, "%s: stone lies at every spot of the opening, %.2f inward: %.2f over %.2f" % [what, inward, top, floor_y])
			check(lowest < floor_y, "%s: nothing is open under it: %.2f" % [what, lowest])
			highest = maxf(highest, top - floor_y)
		check(not rising or highest >= last - 0.001, "%s: it rises toward the way" % what)
	check(highest > FarWays.PASSAGE_RISE - 0.2 if rising else highest < 0.2, "%s: it rises, or lies on the floor: %.2f" % [what, highest])
	check((flight.get_node_or_null("StairParts") != null) == (rising and KitStair.has_kit(view.wall_kit)), "%s: the stair is laid from its kit's parts" % what)
	holder.free()

func top_at(flight: Node3D, spot: Vector3) -> float:
	var top: float = -INF
	for part: Node in flight.get_children():
		var piece := part as MeshInstance3D
		var place: Transform3D = (flight.transform * piece.transform).affine_inverse()
		var hit: Dictionary = GpuReadback.triangles(piece.mesh).intersect_ray(place * Vector3(spot.x, 20.0, spot.z), Vector3.DOWN)
		if not hit.is_empty():
			top = maxf(top, (piece.position + (hit["position"] as Vector3)).y)
	return top

func node_ids(feature: FarWays, room: String) -> Array:
	return feature.ways.filter(func(way: Dictionary) -> bool: return way["room"] == room).map(
		func(way: Dictionary) -> int: return (way["node"] as Node3D).get_instance_id())

func check_kept_ways(window: MapWindow) -> void:
	app.navigator.confirm_room("11", true)
	await settle_scene()
	var feature: FarWays = far_ways()
	var kept: Array = node_ids(feature, "10")
	var flight: Dictionary = way_of(feature, "10", "north")
	check(not flight.is_empty() and (flight["node"] as Node3D).has_node("Passage"), "A sideways flight stands among the built rooms")
	var revision_before: int = window.revision
	app.navigator.confirm_room("50", true)
	await settle_scene()
	check(window.revision > revision_before and app.body_view.body_room == "50", "A real step was taken")
	check_eq(node_ids(feature, "10"), kept, "A step that changes no way of a room keeps its ways' nodes, the flight's too")
	check(not way_of(feature, "50", "north").is_empty() and (way_of(feature, "50", "north")["node"] as Node3D).has_node("Words"),
		"and the room stepped into has its words")
	app.navigator.confirm_room("10", true)
	await settle_scene()
	check(not feature.ways.is_empty(), "Ways are drawn before the model arrives")
	feature.draw_again()
	app.navigator.confirm_room("1", true)
	await frames(2)
	check(window.active_frame == MapLayout.WORLD and feature.ways.is_empty(), "A redraw asked on the way out leaves no old way: %d" % feature.ways.size())

func run() -> void:
	var map: MapCatalogue = made_up_map()
	var layout: MapLayout = map.layout
	var overlay := MapOverlay.new()
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges and ways are baked")
	check(layout.frame_of("10") == &"cave" and layout.frame_of("20") == &"cave" and layout.frame_of("1") == MapLayout.WORLD,
		"The cave is an instance, the road is the world's")
	check(layout.storey_of("20") - layout.storey_of("10") == 5 and layout.storey_of("30") - layout.storey_of("10") == 2
		and layout.storey_of("21") - layout.storey_of("11") == 1, "Its rooms stand on the storeys the map gives them: %d %d %d %d" % [
			layout.storey_of("10"), layout.storey_of("20"), layout.storey_of("30"), layout.storey_of("21")])
	check(FarWays.stub(layout, "10", "up", "20") and FarWays.stub(layout, "20", "down", "10"), "A stair five storeys up is a stub, both ways")
	check(FarWays.stub(layout, "10", "north", "30") and FarWays.stub(layout, "30", "south", "10"), "A passage north to a floor two storeys up is one")
	check(not FarWays.stub(layout, "11", "up", "21") and not ExitLines.jump(layout, "11", "up", "21"), "The room straight over is no stub: it was never a line")
	check(not FarWays.stub(layout, "10", "east", "11") and not FarWays.line(layout, "10", "east", "11"), "A step along the floor is neither")
	check(not FarWays.stub(layout, "1", "up", "2") and FarWays.line(layout, "1", "up", "2"), "In the world a way up to a room drawn elsewhere keeps its line")
	check(ExitLines.jump(layout, "10", "up", "20") and not FarWays.line(layout, "10", "up", "20"), "jump() keeps its meaning; the line is gone")
	var stubs: Array[Dictionary] = FarWays.stubs_of(map, "10")
	check(stubs.size() == 3, "Inside the Gate has three stubs (up, north, down): %s" % [stubs])
	check(FarWays.apart(layout, "10", "south", "50") and FarWays.apart(layout, "50", "north", "10") and not FarWays.stub(layout, "10", "south", "50"),
		"A level door to a room three cells off is a way between rooms apart, and no stub")
	check(not FarWays.apart(layout, "10", "east", "11") and not FarWays.apart(layout, "10", "up", "20") and not FarWays.apart(layout, "1", "up", "2"),
		"A step, a stub and a way of the world are not")
	check(FarWays.ways_of(map, "10").size() == 4 and FarWays.ways_of(map, "50").size() == 1 and bool(FarWays.ways_of(map, "50")[0]["level"]),
		"Inside the Gate has four ways that are no line, the cellar one, a level one")
	check(FarWays.words(map, "10", "south", "50") == "south: A Cellar", "A level way says the name alone: %s" % FarWays.words(map, "10", "south", "50"))
	check(FarWays.arrival(map, "10", "south", "50") == "north", "and is walked in by the side of the way back")
	check(not FarWays.read_setting("user://no-such-file.cfg"), "With no settings file the lines inside places are off")
	check(FarWays.stubs_of(map, "1").is_empty(), "A room of the world has none")
	check(FarWays.words(map, "10", "up", "20") == "up: The Seventh Level, 5 storeys up", "The words: %s" % FarWays.words(map, "10", "up", "20"))
	check(FarWays.words(map, "20", "down", "10") == "down: Inside the Gate, 5 storeys down", "and back: %s" % FarWays.words(map, "20", "down", "10"))
	check(FarWays.words(map, "10", "north", "30") == "north: A High Gallery, 2 storeys up", "A passage's: %s" % FarWays.words(map, "10", "north", "30"))
	check(FarWays.words(map, "10", "down", "40").is_empty(), "A deathtrap is not named")
	check(FarWays.arrival(map, "10", "north", "30") == "south" and FarWays.arrival(map, "10", "up", "20") == "", "A passage is walked in by the side of the way back")

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, overlay, "10")
	app.navigator.confirm_room("10", true)
	await settle_scene()
	var feature: FarWays = far_ways()
	check(feature != null, "The explorer has the feature")
	if feature == null:
		end_test(1)
		return
	var window: MapWindow = app.window
	check(window.active_frame == &"cave" and window.views.has("10") and not window.views.has("20"), "The window draws the gate's floor alone")
	check(window.exit_lines.build_count > 0, "The lines were built")
	check(not feature.lines_inside and not window.exit_lines.inside_places, "The setting is off unless ticked")
	check(lines_between("10", "20") == 0 and lines_between("10", "30") == 0 and lines_between("10", "40") == 0 and lines_between("10", "50") == 0,
		"No line for the stair, the passage, the pit or the level door: %s" % [window.exit_lines.lines.map(func(row: Dictionary) -> String: return "%s %s %s" % [row["from"], row["direction"], row["to"]])])
	check(window.exit_lines.jumps_of("10").is_empty() and window.exit_lines.lines.is_empty(), "ExitLines lists no way of the gate as a line, and draws none")
	var view_menu: PopupMenu = app.hud.menu.popup_of("Minimap/Map")
	var row: int = -1
	for index: int in range(view_menu.item_count):
		if view_menu.get_item_text(index) == FarWays.MENU_LABEL:
			row = index
	check(row >= 0 and view_menu.is_item_checkable(row) and not view_menu.is_item_checked(row), "The Map menu has the row \"%s\", unticked" % FarWays.MENU_LABEL)
	var settings: String = "user://far-ways-smoke-%d.cfg" % OS.get_process_id()
	feature.persist = false
	if row >= 0:
		view_menu.id_pressed.emit(view_menu.get_item_id(row))
	else:
		feature.toggle()
	await frames(3)
	check(feature.lines_inside and window.exit_lines.inside_places, "Ticked, the setting is on")
	check(lines_between("10", "20") == 1 and lines_between("10", "30") == 1 and lines_between("10", "50") == 1 and lines_between("10", "40") == 0,
		"and the stair, the passage and the level door have their lines again, the deathtrap pit none: %d" % window.exit_lines.lines.size())
	check(way_of(feature, "10", "up").get("text", "") == "up: The Seventh Level, 5 storeys up" and not way_of(feature, "10", "south").is_empty(),
		"The stairs and doorways keep their words")
	feature.toggle()
	await frames(3)
	check(not feature.lines_inside and window.exit_lines.lines.is_empty(), "Unticked, the lines are gone again without a step")
	check(not FileAccess.file_exists(FarWays.SETTINGS) or not FarWays.read_setting(FarWays.SETTINGS), "A test's toggle writes nothing down")
	var file := ConfigFile.new()
	file.set_value(FarWays.SECTION, FarWays.KEY, true)
	file.save(settings)
	check(FarWays.read_setting(settings), "The settings file is read: on where it says so")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings))
	var view: MapRoomView = window.views["10"]
	check(view.stair_frames.has("up") and view.stair_frames.has("down"), "The room builds its way up and its way down")
	var anchor: Dictionary = window.places("10").get("exit:up", {})
	check(not anchor.is_empty(), "and the layout places the way up")
	if view.stair_frames.has("up"):
		var top: float = -INF
		for mesh: Node in (view.stair_frames["up"] as Node3D).find_children("*", "MeshInstance3D", true, false):
			var instance := mesh as MeshInstance3D
			if instance.mesh != null:
				var box: AABB = instance.global_transform * instance.get_aabb()
				top = maxf(top, box.end.y)
		var floor_y: float = window.center("10").y
		check(top > floor_y + Grid.LEVEL_HEIGHT * 0.7 and top < floor_y + Grid.LEVEL_HEIGHT * 1.6,
			"The way up stands a storey tall and stops there: %.2f over the floor (a storey is %.2f)" % [top - floor_y, Grid.LEVEL_HEIGHT])
	var up: Dictionary = way_of(feature, "10", "up")
	var north: Dictionary = way_of(feature, "10", "north")
	check(not up.is_empty() and up.get("text", "") == "up: The Seventh Level, 5 storeys up", "The way up has its words: %s" % [up.get("text", "")])
	check(not north.is_empty() and north.get("text", "") == "north: A High Gallery, 2 storeys up", "The passage has its: %s" % [north.get("text", "")])
	check(way_of(feature, "10", "down").is_empty(), "The pit has none")
	var south: Dictionary = way_of(feature, "10", "south")
	check(south.get("text", "") == "south: A Cellar" and bool(south.get("level", false)), "The level door has its words: %s" % [south.get("text", "")])
	if not south.is_empty():
		var south_node: Node3D = south["node"]
		var south_side: Vector3 = window.in_room("10", RectIndex.door_local(layout, "10", Grid.SIDES.find("south")))
		check((south_node.global_transform * (south_node.get_meta("extent") as AABB)).grow(0.2).has_point(south_side + Vector3.UP),
			"its extent the doorway on the south side")
		check(south_node.get_node_or_null("Passage") == null, "and no flight: the way is level")
		check(window.extra_tooltip_targets.has(south_node) and PropTooltip.describe(south_node, "", map, overlay) == "south: A Cellar", "The tooltip reads its words")
	if not up.is_empty():
		var node: Node3D = up["node"]
		check(window.extra_tooltip_targets.has(node), "The way up is one of the window's tooltip targets")
		check(PropTooltip.describe(node, "", map, overlay) == "up: The Seventh Level, 5 storeys up", "which the tooltip reads as its words")
		var extent: AABB = node.global_transform * (node.get_meta("extent") as AABB)
		check(extent.size.y > Grid.LEVEL_HEIGHT * 0.9 and extent.grow(0.1).has_point(window.in_room("10", WayShape.point(anchor)) + Vector3.UP),
			"Its extent is the stairwell, a storey tall: %s" % [extent])
		var label: SteadyLabel = node.get_node_or_null("Words") as SteadyLabel
		check(label != null and label.text == "The Seventh Level, 5 storeys up", "In the body's room the words stand over the way")
		var camera: Camera3D = app.get_viewport().get_camera_3d()
		if camera != null:
			var picked: Dictionary = PropTooltip.pick(camera, {}, camera.unproject_position(extent.get_center()), window.extra_tooltip_targets)
			check(picked.get("holder") == node, "The mouse over the stairwell finds it")
	if not north.is_empty():
		var door: AABB = (north["node"] as Node3D).global_transform * ((north["node"] as Node3D).get_meta("extent") as AABB)
		var side: Vector3 = window.in_room("10", RectIndex.door_local(layout, "10", Grid.SIDES.find("north")))
		check(door.grow(0.2).has_point(side + Vector3.UP), "The passage's extent is its doorway on the north side: %s, the side at %s" % [door, side])
		var flight: Node3D = (north["node"] as Node3D).get_node_or_null("Passage")
		check(flight != null and flight.get_child_count() == FarWays.PASSAGE_STEPS and bool(flight.get_meta("rising")),
			"A flight of steps rises to the doorway of the passage up")
		if flight != null:
			var last: MeshInstance3D = flight.get_child(flight.get_child_count() - 1)
			var first: MeshInstance3D = flight.get_child(0)
			check(last.global_position.distance_to(side) < first.global_position.distance_to(side) and last.get_aabb().size.y > first.get_aabb().size.y,
				"its highest step at the doorway")
	var kept_nodes: Array = feature.ways.map(func(way: Dictionary) -> int: return (way["node"] as Node3D).get_instance_id())
	var read_before: int = feature.rooms_read
	window.desired = window.desired.duplicate()
	await frames(2)
	check(not kept_nodes.is_empty() and feature.ways.map(func(way: Dictionary) -> int: return (way["node"] as Node3D).get_instance_id()) == kept_nodes,
		"A step that changes no way keeps the ways' nodes")
	check_eq(feature.rooms_read, read_before, "and reads no room's exits again")
	flight_checks(feature, window)
	walk_foot_checks(window)
	var empty: Array[Node3D] = []
	window.extra_tooltip_targets = empty
	await frames(2)
	check(not up.is_empty() and window.extra_tooltip_targets.has(up["node"]), "The targets come back after the list was assigned whole")

	check(app.walker.step_way("10", "20") == "up", "The stair is walked: %s" % app.walker.step_way("10", "20"))
	check(app.walker.step_way("10", "30") == "north" and app.walker.step_way("30", "10") == "south", "The passage is walked, both ways: %s" % app.walker.step_way("10", "30"))
	check(app.walker.step_way("10", "40") == "down", "The pit is a way down as before")
	check(app.walker.step_way("10", "50") == "south" and app.walker.step_way("50", "10") == "north", "The level door is walked, both ways: %s" % app.walker.step_way("10", "50"))
	check(app.walker.step_way("10", "11") == "east", "A step along the floor is a step as before")
	app.navigator.confirm_room("20")
	await frames(2)
	check(app.body_view.body_room == "20" and window.drawn_storey == layout.storey_of("20"), "Taking it, the window draws the far storey (%d)" % window.drawn_storey)
	var mouth: Vector3 = app.walker.stair_point("20", "down")
	check(app.actor.target_position.distance_to(app.walker.player_spot("20", "down")) < 0.5 or app.actor.position.distance_to(mouth) < 4.0,
		"The figure comes out of the far room's way down: at %s, the mouth %s" % [app.actor.position, mouth])
	await settle_scene()
	check(window.views.has("20") and not window.views.has("10"), "and the floor it left is not drawn")
	check(lines_between("20", "10") == 0, "No line back down")
	var down: Dictionary = way_of(far_ways(), "20", "down")
	check(down.get("text", "") == "down: Inside the Gate, 5 storeys down", "The way down says where it leads: %s" % [down.get("text", "")])
	app.navigator.confirm_room("10")
	await settle_scene()
	app.navigator.confirm_room("30")
	await frames(2)
	check(app.body_view.body_room == "30" and window.drawn_storey == layout.storey_of("30"), "By the passage north the window draws the gallery's storey")
	var south_door: Vector3 = app.walker.doors_of("30").get("south", Vector3.INF)
	check(on_way_in(south_door, app.walker.player_spot("30", "south")), "The figure comes in by the gallery's south door: at %s, the door %s" % [app.actor.position, south_door])
	check(app.actor.target_position.distance_to(app.walker.player_spot("30", "south")) < 0.5, "and walks on to its spot")
	await settle_scene()
	check(lines_between("30", "10") == 0, "No line back")
	check(way_of(far_ways(), "30", "south").get("text", "") == "south: Inside the Gate, 2 storeys down", "The way back says where it leads")
	var back: Dictionary = way_of(far_ways(), "30", "south")
	if not back.is_empty():
		var mark: Node3D = (back["node"] as Node3D).get_node_or_null("Passage")
		check(mark != null and not bool(mark.get_meta("rising")) and (mark.get_child(0) as MeshInstance3D).get_aabb().size.y < 0.1,
			"The way down by the passage is marked flat on the floor")
		layout.land.under["10"] = ["30"]
		var drop := far_ways().target(window, "30", "south", "10", "south: Water below")
		check(drop.has_node("Words") and not drop.has_node("Passage") and drop.has_meta("extent"),
			"A drop into the river keeps its label and target without suspended treads")
		drop.free()
		layout.land.under.erase("10")
		var prev_baked: BakedRooms = BakedRooms.of(map)
		var wharf_bytes: PackedByteArray = var_to_bytes({"bridge": false, "wharf": true, "waterfront": {"water_sides": ["south"]}})
		var wharf_rows := WorldRows.new()
		wharf_rows.fill({"head": {}, "defaults": {}, "tables": {"rooms": {
			"index": {"30": 0}, "starts": PackedInt64Array([0, wharf_bytes.size()]),
			"bytes": wharf_bytes, "defaults": "", "nested": {}, "packed": ""}}})
		BakedRooms.install(map, wharf_rows)
		var wharf_drop := far_ways().target(window, "30", "south", "10", "south: River below")
		check(wharf_drop.has_node("Words") and not wharf_drop.has_node("Passage") and wharf_drop.has_meta("extent"),
			"A drop from a wharf room's own water side paints no falling flight over the planks")
		wharf_drop.free()
		BakedRooms.hold(map, prev_baked)

	app.navigator.confirm_room("10")
	await settle_scene()
	app.navigator.confirm_room("50")
	await frames(2)
	var north_door: Vector3 = app.walker.doors_of("50").get("north", Vector3.INF)
	check(app.body_view.body_room == "50" and window.drawn_storey == layout.storey_of("10"), "By the level door the storey stays")
	check(on_way_in(north_door, app.walker.player_spot("50", "north")), "The figure comes in by the cellar's north door: at %s, the door %s" % [app.actor.position, north_door])
	check(app.actor.target_position.distance_to(app.walker.player_spot("50", "north")) < 0.5, "and walks on to its spot")
	await settle_scene()
	check(way_of(far_ways(), "50", "north").get("text", "") == "north: Inside the Gate" and lines_between("50", "10") == 0, "The way back says where it leads, and has no line")
	app.navigator.confirm_room("10")
	await settle_scene()
	DiscoveryPolicy.of(map).enabled = true
	DiscoveryPolicy.of(map).visit("10")
	DiscoveryPolicy.of(map).visit("30")
	check(FarWays.words(map, "10", "up", "20").is_empty(), "With Discovery mode on, a floor not entered is not named")
	check(FarWays.words(map, "10", "north", "30") == "north: A High Gallery, 2 storeys up", "and one entered is")
	DiscoveryPolicy.of(map).enabled = false
	await check_opening_off_the_middle()
	await check_kept_ways(window)

	print("Far ways smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_opening_off_the_middle() -> void:
	app.navigator.confirm_room("10")
	await settle_scene()
	var file := WayRecords.new()
	file.side_rows = {"10:south|50:north": {"faces": {
		"a": {"room": "50", "dir": "north", "far": "10", "exit": true, "window": {"at": [4.0, 8.0], "width": 2.6, "height": 3.0}},
		"b": {"room": "10", "dir": "south", "far": "50", "exit": true, "window": {"at": [-4.0, -8.0], "width": 2.6, "height": 3.0}}}}}
	var window: MapWindow = app.window
	var map: MapCatalogue = window.catalogue
	map.set_meta(WayRecords.HELD, file)
	map.set_meta(WayRecords.OURS, true)
	window.rebuild_rooms(["10", "50"])
	await settle_scene()
	var opening: Vector3 = window.in_room("50", Vector3(4.0, 0.0, -8.0))
	var door: Vector3 = app.walker.doors_of("50").get("north", Vector3.INF)
	check(absf(door.x - opening.x) < 0.1, "The walk goes through the drawn opening, not the side's middle: door %s, opening %s" % [door, opening])
	app.walker.walk_into(app.actor, "10", "50", 0.5)
	check(absf(app.actor.position.x - opening.x) < 0.1, "The figure comes in at the drawn opening: at %s, opening %s" % [app.actor.position, opening])
	var drawn: Node3D = far_ways().target(window, "50", "north", "10", "north: Inside the Gate")
	var extent: AABB = drawn.get_meta("extent")
	check(absf(extent.get_center().x - 4.0) < 0.1, "The doorway's target stands at the drawn opening: %s" % extent)
	drawn.free()
