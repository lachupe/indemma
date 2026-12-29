extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const Probe = preload("res://tools/figures_ground_probe.gd")
const PLAYERS: Array[int] = [61, 62]
const FOLLOWER: int = 63

var failed: bool = false
var app: Node3D

func boot(map_path: String) -> bool:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return false
	app.occupants.party = func() -> Dictionary: return {"players": PLAYERS, "followers": [FOLLOWER]}
	return true

func deck_of(id: String) -> Node3D:
	var view: MapRoomView = app.window.view_of(id)
	if view == null:
		return null
	for kind: String in ["bridge", "drawbridge"]:
		var holder: Node = view.get_node_or_null("Props/" + kind)
		if holder == null:
			continue
		for child: Node in holder.get_children():
			if child is RoomObjectView:
				return child as Node3D
		return holder as Node3D
	return null
