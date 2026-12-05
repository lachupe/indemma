class_name SeaLevel
extends RefCounted

# The instance sea's level and the words that make a room of water the sea's (FIX.69), in the map layer so that both
# the instance's surround (InstanceSurround, world) and the waterfronts' decks (MapTerrain.waterfront_drop(), rooms,
# FIX.73) read one level: moved here from InstanceSurround, which keeps forwarders under its old names (Map Editing's
# FIX.74 ships and FIX.73's decks read them). Pure and static: it reads the catalogue, its layout, the overlay it is
# given and the rooms' skies (RoomSky), and keeps nothing.

## With no open water in the frame, the sea stands SEA_DROP under the waterfront rooms' floor; its bed lies SEA_FLOOR
## under the water (the surround's); a shore's sea edge has its sea start SEA_LIP past the side.
const SEA_DROP: float = 1.2
const SEA_FLOOR: float = 1.5
const SEA_LIP: float = 2.0
## A waterfront's water side (a quay's stone face, a pier's deck) has the sea right at it, starting this far past the
## side: negative, 0.1 inside the room's rectangle, under the face or the deck, with no ground between (FIX.73).
const SEA_FRONT_LIP: float = -0.1
# The words that make a room of water the sea's (open_water()): a name of inland water keeps it out whatever its
# words; else the sea's own words make it the sea, words of inland water keep it out, and waves alone make it the sea.
# (the list: data/vocab/room_words.json, "sea_level.INLAND_NAMES")
# (the list: data/vocab/room_words.json, "sea_level.SEA_WORDS")
# (the list: data/vocab/room_words.json, "sea_level.INLAND_WORDS")
# (the list: data/vocab/room_words.json, "sea_level.WAVE_WORDS")
## The side kind a reading gives a side that opens on the sea (FIX.69(a), readings_sides.json `side_kinds`).
const SEA_EDGE: String = "sea_edge"
## The two seas (FEAT.54). The user, 2026-10-16: "Do we have shader & waves & blue tint to the gulf in grey havens
## already?", and then, of River Lhun 104394 with the world's water west of it: "There is no way to tell, where a person
## can go and where cannot. I need deep blue water to the west of this room (and all similar rooms), with strong waves".
## So the sea is no longer one look across a room's open side (FIX.112's "one sea", superseded there): a room of the
## sea, which can be swum or sailed, is SEA_COLOUR, a muted slate blue as the gulf in Freyja's Grey Havens painting, a
## shade lighter than the grey 3e4f57 it was, with a calm swell (MapTerrain.SEA_COLOUR, water_surface's sea sheet); the
## water where no room stands, which cannot be entered, is DEEP_SEA_COLOUR, a deep blue with strong waves (the world's
## sea, WorldTerrain.PALETTE deep_sea_color; an instance's surround, SeaLevel.DEEP_SEA_COLOUR). sea_colour_smoke
## checks every place takes its own.
const SEA_COLOUR := Color("3d5a6b")
const DEEP_SEA_COLOUR := Color("2f5372")
## The compass sides a room of water or a waterfront opens on.
const SIDES: Array[String] = ["north", "east", "south", "west"]

## Whether a room is the instance sea's open water (FIX.69): WATER or SHALLOW under the open sky (not an indoor pool, a
## flooded corridor or water under rock, whose sky is roofed or underground) that is the sea's by its words
## (sea_words()) or stands beside a waterfront or a side read as a sea edge (with `overlay`). Lakes, ponds, pools,
## streams, rivers and marshes stay out: their own rooms draw them, and an inland pond must not ring a city with sea.
## `sky`, where the caller asked it.
static func open_water(catalogue: MapCatalogue, id: String, sky: String = "", overlay: MapOverlay = null) -> bool:
	if not catalogue.rooms.has(id) or not str(catalogue.field(id, "terrain", "")) in Vocab.terrain("water_still"):
		return false
	if (sky if not sky.is_empty() else RoomSky.sky_of(catalogue, overlay, id)) != RoomSky.OPEN:
		return false
	var verdict: int = sea_words(str((catalogue.rooms[id] as Dictionary).get("name", "")), str(catalogue.field(id, "description", "")))
	if verdict != 0:
		return verdict > 0
	if overlay == null:
		return false
	for side: String in SIDES:
		for other: String in ExitRule.of_room(catalogue.rooms, id, side):
			if catalogue.rooms.has(other) and not sea_sides(overlay.resolve(catalogue, other)).is_empty():
				return true
	return false

## What a room of water's words say of the sea (open_water()): 1 the sea's, -1 inland water, 0 neither.
static func sea_words(name: String, words: String) -> int:
	if WordLists.rx("sea_level.INLAND_NAMES").search(name) != null:
		return -1
	var text: String = name + " " + words
	if WordLists.rx("sea_level.SEA_WORDS").search(text) != null:
		return 1
	if WordLists.rx("sea_level.INLAND_WORDS").search(text) != null:
		return -1
	return 1 if WordLists.rx("sea_level.WAVE_WORDS").search(text) != null else 0

## The sides of a room that open on the sea (FIX.69), from its overlay entry (MapOverlay.resolve()): a waterfront's
## water sides (readings_place.json `waterfront`.water_sides) and the sides read as a sea edge (readings_sides.json
## `side_kinds` {"<side>": {"kind": "sea_edge"}}, FIX.69(a); read where present).
static func sea_sides(resolved: Dictionary) -> Array[String]:
	var sides: Array[String] = front_sides(resolved)
	var kinds: Variant = resolved.get("side_kinds", null)
	if kinds is Dictionary:
		for side: Variant in kinds:
			var kind: Variant = (kinds as Dictionary)[side]
			if kind is Dictionary and str((kind as Dictionary).get("kind", "")) == SEA_EDGE and str(side) in SIDES \
					and not str(side) in sides:
				sides.append(str(side))
	return sides

## A waterfront's water sides (readings_place.json `waterfront`.water_sides), which the sea meets right at the side.
static func front_sides(resolved: Dictionary) -> Array[String]:
	var sides: Array[String] = []
	var front: Variant = resolved.get("waterfront", null)
	if front is Dictionary:
		for side: Variant in (front as Dictionary).get("water_sides", []):
			if str(side) in SIDES and not str(side) in sides:
				sides.append(str(side))
	return sides

## The sea level of a frame's storey (FIX.69), in the frame's own units (RectIndex.room_transform() with no origin;
## the window's y is this less RectIndex.units(origin).y). With waterfront rooms (front_sides()) or sides read as a sea
## edge on the storey: the median of their floors less SEA_DROP, or the median floor of its sea's water rooms
## (open_water(); a room of water in an instance is painted on its level floor) where that is lower -- so the sea of a
## frame with quays always stands SEA_DROP under them, never flush with their decks. With neither: the water rooms'
## median floor. NAN with no sea at all. The waterfronts are known only with `overlay`.
static func sea_level(catalogue: MapCatalogue, space: StringName, storey: int, overlay: MapOverlay = null) -> float:
	var layout: MapLayout = catalogue.layout
	var water: Array[float] = []
	var fronts: Array[float] = []
	for id: String in SpaceNesting.members_at(layout, space, storey):
		var floor_y: float = floor_in_frame(layout, id, space)
		if open_water(catalogue, id, "", overlay):
			water.append(floor_y)
		elif overlay != null and not sea_sides(overlay.resolve(catalogue, id)).is_empty() \
				and RoomSky.sky_of(catalogue, overlay, id) == RoomSky.OPEN:
			# A waterfront under the open sky only: one indoors or under rock has its water inside (FIX.73's second step).
			fronts.append(floor_y)
	# A ship moored in the frame (FIX.74, Map Editing's) floats SEA_DROP under its quay, as the sea stands under a
	# waterfront: the room it is entered from counts as a front, with or without the overlay.
	for ship: StringName in ship_children(layout, space):
		var anchor: String = str(layout.front_way(ship).get("room", ""))
		if layout.frame_of(anchor) == space and RectIndex.authored_cell(layout, anchor).z == storey:
			fronts.append(floor_in_frame(layout, anchor, space))
	var level: float = NAN
	if not water.is_empty():
		water.sort()
		level = water[water.size() / 2]
	if not fronts.is_empty():
		fronts.sort()
		var under: float = fronts[fronts.size() / 2] - SEA_DROP
		level = under if is_nan(level) else minf(level, under)
	# A ship's storey under its deck (FIX.77: Below Decks) has no water or waterfront of its own: the sea round its hull
	# is the deck's, the nearest storey over it that has one (InstanceSurround seeds it round the hull's inside).
	# A wreck's (MAPEDIT.6: the hold of the Sunken Ship, 110720) lies under the sea: its surface stands UNDER_SURFACE
	# over the hold's floor, as the water over a room at the bottom of it does, and the sea bed round the hull is level
	# with the floor under it (InstanceSurround's bed lies no higher than the ground round the rooms).
	if is_nan(level) and is_wreck(layout, space):
		var floors: Array[float] = []
		for id: String in SpaceNesting.members_at(layout, space, storey):
			floors.append(floor_in_frame(layout, id, space))
		if not floors.is_empty():
			floors.sort()
			return floors[floors.size() / 2] + UNDER_SURFACE
	if is_nan(level) and is_ship(layout, space):
		for up: int in range(storey + 1, storey + SHIP_STOREYS + 1):
			if not SpaceNesting.members_at(layout, space, up).is_empty():
				return sea_level(catalogue, space, up, overlay)
	return level

## How many storeys up from a ship's storey with no sea sea_level() looks for the deck's.
const SHIP_STOREYS: int = 3

## Whether a space is a ship at its mooring (MapLayout.ICONS "ship", FIX.74): its footprint is sea.
static func is_ship(layout: MapLayout, id: StringName) -> bool:
	return str(layout.space(id).get("icon", "")) == "ship"

## Whether a ship is a wreck on a sea bed (MAPEDIT.6, its `kind` "wreck"): it does not float, and its hold is under water.
static func is_wreck(layout: MapLayout, id: StringName) -> bool:
	return is_ship(layout, id) and str(layout.space(id).get("kind", "")) == "wreck"

## How far over a wreck's floor the sea's surface stands (sea_level()): MapTerrain.WATER_OVER, the water over a room
## at the bottom of it.
const UNDER_SURFACE: float = Grid.LEVEL_HEIGHT * 0.86

## The ships moored in the frame `space` (FIX.74), those whose parent it is; a wreck lies on the bed and is moored nowhere.
static func ship_children(layout: MapLayout, space: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in SpaceNesting.space_ids(layout):
		if is_ship(layout, id) and not is_wreck(layout, id) and StringName(str(layout.space(id).get("parent", ""))) == space:
			found.append(id)
	return found

## The sea level of the frame and storey a room stands in (sea_level()), NAN in the world's frame (whose sea is the
## land's) or with no sea in its frame.
static func of_room(catalogue: MapCatalogue, id: String, overlay: MapOverlay = null) -> float:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	if frame == MapLayout.WORLD:
		return NAN
	return sea_level(catalogue, frame, RectIndex.authored_cell(layout, id).z, overlay)

## A room's floor in its frame's own units, as sea_level() reads the floors (RectIndex.room_transform() with no origin).
static func floor_in_frame(layout: MapLayout, id: String, space: StringName) -> float:
	return RectIndex.room_transform(layout, id, space, Vector3i.ZERO).origin.y

## How far under a world room's floor the water across its side `side` lies (negative), from the floors of the rooms of
## water there (WATER, SHALLOW, RAPIDS); NAN with none. The sea cliffs' face (SeaCliffs.sea_drop()) reads it here, the
## floors being the layout's (the lint rule place_read keeps floor reads in src/map and src/ground).
static func water_drop_across(catalogue: MapCatalogue, id: String, side: int) -> float:
	var layout: MapLayout = catalogue.layout
	var lowest: float = INF
	for other: String in layout.beside(id, side):
		if catalogue.field(other, "terrain", "") in Vocab.terrain("water"):
			lowest = minf(lowest, layout.ground.room_floor(other))
	return NAN if lowest == INF else lowest - layout.ground.room_floor(id)

## A world room's floor as the sea reads it (GroundHeight.room_floor()), for a height measured against the room's floor.
static func world_floor(layout: MapLayout, id: String) -> float:
	return layout.ground.room_floor(id)
