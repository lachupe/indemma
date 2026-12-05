class_name DoorReads
extends RefCounted
## The room readings' exit rows a door's look is read from (FIX.443): data/door_reads.json, written by tools/readings_exits.py from
## data/world/readings (`exits.<dir>.kind` and `.door`: a gate, a grate, a portcullis, a trapdoor, an archway, a gap in a hedge, a curtain).
## {"rooms": {key: {direction: [kind, look, material, said]}}}, `key` the readings' own ("mume:<server id>", else the room's overlay fingerprint
## key). DoorLook.read_of() reads the row with the door's name; the name wins. Read once per edge owner (EdgeWays).

const PATH: String = "res://data/door_reads.json"

## The table of the file ({key: {direction: [kind, look, material]}}), {} where it is missing; an owner (EdgeWays) reads it once.
static func load_table() -> Dictionary:
	var parsed: Variant = JsonFile.read(PATH) if FileAccess.file_exists(PATH) else null
	return (parsed as Dictionary).get("rooms", {}) if parsed is Dictionary else {}

## The row of room `id`'s exit `direction` in `table` (load_table()): {"kind", "look", "material", "said"}, {} for none. `said` is how the
## reading knows the kind: "stated" where the room's own words name it (DoorLook.described_openly(), ADR 0145).
static func of(table: Dictionary, catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	if catalogue == null or not catalogue.rooms.has(id):
		return {}
	var server: String = str(catalogue.rooms[id].get("server_id", ""))
	# Looked up by the room's key, and the key read back through the map (FIX.915): on a map of another lineage an `mm:` line
	# names no room, never whatever room has that id there.
	var key: String = catalogue.stable_key(id)
	if catalogue.room_of_key(key) != id:
		return {}
	var row: Variant = (table.get(key, {}) as Dictionary).get(direction, null)
	if not row is Array or (row as Array).is_empty():
		return {}
	var cells: Array = row
	return {"kind": str(cells[0]), "look": str(cells[1]) if cells.size() > 1 else "", "material": str(cells[2]) if cells.size() > 2 else "",
		"said": str(cells[3]) if cells.size() > 3 else ""}
