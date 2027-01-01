class_name WayGround
extends RefCounted

## What a room's words say lies under a climb: loose rubble or a face of rock.

## The word rules of what lies under a climb.
const TABLE: String = RockSite.TABLE
## The words that name a way and its direction.
const WORDS: String = "res://data/props/ways.json"
## The way kinds one climbs.
const CLIMBED: Array[String] = ["climb", "hole"]
## The direction of a way from its other room.
const OTHER_END: Dictionary = {"up": "down", "down": "up"}

## The ground under the way `direction` of room `id`, from what both its rooms say of it; "" where it stays as it is.
static func of(catalogue: MapCatalogue, id: String, direction: String) -> String:
	if catalogue == null or not catalogue.room_table.has(id):
		return ""
	var said: PackedStringArray = about(RoomWords.joined(catalogue, id), direction)
	for target: Variant in catalogue.known_outgoing(id, direction):
		if catalogue.room_table.has(str(target)):
			said.append_array(about(RoomWords.joined(catalogue, str(target)), str(OTHER_END[direction])))
	return named(" . ".join(said))

## The sentences of `words` that speak of the way `direction` or of climbing.
static func about(words: String, direction: String) -> PackedStringArray:
	var rules: Dictionary = TypedRead.dict_of(JsonFile.fixed(WORDS))
	var patterns: Array[String] = [TypedRead.text(rules, direction)]
	for row: Variant in TypedRead.arr(rules, "kinds"):
		if TypedRead.text(row as Dictionary, "kind") in CLIMBED:
			patterns.append(TypedRead.text(row as Dictionary, "words"))
	var out := PackedStringArray()
	for sentence: RegExMatch in WordLists.compiled("[^.!?;]+").search_all(words):
		var line: String = sentence.get_string()
		if patterns.any(func(pattern: String) -> bool: return WordLists.compiled(pattern).search(line) != null):
			out.append(line)
	return out

## The first ground the table finds in `said`; "" when something that keeps the way is named or no ground is.
static func named(said: String) -> String:
	var table: Dictionary = TypedRead.dict_of(JsonFile.fixed(TABLE))
	if WordLists.compiled(TypedRead.text(table, "keeps")).search(said) != null:
		return ""
	for row: Variant in TypedRead.arr(table, "grounds"):
		if WordLists.compiled(TypedRead.text(row as Dictionary, "words")).search(said) != null:
			return TypedRead.text(row as Dictionary, "ground")
	return ""
