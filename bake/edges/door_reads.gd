class_name DoorReads
extends RefCounted

const PATH: String = "res://data/door_reads.json"

static func load_table() -> Dictionary:
	var parsed: Variant = JsonFile.read(PATH) if FileAccess.file_exists(PATH) else null
	return (parsed as Dictionary).get("rooms", {}) if parsed is Dictionary else {}

static func of(table: Dictionary, catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	if catalogue == null or not catalogue.rooms.has(id):
		return {}
	var server: String = str(catalogue.rooms[id].get("server_id", ""))
	var key: String = catalogue.stable_key(id)
	if catalogue.room_of_key(key) != id:
		return {}
	var row: Variant = (table.get(key, {}) as Dictionary).get(direction, null)
	if not row is Array or (row as Array).is_empty():
		return {}
	var cells: Array = row
	return {"kind": str(cells[0]), "look": str(cells[1]) if cells.size() > 1 else "", "material": str(cells[2]) if cells.size() > 2 else "",
		"said": str(cells[3]) if cells.size() > 3 else ""}
