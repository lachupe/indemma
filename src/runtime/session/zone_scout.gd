class_name ZoneScout
extends Node

# Scouting one zone for the room reading (TODO R.5, docs/current/map-knowledge.md, "Zone scouting"). The player walks a zone in
# their own MUD client, connected to MMapper, and looks along each exit -- typed, by an alias, or with
# MMapper's `_lookexits`, which sends one `look <side>` for each exit MUME listed. MMapper pairs every
# look with MUME's answer and publishes it as MMapper.Room.Look, to every client, observers included.
# This records, per room of the zone, what MMapper's XML export lacks and the reading wants, into
# user://scout/<zone slug>.jsonl; tools/room_scout.py merges it with the export into the
# readers' batches.
#
# It sends nothing to MUME, ever, and parses no game text: everything recorded is a package's.
#   Room.Info                   the room: MUME's id, name, description, area, terrain, exits, door names
#   Room.UpdateExits            an exit that changed
#   MMapper.Room.Look           the answer to a look along an exit, with MMapper's pairing verdict
#   MMapper.Room.Door           the doors' states and names as MUME told the player
#   MMapper.Xml.Element <room>  the room display as MUME sent it, markup removed (name, description,
#                               exits line, what lies and stands there)
#   Room.Chars.Set / .Add       who is in the room
#   MMapper.Room.Contents       the object lines of the room
#   Char.Vitals                 the weather, fog and light symbols (sent only on a change)
#   MMapper.Time.State          the game's clock
#   MMapper.Weather.Event, .Ground, and <weather> elements
#
# The exits counted as "to look at" are Room.Info's, MUME's own list for the player, never the map's:
# a hidden exit the player has not found is never named (docs/current/session-and-protocol.md, "Place actions and doors").
#
# Every change to a room appends that room's whole record as one line; the last line of a key wins, so
# nothing written is lost in a crash, and a run resumes by starting the same zone again (the file is
# compacted to one line a room then). It is never the overlay.

## A line for the transcript: what is left after each room of the zone, what a command answered.
signal notice(text: String)
## The short status: "scouting Bree: 12/40 rooms, 30/55 exits", or "" when off.
signal status_changed(text: String)

const SCHEMA: int = 1
## Where the records go, one file a zone: this machine's user folder, in a release and a checkout alike (ADR 0183: no
## build writes the checkout).
const DEFAULT_DIR: String = "user://scout"
const DIRECTION_ORDER: PackedStringArray = ["north", "east", "south", "west", "up", "down"]
const LETTERS: Dictionary[String, String] = {"n": "north", "e": "east", "s": "south", "w": "west", "u": "up",
	"d": "down", "north": "north", "east": "east", "south": "south", "west": "west", "up": "up", "down": "down"}
## How many rooms `scouting missing` lists.
const MISSING_SHOWN: int = 12
## How many lines of each kind seen a room keeps.
const SEEN_LIMIT: int = 40
## How many looks an exit keeps: the last certain one is what counts, the others are history.
const LOOKS_KEPT: int = 4

var directory: String = DEFAULT_DIR
## The zone as MUME names its area ("Bree", "The Shire"), "" while not scouting.
var zone: String = ""
## The key ("mume:<server id>") and record of every room of the zone seen, this run and before.
var rooms: Dictionary[String, Dictionary] = {}
## Where the body is, and whether that room is the zone's.
var here: String = ""
var here_in_zone: bool = false
## The map as loaded, or null: for the zone's size and the names of the rooms not yet seen.
var _catalogue: Callable = Callable()
## The map's rooms of the zone, MUME's server id to the room's name; empty without a map.
var _zone_rooms: Dictionary[String, String] = {}
## Room.Info's exits of the room the body is in: direction to {door, flags}.
var _exits: Dictionary[String, Dictionary] = {}
## MUME's area of the room the body is in, and the Room.Info that said it: replayed when scouting starts
## in the middle of a room.
var _here_area: String = ""
var _last_room_info: Dictionary = {}
## A <room> element that came before its Room.Info: {name, text}.
var _pending_display: Dictionary = {}
## The latest of what MUME says only on a change.
var _vitals_env: Dictionary = {}
var _time: Dictionary = {}
var _path: String = ""

# -- Wiring ---------------------------------------------------------------------------------

## `catalogue`: func() -> MapCatalogue, or an invalid Callable for none.
func bind(catalogue: Callable = Callable()) -> void:
	_catalogue = catalogue

func listen(link: Object) -> void:
	if link != null:
		PackageRouter.of(link).on_each([Protocol.ROOM_INFO, Protocol.ROOM_UPDATE_EXITS, Protocol.MMAPPER_ROOM_LOOK,
			Protocol.MMAPPER_ROOM_DOOR, Protocol.ROOM_CHARS_SET, Protocol.ROOM_CHARS_ADD, Protocol.MMAPPER_ROOM_CONTENTS,
			Protocol.CHAR_VITALS, Protocol.MMAPPER_TIME_STATE, Protocol.MMAPPER_WEATHER_EVENT, Protocol.MMAPPER_WEATHER_GROUND,
			Protocol.MMAPPER_XML_ELEMENT], on_package)

func active() -> bool:
	return not zone.is_empty()

# -- Commands -------------------------------------------------------------------------------

## Runs a `scouting ...` line (#scouting, CommandRunner) and returns what it answers.
func command(text: String) -> String:
	var words: PackedStringArray = text.strip_edges().split(" ", false)
	var rest: String = " ".join(words.slice(1)).strip_edges()
	match rest.to_lower():
		"", "status":
			return progress_text() if active() else "Not scouting. `#scouting here` scouts the zone the character is in; `#scouting <zone>` names one."
		"missing":
			return missing_text()
		"stop", "off":
			return stop()
		"here":
			return start(_here_area) if not _here_area.is_empty() else "MUME has not said which zone this is yet: walk one room, or name it."
	return start(rest)

## Starts (or resumes) scouting a zone: reads what was recorded of it before.
func start(zone_name: String) -> String:
	if active():
		stop()
	zone = zone_name.strip_edges()
	rooms.clear()
	_path = path_for(zone)
	load_record()
	compact()
	index_zone()
	# The room the body stands in is recorded at once; its display comes with the next `look`.
	if not _last_room_info.is_empty():
		here = ""
		on_room_info(_last_room_info)
	update_status()
	return "Scouting %s into %s; %d rooms recorded before. Look along the exits from your MUD client (`_lookexits` sends a look for each, or an alias); this client sends nothing. `#scouting` shows the progress, `#scouting missing` what is left, `#scouting stop` ends it." % [
		zone, ProjectSettings.globalize_path(_path), rooms.size()]

func stop() -> String:
	if not active():
		return "Not scouting."
	flush(here)
	var said: String = "Scouting %s stopped. %s" % [zone, progress_text()]
	zone = ""
	_zone_rooms.clear()
	update_status()
	return said

# -- What arrives ---------------------------------------------------------------------------

func on_package(package: String, payload: Variant) -> void:
	match package:
		Protocol.ROOM_INFO:
			if payload is Dictionary:
				on_room_info(payload as Dictionary)
		Protocol.ROOM_UPDATE_EXITS:
			if payload is Dictionary:
				on_update_exits(payload as Dictionary)
		Protocol.MMAPPER_ROOM_LOOK:
			if payload is Dictionary:
				on_look(payload as Dictionary)
		Protocol.MMAPPER_ROOM_DOOR:
			if payload is Dictionary:
				on_doors(payload as Dictionary)
		Protocol.ROOM_CHARS_SET:
			if payload is Array:
				for given: Variant in payload:
					saw_person(given)
		Protocol.ROOM_CHARS_ADD:
			saw_person(payload)
		Protocol.MMAPPER_ROOM_CONTENTS:
			if payload is Dictionary:
				on_contents(payload as Dictionary)
		Protocol.CHAR_VITALS:
			if payload is Dictionary:
				for field: String in ["weather", "fog", "light"]:
					if (payload as Dictionary).has(field):
						_vitals_env[field] = (payload as Dictionary)[field]
		Protocol.MMAPPER_TIME_STATE:
			if payload is Dictionary:
				_time = payload as Dictionary
		Protocol.MMAPPER_WEATHER_EVENT, Protocol.MMAPPER_WEATHER_GROUND:
			if payload is Dictionary:
				add_seen("weather", "%s %s" % [package.get_slice(".", 2).to_lower(), JSON.stringify(payload)])
		Protocol.MMAPPER_XML_ELEMENT:
			if payload is Dictionary:
				on_element(payload as Dictionary)

## MUME's Room.Info: a room arrived (or was looked at again). The last room's record is written; this
## one's is begun or brought up to date.
func on_room_info(fields: Dictionary) -> void:
	_last_room_info = fields
	var server: int = server_id(fields.get("id"))
	var key: String = "mume:%d" % server if server >= 0 else ""
	if key != here:
		flush(here)
	here = key
	_here_area = str(fields.get("area", ""))
	_exits.clear()
	var listed: Variant = fields.get("exits")
	if listed is Dictionary:
		for given: Variant in listed:
			note_exit(str(given), (listed as Dictionary)[given])
	here_in_zone = active() and not key.is_empty() and in_zone(_here_area)
	if not here_in_zone:
		update_status()
		return
	var record: Dictionary = rooms.get(key, {})
	var now: String = Time.get_datetime_string_from_system(true)
	if record.is_empty():
		record = {"key": key, "server_id": server, "zone": zone, "first_seen": now, "visits": 0, "exits": {}}
	record["schema"] = SCHEMA
	record["name"] = str(fields.get("name", ""))
	record["area"] = _here_area
	record["terrain"] = str(fields.get("environment", fields.get("terrain", "")))
	record["description"] = str(fields.get("desc", fields.get("description", "")))
	record["visits"] = int(record.get("visits", 0)) + 1
	record["last_seen"] = now
	var exits: Dictionary = record.get("exits", {})
	for direction: String in _exits:
		var filed: Dictionary = exits.get(direction, {})
		var given: Dictionary = _exits[direction]
		filed["listed"] = true
		if not str(given.get("door", "")).is_empty():
			filed["door"] = given["door"]
		if not (given.get("flags", []) as Array).is_empty():
			filed["flags"] = given["flags"]
		if given.has("to"):
			filed["to"] = given["to"]
		exits[direction] = filed
	record["exits"] = exits
	if not _vitals_env.is_empty():
		record["env"] = _vitals_env.duplicate()
	if not _time.is_empty():
		record["time"] = _time.duplicate()
	rooms[key] = record
	if not _pending_display.is_empty() and str(_pending_display.get("name", "")) == str(record["name"]):
		record["display"] = _pending_display["text"]
	_pending_display = {}
	flush(key)
	update_status()
	say_room()

func on_update_exits(fields: Dictionary) -> void:
	for given: Variant in fields:
		var direction: String = str(LETTERS.get(str(given).to_lower(), ""))
		if direction.is_empty():
			continue
		if fields[given] is Dictionary:
			note_exit(direction, fields[given])
		else:
			_exits.erase(direction)

func note_exit(given: String, exit: Variant) -> void:
	var direction: String = str(LETTERS.get(given.to_lower(), ""))
	if direction.is_empty() or not exit is Dictionary:
		return
	var door: Variant = (exit as Dictionary).get("name")
	var flags: Variant = (exit as Dictionary).get("flags", [])
	var noted: Dictionary = {"door": str(door) if door is String else "", "flags": flags if flags is Array else []}
	var to: int = server_id((exit as Dictionary).get("id"))
	if to >= 0:
		noted["to"] = "mume:%d" % to
	_exits[direction] = noted

## MMapper.Room.Look: an answer to a look along a side, filed with the room it was sent in. The newest
## certain look is the exit's `look`; every look is kept in `looks`, newest last, up to LOOKS_KEPT.
func on_look(fields: Dictionary) -> void:
	if not active():
		return
	var server: int = server_id(fields.get("room"))
	var key: String = "mume:%d" % server if server >= 0 else here
	var direction: String = str(LETTERS.get(str(fields.get("dir", "")).to_lower(), ""))
	if not rooms.has(key) or direction.is_empty():
		return
	var exits: Dictionary = rooms[key].get("exits", {})
	var filed: Dictionary = exits.get(direction, {})
	var look: Dictionary = {"kind": str(fields.get("kind", "")), "text": str(fields.get("text", "")),
		"uncertain": bool(fields.get("uncertain", false)), "at": Time.get_datetime_string_from_system(true),
		"command": str(fields.get("command", ""))}
	for field: String in ["reasons", "dropped", "raw", "door"]:
		var value: Variant = fields.get(field)
		if (value is Array and not (value as Array).is_empty()) or value is Dictionary:
			look[field] = value
	var history: Array = filed.get("looks", [])
	history.append(look)
	while history.size() > LOOKS_KEPT:
		history.pop_front()
	filed["looks"] = history
	if not bool(look["uncertain"]) or not filed.has("look"):
		filed["look"] = look["text"]
		filed["look_kind"] = look["kind"]
		filed["look_uncertain"] = look["uncertain"]
		if look.has("door"):
			filed["look_door"] = look["door"]
	if not filed.has("listed"):
		filed["listed"] = false
	exits[direction] = filed
	rooms[key]["exits"] = exits
	flush(key)
	update_status()
	if key == here:
		say_room()

## MMapper.Room.Door: the doors' names and states as MUME told the player, for this room only.
func on_doors(fields: Dictionary) -> void:
	var server: int = server_id(fields.get("room"))
	var key: String = "mume:%d" % server if server >= 0 else ""
	if not active() or key.is_empty() or not rooms.has(key) or not fields.get("doors") is Array:
		return
	rooms[key]["doors"] = fields["doors"]

## A <room> element: the room display as MUME sent it. It belongs to the room Room.Info named, when the
## names agree; one that came first waits for its Room.Info.
func on_element(element: Dictionary) -> void:
	var tag: String = str(element.get("tag", ""))
	if tag == "weather":
		add_seen("weather", "line " + AnsiText.plain(XmlStream.text(element)).strip_edges())
		return
	if tag != "room" or not active():
		return
	var name: String = ""
	var children: Variant = element.get("children", [])
	if children is Array:
		for child: Variant in children:
			if child is Dictionary and str((child as Dictionary).get("tag", "")) == "name":
				name = AnsiText.plain(XmlStream.text(child as Dictionary)).strip_edges()
	var text: String = AnsiText.plain(XmlStream.text(element)).strip_edges()
	if here_in_zone and rooms.has(here) and (name.is_empty() or name == str(rooms[here].get("name", ""))):
		rooms[here]["display"] = text
		if bool(element.get("truncated", false)):
			rooms[here]["display_truncated"] = true
		flush(here)
	else:
		_pending_display = {"name": name, "text": text}

func saw_person(given: Variant) -> void:
	if not given is Dictionary:
		return
	var person: Dictionary = given
	var line: String = str(person.get("name", "")).strip_edges()
	if line.is_empty():
		return
	if person.has("type"):
		line += " (%s)" % str(person["type"])
	add_seen("people", line)

func on_contents(fields: Dictionary) -> void:
	var listed: Variant = fields.get("objects", [])
	if not listed is Array:
		return
	for given: Variant in listed:
		if given is Dictionary and not str((given as Dictionary).get("line", "")).is_empty():
			add_seen("objects", str((given as Dictionary)["line"]))

func add_seen(kind: String, line: String) -> void:
	if not here_in_zone or not rooms.has(here) or line.strip_edges().is_empty():
		return
	var seen: Dictionary = rooms[here].get("seen", {})
	var lines: Array = seen.get(kind, [])
	if not lines.has(line) and lines.size() < SEEN_LIMIT:
		lines.append(line)
		seen[kind] = lines
		rooms[here]["seen"] = seen

# -- Progress -------------------------------------------------------------------------------

## The exits of a room still to look at, in order: listed by MUME and with no look, or only uncertain ones.
static func exits_left(record: Dictionary) -> PackedStringArray:
	var left: PackedStringArray = []
	var exits: Dictionary = record.get("exits", {})
	for direction: String in DIRECTION_ORDER:
		var filed: Dictionary = exits.get(direction, {})
		if bool(filed.get("listed", false)) and (not filed.has("look") or bool(filed.get("look_uncertain", false))):
			left.append(direction)
	return left

## After a room of the zone arrived or was answered: what is left to look at here.
func say_room() -> void:
	if not here_in_zone or not rooms.has(here):
		return
	var left: PackedStringArray = exits_left(rooms[here])
	if left.is_empty():
		notice.emit("scouting: %s, every exit looked at. %s" % [rooms[here]["name"], short_progress()])
	else:
		notice.emit("scouting: %s, still to look: %s. %s" % [rooms[here]["name"], ", ".join(left), short_progress()])

## The zone's rooms in the map, read at each start: MUME's server id to the room's name.
func index_zone() -> void:
	_zone_rooms.clear()
	var catalogue: MapCatalogue = _catalogue.call() if _catalogue.is_valid() else null
	if catalogue == null:
		return
	for server: String in catalogue.server_ids:
		var id: String = catalogue.server_ids[server]
		if in_zone(catalogue.field(id, "area")):
			_zone_rooms[server] = str((catalogue.rooms[id] as Dictionary).get("name", ""))

## The counts: rooms recorded (of the map's), exits looked at of the exits listed in recorded rooms.
func counts() -> Dictionary:
	var listed: int = 0
	var looked: int = 0
	var uncertain: int = 0
	for key: String in rooms:
		var exits: Dictionary = rooms[key].get("exits", {})
		for direction: String in exits:
			var filed: Dictionary = exits[direction]
			if bool(filed.get("listed", false)):
				listed += 1
				if filed.has("look"):
					if bool(filed.get("look_uncertain", false)):
						uncertain += 1
					else:
						looked += 1
	return {"rooms": rooms.size(), "map_rooms": _zone_rooms.size(), "exits": listed, "looked": looked, "uncertain": uncertain}

func short_progress() -> String:
	var c: Dictionary = counts()
	var of_map: String = "/%d" % int(c["map_rooms"]) if int(c["map_rooms"]) > 0 else ""
	return "%d%s rooms, %d/%d exits" % [int(c["rooms"]), of_map, int(c["looked"]), int(c["exits"])]

func progress_text() -> String:
	if not active():
		return "Not scouting."
	var c: Dictionary = counts()
	var map_part: String = " of the map's %d" % int(c["map_rooms"]) if int(c["map_rooms"]) > 0 else " (no map loaded, so no total)"
	return "Scouting %s: %d rooms recorded%s; %d of %d exits looked at, %d only uncertainly; %d rooms with exits left. %s. File: %s" % [
		zone, int(c["rooms"]), map_part, int(c["looked"]), int(c["exits"]), int(c["uncertain"]), rooms_with_exits_left().size(),
		"Here: outside the zone" if not here_in_zone else "Here: " + str(rooms.get(here, {}).get("name", "?")), _path]

func rooms_with_exits_left() -> Array[String]:
	var found: Array[String] = []
	for key: String in rooms:
		if not exits_left(rooms[key]).is_empty():
			found.append(key)
	found.sort()
	return found

## The rooms of the map's zone not recorded yet, and the recorded rooms with exits left.
func missing_text() -> String:
	if not active():
		return "Not scouting."
	var lines: PackedStringArray = []
	var unseen: PackedStringArray = []
	for server: String in _zone_rooms:
		if not rooms.has(RoomKey.server(server)):
			unseen.append("%s (%s)" % [_zone_rooms[server], server])
	unseen.sort()
	if not _zone_rooms.is_empty():
		var shown: String = ": " + "; ".join(unseen.slice(0, MISSING_SHOWN)) + (" ..." if unseen.size() > MISSING_SHOWN else "") if not unseen.is_empty() else ""
		lines.append("Not visited: %d of %d%s" % [unseen.size(), _zone_rooms.size(), shown])
	var left: PackedStringArray = []
	for key: String in rooms_with_exits_left():
		left.append("%s: %s" % [str(rooms[key].get("name", key)), " ".join(exits_left(rooms[key]))])
	var listed: String = ": " + "; ".join(left.slice(0, MISSING_SHOWN)) + (" ..." if left.size() > MISSING_SHOWN else "") if not left.is_empty() else ""
	lines.append("Exits left in %d rooms%s" % [left.size(), listed])
	return "\n".join(lines)

func update_status() -> void:
	status_changed.emit("" if not active() else "scouting %s: %s" % [zone, short_progress()])

# -- The file -------------------------------------------------------------------------------

## The zone's file: its name folded as tools/room_reading.py's slug() folds an area.
func path_for(zone_name: String) -> String:
	DirAccess.make_dir_recursive_absolute(directory)
	return "%s/%s.jsonl" % [directory, slug(zone_name)]

## As Python's re.sub('[^a-z0-9]+', '-', area.lower().replace('the ', '', 1)).strip('-').
static func slug(zone_name: String) -> String:
	var text: String = zone_name.to_lower()
	var at: int = text.find("the ")
	if at >= 0:
		text = text.left(at) + text.substr(at + 4)
	var out: String = ""
	var dash: bool = false
	for i: int in text.length():
		var c: String = text[i]
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			out += c
			dash = false
		elif not dash and not out.is_empty():
			out += "-"
			dash = true
	out = out.trim_suffix("-")
	return out if not out.is_empty() else "no-area"

## Reads the zone's file: the last line of each key wins.
func load_record() -> void:
	# What the writer still holds of it is written first.
	IoQueue.settle()
	if not FileAccess.file_exists(_path):
		return
	var file: FileAccess = FileAccess.open(_path, FileAccess.READ)
	if file == null:
		return
	while not file.eof_reached():
		var line: String = file.get_line().strip_edges()
		if line.is_empty():
			continue
		var parsed: Variant = JSON.parse_string(line)
		if parsed is Dictionary and not str((parsed as Dictionary).get("key", "")).is_empty():
			var record: Dictionary = parsed
			# JSON gives every number back as a float.
			for field: String in ["server_id", "visits", "schema"]:
				if record.has(field):
					record[field] = int(record[field])
			rooms[str(record["key"])] = record

## Rewrites the file with one line a room, sorted by key.
func compact() -> void:
	if rooms.is_empty():
		return
	var keys: Array[String] = []
	for key: String in rooms:
		keys.append(key)
	keys.sort()
	var lines: PackedStringArray = []
	for key: String in keys:
		lines.append(JSON.stringify(rooms[key], "", false))
	# Written whole by the writer (IoQueue), beside the file and renamed into place, before the appends after it.
	IoQueue.replace(_path, "\n".join(lines) + "\n")

## Appends a room's whole record.
func flush(key: String) -> void:
	if not active() or key.is_empty() or not rooms.has(key) or _path.is_empty():
		return
	# Appended by the writer (IoQueue), off the main thread; a write that fails is the writer's warning.
	IoQueue.append(_path, JSON.stringify(rooms[key], "", false) + "\n")

# -- Helpers --------------------------------------------------------------------------------

## Whether MUME's area name is the zone's: case and the first "the" aside.
func in_zone(area: String) -> bool:
	return not zone.is_empty() and not area.is_empty() and slug(area) == slug(zone)

static func server_id(raw: Variant) -> int:
	if raw is float or raw is int:
		return int(raw)
	if raw is String and (raw as String).is_valid_int():
		return int(raw)
	return -1
