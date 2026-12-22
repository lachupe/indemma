class_name ImportedPieces
extends RefCounted

const PATH: String = "res://data/props/imported_pieces.json"
const TABLE: String = "data/props/imported_pieces.json#pieces/"
const HELD: JSON = preload(PATH)
const MARKS: String = "%.?:*#,=|/"
const RECORDER: StringName = &"table_read"

static func _rows() -> Dictionary:
	if HELD == null or not HELD.data is Dictionary:
		return {}
	return (HELD.data as Dictionary).get("pieces", {})

static func escape(text: String) -> String:
	var out: String = ""
	for i: int in text.length():
		var code: int = text.unicode_at(i)
		out += "%%%02X" % code if code < 32 or MARKS.contains(text[i]) else text[i]
	return out if not out.is_empty() else "%"

static func recording() -> bool:
	var loop: MainLoop = Engine.get_main_loop()
	return loop != null and loop.has_method(RECORDER)

static func read(selector: String) -> void:
	Engine.get_main_loop().call(RECORDER, TABLE + selector)

static func names() -> Array:
	if recording():
		read("*")
	return _rows().keys()

static func has(piece: String) -> bool:
	if recording():
		read(escape(piece) + "?")
	return _rows().has(piece)

static func row(piece: String) -> Dictionary:
	if recording():
		read(escape(piece))
	return _rows().get(piece, {})

static func value(piece: String, field: String, default: Variant = null) -> Variant:
	if recording():
		read(escape(piece) + "." + escape(field))
	return (_rows().get(piece, {}) as Dictionary).get(field, default)

static func column(field: String) -> Dictionary:
	if recording():
		read("*." + escape(field))
	var found: Dictionary = {}
	for piece: String in _rows():
		var entry: Dictionary = _rows()[piece]
		if entry.has(field):
			found[piece] = entry[field]
	return found

static func rows() -> Dictionary:
	if recording():
		read("*")
		for piece: String in _rows():
			read(escape(piece))
	return _rows()

static func way_head(piece: String) -> bool:
	return not piece.is_empty() and bool(value(piece, "way_head", false))
