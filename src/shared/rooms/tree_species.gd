class_name TreeSpecies
extends RefCounted

static func room_species(catalogue: MapCatalogue, room_id: String) -> String:
	var rows: Variant = NatureKit.tree_trial().get("species", [])
	if not rows is Array or (rows as Array).is_empty():
		return ""
	var room: Dictionary = catalogue.rooms.get(room_id, {})
	return read_species(str(room.get("name", "")), MapCatalogue.first_field(room, "description"), rows)

static func read_species(name: String, description: String, rows: Array) -> String:
	var text: String = RoomWords.normalize(name + ". " + description.replace("\n", " "))
	var best: String = ""
	var at: int = -1
	for row: Variant in rows:
		if not row is Array or (row as Array).size() < 2:
			continue
		var hit: RegExMatch = WordLists.compiled("\\b(?:%s)\\b" % str(row[0])).search(text)
		if hit != null and (at < 0 or hit.get_start() < at):
			at = hit.get_start()
			best = str(row[1])
	return best

static func region_value(wood: Dictionary, region: String, key: String, otherwise: Variant) -> Variant:
	if not NatureKit.is_default_wood(wood) or region.is_empty():
		return otherwise
	var row: Variant = (NatureKit.tree_trial().get("regions", {}) as Dictionary).get(region, {})
	return (row as Dictionary).get(key, otherwise) if row is Dictionary else otherwise

static func tone(wood: Dictionary, region: String, key: String, otherwise: Variant) -> Variant:
	if wood.has(key):
		return wood[key]
	var row: Variant = (NatureKit.tree_trial().get("regions", {}) as Dictionary).get(region, {})
	if row is Dictionary and (row as Dictionary).has(key):
		return row[key]
	return NatureKit.tree_trial().get(key, otherwise)

static func look_trees(wood: Dictionary, region: String, variant: int) -> Variant:
	var lines: Dictionary = NatureKit.trial_value(wood, "trees", {})
	var look: String = "0" if variant == 2 and not lines.has("2") else str(variant)
	return region_value(wood, region, look, lines.get(look, []))

static func look_of(looks: Dictionary, piece: String) -> Array:
	var look: String = NatureKit.classic_look(piece)
	if look == "2" and not looks.has("2"):
		look = "0"
	return looks.get(look, [])
