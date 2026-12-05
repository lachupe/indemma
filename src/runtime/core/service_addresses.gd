class_name ServiceAddresses
extends RefCounted

# The project's web services (the Worker that takes players' finds and map requests, the releases Worker): one file,
# res://data/services.json, the owner (docs/contracts/facts.json row service.addresses). Tools read the same file
# through tools/service_addresses.py.

const FILE: String = "res://data/services.json"


## The address named `name` in data/services.json ("uploads", "releases"), or "" when the file or the name is missing.
static func url(name: String) -> String:
	var text: String = FileAccess.get_file_as_string(FILE)
	if text.is_empty():
		return ""
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return ""
	var table: Dictionary = parsed
	return str(table.get(name, ""))
