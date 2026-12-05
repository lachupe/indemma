class_name PlaceFloor
extends RefCounted

# The floor follows the PLACE KIND, not the map's terrain alone (the user, 2026-10-17/18, of 8551 Below a Ledge, which MMapper calls
# INDOORS and was paved like a hall on a slab: "It is indoors, but this means some sort of rock, under rock cave etc." ... "Make it
# simple rocky room."). A room the map calls INDOORS is a built floor only in a settlement or a building: its name names a built thing
# (BUILT_NAME: tower, wall, roof, house, yard, hall, ...), or more of its compass ways lead to a town's rooms (CITY) than to the land,
# or the layout holds it in a building's space (BUILT_FAMILIES: a house, a tower, a keep) one of whose rooms is built so (built_space(),
# FIX.653). Its neighbours are not read. Anywhere else INDOORS means under rock or sheltered: a natural place, its floor the
# land's -- the terrain most of its ways lead to (LAND), else the one its name says (LAND_NAMES), else rock (MOUNTAINS) -- laid, coloured
# and dressed as theirs (GroundEdges.ground_type(), GroundModel.room_ground(),
# MapOverlay.resolve(), MapRoomView), on the surface with no plate (GroundHeight.built_floor()). A cavern's or a tunnel's room the sun
# reaches (a mouth in the open) is natural ground the same way, keeping its own terrain. Its sky and walls are the rules' as before.
# Under the open sky (the overlay's stated `sky`, MapCatalogue.open_skies) only a name of a thing off the ground (RAISED_NAME) keeps the
# floor built (FIX.266). The bake reads this rule's table, not a copy of it (bake/steps/bake_facts.gd `natural`, fine.natural_places(); BAKE.5). Read once per catalogue, kept on it (MapCatalogue.place_floors:
# terrain_of() runs on the build's threads); the frame is asked each time (natural_terrain()).

## The terrain of a room whose walls are stated natural rock (MapCatalogue.rock_floors): a cavern's floor, never a street's paving or
## a people's tiles (FIX.537, ADR 0166: the Blue Mountains' great cavern in rough natural rock, its floor paved before).
const ROCK_FLOOR: String = "CAVERN"
## The terrains of the land a natural place takes its floor from.
const LAND: Array[String] = ["FIELD", "FOREST", "BRUSH", "HILLS", "MOUNTAINS"]
## The dug terrains whose room is natural ground where the sun reaches it (a cave's mouth in the open).
const DUG: Array[String] = ["CAVERN", "TUNNEL"]
# Words of a name that make a room a built thing or a place off the ground, never a natural place.
# (the list: data/vocab/room_words.json, "place_floor.BUILT_NAME")
# The words of BUILT_NAME for a thing off the ground, afloat or the top of a structure: under any sky its floor is built. The rest (a
# house, a hut, a farm, a pen, a yard, a garden ...) is a building or an enclosure on the ground; a room the overlay states under the
# open sky (MapCatalogue.open_skies: a roofless ruin, a pen or a fold in the open) stands on the land itself, a natural place (FIX.266,
# MAPEDIT.91: 8343 Animal Pen, held as a flat floor plate over an 18 unit drop).
# (the list: data/vocab/room_words.json, "place_floor.RAISED_NAME")
# A name that puts the room before, outside or below a thing (Before the Castle Gate, Beneath the Tower) names what stands beside it:
# under the open sky such a room is ground, whatever that thing is (FIX.266's rule, 2026-11-24 at 5049).
# (the list: data/vocab/room_words.json, "place_floor.BESIDE_NAME")
## Words of a name that name the land, and the terrain each gives where no way says.
const LAND_NAMES: Dictionary = {"mountains?": "MOUNTAINS", "peaks?": "MOUNTAINS", "crags?": "MOUNTAINS", "cliffs?": "MOUNTAINS",
	"ledges?": "MOUNTAINS", "rocks?": "MOUNTAINS", "ridges?": "MOUNTAINS", "hills?": "HILLS", "slopes?": "HILLS",
	"valley": "HILLS", "forest": "FOREST", "woods?": "FOREST", "meadows?": "FIELD", "fields?": "FIELD", "grass": "FIELD"}

## The terrain a room's floor is laid as: a natural place's land (natural_terrain()), else the map's.
static func terrain_of(catalogue: MapCatalogue, id: String, fallback: String = "FIELD") -> String:
	# walls stated natural rock (MapCatalogue.rock_floors, FIX.537): the floor is the rock's, a cavern's, whatever the map calls the
	# room. A look only: not a natural place (natural_terrain()), so the room keeps its storey and is not laid on the land.
	if catalogue.rock_floors.has(id):
		return ROCK_FLOOR
	var own: String = catalogue.field(id, "terrain", fallback)
	if own != "INDOORS" and own != "SHALLOW":
		return own
	var natural: String = natural_terrain(catalogue, id)
	return own if natural.is_empty() else natural

## The families of the spaces whose rooms are one building (FEAT.83's records: MapLayout.family_of()). FIX.653 (decided by Fable,
## 2026-11-26, after ADR 0104's one dressing a complex): the found house A Musty Old Room 6164 drew its Dusty Hallway 6165 on a field
## and its Caravanserai and Antechamber on mountain rock, their names not in BUILT_NAME, while its Musty Old Room and Cozy Bedroom were
## paved. A room of such a space has a built floor when any room of the same space has one by the room rule (its name, its town): the
## complex takes one floor. A space none of whose rooms is built by its name (a Rotting Stump, a Mossy Den, Under the Mound, a hornets'
## nest the found rule calls a house) keeps every room natural, as a cave, a patch or a natural place does. Since FIX.664 the found rule
## calls such a place a den (FoundFamily), which is no family here.
const BUILT_FAMILIES: Array[String] = ["house", "tower", "keep"]

## Whether the layout holds room `id` in a building's space (BUILT_FAMILIES) with a room built by the room rule: its floor is built
## too. Read each time, as the frame is (the table is the map's alone); false with no layout or before its spaces are made.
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

## The land the room rule alone (the table and the open skies) lays room `id`'s floor as, "" where it is built.
static func table_terrain(catalogue: MapCatalogue, tables: Dictionary, id: String) -> String:
	var found: String = str((tables["plain"] as Dictionary).get(id, ""))
	if found.is_empty() and catalogue.open_skies.has(id):
		found = str((tables["open"] as Dictionary).get(id, ""))
	return found

## The land a natural place's floor is (the header), "" for every other room.
static func natural_terrain(catalogue: MapCatalogue, id: String) -> String:
	if catalogue == null:
		return ""
	var found: String = table_terrain(catalogue, table(catalogue), id)
	# a room of a building's space with a built room (built_space(), FIX.653) is built, whatever its name
	if not found.is_empty() and catalogue.field(id, "terrain") == "INDOORS" and built_space(catalogue, id):
		return ""
	return found

## {"plain": {id: terrain} of the natural places, "open": {id: terrain} of the rooms that are natural places under the open sky
## (a built name that names nothing off the ground, RAISED_NAME)}.
## LAND_NAMES' words, each compiled once at class load: [[RegEx, terrain], ...].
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
		# a way over the water the map calls SHALLOW (way_over_water(): 7658 A Washed-out Trail) is the land's
		if own == "SHALLOW":
			if way_over_water(catalogue, id):
				found[id] = way_land(catalogue, room.get("exits", {}))
			continue
		# INDOORS anywhere; a cavern's or a tunnel's room only where the sun reaches it (a mouth in the open)
		if not (own == "INDOORS" or (own in DUG and catalogue.field(id, "sundeath") == "SUNDEATH")):
			continue
		if "DEATHTRAP" in (fields.get("loadflag", []) as Array):
			continue
		var natural: String = place_terrain(catalogue, str(room.get("name", "")), room.get("exits", {}), built, names)
		if not natural.is_empty():
			found[id] = natural if own == "INDOORS" else own
			continue
		# a name that puts the room before, outside or below a thing (BESIDE_NAME: Before the Castle Gate, 5049) names what stands beside
		# it, not the room: under the open sky it is ground whatever the thing is
		var name_of_room: String = "" if beside.search(str(room.get("name", "")).to_lower()) != null else str(room.get("name", ""))
		natural = place_terrain(catalogue, name_of_room, room.get("exits", {}), raised, names)
		if not natural.is_empty():
			open[id] = natural if own == "INDOORS" else own
	return {"plain": found, "open": open}

# A way over the water the map calls SHALLOW (FIX.297; the user at 7658 A Washed-out Trail, 2026-10-25: "The trail is affected by some
# water but goes squarish. Why?"; its words: "the northwest edge has been completely washed down into the river far below"): its name
# names a way (WAY_NAME), a compass way out of it is a road, and its words put the water below it or the way washed out (WATER_BELOW).
# Its floor is the land's, no room of water (the bake made it a pond of its own cell). On the shipped map it is 7658 only (the marsh's wet paths name no water below).
# (the list: data/vocab/room_words.json, "place_floor.WAY_NAME")
# (the list: data/vocab/room_words.json, "place_floor.WATER_BELOW")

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

## The land a way over the water is: the terrain most of its compass ways lead to (LAND), else FIELD.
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

## The land an INDOORS room of `name` with `exits` (the catalogue's) is a natural place of, "" where its floor is built: its name
## names a built thing, or it stands in a settlement (more of its compass ways lead to a town's rooms, CITY, than to the land).
## Elsewhere INDOORS is under rock or sheltered, and the floor is the land the most of its ways lead to, else the one its name says,
## else rock (MOUNTAINS).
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
