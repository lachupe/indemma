class_name SpaceRulesMap
extends RefCounted

# The map as the space rules read it, moved out of SpaceRules (docs/current/architecture.md, "Split files"): every room
# numbered and its ways flattened into arrays, what the rules make of it as they go, what they found, and the small
# questions every rule asks of a room (its words, its sky, what the overlay states for it). The rule families
# (SpaceRulesFrames, SpaceRulesFinds) and the driver with its cache (SpaceRules) extend this, so that their code
# reads the arrays as its own members, as fast as before the split and unchanged by it; everything here is still
# reached through SpaceRules. RulesHash.SOURCES names this file, since the rules' results depend on it.

## Direction codes, in Grid.SIDES order, then up and down; OTHER for a way MMapper names
## otherwise.
const WEST: int = 0
const NORTH: int = 1
const EAST: int = 2
const SOUTH: int = 3
const UP: int = 4
const DOWN: int = 5
const OTHER: int = 6
const DIRECTIONS: Array[String] = ["west", "north", "east", "south", "up", "down"]
const OPPOSITE: Array[int] = [EAST, SOUTH, WEST, NORTH, DOWN, UP, OTHER]
## Exit flags, as bits.
const F_DOOR: int = 1
const F_ROAD: int = 2
const F_ODD: int = 4
const F_MULTI: int = 8
## Skies, as MapLighting names them, by code.
const SKY_OPEN: int = 1
const SKY_ROOFED: int = 2
const SKY_ROCK: int = 3
const SKY_NAMES: Array[String] = ["", "open", "roofed", "underground"]
const CAVE_TERRAIN: Array[String] = ["TUNNEL", "CAVERN"]
const TOWN_TERRAIN: Array[String] = ["CITY", "INDOORS"]


# --- What the rules found ------------------------------------------------------------------------

## The spaces found, by id, each an entry in the overlay's shape as far as a hand could write one
## (`name`, `anchor` with map ids, `icon`, `origin: rule`, `evidence`) and what the rules know
## besides, which a hand never writes:
##
##   rule, rules    the rule that found it, and every rule that had a say (a tower merged into its
##                  patch leaves "tower" here)
##   members        its rooms by map id, the rooms of the spaces nested in it included
##   own            its rooms by map id, less those
##   kind           the kind of place (KINDS), of which `icon` is the model
##   way            "up" or "down" where it is entered by a way up or down, else ""
##   flags          what a hand may want to look at, each {"kind", "reason"}
var entries: Dictionary[StringName, Dictionary] = {}
## What the rules counted on the way: the raw cut and components, merges, what was kept in a frame.
var census: Dictionary = {}
## Candidates the rules looked at and left out, each {"rule", "rooms", "reason"}.
var dropped: Array[Dictionary] = []
## How long the rules took, in milliseconds, and where this result came from: "run" where they ran
## just now, "cache" where it was read from the file a run left, "memory" where this session had it.
var elapsed_ms: float = 0.0
var source: String = ""
## What the result was worked out from: the map's hash, the rules' version and source, and the sky
## the overlay states (see fingerprint()).
var key: String = ""

# --- The map, as arrays --------------------------------------------------------------------------

var _rooms: Dictionary[String, Dictionary]
var _cells: Dictionary[Vector3i, Array]
## The overlay's sections the sky rule reads, every layer merged.
var _stated: Dictionary = {}
## Room index -> map id, in the map's numeric order, and back.
var _ids: PackedStringArray = []
var _index: Dictionary[String, int] = {}
var _x: PackedInt32Array = []
var _y: PackedInt32Array = []
var _z: PackedInt32Array = []
var _terrain: PackedStringArray = []
var _area: PackedStringArray = []
var _name: PackedStringArray = []
## Every way out of every room that leads to a room of the map, one entry per target: room i's are
## _out_start[i] up to _out_start[i + 1]. Ways in are listed by room the same way, as indices into
## these.
var _out_start: PackedInt32Array = []
var _out_from: PackedInt32Array = []
var _out_to: PackedInt32Array = []
var _out_dir: PackedByteArray = []
var _out_flags: PackedByteArray = []
var _out_door: PackedStringArray = []
## Whether each way spans CUT cells or more.
var _out_long: PackedByteArray = []
var _in_start: PackedInt32Array = []
var _in_exit: PackedInt32Array = []
## Skies by room (0 until asked), and the sky rule that works them out (sky_rule()).
var _sky: PackedByteArray = []
var _sky_rule: GridSky = null
var _text: Dictionary[int, String] = {}
var _re: Dictionary[String, RegEx] = {}
## The thresholds and words the rules read (RuleSettings): the catalogue's, the built-in defaults for rules over none.
var settings: RuleSettings
## Every kind's words as one pattern, a group each in `settings.kinds` order.
var _kinds: RegEx

# --- What the rules make of it -------------------------------------------------------------------

## The part of the map each room is in after the cut and the merges, and each part's parent: -1 for
## the main world.
var _frame: PackedInt32Array = []
var _frame_parent: Dictionary[int, int] = {}
var _frame_rule: Dictionary[int, String] = {}
var _frame_rooms: Dictionary[int, PackedInt32Array] = {}
## The part each room was in before two patches were merged: a merged place keeps the anchor of its
## largest piece, which is the part that kept its number.
var _piece: PackedInt32Array = []
## The flags a hand may want to look at, by frame, found before the frames become spaces.
var _frame_flags: Dictionary[int, Array] = {}
var _world: int = -1
## Every space, as it is settled: {"rule", "rules", "home", "claimed" (PackedInt32Array), ...}; the
## frames of the first two rules come first, one each, and a room's owner is the space holding it,
## -1 for the world.
var _spaces: Array[Dictionary] = []
var _space_of_frame: Dictionary[int, int] = {}
var _owner: PackedInt32Array = []

# --- The map as arrays ---------------------------------------------------------------------------

## Numbers every room in the map's numeric order and flattens its ways out and in.
func index_map() -> void:
	var numbers := PackedInt64Array()
	numbers.resize(_rooms.size())
	var at: int = 0
	for id: String in _rooms:
		numbers[at] = int(id)
		at += 1
	numbers.sort()
	var count: int = numbers.size()
	_ids.resize(count)
	_x.resize(count)
	_y.resize(count)
	_z.resize(count)
	_terrain.resize(count)
	_area.resize(count)
	_name.resize(count)
	for i: int in range(count):
		var id: String = str(numbers[i])
		_ids[i] = id
		_index[id] = i
	for i: int in range(count):
		var room: Dictionary = _rooms[_ids[i]]
		var p: Array = room["map_position_enu"]
		_x[i] = int(p[0])
		_y[i] = int(p[1])
		_z[i] = int(p[2])
		var fields: Dictionary = room["fields"]
		_terrain[i] = str(fields["terrain"][0]) if fields.has("terrain") else "FIELD"
		_area[i] = str(fields["area"][0]).strip_edges() if fields.has("area") else ""
		_name[i] = str(room["name"])
	_out_start.resize(count + 1)
	for i: int in range(count):
		_out_start[i] = _out_to.size()
		var exits: Dictionary = _rooms[_ids[i]]["exits"]
		for direction: String in exits:
			var entry: Dictionary = exits[direction]
			var flags: Array = entry["flags"]
			if not flags.has("EXIT"):
				continue
			var outgoing: Array = entry["outgoing"]
			var code: int = DIRECTIONS.find(direction)
			if code < 0:
				code = OTHER
			var bits: int = 0
			if flags.size() > 1:
				if flags.has("DOOR"):
					bits |= F_DOOR
				if flags.has("ROAD"):
					bits |= F_ROAD
				if flags.has("RANDOM") or flags.has("SPECIAL") or flags.has("FALL"):
					bits |= F_ODD
			if outgoing.size() > 1:
				bits |= F_MULTI
			var door: String = entry["door_name"]
			for target: String in outgoing:
				if not _index.has(target):
					continue
				_out_from.append(i)
				_out_to.append(_index[target])
				_out_dir.append(code)
				_out_flags.append(bits)
				_out_door.append(door)
	_out_start[count] = _out_to.size()
	_out_long.resize(_out_to.size())
	for e: int in range(_out_to.size()):
		var a: int = _out_from[e]
		var b: int = _out_to[e]
		if absi(_x[b] - _x[a]) + absi(_y[b] - _y[a]) + absi(_z[b] - _z[a]) >= settings.space_cut:
			_out_long[e] = 1
	# Ways in, by the room they lead to.
	var incoming: PackedInt32Array = []
	incoming.resize(count + 1)
	for e: int in range(_out_to.size()):
		incoming[_out_to[e] + 1] += 1
	for i: int in range(count):
		incoming[i + 1] += incoming[i]
	_in_start = incoming.duplicate()
	_in_exit.resize(_out_to.size())
	var fill: PackedInt32Array = incoming.duplicate()
	for e: int in range(_out_to.size()):
		var j: int = _out_to[e]
		_in_exit[fill[j]] = e
		fill[j] += 1
	_sky.resize(count)
	# A sky rule of an earlier index remembered rooms by the old numbers.
	_sky_rule = null
	census["rooms"] = count
	census["exits"] = _out_to.size()

func manhattan(a: int, b: int) -> int:
	return absi(_x[b] - _x[a]) + absi(_y[b] - _y[a]) + absi(_z[b] - _z[a])

## A count with its noun, as the evidence says it: "1 room", "3 rooms", "no rooms". The plural is
## the noun with an s unless it is given.
static func counted(n: int, noun: String, plural: String = "") -> String:
	if n == 1:
		return "1 " + noun
	var many: String = plural if not plural.is_empty() else noun + "s"
	return ("no " if n == 0 else str(n) + " ") + many

## A room's words, as MapPresentation.room_text reads them.
func text_of(i: int) -> String:
	if _text.has(i):
		return _text[i]
	var room: Dictionary = _rooms[_ids[i]]
	var words: String = normalize(_name[i] + " . " + str(room["fields"].get("description", [""])[0]))
	_text[i] = words
	return words

## The kinds (KINDS) whose words a text has, as bits in KINDS order. A dark tower is a tower too.
func kinds_in(words: String) -> int:
	if words.is_empty():
		return 0
	var bits: int = 0
	for found: RegExMatch in _kinds.search_all(words):
		for k: int in range(settings.kinds.size()):
			if found.get_start(k + 1) >= 0:
				bits |= 1 << k
				break
	if bits & 1:
		bits |= 2
	return bits

func normalize(words: String) -> String:
	return _re["spaces"].sub(words.to_lower(), " ", true).strip_edges()

func name_words(i: int) -> String:
	return normalize(_name[i])

# --- The sky, SkyRule's, on MMapper's grid --------------------------------------------------------

## What the overlay states for a room: MapOverlay.stated_in() over the snapshot, on MMapper's own terrain.
func stated(i: int, field: String) -> String:
	return MapOverlay.stated_in(_stated, _ids[i], _area[i], _terrain[i], field)

## The sky over a room, SKY_OPEN, SKY_ROOFED or SKY_ROCK: the one sky rule (SkyRule) the light and the
## raised rooms read too, over MMapper's grid (GridSky), remembered by room.
func sky(i: int) -> int:
	if _sky[i] != 0:
		return _sky[i]
	var found: int = maxi(SKY_NAMES.find(sky_rule().sky(i)), SKY_OPEN)
	_sky[i] = found
	return found

## The sky over a room by its map id, as a word (SKY_NAMES), once the map is indexed (index_map()): what a
## test or a tool compares with the light's. "" for a room the index does not hold.
func sky_name(id: String) -> String:
	return SKY_NAMES[sky(_index[id])] if _index.has(id) else ""

## The sky rule over this map's arrays, made the first time a sky is asked for and let go with them
## (release()).
func sky_rule() -> GridSky:
	if _sky_rule == null:
		_sky_rule = GridSky.new(self)
	return _sky_rule

func sundeath(i: int) -> String:
	return str(_rooms[_ids[i]]["fields"].get("sundeath", [""])[0])

func deathtrap(i: int) -> bool:
	return "DEATHTRAP" in _rooms[_ids[i]]["fields"].get("loadflag", [])

## The kinds of death a deathtrap's words tell (death_kind()), in the order they are tried: a plunge into flames is fire, a
## waterfall's or a maelstrom's pool is water, only then a fall; "other" has no such words, or none at all.
const DEATH_KINDS: Array[String] = ["fire", "water", "fall", "other"]
# (the lists: data/vocab/room_words.json, "space_rules_map.DEATH_FIRE", "DEATH_WATER", "DEATH_FALL", in the order of DEATH_KINDS)

## What a deathtrap's words say kills there, one of DEATH_KINDS (FEAT.91 packages 5 and 20, the user: "deathtraps ... usually are
## also falls"). The one rule of the falls: fall_cell() here, MapLayout.fall_cell() and the bake's `falls` (bake/inputs/bake_facts_step.py,
## which the bake's drops (bake/side_plan/side_facts.py death_facts()) and the story's fall edges read) all ask it.
static func death_kind(words: String) -> String:
	var rules: Array[RegEx] = [WordLists.rx("space_rules_map.DEATH_FIRE"), WordLists.rx("space_rules_map.DEATH_WATER"), WordLists.rx("space_rules_map.DEATH_FALL")]
	for k: int in rules.size():
		if rules[k].search(words) != null:
			return DEATH_KINDS[k]
	return DEATH_KINDS[-1]

## Whether a room is a fall: a deathtrap whose words say the way in is a step off an edge (death_kind() "fall"). The step into it
## is no walk; the land falls away right past the edge of the room stepping in (bake/side_plan/side_facts.py death_facts(), FIX.493); the room is not drawn,
## as every deathtrap.
func fall_cell(i: int) -> bool:
	return deathtrap(i) and death_kind(text_of(i)) == "fall"

## Whether a room is the inside of a building (MapBuildings.encloses): what the overlay says, else
## whether it is roofed.
func encloses(i: int) -> bool:
	var said: String = stated(i, "building")
	if said == "true":
		return true
	if said == "false":
		return false
	return sky(i) == SKY_ROOFED

## Whether a room of open sky to the rules is in fact under the rock: the map says no sun reaches it,
## and its words say it is underground (`sunless_words`) or cut into rock. A cave does not open onto it: a
## cave room off an underground river is more of the same underground, not a place of its own with a
## mouth.
func sunless_under_rock(i: int) -> bool:
	return sundeath(i) == "NO_SUNDEATH" and (sky_rule().says_sunless(i) or sky_rule().under_rock(i))

## Whether a city or indoor room lies in a small pocket sealed by rock (SkyRule.sealed_by_rock()).
func sealed_by_rock(i: int) -> bool:
	return sky_rule().sealed_by_rock(i)

## The sky rule (SkyRule) as the rules read the map: rooms by their index, the rooms beside one on
## MMapper's grid -- the layout does not exist yet, it is what the rules are for -- and the skies,
## environments and regions the overlay states. It knows the rules it reads by a weak reference: they
## hold it, and the two holding each other would never be freed.
class GridSky extends SkyRule:
	## The ways of WAYS by the rules' direction codes: north, east, south, west, up, down.
	const WAY_CODES: Array[int] = [SpaceRules.NORTH, SpaceRules.EAST, SpaceRules.SOUTH, SpaceRules.WEST, SpaceRules.UP,
		SpaceRules.DOWN]
	var _rules: WeakRef

	func _init(owner: SpaceRules) -> void:
		settings = owner.settings
		_rules = weakref(owner)
		# The one step of the sky rule the rules do not take yet: water whose body lies under the rock is
		# open sky to them, as it always was. Taken, it reads 155 more rooms of adra.xml under rock -- the
		# underground lakes and streams the light already lights so -- and then 41 of the rules' spaces go,
		# 22 new ones come and 28 more change their rooms. One gone is cave:mume:3162265, whose hand entry
		# in data/overlays/spaces.json (the Watery Chute) would then stand alone as a hidden space holding
		# the whole of Weathertop's underground. It waits for space ids that survive a change of rule
		# (docs/current/editor-and-map-edits.md, "Hand positions the map moved") and for a decision (CHANGELOG, 2026-09-28).
		reads_water = false
		# Nor the sun flag's (the proofreading's B1, 2026-10-03): the light, the raised rooms and indoor() take a room
		# MMapper flags SUNDEATH as under the open sky, the rules not yet. Taken here, the 63 such rooms of adra.xml
		# the rules roof or put under rock (tower tops, Zirakzigil's peak, a stable) change the spaces the rules find:
		# the found tool's run proposed 203 entries against data/overlays/found.json -- 9 spaces gone, 12 added, 15
		# with other rooms, 10 other anchors, 29 placements, 66 skies. That is a review of the spaces for the user
		# (tools/found.gd review), not part of the rule's fix; until it is decided the rules read the sky as before.
		reads_sun = false

	func rules() -> SpaceRules:
		return _rules.get_ref() as SpaceRules

	func stated_sky(room: Variant) -> String:
		return rules().stated(int(room), "sky")

	func environment(room: Variant) -> String:
		return rules().stated(int(room), "environment")

	func own_stated(room: Variant, field: String) -> String:
		var map: SpaceRules = rules()
		var own: Variant = (map._stated.get("rooms", {}) as Dictionary).get(map._ids[int(room)])
		return str(own[field]) if own is Dictionary and (own as Dictionary).has(field) else ""

	func terrain(room: Variant) -> String:
		return rules()._terrain[int(room)]

	func sundeath(room: Variant) -> String:
		return rules().sundeath(int(room))

	func deathtrap(room: Variant) -> bool:
		return rules().deathtrap(int(room))

	func words(room: Variant) -> String:
		return rules().text_of(int(room))

	func beside(room: Variant, side: int) -> Array:
		var map: SpaceRules = rules()
		var i: int = int(room)
		var offset: Vector3i = Grid.OFFSETS[side]
		var found: Array = []
		for other: Variant in map._cells.get(Vector3i(map._x[i] + offset.x, map._y[i] + offset.y, map._z[i]), []):
			found.append(map._index[str(other)])
		return found

	func ways(room: Variant) -> Array:
		var map: SpaceRules = rules()
		var i: int = int(room)
		var found: Array = []
		for code: int in WAY_CODES:
			for e: int in range(map._out_start[i], map._out_start[i + 1]):
				if map._out_dir[e] == code:
					found.append(map._out_to[e])
		return found

	func every_way(room: Variant) -> Array:
		var map: SpaceRules = rules()
		var i: int = int(room)
		var found: Array = []
		for e: int in range(map._out_start[i], map._out_start[i + 1]):
			found.append(map._out_to[e])
		return found

func most_common_name(rooms: PackedInt32Array) -> String:
	var names: Dictionary[String, int] = {}
	for room: int in rooms:
		if not _name[room].is_empty():
			names[_name[room]] = names.get(_name[room], 0) + 1
	return most_common(names) if not names.is_empty() else (_name[rooms[0]] if not rooms.is_empty() else "")

## The key counted most, ties to the first in sorted order.
static func most_common(counts: Dictionary) -> String:
	var ranked: Array = ranked_keys(counts)
	return str(ranked[0]) if not ranked.is_empty() else ""

## Keys by count, most first, ties in sorted order.
static func ranked_keys(counts: Dictionary) -> Array:
	var keys: Array = counts.keys()
	keys.sort()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(counts[a]) > int(counts[b]))
	return keys
