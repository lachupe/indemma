class_name PlayerList
extends RefCounted

const WHO: String = "who"
const WHERE: String = "where"
const COUNT_END: String = " on."
const TITLE_INDENT: int = 4
const MARK_CLOSE: int = 4
const WHERE_HEADS: PackedStringArray = ["Player", "Distance", "Direction", "Room"]
const STATES: PackedStringArray = ["Idle", "Linkless"]

class Person:
	var name: String = ""
	var about: String = ""
	var mark: String = ""
	var state: String = ""

var people: Array[Person] = []
var note: String = ""

static func read(lines: PackedStringArray, source: String) -> PlayerList:
	var made := PlayerList.new()
	var others: PackedStringArray = []
	var columns: PackedInt32Array = []
	for line: String in lines:
		if source == WHERE and columns.is_empty():
			columns = where_columns(line)
			if not columns.is_empty():
				continue
		var person: Person = where_person(line, columns) if source == WHERE else who_person(line)
		if person != null:
			made.people.append(person)
		elif not line.strip_edges().is_empty():
			others.append(line.strip_edges())
	if made.people.is_empty():
		made.note = "\n".join(others)
		return made
	var counts: PackedStringArray = []
	for line: String in others:
		if line.ends_with(COUNT_END) or line.left(1).is_valid_int():
			counts.append(line)
	made.note = "\n".join(counts)
	return made

func names() -> PackedStringArray:
	var out: PackedStringArray = []
	for person: Person in people:
		out.append(person.name)
	return out

static func where_columns(line: String) -> PackedInt32Array:
	var columns: PackedInt32Array = []
	for head: String in WHERE_HEADS:
		var at: int = line.find(head)
		if at < 0 or (columns.is_empty() and at != 0) or (not columns.is_empty() and at <= columns[-1]):
			return []
		columns.append(at)
	return columns

static func where_person(line: String, columns: PackedInt32Array) -> Person:
	if columns.is_empty() or line.length() <= columns[-1]:
		return null
	var named: String = line.left(columns[1]).strip_edges()
	var made: Person = null if named.contains(" ") else person_of(named, "")
	if made == null:
		return null
	var distance: String = line.substr(columns[1], columns[2] - columns[1]).strip_edges()
	var direction: String = line.substr(columns[2], columns[3] - columns[2]).strip_edges().to_lower()
	made.about = line.substr(columns[3]).strip_edges()
	made.state = distance if direction.is_empty() else "%s, %s" % [distance, direction]
	return made

static func who_person(line: String) -> Person:
	var rest: String = line.strip_edges()
	var indent: int = line.length() - line.strip_edges(true, false).length()
	var mark: String = ""
	if not rest.is_empty() and rest[0] in "[<":
		var close: int = rest.find("]" if rest[0] == "[" else ">")
		if close < 0 or indent + close != MARK_CLOSE:
			return null
		mark = rest.substr(1, close - 1).strip_edges()
		rest = rest.substr(close + 1).strip_edges()
	elif indent < TITLE_INDENT:
		return null
	var state: String = ""
	for word: String in STATES:
		if rest.ends_with("(%s)" % word):
			state = word
			rest = rest.trim_suffix("(%s)" % word).strip_edges()
	var made: Person = person_of(rest.get_slice(" ", 0), "")
	if made == null:
		return null
	made.about = rest.substr(made.name.length()).trim_prefix(",").strip_edges().trim_prefix("- ")
	made.mark = mark
	made.state = state
	return made

static func person_of(word: String, about: String) -> Person:
	var named: String = LastTeller.teller(word)
	if named.is_empty() or not word.begins_with(named) or named[0].to_upper() == named[0].to_lower():
		return null
	var made := Person.new()
	made.name = named
	made.about = about
	return made
