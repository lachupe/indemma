class_name PlaceFloor
extends RefCounted


const ROCK_FLOOR: String = "CAVERN"
const LAND: Array[String] = ["FIELD", "FOREST", "BRUSH", "HILLS", "MOUNTAINS"]
const DUG: Array[String] = ["CAVERN", "TUNNEL"]
const LAND_NAMES: Dictionary = {"mountains?": "MOUNTAINS", "peaks?": "MOUNTAINS", "crags?": "MOUNTAINS", "cliffs?": "MOUNTAINS",
	"ledges?": "MOUNTAINS", "rocks?": "MOUNTAINS", "ridges?": "MOUNTAINS", "hills?": "HILLS", "slopes?": "HILLS",
	"valley": "HILLS", "forest": "FOREST", "woods?": "FOREST", "meadows?": "FIELD", "fields?": "FIELD", "grass": "FIELD"}

static func terrain_of(catalogue: MapCatalogue, id: String, fallback: String = "FIELD") -> String:
	if catalogue.rock_floors.has(id):
		return ROCK_FLOOR
	var own: String = catalogue.field(id, "terrain", fallback)
	if own != "INDOORS" and not own in Vocab.terrain("water"):
		return own
	var natural: String = natural_terrain(catalogue, id)
	return own if natural.is_empty() else natural

const BUILT_FAMILIES: Array[String] = ["house", "tower", "keep"]

static func built_space(catalogue: MapCatalogue, id: String) -> bool:
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if layout == null or layout.frames == null:
		return false
	var space: StringName = layout.space_of(id)
	if space == MapLayout.WORLD or not layout.family_of(space) in BUILT_FAMILIES or not layout.frames.cells.has(space):
		return false
	var tables: Dictionary = table(catalogue)
	var cells: Dictionary = layout.frames.cells[space]
	for cell: Variant in cells:
		for room: Variant in cells[cell]:
			var other: String = str(room)
			if other != id and catalogue.rooms.has(other) and catalogue.field(other, "terrain") == "INDOORS" \
					and table_terrain(catalogue, tables, other).is_empty():
				return true
	return false

static func table_terrain(catalogue: MapCatalogue, tables: Dictionary, id: String) -> String:
	var found: String = str((tables["plain"] as Dictionary).get(id, ""))
	if found.is_empty() and catalogue.open_skies.has(id):
		found = str((tables["open"] as Dictionary).get(id, ""))
	return found

static func water_terrain(catalogue: MapCatalogue, id: String, fallback: String = "") -> String:
	var own: String = catalogue.field(id, "terrain", fallback)
	if not own in Vocab.terrain("water"):
		return own
	var natural: String = natural_terrain(catalogue, id)
	return own if natural.is_empty() else natural

static func natural_terrain(catalogue: MapCatalogue, id: String) -> String:
	if catalogue == null:
		return ""
	if catalogue.dry_rooms.has(id) and catalogue.field(id, "terrain") in Vocab.terrain("water"):
		return way_land(catalogue, (catalogue.rooms.get(id, {}) as Dictionary).get("exits", {}))
	if catalogue.laid_floors.has(id):
		return ""
	var found: String = table_terrain(catalogue, table(catalogue), id)
	if not found.is_empty() and catalogue.field(id, "terrain") == "INDOORS" and built_space(catalogue, id):
		return ""
	return found

static var _land_name_rules: Array = _land_name_regexes()

static func _land_name_regexes() -> Array:
	var out: Array = []
	for pattern: String in LAND_NAMES:
		out.append([RegEx.create_from_string("\\b(?:%s)\\b" % pattern), LAND_NAMES[pattern]])
	return out

static func table(catalogue: MapCatalogue) -> Dictionary:
	catalogue.place_floor_lock.lock()
	if catalogue.place_floors == null:
		catalogue.place_floors = build(catalogue)
	var found: Dictionary = catalogue.place_floors
	catalogue.place_floor_lock.unlock()
	return found

static func build(catalogue: MapCatalogue) -> Dictionary:
	var built: RegEx = WordLists.rx("place_floor.BUILT_NAME")
	var raised: RegEx = WordLists.rx("place_floor.RAISED_NAME")
	var beside: RegEx = WordLists.rx("place_floor.BESIDE_NAME")
	var names: Array = _land_name_rules
	var found: Dictionary = {}
	var open: Dictionary = {}
	for id: String in catalogue.rooms:
		var room: Dictionary = catalogue.rooms[id]
		var fields: Dictionary = room.get("fields", {})
		var own: String = catalogue.field(id, "terrain")
		if own == "SHALLOW":
			if way_over_water(catalogue, id):
				found[id] = way_land(catalogue, room.get("exits", {}))
			continue
		if not (own == "INDOORS" or (own in DUG and catalogue.field(id, "sundeath") == "SUNDEATH")):
			continue
		if "DEATHTRAP" in (fields.get("loadflag", []) as Array):
			continue
		var natural: String = place_terrain(catalogue, str(room.get("name", "")), room.get("exits", {}), built, names)
		if not natural.is_empty():
			found[id] = natural if own == "INDOORS" else own
			continue
		var name_of_room: String = "" if beside.search(str(room.get("name", "")).to_lower()) != null else str(room.get("name", ""))
		natural = place_terrain(catalogue, name_of_room, room.get("exits", {}), raised, names)
		if not natural.is_empty():
			open[id] = natural if own == "INDOORS" else own
	return {"plain": found, "open": open}


static func way_over_water(catalogue: MapCatalogue, id: String) -> bool:
	if catalogue.field(id, "terrain") != "SHALLOW":
		return false
	var room: Dictionary = catalogue.rooms.get(id, {})
	if WordLists.rx("place_floor.WAY_NAME").search(str(room.get("name", ""))) == null:
		return false
	var road: bool = false
	var exits: Dictionary = room.get("exits", {})
	for side: String in Grid.SIDES:
		var entry: Variant = exits.get(side)
		if entry is Dictionary and "ROAD" in ((entry as Dictionary).get("flags", []) as Array):
			road = true
	return road and WordLists.rx("place_floor.WATER_BELOW").search(catalogue.field(id, "description")) != null

static func way_land(catalogue: MapCatalogue, exits: Dictionary) -> String:
	var counts: Dictionary = {}
	for side: String in Grid.SIDES:
		var entry: Variant = exits.get(side)
		if not entry is Dictionary:
			continue
		for target: Variant in (entry as Dictionary).get("outgoing", []):
			var theirs: String = catalogue.field(str(target), "terrain") if catalogue.rooms.has(str(target)) else ""
			if theirs in LAND:
				counts[theirs] = int(counts.get(theirs, 0)) + 1
	var most: String = "FIELD"
	for terrain: String in LAND:
		if int(counts.get(terrain, 0)) > int(counts.get(most, 0)):
			most = terrain
	return most

static func place_terrain(catalogue: MapCatalogue, name: String, exits: Dictionary, built: RegEx, names: Array) -> String:
	var lower: String = name.to_lower()
	if built.search(lower) != null:
		return ""
	var counts: Dictionary = {}
	var town: int = 0
	for side: String in Grid.SIDES:
		var entry: Variant = exits.get(side)
		if not entry is Dictionary:
			continue
		for target: Variant in (entry as Dictionary).get("outgoing", []):
			if not catalogue.rooms.has(str(target)):
				continue
			var theirs: String = catalogue.field(str(target), "terrain")
			if theirs == "CITY":
				town += 1
			elif theirs in LAND:
				counts[theirs] = int(counts.get(theirs, 0)) + 1
	var land: int = 0
	var most: String = ""
	for terrain: String in LAND:
		var count: int = int(counts.get(terrain, 0))
		land += count
		if count > int(counts.get(most, 0)):
			most = terrain
	if town > land:
		return ""
	if land > 0:
		return most
	for pair: Array in names:
		if (pair[0] as RegEx).search(lower) != null:
			return str(pair[1])
	return "MOUNTAINS"
