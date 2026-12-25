class_name ItemNotes
extends RefCounted

const TABLE: JSON = preload("res://data/items/item_notes.json")
const ARTICLES: PackedStringArray = ["a ", "an ", "the ", "some "]

static func rows() -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(TABLE.data), "notes")

static func unfolded(text: String) -> String:
	var clean: String = text.strip_edges()
	if clean.begins_with("["):
		var close: int = clean.find("]")
		if close > 0 and clean.substr(1, close - 1).strip_edges().is_valid_int():
			clean = clean.substr(close + 1).strip_edges()
	if clean.ends_with("]"):
		var open: int = clean.rfind("[")
		if open > 0 and clean.substr(open + 1, clean.length() - open - 2).strip_edges().is_valid_int():
			clean = clean.left(open).strip_edges()
	return clean

static func strip_ansi(text: String) -> String:
	if not text.contains("\u001b"):
		return text
	var out: String = ""
	var i: int = 0
	var n: int = text.length()
	while i < n:
		if text[i] == "\u001b" and i + 1 < n and text[i + 1] == "[":
			i += 2
			while i < n:
				var code: int = text.unicode_at(i)
				i += 1
				if code >= 0x40 and code <= 0x7e:
					break
			continue
		out += text[i]
		i += 1
	return out

static func key_of(text: String) -> String:
	var clean: String = " ".join(unfolded(strip_ansi(text)).replace("*", " ").split(" ", false)).to_lower()
	while clean.ends_with(".") or clean.ends_with("!"):
		clean = clean.left(clean.length() - 1)
	for article: String in ARTICLES:
		if clean.begins_with(article):
			clean = clean.substr(article.length())
			break
	return clean.strip_edges()

static func entry_for(text: String) -> Dictionary:
	var key: String = key_of(text)
	return TypedRead.dict(rows(), key) if not key.is_empty() else {}

static func note_for(text: String) -> String:
	return TypedRead.text(entry_for(text), "note")

static func source_for(text: String) -> String:
	return TypedRead.text(entry_for(text), "source")

static func entry_for_object(object: Dictionary) -> Dictionary:
	var named: String = TypedRead.text(object, "name")
	if not named.is_empty():
		var by_name: Dictionary = entry_for(named)
		if not by_name.is_empty():
			return by_name
	var line: String = TypedRead.text(object, "line")
	if not line.is_empty():
		var by_line: Dictionary = entry_for(line)
		if not by_line.is_empty():
			return by_line
	return {}

static func note_for_object(object: Dictionary) -> String:
	return TypedRead.text(entry_for_object(object), "note")
