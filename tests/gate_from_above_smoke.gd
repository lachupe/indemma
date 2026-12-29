# tier: map own
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

var app: MapExplorer
var window: MapWindow
var failed: bool = false

func run() -> void:
	var path := real_map_path()
	if path.is_empty():
		return
	InstanceSurround.threaded = false
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "load the map"):
		return
	window = app.window
	var gates := 0
	for gate: Array in lifted_gates():
		for above: String in rooms_over(str(gate[0])):
			await stand_over(above, str(gate[0]), Grid.SIDES[int(gate[1])])
			gates += 1
	check(gates > 0, "a room stands over a gate that lifts")
	end_test(1 if failed else 0)

func lifted_gates() -> Array[Array]:
	var found: Array[Array] = []
	var models := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.PATH)), "gate_models")
	for key: String in models:
		var frame := TypedRead.text(TypedRead.dict(models, key), "lift_frame")
		for face: Array in SidePieces.sides_of(key):
			if not frame.is_empty() and str(app.layout.frame_of(str(face[0]))) == frame:
				found.append([str(face[0]), int(face[1])])
	return found

func rooms_over(id: String) -> PackedStringArray:
	var frame := app.layout.frame_of(id)
	return PackedStringArray(app.layout.taken_by(app.layout.rect_of(id), frame, app.layout.storey_of(id) + 1))

func stand_over(above: String, below: String, direction: String) -> void:
	app.navigator.request_room(above, true)
	window.settle_now()
	if not await await_window(window, window.settled):
		return
	await process_frame
	window.fade_walls(app.rig.camera, app.rig.focus)
	var view := window.view_of(below)
	check(view != null and view.is_visible_in_tree(), "%s is drawn under %s" % [below, above])
	if view == null:
		return
	var iron := 0
	for way: WayObject in WayObject.of_view(view):
		print("gate_from_above way ", way.direction(), " shown=", way.is_visible_in_tree(), " metas=", way.get_meta_list())
		if way.direction() != direction:
			continue
		for piece: Node in way.find_children("*", "MeshInstance3D", true, false):
			var mesh := piece as MeshInstance3D
			var door := Door.of(mesh)
			print("gate_from_above piece ", way.get_path_to(piece), " shown=", mesh.is_visible_in_tree(), " at=", mesh.global_position, " box=", mesh.get_aabb(),
				" door=", [door.angle, door.open_angle, door.open] if door != null else [])
			if mesh.is_visible_in_tree():
				iron += 1
	check(iron > 0, "the gate of %s to the %s is seen from %s" % [below, direction, above])
