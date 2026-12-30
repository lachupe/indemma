class_name PlaceFloor
extends RefCounted


const ROCK_FLOOR: String = "CAVERN"
const LAND: Array[String] = ["FIELD", "FOREST", "BRUSH", "HILLS", "MOUNTAINS"]
const DUG: Array[String] = ["CAVERN", "TUNNEL"]
const LAND_NAMES: Dictionary = {"mountains?": "MOUNTAINS", "peaks?": "MOUNTAINS", "crags?": "MOUNTAINS", "cliffs?": "MOUNTAINS",
	"ledges?": "MOUNTAINS", "rocks?": "MOUNTAINS", "ridges?": "MOUNTAINS", "hills?": "HILLS", "slopes?": "HILLS",
	"valley": "HILLS", "forest": "FOREST", "woods?": "FOREST", "meadows?": "FIELD", "fields?": "FIELD", "grass": "FIELD"}

static func terrain_of(catalogue: MapCatalogue, id: String, fallback: String = "FIELD") -> String:
	var own: String = catalogue.field(id, "terrain", fallback)
	if laid_wet(catalogue, id):
		return "WATER"
	if catalogue.rock_floors.has(id) and (not own in Vocab.terrain("water_and_under") or not natural_terrain(catalogue, id).is_empty()):
		return ROCK_FLOOR
	if own != "INDOORS" and own != CITY and not own in Vocab.terrain("water"):
		return own
	var natural: String = natural_terrain(catalogue, id)
	return own if natural.is_empty() else natural

const CITY: String = "CITY"
const LAWN: String = "FIELD"
const WOOD_CITY_LEAST: int = 3

static func city_lawn(catalogue: MapCatalogue, id: String) -> bool:
	var layout: MapLayout = catalogue.layout
	if catalogue.field(id, "terrain") != CITY or layout == null or layout.frames == null:
		return false
	var space: StringName = layout.space_of(id)
	if space == MapLayout.WORLD or not layout.frames.cells.has(space):
		return false
	var city: int = 0
	var wood: int = 0
	var cells: Dictionary = layout.frames.cells[space]
	for cell: Variant in cells:
		for room: Variant in cells[cell]:
			var other: String = str(room)
			if not catalogue.room_table.has(other):
				continue
			var terrain: String = catalogue.field(other, "terrain")
			city += int(terrain == CITY)
			wood += int(terrain == "FOREST")
	return city >= WOOD_CITY_LEAST and wood > city \
		and WordLists.rx("place_floor.WOOD_CITY_BUILT").search(catalogue.room_table.name_of(id).to_lower()) == null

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
			if other != id and catalogue.room_table.has(other) and catalogue.field(other, "terrain") == "INDOORS" \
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
	if laid_wet(catalogue, id):
		return "WATER"
	if own != CITY and not own in Vocab.terrain("water"):
		return own
	var natural: String = natural_terrain(catalogue, id)
	return own if natural.is_empty() else natural

static func laid_wet(catalogue: MapCatalogue, id: String) -> bool:
	return catalogue.dry_rooms.get(id, "") == "water" and not catalogue.field(id, "terrain") in Vocab.terrain("water")

static func natural_terrain(catalogue: MapCatalogue, id: String) -> String:
	if catalogue == null:
		return ""
	if laid_wet(catalogue, id):
		return ""
	if catalogue.dry_rooms.get(id, "") in ["land", "bed"] and catalogue.field(id, "terrain") in Vocab.terrain("water"):
		return way_land(catalogue, id)
	if catalogue.laid_floors.has(id):
		return ""
	if city_lawn(catalogue, id):
		return LAWN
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
	for id: String in catalogue.room_table.ids():
		var name: String = catalogue.room_table.name_of(id)
		var own: String = catalogue.field(id, "terrain")
		if own == "SHALLOW":
			if way_over_water(catalogue, id):
				found[id] = way_land(catalogue, id)
			continue
		if not (own == "INDOORS" or (own in DUG and catalogue.field(id, "sundeath") == "SUNDEATH")):
			continue
		if "DEATHTRAP" in catalogue.room_table.values(id, "loadflag"):
			continue
		var natural: String = place_terrain(catalogue, name, id, built, names)
		if not natural.is_empty():
			found[id] = natural if own == "INDOORS" else own
			continue
		var name_of_room: String = "" if beside.search(name.to_lower()) != null else name
		natural = place_terrain(catalogue, name_of_room, id, raised, names)
		if not natural.is_empty():
			open[id] = natural if own == "INDOORS" else own
	return {"plain": found, "open": open}


static func way_over_water(catalogue: MapCatalogue, id: String) -> bool:
	if catalogue.field(id, "terrain") != "SHALLOW":
		return false
	if WordLists.rx("place_floor.WAY_NAME").search(catalogue.room_table.name_of(id)) == null:
		return false
	var road: bool = false
	var exits: Dictionary = catalogue.room_table.exits(id)
	for side: String in Grid.SIDES:
		var entry: Variant = exits.get(side)
		if entry is Dictionary and "ROAD" in ((entry as Dictionary).get("flags", []) as Array):
			road = true
	return road and WordLists.rx("place_floor.WATER_BELOW").search(catalogue.field(id, "description")) != null

static func way_land(catalogue: MapCatalogue, id: String) -> String:
	var counts: Dictionary = {}
	for side: String in Grid.SIDES:
		for target: String in catalogue.room_table.outgoing(id, side):
			var theirs: String = catalogue.room_table.field(target, "terrain")
			if theirs in LAND:
				counts[theirs] = int(counts.get(theirs, 0)) + 1
	var most: String = "FIELD"
	for terrain: String in LAND:
		if int(counts.get(terrain, 0)) > int(counts.get(most, 0)):
			most = terrain
	return most

static func place_terrain(catalogue: MapCatalogue, name: String, id: String, built: RegEx, names: Array) -> String:
	var lower: String = name.to_lower()
	if built.search(lower) != null:
		return ""
	var counts: Dictionary = {}
	var town: int = 0
	for side: String in Grid.SIDES:
		for target: String in catalogue.room_table.outgoing(id, side):
			var theirs: String = catalogue.room_table.field(target, "terrain")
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
