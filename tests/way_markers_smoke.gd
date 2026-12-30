# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var app: MapExplorer

const PLAIN: Array[String] = ["1", "2"]
const SHUT: Array[String] = ["3", "4"]
const SECRET: Array[String] = ["5", "6"]
const LYING: float = 0.12

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": str(700 + int(id)), "name": "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["INDOORS"]}, "exits": {}})

func pair(map: MapCatalogue, rooms: Array[String], x: int, door: String, hidden: bool) -> void:
	add_room(map, rooms[0], Vector3i(x, 0, 0))
	add_room(map, rooms[1], Vector3i(x, 0, -1))
	for end: Array in [[rooms[0], "down", rooms[1]], [rooms[1], "up", rooms[0]]]:
		var exit: Dictionary = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [end[2]]}
		if not door.is_empty():
			exit = {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"] if hidden else [], "door_name": door, "outgoing": [end[2]]}
		map.room_table.set_exit(end[0], end[1], exit)

func arrows(view: MapRoomView, direction: String) -> int:
	var count: int = 0
	for node: Node in view.find_children(RoomExits.WAY_ARROW + direction, "", true, false):
		count += int(node.has_meta(&"way_arrow") and (node as Node3D).is_visible_in_tree())
	return count

func shown_meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if node == null:
		return out
	for piece: Node in node.find_children("*", "MeshInstance3D", true, false):
		if (piece as MeshInstance3D).mesh != null and (piece as MeshInstance3D).is_visible_in_tree():
			out.append(piece as MeshInstance3D)
	return out

func in_view(view: MapRoomView, piece: MeshInstance3D) -> AABB:
	return view.global_transform.affine_inverse() * piece.global_transform * piece.mesh.get_aabb()

func go(id: String) -> MapRoomView:
	app.navigator.confirm_room(id, true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(8):
		await process_frame
	return app.window.views.get(id)

func one_arrow_each(view: MapRoomView, said: String) -> void:
	for direction: String in view.vertical_exits:
		check_eq(arrows(view, direction), 1, "%s: %s's way %s has one arrow" % [said, view.id, direction])

func lid_lies(view: MapRoomView, said: String) -> void:
	var leaf: MeshInstance3D = view.get_node_or_null("Hatch_down/DoorLeaf") as MeshInstance3D
	check(leaf != null, "%s: %s's way down has its lid" % [said, view.id])
	if leaf == null:
		return
	var box: AABB = in_view(view, leaf)
	for corner: Vector3 in [box.position, box.position + Vector3(box.size.x, 0.0, 0.0), box.position + Vector3(0.0, 0.0, box.size.z),
			box.position + Vector3(box.size.x, 0.0, box.size.z)]:
		var ground: float = DrawnGround.in_room(view, Vector3(corner.x, 0.0, corner.z))
		check(is_finite(ground) and absf(box.position.y - ground) <= LYING,
			"%s: %s's lid lies on the ground under its corner %s (foot %.2f, ground %.2f)" % [said, view.id, corner, box.position.y, ground])

func run() -> void:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	pair(map, PLAIN, 0, "", false)
	pair(map, SHUT, 3, "trapdoor", false)
	pair(map, SECRET, 6, "trapdoor", true)
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's ways are baked")
	DiscoveryPolicy.of(map).configure(map, {}, true)
	for id: String in map.room_table.ids():
		DiscoveryPolicy.of(map).visit(id)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, overlay, PLAIN[0])
	app.body_view.place_synced(MapMatch.CONFIRMED)

	for id: String in PLAIN + SHUT:
		var view: MapRoomView = await go(id)
		check(view != null, "%s is built" % id)
		if view != null:
			one_arrow_each(view, "Discovery on")
		if view != null and id == SHUT[0]:
			lid_lies(view, "a shut trapdoor")

	var secret: MapRoomView = await go(SECRET[0])
	check(DiscoveryPolicy.of(map).way_unknown(map, SECRET[0], "down"), "with Discovery on, the secret way down is not found yet")
	check(shown_meshes(secret.get_node_or_null("Hatch_down")).is_empty(),
		"an unfound secret way down shows nothing at its spot: no cover, patch or slab (ADR 0327): %s" % [shown_meshes(secret.get_node_or_null("Hatch_down"))])
	check_eq(arrows(secret, "down"), 0, "and no arrow")
	var descent: Node3D = secret.find_child("Descent", true, false) as Node3D
	check(descent == null or not descent.is_visible_in_tree(), "and no piece of the way")
	app.discovery.learn_discovery_secret(SECRET[0], "down", "searched")
	secret = await go(SECRET[0])
	check(secret.get_node_or_null("Hatch_down/DoorLeaf") != null, "found, its lid lies there at once")
	one_arrow_each(secret, "found")
	lid_lies(secret, "found")

	DiscoveryPolicy.of(map).configure(map, {}, false)
	app.window.rebuild_rooms(SECRET)
	var plain: MapRoomView = await go(SECRET[1])
	check(plain != null, "%s is built" % SECRET[1])
	if plain != null:
		one_arrow_each(plain, "Discovery off")
	print("Way markers smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
