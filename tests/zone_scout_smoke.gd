# tier: fast
extends "res://tests/test_support.gd"

# Checks the zone scout (src/runtime/session/zone_scout.gd, docs/current/map-knowledge.md, "Zone scouting"), fed with the packages MMapper sends while
# the player walks and looks from their own MUD client: that it records only the zone's rooms; Room.Info's text,
# exits and door names; the room display from MMapper.Xml.Element <room>, also when it comes before its Room.Info;
# MMapper.Room.Look's answers, an uncertain one kept but not counted until a certain one comes, a look along a side
# Room.Info did not list; the doors, people, objects, weather and light; that it sends nothing to MUME; the progress
# and what is missing; the file, one line a change, compacted and resumed; the zone's slug as tools/room_reading.py
# folds it; and that `scouting` lines are its own.
#
#   ./run.sh --headless --script tests/zone_scout_smoke.gd
#
# Synthetic: no map, no MMapper, no MUME. The link only carries packages; the file goes to user://. The looks'
# payloads are shaped as MMapper's makeRoomLook() writes them (branch exit-looks, tests/TestFrontend.cpp).

## A link that says it is attached and records anything sent through it; kept out of the tree, it opens no socket.
var failed: bool = false
var link: OfflineLink
var scout: ZoneScout
var notices: Array[String] = []
var dir: String = ""

func package(name: String, payload: Variant) -> void:
	link.package_received.emit(name, payload)

func pony() -> Dictionary:
	return {"id": 1101, "name": "The Prancing Pony", "area": "Bree", "environment": "indoors",
		"desc": "You are in the common room of the Prancing Pony.\nA fire burns in the hearth.\n",
		"exits": {"n": {"id": 1102}, "e": {"id": 1103, "name": "door", "flags": ["closed"]}, "d": {"id": 1104}}}

## MMapper.Room.Look as MMapper sends it.
func look(room: int, direction: String, kind: String, text: String, uncertain: bool = false,
		reasons: Array = [], extra: Dictionary = {}) -> Dictionary:
	var payload: Dictionary = {"room": room, "dir": direction, "command": "look " + direction, "kind": kind,
		"text": text, "lines": text.split("\n"), "uncertain": uncertain, "reasons": reasons, "dropped": [], "raw": text.split("\n")}
	payload.merge(extra, true)
	return payload

func room_element(name: String, text: String) -> Dictionary:
	return {"tag": "room", "category": "room", "text": text,
		"children": [{"tag": "name", "category": "room", "text": name}]}

func run() -> void:
	# test_support's test_path() names a test's user:// files (the coordinator, 2026-10-01); until it is on main, the
	# same shape by hand.
	dir = str(call("test_path", "zone-scout")) if has_method("test_path") else "user://zone-scout-test-%d" % OS.get_process_id()
	link = OfflineLink.new()
	link.driving = false
	scout = ZoneScout.new()
	scout.directory = dir
	scout.listen(link)
	scout.notice.connect(func(text: String, _kind: String) -> void: notices.append(text))

	# The slug of a zone name.
	check(ZoneScout.slug("The Shire") == "shire" and ZoneScout.slug("Bree") == "bree"
		and ZoneScout.slug("Barrow-downs") == "barrow-downs" and ZoneScout.slug("Fornost, the Deadmen's Dike") == "fornost-deadmen-s-dike",
		"the slug is tools/room_reading.py's: %s" % ZoneScout.slug("Fornost, the Deadmen's Dike"))

	# The body stands in the Pony before scouting starts: `scouting here` takes MUME's area and records the room.
	package(Protocol.ROOM_INFO, pony())
	check(scout.rooms.is_empty(), "nothing is recorded before scouting starts")
	var said: String = scout.command("scouting here")
	check(scout.active() and scout.zone == "Bree", "`scouting here` scouts MUME's area of the room: %s" % said)
	check(scout.rooms.has("mume:1101"), "the room the body is in is recorded at the start")
	var room: Dictionary = scout.rooms["mume:1101"]
	check(str(room.get("description", "")).contains("common room") and str(room.get("terrain", "")) == "indoors",
		"Room.Info's description and terrain")
	check(str(room["exits"]["east"].get("door", "")) == "door" and (room["exits"]["east"].get("flags", []) as Array).has("closed")
		and str(room["exits"]["north"].get("to", "")) == "mume:1102", "Room.Info's door name, flags and target")
	check(not notices.is_empty() and notices[-1].contains("still to look: north, east, down"), "the arrival says what is left: %s" % [notices])

	# A plain look shows the room again: MMapper relays the <room> element, which is the display.
	package(Protocol.ROOM_INFO, pony())
	package(Protocol.MMAPPER_XML_ELEMENT, room_element("The Prancing Pony",
		"The Prancing Pony\nYou are in the common room of the Prancing Pony.\nA fire burns in the hearth.\nButterbur, the innkeeper, stands behind the bar.\nExits: north, [east], down."))
	room = scout.rooms["mume:1101"]
	check(str(room.get("display", "")).begins_with("The Prancing Pony\nYou are in the common room")
		and str(room["display"]).contains("Exits: north, [east], down."), "the display is the <room> element: %s" % room.get("display"))
	check(int(room["visits"]) == 2, "a second Room.Info of the same room is a visit")

	# The people, the objects, the doors, the weather and the light.
	package(Protocol.ROOM_CHARS_SET, [{"id": 7, "name": "Barliman Butterbur", "type": "npc"}])
	package(Protocol.MMAPPER_ROOM_CONTENTS, {"serverId": 1101, "objects": [{"index": 0, "line": "A large mug of ale stands on the bar."}]})
	package(Protocol.CHAR_VITALS, {"weather": "~", "light": "!"})
	package(Protocol.MMAPPER_XML_ELEMENT, {"tag": "weather", "category": "status", "text": "The clouds part."})
	package(Protocol.MMAPPER_ROOM_DOOR, {"room": 1101, "doors": [{"dir": "e", "name": "door", "state": "closed", "since": 1}]})
	room = scout.rooms["mume:1101"]
	check((room.get("seen", {}).get("people", []) as Array).has("Barliman Butterbur (npc)"), "the people seen")
	check((room.get("seen", {}).get("objects", []) as Array).has("A large mug of ale stands on the bar."), "the objects seen")
	check((room.get("seen", {}).get("weather", []) as Array).has("line The clouds part."), "the weather lines")
	check((room.get("doors", []) as Array).size() == 1, "MMapper.Room.Door's doors")

	# The looks, as MMapper pairs them: one certain, one closed door, one uncertain (a narrate's prompt came first).
	notices.clear()
	package(Protocol.MMAPPER_ROOM_LOOK, look(1101, "north", "description", "A narrow corridor leads north, to the guest rooms."))
	package(Protocol.MMAPPER_ROOM_LOOK, look(1101, "east", "door", "The door is closed.", false, [],
		{"door": {"name": "door", "state": "closed"}}))
	package(Protocol.MMAPPER_ROOM_LOOK, look(1101, "down", "description", "Some stairs lead down into the cellar.", true, ["extra-prompt"],
		{"dropped": ["Apollo narrates 'insane' in Orkish."]}))
	room = scout.rooms["mume:1101"]
	check(str(room["exits"]["north"].get("look", "")) == "A narrow corridor leads north, to the guest rooms."
		and str(room["exits"]["north"].get("look_kind", "")) == "description", "the look north is filed: %s" % room["exits"]["north"])
	check(str(room["exits"]["east"].get("look_kind", "")) == "door" and (room["exits"]["east"].get("look_door", {}) as Dictionary).get("state") == "closed",
		"the closed door's answer is filed with its door")
	check(bool(room["exits"]["down"].get("look_uncertain", false)) and (room["exits"]["down"]["looks"][0]["reasons"] as Array).has("extra-prompt")
		and (room["exits"]["down"]["looks"][0]["dropped"] as Array).size() == 1, "an uncertain look is kept with its reasons and dropped lines")
	check(ZoneScout.exits_left(room) == PackedStringArray(["down"]), "an uncertain look is still to look at: %s" % ZoneScout.exits_left(room))
	check(not notices.is_empty() and notices[-1].contains("still to look: down"), "each answer says what is left: %s" % [notices])
	package(Protocol.MMAPPER_ROOM_LOOK, look(1101, "down", "description", "Some stairs lead down into the cellar."))
	room = scout.rooms["mume:1101"]
	check(not bool(room["exits"]["down"].get("look_uncertain", true)) and (room["exits"]["down"]["looks"] as Array).size() == 2,
		"a certain look replaces the uncertain one, which stays in the history")
	check(notices[-1].contains("every exit looked at"), "then nothing is left here: %s" % notices[-1])
	# A look along a side Room.Info did not list is filed, unlisted, and asks nothing more.
	package(Protocol.MMAPPER_ROOM_LOOK, look(1101, "west", "nothing", "You see nothing special there..."))
	room = scout.rooms["mume:1101"]
	check(not bool(room["exits"]["west"].get("listed", true)) and ZoneScout.exits_left(room).is_empty(),
		"an unlisted side's look is filed and leaves nothing to do")
	# A certain look is not replaced by a later uncertain one.
	package(Protocol.MMAPPER_ROOM_LOOK, look(1101, "north", "empty", "", true, ["room-display"]))
	check(str(scout.rooms["mume:1101"]["exits"]["north"]["look"]).begins_with("A narrow corridor"), "an uncertain look does not replace a certain one")

	# Walking on: the room display may come before its Room.Info; another zone's room is not recorded.
	package(Protocol.MMAPPER_XML_ELEMENT, room_element("A Corridor", "A Corridor\nA narrow corridor.\nExits: south, up."))
	package(Protocol.ROOM_INFO, {"id": 1102, "name": "A Corridor", "area": "Bree", "environment": "indoors",
		"desc": "A narrow corridor.\n", "exits": {"s": {"id": 1101}, "u": {"id": 1105}}})
	check(str(scout.rooms["mume:1102"].get("display", "")).begins_with("A Corridor"), "a display that came first joins its room")
	var counts: Dictionary = scout.counts()
	check(int(counts["rooms"]) == 2 and int(counts["exits"]) == 5 and int(counts["looked"]) == 3 and int(counts["uncertain"]) == 0,
		"the counts: %s" % counts)
	check(scout.missing_text().contains("A Corridor: south up"), "`scouting missing` names the exits left: %s" % scout.missing_text())
	check(scout.progress_text().contains("2 rooms recorded") and scout.progress_text().contains("3 of 5 exits"),
		"`scouting` says the progress: %s" % scout.progress_text())
	package(Protocol.ROOM_INFO, {"id": 2001, "name": "Old Forest Edge", "area": "The Old Forest", "exits": {"w": {"id": 2002}}})
	package(Protocol.MMAPPER_ROOM_LOOK, look(2001, "west", "description", "Trees."))
	check(not scout.rooms.has("mume:2001") and not scout.here_in_zone, "a room of another zone is not recorded, nor its looks")
	check(link.sent.is_empty(), "nothing was sent to MUME")

	# The file: one line a change, the last of a key winning; resumed on a start.
	var path: String = scout._path
	check(path.begins_with(dir) and path.ends_with("/bree.jsonl"), "the file is the zone's: %s" % path)
	said = scout.command("scouting stop")
	check(not scout.active() and said.contains("stopped"), "`scouting stop` ends it: %s" % said)
	var lines: PackedStringArray = FileAccess.get_file_as_string(path).strip_edges().split("\n")
	check(lines.size() >= 4, "a line a change: %d" % lines.size())
	var last: Dictionary = {}
	for line: String in lines:
		var parsed: Variant = JSON.parse_string(line)
		check(parsed is Dictionary, "every line is a JSON object")
		if parsed is Dictionary and str((parsed as Dictionary).get("key", "")) == "mume:1101":
			last = parsed
	check(str(last.get("exits", {}).get("down", {}).get("look", "")).contains("cellar"), "the Pony's last line has every look")
	scout.command("scouting Bree")
	check(scout.rooms.size() == 2 and int(scout.counts()["looked"]) == 3, "a start resumes what was recorded: %s" % scout.counts())
	check(int(scout.rooms["mume:1101"]["server_id"]) == 1101, "numbers read back as numbers")
	check(FileAccess.get_file_as_string(path).strip_edges().split("\n").size() == 2, "a start compacts the file to a line a room")
	scout.command("scouting stop")

	for name: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + name)
	DirAccess.remove_absolute(dir)
	scout.free()
	link.free()
	print("zone_scout_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "ok"])
	end_test(1 if failed else 0)
