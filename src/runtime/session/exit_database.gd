class_name ExitDatabase
extends JsonStore

# What looking along each exit of each room showed: data/world/exits.json. MMapper keeps no exit
# descriptions, and they are what doors and connections can be drawn better from (TODO 3.1).
#
#   {"about": ..., "schema": 1, "exits": {
#     "mume:12345": {
#       "north": {"description": "A narrow path winds up the hill.", "with": "look north", "at": "2026-09-29"},
#       "east": {"door": "gate", "closed": "The gate is closed.", "with": "look east", "at": "2026-09-29"}
#     }}}
#
# A room is filed under "mume:<MUME's server id>", the id GMCP Room.Info carries and mobs.json's
# rooms use; the map's external ids are renumbered by the geometry tools and are not used. A room
# MUME gives no id is not filed. Each exit is filed under the map's word for its direction:
#
#   description   the reply to `look <direction>`, verbatim, "You see nothing special." included,
#                 so the exit is not asked again; "" when MUME answered with its prompt alone
#   nothing       true with that empty description: MUME has nothing to show that way (most exits)
#   door          the door's name when Room.Info gave the exit one
#   closed        "The gate is closed.": the door was shut, so the description beyond it is still
#                 to come; not known until it has one
#   none          true when MUME said there is no way there although Room.Info listed one
#   with, at      the command that showed it and the day
#
# An exit is known once it has a description.

const DEFAULT_PATH: String = "res://data/world/exits.json"
## This install's own entries (FEAT.417): never the shipped file.
const LOCAL_PATH: String = "user://play/exits.json"
const ABOUT: String = "What looking along each exit showed, filed by room (mume:<MUME server id>) and direction. Written by Indemma's collector (src/runtime/features/collector.gd, docs/collector.md): description, door, closed, none, nothing, with, at."

func _init() -> void:
	name = "ExitDatabase"
	path = DEFAULT_PATH
	local_path = LOCAL_PATH
	store_name = "exits"
	section = "exits"
	about = ABOUT

static func room_key(server_id: int) -> String:
	return RoomKey.server(str(server_id)) if server_id >= 0 else ""

## What is filed of this exit, or an empty Dictionary.
func filed_exit(room: String, direction: String) -> Dictionary:
	return (entries.get(room, {}) as Dictionary).get(direction, {})

## Whether this exit has a description filed.
func known(room: String, direction: String) -> bool:
	return filed_exit(room, direction).has("description")

## Files the reply to a look along an exit. `kind` is ExamineCapture.reply_kind(text): a closed
## door's reply is kept as `closed`, no way there as `none` with the reply as its description, and
## "nothing" (MUME's prompt alone) as an empty description with `nothing`.
func record(room: String, direction: String, text: String, command: String, door: String = "", kind: String = "") -> void:
	if room.is_empty() or direction.is_empty():
		return
	var rooms: Dictionary = (entries.get(room, {}) as Dictionary).duplicate(true)
	var filed: Dictionary = (rooms.get(direction, {}) as Dictionary).duplicate(true)
	var before: String = JSON.stringify(filed)
	if kind == "closed":
		filed["closed"] = text.left(DESCRIPTION_LIMIT)
	else:
		filed["description"] = text.left(DESCRIPTION_LIMIT)
		if kind == "no-exit":
			filed["none"] = true
		elif kind == "nothing":
			filed["nothing"] = true
	if not door.is_empty():
		filed["door"] = door
	if JSON.stringify(filed) == before:
		return
	filed["with"] = command
	filed["at"] = today()
	rooms[direction] = filed
	entries[room] = rooms
	touch(room)
