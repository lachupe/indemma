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
	var sides := 0
	for gate: Dictionary in town_gates():
		var faces := TypedRead.dict(gate, "faces")
		var hinge := TypedRead.text(TypedRead.dict(faces, WayObject.hinge_of(gate)), "room")
		for f: String in faces:
			var face := TypedRead.dict(faces, f)
			var room := TypedRead.text(face, "room")
			if room == hinge or WayObject.leafless(gate, f) or WayObject.covered(gate, f):
				continue
			await stand_knowing(room, hinge, TypedRead.text(face, "dir"))
			sides += 1
	check(sides >= 2, "both gates of Bree have a side whose leaves hang in the room beyond: %d" % sides)
	if not failed:
		print("PASS: a town gate stands shut and opens where the room beyond it is not known yet, and hangs once when it is")
	end_test(1 if failed else 0)

func town_gates() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row_in: Variant in WayRecords.sides(app.catalogue).values():
		var row := TypedRead.dict_of(row_in)
		if TypedRead.text(row, "drawer") == WayObject.DRAWER and WayRecords.shuts(row) and not TypedRead.dict(TypedRead.dict(row, "leaf"), "hung").is_empty():
			out.append(row)
	return out

func stand_knowing(room: String, beyond: String, direction: String) -> void:
	var policy := DiscoveryPolicy.of(app.catalogue)
	policy.configure(app.catalogue, {}, true)
	policy.visit(room)
	app.navigator.request_room(room, true)
	window.reload_visuals(true)
	window.settle_now()
	if not await await_window(window, window.settled):
		return
	await process_frame
	var said := "%s to the %s, %s not known" % [room, direction, beyond]
	check(not app.catalogue.drawn(beyond), "%s is not known" % beyond)
	var shut := leaves(room, beyond, direction)
	check(shut.size() == 2, "the gate of %s: two leaves stand, not %d" % [said, shut.size()])
	var closed: Array[Transform3D] = []
	for leaf: MeshInstance3D in shut:
		closed.append(leaf.global_transform)
	for way: WayObject in ways(room, direction):
		way.held_open = true
		way.refresh()
	await create_timer(Door.SWING_SECONDS * 2.0).timeout
	var open := leaves(room, beyond, direction)
	check(open.size() == 2 and closed.size() == 2 and not open[0].global_transform.is_equal_approx(closed[0]),
			"the gate of %s swings open" % said)
	for way: WayObject in ways(room, direction):
		way.held_open = false
		way.refresh()
	await create_timer(Door.SWING_SECONDS * 2.0).timeout
	policy.visit(beyond)
	var learnt: Array[String] = [beyond]
	app.discovery.refresh_discovery(false, learnt)
	window.settle_now()
	if not await await_window(window, window.settled):
		return
	await process_frame
	var hung := leaves(room, beyond, direction)
	check(hung.size() == 2, "the gate of %s: once %s is known two leaves hang, not %d" % [room, beyond, hung.size()])

func ways(room: String, direction: String) -> Array[WayObject]:
	var out: Array[WayObject] = []
	var view := window.view_of(room)
	if view != null:
		for way: WayObject in WayObject.of_view(view):
			if way.direction() == direction:
				out.append(way)
	return out

func leaves(room: String, beyond: String, direction: String) -> Array[MeshInstance3D]:
	var found: Array[WayObject] = ways(room, direction)
	found.append_array(ways(beyond, Grid.SIDES[(Grid.SIDES.find(direction) + 2) % 4]))
	var out: Array[MeshInstance3D] = []
	for way: WayObject in found:
		if way.is_visible_in_tree():
			for leaf: MeshInstance3D in WayObject.hung_leaves(way):
				if leaf.is_visible_in_tree():
					out.append(leaf)
	return out
