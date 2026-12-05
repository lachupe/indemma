class_name SkyRule
extends RefCounted

# What is over a room: the open sky, a roof, or rock. One rule, read by the light (MapLighting.sky_of()),
# by the rules that find local spaces (SpaceRules.sky()) and by the raised rooms (MapElevation), each over
# the map as it reads it: the rules on MMapper's grid, before any layout exists, the other two on the
# layout's frames. It used to be written three times, and the copies had drifted: the raised rooms' knew
# nothing of deathtraps, of city rooms walled in by rock or sealed in a pocket of it, or of water under
# it, and the rules' nothing of water under rock. The rules still take no step for water (reads_water off)
# and do not yet take MMapper's SUNDEATH as the open sky (reads_sun off; SpaceRules.GridSky says why for
# both): everything else, all three read alike.
#
# The rule is this class. What it reads of a room and of the rooms round it is a reader's to give: a
# subclass overrides the facts below (OnLayout here; SpaceRules.GridSky for the rules). An instance
# remembers what it worked out -- rock, rooms walled in, pockets, bodies of water -- for itself alone and
# shares nothing with any other instance: one reader, one thread. It reads no scene and changes nothing
# outside itself, so a reader made on the loader thread or a worker thread may use it there.
#
# In order, a room is:
#
#   what the overlay states for it, where it states a sky -- for a room MMapper flags SUNDEATH, only what the
#   room's own entry states (a hand entry), never its region's or its terrain's;
#   the open sky where MMapper flags it SUNDEATH, unless its own entry's environment says it is inside
#   (then indoor() below roofs it): the sun reaches it, and the flag is a fact (the user,
#   2026-10-02; the proofreading's B1, 2026-10-03: tower tops, Zirakzigil's peak and Michel Delving's road
#   came out roofed through their INDOORS terrain, a few TUNNEL, rock or roof words, or Moria's region). A
#   reader's canopy or part roof over such a room stays a lighting hint, not a sky;
#   a deathtrap's (INDOORS says nothing of one): rock where its words say so, otherwise the sky most of
#   the rooms its ways join it to are under, the open sky where nothing says;
#   under rock, for a tunnel or a cavern;
#   for a city or indoor room: under rock where its words or the cave rooms on two of its sides say it
#   is cut into rock (under_rock()), or where rock walls it in on its ways out (enclosed_by_rock()); under
#   a roof where its words speak of a ceiling (ROOFED_WORDS);
#   under a roof where it is indoors (indoor(): the map's terrain and sun flag, or the overlay's
#   environment);
#   under rock, for a city or indoor room in a small pocket sealed by rock (sealed_by_rock());
#   under rock, for water whose body lies under the rock (sunless_water());
#   and otherwise under the open sky.

const OPEN: String = "open"
const ROOFED: String = "roofed"
const UNDERGROUND: String = "underground"
const SKIES: Array[String] = [OPEN, ROOFED, UNDERGROUND]
const CAVE_TERRAIN: Array[String] = ["TUNNEL", "CAVERN"]
const TOWN_TERRAIN: Array[String] = ["CITY", "INDOORS"]
const WATER_TERRAIN: Array[String] = ["WATER", "SHALLOW", "RAPIDS", "UNDERWATER"]
const INDOOR_TERRAIN: Array[String] = ["INDOORS", "TUNNEL", "CAVERN"]

## The sky a terrain alone gives (FIX.800 step 5, the one answer by terrain): rock over a tunnel or a cavern, a roof over INDOORS,
## the open sky over the rest. What a reader that knows only the terrain asks (MapOverlay.resolve() must not read the layout:
## WallKitRule.roofed(), RoomProps.applies()); a reader that knows the room asks RoomSky.sky_of(). The found layer records a
## room's sky only where sky() differs from this (found_tool.gd skies()); bake/sky.py mirrors it (tests/fixtures/parity/terrain_sky.json).
static func terrain_sky(terrain: String) -> String:
	if terrain in CAVE_TERRAIN:
		return UNDERGROUND
	if terrain == "INDOORS":
		return ROOFED
	return OPEN
## The ways out a room's rock, pocket and water are looked along, in this order.
const WAYS: Array[String] = ["north", "east", "south", "west", "up", "down"]
## The most rooms a pocket sealed by rock may hold. The workshops off the Blue Mountains city come in
## ones and twos, the largest pockets on the map that were lit as open ground hold six, and a larger
## group is the middle of something rather than a corner of it.
const POCKET_ROOMS: int = 6
## The most rooms of water one search follows. The lakes and streams under Moria run to a few dozen
## rooms; a body larger than this is a river of the open country, and is left to the sky.
const WATER_ROOMS: int = 80

## What a room is to a pocket sealed by rock (pocket_side()).
const OUTSIDE: int = 0
const POCKET: int = 1
const ROCK: int = 2

## Whether the rule takes its step for water under the rock (sunless_water()). Every reader does but the
## rules' for now (SpaceRules.GridSky says why).
var reads_water: bool = true
## Whether the rule takes MMapper's SUNDEATH as the open sky (sunlit()). Every reader does but the rules' for now
## (SpaceRules.GridSky says why).
var reads_sun: bool = true
## Each instance's own expressions: a RegEx is not shared between threads.
## The words (and, later, the sizes) the rule reads: the catalogue's RuleSettings where it is made over one, else the
## built-in defaults.
var settings: RuleSettings = RuleSettings.new()
## What this instance worked out, by room: rock by the map alone, rooms walled in by rock (one
## dictionary for each depth looked), pockets sealed by rock, and water under rock.
var _rock: Dictionary = {}
var _walled: Array[Dictionary] = [{}, {}, {}]
var _sealed: Dictionary = {}
var _water: Dictionary = {}
## Which rooms two sides of cave terrain flank (flanked_by_rock()).
var _flanked: Dictionary = {}

## Forgets which rooms are in a pocket sealed by rock and which water is under rock: both read the skies
## the overlay states round them, which an edit can change. What is rock by the map alone is kept.
func forget_pockets() -> void:
	_sealed.clear()
	_water.clear()

# --- The facts, a reader's to give ---------------------------------------------------------------

## The sky the overlay states for a room -- its own entry's, else its region's, else its terrain's -- or
## "" where it states none.
func stated_sky(_room: Variant) -> String:
	return ""

## The environment the overlay states for a room, "interior" or "outdoor", or "" where it states none.
func environment(_room: Variant) -> String:
	return ""

## What the room's own overlay entry states for one field ("sky", "environment"), its region's and its
## terrain's left out, or "" where it states none: a hand entry, which outranks MMapper's sun flag where the
## region's and the terrain's do not.
func own_stated(_room: Variant, _field: String) -> String:
	return ""

## A room's terrain on MMapper's map, FIELD where it has none.
func terrain(_room: Variant) -> String:
	return "FIELD"

## What the map says of the sun in a room: "SUNDEATH", "NO_SUNDEATH" or "".
func sundeath(_room: Variant) -> String:
	return ""

func deathtrap(_room: Variant) -> bool:
	return false

## A room's name and description, lower case, each run of spaces made one.
func words(_room: Variant) -> String:
	return ""

## The rooms across one side of a room (Grid.SIDES order), as the reader sees them: on MMapper's
## grid, or in the room's frame.
func beside(_room: Variant, _side: int) -> Array:
	return []

## The rooms a room's exits lead to in the six directions of WAYS, in that order.
func ways(_room: Variant) -> Array:
	return []

## The rooms any of a room's exits lead to, whatever their direction: a deathtrap's neighbours.
func every_way(_room: Variant) -> Array:
	return []

# --- The rule ------------------------------------------------------------------------------------

## Whether MMapper flags a room SUNDEATH: the sun reaches it, which is a fact of the game. Always false for a reader
## that does not take the flag yet (reads_sun).
func sunlit(room: Variant) -> bool:
	return reads_sun and sundeath(room) == "SUNDEATH"

## The sky the rule takes as stated for a room: the overlay's (stated_sky()), but for a room the map flags
## SUNDEATH only its own entry's (own_stated()), since a region's or a terrain's sky is a guess about many
## rooms and the flag is a fact about this one.
func sky_said(room: Variant) -> String:
	return own_stated(room, "sky") if sunlit(room) else stated_sky(room)

## The environment the rule takes as stated, as sky_said() takes the sky.
func environment_said(room: Variant) -> String:
	return own_stated(room, "environment") if sunlit(room) else environment(room)

## The sky a room is drawn under (the user, 2026-10-10, TODO B.6 P3b: "Look-only sky"): its own entry's `look_sky`
## where it states one, else sky(). For the look alone -- the light, a roof or a ceiling, the dark of rock -- never for
## which space, cave or frame a room belongs to (SpaceRules reads the stated `sky`). MUME's sun flag wins: a room the
## map flags SUNDEATH stays under the open sky, and one flagged NO_SUNDEATH is never drawn open by it.
func look_sky(room: Variant) -> String:
	var look: String = own_stated(room, "look_sky")
	if look in SKIES:
		if sunlit(room):
			return OPEN
		if not (look == OPEN and sundeath(room) == "NO_SUNDEATH"):
			return look
	return sky(room)

## The sky over a room: OPEN, ROOFED or UNDERGROUND, as the header says.
func sky(room: Variant) -> String:
	var stated: String = sky_said(room)
	if stated in SKIES:
		return stated
	# A hand that says the room is inside (its own `environment`) still roofs it, through indoor() below.
	if sunlit(room) and environment_said(room) != "interior":
		return OPEN
	var ground: String = terrain(room)
	if ground == "INDOORS" and deathtrap(room):
		return deathtrap_sky(room)
	if ground in CAVE_TERRAIN:
		return UNDERGROUND
	if ground in TOWN_TERRAIN:
		if under_rock(room) or enclosed_by_rock(room):
			return UNDERGROUND
		# A city room that speaks of its own ceiling is inside something, and rain must not fall in it; one the
		# map flags SUNDEATH never comes here (sunlit() above), its ceiling words a lighting hint at most.
		if roofed_words(room):
			return ROOFED
	if built_indoor(room):
		return ROOFED
	if ground in TOWN_TERRAIN and sealed_by_rock(room):
		return UNDERGROUND
	if reads_water and ground in WATER_TERRAIN and sunless_water(room):
		return UNDERGROUND
	return OPEN

## The sky over a deathtrap, whose terrain says nothing: nobody comes back to see it, and MMapper marks
## every one INDOORS -- a crevice in the Redhorn Pass, a canyon, the air off a tower's roof among them.
## Its own words put it under rock; otherwise it is where the rooms its ways join it to are, under rock, a
## roof or the open sky, and in the open where nothing says. One the map flags SUNDEATH is in the open.
func deathtrap_sky(room: Variant) -> String:
	if sunlit(room):
		return OPEN
	if under_rock(room):
		return UNDERGROUND
	var counts: Dictionary[String, int] = {}
	for other: Variant in every_way(room):
		if other != room and not deathtrap(other):
			var over: String = sky(other)
			counts[over] = counts.get(over, 0) + 1
	var best: String = OPEN
	for kind: String in [UNDERGROUND, ROOFED]:
		if counts.get(kind, 0) > counts.get(best, 0):
			best = kind
	return best

## Whether a room is indoors: a building, a tunnel or a cavern, or a city room the sun does not reach,
## where the overlay states no environment; a deathtrap as its sky says. Never a room the map flags SUNDEATH,
## whatever its terrain, unless its own overlay entry says it is (environment_said()).
## Also a room the rule puts under rock that the map does not call indoors (rock_over()): a cave lake, a dwarven hall.
func indoor(room: Variant) -> bool:
	return inside_of(room, true)

## indoor() as the map's terrain and sun flag alone say it, without rock_over(): the sky's own step for a roof, which
## must not take a room the next steps put under rock (a pocket sealed by rock, water under it) as merely roofed.
func built_indoor(room: Variant) -> bool:
	return inside_of(room, false)

func inside_of(room: Variant, with_rock: bool) -> bool:
	var ground: String = terrain(room)
	var inside: bool = ground in INDOOR_TERRAIN or (ground == "CITY" and sundeath(room) == "NO_SUNDEATH")
	if ground == "INDOORS" and deathtrap(room):
		inside = deathtrap_sky(room) != OPEN
	elif with_rock and not inside and not sunlit(room) and rock_over(room):
		inside = true
	if sunlit(room):
		inside = false
	var said: String = environment_said(room)
	return inside if said.is_empty() else said == "interior"

## Whether the rule puts a room the map does not call indoors under rock all the same: a city room cut into the
## rock, walled in or sealed by it (a dwarven city's halls, CITY on the map with no sun flag), or water under the
## rock (a lake in a cave). Such a room is inside: no rain, no shore, the light of a cave (the proofreading's B3,
## the user's Y.3, 2026-10-03: 146 underground water rooms and 117 dwarven and elven halls had an underground sky
## and were drawn as outdoors). Asks the sky's steps that put a room under rock, never sky() itself, which asks
## indoor().
func rock_over(room: Variant) -> bool:
	var stated: String = sky_said(room)
	if stated in SKIES:
		return stated == UNDERGROUND
	var ground: String = terrain(room)
	if ground in TOWN_TERRAIN:
		return under_rock(room) or enclosed_by_rock(room) or sealed_by_rock(room)
	return reads_water and ground in WATER_TERRAIN and sunless_water(room)

## Whether a room is cut into the rock, by its own words or by the cave rooms on two of its sides -- not
## merely roofed.
func under_rock(room: Variant) -> bool:
	return settings.regex("under_rock_words").search(words(room)) != null or flanked_by_rock(room)

## Whether a room is under a roof or the ground by its own words, or by being flanked by the rock it was
## cut from.
func roofed_words(room: Variant) -> bool:
	return settings.regex("roofed_words").search(words(room)) != null or flanked_by_rock(room)

## At least two sides of a room open onto cave terrain. Kept by room (P.19, 2026-10-23: four beside() a question, asked
## by every sky, under_rock() and roofed_words() of the same rooms), forgotten where the reader's rooms beside move
## (beside_moved()).
func flanked_by_rock(room: Variant) -> bool:
	if beside_moved():
		_flanked.clear()
	if _flanked.has(room):
		return _flanked[room]
	var rock: int = 0
	for side: int in range(4):
		for other: Variant in beside(room, side):
			if terrain(other) in CAVE_TERRAIN:
				rock += 1
				break
	_flanked[room] = rock >= 2
	return rock >= 2

## Whether the rooms beside() reads may have moved since flanked_by_rock() last kept an answer: never for a reader on a
## map that does not move (MMapper's grid); OnLayout watches its layout's counts of changes.
func beside_moved() -> bool:
	return false

## Rock by the map alone: cave terrain, or a city or indoor room whose words or cave neighbours put it
## under rock; never a room the map flags SUNDEATH, which is under the open sky.
func rock_of(room: Variant) -> bool:
	if _rock.has(room):
		return _rock[room]
	var ground: String = terrain(room)
	var found: bool = not sunlit(room) and (ground in CAVE_TERRAIN or (ground in TOWN_TERRAIN and under_rock(room)))
	_rock[room] = found
	return found

## Whether a city or indoor room is walled in by rock on its ways out: at least two of its neighbours are
## under rock, and more of them than open ground, looking `depth` - 1 rooms further where a neighbour is
## itself such a room. A room the map says the sun reaches is never.
##
## A dwarven city is CITY on the map and says it is cut from rock in some rooms and not in others -- a
## tavern, a workshop, a stretch of the passage that only speaks of Dwarves at work -- so walking along one
## main passage went rock, roof, rock, open sky, roof: the light swung between darkness and daylight at
## every step.
func enclosed_by_rock(room: Variant, depth: int = 2) -> bool:
	var kept: Dictionary = _walled[clampi(depth, 0, 2)]
	if kept.has(room):
		return kept[room]
	var found: bool = false
	if terrain(room) in TOWN_TERRAIN and sundeath(room) != "SUNDEATH":
		var rock: int = 0
		var ground: int = 0
		var seen: Dictionary = {}
		for other: Variant in ways(room):
			if seen.has(other) or other == room:
				continue
			seen[other] = true
			if rock_of(other) or (depth > 1 and enclosed_by_rock(other, depth - 1)):
				rock += 1
			elif not terrain(other) in TOWN_TERRAIN:
				ground += 1
		found = rock >= 2 and rock > ground
	kept[room] = found
	return found

## What a room is to a pocket sealed by rock: ROCK when it is under rock, POCKET when it is a city or
## indoor room the sun does not reach, and OUTSIDE when it is anything else -- open ground, a street the
## sun reaches, a field -- through which the sky can be reached. A sky stated in the overlay is taken as
## it stands (sky_said()).
func pocket_side(room: Variant) -> int:
	var said: String = sky_said(room)
	if said == UNDERGROUND:
		return ROCK
	if said == OPEN:
		return OUTSIDE
	if said.is_empty() and (rock_of(room) or enclosed_by_rock(room)):
		return ROCK
	if terrain(room) in TOWN_TERRAIN and sundeath(room) != "SUNDEATH":
		return POCKET
	return OUTSIDE

## Whether a city or indoor room lies in a small pocket sealed by rock: every way out of it, and of the
## city or indoor rooms it opens onto, leads to rock or back into the pocket, at least one leads to rock,
## and the pocket holds no more than POCKET_ROOMS rooms. The Wool-Workers on the lowest level of the
## dwarven city opens only onto Kizdin Crafts, which is rock, and onto the Weavers, a dead end: neither has
## two rock neighbours, so enclosed_by_rock() let both through. Remembered for the room asked about only:
## ways out can run one way, so what one room reaches says nothing certain about the rooms it reaches.
func sealed_by_rock(room: Variant) -> bool:
	if not _sealed.has(room):
		_sealed[room] = search_pocket(room)
	return _sealed[room]

## The search behind sealed_by_rock(): out through every pocket room it reaches, stopping at the first
## way out to anything else or once the pocket is too large to be one.
func search_pocket(room: Variant) -> bool:
	if pocket_side(room) != POCKET:
		return false
	var group: int = 1
	var queue: Array = [room]
	var seen: Dictionary = {room: true}
	var rock: int = 0
	var head: int = 0
	while head < queue.size():
		var at: Variant = queue[head]
		head += 1
		for other: Variant in ways(at):
			if seen.has(other):
				continue
			seen[other] = true
			match pocket_side(other):
				ROCK:
					rock += 1
				POCKET:
					group += 1
					if group > POCKET_ROOMS:
						return false
					queue.append(other)
				_:
					return false
	return rock > 0

## Whether a room of water lies under the rock: the body of water it belongs to -- the rooms of water its
## ways lead through, none with a sky stated -- touches rock and no open country at all, or the room says
## it is underground (`sunless_words`) where its body touches rock and no open country lies beside it. A
## room the map says the sun reaches is never under rock, and a body with one in it is not either, but for
## the rooms that say they are. MUME gives an underground lake or river the terrain of any water, and its
## sun flag is more often unmapped than NO_SUNDEATH. Words alone are not enough: a river on the plains
## "spews to the surface from underground". A body's answer is worked out once for every room of it.
func sunless_water(room: Variant) -> bool:
	if _water.has(room):
		return _water[room]
	# Asked again while it is being worked out, the room is not yet under rock.
	_water[room] = false
	var body: Array = [room]
	var queue: Array = [room]
	var seen: Dictionary = {room: true}
	var rock: int = 0
	var ground: int = 0
	var sunlit: bool = water_says(room) < 0
	var head: int = 0
	while head < queue.size() and body.size() <= WATER_ROOMS:
		var at: Variant = queue[head]
		head += 1
		for other: Variant in ways(at):
			if seen.has(other):
				continue
			seen[other] = true
			var said: String = sky_said(other)
			if terrain(other) in WATER_TERRAIN and said.is_empty():
				body.append(other)
				queue.append(other)
				sunlit = sunlit or water_says(other) < 0
			elif said == UNDERGROUND or (said.is_empty() and (rock_of(other) or enclosed_by_rock(other))):
				rock += 1
			elif said == OPEN or open_ground(other):
				ground += 1
	var whole: bool = not sunlit and body.size() <= WATER_ROOMS and rock > 0 and ground == 0
	for member: Variant in body:
		var says: int = water_says(member)
		_water[member] = says >= 0 and (whole or (says > 0 and rock > 0 and not near_open(member)))
	return _water[room]

## Whether a room is open country to sunless_water(): not a cave, not a house or a room indoors, which
## could be either, not a street the map keeps out of the sun, and water only where the map says the sun
## reaches it. Read from the map rather than from sky(), which a deathtrap beside the water would ask of
## the water again.
func open_ground(room: Variant) -> bool:
	var ground: String = terrain(room)
	var sun: String = sundeath(room)
	if ground in WATER_TERRAIN:
		return sun == "SUNDEATH"
	if ground == "INDOORS" or ground in CAVE_TERRAIN:
		return false
	return not (ground == "CITY" and sun == "NO_SUNDEATH")

## Whether open country (open_ground()) lies beside a room of water, or beside the water next to it.
func near_open(room: Variant) -> bool:
	for other: Variant in ways(room):
		if not terrain(other) in WATER_TERRAIN:
			if open_ground(other) and not rock_of(other):
				return true
			continue
		for far: Variant in ways(other):
			if not terrain(far) in WATER_TERRAIN and open_ground(far) and not rock_of(far):
				return true
	return false

## What a room of water says of itself: 1 that it is under the ground, -1 that the map says the sun
## reaches it (SUNDEATH), and 0 nothing.
func water_says(room: Variant) -> int:
	if sundeath(room) == "SUNDEATH":
		return -1
	return 1 if says_sunless(room) else 0

## Whether a room's words say it is underground (`sunless_words`).
func says_sunless(room: Variant) -> bool:
	return settings.regex("sunless_words").search(words(room)) != null

# --- The window's reader ---------------------------------------------------------------------------

## The rule over the layout's frames: the catalogue's rooms, the overlay's stated skies and environments
## read from its layers directly (the room's own entry, its region's, its terrain's, as
## MapOverlay.resolve() lays them), and the rooms beside a room in its frame (MapLayout.beside()). `layout`
## is the layout to read where it is not the catalogue's own yet -- MapElevation's solve of a layout laid
## out again on a worker thread -- and null for the catalogue's, whichever that is when asked.
## `known_exits` says whether a deathtrap's neighbours are the rooms of the exits the character knows
## (MapCatalogue.exits_of(), Discovery mode), which only the main thread may ask; otherwise every exit of
## the map counts.
class OnLayout extends SkyRule:
	var catalogue: MapCatalogue
	var overlay: MapOverlay
	var layout: MapLayout
	var known_exits: bool = false
	## The map's sun flag by room (sundeath()); the layout and its counts of changes flanked_by_rock() was kept under.
	var _sun: Dictionary[String, String] = {}
	var _sun_of: int = 0
	var _beside_stamp := PackedInt64Array()

	func _init(map: MapCatalogue = null, visuals: MapOverlay = null, on: MapLayout = null, known: bool = false) -> void:
		if map != null:
			settings = map.rule_settings
		catalogue = map
		overlay = visuals
		layout = on
		known_exits = known

	func stated_sky(room: Variant) -> String:
		return OPEN if vessel_deck(str(room)) else stated(str(room), "sky")

	func environment(room: Variant) -> String:
		return "outdoor" if vessel_deck(str(room)) else stated(str(room), "environment")

	## Whether the hand lists a room as a vessel's deck (its own `waterfront` of kind "vessel", TODO FIX.77): it lies
	## under the open sky whatever its terrain says (MMapper has the White Ship's decks INDOORS). Said here, to the
	## drawing alone, and not as a `sky` or an `environment` in a layer: the space rules read those too
	## (SpaceRules.GridSky), and an open deck stated there split Below Decks out of its ship's frame into a house of
	## its own (tools/readings_skies.py, the six decks it leaves out).
	func vessel_deck(id: String) -> bool:
		if overlay == null:
			return false
		var own: Variant = overlay.rooms().get(id)
		var front: Variant = (own as Dictionary).get("waterfront") if own is Dictionary else null
		return front is Dictionary and str((front as Dictionary).get("kind", "")) == "vessel"

	func own_stated(room: Variant, field: String) -> String:
		if overlay == null:
			return ""
		var own: Variant = overlay.rooms().get(str(room))
		return str(own[field]) if own is Dictionary and (own as Dictionary).has(field) else ""

	## What the overlay's layers state of a room for one field (MapOverlay.stated()); "" where none states it.
	func stated(id: String, field: String) -> String:
		return "" if overlay == null else overlay.stated(catalogue, id, field)

	func terrain(room: Variant) -> String:
		return catalogue.field(str(room), "terrain", "FIELD")

	## The map's sun flag, kept by room: a catalogue is read once and not changed (a new map is a new catalogue, and a new
	## slot of RoomSky), and the rule asks it of a room many times a sky (sky_said(), environment_said(), inside_of()).
	func sundeath(room: Variant) -> String:
		var id: String = str(room)
		if _sun_of != catalogue.get_instance_id():
			_sun.clear()
			_sun_of = catalogue.get_instance_id()
		if not _sun.has(id):
			_sun[id] = catalogue.field(id, "sundeath", "")
		return _sun[id]

	func beside_moved() -> bool:
		var on: MapLayout = layout if layout != null else catalogue.layout if catalogue != null else null
		var now := PackedInt64Array([on.get_instance_id(), on.version, on.places.version, on.surface_version, on.elevation_version]) \
			if on != null else PackedInt64Array()
		if now == _beside_stamp:
			return false
		_beside_stamp = now
		return true

	func deathtrap(room: Variant) -> bool:
		return "DEATHTRAP" in (catalogue.rooms[str(room)]["fields"] as Dictionary).get("loadflag", [])

	func words(room: Variant) -> String:
		var id: String = str(room)
		return RoomWords.joined(catalogue, id)

	func beside(room: Variant, side: int) -> Array:
		return (layout if layout != null else catalogue.layout).beside(str(room), side)

	func ways(room: Variant) -> Array:
		var found: Array = []
		for direction: String in WAYS:
			found.append_array(ExitRule.of_room(catalogue.rooms, str(room), direction))
		return found

	func every_way(room: Variant) -> Array:
		var id: String = str(room)
		var exits: Dictionary = catalogue.exits_of(id) if known_exits else catalogue.rooms[id]["exits"]
		var found: Array = []
		for direction: String in exits:
			found.append_array(ExitRule.of_room(catalogue.rooms, id, direction))
		return found
