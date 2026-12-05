class_name MapBuildings
extends RefCounted

# Which rooms are the inside of one building.
#
# A city is drawn as rooms side by side, and a shop is one of those rooms: the map gives an
# interior its own cell beside the street it opens onto. So nothing has to invent where a
# building stands -- the interior cells are its footprint, and what is missing is only the
# lid over them.
#
# Rooms are grouped by their exits, not by touching. Two interiors in neighbouring cells
# with no way between them are two buildings sharing a party wall, which is what a row of
# shops is; grouping by adjacency instead puts the Prancing Pony, a hillside burrow and a
# stable under one roof because they happen to be in a line.
#
# Every roofed group has a lid, whatever its size, and the window takes it off while the
# character is inside (the user, 2026-10-15): a keep is walked through from inside and seen
# roofed from outside. Until then a building was a small thing with a street outside it, and
# a group past `house_max_rooms` or with no way out into the open had none. Caves never
# qualify at all: membership is the roofed sky from MapLighting, and rock is a sky of its own;
# nor does a group whose ways lead only into rock (under_rock()).
#
# The index is lazy and remembers what it finds. A window holds about a hundred rooms and
# asks about each of them once; the whole map is never walked.

var catalogue: MapCatalogue
var overlay: MapOverlay
## Room id -> the building it belongs to, or "" for none. Every room asked about is here.
var _keys: Dictionary[String, String] = {}
## Building key -> {"rooms", "cells", "anchor", "ridge_x"}.
var _buildings: Dictionary[String, Dictionary] = {}

## Starts over for a map and an overlay. The window does this whenever it is rebuilt after the
## overlay changed, and a stated sky can move a pocket of rooms under rock or out from under
## it, so the pockets MapLighting remembers are forgotten here too, before anything asks
## which rooms are roofed.
func configure(map_data: MapCatalogue, visual_data: MapOverlay) -> void:
	catalogue = map_data
	overlay = visual_data
	_keys.clear()
	_buildings.clear()
	_rock.clear()
	RoomSky.forget_pockets()

## Whether a room is the kind of space a building is made of.
##
## The sky answers it: a room under a roof is somebody's, a room under rock is not, and a
## street is neither. `building` in an overlay overrules that either way, for the cellar
## that reads as a delving and the delving that reads as a cellar.
## Forgets which rooms make up each building, for when the rooms drawn change (Discovery mode): the
## map, the overlay and the skies stay as they are, and so does what MapLighting worked out of them.
func forget_buildings() -> void:
	_keys.clear()
	_buildings.clear()
	_rock.clear()

static func encloses(catalogue_data: MapCatalogue, overlay_data: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	var stated: Variant = overlay_data.resolve(catalogue_data, id).get("building", null)
	if stated is bool:
		return stated
	return RoomSky.look_sky_of(catalogue_data, overlay_data, id, layout) == RoomSky.ROOFED

## What stands on the side between two rooms beside each other that a way without a door joins, where no
## hand said what the side is: "stone", a wall of the building's stone with the way through it as an
## opening, or "" for nothing (MapPresentation.boundary(), which asks only then).
##
## - Between two rooms of one building under different names: they are two rooms, and with no wall
##   between them they read as one. The Loft and the Attic over the Abandoned Farmhouse (982, 17692) were
##   given such a partition by hand first (data/overlays/readings.json, 2026-09-26); this is that for every
##   building (TODO 5.6). Rooms of one name are one hall, and stay open to each other. FEAT.144 T11: the same for two rooms of
##   the map's INDOORS terrain under rock where one is named a corridor (corridor_named()), but for rooms of one corridor (one_space()).
## - Between a tunnel or a cavern and a built inside (FEAT.144 T12): the built side's wall and doorway; the tunnel ends there.
##   A tunnel against a tunnel or a cavern stays open (a cavern's narrowing to a mouth is FEAT.67's, S3.3 C).
## - Between a room of a building and the open ground beside it: the building's wall, with the way in
##   through it, as a cave's mouth is the cave's rock with a hole in it (MapPresentation.cave_mouth()).
##   The side stood open from corner to corner, the house missing a wall, and from outside the face of
##   the ceiling over it had no wall under it.
##
## A building here is what encloses() says, as for the lids; rock is not one, so a way between a building
## and a cave, or a cave and the open, is left to what it was. `layout` is the layout the skies are read on, the
## catalogue's where null (MapPresentation.on()).
static func doorless_wall(catalogue_data: MapCatalogue, overlay_data: MapOverlay, id: String, other: String, side: int,
		layout: MapLayout = null) -> String:
	if not catalogue_data.rooms.has(id) or not catalogue_data.rooms.has(other):
		return ""
	# The way must join these two: another room in the same cell may be the one it leads to.
	if not other in catalogue_data.targets(id, MapPresentation.SIDES[side]) \
			and not id in catalogue_data.targets(other, MapPresentation.SIDES[(side + 2) % 4]):
		return ""
	var mine: bool = encloses(catalogue_data, overlay_data, id, layout)
	var theirs: bool = encloses(catalogue_data, overlay_data, other, layout)
	# A street, a covered way, a bridge or a deck drawn roofed is open to what it runs past, not a house.
	# Only the roofed side is asked: the street outside a guild's door does not take the guild's wall away.
	if (mine and open_way(catalogue_data, id)) or (theirs and open_way(catalogue_data, other)):
		return ""
	# FEAT.144 T12: a tunnel or cavern against a built room ends at the built side's doorway.
	# Only a tunnel under rock or a roof: a bramble tunnel in the open country is no tunnel's end.
	if (under_ground(catalogue_data, id) and RoomSky.look_sky_of(catalogue_data, overlay_data, id, layout) != RoomSky.OPEN \
			and built_inside(catalogue_data, overlay_data, other, layout)) \
			or (under_ground(catalogue_data, other) and RoomSky.look_sky_of(catalogue_data, overlay_data, other, layout) != RoomSky.OPEN \
			and built_inside(catalogue_data, overlay_data, id, layout)):
		return "stone"
	# FEAT.144 T11: two inside rooms, roofed or under rock, that are different rooms (the Hall, below).
	# Roofed buildings as before; rooms under rock only where one of them is named a corridor (a cave of the INDOORS terrain is not
	# a built room, a doorway between two of them is not asked for).
	if built_inside(catalogue_data, overlay_data, id, layout) and built_inside(catalogue_data, overlay_data, other, layout):
		if one_space(catalogue_data, id, other):
			return ""
		if mine and theirs or corridor_named(catalogue_data, id) or corridor_named(catalogue_data, other):
			return "stone"
		return ""
	if mine == theirs:
		return ""
	var outside: String = other if mine else id
	return "stone" if RoomSky.look_sky_of(catalogue_data, overlay_data, outside, layout) == RoomSky.OPEN else ""

## Whether a room is a tunnel or a cavern by its terrain (FEAT.144 T12).
static func under_ground(catalogue_data: MapCatalogue, id: String) -> bool:
	return catalogue_data.field(id, "terrain", "") in ["TUNNEL", "CAVERN"]

## Whether a room is a built inside, roofed or under rock: a roofed building (encloses()) or a room of the map's INDOORS
## terrain, which the map gives a corridor, a hall, a shop. Not a tunnel or cavern, nor a street under a roof (open_way()).
static func built_inside(catalogue_data: MapCatalogue, overlay_data: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	if open_way(catalogue_data, id) or under_ground(catalogue_data, id):
		return false
	if encloses(catalogue_data, overlay_data, id, layout):
		return true
	return catalogue_data.field(id, "terrain", "") == "INDOORS" and not natural_named(catalogue_data, id)

## Whether a room's name is a natural place's (a cave, a cavern, a grotto, a lair, a pit): such a room is rock, not a built inside,
## though the map calls it INDOORS.
static func natural_named(catalogue_data: MapCatalogue, id: String) -> bool:
	for word: String in hall_name(catalogue_data, id).split(" ", false):
		if word in NATURAL_NAMES:
			return true
	return false

const NATURAL_NAMES: Array[String] = ["cave", "caves", "cavern", "grotto", "lair", "den", "pit", "crevice", "cleft", "chasm", "mine"]

## Whether a room's name is a corridor's (CORRIDOR_NOUNS).
static func corridor_named(catalogue_data: MapCatalogue, id: String) -> bool:
	return last_word(catalogue_data, id) in CORRIDOR_NOUNS

## Whether a name is a corridor's (CORRIDOR_NOUNS), for a caller that holds the name only (MasonryRule.way_through()).
static func corridor_name(name: String) -> bool:
	return last_word_of(name) in CORRIDOR_NOUNS

## Words a corridor's rooms are named by: the last word of the name (CORRIDOR_NOUNS).
const CORRIDOR_NOUNS: Array[String] = ["corridor", "passage", "passageway", "hallway", "gallery"]

## Whether two inside rooms beside each other are one space, which stays open between them (FEAT.144 T11, the user's
## "rooms of one corridor stay open to each other"): the same hall name (hall_name(): "A Kitchen" and "Kitchen"), or two
## rooms of one corridor, that is, the last word of both names is the same corridor noun ("Long Corridor", "End of a
## Corridor") and they are in one area. Different nouns ("End of a Corridor", "Dark Hallway") are a corridor and the room
## it meets: a doorway between them. Open-plan words ("open", "one large room") are the descriptions' to say: not read.
static func one_space(catalogue_data: MapCatalogue, id: String, other: String) -> bool:
	if hall_name(catalogue_data, id) == hall_name(catalogue_data, other):
		return true
	var noun: String = last_word(catalogue_data, id)
	return noun in CORRIDOR_NOUNS and noun == last_word(catalogue_data, other) \
		and catalogue_data.field(id, "area", "") == catalogue_data.field(other, "area", "")

## The last word of a room's name without case and without a bracket or a stop after it.
static func last_word(catalogue_data: MapCatalogue, id: String) -> String:
	return last_word_of(hall_name(catalogue_data, id))

## The last word of a name, lower case, without a bracket or a stop after it.
static func last_word_of(given: String) -> String:
	var name: String = given.strip_edges().to_lower()
	var bracket: int = name.find("(")
	if bracket > 0:
		name = name.substr(0, bracket).strip_edges()
	var words: PackedStringArray = name.rstrip(".!?").split(" ", false)
	return words[words.size() - 1] if not words.is_empty() else ""

## Whether a room is a way open to what it runs past though it is drawn roofed -- Trader's Way, the
## Gleaming Bridge, the White Ship's decks -- by its terrain (ROAD), its name or its words
## (OPEN_WAY_NAMES, OPEN_WAY_WORDS), unless its name is a building's (BUILDING_NAMES). Such a room
## gets no wall at a doorless way (doorless_wall()): walls there made a covered street a corridor and
## a bridge a gatehouse (off-screen captures of Trader's Way and the Gleaming Bridge, 2026-09-30).
static func open_way(catalogue_data: MapCatalogue, id: String) -> bool:
	if catalogue_data.field(id, "terrain", "") == "ROAD":
		return true
	var settings: RuleSettings = catalogue_data.rule_settings
	var name: String = str(catalogue_data.rooms[id].get("name", "")).to_lower()
	if settings.regex("building_names").search(name) != null:
		return false
	if settings.regex("open_way_names").search(name) != null:
		return true
	return settings.regex("open_way_words").search(catalogue_data.field(id, "description", "").to_lower()) != null

## A room's name as it tells one hall from another: without case, and without the article in front, so
## "A Kitchen" and "Kitchen" are one.
static func hall_name(catalogue_data: MapCatalogue, id: String) -> String:
	var name: String = str(catalogue_data.rooms[id].get("name", "")).strip_edges().to_lower()
	for article: String in ["a ", "an ", "the "]:
		if name.begins_with(article):
			return name.substr(article.length()).strip_edges()
	return name

## Whether a lid stands over room `id`, and so a building model where the room has one (fact house.model_stands, FIX.934 slice 1c): a
## building's room (key_of(), the window's and a miniature's lids), or the way in of a legend's home that stands as the town's house
## (LayoutPlacement.legend_house(), LegendHouse's lid over SpaceEntries.front_into()). The bake's model rooms read it
## (EdgeTable.building_models()), never a copy of its rules: it asked its own lidless rule, and gave the ways of a ruined cottage (2227)
## and a camp under the open sky (15690) to models the game never stood.
func stands(id: String) -> bool:
	if not key_of(id).is_empty():
		return true
	var space: StringName = catalogue.layout.space_of(id) if catalogue.rooms.has(id) else MapLayout.WORLD
	if space == MapLayout.WORLD:
		return false
	var record: Dictionary = catalogue.layout.space(space)
	return LayoutPlacement.legend_house(record) and SpaceEntries.front_into(record) == id

## The building a room belongs to, or "" when it is not in one.
func key_of(id: String) -> String:
	if not catalogue.drawn(id):
		return ""
	if _keys.has(id):
		return _keys[id]
	# A room up a tree (RoomFacts.stands_aloft(), which builds its tree) is roofed by the tree's
	# canopy, not by a solid lid: the crown grows up through where a lid would stand (the Flet of the
	# Bards, 22528, and the two other aloft rooms the map roofs). It is drawn under its look_sky all
	# the same, so the light and the ceiling treat it as roofed; it simply gets no lid of its own.
	if not catalogue.rooms.has(id) or not encloses(catalogue, overlay, id) or lidless(id) \
			or RoomFacts.stands_aloft(catalogue, overlay, id):
		_keys[id] = ""
		return ""
	var found: Array[String] = []
	var queue: Array[String] = [id]
	var seen: Dictionary[String, bool] = {id: true}
	# A building is grouped within one frame (MapLayout): a house drawn as a local space of its own is
	# not part of the building next door in the town, though a door joins them. A miniature's rooms are
	# rectangles of the frame round it (MapLayout.realise()), but its lids stand in its own frame
	# (LocalSpaceRoot): grouped by the space that holds them (R3). A group's rooms are the frame's own (R4),
	# grouped with it: space_of() is the space or the world round the group.
	var frame: StringName = catalogue.layout.space_of(id)
	while not queue.is_empty():
		var room: String = queue.pop_front()
		found.append(room)
		for direction: String in catalogue.exits_of(room):
			for target: String in catalogue.targets(room, direction):
				if not catalogue.drawn(target):
					continue
				if seen.has(target):
					continue
				seen[target] = true
				# A room up a tree is no room of a building, reached from one or not (its tree grew up through the lid
				# of the web tunnels it opens off, 106307, once the lid came at every size).
				if encloses(catalogue, overlay, target) and not lidless(target) and catalogue.layout.space_of(target) == frame \
						and not RoomFacts.stands_aloft(catalogue, overlay, target):
					queue.append(target)
	# Every roofed group has its lid, whatever its size (the user, 2026-10-15, on the walls pass's question: "roof every
	# roofed group whatever its size when seen from outside, the roof coming off when the character is inside it";
	# WindowRoofs.update_roofs() takes it off): the Last Homely House, the Black Square's fortress, the rooms behind
	# rooms in an instance. Until then a group past `house_max_rooms` (8) or with no way out under the open sky had none.
	# But a group in rock (under_rock()): a house off a dwarven hall, the rooms of a catacomb.
	# Nor a group with a room of its own under rock (sunk()), nor a town's streets (streets()), nor a ruin (ruined(), FIX.652).
	if streets(found) and not sunk(found) and not under_rock(found):
		for room: String in found:
			_keys[room] = ""
		for building: Array[String] in off_streets(found):
			if ruined(catalogue, building):
				continue
			register(building)
		return _keys[id]
	if not sunk(found) and not under_rock(found) and not streets(found) and not ruined(catalogue, found):
		register(found)
	else:
		for room: String in found:
			_keys[room] = ""
	return _keys[id]

## How far two rooms' drawn heights (MapLayout.scale_of(), up to 1) may differ and still stand under one lid: the walls differ by
## this much of their height, which the lid's clearance (MapRoof.CLEARANCE) and its fascia close.
const HEIGHT_TOLERANCE: float = 0.02

## A group of rooms joined by exits as the buildings it holds (FIX.710): the rooms drawn at one height, joined to each other. A lid
## is one height over all its rooms (LidPlacement.lid_transform(): its tallest room's), so over rooms drawn lower beside a taller one
## (a squeezed house in a row with full-size houses, MAPEDIT.14) it stood over the full height of its neighbours while their own
## walls were lowered, a gap of sky between them and its eaves. A lid sits on its own building's walls, so a building is rooms of one
## height; the lower rooms have a lid of their own.
func by_height(group: Array[String]) -> Array[Array]:
	var layout: MapLayout = catalogue.layout
	var parts: Array[Array] = []
	var placed: Dictionary[String, bool] = {}
	var joined: Dictionary[String, Array] = {}
	for room: String in group:
		joined[room] = []
	for room: String in group:
		for direction: String in catalogue.exits_of(room):
			for target: String in catalogue.targets(room, direction):
				if joined.has(target):
					joined[room].append(target)
					joined[target].append(room)
	for first: String in group:
		if placed.has(first):
			continue
		placed[first] = true
		var height: float = minf(layout.scale_of(first), 1.0)
		var part: Array[String] = [first]
		var queue: Array[String] = [first]
		while not queue.is_empty():
			var room: String = queue.pop_front()
			for target: String in joined[room]:
				if not placed.has(target) and absf(minf(layout.scale_of(target), 1.0) - height) <= HEIGHT_TOLERANCE:
					placed[target] = true
					part.append(target)
					queue.append(target)
		parts.append(part)
	return parts

## Makes the rooms of `group` the building (or buildings, by_height()) they are: each keyed by its lowest room id, its rooms in id
## order (by_id()): a building's rooms, its lids' and its house record's (house_record()) are the same whichever room the window or the
## bake asked about first (FIX.934 slice 2: they came in the order the search met them from that room, and a house model's front with
## it, which the bake could not know).
func register(group: Array[String]) -> void:
	for part: Array[String] in by_height(group):
		part.sort_custom(by_id)
		var own: String = part[0]
		_buildings[own] = describe(own, part)
		for room: String in part:
			_keys[room] = own

## FIX.652 (the verifier, 2026-11-26: "two intact long stone halls with dark pitched slate roofs inside the ruined keep"): the names
## that make a building a ruin. Whole words of a room's NAME (MapPresentation.names_word()); not its description, whose ruins are as
## often the land outside the window as the house itself.
const RUIN_NAMES: Array[String] = ["ruin", "ruins", "ruined", "roofless"]

## Whether a building's rooms are a ruin's: a room of it is named so (RUIN_NAMES: the Ruined Gatehouse 5579, the Ruined Tower 5588 of
## the Last Bridge Fortress). A ruin keeps its walls and its rooms' skies (Settlements.roofless_building(), KitFace) but gets no lid:
## a whole pitched roof over it is an intact hall, which its words deny. Its rooms stand open on top, as every room the window draws
## without a lid; a room of it its words roof keeps its ceiling in the first-person view (WindowRoofs.set_ceilings(), per room).
static func ruined(catalogue_data: MapCatalogue, rooms: Array[String]) -> bool:
	for room: String in rooms:
		if catalogue_data.rooms.has(room) and MapPresentation.names_word(RoomWords.name_of(catalogue_data, room).to_lower(), RUIN_NAMES):
			return true
	return false

## Whether a group of roofed rooms lies in rock, and has no lid: the roofed rooms joined to it by exits, whatever their
## frame or size (encloses(); the frames are cut as the layout cuts them, so a group whose ways lead into the roofed
## rooms of another frame is asked through those), lead out to no room under the open sky and to one under rock at the
## least. A shop off a dwarven hall, the guild rooms of Tharbad's halls under the ground, a catacomb's chambers: a lid
## there would lie among cave rooms drawn open on top, with no outside to see it from (caves never qualify). A group
## that leads out to neither (a special place with no way out at all) has its lid, which nobody outside it sees.
## Remembered for every room of the flooded set.
func under_rock(group: Array[String]) -> bool:
	if group.is_empty():
		return false
	if _rock.has(group[0]):
		return _rock[group[0]]
	var queue: Array[String] = group.duplicate()
	var seen: Dictionary[String, bool] = {}
	for room: String in group:
		seen[room] = true
	var flooded: Array[String] = []
	var open: bool = false
	var rock: bool = false
	while not queue.is_empty():
		var room: String = queue.pop_front()
		flooded.append(room)
		for direction: String in catalogue.exits_of(room):
			for target: String in catalogue.targets(room, direction):
				if not catalogue.drawn(target) or seen.has(target) or not catalogue.rooms.has(target):
					continue
				seen[target] = true
				if encloses(catalogue, overlay, target):
					queue.append(target)
					continue
				var sky: String = str(RoomSky.look_sky_of(catalogue, overlay, target))
				open = open or sky == RoomSky.OPEN
				rock = rock or sky == RoomSky.UNDERGROUND
	var result: bool = rock and not open
	for room: String in flooded:
		_rock[room] = result
	return result

## Whether a room of a group is itself under rock, its structural sky (RoomSky.sky_of()), drawn roofed by its look
## alone, and no layer states it a room of its building (a cellar's `building: true`): the Checkpoint and the
## Passages of the gates of the Black Square (102824, 102825, 102835), a cluster of cocoons in the webs (109236). Such a
## group is the rock's, as a cave is.
func sunk(group: Array[String]) -> bool:
	for room: String in group:
		if RoomSky.sky_of(catalogue, overlay, room) == RoomSky.UNDERGROUND \
				and not overlay.resolve(catalogue, room).get("building", null) is bool:
			return true
	return false

## Whether a group is a walled town's streets and not a building: past `house_max_rooms` rooms, and most of them ways
## open to what they run past (open_way(): a road, a square, a street by its terrain, name or words), or past
## `house_max_rooms` such ways joined to each other, whatever else hangs off them (a citadel through its gates). The sky
## rule reads such streets roofed where MUME gives no sun (CITY, NO_SUNDEATH), and one lid over all of them hid the place:
## the Black Square and the Dark Roads of the guard keep of Angmar (102796, 17 ways), which the user wants open on top like
## the rock halls, not one huge roof with the rock mound through it (2026-10-15). Not by the share alone: since the found
## refresh of step 4 the streets are no frame of their own (the keep space went with the Guard House's way down), and in
## one group with the citadel behind its gates they were 17 ways of 44 rooms, one lid over all (MAPEDIT.47 lost). A small
## covered way (a portico, a covered bridge, Trader's Way) keeps its lid, as before the lids came at every size.
func streets(group: Array[String]) -> bool:
	var rooms: Dictionary[String, bool] = {}
	for room: String in group:
		rooms[room] = true
	if rooms.size() <= catalogue.rule_settings.house_max_rooms:
		return false
	var ways: Dictionary[String, bool] = {}
	for room: String in rooms:
		if open_way(catalogue, room):
			ways[room] = true
	if ways.size() * 2 > rooms.size():
		return true
	# The largest run of ways joined by their exits among themselves.
	var seen: Dictionary[String, bool] = {}
	for start: String in ways:
		if seen.has(start):
			continue
		var count: int = 0
		var queue: Array[String] = [start]
		seen[start] = true
		while not queue.is_empty():
			var room: String = queue.pop_front()
			count += 1
			for direction: String in catalogue.exits_of(room):
				for target: String in catalogue.targets(room, direction):
					if ways.has(target) and not seen.has(target):
						seen[target] = true
						queue.append(target)
		if count > catalogue.rule_settings.house_max_rooms:
			return true
	return false

## The buildings that open off a town's streets (streets()), each with a lid of its own while the streets have none:
## the group's rooms that are no open way, joined by their exits among themselves. Not a room opening onto two or more
## of the streets' ways: a stretch of the street itself under another name (the Gates to the Citadel, 102823, between
## two Dark Roads), open with them; what lies behind it is a building off the streets (the citadel's floor behind its
## gates, 24 rooms under one lid, MAPEDIT.47). Angmar's guard keep: the Black Hall (102811), the Dark Chamber (102810) and
## the Ghastly House (102798) stood open on top with their streets (MAPEDIT.47, the user, 2026-10-16: "It is a citadel,
## so need roofs").
func off_streets(group: Array[String]) -> Array:
	var members: Dictionary[String, bool] = {}
	for room: String in group:
		members[room] = true
	var rooms: Dictionary[String, bool] = {}
	for room: String in group:
		if open_way(catalogue, room):
			continue
		var ways: Dictionary[String, bool] = {}
		for direction: String in catalogue.exits_of(room):
			for target: String in catalogue.targets(room, direction):
				if members.has(target) and open_way(catalogue, target):
					ways[target] = true
		if ways.size() < 2:
			rooms[room] = true
	var result: Array = []
	var seen: Dictionary[String, bool] = {}
	for start: String in group:
		if not rooms.has(start) or seen.has(start):
			continue
		var building: Array[String] = []
		var queue: Array[String] = [start]
		seen[start] = true
		while not queue.is_empty():
			var room: String = queue.pop_front()
			building.append(room)
			for direction: String in catalogue.exits_of(room):
				for target: String in catalogue.targets(room, direction):
					if rooms.has(target) and not seen.has(target):
						seen[target] = true
						queue.append(target)
		result.append(building)
	return result

## Room id -> whether the roofed rooms joined to it lie in rock (under_rock()).
var _rock: Dictionary[String, bool] = {}

## Whether a room is left without a lid (R4): a room of a group drawn smaller than a cell (MapLayout.scale_of()
## under 1). A lid is laid over whole cells, and over a village's houses drawn at 0.7 in a row of cells it would
## be a village-sized roof; until R5 lays roofs on rectangles such a room has none, which reads better than one
## too large. A miniature's rooms keep their lids, which stand in its own frame (LocalSpaceRoot).
func lidless(id: String) -> bool:
	var layout: MapLayout = catalogue.layout
	return layout.group_of(id) != MapLayout.WORLD and layout.scale_of(id) < 1.0 - MapLayout.RECT_EPSILON

## What the lid over a building needs to know: its rooms and the cells of its frame they stand in,
## which way its ridge runs, which cells have a room over them and where its eaves may reach.
## A building's rooms are joined by exits, so they are all in one frame (MapLayout).
func describe(key: String, rooms: Array[String]) -> Dictionary:
	var frame: StringName = catalogue.layout.space_of(key)
	var cells: Array[Vector3i] = []
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	# One entry a cell, the room beside it: a room a hand sized over several cells is under the lid in
	# each (MapLayout.cells_under(): the cells its rectangle overlaps).
	var each: Array[String] = []
	for room: String in rooms:
		# In a miniature's own frame for its rooms (RectIndex.authored_cells_under()), cells_under() for any other.
		for cell: Vector3i in RectIndex.authored_cells_under(catalogue.layout, room):
			each.append(room)
			cells.append(cell)
			low = low.min(cell)
			high = high.max(cell)
	rooms = each
	# Which way the ridge runs: along whichever way the building is longer, so a row of
	# rooms gets one ridge over the row rather than a ridge each.
	var span: Vector3i = high - low
	var capped: Array[bool] = []
	var eaves: Array = []
	for cell: Vector3i in cells:
		capped.append(occupied(cell + Vector3i(0, 0, 1), frame))
		var reach: Array[bool] = []
		for side: int in range(4):
			reach.append(eave_reaches(cell + Grid.OFFSETS[side], cells, frame))
		eaves.append(reach)
	return {"rooms": rooms, "cells": cells, "anchor": key, "ridge_x": span.x >= span.y,
		"capped": capped, "eaves": eaves, "house": house_record(catalogue, overlay, rooms, cells)}

## Map ids in number order, then as text: the one order of a building's rooms (register()).
static func by_id(a: String, b: String) -> bool:
	return int(a) < int(b) if int(a) != int(b) else a < b

## FIX.934 slice 2 (fact house.front): the house record of a building, the one decider of whether a building model stands over it,
## which, and which way it faces: {"rooms": its rooms once each, "model": the model of its first room that has one
## (DoorLook.building_model(): a hand's house_model, a building in place, a hut), "front": front_of() over all its rooms and storeys},
## {} where none of its rooms has a model. `rooms` and `cells` one entry a cell, as describe() lists them. Every lid of the building
## (on_level() carries the record), a legend home's (LegendHouse) and the bake's edge step (EdgeTable.house_records(), read by
## bake/model_doors.py) read this record: the bake and the window turned the model each its own way (bake/model_doors.py house_front(),
## MapRoof.entrance() over the lid's room order) and drew two doors at 118096 north (the Log Collection Area). The user: "I esp. did not
## like the conclusion, that we do the same things at multiple plaes and only fix one when something breaks."
static func house_record(catalogue_data: MapCatalogue, overlay_data: MapOverlay, rooms: Array, cells: Array) -> Dictionary:
	if catalogue_data == null or overlay_data == null:
		return {}
	var model: String = ""
	var own: Array[String] = []
	for room: Variant in rooms:
		if str(room) in own:
			continue
		own.append(str(room))
		if model.is_empty():
			model = DoorLook.building_model(catalogue_data, overlay_data, str(room))
	if model.is_empty():
		return {}
	return {"rooms": own, "model": model, "front": front_of(catalogue_data, rooms, cells, cells)}

## The way out a house's front faces: [cell, side, the room it opens onto, whether the way has a door, the room it leaves], the first
## way out through a door, else the first way out (ways_out()); [] where no way leads out of it on a side. The house model's turn and its
## door (MapRoof.adopt_door()) for a house record (house_record()); a smial's built front over its top storey (MapRoof.entrance()).
static func front_of(catalogue_data: MapCatalogue, rooms: Array, cells: Array, from: Array) -> Array:
	var best: Array = []
	for way: Array in ways_out(catalogue_data, rooms, cells, from):
		if way[3] == true:
			return way
		if best.is_empty():
			best = way
	return best

## Every side of a house's cells in `from` a way leads out of the house by, to a room that is not the house's: [cell, side, the room
## it opens onto, whether the way has a door, the room it leaves], in the order of the house's rooms (one entry a cell, `rooms` and
## `cells` alike) and of the sides (MapPresentation.SIDES). A side with a cell of the house beside it is no way out.
static func ways_out(catalogue_data: MapCatalogue, rooms: Array, cells: Array, from: Array) -> Array[Array]:
	var found: Array[Array] = []
	if catalogue_data == null:
		return found
	var present: Dictionary[Vector3i, bool] = {}
	for cell: Vector3i in cells:
		present[cell] = true
	for i: int in range(mini(rooms.size(), cells.size())):
		var room: String = str(rooms[i])
		var cell: Vector3i = cells[i]
		if not from.has(cell) or not catalogue_data.rooms.has(room):
			continue
		var exits: Dictionary = catalogue_data.exits_of(room)
		for side: int in range(4):
			var entry: Dictionary = exits.get(MapPresentation.SIDES[side], {})
			if not MapPresentation.visible_exit(entry) or present.has(cell + Grid.OFFSETS[side]):
				continue
			var outward: String = ""
			for target: String in catalogue_data.targets(room, MapPresentation.SIDES[side]):
				if not rooms.has(target):
					outward = target
			if not outward.is_empty():
				found.append([cell, side, outward, "DOOR" in entry.get("flags", []), room])
	return found

## Whether any room at all stands in a cell of a frame.
func occupied(cell: Vector3i, frame: StringName = MapLayout.WORLD) -> bool:
	return not catalogue.layout.is_free(RectIndex.cell_rect(cell), frame, cell.z)

## Whether a lid's eave may reach out over the cell beside it.
##
## Not over another interior: that is the house next door, with a lid of its own at the same
## height, and two eaves reaching across one party wall pass through each other. Not where
## the ground rises either: a room one storey up beside the building stands exactly where
## the eave would be, and the eave went into its wall. Not over a room that stops one
## (stops_eave()). Over a cell of the same building it always may, because the roof carries on there.
func eave_reaches(beside: Vector3i, own: Array[Vector3i], frame: StringName = MapLayout.WORLD) -> bool:
	if beside in own:
		return true
	if occupied(beside + Vector3i(0, 0, 1), frame):
		return false
	for room: String in catalogue.layout.taken_by(RectIndex.cell_rect(beside), frame, beside.z):
		if stops_eave(catalogue, overlay, room):
			return false
	return true

## Whether a room beside a building keeps the building's eave from reaching out over it: an interior (encloses(), the
## house next door, with its own lid at the same height), or a room up a tree (RoomFacts.stands_aloft(), the one fact
## build_map_room() builds its leaves from), whose leaves stand taller than the lid and spill past its side: an eave
## over it went into them (In a Large Tree, 17826, beside the Small Hut, 17271: 0.12 into the lid; buildings_smoke).
## The one rule for the cells' eaves (eave_reaches()) and a miniature's (MapRoof.drawn_eaves()).
static func stops_eave(catalogue_data: MapCatalogue, overlay_data: MapOverlay, id: String) -> bool:
	return encloses(catalogue_data, overlay_data, id) or RoomFacts.stands_aloft(catalogue_data, overlay_data, id)

func building(key: String) -> Dictionary:
	return _buildings.get(key, {})

## A building as the window draws it on one level: the rooms and cells it has there. The lid then sits
## on the walls that are drawn instead of floating a storey or more over them where the local layout
## (or the map) stacked the building's storeys. The anchor is the building's own where it is on the
## level, else the lowest room there. {} when the building has no room on the level.
##
## A cell stays `capped` (no lid over it: the room standing right over it is its cover) only where that
## room is drawn: `top` is the highest storey the window draws, and a room over the level stands on it
## only when level + 1 <= top. The window draws the body's storey and those under it, so a building under
## a storey the body is not on has nothing over it and gets its lid. Until 2026-10-15 a building whose
## rooms were all on the level kept the flags whatever was drawn: the shops round Rivendell's courtyard
## (The Bakery 7991, The Rivendell Smithy 8012), under the upper floors of the Last Homely House that its
## words build over the plaza, stood lidless and open while the body walked the courtyard under the
## undrawn floor (MAPEDIT.33). `top` defaults to the level itself: nothing over it drawn.
##
## With a `layout`, the lid's rooms are also only those of the building's largest connected footprint as drawn
## (main_footprint()): rooms drawn apart from it have no lid, and the lid never floats over a gap or hangs off the walls.
## Every part keeps the whole building's house record (`house`, house_record()): a lid's model and its front are the building's, never
## the part's.
static func on_level(cluster: Dictionary, level: int, top: int = level, layout: MapLayout = null) -> Dictionary:
	var part: Dictionary = level_part(cluster, level, top)
	return part if layout == null or part.is_empty() else main_footprint(part, layout)

## The connected groups of drawn rectangles, as lists of indices: each rectangle touches or overlaps another of its
## group, chained. Ordered by the first index of each group.
static func footprint_groups(rects: Array[Rect2]) -> Array[Array]:
	var groups: Array[Array] = []
	var seen: Dictionary = {}
	for first: int in range(rects.size()):
		if seen.has(first):
			continue
		seen[first] = true
		var group: Array = [first]
		var queue: Array[int] = [first]
		while not queue.is_empty():
			var at: Rect2 = rects[queue.pop_back()].grow(MapLayout.RECT_EPSILON)
			for j: int in range(rects.size()):
				if not seen.has(j) and at.intersects(rects[j]):
					seen[j] = true
					group.append(j)
					queue.append(j)
		groups.append(group)
	return groups

## A (level) cluster cut to its largest connected footprint as the rooms are drawn (MapLayout.rect_of()), by area, the
## first on a tie; the cluster itself when its rooms make one footprint.
static func main_footprint(cluster: Dictionary, layout: MapLayout) -> Dictionary:
	var rects: Array[Rect2] = []
	for room: Variant in cluster["rooms"]:
		rects.append(layout.rect_of(str(room)))
	var groups: Array[Array] = footprint_groups(rects)
	if groups.size() < 2:
		return cluster
	var best: Array = groups[0]
	var best_area: float = -1.0
	for group: Array in groups:
		var area: float = 0.0
		for i: int in group:
			area += rects[i].get_area()
		if area > best_area + 0.000001:
			best = group
			best_area = area
	best.sort()
	var rooms: Array[String] = []
	var cells: Array[Vector3i] = []
	var eaves: Array = []
	var capped: Array[bool] = []
	var all_eaves: Array = cluster.get("eaves", [])
	var all_capped: Array = cluster.get("capped", [])
	for i: int in best:
		rooms.append(str(cluster["rooms"][i]))
		cells.append(cluster["cells"][i])
		eaves.append(all_eaves[i] if i < all_eaves.size() else [true, true, true, true])
		capped.append(i < all_capped.size() and bool(all_capped[i]))
	var anchor: String = str(cluster["anchor"])
	if not anchor in rooms:
		anchor = rooms[0]
		for room: String in rooms:
			if int(room) < int(anchor):
				anchor = room
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	for cell: Vector3i in cells:
		low = low.min(cell)
		high = high.max(cell)
	var span: Vector3i = high - low
	return {"rooms": rooms, "cells": cells, "anchor": anchor, "ridge_x": span.x >= span.y, "capped": capped, "eaves": eaves,
		"house": cluster.get("house", {})}

static func level_part(cluster: Dictionary, level: int, top: int) -> Dictionary:
	if cluster.is_empty():
		return {}
	var rooms: Array[String] = []
	var cells: Array[Vector3i] = []
	var eaves: Array = []
	var capped: Array[bool] = []
	var all_eaves: Array = cluster.get("eaves", [])
	var all_capped: Array = cluster.get("capped", [])
	var same_caps: bool = true
	for i: int in range((cluster["cells"] as Array).size()):
		var cell: Vector3i = cluster["cells"][i]
		if cell.z != level:
			continue
		rooms.append(str(cluster["rooms"][i]))
		cells.append(cell)
		eaves.append(all_eaves[i] if i < all_eaves.size() else [true, true, true, true])
		var was: bool = i < all_capped.size() and bool(all_capped[i])
		var drawn_over: bool = was and level + 1 <= top
		capped.append(drawn_over)
		same_caps = same_caps and drawn_over == was
	if rooms.is_empty():
		return {}
	if rooms.size() == (cluster["rooms"] as Array).size():
		if same_caps:
			return cluster
		var uncovered: Dictionary = cluster.duplicate()
		uncovered["capped"] = capped
		return uncovered
	var anchor: String = str(cluster["anchor"])
	if not anchor in rooms:
		anchor = rooms[0]
		for room: String in rooms:
			if int(room) < int(anchor):
				anchor = room
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	for cell: Vector3i in cells:
		low = low.min(cell)
		high = high.max(cell)
	var span: Vector3i = high - low
	return {"rooms": rooms, "cells": cells, "anchor": anchor, "ridge_x": span.x >= span.y, "capped": capped, "eaves": eaves,
		"house": cluster.get("house", {})}

## Every building any of these rooms belongs to. What the window has resident, in other
## words, which is what decides which lids exist.
func keys_among(ids: Array) -> Dictionary[String, bool]:
	var result: Dictionary[String, bool] = {}
	for id: String in ids:
		var key: String = key_of(id)
		if not key.is_empty():
			result[key] = true
	return result
