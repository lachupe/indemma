class_name OfflineDoors
extends RefCounted

# Offline (free travel, no MUME to answer), the client answers `open <dir>` and `close <dir>` as the game does online
# (FEAT.218): the door's leaf opens or shuts, the way is passable or blocked for the offline step, and the player reads
# the lines MUME prints. The door's STATE is the game's to decide, not the bake's (FEAT.217), and it is DoorState's
# (src/runtime/features/door_state.gd): this class only plays the game's part, handing DoorState the very packages MUME
# and MMapper would -- Room.Info on arriving in a room, Room.UpdateExits when a door opens or shuts, MMapper.Room.Door for
# a door that is locked --, through DoorState.on_package(), the handler the online packages reach. There is no second
# record of whether a door is open: the offline step asks DoorState.is_open() as the room panel does. What this keeps is
# what the "game" remembers between rooms (`opened`), because online MUME remembers it and says it again in the next
# Room.Info.
#
# Start state: every door the map flags is shut (as MapRoomView builds them and DoorState assumes until told); a door
# whose map flag says it needs a key (NEEDS_KEY) is locked, and stays so (no unlock offline). A secret door not found is
# a wall. Open and shut doors are shared by the two sides of a wall.
#
# The words are MUME's, from the logs MMapper's door parser cites (src/parser/RoomDoors.cpp in MMapper): "Ok." for an
# open or a close that worked, "It's already open!", "It's already closed!", "It seems to be locked.", "You don't see any
# <word> there." for a door that is not there, "Open what?" for no object, and "The <door> seems to be closed." for a
# step into a shut door.

const DoorStateScript = preload("res://src/runtime/features/door_state.gd")
const LETTERS: Dictionary[String, String] = {"north": "n", "east": "e", "south": "s", "west": "w", "up": "u", "down": "d"}
const OPPOSITE: Dictionary[String, String] = {"north": "south", "south": "north", "east": "west", "west": "east",
	"up": "down", "down": "up"}

## The explorer's ports, and a call for DoorState (null before it joins) and one that writes a line as the game's text.
var ports: Contexts
var doors_of: Callable
var say: Callable
## What the "game" remembers: room (MUME's server id) -> direction -> whether the door is open.
var opened: Dictionary = {}

func _init(explorer_ports: Contexts, doors: Callable, writer: Callable) -> void:
	ports = explorer_ports
	doors_of = doors
	say = writer

## Makes it and registers its verb: `open <dir>` and `close <dir>` are the client's own where the offline step is
## (`free_travel` is that verb's `takes`), never sent to MUME.
static func install(verbs: ClientVerbs, explorer_ports: Contexts, doors: Callable, writer: Callable, free_travel: Callable) -> OfflineDoors:
	var made := OfflineDoors.new(explorer_ports, doors, writer)
	verbs.add("offline-door", func(text: String) -> bool: return not parse(text).is_empty() and TypedRead.flag_of(free_travel.call("n")),
		made.command, "open n")
	return made

## `open` or `close` as MUME takes them (two letters or more of the word), with what follows: {open: bool, args: [...]};
## empty for any other line.
static func parse(text: String) -> Dictionary:
	var words: PackedStringArray = text.strip_edges().to_lower().split(" ", false)
	if words.is_empty() or words[0].length() < 2:
		return {}
	if "open".begins_with(words[0]):
		return {"open": true, "args": words.slice(1)}
	if "close".begins_with(words[0]):
		return {"open": false, "args": words.slice(1)}
	return {}

## The map's direction a word starts, "" for none.
static func direction_of(word: String) -> String:
	if word.is_empty():
		return ""
	for direction: String in LETTERS:
		if direction.begins_with(word):
			return direction
	return ""

func doors() -> DoorStateScript:
	var door_state: DoorStateScript = doors_of.call()
	return door_state

## The key DoorState knows room `id` by: MUME's id, else its map id (DoorState.key_of()).
func server_of(id: String) -> String:
	return DoorStateScript.key_of(ports.map.catalogue(), id)

## A room key as a package carries it: MUME's id as a number, a map id's key as it is.
static func package_id(key: String) -> Variant:
	return int(key) if key.is_valid_int() else key

## The door on a way out of a room as the map has it and the character can know it: {name, locked}, or {} for none.
func door_at(id: String, direction: String) -> Dictionary:
	var map: MapCatalogue = ports.map.catalogue()
	if map == null or not map.rooms.has(id):
		return {}
	var entry: Dictionary = map.exits_of(id).get(direction, {})
	if not "DOOR" in entry.get("flags", []) or map.known_targets(id, direction).is_empty():
		return {}
	var name: String = MapPresentation.door_name(map, id, direction).to_lower()
	return {"name": name, "locked": "NEEDS_KEY" in entry.get("door_flags", [])}

## The word MUME calls the door by: its name, else "door".
static func word_of(door: Dictionary) -> String:
	return str(door["name"]) if not str(door["name"]).is_empty() else "door"

# -- Arriving: what MUME says of the room --

## The body stands in room `id`: DoorState is told the room as MUME's Room.Info does (every way out, a door shut unless
## it was opened), and the doors that are locked as MMapper.Room.Door does.
func arrive(id: String) -> void:
	var state: DoorStateScript = doors()
	var map: MapCatalogue = ports.map.catalogue()
	var server: String = server_of(id)
	if state == null or map == null or server.is_empty():
		return
	var exits: Dictionary = {}
	var locked: Array = []
	for direction: String in LETTERS:
		var targets: Array[String] = map.known_targets(id, direction)
		if targets.is_empty():
			continue
		var exit: Dictionary = {"id": int(server_of(targets[0])) if server_of(targets[0]).is_valid_int() else 0}
		var door: Dictionary = door_at(id, direction)
		if not door.is_empty():
			exit["name"] = word_of(door)
			var flags: Array = ["door"]
			if not TypedRead.flag(TypedRead.dict_of(opened.get(server, {})), direction):
				flags.append("closed")
			exit["flags"] = flags
			if TypedRead.flag(door, "locked") and "closed" in flags:
				locked.append({"dir": LETTERS[direction], "name": word_of(door), "state": "locked"})
		exits[LETTERS[direction]] = exit
	state.on_package(Protocol.ROOM_INFO, {"id": package_id(server), "name": str(map.rooms[id].get("name", "")), "exits": exits})
	state.on_package(Protocol.MMAPPER_ROOM_DOOR, {"room": package_id(server), "doors": locked})

# -- The commands --

## The line a player typed: answered in MUME's words, the door driven through DoorState.
func command(text: String) -> void:
	var parsed: Dictionary = parse(text)
	var open: bool = TypedRead.flag(parsed, "open")
	var verb: String = "Open" if open else "Close"
	var args: Array = parsed["args"]
	if args.is_empty():
		say.call("%s what?" % verb)
		return
	var here: String = ports.body_view.body_room
	var direction: String = ""
	var asked: String = ""
	if args.size() >= 2:
		asked = str(args[0])
		direction = direction_of(str(args[1]))
		if direction.is_empty():
			say.call("You don't see any %s there." % str(args[1]))
			return
	else:
		asked = str(args[0])
		direction = find_by_name(here, asked)
		if direction.is_empty():
			var way: String = direction_of(asked)
			if way.is_empty():
				say.call("You don't see any %s here." % asked)
				return
			direction = way
			asked = ""
	var door: Dictionary = door_at(here, direction)
	if door.is_empty() or (not asked.is_empty() and not names_door(door, asked)):
		say.call("You don't see any %s there." % (asked if not asked.is_empty() else "door"))
		return
	var state: DoorStateScript = doors()
	if state == null:
		return
	if state.room != server_of(here):
		arrive(here)
	var now: String = state.state_of(direction)
	if open:
		if now == "open":
			say.call("It's already open!")
		elif now == "locked":
			say.call("It seems to be locked.")
		else:
			set_open(here, direction, true)
			say.call("Ok.")
	elif now == "open":
		set_open(here, direction, false)
		say.call("Ok.")
	else:
		say.call("It's already closed!")

## The direction of the room's first door that answers to `word` (its name or MUME's "exit"), "" for none.
func find_by_name(id: String, word: String) -> String:
	for direction: String in LETTERS:
		var door: Dictionary = door_at(id, direction)
		if not door.is_empty() and names_door(door, word):
			return direction
	return ""

static func names_door(door: Dictionary, word: String) -> bool:
	return word == "exit" or word == word_of(door)

## The door is opened or shut: remembered for both sides of the wall, and DoorState told as MUME's Room.UpdateExits tells it.
func set_open(id: String, direction: String, value: bool) -> void:
	var map: MapCatalogue = ports.map.catalogue()
	remember(server_of(id), direction, value)
	for target: String in map.known_targets(id, direction):
		var back: Dictionary = map.exits_of(target).get(OPPOSITE[direction], {})
		if "DOOR" in back.get("flags", []) and id in back.get("outgoing", []):
			remember(server_of(target), OPPOSITE[direction], value)
	var door: Dictionary = door_at(id, direction)
	var flags: Array = ["door"] if value else ["door", "closed"]
	doors().on_package(Protocol.ROOM_UPDATE_EXITS, {LETTERS[direction]: {"id": 0, "name": word_of(door), "flags": flags}})

func remember(server: String, direction: String, value: bool) -> void:
	if server.is_empty():
		return
	if not opened.has(server):
		opened[server] = {}
	var by_direction: Dictionary = opened[server]
	by_direction[direction] = value

# -- Walking --

## A step from `from` through a door that is shut is refused in MUME's words; true when it was. A way with no door, a
## door DoorState has said open, and a room DoorState does not stand in (nothing said of it) are passable.
func blocks(from: String, direction: String) -> bool:
	var door: Dictionary = door_at(from, direction)
	var state: DoorStateScript = doors()
	if door.is_empty() or state == null or state.room.is_empty() or state.room != server_of(from):
		return false
	if state.is_open(state.room, direction):
		return false
	say.call("The %s seems to be closed." % word_of(door))
	return true
