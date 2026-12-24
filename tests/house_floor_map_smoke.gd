# tier: map
extends "res://tests/test_support.gd"

const WorldTerrain = preload("res://src/runtime/world/world_terrain.gd")
const MapSource = preload("res://tests/map_source.gd")

var app: MapExplorer
var window: MapWindow

func _initialize() -> void:
	run.call_deferred()

func go(room: String) -> void:
	app.navigator.request_room(room, true)
	await await_frames_until(func() -> bool: return window.settled(), 120.0)
	window.settle_now()
	for _frame: int in range(4):
		await process_frame

func floor_of(room: String) -> MeshInstance3D:
	var view: MapRoomView = window.views.get(room) as MapRoomView
	return null if view == null or view.ground == null else view.ground.get_node_or_null(HouseInside.FLOOR) as MeshInstance3D

func holds(rects: Array[Rect2], at: Vector2) -> bool:
	return rects.any(func(rect: Rect2) -> bool: return rect.has_point(at))

func neighbour(room: String) -> String:
	for direction: String in Grid.SIDES:
		for other: String in app.catalogue.room_table.leads(room, direction):
			if app.catalogue.layout.frame_of(other) == app.catalogue.layout.frame_of(room) and not app.catalogue.layout.house_floor(other):
				return other
	return ""

func run() -> void:
	check(HouseInside.floor_name("", "INDOORS").is_empty() and HouseInside.floor_name("planks", "FOREST") == "planks" \
		and HouseInside.floor_name("", "FOREST") == "earth", "a floor the words state wins, a hollow in a tree or a bank has earth, a house its paving")
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	window = app.window
	var layout: MapLayout = app.catalogue.layout
	var houses: Array = app.catalogue.house_floors.keys().filter(func(id: String) -> bool:
		return layout.house_floor(id) and layout.ground.surfaced(id) and BakedRooms.look_sky(app.catalogue, id) != BakedRooms.OPEN)
	check(not houses.is_empty(), "houses stand over rooms of the land")
	var terrain: WorldTerrain = window.find_child("WorldTerrain", true, false) as WorldTerrain
	if terrain == null:
		terrain = app.find_child("WorldTerrain", true, false) as WorldTerrain
	check(terrain != null, "the land stands")
	houses.sort()
	var seen: int = 0
	for house: String in houses:
		var outside: String = neighbour(house)
		if outside.is_empty() or seen == 3:
			continue
		seen += 1
		await go(house)
		var laid: MeshInstance3D = floor_of(house)
		check(laid != null and laid.is_visible_in_tree(), "%s has a floor of its own while the body is inside" % house)
		if laid != null:
			var middle: Vector3 = laid.global_transform.origin
			check(holds(HouseInside.openings(window.views), Vector2(middle.x, middle.z)), "%s: no land lies inside its walls" % house)
			check(terrain == null or not terrain.cuts_of(&"houses").is_empty(), "%s: the land is cut there" % house)
		await go(outside)
		check(floor_of(house) == null, "%s keeps the land under its model seen from outside" % house)
	check(seen > 0, "a house was walked into")
	end_test(0)
