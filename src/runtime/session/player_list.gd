class_name PlayerList
extends RefCounted

const WHO: String = "who"
const WHERE: String = "where"
const COUNT_END: String = " on."
const TITLE_INDENT: int = 4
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
	for line: String in lines:
		var person: Person = where_person(line) if source == WHERE else who_person(line)
		if person != null:
			made.people.append(person)
		elif not line.strip_edges().is_empty():
			others.append(line.strip_edges())
	if made.people.is_empty():
		made.note = "\n".join(others)
		return made
	for line: String in others:
		if line.ends_with(COUNT_END):
			made.note = line
	return made

func names() -> PackedStringArray:
	var out: PackedStringArray = []
	for person: Person in people:
		out.append(person.name)
	return out

static func where_person(line: String) -> Person:
	var dash: int = line.find(" - ")
	if dash <= 0 or line.begins_with(" "):
		return null
	var named: String = line.left(dash).strip_edges()
	return null if named.contains(" ") else person_of(named, line.substr(dash + 3).strip_edges())

static func who_person(line: String) -> Person:
	var rest: String = line.strip_edges()
	var indent: int = line.length() - line.strip_edges(true, false).length()
	var mark: String = ""
	if indent > 0 and not rest.is_empty() and rest[0] in "[<":
		var close: int = rest.find("]" if rest[0] == "[" else ">")
		if close < 0:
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
	made.about = rest.substr(made.name.length()).trim_prefix(",").strip_edges()
	made.mark = mark
	made.state = state
	return made

static func person_of(word: String, about: String) -> Person:
	var named: String = LastTeller.teller(word)
	if named.is_empty() or not word.begins_with(named):
		return null
	var made := Person.new()
	made.name = named
	made.about = about
	return made
