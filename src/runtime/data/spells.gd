class_name Spells
extends RefCounted

const TABLE: JSON = preload("res://data/spells/spells.json")
const NEUTRAL: String = "neutral"

static var _by_word: Dictionary[String, String] = {}

static func rows() -> Dictionary:
	var data: Variant = TABLE.data
	if data is Dictionary:
		return (data as Dictionary).get("spells", {})
	return {}

static func names() -> PackedStringArray:
	var found := PackedStringArray()
	for spell: Variant in rows().keys():
		found.append(str(spell))
	return found

static func named(word: String) -> String:
	if _by_word.is_empty():
		for spell: Variant in rows().keys():
			_by_word[str(spell)] = str(spell)
			for alias: Variant in (rows()[spell] as Dictionary).get("aliases", []):
				_by_word[str(alias)] = str(spell)
	return _by_word.get(word.strip_edges().to_lower(), "")

static func row(word: String) -> Dictionary:
	return rows().get(named(word), {})

static func school_of(word: String) -> String:
	return str(row(word).get("school", NEUTRAL))

static func level_of(word: String) -> int:
	var level: Variant = row(word).get("level", null)
	return int(level) if level is float or level is int else -1

static func class_of(word: String) -> String:
	return str(row(word).get("class", ""))

static func identity(word: String) -> Dictionary:
	return {"spell": named(word), "school": school_of(word), "level": level_of(word)}
