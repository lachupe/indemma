class_name TableParts
extends RefCounted

const RECORDER: StringName = &"table_read"
const MARKS: String = "%.?:*#,=|/"

static func recording() -> bool:
	var loop: MainLoop = Engine.get_main_loop()
	return loop != null and loop.has_method(RECORDER)

static func read(part: String) -> void:
	Engine.get_main_loop().call(RECORDER, part)

static func escape(text: String) -> String:
	var out: String = ""
	for i: int in text.length():
		var code: int = text.unicode_at(i)
		out += "%%%02X" % code if code < 32 or MARKS.contains(text[i]) else text[i]
	return out if not out.is_empty() else "%"

static func names_of(section: String, rows: Dictionary) -> Array:
	if recording():
		read(section + "/*")
	return rows.keys()

static func has(section: String, rows: Dictionary, key: String) -> bool:
	if recording():
		read(section + "/" + escape(key) + "?")
	return rows.has(key)

static func row_of(section: String, rows: Dictionary, key: String) -> Dictionary:
	if recording():
		read(section + "/" + escape(key))
	var held: Dictionary = rows.get(key, {})
	return held

static func value_of(section: String, rows: Dictionary, key: String, field: String, default: Variant) -> Variant:
	if recording():
		read(section + "/" + escape(key) + "." + escape(field))
	var held: Dictionary = rows.get(key, {})
	return held.get(field, default)

static func column_of(section: String, rows: Dictionary, field: String) -> Dictionary:
	if recording():
		read(section + "/*." + escape(field))
	var found: Dictionary = {}
	for key: String in rows:
		var held: Dictionary = rows[key]
		if held.has(field):
			found[key] = held[field]
	return found

static func whole(section: String, held: Variant) -> Variant:
	if recording():
		read(section)
	return held
