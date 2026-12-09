class_name ServiceAddresses
extends RefCounted


const FILE: String = "res://data/services.json"


static func url(name: String) -> String:
	var text: String = FileAccess.get_file_as_string(FILE)
	if text.is_empty():
		return ""
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return ""
	var table: Dictionary = parsed
	return str(table.get(name, ""))
