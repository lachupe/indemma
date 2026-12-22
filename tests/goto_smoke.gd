# tier: map
extends "res://tests/test_support.gd"

# `#goto ID` on the command line (2026-10-04: the user walks the FIX.48 list of rooms by id; a `#` command since FEAT.364):
# MMapper's room id goes to that room and says so ("#goto 117621: Wide Brick Alleyway (Bree)"), an id the map lacks says
# "#goto: no room 999999", the overlay's keys (`mume:<server id>`, `fp:<fingerprint>`) name rooms too, a room Discovery mode
# hides is not named, and in a live game nothing is sent to MUME: the view goes, as a spirit, and the line says so;
# the people MUME told of are drawn and listed only in the room MMapper confirms (FIX.464).
# A link attached and driving is faked, as tests/free_travel_smoke.gd fakes it.
#
#   ./run.sh --headless --script tests/goto_smoke.gd -- --map=/path/to/adra.xml

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func state(game: String, upstream: String = "connected") -> void:
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": upstream, "game": game, "echo": true}]])

## Types a line on the command line and gives back the last of the client's own lines.
func typed(text: String) -> String:
	app.session_controller.submit_typed(text)
	await settle(5)
	var info: Array = app.console.lines_of("info")
	return str(info[-1]) if not info.is_empty() else ""

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle()
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	var deadline: int = Time.get_ticks_msec() + 60000
	while app.catalogue == null and Time.get_ticks_msec() < deadline:
		await process_frame
	await settle(5)
	check(app.catalogue != null and app.catalogue.room_table.has("117621"), "the map loads, with room 117621")
	if app.catalogue == null or not app.catalogue.room_table.has("117621"):
		end_test(1)
		return

	check(app.commands.engine.handlers.has("goto"), "#goto is a client command")
	check(app.session_controller.verbs.find("mgoto 1") == null and app.session_controller.verbs.find("goto 1") == null,
		"and no bare word takes a line for it: mgoto and goto go to MUME like any line")

	# -- No character in the game: free travel --
	state("rented")
	await settle()
	check(app.navigator.free_travel(), "after a rent the explorer travels freely")
	var before: int = link.sent.size()
	var said: String = await typed("#goto 117621")
	check(app.body_view.current == "117621" and app.body_view.body_room == "117621", "#goto 117621 goes to room 117621: %s" % app.body_view.current)
	check("#goto 117621: Wide Brick Alleyway (Bree)" in said and not "view only" in said, "and says where: %s" % said)
	check(link.sent.size() == before, "nothing is sent to MUME: %s" % [link.sent.slice(before)])
	said = await typed("#goto 999999")
	check("#goto: no room 999999" in said and app.body_view.current == "117621", "an id the map lacks: %s" % said)
	said = await typed("#goto")
	check("give a room's id" in said, "#goto alone asks for an id: %s" % said)

	# The overlay's keys: mume:<server id>, and fp:<fingerprint> for a room without one.
	var other: String = ""
	for server: String in app.catalogue.room_table.servers():
		var id: String = app.catalogue.room_table.by_server(server)
		if id != "117621" and app.catalogue.mapped(id) and not MapPresentation.is_deathtrap(app.catalogue, id):
			other = id
			break
	var server: String = app.catalogue.room_table.server_of(other)
	said = await typed("#goto mume:" + server)
	check(app.body_view.current == other and ("#goto mume:%s: %s" % [server, app.catalogue.room_table.name_of(other)]) in said,
		"#goto mume:%s goes to room %s: %s" % [server, other, said])
	var keyed: String = ""
	var key: String = ""
	for id: String in app.catalogue.room_table.ids():
		if app.catalogue.room_table.server_of(id).is_empty() and app.catalogue.mapped(id) \
				and not MapPresentation.is_deathtrap(app.catalogue, id):
			key = app.catalogue.stable_key(id)
			if key.begins_with(MapCatalogue.LINEAGE_PREFIX):
				keyed = id
				break
	if keyed.is_empty():
		print("no room without a MUME id on this map: the id: form is not checked")
	else:
		said = await typed("#goto " + key)
		check(app.body_view.current == keyed and ("#goto %s: " % key) in said, "#goto %s goes to room %s: %s" % [key, keyed, said])

	# A room Discovery mode hides is not named, and not gone to.
	DiscoveryPolicy.of(app.catalogue).enabled = true
	var hidden: String = ""
	for id: String in ["117621", other]:
		if not app.catalogue.mapped(id):
			hidden = id
			break
	if hidden.is_empty():
		print("Discovery mode on, yet both rooms are mapped: the hidden room is not checked")
	else:
		var at: String = app.body_view.current
		said = await typed("#goto " + hidden)
		check("has not been discovered" in said and not app.catalogue.room_table.name_of(hidden) in said and app.body_view.current == at,
			"a room not discovered is not named nor gone to: %s" % said)
	DiscoveryPolicy.of(app.catalogue).enabled = false

	# -- In the game: the view only --
	state("playing")
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle()
	var body: String = app.body_view.body_room
	check(not app.navigator.free_travel() and app.body_view.body_confirmed, "playing, the body stands where MMapper says: %s" % body)
	link.feed([[Protocol.ROOM_CHARS_SET, [{"id": 7, "name": "the innkeeper", "type": "npc", "desc": "The innkeeper is here."}]]])
	await settle(3)
	var people: RoomList = app.hud.info.people_list
	check(app.occupants.visible and people.rows.size() == 1 and people.message.is_empty(), "the body's room: its people drawn and listed: %s" % [people.rows])
	before = link.sent.size()
	said = await typed("#goto 117621")
	check(app.body_view.current == "117621" and not app.body_view.body_confirmed, "in a game #goto takes the view there, the body as a spirit: %s" % app.body_view.current)
	# FIX.464: what MUME told is of the room MMapper confirms; a room the view alone went to observes nothing.
	check(not app.occupants.visible and people.rows.is_empty() and people.message == InfoBar.NOT_OBSERVED and app.room_chars.occupants.has(7),
		"the viewed room draws and lists nobody, and the people told are kept: %s %s" % [people.rows, people.message])
	check("#goto 117621: Wide Brick Alleyway (Bree), the view only: the character stays where MUME has it" in said,
		"and says the character stays: %s" % said)
	check(link.sent.size() == before, "nothing is sent to MUME: %s" % [link.sent.slice(before)])
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle(5)
	check(app.body_view.body_room == body and app.body_view.body_confirmed, "MMapper's next position puts the body back: %s" % app.body_view.body_room)
	check(app.occupants.visible and people.rows.size() == 1, "and its people show again, with no new word from MUME: %s" % [people.rows])

	print("goto smoke: %s" % ("FAILED" if failed else "passed"))
	end_test(1 if failed else 0)
