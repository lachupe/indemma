class_name WayGround
extends RefCounted

const TABLE: String = "res://data/props/way_grounds.json"
const WORDS: String = "res://data/props/ways.json"
const CLIMBED: Array[String] = ["climb", "hole"]
const OTHER_END: Dictionary = {"up": "down", "down": "up"}

static func of(catalogue: MapCatalogue, id: String, direction: String) -> String:
	if catalogue == null or not catalogue.room_table.has(id):
		return ""
	var said: PackedStringArray = about(RoomWords.joined(catalogue, id), direction)
	for target: Variant in catalogue.known_outgoing(id, direction):
		if catalogue.room_table.has(str(target)):
			said.append_array(about(RoomWords.joined(catalogue, str(target)), str(OTHER_END[direction])))
	return named(" . ".join(said))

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

static func named(said: String) -> String:
	var table: Dictionary = TypedRead.dict_of(JsonFile.fixed(TABLE))
	if WordLists.compiled(TypedRead.text(table, "keeps")).search(said) != null:
		return ""
	for row: Variant in TypedRead.arr(table, "grounds"):
		if WordLists.compiled(TypedRead.text(row as Dictionary, "words")).search(said) != null:
			return TypedRead.text(row as Dictionary, "ground")
	return ""
