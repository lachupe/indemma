class_name Spells
extends RefCounted

const TABLE: JSON = preload("res://data/spells/spells.json")
const NEUTRAL: String = "neutral"
const TARGET: String = "target"
const SELF: String = "self"
const AREA: String = "area"
const GROUPS: PackedStringArray = ["light", "shadow", "fire", "lightning", "frost", "earth", "force", "bane", "mind",
	"ward", "mend", "sight", "travel", "make"]
const OTHER: String = "other"

static func rows() -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(TABLE.data), "spells")

static func names() -> PackedStringArray:
	var found := PackedStringArray()
	for spell: Variant in rows().keys():
		found.append(str(spell))
	return found

static func named(word: String) -> String:
	var wanted: String = word.strip_edges().to_lower()
	var table: Dictionary = rows()
	if table.has(wanted):
		return wanted
	for spell: Variant in table.keys():
		if wanted in TypedRead.strings(TypedRead.dict(table, spell), "aliases"):
			return str(spell)
	return ""

static func row(word: String) -> Dictionary:
	return TypedRead.dict(rows(), named(word))

static func school_of(word: String) -> String:
	return TypedRead.text(row(word), "school", NEUTRAL)

static func level_of(word: String) -> int:
	return TypedRead.int_of(row(word), "level", -1)

static func class_of(word: String) -> String:
	return TypedRead.text(row(word), "class")

static func aim_of(word: String) -> String:
	return TypedRead.text(row(word), "aim", TARGET)

static func group_of(word: String) -> String:
	return TypedRead.text(row(word), "group", OTHER)

static func shaman_level_of(word: String) -> int:
	return TypedRead.int_of(row(word), "shaman", -1)

static func words_of(word: String) -> String:
	return TypedRead.text(row(word), "words")

static func by_words(words: String) -> String:
	var wanted: String = words.strip_edges().to_lower()
	if wanted.is_empty():
		return ""
	var table: Dictionary = rows()
	for spell: Variant in table.keys():
		if TypedRead.text(TypedRead.dict(table, spell), "words") == wanted:
			return str(spell)
	return ""

static func cast_line_spell(line: String) -> String:
	var clean: String = line.strip_edges()
	var marker: int = clean.find(" utters the word")
	if marker <= 0:
		return ""
	var lead: String = clean.left(marker)
	if lead.contains("'") or lead.contains("\""):
		return ""
	var open: int = clean.find("'", marker)
	if open < 0:
		return ""
	var close: int = clean.find("'", open + 1)
	if close <= open + 1:
		return ""
	var tail: String = clean.substr(close + 1).strip_edges()
	if not tail.is_empty() and tail != "." and tail != "!":
		return ""
	return by_words(clean.substr(open + 1, close - open - 1))

static func identity(word: String) -> Dictionary:
	return {"spell": named(word), "school": school_of(word), "level": level_of(word), "group": group_of(word),
		"class": class_of(word)}
