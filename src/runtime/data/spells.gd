class_name Spells
extends RefCounted

const TABLE: JSON = preload("res://data/spells/spells.json")
const NEUTRAL: String = "neutral"
const TARGET: String = "target"
const OTHER: String = "other"
const SELF: String = "self"
const AREA: String = "area"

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

static func family_of(word: String) -> String:
	return TypedRead.text(row(word), "family", OTHER)

static func identity(word: String) -> Dictionary:
	return {"spell": named(word), "school": school_of(word), "level": level_of(word), "family": family_of(word)}
