class_name SecretsHidden
extends RefCounted

static func asking(catalogue: MapCatalogue, ask: Callable) -> Variant:
	var kept: RefCounted = catalogue.discovery
	catalogue.discovery = SecretsHidden.new()
	var said: Variant = ask.call()
	catalogue.discovery = kept
	return said

static func known(catalogue: MapCatalogue, ask: Callable) -> Variant:
	var hidden: RefCounted = catalogue.discovery
	catalogue.discovery = null
	var said: Variant = ask.call()
	catalogue.discovery = hidden
	return said

func mapped(_id: String) -> bool:
	return true

func drawn(_id: String) -> bool:
	return true

func secret_unknown(map: MapCatalogue, id: String, direction: String) -> bool:
	if not map.rooms.has(id):
		return false
	var entry: Variant = (map.rooms[id].get("exits", {}) as Dictionary).get(direction)
	return entry is Dictionary and MapPresentation.secret_door(entry)

func exits(map: MapCatalogue, id: String) -> Dictionary:
	var filtered: Dictionary = {}
	for direction: String in map.rooms[id]["exits"]:
		if not secret_unknown(map, id, direction):
			filtered[direction] = map.rooms[id]["exits"][direction]
	return filtered

func known_targets(map: MapCatalogue, id: String, direction: String) -> Array[String]:
	if secret_unknown(map, id, direction):
		return []
	return ExitRule.of_room(map.rooms, id, direction)
