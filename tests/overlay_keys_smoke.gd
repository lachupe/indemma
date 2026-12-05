# tier: parked
extends "res://tests/test_support.gd"

# Stable keys for the rooms MUME gave no id, and the hand's positions that no longer match
# (docs/current/map-layout.md, "The grid and the catalogue"; docs/current/editor-and-map-edits.md, "Changes that no longer match").
#
# On made-up maps: a room's fingerprint is what its definition says, byte for byte as MMapper computes
# it (its three test vectors, and the same read from an XML with entities, an exit without a <to>, one
# marked NO_EXIT and one to several rooms), and MMapper's own is taken where the export carries one.
# Rooms alike are told apart by their neighbours' descriptions, and rooms alike even so keep a key by
# the export's hash and map id. The same map exported again with its rooms numbered afresh and another
# hash keeps the keys: a hand's lines and a space written against the first, saved, are found against
# the second, and so is a profile's record of a room, moved to the room's new id, two rooms whose ids
# swapped included. Old map ids are read and written back as keys; the old key forms by content or by the map file's hash name
# nothing, loudly (FIX.915: a key is an
# identity, `mume:` else `mm:<map id>`; a key by a map file's hash names nothing, loudly; another lineage answers no mm:).
# MapOverlay.dead_positions() names each of its four reasons, a position made in a rules' space a hand's
# own stands in for is applied there instead, and repoint_frame() moves lines to another space. A user's
# "auto" for a space's display, icon and scale unsays the shipped layer's, through a save and a reload.
# tools/rekey_overlay.gd rewrites the old keys as the game's save does and leaves a file with nothing to
# rekey byte for byte. A position is placed by MUME's id alone (ADR 0169): its other keys name no room.
#
#   ./run.sh --headless --script tests/overlay_keys_smoke.gd
#   ./run.sh --headless --script tests/overlay_keys_smoke.gd -- --map=$(tools/store_paths.py map)
#
# With the map it also reports how the fingerprints of its rooms without a MUME id came out, which hand
# positions over the shipped layers and the committed fixture data/fixtures/hobbiton_hand.json (a hand's Hobbiton;
# the user's live data/world_overlay.json is never read by a test, tools/rekey_overlay.gd and tools/map_report.gd
# --overlay= report on that) no longer match and why, before and after the rules' spaces a hand's stand in for are
# re-pointed, and what the rekey tool would still change in the shipped layers and the fixture.

const GeoTool = preload("res://tools/geo_tool.gd")
const MapSource = preload("res://tests/map_source.gd")
## A hand's Hobbiton, the overlay laid over the shipped layers on the real map (the header).
const HAND: String = "res://data/fixtures/hobbiton_hand.json"

var failed: bool = false
## Files the test wrote, removed at the end.
var scratch: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

## The rooms of the made-up map, by name: [MUME id or "", room name, description, terrain, cell, exits by
## direction to room names].
const ROOMS: Dictionary = {
	"west": ["9001", "West End", "The street ends here.\n", "ROAD", Vector3i(0, 0, 0), {"east": "oak", "north": "garden"}],
	"oak": ["", "Old Oak", "An old oak stands here.\n", "ROAD", Vector3i(1, 0, 0), {"west": "west", "east": "east"}],
	"east": ["", "East End", "The street ends in a field.\n", "ROAD", Vector3i(2, 0, 0), {"west": "oak"}],
	"garden": ["", "A Garden", "Flowers grow here.\n", "FIELD", Vector3i(0, 1, 0), {"south": "west", "north": "front"}],
	"front": ["", "Front Room", "A cosy room.\n", "INDOORS", Vector3i(0, 2, 0), {"south": "garden", "east": "back"}],
	"back": ["", "Back Room", "A dusty room.\n", "INDOORS", Vector3i(1, 2, 0), {"west": "front"}],
	"twin_a": ["", "A Dark Passage", "It is dark.\n", "TUNNEL", Vector3i(5, 0, 0), {"north": "cellar_a"}],
	"cellar_a": ["", "Cellar", "It is wet here.\n", "TUNNEL", Vector3i(5, 1, 0), {"south": "twin_a"}],
	"twin_b": ["", "A Dark Passage", "It is dark.\n", "TUNNEL", Vector3i(8, 0, 0), {"north": "cellar_b"}],
	"cellar_b": ["", "Cellar", "It is dry here.\n", "TUNNEL", Vector3i(8, 1, 0), {"south": "twin_b"}],
	"maze_1": ["", "Maze", "Twisty little passages.\n", "TUNNEL", Vector3i(11, 0, 0), {"east": "maze_2", "west": "maze_3"}],
	"maze_2": ["", "Maze", "Twisty little passages.\n", "TUNNEL", Vector3i(12, 0, 0), {"east": "maze_3", "west": "maze_1"}],
	"maze_3": ["", "Maze", "Twisty little passages.\n", "TUNNEL", Vector3i(13, 0, 0), {"east": "maze_1", "west": "maze_2"}],
	"marked": ["", "A Marked Room", "MMapper wrote its fingerprint.\n", "FIELD", Vector3i(15, 0, 0), {}],
}
## The map ids of the first export.
const FIRST: Dictionary = {"west": 1, "oak": 2, "east": 3, "garden": 4, "front": 5, "back": 6, "twin_a": 7,
	"cellar_a": 8, "twin_b": 9, "cellar_b": 10, "maze_1": 11, "maze_2": 12, "maze_3": 13, "marked": 14}

## The made-up map with the rooms under the map ids `ids` gives them, read in the order of `order`, and the
## export's hash `hash`.
func make_map(ids: Dictionary, hash: String, order: Array) -> MapCatalogue:
	var map := MapCatalogue.new()
	for name: Variant in order:
		var room: Array = ROOMS[name]
		var exits: Dictionary = {}
		for direction: String in room[5]:
			exits[direction] = {"flags": ["EXIT"], "outgoing": [str(ids[room[5][direction]])], "door_name": "", "door_flags": [], "fields": {}}
		var attributes: Dictionary = {"fingerprint": "0123456789AB"} if name == "marked" else {}
		var cell: Vector3i = room[4]
		map.index_room({"room_id": str(ids[name]), "server_id": room[0], "name": room[1], "attributes": attributes,
			"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [room[3]], "description": [room[2]]}, "exits": exits})
	map.source_hash = hash
	return map

## The ids of FIRST moved by `offset`.
static func moved(offset: int) -> Dictionary:
	var ids: Dictionary = {}
	for name: String in FIRST:
		ids[name] = int(FIRST[name]) + offset
	return ids

func write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	if not path in scratch:
		scratch.append(path)

func run() -> void:
	var names: Array = ROOMS.keys()
	var first: MapCatalogue = make_map(FIRST, "a".repeat(64), names)
	var reversed: Array = names.duplicate()
	reversed.reverse()
	var second: MapCatalogue = make_map(moved(100), "b".repeat(64), reversed)
	fingerprint_checks(first, second)
	overlay_checks(first, second)
	knowledge_checks(first, second)
	dead_checks(first)
	auto_checks(first)
	rekey_checks(first)
	room_key_checks()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		real_map_checks(map_path)
	else:
		print("no --map= given: the checks on the real map were skipped")
	for path: String in scratch:
		DirAccess.remove_absolute(path)
	print("PASS: stable keys for rooms without a MUME id, old keys read and rekeyed, dead and re-pointed positions, positions by MUME's id" if not failed
		else "FAIL: overlay keys")
	end_test(1 if failed else 0)

# -- Fingerprints and keys -------------------------------------------------------------------------

## MMapper's own test vectors for the fingerprint (the MMapper side, package A5): the text hashed, and the
## fingerprint, which must come out byte for byte the same here.
func mmapper_vectors() -> void:
	var map := MapCatalogue.new()
	var room := func(id: String, name: String, terrain: String, description: Variant, exits: Dictionary) -> void:
		var built: Dictionary = {}
		for direction: String in exits:
			built[direction] = {"flags": ["EXIT"], "outgoing": exits[direction], "door_name": "", "door_flags": [], "fields": {}}
		var fields: Dictionary = {"terrain": [terrain]}
		if description is String:
			fields["description"] = [description]
		map.index_room({"room_id": id, "server_id": "", "name": name, "attributes": {}, "map_position_enu": [int(id), 0, 0],
			"fields": fields, "exits": built})
	room.call("1", "The Prancing Pony", "INDOORS",
		"The common room of the inn is warm and smoky, and a fire burns in the hearth.\nPipe-smoke hangs under the low beams.\n",
		{"north": ["2"], "south": ["3"], "east": ["4"], "up": []})
	room.call("2", "The Kitchen", "INDOORS", "", {})
	room.call("3", "Main Street", "CITY", "", {})
	room.call("4", "A Private Parlour", "INDOORS", "", {})
	room.call("5", "Nén Hithoel", "WATER", "Mist rises from the lake.\n", {})
	room.call("6", "A forest path", "FOREST", null, {})
	var pony: String = "The Prancing Pony\nThe common room of the inn is warm and smoky, and a fire burns in the hearth.\nPipe-smoke hangs under the low beams.\n\nINDOORS\nE,N,S,U\nA Private Parlour\nThe Kitchen\nMain Street\n"
	check(MapCatalogue.fingerprint_text(map.rooms, "1") == pony, "MMapper's first vector hashes the same bytes: %s" % MapCatalogue.fingerprint_text(map.rooms, "1").c_escape())
	check(map.room_fingerprint("1") == "0eb3411b99c6", "and gives 0eb3411b99c6: " + map.room_fingerprint("1"))
	check(MapCatalogue.fingerprint_text(map.rooms, "5") == "Nén Hithoel\nMist rises from the lake.\n\nWATER\n\n" and map.room_fingerprint("5") == "cdd8f56ca945",
		"MMapper's second vector, UTF-8 in the name, gives cdd8f56ca945: " + map.room_fingerprint("5"))
	check(MapCatalogue.fingerprint_text(map.rooms, "6") == "A forest path\n\nFOREST\n\n" and map.room_fingerprint("6") == "a7793e150db4",
		"MMapper's third vector, no description and no exits, gives a7793e150db4: " + map.room_fingerprint("6"))
	# The same through the XML: entities decoded, an exit marked NO_EXIT and the "unknown" direction left
	# out, an exit without a <to> counted, and an exit to several rooms naming its first <to>, the lowest
	# map id, whatever order the list is in.
	var path: String = "user://overlay-keys-vectors-%d.xml" % OS.get_process_id()
	write(path, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<map type=\"mmapper2xml\" version=\"1.0.0\">\n"
		+ "    <room id=\"5\" name=\"N&#233;n Hithoel\">\n        <terrain>WATER</terrain>\n        <coord x=\"0\" y=\"0\" z=\"0\"/>\n"
		+ "        <exit dir=\"west\">\n            <exitflag>NO_EXIT</exitflag>\n        </exit>\n"
		+ "        <exit dir=\"unknown\">\n            <to>6</to>\n        </exit>\n"
		+ "        <description>Mist rises from the lake.\n</description>\n    </room>\n"
		+ "    <room id=\"6\" name=\"A &amp; B\">\n        <terrain>FIELD</terrain>\n        <coord x=\"1\" y=\"0\" z=\"0\"/>\n"
		+ "        <exit dir=\"east\">\n            <to>9</to>\n            <to>7</to>\n        </exit>\n"
		+ "        <exit dir=\"up\"/>\n    </room>\n"
		+ "    <room id=\"7\" name=\"Seven\">\n        <coord x=\"2\" y=\"0\" z=\"0\"/>\n    </room>\n"
		+ "    <room id=\"9\" name=\"Nine\" fingerprint=\"ABCDEF012345\">\n        <coord x=\"3\" y=\"0\" z=\"0\"/>\n    </room>\n</map>\n")
	var read := MapCatalogue.new()
	check(read.load_xml(path), read.error)
	check(read.room_fingerprint("5") == "cdd8f56ca945", "Read from the XML, entities decoded and only real exits counted, it is the same: " + read.room_fingerprint("5"))
	check(MapCatalogue.fingerprint_text(read.rooms, "6") == "A & B\n\nFIELD\nE,U\nSeven\n",
		"An exit without a <to> counts, and one to several rooms names the lowest: %s" % MapCatalogue.fingerprint_text(read.rooms, "6").c_escape())
	check(read.room_fingerprint("9") == "abcdef012345" and read.fingerprints_carried == 1, "MMapper's attribute is taken, in lower case")

func fingerprint_checks(first: MapCatalogue, second: MapCatalogue) -> void:
	mmapper_vectors()
	# The definition, spelled out: name, description, terrain, the exits' initials sorted, the names of the
	# rooms they lead to in that order.
	var text: String = "Old Oak\nAn old oak stands here.\n\nROAD\nE,W\nEast End\nWest End"
	check(MapCatalogue.fingerprint_text(first.rooms, "2") == text, "The fingerprint's text is the definition's: %s" % MapCatalogue.fingerprint_text(first.rooms, "2").c_escape())
	check(first.room_fingerprint("2") == text.sha256_text().left(12), "A fingerprint is the first twelve hex of its text's SHA-256: %s" % first.room_fingerprint("2"))
	check(first.room_fingerprint("14") == "0123456789ab" and first.fingerprints_carried == 1,
		"MMapper's own fingerprint is taken where the export carries it, and counted: %s, %d" % [first.room_fingerprint("14"), first.fingerprints_carried])
	for name: String in FIRST:
		var here: String = str(FIRST[name])
		var there: String = str(int(FIRST[name]) + 100)
		check(first.room_fingerprint(here) == second.room_fingerprint(there), "A room's fingerprint is the same in another export: %s" % name)
	# Keys (FIX.915): an identity, never content and never the file. The MUME id where MUME gave one, else the map id,
	# which MMapper keeps across saves and exports of one map. The fingerprint that tells a room apart is the profile's
	# (told_fingerprint(), DiscoveryPolicy): its own where it is the room's alone, with the neighbours' descriptions for rooms
	# alike, none for rooms alike even so; never a key.
	check(OverlayKeys.stable_key(first, "1") == "mume:9001", "A room with a MUME id is keyed by it")
	check(OverlayKeys.stable_key(first, "2") == "mm:2" and first.stable_key("2") == "mm:2", "A room without one is keyed by its map id: " + OverlayKeys.stable_key(first, "2"))
	check(first.told_fingerprint("2") == first.room_fingerprint("2"), "and its own fingerprint tells it apart: " + first.told_fingerprint("2"))
	var twin_a: String = first.told_fingerprint("7")
	var twin_b: String = first.told_fingerprint("9")
	check(first.room_fingerprint("7") == first.room_fingerprint("9") and twin_a.length() == 12 and twin_b.length() == 12
		and twin_a != twin_b and twin_a != first.room_fingerprint("7") and OverlayKeys.stable_key(first, "7") == "mm:7",
		"Two rooms alike but for their neighbours' descriptions are told apart by those: %s %s" % [twin_a, twin_b])
	check(OverlayKeys.stable_key(first, "11") == "mm:11" and first.told_fingerprint("11").is_empty(),
		"Rooms alike even so are told apart by nothing, and keyed as any: " + OverlayKeys.stable_key(first, "11"))
	var census: Dictionary = first.fingerprint_census
	check(int(census.get("rooms", 0)) == 13 and int(census.get("unique", 0)) == 8 and int(census.get("extended", 0)) == 2
		and int(census.get("ambiguous", 0)) == 3 and census.get("ambiguous_rooms", []) == ["11", "12", "13"],
		"The census counts them: %s" % [census])
	# The same map with a room moved and a room's words changed (the hash of its file another): every key names its room.
	var edited: MapCatalogue = make_map(FIRST, "e".repeat(64), ROOMS.keys())
	edited.rooms["3"]["map_position_enu"] = [2, -1, 0]
	edited.rooms["2"]["fields"]["description"] = ["An old oak stands here, its bark scored.\n"]
	edited.forget_fingerprints()
	for name: String in FIRST:
		var here: String = str(FIRST[name])
		check(edited.room_of_key(OverlayKeys.stable_key(first, here), RoomKey.Source.OWN) == here or OverlayKeys.stable_key(first, here).begins_with("mume:"),
			"A room's key names it in the same map edited (a room moved, a room's words changed): %s %s" % [name, OverlayKeys.stable_key(first, here)])
	var content_key: String = "fp:" + first.room_fingerprint("2")
	check(OverlayKeys.stable_key(edited, "2") == OverlayKeys.stable_key(first, "2") and edited.room_fingerprint("2") != first.room_fingerprint("2")
		and first.room_of_key(content_key).is_empty() and first.unresolved_keys.has(content_key),
		"the words changed its fingerprint but not its key; an old key by its content names nothing anywhere, and is said: %s" % [first.unresolved_keys])
	# An export numbered afresh is another lineage: an mm: key names nothing there once the map is checked against the
	# lineage record, and that is said.
	var anchors: Dictionary = {}
	var same: MapCatalogue = make_map(FIRST, "f".repeat(64), ROOMS.keys())
	var renumbered: MapCatalogue = make_map(moved(100), "f".repeat(64), ROOMS.keys())
	for index: int in range(MapCatalogue.LINEAGE_MIN_ANCHORS):
		var cell: String = str(200 + index)
		for map: MapCatalogue in [same, renumbered]:
			map.index_room({"room_id": cell, "server_id": "77%d" % index, "name": "Anchor %d" % index, "attributes": {},
				"map_position_enu": [40 + index, 0, 0], "fields": {}, "exits": {}})
		anchors[cell] = "77%d" % index
	renumbered.rooms["200"]["server_id"] = "999"
	renumbered.rooms["201"]["server_id"] = "998"
	renumbered.rooms["202"]["server_id"] = ""
	check(same.check_lineage({"lineage": "test", "anchors": anchors}) == "same" and renumbered.check_lineage({"lineage": "test", "anchors": anchors}) == "other"
		and renumbered.room_of_key("mm:102").is_empty() and same.room_of_key("mm:2") == "2" and renumbered.warnings.size() > 0
		and first.lineage_state == "unchecked",
		"A map of another lineage answers no id: key, and says so; a map built room by room is unchecked: %s / %s" % [same.lineage_why, renumbered.lineage_why])
	# FIX.941 (ADR 0255 addendum): the key's source decides. A shipped `mm:` key (data/world/map_lineage.json's lineage)
	# binds only on a map checked to be of that lineage; on an unchecked one (a test's made-up map) and one of another
	# lineage it names nothing, said in unresolved_keys. A file of the map itself (OWN) binds its `mm:` keys there.
	check(first.room_of_key("mm:3").is_empty() and first.unresolved_keys.has("mm:3") and first.room_of_key("mm:3", RoomKey.Source.OWN) == "3"
		and renumbered.room_of_key("mm:102").is_empty() and renumbered.room_of_key("mm:102", RoomKey.Source.OWN) == "102"
		and same.room_of_key("mm:2", RoomKey.Source.SHIPPED) == "2" and same.room_of_key("mm:2", RoomKey.Source.OWN) == "2"
		and SpaceIds.bound_key("mm:3", first) == "mm:3" and SpaceIds.bound_key("mm:3", first, RoomKey.Source.OWN) == "3",
		"A shipped mm: key binds only on a map of its lineage, a map's own file's on it: %s" % [first.unresolved_keys.get("mm:3", "")])
	var shipped_layer: String = MapOverlay.DEFAULTS[MapOverlay.DEFAULTS.size() - 1]
	check(OverlayIO.key_source(shipped_layer) == RoomKey.Source.SHIPPED and OverlayIO.key_source("user://own-%d.json" % OS.get_process_id()) == RoomKey.Source.OWN,
		"A load says a layer's source by the shipped stack: %s" % shipped_layer)
	# And through a load: the shipped hand layer names Blue Mountains rooms `mm:3`, `mm:4`...; on the made-up map none of its
	# lines lands on a room of it, while the same key in the map's own file does.
	var own_file: String = "user://overlay-keys-own-%d.json" % OS.get_process_id()
	write(own_file, JSON.stringify({"schema": 2, "world": "mume", "rooms": {"mm:3": {"elevation": 1.5, "note": "the made-up map's own"}}}))
	var stacked := MapOverlay.new()
	var loaded: bool = OverlayIO.load_files(stacked, [MapOverlay.SPACES, own_file], first)
	var landed: Array = (stacked.data.get("rooms", {}) as Dictionary).keys().filter(func(key: Variant) -> bool: return first.rooms.has(str(key)))
	check(loaded and landed == ["3"] and float((stacked.data["rooms"]["3"] as Dictionary).get("elevation", 0.0)) == 1.5,
		"No shipped line lands on a made-up map's room; its own file's mm: line does: %s %s" % [landed, stacked.error])
	# The overlay's old key by a map file's hash, made here only to see it refused.
	var hashed: String = "local:" + "a".repeat(64) + ":11"
	check(first.room_of_key(hashed).is_empty() and first.unresolved_keys.has(hashed),
		"An old key by a map file's hash names nothing, and is said")
	check(not OverlaySchema.valid_room_key("fp:0123456789ab") and OverlaySchema.valid_room_key("mm:5") and OverlaySchema.valid_room_key("mume:12") and OverlaySchema.valid_room_key("12")
		and not OverlaySchema.valid_room_key("local:5") and not OverlaySchema.valid_room_key(hashed),
		"The overlay's schema takes server ids, MMapper ids and map ids as room keys, never an old form by content or by a file's hash")
	check(first.rooms_with_fingerprint(first.room_fingerprint("7")) == ["7", "9"] and first.rooms_with_fingerprint("ffffffffffff").is_empty(),
		"Rooms are found by their fingerprint")

# -- The overlay across exports ----------------------------------------------------------------------

## An overlay written with the old keys, against the first export: map ids.
func old_overlay(_first: MapCatalogue) -> String:
	return JSON.stringify({"schema": 2, "world": "mume", "terrain": {}, "regions": {}, "areas": {},
		"rooms": {
			"2": {"elevation": 1.0},
			"3": {"note": "by the old key"},
			"6": {"position": {"at": [1, 3, 0], "frame": "house:4", "was": [1, 2, 0]}},
		},
		"spaces": {
			"house:4": {"display": "portal"},
			"space:hand": {"rooms": ["8"], "anchor": {"room": "7", "side": "north", "to": "8"}, "origin": "hand", "name": "The Hand's Cellar"},
		}})

func overlay_checks(first: MapCatalogue, second: MapCatalogue) -> void:
	var old_file: String = "user://overlay-keys-old-%d.json" % OS.get_process_id()
	var saved_file: String = "user://overlay-keys-saved-%d.json" % OS.get_process_id()
	write(old_file, old_overlay(first))
	var overlay := MapOverlay.new()
	check(OverlayIO.load_files(overlay, [old_file], first), overlay.error)
	check(overlay.room_entry("2").get("elevation") == 1.0 and overlay.room_entry("3").get("note") == "by the old key"
		and SpaceSchema.place_frame(overlay.room_entry("6")) == "house:4",
		"Old keys are read: map ids: %s" % [overlay.data["rooms"].keys()])
	check(overlay.warnings.is_empty(), "and nothing is left unresolved: %s" % [overlay.warnings])
	check(OverlayIO.save_file(overlay, saved_file) == OK, "The overlay saves")
	scratch.append(saved_file)
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(saved_file))
	var rooms: Dictionary = written["rooms"]
	var oak: String = OverlayKeys.stable_key(first, "2")
	var east: String = OverlayKeys.stable_key(first, "3")
	var back: String = OverlayKeys.stable_key(first, "6")
	var garden: String = OverlayKeys.stable_key(first, "4")
	var passage: String = OverlayKeys.stable_key(first, "7")
	var cellar: String = OverlayKeys.stable_key(first, "8")
	check(rooms.keys().size() == 3 and rooms.has(oak) and rooms.has(east) and rooms.has(back),
		"and writes every room without a MUME id under its map id: %s" % [rooms.keys()])
	# Written in schema 4: a place in a space is the line's `local`, a space's anchor its `front` way and `into`.
	check(str(rooms.get(back, {}).get("local", {}).get("space", "")) == "house:" + garden and not rooms.get(back, {}).has("position"),
		"and the space a room's place names by its door room's key: %s" % [rooms.get(back)])
	var spaces: Dictionary = written["spaces"]
	var hand: Dictionary = spaces.get("space:hand", {})
	check(spaces.has("house:" + garden) and not spaces.has("house:4") and hand.get("rooms", []) == [cellar]
		and str(hand.get("front", "")) == SpaceIds.way_key(passage, "north") and str(hand.get("into", "")) == cellar
		and not hand.has("anchor"),
		"and a space's id, its rooms and its front way the same way: %s" % [spaces])
	# The same file read against the same map edited (FIX.915): a room moved, a room's words changed, its file's hash another.
	var edited: MapCatalogue = make_map(FIRST, "e".repeat(64), ROOMS.keys())
	edited.rooms["3"]["map_position_enu"] = [2, -1, 0]
	edited.rooms["2"]["fields"]["description"] = ["An old oak stands here, its bark scored.\n"]
	edited.forget_fingerprints()
	var again := MapOverlay.new()
	check(OverlayIO.load_files(again, [saved_file], edited), again.error)
	check(again.warnings.is_empty() and again.room_entry("2").get("elevation") == 1.0 and again.room_entry("3").get("note") == "by the old key"
		and SpaceSchema.place_frame(again.room_entry("6")) == "house:4",
		"A file written against the map reads against it edited, a room moved and one's words changed: %s %s" % [again.data["rooms"].keys(), again.warnings])
	var bound_hand: Dictionary = again.space_entry("space:hand")
	check(again.space_entry("house:4").get("display") == "instance" and bound_hand.get("rooms", []) == ["8"]
		and bound_hand.get("front", "") == "7 north" and bound_hand.get("into", "") == "8",
		"and so do its spaces: %s" % [again.spaces()])
	# Laid out, the rules' house at that door in the edited map carries the hand's word and position.
	var rules := SpaceRules.new(null, null)
	rules.entries = {&"house:4": {"rule": "house", "members": ["5", "6"], "front": "4 north", "into": "5",
		"name": "A House", "origin": "rule", "evidence": "made up"}}
	edited.layout.apply_spaces(again.spaces(), rules, again.room_positions())
	check(edited.layout.frame_of("6") == &"house:4" and edited.layout.cell_of("6") == Vector3i(1, 3, 0)
		and edited.layout.space(&"house:4").get("display") == "portal" and edited.layout.space_of("8") == &"space:hand"
		and edited.layout.places.stale.is_empty(),
		"and laid out, the house there takes the hand's word and position, and the hand's space its room: %s %s %s" % [
			edited.layout.frame_of("6"), edited.layout.cell_of("6"), edited.layout.places.stale])
	edited.layout.apply_spaces({})
	# The old file against an export numbered afresh: its map ids name nothing there, and are kept and said.
	var stale := MapOverlay.new()
	check(OverlayIO.load_files(stale, [old_file], second), stale.error)
	check(stale.data["rooms"].has("2") and stale.room_entry("103").is_empty() and stale.warnings.size() == 3,
		"Old map ids against another export are kept and reported, not applied to whatever has those ids: %s" % [stale.warnings])
	# A file with a room under both keys: the map id's line is the later word, and wins field by field.
	var both_file: String = "user://overlay-keys-both-%d.json" % OS.get_process_id()
	write(both_file, JSON.stringify({"schema": 2, "world": "mume", "rooms": {oak: {"elevation": 1.0, "note": "kept"}, "2": {"elevation": 2.0}},
		"spaces": {"house:" + garden: {"display": "portal", "name": "Kept"}, "house:4": {"display": "miniature"}}}))
	var both := MapOverlay.new()
	check(OverlayIO.load_files(both, [both_file], first), both.error)
	check(both.room_entry("2").get("elevation") == 2.0 and both.room_entry("2").get("note") == "kept"
		and both.space_entry("house:4").get("display") == "miniature" and both.space_entry("house:4").get("name") == "Kept",
		"A room or a space named both ways in one file is merged, the map id's line winning: %s %s" % [both.room_entry("2"), both.space_entry("house:4")])

# -- The profile's knowledge -------------------------------------------------------------------------

func knowledge_checks(first: MapCatalogue, second: MapCatalogue) -> void:
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	knowledge.record_visit(first, "2", "live", 1000)
	check(str(knowledge.room("local:2").get("fp", "")) == first.room_fingerprint("2") and DiscoveryPolicy.fingerprint(first, "2") == first.room_fingerprint("2"),
		"A room without a MUME id is recorded with the map's own fingerprint")
	check(DiscoveryPolicy.fingerprint(first, "7") == first.told_fingerprint("7"),
		"and a room alike to another with the fingerprint that tells them apart")
	# A record made before: its fingerprint hashed the name and description alone.
	knowledge.data["rooms"]["local:3"] = {"first": 500, "last": 600, "visits": 2, "src": "live", "fp": ProfileKnowledge.legacy_fingerprint(first, "3")}
	knowledge.data["exits"]["local:3"] = {"west": {"found": 550, "src": "live", "evidence": "traversed", "fp": ProfileKnowledge.legacy_fingerprint(first, "3")}}
	var counts: Dictionary = knowledge.rekey(first)
	check(int(counts["updated"]) == 1 and int(counts["moved"]) == 0 and str(knowledge.room("local:3").get("fp", "")) == first.room_fingerprint("3")
		and str(knowledge.data["exits"]["local:3"]["west"]["fp"]) == first.room_fingerprint("3"),
		"A record made with the old fingerprint is brought up to the map's own: %s" % [counts])
	counts = knowledge.rekey(second)
	check(int(counts["moved"]) == 2 and knowledge.room("local:2").is_empty() and int(knowledge.room("local:102").get("visits", 0)) == 1
		and int(knowledge.room("local:103").get("visits", 0)) == 2 and (knowledge.data["exits"] as Dictionary).has("local:103"),
		"A map that numbers the rooms afresh finds each record under the room's new id: %s %s" % [counts, knowledge.data["rooms"].keys()])
	second.discovery.configure(second, knowledge.data, true)
	check(second.mapped("102") and second.mapped("103") and not second.mapped("104"),
		"and Discovery mode shows the rooms discovered in the first export in the second")
	second.discovery.configure(second, {}, false)
	# Two rooms whose ids the export swapped.
	var swapped_ids: Dictionary = FIRST.duplicate()
	swapped_ids["oak"] = 3
	swapped_ids["east"] = 2
	var swapped: MapCatalogue = make_map(swapped_ids, "c".repeat(64), ROOMS.keys())
	var other := ProfileKnowledge.new()
	other.persist = false
	other.record_visit(first, "2", "live", 1000)
	other.record_visit(first, "3", "offline", 2000)
	counts = other.rekey(swapped)
	check(int(counts["moved"]) == 2 and str(other.room("local:3").get("src", "")) == "live" and str(other.room("local:2").get("src", "")) == "offline"
		and str(other.room("local:3").get("fp", "")) == swapped.room_fingerprint("3"),
		"Two rooms whose ids swapped keep their own records: %s" % [other.data["rooms"]])
	# A record whose room was given a MUME id by a live visit moves under that id once the map knows it.
	var aliased := ProfileKnowledge.new()
	aliased.persist = false
	aliased.record_visit(first, "4", "live", 1000, true, "9004")
	var with_id: MapCatalogue = make_map(FIRST, "d".repeat(64), ROOMS.keys())
	with_id.rooms["4"]["server_id"] = "9004"
	with_id.server_ids["9004"] = "4"
	with_id.forget_fingerprints()
	counts = aliased.rekey(with_id)
	check(int(counts["moved"]) == 1 and aliased.room("local:4").is_empty() and not aliased.room("mume:9004").is_empty()
		and not aliased.room("mume:9004").has("fp"), "A room a live visit gave a MUME id is kept under it once the map knows it: %s" % [aliased.data["rooms"]])
	# An overlay line keyed by the room's MMapper id before it had a MUME id still finds the room once it has one, and is
	# written under `mume:`.
	var fp_key: String = first.stable_key("4")
	check(fp_key == "mm:4" and with_id.room_of_key(fp_key, RoomKey.Source.OWN) == "4",
		"An mm: key names its room once the room has a MUME id: %s -> %s" % [fp_key, with_id.room_of_key(fp_key, RoomKey.Source.OWN)])
	var gained_file: String = "user://overlay-keys-gained-%d.json" % OS.get_process_id()
	write(gained_file, JSON.stringify({"schema": 2, "world": "mume", "rooms": {fp_key: {"elevation": 1.5, "note": "before the id"}}}))
	var gained := MapOverlay.new()
	check(OverlayIO.load_files(gained, [gained_file], with_id), gained.error)
	var gained_rooms: Dictionary = OverlayIO.portable(gained).get("rooms", {})
	check(gained.warnings.is_empty() and gained.room_entry("4").get("elevation") == 1.5 and gained_rooms.has("mume:9004")
		and not gained_rooms.has(fp_key), "and its line applies and is saved under the MUME id: %s %s" % [gained.warnings, gained_rooms.keys()])
	for node: Node in [knowledge, other, aliased]:
		node.free()

# -- Positions that no longer match --------------------------------------------------------------------

func dead_checks(first: MapCatalogue) -> void:
	var overlay := MapOverlay.new()
	overlay.data["spaces"] = {
		"space:hand": {"rooms": ["5", "6"], "front": "4 north", "into": "5", "origin": "hand", "name": "The Hand's House"},
		"space:gone": {"state": "rejected"},
	}
	overlay.data["rooms"] = {
		"1": {"position": {"at": [0, -2, 0], "was": [9, 9, 0]}},
		"2": {"local": {"space": "space:nowhere", "at": [1, -1, 0]}},
		"3": {"local": {"space": "space:gone", "at": [2, -1, 0]}},
		"4": {"local": {"space": "space:hand", "at": [0, 5, 0]}},
		"5": {"size": {"cells": [1, 2], "in": "local"}, "local": {"space": "house:4"}},
		"6": {"local": {"space": "house:4", "at": [1, 3, 0], "was": [1, 2, 0]}},
		"8": {"size": {"cells": [2, 1], "in": "local"}, "local": {"space": "space:nowhere"}},
	}
	var rules := SpaceRules.new(null, null)
	rules.entries = {&"house:4": {"rule": "house", "members": ["5", "6"], "front": "4 north", "into": "5",
		"name": "A House", "origin": "rule", "evidence": "made up"}}
	var layout: MapLayout = first.layout
	layout.apply_spaces(overlay.spaces(), rules, overlay.room_positions())
	check(layout.superseded.get(&"house:4", &"") == &"space:hand", "The hand's space stands in for the rules' one at the same door: %s" % [layout.superseded])
	var repointed: Array[String] = []
	for line: Dictionary in layout.repointed_positions:
		repointed.append("%s %s %s>%s" % [line["room"], line["field"], line["from"], line["to"]])
	repointed.sort()
	# In the hand's space's own frame, a miniature's (RectIndex.authored_cell(), R3).
	check(repointed == ["5 size house:4>space:hand", "6 local house:4>space:hand"] and RectIndex.authored_cell(layout, "6") == Vector3i(1, 3, 0)
		and RectIndex.authored_size(layout, "5") == Vector2i(1, 2), "and the position and size made in the rules' space are applied in the hand's: %s %s %s" % [repointed, RectIndex.authored_cell(layout, "6"), RectIndex.authored_size(layout, "5")])
	check(str(overlay.room_entry("6")["local"]["space"]) == "house:4", "while the overlay's own line is left as it was written")
	var reasons: Dictionary = {}
	for line: Dictionary in layout.places.stale:
		reasons[line["room"]] = line["reason"]
		check(line.has_all(["room", "frame", "reason", "was", "now", "in", "entry", "text"]), "A stale position says all a panel needs: %s" % [line])
	check(reasons == {"2": "frame_undefined", "3": "frame_rejected", "4": "room_not_in_frame"},
		"The layout's own report names each reason: %s" % [reasons])
	# A position whose `was` the map no longer agrees with is applied all the same, and noted (TODO 2.22).
	var noted: Array[String] = []
	for line: Dictionary in layout.places.base_moved:
		noted.append("%s %s" % [line["room"], line["reason"]])
	check(noted == ["1 moved_by_map"] and layout.cell_of("1") == Vector3i(0, -2, 0) and "still applies" in str(layout.places.base_moved[0]["text"]),
		"the hand's position whose base moved applies, noted in base_moved: %s %s" % [noted, layout.cell_of("1")])
	var dead: Array[Dictionary] = overlay.dead_positions(layout)
	var said: Array[String] = []
	for line: Dictionary in dead:
		said.append("%s %s %s" % [line["field"], line["room"], line["reason"]])
	check(said == ["local 2 frame_undefined", "local 3 frame_rejected", "local 4 room_not_in_frame", "size 8 frame_undefined"],
		"dead_positions() lists each line that no longer matches, and why: %s" % [said])
	var moved_line: Dictionary = layout.places.base_moved[0]
	check(moved_line["was"] == Vector3i(9, 9, 0) and moved_line["now"] == Vector3i(0, 0, 0) and str(moved_line["in"]).is_empty(),
		"with where the hand found the room and where the map puts it now: %s" % [moved_line])
	var notice: String = RoomPositions.dead_notice(dead)
	check(notice.begins_with("3 hand positions no longer match (1 frame_rejected, 1 frame_undefined, 1 room_not_in_frame); 1 hand size names a space the room is not in: ")
		and "2 (local)" in notice and "8 (size)" in notice and "Point each line" in notice,
		"The notice counts them, names each and says the fix: " + notice)
	check(RoomPositions.dead_notice([] as Array[Dictionary]).is_empty(), "and says nothing where nothing is dead")
	# A space renamed: its lines pointed at the new id, in memory, as a change of the edited file.
	var changed: Array[String] = OverlayKeys.repoint_frame(overlay, "space:nowhere", "space:hand")
	check(changed == ["2", "8"] and SpaceSchema.place_frame(overlay.room_entry("2")) == "space:hand"
		and SpaceSchema.size_frame(overlay.room_entry("8")) == "space:hand" and overlay.edits_room("2"),
		"repoint_frame() moves the lines made in one space to another: %s" % [changed])
	check(OverlayKeys.repoint_frame(overlay, "space:hand", "").size() == 3 and overlay.room_entry("4").get("position") == {"at": [0, 5, 0]}
		and not overlay.room_entry("4").has("local") and SpaceSchema.size_frame(overlay.room_entry("8")) == "",
		"and to the world when the new frame is none")
	layout.apply_spaces({})

# -- "auto" over a layer under ----------------------------------------------------------------------------

## A user's layer leaves a space's display, icon and scale unsaid over the shipped layer's with "auto": it
## survives a save and a reload, and the space is laid out as if the shipped line were not there.
func auto_checks(first: MapCatalogue) -> void:
	var rules := SpaceRules.new(null, null)
	# A cave, which the rules keep a space (an instance, FEAT.119): a house on its own cells would be rooms of the world.
	rules.entries = {&"house:4": {"rule": "cave", "members": ["5", "6"], "front": "4 north", "into": "5",
		"name": "A House", "origin": "rule", "evidence": "made up"}}
	var layout: MapLayout = first.layout
	# What the space is with no layer saying anything of it: what "auto" must bring back.
	layout.apply_spaces({}, rules, {})
	var plain: Dictionary = layout.space(&"house:4").duplicate()
	var shipped_file: String = "user://overlay-keys-shipped-%d.json" % OS.get_process_id()
	var user_file: String = "user://overlay-keys-user-%d.json" % OS.get_process_id()
	write(shipped_file, JSON.stringify({"schema": 2, "world": "mume", "spaces": {"house:4": {"display": "portal", "icon": "tower", "scale": 0.5}}}))
	write(user_file, JSON.stringify({"schema": 2, "world": "mume", "spaces": {"house:4": {"display": "auto", "icon": "auto", "scale": "auto"}}}))
	check(OverlaySchema.space_error({"display": "auto", "icon": "auto", "scale": "auto"}).is_empty()
		and not OverlaySchema.space_error({"state": "auto"}).is_empty() and not OverlaySchema.space_error({"footprint": "auto"}).is_empty(),
		"The schema takes \"auto\" for a space's display, icon and scale, and nowhere else")
	var shipped := MapOverlay.new()
	check(OverlayIO.load_files(shipped, [shipped_file], first, false), shipped.error)
	layout.apply_spaces(shipped.spaces(), rules, {})
	check(layout.space(&"house:4")["display"] == "portal" and layout.space(&"house:4")["display_by"] == "hand",
		"The shipped layer's display holds on its own: %s" % [layout.space(&"house:4").get("display")])
	var overlay := MapOverlay.new()
	check(OverlayIO.load_files(overlay, [shipped_file, user_file], first), overlay.error)
	var laid_out := func(which: MapOverlay) -> Dictionary:
		layout.apply_spaces(which.spaces(), rules, which.room_positions())
		return layout.space(&"house:4").duplicate()
	var alike := func(laid: Dictionary) -> bool:
		return laid.get("display") == plain.get("display") and laid.get("display_by") == plain.get("display_by") \
			and laid.get("icon") == plain.get("icon") and laid.get("icon_by") == plain.get("icon_by") \
			and is_equal_approx(float(laid.get("scale", -1.0)), float(plain.get("scale", -2.0)))
	var laid: Dictionary = laid_out.call(overlay)
	check(overlay.space_entry("house:4").get("display") == "auto" and alike.call(laid),
		"\"auto\" over the shipped display, icon and scale lays the space out as if the shipped line were not there: %s %s, %s %s, %s" % [
			laid.get("display"), laid.get("display_by"), laid.get("icon"), laid.get("icon_by"), laid.get("scale")])
	check(OverlayIO.save_file(overlay, user_file) == OK, "The user's layer saves")
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(user_file))
	var key: String = "house:" + OverlayKeys.stable_key(first, "4")
	check(OverlayIO.same(written["spaces"].get(key, {}), {"display": "auto", "icon": "auto", "scale": "auto"}),
		"and writes the three \"auto\" over the shipped values: %s" % [written["spaces"]])
	var again := MapOverlay.new()
	check(OverlayIO.load_files(again, [shipped_file, user_file], first), again.error)
	laid = laid_out.call(again)
	check(again.space_entry("house:4").get("display") == "auto" and alike.call(laid), "and so does it read back: %s" % [laid.get("display")])
	# Over a layer that says nothing of the field, "auto" says nothing and is not written.
	var bare := MapOverlay.new()
	check(OverlayIO.load_files(bare, [user_file], first), bare.error)
	check((OverlayIO.portable(bare)["spaces"] as Dictionary).is_empty(), "\"auto\" over nothing is not written: %s" % [OverlayIO.portable(bare)["spaces"]])
	layout.apply_spaces({})

# -- The rekey tool -------------------------------------------------------------------------------------

func rekey_checks(first: MapCatalogue) -> void:
	var outcome: Dictionary = GeoTool.rekey_text(old_overlay(first), first)
	var counts: Dictionary = outcome["counts"]
	check(str(outcome["error"]).is_empty() and int(counts["rooms"]) == 3 and int(counts["spaces"]) == 1 and int(counts["frames"]) == 1
		and int(counts["members"]) == 1 and int(counts["anchors"]) == 2 and int(counts["merged"]) == 0,
		"The rekey tool rewrites every old key: %s %s" % [counts, outcome["changes"]])
	# What it writes reads as the game reads the same file (a file of schema 3 or older keeps its shape; the game reads it
	# into schema 4, SpaceSchema.spaces_from_v3()).
	var old_file: String = "user://overlay-keys-tool-%d.json" % OS.get_process_id()
	write(old_file, old_overlay(first))
	var overlay := MapOverlay.new()
	check(OverlayIO.load_files(overlay, [old_file], first), overlay.error)
	var tool_file: String = "user://overlay-keys-tool-out-%d.json" % OS.get_process_id()
	write(tool_file, outcome["text"])
	scratch.append(tool_file)
	var tool_read := MapOverlay.new()
	check(OverlayIO.load_files(tool_read, [tool_file], first), tool_read.error)
	check(OverlayIO.same(OverlayIO.portable(tool_read), OverlayIO.portable(overlay)),
		"and writes what the game reads alike: %s\n%s" % [outcome["text"], OverlayIO.layout(OverlayIO.portable(overlay))])
	# A file with nothing left to rekey comes back byte for byte, and is not written.
	var again: Dictionary = GeoTool.rekey_text(outcome["text"], first)
	check((again["changes"] as Array).is_empty() and again["text"] == outcome["text"], "A file with nothing to rekey comes back byte for byte: %s" % [again["changes"]])
	var done_file: String = "user://overlay-keys-done-%d.json" % OS.get_process_id()
	write(done_file, outcome["text"])
	var modified: int = FileAccess.get_modified_time(done_file)
	var result: Dictionary = GeoTool.rekey_file(done_file, first)
	check(not bool(result["written"]) and FileAccess.get_file_as_string(done_file) == outcome["text"] and FileAccess.get_modified_time(done_file) == modified,
		"and a file with nothing to rekey is left alone")
	write(old_file, old_overlay(first))
	result = GeoTool.rekey_file(old_file, first)
	var reread := MapOverlay.new()
	check(bool(result["written"]) and FileAccess.get_file_as_string(old_file) == outcome["text"] and OverlayIO.load_files(reread, [old_file], first)
		and SpaceSchema.place_frame(reread.room_entry("6")) == "house:4", "A file rekeyed is written and reads back the same: %s" % reread.error)
	# A key the map cannot rewrite is kept and said.
	var foreign: Dictionary = GeoTool.rekey_text(JSON.stringify({"schema": 2, "world": "mume", "rooms": {"4711": {"note": "elsewhere"}, "fp:abcdefabcdef": {"note": "elsewhere"}}}), first)
	check((foreign["changes"] as Array).is_empty() and (foreign["kept"] as Array).size() == 2, "Keys this map lacks are kept and said: %s" % [foreign["kept"]])

# -- RoomKey, and the fixture the three languages share (ARCH.12) --------------------------------------------------

## The fixture tests/fixtures/room_keys.json read into a catalogue the way the XML loader makes one (an exit has the EXIT flag
## unless the export marks it NO_EXIT), its rooms' own fingerprints and keys held to the fixture's; the same file is held by
## tests/test_room_keys.py to bake/keys.py and by MMapper's TestMapStorage to RoomFingerprint.cpp. Then RoomKey's own
## rules: the kinds, the three purposes, the resolving, and a key of one scheme given to the resolver of another.
func room_key_checks() -> void:
	var fixture: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/room_keys.json"))
	check(fixture is Dictionary and (fixture["rooms"] as Array).size() == 15, "The shared fixture is read")
	if not fixture is Dictionary:
		return
	var map := MapCatalogue.new()
	var recorded: Dictionary = {}
	for entry: Dictionary in fixture["rooms"]:
		var exits: Dictionary = {}
		for direction: String in entry["exits"]:
			var shape: Dictionary = entry["exits"][direction]
			var flags: Array = (shape["flags"] as Array).filter(func(flag: Variant) -> bool: return str(flag) != "NO_EXIT")
			if not (shape["flags"] as Array).has("NO_EXIT"):
				flags.append("EXIT")
			var outgoing: Array = []
			for target: Variant in shape["to"]:
				outgoing.append(str(int(target)))
			exits[direction] = {"flags": flags, "outgoing": outgoing, "door_name": "", "door_flags": [], "fields": {}}
		map.index_room({"room_id": str(int(entry["id"])), "server_id": entry["server"], "name": entry["name"], "attributes": {},
			"map_position_enu": [int(entry["id"]), 0, 0],
			"fields": {"terrain": [entry["terrain"]], "description": [entry["description"]]}, "exits": exits})
		recorded[str(int(entry["id"]))] = entry
	map.source_hash = str(fixture["source_hash"])
	var wrong: PackedStringArray = []
	for id: String in recorded:
		var entry: Dictionary = recorded[id]
		var key: String = RoomKey.of(map, id, RoomKey.Purpose.PORTABLE)
		if key != entry["key"] or map.room_fingerprint(id) != entry["fingerprint"] or RoomKey.resolve(map, key, RoomKey.Purpose.PORTABLE, RoomKey.Source.OWN) != id \
				or OverlayKeys.stable_key(map, id) != key:
			wrong.append("%s: %s / %s, expected %s / %s" % [id, key, map.room_fingerprint(id), entry["key"], entry["fingerprint"]])
	check(wrong.is_empty(), "Every fixture room has the key and the own fingerprint the fixture says, and its key resolves to it: %s" % [wrong])
	check(RoomKey.of(map, "12", RoomKey.Purpose.PORTABLE) == "mm:12" and RoomKey.of(map, "2", RoomKey.Purpose.PORTABLE) == "mm:2"
		and RoomKey.of(map, "1", RoomKey.Purpose.PORTABLE) == "mume:9001", "The fixture holds a room of each kind of key")
	# The overlay's old key by a map file's hash, made here only to see it refused (FIX.915).
	var old_key: String = "local:" + "ab12cd34" + ":12"
	check(RoomKey.kind_of("mume:9001") == RoomKey.Kind.SERVER and RoomKey.kind_of("fp:0123456789ab") == RoomKey.Kind.MAP_ID
		and RoomKey.kind_of("mm:12") == RoomKey.Kind.LINEAGE and RoomKey.kind_of("local:12") == RoomKey.Kind.LOCAL
		and RoomKey.kind_of("map:12") == RoomKey.Kind.MAP_WORD and RoomKey.kind_of("12") == RoomKey.Kind.MAP_ID, "RoomKey.kind_of() reads each prefix")
	check(RoomKey.of(map, "1", RoomKey.Purpose.MEMORY) == "mume:9001" and RoomKey.of(map, "2", RoomKey.Purpose.MEMORY) == "2"
		and RoomKey.of(map, "1", RoomKey.Purpose.PROFILE) == "mume:9001" and RoomKey.of(map, "12", RoomKey.Purpose.PROFILE) == "local:12"
		and ProfileKnowledge.key_of(map, "12") == "local:12" and RoomKey.memory("9001", "1") == "mume:9001" and RoomKey.memory("", "2") == "2",
		"A key in memory, and the profile's, are as they were")
	check(RoomKey.resolve(map, "local:12", RoomKey.Purpose.PROFILE) == "12" and RoomKey.resolve(map, "mume:9001", RoomKey.Purpose.PROFILE) == "1",
		"The profile's resolver reads its own `local:<map id>`")
	check(RoomKey.resolve(map, old_key, RoomKey.Purpose.PROFILE).is_empty() and RoomKey.profile_id(old_key).is_empty()
		and RoomKey.resolve(map, "local:12").is_empty() and RoomKey.resolve(map, old_key).is_empty() and RoomKey.resolve(map, "mm:12", RoomKey.Purpose.PORTABLE, RoomKey.Source.OWN) == "12"
		and RoomKey.resolve(map, "mm:12", RoomKey.Purpose.PROFILE).is_empty(),
		"and the overlay's old `local:<hash>:<id>` names nothing anywhere; the overlay's `mm:` is not the profile's, nor its `local:<id>` the overlay's")
	check(RoomKey.resolve(map, "map:12") == "12" and RoomKey.resolve(map, "map:999").is_empty() and RoomKey.resolve(map, "12") == "12"
		and RoomKey.resolve(map, "12", RoomKey.Purpose.PROFILE).is_empty() and RoomKey.resolve(null, "12").is_empty(), "A map id, `map:<id>`, and no map")
	# A position is placed by MUME's id alone (ADR 0169): MMapper's map id and fingerprint name no room.
	var matcher := MapMatch.new()
	check(matcher.resolve_room(map, {"serverId": 9001.0, "externalId": 2, "fingerprint": map.room_fingerprint("2")}) == "1"
		and matcher.resolve_room(map, {"externalId": 2, "fingerprint": map.room_fingerprint("2")}).is_empty(),
		"MapMatch places a position by its serverId, and one without names no room")
	# The wire's JSON numbers arrive as floats (FIX.329): every id from a package is digits, never "705.0".
	check(MumeLink.room_token({"serverId": 705.0}) == "705" and MumeLink.server_token({"serverId": 705.0}) == "705"
		and MumeLink.server_token({"name": "A path"}).is_empty() and MumeLink.room_token({}).is_empty(), "room_token() and server_token() write a wire id as digits")
	var path: Dictionary = {"name": "A path", "terrain": "FIELD", "exits": {"n": {}}}
	check(MumeLink.room_token(path).begins_with("place:") and MumeLink.room_token(path) == MumeLink.room_token(path.duplicate(true))
		and MumeLink.room_token(path) != MumeLink.room_token({"name": "A path", "terrain": "FIELD", "exits": {"s": {}}}),
		"a position MUME gave no id still tells one place from another, by what it shows")

# -- The real map ---------------------------------------------------------------------------------------

func real_map_checks(map_path: String) -> void:
	var map := MapCatalogue.new()
	var started: int = Time.get_ticks_msec()
	check(map.load_xml(map_path), map.error)
	if not map.error.is_empty():
		return
	print("%s loaded in %d ms" % [map_path.get_file(), Time.get_ticks_msec() - started])
	print(GeoTool.census_line(map, map_path))
	var census: Dictionary = map.fingerprint_census
	check(int(census["rooms"]) == int(census["unique"]) + int(census["extended"]) + int(census["ambiguous"]),
		"Every room without a MUME id has a key: %s" % [census])
	var keys: Dictionary = {}
	for id: String in map.rooms:
		var key: String = OverlayKeys.stable_key(map, id)
		check(not keys.has(key), "No two rooms share a key: %s %s %s" % [key, keys.get(key, ""), id])
		keys[key] = id
	# The hand's positions over the shipped layers and the fixture.
	var overlay := MapOverlay.new()
	check(OverlayIO.load_files(overlay, MapSource.layers(HAND), map), overlay.error)
	map.layout.apply_spaces(overlay.spaces(), SpaceRulesLoad.derive(map, overlay), overlay.room_positions())
	var dead: Array[Dictionary] = overlay.dead_positions(map.layout)
	var positions: int = 0
	for key: Variant in overlay.data["rooms"]:
		if (overlay.data["rooms"][key] as Dictionary).get("position") is Dictionary:
			positions += 1
	print("%d hand positions over the shipped layers and %s; %s" % [positions, HAND.get_file(), RoomPositions.dead_notice(dead) if not dead.is_empty() else "all match"])
	for line: Dictionary in dead:
		print("  %s %s (%s): %s" % [line["field"], SpaceNesting.key_of(map.layout, str(line["room"])), map.rooms[str(line["room"])]["name"], line["text"]])
	print("re-pointed to the hand's space that stands for the rules': %d %s" % [map.layout.repointed_positions.size(), map.layout.repointed_positions])
	print("before re-pointing those would have been dead as well: %d in all" % (dead.size() + map.layout.repointed_positions.size()))
	# What the rekey tool would still change in the shipped layers and the fixture.
	for path: String in ["res://data/overlays/layout_hand.json", "res://data/overlays/readings.json", "res://data/overlays/regions.json", HAND]:
		var outcome: Dictionary = GeoTool.rekey_text(FileAccess.get_file_as_string(path), map)
		check(str(outcome["error"]).is_empty(), "%s reads: %s" % [path, outcome["error"]])
		print("%s: %s" % [path.get_file(), GeoTool.summary(outcome, true)])
