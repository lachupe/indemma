extends "res://tools/lib/tool_base.gd"

const VISITS := [
	["117093", "117690", "north"], ["117690", "117690", "south"], ["117093", "117690", "north"],
	["117078", "117079", "north"], ["117079", "117079", "south"], ["117078", "117079", "north"],
	["117081", "117613", "north"], ["117613", "117613", "north"], ["117614", "117613", "south"],
	["117081", "117613", "north"],
	["117710", "119462", "east"], ["119462", "119462", "west"], ["117710", "119462", "east"],
]

var app: MapExplorer
var previous: Dictionary[String, Array] = {}

func run() -> void:
	var path := real_map_path()
	if path.is_empty():
		return
	app = _World.open_world(self, "bree_houses_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.initial_reference = "local:" + str(VISITS[0][0])
	app.startup_watch.begin_load(path, _World.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 240.0, "map"):
		return
	check_plans()
	for stop: Array in VISITS:
		var room: String = stop[0]
		app.navigator.request_room(room, true)
		for frame: int in 4:
			await process_frame
		if not await await_until(func() -> bool: return app.window.current == room and app.window.drawn_whole(), 60.0, room):
			return
		visit(room, stop[1], stop[2])
	print("Bree visits ", VISITS.size(), ", checks ", checks_run, ", failures ", _failures.size())
	app.queue_free()
	await process_frame
	end_test()

func check_plans() -> void:
	var index := app.window.buildings
	var layout := index.catalogue.layout
	var plans := HouseKitCrown.wall_plans()
	var finishes := HouseKitCrown.wall_finishes()
	var owners: Dictionary[String, String] = {}
	for anchor: String in plans:
		var plan: Dictionary = plans[anchor]
		var members: Array = plan["rooms"]
		for room: String in members:
			var key := index.key_of(room)
			var level := RectIndex.authored_cell(layout, room).z
			var cluster := index.building(key)
			var part := BuildingIndex.on_level(cluster, level, level, layout) if not cluster.is_empty() else {}
			var rooms := TypedRead.arr(part, "rooms")
			check(not owners.has(room) and finishes.has(room), "%s duplicate or unfinished room %s" % [anchor, room])
			owners[room] = anchor
			check(TypedRead.text(part, "anchor") == anchor and rooms.size() == members.size() and rooms.has(room),
				"%s room %s on level %d has roof %s over %s" % [anchor, room, level, key, rooms])
	check(owners.size() == finishes.size() and not owners.is_empty(), "Each finish needs an occupied plot")
	for room: String in ["117614", "117627", "117717"]:
		check(index.key_of(room).is_empty(), room + " outdoor plot covered by a roof")
	print("Bree plans ", plans.size(), ", rooms ", owners.size())

func visit(room: String, house: String, direction: String) -> void:
	var view := app.window.view_of(room)
	var home := app.window.view_of(house)
	var key := app.window.buildings.key_of(house)
	var roof: MapRoof = app.window.roofing.roofs.get(key)
	var label := "%s %s:%s" % [house, room, direction]
	check(view != null and home != null and roof != null, label + " expected both rooms and roof")
	if view == null or home == null or roof == null:
		return
	var camera := root.get_camera_3d()
	camera.global_position = view.global_position + Vector3(0, 20, 30)
	camera.look_at(view.global_position)
	app.window.roofing.update_roofs(camera, view.global_position)
	check(roof.visible == (room != house), label + " incorrect cutaway")
	var state := [roof.visible, roof.faded, roof.base]
	var count := 0
	for way: WayObject in WayObject.of_view(view):
		if not str(way.name).ends_with("_" + direction):
			continue
		count += 1
		state.append(way.shown)
		var face: Dictionary = way.row["faces"][way.face]
		var far := app.window.view_of(str(face["far"]))
		var mates := 0
		if far != null:
			for peer: WayObject in WayObject.of_view(far):
				if peer.row["key"] != way.row["key"]:
					continue
				mates += 1
				var delta := peer.global_position - way.global_position
				check(delta.length() < 0.03, label + " opposite threshold offset " + str(delta))
				var leaves := int(way.shown == WayObject.LEAF) + int(peer.shown == WayObject.LEAF)
				check(leaves <= 1 and (WayRecords.shuts(way.row) or leaves == 0), label + " unexpected leaves " + str(leaves))
				if house == "119462":
					check(leaves == 1, label + " missing hillside door")
		check(mates == 1, label + " expected one opposite face, found " + str(mates))
	check(count == 1, label + " expected one way, found " + str(count))
	if house == "119462":
		for mesh: Node in roof.find_children("*", "MeshInstance3D", true, false):
			check(not mesh.has_meta(HouseDoor.LEAF), label + " duplicate model door")
	elif house in ["117079", "117613"]:
		check_header(roof, home, label)
	if previous.has(room):
		check(previous[room] == state, label + " changed on return from " + str(previous[room]) + " to " + str(state))
	previous[room] = state
	print(label, " ", state)

func check_header(roof: MapRoof, home: MapRoomView, label: String) -> void:
	var foot := roof.wall_top(home, Grid.SIDES.find("south"))
	if is_equal_approx(foot, roof.base):
		return
	var contact := false
	if roof.bearing != null:
		var points: PackedVector3Array = roof.bearing.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var head := false
		for point: Vector3 in points:
			if point.z <= Grid.SIZE * 0.5 - 0.5 or absf(point.x) > Grid.SIZE * 0.5:
				continue
			contact = contact or is_equal_approx(point.y, foot)
			head = head or is_equal_approx(point.y, roof.base)
		contact = contact and head
	check(contact, label + " south header missing between %.3f and %.3f" % [foot, roof.base])
