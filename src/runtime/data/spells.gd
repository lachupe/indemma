class_name Spells
extends RefCounted

const TABLE: JSON = preload("res://data/spells/spells.json")
const NEUTRAL: String = "neutral"

static var _by_word: Dictionary[String, String] = {}

static func rows() -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(TABLE.data), "spells")

static func names() -> PackedStringArray:
	var found := PackedStringArray()
	for spell: Variant in rows().keys():
		found.append(str(spell))
	return found

static func named(word: String) -> String:
	if _by_word.is_empty():
		var table: Dictionary = rows()
		for spell: Variant in table.keys():
			_by_word[str(spell)] = str(spell)
			for alias: String in TypedRead.strings(TypedRead.dict(table, spell), "aliases"):
				_by_word[alias] = str(spell)
	return _by_word.get(word.strip_edges().to_lower(), "")

static func row(word: String) -> Dictionary:
	return TypedRead.dict(rows(), named(word))

static func school_of(word: String) -> String:
	return TypedRead.text(row(word), "school", NEUTRAL)

static func level_of(word: String) -> int:
	return TypedRead.int_of(row(word), "level", -1)

static func class_of(word: String) -> String:
	return TypedRead.text(row(word), "class")

static func identity(word: String) -> Dictionary:
	return {"spell": named(word), "school": school_of(word), "level": level_of(word)}
