# tier: fast
extends "res://tests/test_support.gd"

#   ./run.sh --headless --script tests/way_out_labels_smoke.gd

const SpaceFixture = preload("res://tests/space_fixture.gd")

const HOLDER: String = "ExitWayOut_"

var failed: bool = false
var app: MapExplorer
var map: MapCatalogue

func _initialize() -> void: call_deferred("run")

func add_room(id: String, name: String, cell: Vector3i, exits: Dictionary, secret: Array[String] = []) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		var hidden: bool = direction in secret
		built[direction] = {"flags": ["EXIT", "DOOR"] if hidden else ["EXIT"], "door_flags": ["HIDDEN"] if hidden else [],
			"door_name": "crack" if hidden else "", "outgoing": [str(exits[direction])], "fields": {}}
	map.index_room({"room_id": id, "server_id": str(700 + int(id)), "name": name,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["INDOORS"]}, "exits": built})

func made_up_overlay() -> MapOverlay:
	add_room("1", "A Hidden Trail", Vector3i(0, 0, 0), {"east": "60"})
	add_room("60", "Deep Hall", Vector3i(1, 0, 0), {"west": "1", "east": "61", "up": "5"})
	add_room("61", "Far Hall", Vector3i(2, 0, 0), {"west": "60", "east": "3", "north": "4", "down": "70"}, ["north"])
	add_room("70", "The Pit", Vector3i(2, 0, -1), {"up": "61"})
	add_room("3", "The Far Field", Vector3i(3, 0, 0), {"west": "61"})
	add_room("4", "The Back Lane", Vector3i(2, 1, 0), {"south": "61"}, ["south"])
	add_room("5", "An Open Hill", Vector3i(1, 0, 1), {"down": "60"})
	var path: String = "user://way-out-labels-%d.json" % OS.get_process_id()
	check(AtomicFile.write_text(path, OverlayIO.layout(SpaceFixture.file({
		"cave:test": {"rooms": ["60", "61"], "front": "1 east", "origin": "hand", "display": "instance"},
		"pit:test": {"rooms": ["70"], "front": "61 down", "origin": "hand", "display": "instance"}}))) == OK, "the overlay is written")
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, OverlayMerge.stack(path), map), "the overlay loads: " + overlay.error)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	return overlay

func go(id: String) -> MapRoomView:
	app.navigator.confirm_room(id, true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(8):
		await process_frame
	return app.window.views.get(id)

func said() -> Array[String]:
	var out: Array[String] = []
	for id: String in app.window.views:
		var view: MapRoomView = app.window.views[id]
		for label: Label3D in view.exit_labels:
			if String(label.get_parent().name).begins_with(HOLDER) and label.is_visible_in_tree():
				out.append("%s %s %s" % [id, String(label.get_parent().name).trim_prefix(HOLDER), label.text])
	out.sort()
	return out

func standing(id: String, wanted: Array[String], what: String) -> void:
	await go(id)
	check_eq(said(), wanted, what)

func run() -> void:
	map = MapCatalogue.new()
	var overlay: MapOverlay = made_up_overlay()
	bake_made_up(map, overlay)
	check(map.layout.frame_of("60") != MapLayout.WORLD and map.layout.frame_of("1") == MapLayout.WORLD, "rooms 60 and 61 are an instance")
	check(map.layout.parent_of(map.layout.frame_of("70")) == map.layout.frame_of("61"), "and room 70 an instance inside it")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, overlay, "60")
	app.body_view.place_synced(MapMatch.CONFIRMED)

	var hall: Array[String] = ["60 up → An Open Hill", "60 west → A Hidden Trail"]
	var far: Array[String] = ["61 east → The Far Field", "61 north → The Back Lane"]
	var nothing: Array[String] = []
	await standing("60", hall, "Discovery off: each way out of the room stood in names what is outside, and no other room's")
	await standing("61", far, "walked on, the next room's ways out are named and the first's are gone")
	await standing("70", ["70 up → Far Hall"] as Array[String], "an instance inside another names its way out to the outer place")
	await standing("1", nothing, "a room of the world names no way out")

	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	for id: String in ["1", "60", "61", "70"]:
		policy.visit(id)
	app.window.rebuild_rooms(["60", "61", "70"])
	await standing("60", ["60 west → A Hidden Trail"] as Array[String], "Discovery on: an unvisited place outside is not named")
	await standing("61", nothing, "nor is any of the far room's")
	policy.visit("3")
	policy.visit("4")
	await standing("60", ["60 west → A Hidden Trail"] as Array[String], "back in the first room")
	await standing("61", ["61 east → The Far Field"] as Array[String], "once visited it is named, and a secret way out not yet found is not")
	check(policy.way_unknown(map, "61", "north"), "the way north is still unknown")
	policy.learn("61", "north")
	await standing("60", ["60 west → A Hidden Trail"] as Array[String], "away from it")
	await standing("61", far, "found, the secret way out is named")
	print("Way out labels smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
