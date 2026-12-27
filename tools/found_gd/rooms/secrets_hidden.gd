class_name SecretsHidden
extends RefCounted

static func asking(catalogue: MapCatalogue, ask: Callable) -> Variant:
	return ask.call(known_by(catalogue, SecretsHidden.new()))

static func known(catalogue: MapCatalogue, ask: Callable) -> Variant:
	return ask.call(known_by(catalogue, null))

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

static func known_by(catalogue: MapCatalogue, knowledge: RefCounted) -> MapCatalogue:
	var other := MapCatalogue.new()
	for property: Dictionary in catalogue.get_property_list():
		var usage: int = property["usage"]
		var field: StringName = property["name"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE and field != &"discovery":
			other.set(field, catalogue.get(field))
	for held: StringName in catalogue.get_meta_list():
		other.set_meta(held, catalogue.get_meta(held))
	other.discovery = knowledge
	return other
