# tier: fast
extends "res://tests/test_support.gd"

const PEOPLE: int = 4
const SERVERS: Dictionary[String, int] = {"1": 701, "2": 702}

var failed: bool = false
var app: MapExplorer
var link: OfflineLink
var pictures: Array[bool] = []
var current_turn: int = -1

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
	var people: Array = range(PEOPLE).map(func(index: int) -> Dictionary:
		return {"id": int(room) * 100 + index, "name": "a rugged-looking man", "type": "npc", "position": "standing"})
	people.append({"id": horse_of(room), "name": "a trained horse", "type": "npc", "position": "standing", "riding": "you"})
	return people

func horse_of(room: String) -> int:
	return int(room) * 100 + PEOPLE

func step_into(room: String, way: String) -> Array[Array]:
	return [[Protocol.CHAR_VITALS, {"mp": 80 - int(room)}], [Protocol.EVENT_MOVED, {"dir": way}],
		[Protocol.ROOM_INFO, {"id": SERVERS[room], "name": "Street " + room, "desc": "A street."}],
		[Protocol.ROOM_CHARS_SET, people_of(room)],
		[Protocol.MMAPPER_TERMINAL_OUTPUT, {"text": "Street %s, turn %d\r\n" % [room, current_turn], "source": "mud", "goAhead": false}],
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
	return ids.size() == PEOPLE + 1 and ids.all(func(id: int) -> bool: return floori(id / 100.0) == int(room))

func note_picture() -> void:
	pictures.append(link.late.waiting() and app.window.budget.draws_early and shown_in_log("turn %d" % current_turn)
		and app.hud.info.title.text == app.catalogue.room_table.name_of(app.body_view.body_room))

func shown_in_log(words: String) -> bool:
	return app.console.find_children("*", "RichTextLabel", true, false).any(func(label: RichTextLabel) -> bool:
		return label.is_visible_in_tree() and label.get_parsed_text().contains(words))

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
	var horse: EntityView = app.occupants.views[horse_of("1")]
	check(app.actor.saddle.mount == horse, "the player rides the first room's horse")
	app.early_picture.may_draw = func() -> bool: return true
	RenderingServer.frame_post_draw.connect(note_picture)
	for turn: int in 4:
		var room: String = "2" if turn % 2 == 0 else "1"
		await process_frame
		app.combat.targets.select(int("1" if room == "2" else "2") * 100, true)
		link.late.forced = 0
		pictures.clear()
		current_turn = turn
		app.timing.last_received_ms = -1
		in_a_frame(step_into(room, "east" if room == "2" else "west"))
		check(link.late.forced == 0, "step %d: nothing in the client asks for the people while MUME's text is being read" % turn)
		check(link.late.waiting(), "step %d: the people wait for the next frame" % turn)
		check(app.body_view.body_room == room and app.body_view.current == room, "step %d: the room card and the map name the new room with the text" % turn)
		check(link.late.has(LateWork.STEP) and app.ground_cover.body_room != room, "step %d: the world has done nothing with the step yet" % turn)
		await process_frame
		check(RoomOccupants.mover(app.actor).moving(), "step %d: the player walks in the frame of the text" % turn)
		check(not pictures.is_empty() and pictures[0], "step %d: a picture with the text comes before the people and the world" % turn)
		check(drawn_in(room), "step %d: room %s's people stand when the frame ends" % [turn, room])
		check(not link.late.waiting() and app.ground_cover.body_room == room, "step %d: nothing is left waiting when the frame ends: ground at %s" % [turn, app.ground_cover.body_room])
		check(app.hud.minimap.body == room, "step %d: the minimap stands at the new room: %s" % [turn, app.hud.minimap.body])
		check(app.window.current == room, "step %d: the rooms are built round the new one: %s" % [turn, app.window.current])
		check(app.occupants.views.get(horse_of(room)) == horse and app.actor.saddle.mount == horse,
			"step %d: the horse comes along under the player, with somebody picked in the room left" % turn)
	await process_frame
	link.late.forced = 0
	pictures.clear()
	current_turn = 4
	in_a_frame(step_into("2", "east") + step_into("1", "west"))
	check(link.late.forced == 0 and app.body_view.body_room == "1", "two steps read together: the last room is named with the text")
	await process_frame
	check(not pictures.is_empty() and pictures[0], "two steps read together: the text is drawn before either is walked")
	check(drawn_in("1") and not link.late.waiting() and app.occupants.views.get(horse_of("1")) == horse and app.actor.saddle.mount == horse,
		"two steps read together: the last room's people stand, the horse under the player")
	var passed: Array[Array] = step_into("2", "east")
	passed[-1] = [Protocol.MMAPPER_ROOM_CONTENTS, {"serverId": SERVERS["2"], "seen": true, "entered": true, "objects": [
		{"index": 0, "line": "A long sword lies here.", "name": "a long sword", "count": 1, "container": false, "keyword": "sword"}]}]
	await process_frame
	in_a_frame(passed + step_into("1", "west").slice(0, -1))
	await process_frame
	check(app.body_view.body_room == "1" and app.room_objects.objects.is_empty(),
		"the things of a room passed through are not laid in the next: %s" % str(app.room_objects.objects))
	in_a_frame(passed)
	await process_frame
	check(app.room_objects.objects.size() == 1, "and those of the room entered are: %s" % str(app.room_objects.objects))
	RenderingServer.frame_post_draw.disconnect(note_picture)
	print("late step smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)
