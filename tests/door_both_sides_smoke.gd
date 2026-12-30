# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const PLACES: Array[String] = ["123242", "123232", "123241", "10341"]

var app: MapExplorer

func _initialize() -> void: call_deferred("run")

func door_sides(map: MapCatalogue, id: String) -> PackedStringArray:
	var found := PackedStringArray()
	for direction: String in Grid.SIDES:
		var exit: Dictionary = map.room_table.exit_of(id, direction)
		if "DOOR" in (exit.get("flags", []) as Array):
			found.append(direction)
	return found

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var map: MapCatalogue = app.catalogue
	var drawn: int = 0
	for id: String in PLACES:
		if not map.room_table.has(id):
			skip("the map has no room %s" % id)
			return
		app.navigator.confirm_room(id, true)
		if not await await_window(app.window):
			end_test(1)
			return
		var view: MapRoomView = app.window.view_of(id)
		for direction: String in door_sides(map, id):
			var side: int = Grid.SIDES.find(direction)
			var back: String = Grid.SIDES[(side + 2) % 4]
			var own: Array[MeshInstance3D] = WayLid.door_parts(view, direction)
			for other: MapRoomView in WayLid.views_across(view, side):
				var across: Array[MeshInstance3D] = WayLid.door_parts(other, back)
				if WayLid.edge_key(other, (side + 2) % 4) != WayLid.edge_key(view, side):
					for part: MeshInstance3D in own:
						check(not other.is_ancestor_of(part), "room %s %s takes no door part of room %s, whose %s side is another edge" % [id, direction, other.id, back])
					continue
				if across.is_empty():
					continue
				drawn += 1
				check(not own.is_empty(), "the door %s of room %s is found: room %s draws it" % [direction, id, other.id])
				for part: MeshInstance3D in across:
					check(own.has(part), "room %s %s shows the same door part %s as room %s %s" % [id, direction, part.name, other.id, back])
	check(drawn > 0, "one of the places has a door that is drawn")
	app.navigator.confirm_room("123242", true)
	if not await await_window(app.window):
		end_test(1)
		return
	check(not WayLid.door_parts(app.window.view_of("123242"), "north").is_empty(), "the north gate of room 123242 is found")
	if not await a_path_way_takes_the_pointer(map):
		end_test(1)
		return
	end_test()

func shown_at(id: String) -> bool:
	app.navigator.confirm_room(id, true)
	if not await await_window(app.window):
		return false
	await create_timer(1.5).timeout
	await process_frame
	return true

func without_lid(id: String, direction: String) -> MapRoomView:
	var view: MapRoomView = app.window.view_of(id)
	view.built_facts.way_lids[direction] = {"leaf": "none"}
	var leaf: Node = view.get_node_or_null("Hatch_%s/DoorLeaf" % direction)
	if leaf != null:
		leaf.free()
	return view

func listed(direction: String) -> bool:
	return app.contexts.ui.hud.doors.doors().any(func(one: Dictionary) -> bool: return str(one["dir"]) == direction)

func a_path_way_takes_the_pointer(map: MapCatalogue) -> bool:
	var ends: Array = [["108250", "up"], ["108251", "down"]]
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	var fog: bool = policy.enabled
	policy.enabled = true
	for end: Array in ends:
		policy.visit(end[0])
	for end: Array in ends:
		if not await shown_at(end[0]):
			return false
		var view: MapRoomView = without_lid(end[0], end[1])
		var camera: Camera3D = view.get_viewport().get_camera_3d()
		check(policy.way_unknown(map, end[0], end[1]), "%s %s is hidden and not found" % end)
		check(WayLid.door_parts(view, end[1]).is_empty(), "%s %s, not found, has nothing to point at" % end)
		var size: Vector2 = view.get_viewport().get_visible_rect().size
		var taken: int = 0
		for x: int in range(0, int(size.x), 32):
			for y: int in range(0, int(size.y), 32):
				taken += int(str(app.commands.door_at(Vector2(x, y), camera).get("dir", "")) == end[1])
		check_eq(taken, 0, "%s %s, not found, takes no click anywhere" % end)
	for end: Array in ends:
		app.discovery.learn_discovery_secret(end[0], end[1], "searched")
	for end: Array in ends:
		if not await shown_at(end[0]):
			return false
		var view: MapRoomView = without_lid(end[0], end[1])
		var camera: Camera3D = view.get_viewport().get_camera_3d()
		var parts: Array[MeshInstance3D] = WayLid.door_parts(view, end[1])
		check(listed(end[1]) and not WayLid.door_open(view, end[1]), "%s %s, found, is a closed door" % end)
		check(not parts.is_empty(), "%s %s: the drawn path is the door's target" % end)
		if parts.is_empty():
			continue
		var point: Vector2 = app.commands.box_on_screen(parts[0], camera).get_center()
		check_eq(str(app.commands.door_at(point, camera).get("dir", "")), end[1], "%s %s: a click on the path takes the door" % end)
		var lit: Array[MeshInstance3D] = WorldHover.collect_meshes(app.contexts, null, null, "door", {"dir": end[1]}, point)
		check(lit.has(parts[0]) and parts[0].is_visible_in_tree(), "%s %s: hover lights the drawn path" % end)
		var said: String = WorldHover.describe(app.contexts, app.contexts.ui.hud, null, "door", {"dir": end[1], "door": "path"})
		check("path" in said and "closed" in said, "%s %s: hover names the door and its state: %s" % (end + [said]))
	policy.enabled = fog
	return true
