class_name ItemDatabase
extends JsonStore

# What examining the objects in rooms and the items the character carries showed:
# data/items/items.json. The descriptions are what better models, and better places for them,
# come from.
#
#   {"about": ..., "schema": 1, "items": {
#     "line:a wooden chest stands in the corner": {"kind": "object",
#       "line": "A wooden chest stands in the corner.", "description": "...", "keywords": ["chest"],
#       "rooms": ["mume:12345"], "with": "examine chest", "at": "2026-09-29"},
#     "engraved broadsword": {"kind": "carried", "names": ["an engraved broadsword"],
#       "description": "...", "keywords": ["broadsword"], "slots": ["wielded"],
#       "with": "examine broadsword", "at": "2026-09-29"}
#   }}
#
# An object in a room is filed under its line, which is fixed for each kind of object in MUME, as
# "line:" and the line reduced the way MobDatabase reduces a room line (MobDatabase.line_key), with
# the count MUME folds identical objects into ("[ 3]", "[3]") taken off first -- the convention
# mobs.json uses for a line the importer could not name. A carried or worn item is filed under its
# name reduced the way MobDatabase reduces a creature's (MobDatabase.key_of): lower case, no article.
# The same thing lying on the floor and carried is thus filed twice, once by each of the two things
# MUME calls it; nothing is guessed about the two being one.
#
#   description   the reply to `examine <keyword>`, verbatim
#   keywords      the words it answered to
#   rooms         the rooms an object was seen in (at most ROOM_LIMIT), as "mume:<server id>"
#   names         the names a carried item was listed under; slots, the slots it was worn in
#   with, at      the command that showed it and the day ("mumedb" for an entry copied from MumeDB's
#                 archive, data/imports/mumedb, whose page is then its "source")
#   model         written by hand, never by the collector, which keeps it: the item's own model and how it
#                 was made, {"path", "made_with": "meshy", "from": "text"|"image", "at"} (docs/current/assets-and-models.md, "Weapons"); a
#                 weapon's is found through data/weapons.json "models", this records where it came from
#
# An entry is known once it has a description.

const DEFAULT_PATH: String = "res://data/items/items.json"
## This install's own entries (FEAT.417): never the shipped file.
const LOCAL_PATH: String = "user://play/items.json"
const ABOUT: String = "What examining things showed: objects in rooms filed by their room line (line:<reduced line>), carried and worn items by their name (lower case, no article). Written by Indemma's collector (src/runtime/features/collector.gd, docs/collector.md): description, keywords, rooms, names, slots, with, at."
const ROOM_LIMIT: int = 16

func _init() -> void:
	name = "ItemDatabase"
	path = DEFAULT_PATH
	local_path = LOCAL_PATH
	store_name = "items"
	section = "items"
	about = ABOUT

## A room line without the count MUME folds identical objects into: "[ 3] A torch lies here." and
## "A torch lies here. [3]" are "A torch lies here.".
static func unfolded(line: String) -> String:
	var text: String = line.strip_edges()
	if text.begins_with("["):
		var close: int = text.find("]")
		if close > 0 and text.substr(1, close - 1).strip_edges().is_valid_int():
			text = text.substr(close + 1).strip_edges()
	if text.ends_with("]"):
		var open: int = text.rfind("[")
		if open > 0 and text.substr(open + 1, text.length() - open - 2).strip_edges().is_valid_int():
			text = text.left(open).strip_edges()
	return text

## The key of an object lying in a room, by its line.
static func object_key(line: String) -> String:
	var reduced: String = MobDatabase.line_key(unfolded(line))
	return "" if reduced.is_empty() else "line:" + reduced

static func is_object(key: String) -> bool:
	return key.begins_with("line:")

## The key of a carried or worn item, by its name.
static func item_key(item_name: String) -> String:
	return MobDatabase.key_of(item_name)

func known(key: String) -> bool:
	return (entries.get(key, {}) as Dictionary).has("description")

## Files the reply to examining an object lying in `room`.
func record_object(line: String, room: String, word: String, command: String, text: String) -> void:
	var key: String = object_key(line)
	var said: String = ThingWords.of(line, text)
	if key.is_empty() or said.is_empty():
		return
	var entry: Dictionary = (entries.get(key, {}) as Dictionary).duplicate(true)
	entry["kind"] = "object"
	entry["line"] = unfolded(line)
	file_reply(key, entry, word, command, said, room)

## Files the reply to examining an item the character carries or wears; `slot` is where it is
## worn, or "".
func record_item(item_name: String, slot: String, word: String, command: String, text: String) -> void:
	var key: String = item_key(item_name)
	var said: String = ThingWords.of(item_name, text)
	if key.is_empty() or said.is_empty():
		return
	var entry: Dictionary = (entries.get(key, {}) as Dictionary).duplicate(true)
	entry["kind"] = "carried"
	remember(entry, "names", item_name.strip_edges(), 8)
	if not slot.is_empty():
		remember(entry, "slots", slot, 8)
	file_reply(key, entry, word, command, said, "")

func file_reply(key: String, entry: Dictionary, word: String, command: String, text: String, room: String) -> void:
	entry["description"] = text.left(DESCRIPTION_LIMIT)
	entry["with"] = command
	entry["at"] = today()
	remember(entry, "keywords", word, 12)
	if not room.is_empty():
		remember(entry, "rooms", room, ROOM_LIMIT)
	entries[key] = entry
	touch(key)

## An object already known was seen lying in `room`: the room is kept with it, once.
func saw_object(line: String, room: String) -> void:
	var key: String = object_key(line)
	if room.is_empty() or not known(key):
		return
	var entry: Dictionary = entries[key]
	var rooms: Array = entry.get("rooms", [])
	# A full list is left as it is: turning it over would rewrite the file on every meeting.
	if room in rooms or rooms.size() >= ROOM_LIMIT:
		return
	entry = entry.duplicate(true)
	remember(entry, "rooms", room, ROOM_LIMIT)
	entries[key] = entry
	touch(key)
