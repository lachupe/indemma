class_name EdgeRules
extends RefCounted

# The deciders of an edge's ways, the few rules EdgeWays asks of the room builders: which accent a side gets (RoomBorders), what a
# door is called (RoomDoors) and what kind of opening a way makes through a side (BarrierOpening). Moved word for word into one
# small file (ARCH.22b L1) so that the bake, which asks EdgeWays, does not reach the builders; pure statics over the catalogue, the
# overlay and the layout. Borders phase 1 rewrites them here.

## What the words call a side, as the accent drawn: a reading's side kind, or the description's own word.
const ACCENT_OF_STYLE: Dictionary = {"fence": "fence", "hedge": "hedge", "bank": "hedge", "brush": "hedge", "thorns": "hedge",
	"wood_edge": "trees", "scree": "rocks", "crag": "lip", "cliff": "lip", "ruin_wall": "wall", "low_wall": "wall",
	"town_wall": "wall"}

## The side kinds (MapPresentation.side_style()) that make a hedge accent a barrier of growth.
const GROWTH_STYLES: Array[String] = ["brush", "thorns"]

## Whether the room's words put a palisade on its side `side` (MapPresentation.PALISADE_WORDS): a sentence naming the palisade and
## the side, or, where no such sentence names a side, the side a town's room stands across on MUME's grid (3935 "just behind the
## wooden wall").
static func palisade_side(catalogue: MapCatalogue, id: String, text: String, side: int) -> bool:
	var palisade := WordLists.rx("map_presentation.PALISADE_WORDS")
	if palisade.search(text) == null:
		return false
	var named: Array[int] = []
	for sentence: String in WordLists.rx("room_borders.SENTENCE_MARKS").sub(text, "|", true).split("|", false):
		if palisade.search(sentence) != null:
			named.append_array(sides_in(sentence))
	if not named.is_empty():
		return side in named
	# The town across on MUME's own grid: its rooms may be laid in a frame of their own (Fornost's living town is a space,
	# its ruins rooms of the world's frame).
	for other: Variant in catalogue.cells.get(catalogue.layout.mmapper_cell(id) + Grid.OFFSETS[side], []):
		if catalogue.rooms.has(str(other)) and catalogue.field(str(other), "terrain", "") in ["CITY", "INDOORS"]:
			return true
	return false

## The sides (Grid.SIDES: 0 west, 1 north, 2 east, 3 south) a clause names (room_borders.SIDE_*; a diagonal names none).
static func sides_in(clause: String) -> Array[int]:
	var found: Array[int] = []
	var said: String = RoomWords.normalize(clause)
	var rules: Array[RegEx] = [WordLists.rx("room_borders.SIDE_WEST"), WordLists.rx("room_borders.SIDE_NORTH"), WordLists.rx("room_borders.SIDE_EAST"), WordLists.rx("room_borders.SIDE_SOUTH")]
	for side: int in range(4):
		if rules[side].search(said) != null:
			found.append(side)
	return found

## What a room's words put on its side `side` by name: "city_wall" (CITY_WALL_WORDS with the side in its clause, the sides of the
## sentence before where the clause names none, the two of a corner the words name), "lip" (CLIFF_FACE_WORDS with the side in its
## clause), or "".
static func side_words_accent(text: String, side: int) -> String:
	var corner: RegExMatch = WordLists.rx("room_borders.CORNER_WORDS").search(text)
	var wall_rx := WordLists.rx("room_borders.CITY_WALL_WORDS")
	var cliff_rx := WordLists.rx("room_borders.CLIFF_FACE_WORDS")
	var before: Array[int] = []
	for sentence: String in WordLists.rx("room_borders.SENTENCE_MARKS").sub(text, "|", true).split("|", false):
		var named: Array[int] = sides_in(sentence)
		for clause: String in sentence.split(",", false):
			var sides: Array[int] = sides_in(clause)
			if wall_rx.search(clause) != null:
				if corner != null and wall_rx.search(text) != null:
					var two: Array[int] = [1 if corner.get_string(1).to_lower() == "north" else 3, 2 if corner.get_string(2).to_lower() == "east" else 0]
					if side in two:
						return "city_wall"
					continue
				if side in (sides if not sides.is_empty() else before):
					return "city_wall"
			if cliff_rx.search(clause) != null and side in sides:
				return "lip"
		if not named.is_empty():
			before = named
	return ""

## Whether the walls a room's words `text` name are the land's cliff (NATURAL_WALLS in a natural room naming its land and nothing
## built), never a built wall.
static func natural_walls(text: String, terrain: String) -> bool:
	return not terrain in ["CITY", "INDOORS"] and WordLists.rx("room_borders.NATURAL_WALLS").search(text) != null \
		and WordLists.rx("room_borders.NATURAL_LAND").search(text) != null and WordLists.rx("room_borders.BUILT_WORDS").search(text) == null

## The accent a room's description `text` names on its sides (ACCENT_WORDS: a hedge, a fence, a built wall), "" for none: the first
## named, a wall only where it is built (natural_walls() of its name and description: "A Walled Animal Pen").
static func accent_of_words(text: String, terrain: String, name: String = "") -> String:
	var land_walls: bool = natural_walls(RoomWords.normalize(name + RoomWords.SEAM + text), terrain)
	for found: RegExMatch in WordLists.rx("room_borders.ACCENT_WORDS").search_all(text):
		var word: String = found.get_string(1).to_lower()
		if word.begins_with("hedge"):
			return "hedge"
		if word.begins_with("fence"):
			return "fence"
		if not land_walls:
			return "wall"
	return ""

## border_place() of a room of `terrain` (PlaceFloor.terrain_of()).
static func border_place_of(terrain: String) -> String:
	match terrain:
		"CITY":
			return "town"
		"MOUNTAINS":
			return "mountains"
		"HILLS":
			return "hills"
		"FOREST":
			return "forest"
		"FIELD", "BRUSH", "ROAD":
			return "field"
		"SHALLOW":
			return "swamp"
		"WATER", "RAPIDS":
			return "water"
	return ""

## accent_of() from the map alone, without a room being built (the census of openings, tools/openings_census.gd, and an archway's
## look, archway_of_growth(), read it so): room `id`'s side `side` of boundary kind `kind` in a place `place` (border_place_of()),
## `drop` a drop's lip, `edge` the side's edge key (MapRoomView.edge_key()), `beside` the rooms across. With no catalogue only the
## place decides.
static func accent_at(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, kind: String, place: String, drop: bool,
		edge: String, beside: Array) -> String:
	var style: String = ""
	if catalogue != null and kind in ["rock", "hedge"]:
		style = str(MapPresentation.side_style(catalogue, overlay, id, side, beside, kind).get("kind", ""))
	if ACCENT_OF_STYLE.has(style):
		return str(ACCENT_OF_STYLE[style])
	if catalogue != null and catalogue.rooms.has(id):
		var description: String = catalogue.field(id, "description")
		# A palisade, a city's wall or a rock face the words put on this very side.
		if place in ["field", "ruins"] and palisade_side(catalogue, id, description, side):
			return "palisade"
		if place in ["field", "ruins", "hills", "mountains"]:
			var by_side: String = side_words_accent(description, side)
			if not by_side.is_empty():
				return by_side
		var named: String = accent_of_words(description, PlaceFloor.terrain_of(catalogue, id), str(catalogue.rooms[id].get("name", "")))
		if not named.is_empty():
			return named
		if place == "ruins" and WordLists.rx("room_borders.GROVE_WORDS").search(description) != null:
			return "trees"
	var hashed: int = absi((edge + ":accent").hash())
	match place:
		"mountains":
			return "lip" if drop else "rocks"
		"hills":
			if drop:
				return "lip"
			# On a mountain's ridge or spur no wall nobody named: its rock and boulders (review 2026-10-18 E17, 8739 Broad Ridge's
			# dry-stone wall read as ruins on the ridge).
			if catalogue != null and mountain_hills_of(catalogue, id):
				return "rocks" if hashed % 2 == 0 else "cairns"
			return "wall" if hashed % 3 == 0 else "cairns"
		"field":
			return "fence" if hashed % 4 == 0 else "hedge"
		"ruins":
			# Low broken masonry, now and then a scatter of fallen stones.
			return "cairns" if hashed % 3 == 0 else "wall"
		"forest":
			return "trees"
		"swamp":
			return "reeds"
		"water":
			# A closed side of a river or a lake toward land: the FEAT.91 rock masses (the user at 8173: "This rock barriers! They are
			# nice and should be used in some other places!"; MAPEDIT.111-113: a water room's blocked side read as open).
			return "rocks"
	# "town": nothing but what the words name, above
	return ""

## mountain_hills() of room `id` from the map alone.
static func mountain_hills_of(catalogue: MapCatalogue, id: String) -> bool:
	if not catalogue.rooms.has(id):
		return false
	if WordLists.rx("room_borders.MOUNTAIN_WORDS").search(RoomWords.normalize(RoomWords.SEAM.join(PackedStringArray([RoomWords.name_of(catalogue, id), str(catalogue.field(id, "area", ""))])))) != null:
		return true
	for side: int in range(4):
		for other: Variant in catalogue.layout.beside(id, side):
			if catalogue.field(str(other), "terrain", "") == "MOUNTAINS":
				return true
	return false

## leaf_name() for room `id` and its door `entry` on `side` (MapPresentation.door_entry()), without a built room: what the
## room's dossier shows (RoomDossier).
static func door_called(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, entry: Dictionary) -> String:
	# A hand's name for the door's leaf first (`door_leaves`, MapPresentation.stated_leaf()), from either room.
	var stated: String = MapPresentation.stated_leaf(catalogue, overlay, id, side, entry)
	if not stated.is_empty():
		return stated
	var own: String = str(entry.get("door_name", ""))
	if catalogue == null or not catalogue.rooms.has(id):
		return own
	var direction: String = MapPresentation.SIDES[side]
	var other: String = RoomWays.far_end(catalogue, id, direction)
	if other.is_empty():
		return own
	var back: Dictionary = catalogue.exits_of(other).get(PathRules.OPPOSITE.get(direction, ""), {})
	var theirs: String = str(back.get("door_name", "")) if id in back.get("outgoing", []) else ""
	if own.is_empty() or theirs.is_empty():
		return own + theirs
	return own if id.naturalnocasecmp_to(other) < 0 else theirs

## The opening of each barrier accent a level way leaves through.
## (FIX.273's accents: a city's wall is breached between tall stones over a step, as a field wall's stile; a palisade opens between two
## timber posts, its gateway)
const OF_ACCENT: Dictionary = {"hedge": "gate", "fence": "gateway", "wall": "stile", "rocks": "cleft", "lip": "cleft",
	"cairns": "cleft", "trees": "gap", "growth": "gap", "reeds": "ford", "city_wall": "stile", "palisade": "gateway"}

## The terrains that are water: a way between one of them and the land crosses a bank (a ford or a landing).
const WATER: Array[String] = ["WATER", "SHALLOW", "RAPIDS", "UNDERWATER"]

## The opening a way through a side makes: `barrier` the side's accent ("" none: a town's side, water's own), `water` whether the way
## crosses between water and land, `door` door_class() ("" no door, "door", "hidden"). "" where nothing opens (no barrier, no door).
static func kind_of(barrier: String, water: bool, door: String, portal: bool = false, doorway: bool = false) -> String:
	if portal:
		return "portal"
	if door == "hidden":
		return "hidden"
	if door == "door":
		return "door"
	if doorway and not barrier.is_empty():
		return "arch"
	if water:
		return "ford"
	return str(OF_ACCENT.get(barrier, ""))

## Whether the way through side `side` of room `id` leads into a space or out of one (the user, 2026-10-25, at 5705 north into the
## temple: "it has to work together with the instance behind it and work as an entrance"): a Portal taken from either room that way,
## a model of a portal's way in at the side (MapLayout.side_models_of()), or the room across of another space or frame. Such a side
## is its entrance's (one owner a side): no barrier opening stands there. The far room's Portal counts only where its face across is
## this exit's (its exit back leads here, ExitRule.far(), or it has none): a bent exit (the face across leads elsewhere) never takes the far room's
## way in (FIX.924: 7488 south and 7487 east, moor to moor, drew 7491's and 7488's ways into Rivendell, MAPEDIT.1363).
static func portal_way(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if layout == null:
		return false
	var direction: String = MapPresentation.SIDES[side]
	for found: Dictionary in layout.portals_from(id):
		if str(found.get("dir", "")) == direction:
			return true
	if layout.side_models_of(id).has(side):
		return true
	var far: String = RoomWays.far_end(catalogue, id, direction)
	if far.is_empty() or not catalogue.rooms.has(far):
		return false
	if layout.space_of(far) != layout.space_of(id) or layout.frame_of(far) != layout.frame_of(id):
		return true
	var back: String = PathRules.OPPOSITE.get(direction, "")
	var across: String = RoomWays.far_end(catalogue, far, back)
	if not across.is_empty() and across != id:
		return false
	for found: Dictionary in layout.portals_from(far):
		if str(found.get("dir", "")) == back:
			return true
	return layout.side_models_of(far).has((side + 2) % 4)

## The cover a hidden door on the side is: the edge's (EdgeWays.door_on(), cover_of() of its one look and its name, FEAT.141
## package 2), "" for a door that is not hidden from this face or not such cover. Whether this face's door is hidden is still
## its own entry's (FEAT.141 package 6 makes secrets the edge's).
static func hidden_cover(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, entry: Dictionary) -> String:
	if not "HIDDEN" in entry.get("flags_both", entry.get("door_flags", [])):
		return ""
	var owner: EdgeWays = EdgeWays.of(catalogue, overlay)
	var door: Dictionary = owner.door(id, EdgeWays.SIDE_DIRS[side]) if owner != null else {}
	return cover_of(str(door.get("look", "")), str(door.get("named", "")))

## A hidden door's cover by its look (MapPresentation.door_look()) and name: "curtain" for a hanging of growth (CURTAIN_NAMES: lichen,
## moss, ivy, creepers), "rocks" for any other of rock (loose rocks, a boulder, a crack, a hillside); else "": bushes, branches and
## the rest of growth keep package 4's screen (GrowthDoorway), a burrow its mound.
static func cover_of(look: String, name: String) -> String:
	if look in ["growth", "rock"] and WordLists.rx("barrier_opening.CURTAIN_NAMES").search(name) != null:
		return "curtain"
	if look == "rock":
		return "rocks"
	return ""

## Whether a way between rooms of terrains `here` and `there` crosses a bank of water (one of them water, the other not, or both
## the reeds of a marsh).
static func crosses_water(here: String, there: String) -> bool:
	return (here in WATER) != (there in WATER) or (here == "SHALLOW" and there == "SHALLOW")

## Whether a way through room `id`'s side `side` is open across half of it (MapRoomView.open_wide()): no door, mouth or named opening, all the
## rooms about it under the open sky and none inside. (A vast place's joined envelope is the room view's, at draw time.)
static func open_wide(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, side: int, closure: Dictionary) -> bool:
	if bool(closure.get("door", false)) or bool(closure.get("mouth", false)) or bool(closure.get("named", false)):
		return false
	var rooms: Array = [id] + layout.beside(id, side)
	for room: Variant in rooms:
		if not catalogue.rooms.has(str(room)):
			continue
		if MapPresentation.is_indoor(catalogue, overlay, str(room)) or RoomSky.look_sky_of(catalogue, overlay, str(room)) != RoomSky.OPEN:
			return false
	return true

## Whether the words of room `id` or of the rooms `beside` it that name a fallen tree call it old or huge (RoomDoors.log_size()).
static func log_big(catalogue: MapCatalogue, id: String, beside: Array) -> bool:
	var fallen: RegEx = WordLists.rx("map_presentation.LOG_WAY_WORDS")
	var large: RegEx = WordLists.rx("room_doors.LOG_BIG_WORDS")
	for room: Variant in [id] + beside:
		if not catalogue.rooms.has(str(room)):
			continue
		for sentence: String in str(catalogue.field(str(room), "description", "")).replace("\n", " ").split(".", false):
			if fallen.search(sentence.to_lower()) != null and large.search(sentence) != null:
				return true
	return false

## The arch an open way with no door is (EdgeWays' way_kind), "" for none: "gateway" or "arch" where the words of either room name one on
## the side (RoomFacts.arch_word(), FEAT.144 T10), and "arch" where the props layer stands an archway or a portcullis on the way
## (`doorway`: the edge has a doorway prop and is no Portal's way in), unless a place's own model draws it (`dropped`).
## FIX.530 (the user, 2026-11-08: "Archway whenever named, wall ADDED if freestanding"; 2026-11-15 at 66, 68 and 17240: "why is there an
## archway without walls"): the prop's archway was drawn on a way the table called open floor, so the bake laid no wall run for it (R2).
static func arch_named(catalogue: MapCatalogue, edge: EdgeWay, side_a: int, side_b: int, doorway: bool) -> String:
	var arch: String = RoomFacts.arch_word(catalogue, edge.a, side_a)
	if arch.is_empty():
		arch = RoomFacts.arch_word(catalogue, edge.b, side_b)
	if arch.is_empty() and doorway and edge.portal.is_empty() and not bool(edge.doorway_prop.get("dropped", false)):
		arch = "arch"
	return arch
