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

func way_unknown(map: MapCatalogue, id: String, direction: String) -> bool:
	if not map.room_table.has(id):
		return false
	var entry: Variant = map.room_table.exits(id).get(direction)
	return entry is Dictionary and MapPresentation.secret_door(entry)

func exits(map: MapCatalogue, id: String) -> Dictionary:
	var filtered: Dictionary = {}
	for direction: String in map.room_table.exits(id):
		if not way_unknown(map, id, direction):
			filtered[direction] = map.room_table.exit_of(id, direction)
	return filtered

func known_targets(map: MapCatalogue, id: String, direction: String) -> Array[String]:
	if way_unknown(map, id, direction):
		return []
	return map.room_table.leads(id, direction)

func known_outgoing(map: MapCatalogue, id: String, direction: String) -> Array[String]:
	if way_unknown(map, id, direction):
		return []
	return map.room_table.outgoing(id, direction)
