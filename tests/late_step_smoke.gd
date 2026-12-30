# tier: fast
extends "res://tests/test_support.gd"

const PEOPLE: int = 4
const SERVERS: Dictionary[String, int] = {"1": 701, "2": 702}

var failed: bool = false
var app: MapExplorer
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failed = true
		push_error(message)

func street() -> MapCatalogue:
	var map := MapCatalogue.new()
	map.index_room({"room_id": "1", "server_id": "701", "name": "Street 1", "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["CITY"], "mobflag": [], "description": ["A street."]},
		"exits": {"east": {"flags": ["EXIT"], "outgoing": ["2"]}}})
	map.index_room({"room_id": "2", "server_id": "702", "name": "Street 2", "map_position_enu": [1, 0, 0],
		"fields": {"terrain": ["CITY"], "mobflag": [], "description": ["A street."]},
		"exits": {"west": {"flags": ["EXIT"], "outgoing": ["1"]}}})
	return map

func people_of(room: String) -> Array:
	return range(PEOPLE).map(func(index: int) -> Dictionary:
		return {"id": int(room) * 100 + index, "name": "a rugged-looking man", "type": "npc", "position": "standing"})

func step_into(room: String, way: String) -> Array[Array]:
	return [[Protocol.CHAR_VITALS, {"mp": 80 - int(room)}], [Protocol.EVENT_MOVED, {"dir": way}],
		[Protocol.ROOM_INFO, {"id": SERVERS[room], "name": "Street " + room, "desc": "A street."}],
		[Protocol.ROOM_CHARS_SET, people_of(room)],
		[Protocol.MMAPPER_TERMINAL_OUTPUT, {"text": "Street %s\r\n" % room, "source": "mud", "goAhead": false}],
		[Protocol.GROUP_UPDATE, {"id": 1, "mapid": int(room)}],
		[Protocol.MMAPPER_MAP_POSITION, {"serverId": SERVERS[room]}],
		[Protocol.CHAR_VITALS, {"mp": 70 - int(room)}],
		[Protocol.MMAPPER_ROOM_CONTENTS, {"serverId": SERVERS[room], "seen": true, "entered": true, "objects": []}]]

func in_a_frame(packages: Array[Array]) -> void:
	link.late.catch_up()
	link.late.hold()
	link.delivery_began.emit()
	for pair: Array in packages:
		link.receive("%s %s" % [pair[0], JSON.stringify(pair[1])])
	link.late.let_go()
	link.delivery_ended.emit()

func drawn_in(room: String) -> bool:
	var ids: Array[int] = app.occupants.views.keys()
	return ids.size() == PEOPLE and ids.all(func(id: int) -> bool: return floori(id / 100.0) == int(room))

func run() -> void:
	root.size = Vector2i(1280, 800)
	var map: MapCatalogue = street()
	var overlay := MapOverlay.new()
	bake_made_up(map, overlay)
	var scene: PackedScene = load("res://scenes/world.tscn")
	app = scene.instantiate()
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
	link.attached = true
	link.set_state("connected")
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}],
		[Protocol.CHAR_NAME, {"name": "Tester"}], [Protocol.CHAR_VITALS, {"hp": 41, "maxhp": 100, "mp": 90, "maxmp": 100}],
		[Protocol.GROUP_SET, [{"id": 1, "name": "Tester", "type": "you", "mapid": 1}]]])
	link.feed(step_into("1", "west"))
	await settle(3)
	check(drawn_in("1"), "the first room's people are drawn")
	for turn: int in 4:
		var room: String = "2" if turn % 2 == 0 else "1"
		await process_frame
		link.late.forced = 0
		in_a_frame(step_into(room, "east" if room == "2" else "west"))
		check(link.late.forced == 0, "step %d: nothing in the client asks for the people while MUME's text is being read" % turn)
		check(link.late.waiting(), "step %d: the people wait for the next frame" % turn)
		check(app.body_view.body_room == room and app.actor.moving(), "step %d: the player walks in the frame of the text" % turn)
		await process_frame
		link.late.catch_up()
		check(drawn_in(room), "step %d: the next frame draws room %s's people" % [turn, room])
	print("late step smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)
