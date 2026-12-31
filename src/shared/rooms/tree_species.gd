class_name TreeSpecies
extends RefCounted
const LapSpy_tree_species = preload("res://tools/lap_spy.gd")

static func room_species(catalogue: MapCatalogue, room_id: String) -> String:
	LapSpy_tree_species.lap("tree_species:5")
	var rows: Variant = NatureKit.tree_trial().get("species", [])
	LapSpy_tree_species.lap("tree_species:6")
	if not rows is Array or (rows as Array).is_empty():
		LapSpy_tree_species.lap("tree_species:7")
		return ""
	LapSpy_tree_species.lap("tree_species:8")
	return read_species(catalogue.room_table.name_of(room_id), catalogue.room_table.field(room_id, "description"), rows)

static func read_species(name: String, description: String, rows: Array) -> String:
	LapSpy_tree_species.lap("tree_species:11")
	var text: String = RoomWords.normalize(name + ". " + description.replace("\n", " "))
	LapSpy_tree_species.lap("tree_species:12")
	var best: String = ""
	LapSpy_tree_species.lap("tree_species:13")
	var at: int = -1
	LapSpy_tree_species.lap("tree_species:14")
	for row: Variant in rows:
		LapSpy_tree_species.lap("tree_species:15")
		if not row is Array or (row as Array).size() < 2:
			LapSpy_tree_species.lap("tree_species:16")
			continue
		LapSpy_tree_species.lap("tree_species:17")
		var hit: RegExMatch = WordLists.compiled("\\b(?:%s)\\b" % str(row[0])).search(text)
		LapSpy_tree_species.lap("tree_species:18")
		if hit != null and (at < 0 or hit.get_start() < at):
			LapSpy_tree_species.lap("tree_species:19")
			at = hit.get_start()
			LapSpy_tree_species.lap("tree_species:20")
			best = str(row[1])
	LapSpy_tree_species.lap("tree_species:21")
	return best

static func region_value(wood: Dictionary, region: String, key: String, otherwise: Variant) -> Variant:
	LapSpy_tree_species.lap("tree_species:24")
	if not NatureKit.is_default_wood(wood) or region.is_empty():
		LapSpy_tree_species.lap("tree_species:25")
		return otherwise
	LapSpy_tree_species.lap("tree_species:26")
	var row: Variant = (NatureKit.tree_trial().get("regions", {}) as Dictionary).get(region, {})
	LapSpy_tree_species.lap("tree_species:27")
	return (row as Dictionary).get(key, otherwise) if row is Dictionary else otherwise

static func tone(wood: Dictionary, region: String, key: String, otherwise: Variant) -> Variant:
	LapSpy_tree_species.lap("tree_species:30")
	if wood.has(key):
		LapSpy_tree_species.lap("tree_species:31")
		return wood[key]
	LapSpy_tree_species.lap("tree_species:32")
	var row: Variant = (NatureKit.tree_trial().get("regions", {}) as Dictionary).get(region, {})
	LapSpy_tree_species.lap("tree_species:33")
	if row is Dictionary and (row as Dictionary).has(key):
		LapSpy_tree_species.lap("tree_species:34")
		return row[key]
	LapSpy_tree_species.lap("tree_species:35")
	return NatureKit.tree_trial().get(key, otherwise)

static func look_trees(wood: Dictionary, region: String, variant: int) -> Variant:
	LapSpy_tree_species.lap("tree_species:38")
	var lines: Dictionary = NatureKit.trial_value(wood, "trees", {})
	LapSpy_tree_species.lap("tree_species:39")
	var look: String = "0" if variant == 2 and not lines.has("2") else str(variant)
	LapSpy_tree_species.lap("tree_species:40")
	return region_value(wood, region, look, lines.get(look, []))

static func look_of(looks: Dictionary, piece: String) -> Array:
	LapSpy_tree_species.lap("tree_species:43")
	var look: String = NatureKit.classic_look(piece)
	LapSpy_tree_species.lap("tree_species:44")
	if look == "2" and not looks.has("2"):
		LapSpy_tree_species.lap("tree_species:45")
		look = "0"
	LapSpy_tree_species.lap("tree_species:46")
	return looks.get(look, [])
