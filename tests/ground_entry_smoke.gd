# tier: fast
extends "res://tests/test_support.gd"

const PEOPLE: int = 9
const SERVERS: Dictionary[String, int] = {"1": 701, "2": 702, "3": 703}

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func room_of(room: String) -> Array:
	return [Protocol.ROOM_INFO, {"id": SERVERS[room], "name": "Street " + room}]

func position_of(room: String) -> Array:
	return [Protocol.MMAPPER_MAP_POSITION, {"serverId": SERVERS[room]}]

func entering(room: String) -> Array:
	return [room_of(room), people(room), position_of(room)]

func heap_among() -> void:
	var pile: Node3D = app.objects_view.pile
	pile.position = Vector3(app.occupants.anchor.x, pile.position.y, app.occupants.anchor.z)

func people(room: String) -> Array:
	var set_list: Array = []
	for index: int in range(PEOPLE):
		set_list.append({"id": int(room) * 100 + index, "name": "a rugged-looking man", "type": "npc", "position": "standing"})
	return [Protocol.ROOM_CHARS_SET, set_list]

func listing(room: String, things: bool) -> Array:
	var objects: Array = [{"index": 0, "line": "A large torch lies here among the dust.", "name": "a torch", "count": 1,
		"container": false, "keyword": null, "target": "torch", "state": {}}] if things else []
	return [Protocol.MMAPPER_ROOM_CONTENTS, {"serverId": SERVERS[room], "seen": true, "entered": true, "objects": objects}]

func drop() -> Array:
	return [Protocol.MMAPPER_CHAR_ITEM, {"action": "drop", "item": "a torch", "text": "You drop a torch."}]

func places() -> Dictionary:
	var found: Dictionary = {}
	for id: int in app.occupants.views:
		found[id] = (app.occupants.views[id] as EntityView).position
	return found

func walking() -> int:
	var count: int = 0
	for view: EntityView in app.occupants.views.values():
		if view.moving():
			count += 1
	return count

func shifted(before: Dictionary) -> int:
	var count: int = 0
	var after: Dictionary = places()
	for id: int in before:
		if (after[id] as Vector3).distance_to(before[id]) > 0.05:
			count += 1
	return count

func run() -> void:
	root.size = Vector2i(1280, 800)
	var map := MapCatalogue.new()
	for room: String in SERVERS:
		var exits: Dictionary = {}
		if room != "3":
			exits["east"] = {"flags": ["EXIT"], "outgoing": [str(int(room) + 1)]}
		if room != "1":
			exits["west"] = {"flags": ["EXIT"], "outgoing": [str(int(room) - 1)]}
		map.index_room({"room_id": room, "server_id": str(SERVERS[room]), "name": "Street " + room,
			"map_position_enu": [int(room) - 1, 0, 0],
			"fields": {"terrain": ["CITY"], "mobflag": [], "description": ["A street."]}, "exits": exits})
	var overlay := MapOverlay.new()
	bake_made_up(map, overlay)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle(3)
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, app.overlay, "1")
	app.navigator.confirm_room("1", true)
	await settle(3)
	link.feed(entering("1") + [listing("1", false)])
	await settle(2)

	link.feed(entering("2"))
	check(app.occupants.views.size() == PEOPLE, "the people are drawn: %d" % app.occupants.views.size())
	heap_among()
	var bare: Dictionary = places()
	var player_at: Vector3 = app.actor.position
	var player_walked: bool = app.actor.moving()
	check(player_walked, "the player walks into the next room")
	link.feed([listing("2", true)])
	check(walking() == 0, "nobody walks when the first listing of the room arrives: %d do" % walking())
	check(shifted(bare) > 0, "and they are put off the heap's place at once")
	check(app.actor.position == player_at and app.actor.moving() == player_walked, "the player's own walk goes on")

	var stood: Dictionary = places()
	link.feed([listing("2", true)])
	check(walking() == 0 and shifted(stood) == 0, "a look that repeats the listing moves nobody")

	link.feed([room_of("1"), position_of("1")])
	heap_among()
	link.feed([listing("1", true), people("1")])
	check(walking() == 0, "contents ahead of the people's list: nobody walks, %d do" % walking())

	link.feed(entering("2"))
	heap_among()
	link.feed([listing("2", true)])
	check(walking() == 0, "the same room entered again: nobody walks, %d do" % walking())

	link.feed(entering("3") + [listing("3", false)])
	check(walking() == 0, "an empty room: nobody walks")
	heap_among()
	link.feed([drop()])
	check(walking() > 0, "a thing dropped later makes people step aside")

	link.feed(entering("2") + [listing("2", false)])
	heap_among()
	link.feed([listing("2", true)])
	check(walking() > 0, "a thing a later look shows makes them step aside")

	link.feed(entering("1"))
	heap_among()
	link.feed([drop()])
	check(walking() > 0, "with no listing for the room, a drop still makes them step aside")

	link.feed(entering("2") + [listing("2", true)] + entering("3") + [listing("3", false)]
		+ entering("2") + [listing("2", true)] + entering("1"))
	heap_among()
	var flown: Dictionary = places()
	link.feed([listing("1", true)])
	check(walking() == 0 and shifted(flown) > 0, "after a run through rooms the last one's people are placed at once: %d walk" % walking())

	app.queue_free()
	await settle(2)
	print("ground_entry_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
