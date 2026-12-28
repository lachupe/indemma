# tier: fast
extends "res://tests/test_support.gd"

const SmallWorld = preload("res://tests/small_world.gd")
const ContainerView = preload("res://src/runtime/features/container_view.gd")

const BURNING: String = "A small campfire burns here, its low flames giving off only a little light."
const UNLIT: String = "A small campfire is here, ready to be lit."
const EMBERS: String = "A small campfire burns here, its embers barely giving off any light."

var app: Node3D
var link := OfflineLink.new()
var view: Node3D
var room: String = "8"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle()
	if not await SmallWorld.load_into(self, app):
		return
	for feature: Node in app.features:
		if feature.get_script() == ContainerView:
			view = feature
	check(view != null, "the container view joined the explorer")
	if view == null:
		end_test(1)
		return
	app.body_view.confirm_body(true)
	app.navigator.confirm_room(room, true)
	app.session_controller.update_body_look()
	for i: int in range(200):
		await process_frame
		if app.window.views.has(room) and (app.window.views[room].has_node("Props") or i > 60):
			break
	await settle()

	await listed_checks()
	await made_checks()
	end_test(0)

func listed_checks() -> void:
	await feed([fire(BURNING)])
	check(fires() == 1 and flames() == 1, "a listed campfire that burns stands in the room with its flame: %d, %d" % [fires(), flames()])
	check(lamps() == 1, "and lights it")
	await feed([])
	check(fires() == 0, "and is gone when the room no longer lists it")
	for line: String in [UNLIT, EMBERS]:
		await feed([fire(line)])
		check(fires() == 1 and flames() == 0, "a campfire that does not burn stands without a flame: " + line)
	await feed([])

func made_checks() -> void:
	await feed([])
	await feed([fire(BURNING)], false)
	check(fires() == 1 and flames() == 1, "a campfire made while the body stands here burns as soon as it is listed")
	await feed([fire(BURNING)], false)
	check(fires() == 1, "one fire, however often it is listed")
	await feed([], false)
	check(fires() == 0, "and is gone when it leaves the listing")
	await feed([fire(UNLIT)])
	await feed([fire(BURNING)], false)
	check(fires() == 1 and flames() == 1, "a laid campfire that is set on fire burns, and is still one")
	await feed([fire(EMBERS)], false)
	check(fires() == 1 and flames() == 0, "a campfire covered while the body stands here loses its flame")

func fire(line: String) -> Dictionary:
	return {"index": 0, "line": line, "name": "campfire", "count": 1, "container": false, "keyword": "campfire",
		"target": "campfire", "state": {}}

func feed(objects: Array, entered: bool = true) -> void:
	var payload: Dictionary = {"seen": true, "entered": entered, "objects": objects}
	var server: String = app.catalogue.room_table.server_of(room)
	if server.is_valid_int():
		payload["serverId"] = int(server)
	link.receive("MMapper.Room.Contents " + JSON.stringify(payload))
	await settle()

func drawn() -> Array[Node3D]:
	var found: Array[Node3D] = []
	for record: Dictionary in view.shown:
		var node: Node3D = record["node"]
		if node.name.begins_with("Campfire"):
			found.append(node)
	return found

func fires() -> int:
	return drawn().size()

func flames() -> int:
	var total: int = 0
	for node: Node3D in drawn():
		total += node.find_children("*", "FireView", true, false).size()
	return total

func lamps() -> int:
	var total: int = 0
	for node: Node3D in drawn():
		total += node.find_children("*", "OmniLight3D", true, false).size()
	return total
