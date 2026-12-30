class_name FixtureTies
extends RefCounted

# FEAT.189 (the user, 2026-11-03): a fixture of the room that the props draw -- a well, a fountain, a rack, a lever, a
# notice board -- is the room-contents object it stands for, and a click on it opens that object's card, as the room
# card's row does. The tie is made when MMapper lists the room (ContainerView.refresh()), from the props' own evidence:
# the props rules read the room's saved contents line by line (RoomProps' contents source, the bake's `rule: contents`),
# and a prop whose evidence is that line is the thing the line names. No name of a kind is read here: FixedObjects says what stays and
# can be acted on, the evidence says which prop it is. A takable thing that is also drawn (room_objects.json also_props,
# a skeleton) is no fixture and stays loot; an inert one (snow, a statue) has nothing to do and is not tied.
#
# A tied prop is picked, outlined and placed for the card as a container is (it joins ContainerView's records with
# `fixture` true); its verbs are the thing card's (ThingCard.thing_verbs(): FixtureVerbs), in the room menu too.

## The fewest characters of a reading's quote that tie it to a line: a few words, not one.
const MIN_QUOTE: int = 12

## A prop from the room's words whose evidence is this line of the saved contents, not yet taken for another object,
## or null. The props layers write a contents line three ways: RoomProps' reading of the room's words gives the line as
## RoomWords has it (lower case, one space); the bake's fill of the contents lines (tools/props_contents.py) "contents: "
## and the line as saved; a place reading quotes words of the sentence, its first or from within (`reading: well "circular
## stone well" (...)` for "A circular stone well has been built here." at the Well, Fornost: FIX.465). All are compared
## as RoomWords normalizes them; a whole line wins over a quote.
static func matching_prop(props: Array[Node3D], used: Array[Node3D], line: String) -> Node3D:
	var wanted: String = RoomWords.normalize(line)
	var quoted: Node3D = null
	for prop: Node3D in props:
		if prop in used:
			continue
		var said: String = RoomWords.normalize(str(prop.get_meta("evidence", "")))
		if said.trim_prefix("contents: ") == wanted:
			return prop
		var quote: String = said.get_slice("\"", 1) if said.count("\"") >= 2 else ""
		if quoted == null and quote.length() >= MIN_QUOTE and wanted.contains(quote):
			quoted = prop
	return quoted

## The records of the listed fixtures that a prop draws: each object that stays and can be acted on (not a container,
## which ContainerView draws itself, not inert), whose line is a prop's evidence. The prop is marked observed and carries
## the object's index for as long as it is listed (ContainerView.clear_shown() takes both off again).
static func tie(objects: Array, props: Array[Node3D], used: Array[Node3D], fixed: FixedObjects, room: String) -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	if fixed == null:
		return records
	for raw: Variant in objects:
		var object: Dictionary = raw if raw is Dictionary else {}
		if object.is_empty() or object.get("container") == true or not fixed.is_fixed(object) or fixed.is_inert(object):
			continue
		var line: String = str(object.get("line", ""))
		var prop: Node3D = matching_prop(props, used, line)
		if prop == null:
			continue
		used.append(prop)
		var index: int = int(object.get("index", -1))
		prop.set_meta("observed", true)
		prop.set_meta("container_index", index)
		records.append({"index": index, "line": line, "keyword": str(object.get("keyword", "")) if object.get("keyword") != null else "",
			"room": room, "node": prop, "matched": true, "fixture": true, "padlock": null, "hidden": [], "added": []})
	return records

## The room menu's items for a tied fixture: its name as the heading, then its verbs (the card's list, a press the
## card's: ThingCard.take_thing(), which puts one with no sure word on the command line) numbered from `first`.
static func menu_entries(object: Dictionary, verbs: Array[Dictionary], first: int) -> Array:
	var entries: Array = [["-", GroundItems.shown_name(object).left(60)]]
	for i: int in range(verbs.size()):
		entries.append([verbs[i]["text"], first + i, not bool(verbs[i]["enabled"])])
	return entries
