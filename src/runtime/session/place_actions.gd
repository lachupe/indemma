class_name PlaceActions
extends RefCounted

# Place actions (TODO 8.13 step 6, docs/current/session-and-protocol.md, "Place actions and doors"; the user: "Burn / fireball the icedoor in Unqalome, but
# only if you have the skill", "Use rock on blocked door, but only if you have it", "Etc"): what can be done at one
# door of one room, or at any door in some state, as data. Adding one is a few lines of JSON.
#
# Two layers, read in this order, an entry of the later one replacing the earlier one of the same `id`:
#     res://data/place_actions.json     shipped
#     user://place_actions.json         the player's own, beside the profiles (never written by the game)
#
# An entry:
#     id            its own name
#     where         {"room": "mume:<server id>" or the map's id, or a list of them} or {"any_room": true};
#                   "exit": the direction of the door it is about (without it: the door row's current door);
#                   "door": the door's name, with "door_from": "user-logs" | "user" | "mume" saying how the name is
#                   known. A name with no such word is dropped: MUME forbids a client to fill in a hidden door's name
#                   by itself, so a name stands here only where the player typed it or MUME printed it. An entry of
#                   the user's own layer is the player's word ("user").
#     label         the button's words ("Melt the ice")
#     command       ONE command, with $door (the door's name, MUME's `exit` where none is known), $dir, $spell (the
#                   spell its `requires` names) and $container (where a required item lies). One press sends one
#                   command (MUME's rules on robots, and the user's): a list of several is refused at loading.
#     requires      typed entries, all of which must hold, each yes, no or not known (ActionFacts.meets()):
#                   {"spell": ..}, {"skill": ..}, {"item": ..}, {"mana": N or "spell"}, {"position": ..}, {"not": ..},
#                   {"race": ..}, {"level": N}, {"class": ..}
#     when          the door's state for it to apply: [{"door": "iced"}]; until: the states that end it
#                   ([{"door": "molten"}, {"door": "open"}])
#     alternatives  other ways to the same end, each {label, command, requires} (what it leaves out is the entry's):
#                   the first way the character can use is offered, the others are listed with it
#     unknown       "ask" (offered dim with "?" while its `when` or `requires` is not known; a room's own entry) or
#                   "hide" (a general entry: offered only once the condition was said)
#     source        the citations; without one the entry loads as unverified. verified, added {by, on}, note
#
# offers() answers with plain data; nothing here sends anything. The door row shows an offer as a lit button and the
# smart panel as its row 11, and each is sent only by the player's press.

const SHIPPED: String = "res://data/place_actions.json"
const USER: String = "user://place_actions.json"
## How a door's name in an entry may be known.
const NAME_SOURCES: PackedStringArray = ["user-logs", "user", "mume"]
const ANY_DOOR: String = "exit"
## A door in one of these states is in none of the others.
const SETTLED: PackedStringArray = ["open", "broken", "molten", "locked", "iced", "blocked"]

## The entries of both layers, the shipped ones first, each with its `layer`.
var entries: Array[Dictionary] = []
## What was refused at loading, in words.
var problems: PackedStringArray = []

## Reads the shipped layer and then the user's; a missing user file is no problem.
func load_all(shipped: String = SHIPPED, user: String = USER) -> void:
	entries = []
	problems = []
	load_layer(shipped, "shipped")
	if FileAccess.file_exists(user):
		load_layer(user, "user")

func load_layer(path: String, layer: String) -> int:
	var parsed: Variant = JsonFile.read(path)
	if not parsed is Dictionary:
		problems.append("%s cannot be read" % path)
		return 0
	var taken: int = 0
	for one: Variant in (parsed as Dictionary).get("actions", []):
		if one is Dictionary and add(one as Dictionary, layer):
			taken += 1
	return taken

## Takes one entry in, replacing the one of the same id; false, with the reason in `problems`, where it is refused.
## {"id": .., "disabled": true} only takes the earlier entry away.
func add(given: Dictionary, layer: String = "user") -> bool:
	var entry: Dictionary = given.duplicate(true)
	var id: String = str(entry.get("id", ""))
	if id.is_empty():
		problems.append("an entry without an id")
		return false
	for index: int in range(entries.size() - 1, -1, -1):
		if str(entries[index]["id"]) == id:
			entries.remove_at(index)
	if bool(entry.get("disabled", false)):
		return true
	if entry.get("commands") is Array and not entry.has("command"):
		var several: Array = entry["commands"]
		if several.size() != 1:
			problems.append("%s: one press sends one command, not %d" % [id, several.size()])
			return false
		entry["command"] = str(several[0])
	var ways: Array = [entry] + (entry.get("alternatives", []) as Array)
	for way: Variant in ways:
		var command: String = str((way as Dictionary).get("command", entry.get("command", ""))) if way is Dictionary else ""
		if command.strip_edges().is_empty() or command.contains(";") or command.contains("\n"):
			problems.append("%s: a way needs one command" % id)
			return false
	if str(entry.get("label", "")).is_empty() or not entry.get("where") is Dictionary:
		problems.append("%s: needs a label and a where" % id)
		return false
	entry["layer"] = layer
	var where: Dictionary = entry["where"]
	# A door's name stands only where the entry says how it is known; the player's own layer is the player's word.
	if where.has("door") and not str(where.get("door_from", "user" if layer == "user" else "")) in NAME_SOURCES:
		problems.append("%s: the door's name is dropped, nothing says how it is known" % id)
		where.erase("door")
	var source: Variant = entry.get("source", [])
	if (source is Array and (source as Array).is_empty()) or (source is String and (source as String).is_empty()):
		entry["verified"] = "unverified"
	if not entry.has("unknown"):
		entry["unknown"] = "hide" if bool(where.get("any_room", false)) else "ask"
	entries.append(entry)
	return true

func entry_of(id: String) -> Dictionary:
	for entry: Dictionary in entries:
		if str(entry["id"]) == id:
			return entry
	return {}

## Whether a door's state meets one condition: ActionFacts.YES, NO or UNSAID. A door merely seen shut may be
## locked, iced or blocked for all MUME has said, so that is not known; one in another settled state is a no.
static func door_meets(wanted: String, state: String) -> int:
	if state == wanted:
		return ActionFacts.YES
	if state in SETTLED or wanted in ["open", "closed"] and state in ["open", "closed"]:
		return ActionFacts.NO
	return ActionFacts.UNSAID

static func conditions(list: Variant, state: String) -> int:
	var answer: int = ActionFacts.YES
	if not list is Array:
		return answer
	for one: Variant in list:
		if not one is Dictionary or not (one as Dictionary).has("door"):
			continue
		var said: int = door_meets(str((one as Dictionary)["door"]).to_lower(), state)
		if said == ActionFacts.NO:
			return ActionFacts.NO
		if said == ActionFacts.UNSAID:
			answer = ActionFacts.UNSAID
	return answer

## Whether any of the conditions that end an entry holds.
static func ended(list: Variant, state: String) -> bool:
	if list is Array:
		for one: Variant in list:
			if one is Dictionary and (one as Dictionary).has("door") and str((one as Dictionary)["door"]).to_lower() == state:
				return true
	return false

## The place actions that apply now, the room's own first: each {id, label, command, dir, door, state, sure (its
## condition and its needs are all known to hold: lit), needs (what is not known, in words, for the "?"), also (the
## commands of the other ways the character could use), spell, way (0 for the entry's own, 1.. for an alternative),
## source, verified, layer}. `current` is the door row's current door, which an entry with no `exit` is about;
## `states` gives a door's state where something knows better than the facts (direction -> state: a refusal MUME
## just gave). Nothing is offered where a need is known to be lacking, or where the entry has ended.
func offers(facts: ActionFacts, current: String = "", states: Dictionary = {}) -> Array[Dictionary]:
	var own: Array[Dictionary] = []
	var general: Array[Dictionary] = []
	if facts == null:
		return own
	for entry: Dictionary in entries:
		var where: Dictionary = entry["where"]
		var anywhere: bool = bool(where.get("any_room", false))
		if not anywhere and not in_room(where.get("room"), facts.room_keys):
			continue
		var direction: String = str(where.get("exit", current)).to_lower()
		var door: Dictionary = facts.door(direction)
		# A general entry is about a door the client may name; a room's own entry names its exit itself.
		if direction.is_empty() or (door.is_empty() and not where.has("exit")):
			continue
		var state: String = str(states.get(direction, door.get("state", "unknown")))
		if ended(entry.get("until"), state):
			continue
		var applies: int = conditions(entry.get("when"), state)
		var asks: bool = str(entry["unknown"]) == "ask"
		if applies == ActionFacts.NO or (applies == ActionFacts.UNSAID and not asks):
			continue
		var named: String = str(where.get("door", door.get("name", "")))
		var chosen: Dictionary = {}
		var others: PackedStringArray = []
		var ways: Array = [entry] + (entry.get("alternatives", []) as Array)
		for index: int in range(ways.size()):
			if not ways[index] is Dictionary:
				continue
			var way: Dictionary = ways[index]
			var needs: Dictionary = facts.requires(way.get("requires", entry.get("requires", [])) as Array)
			var answer: int = int(needs["answer"])
			if answer == ActionFacts.NO or (answer == ActionFacts.UNSAID and not asks):
				continue
			var command: String = str(way.get("command", entry["command"])).replace("$spell", str(needs["spell"])) \
				.replace("$container", str(needs["container"])).replace("$door", named if not named.is_empty() else ANY_DOOR) \
				.replace("$dir", direction).replace("  ", " ").strip_edges()
			var sure: bool = answer == ActionFacts.YES and applies == ActionFacts.YES
			# The first way the character can use; one that is only not known gives way to a later one that is known.
			if chosen.is_empty() or (answer == ActionFacts.YES and not bool(chosen["known"])):
				if not chosen.is_empty():
					others.append(str(chosen["command"]))
				chosen = {"id": str(entry["id"]), "label": str(way.get("label", entry["label"])), "command": command,
					"dir": direction, "door": named, "state": state, "sure": sure, "known": answer == ActionFacts.YES,
					"needs": needs["unknown"], "spell": str(needs["spell"]), "way": index,
					"source": way.get("source", entry.get("source", [])), "verified": str(entry.get("verified", "")),
					"note": str(entry.get("note", "")), "layer": str(entry["layer"])}
			else:
				others.append(command)
		if chosen.is_empty():
			continue
		chosen["also"] = others
		(general if anywhere else own).append(chosen)
	return own + general

static func in_room(wanted: Variant, keys: PackedStringArray) -> bool:
	for one: String in ActionModel.one_or_many(wanted):
		if one in keys:
			return true
	return false
