# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const PLACES: Array[String] = ["123242", "123232", "123241"]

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
				if across.is_empty():
					continue
				drawn += 1
				check(not own.is_empty(), "the door %s of room %s is found: room %s draws it" % [direction, id, other.id])
				for part: MeshInstance3D in across:
					check(own.has(part), "room %s %s shows the same door part %s as room %s %s" % [id, direction, part.name, other.id, back])
	check(drawn > 0, "one of the places has a door that is drawn")
	end_test()
