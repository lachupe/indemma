class_name RoomWays
extends RefCounted

# What a way up or down is, and how it is built.
#
# MUME's exits up and down are ropes, ladders, winding stairs in towers, slopes in caves, holes,
# trapdoors, trees and climbs over rock, and the room's own words usually say which. The kind of
# a way is read here from the words of both rooms it joins -- the sentence that speaks of going
# that way counts for most, the room's name more than its description -- then from the exit's
# door name, then from its CLIMB flag, and last from the terrain. Both ends read the same words,
# so the way down from the room above is the same kind as the way up from below. The rules are
# data (data/props/ways.json), like the props'; parsing of the game's live text stays in MMapper,
# and only the map's own room words and flags are read here, as the props rules do.
#
# A hand can set the kind of either end in the overlay (a room's `ways`, {"up": "ladder"}), and
# that wins; the editor panel says where each kind came from.
#
# Every way is built in its own frame: the pivot the room's layout places (RoomLayout's
# "exit:up" or "exit:down") at the middle of the floor it takes, turned with it. At its default
# facing a way has the room side of it to the north (-Z), its back to the south (+Z) and its flank
# to the east (up) or west (down); where it stands and which way it is turned are worked out per
# room (RoomLayout.placed_ways(), by the rules of PLACED_BY), and a way with nothing to say where it
# goes stands in a far corner, the north-east for up and the north-west for down, where the camera,
# which looks north, sees it. Its footprint is the floor it takes, which is also what the
# ceiling opens over, what the floor is cut for, what props keep out of and what first person
# looks at; so the shape built here and the footprint are one table.
#
# A way up reaches one storey (Grid.LEVEL_HEIGHT) into the opening the ceiling leaves over
# it; a way down goes one storey down through a hole in the floor lined all round, with a dark
# floor at the bottom, so that looking into it never shows the void where no room is drawn.

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

const RULES_PATH: String = "res://data/props/ways.json"

## The kinds only a way over the ground draws (GroundWays) and what the way is in its own room where it is none: a hand's "ledge" is
## the zigzag ledge up the face between the two rooms, carved even into a sheer cut (GroundWays.choose(); the user, 2026-10-25, at
## 115322 Garbage-strewn Canyon: "let go with hand setting for now"), in its room a slope.
const OWN_KIND: Dictionary = {"ledge": "slope"}

}
## The shortest a flight or a slope is cut to where the room is tight.
const SHORTEST_RUN: float = 3.4
## How long a flight or a slope on a side (place_on_side()) runs for each unit it rises.
const SIDE_RUN_PER_RISE: float = 1.4
## How far the back of a way on a side keeps from the side itself, where the face stands.
const SIDE_GAP: float = 0.05
## How far a way keeps from the middle of a side, where the doorways and the gaps between rooms are:
## the kit's arch is 2.7 wide, and people walk in along the middle.
const SIDE_CLEAR: float = 1.6

static var _loaded: bool = false
static var _kind_rules: Array[Dictionary] = []
static var _up_words: RegEx
static var _down_words: RegEx
static var _door_rules: Array[Dictionary] = []
static var _material_words: Dictionary = {}
static var _rules: Dictionary = {}
## The table of the catalogue's memo (MapCatalogue.derived_get()) holding what the map says each way is (derived_way()), by
## "room:way". Any thread fills it: the loader's thread works the ways out ahead of the window drawing the map before.
const DERIVED: StringName = &"ways"

# --- What a way is -----------------------------------------------------------------------------

static func load_rules() -> bool:
	if _loaded:
		return true
	if not FileAccess.file_exists(RULES_PATH):
		return false
	var parsed: Variant = JsonFile.read(RULES_PATH)
	if not parsed is Dictionary:
		return false
	_rules = parsed
	_kind_rules.clear()
	for row: Variant in _rules.get("kinds", []):
		var pattern := RegEx.create_from_string(str((row as Dictionary)["words"]))
		if pattern != null and pattern.is_valid():
			_kind_rules.append({"kind": str(row["kind"]), "words": pattern})
	_up_words = RegEx.create_from_string(str(_rules.get("up", "\\bup\\b")))
	_down_words = RegEx.create_from_string(str(_rules.get("down", "\\bdown\\b")))
	_door_rules.clear()
	for row: Variant in _rules.get("doors", []):
		_door_rules.append({"kind": str(row["kind"]), "name": RegEx.create_from_string(str(row["name"]))})
	_material_words.clear()
	var materials: Dictionary = _rules.get("materials", {})
	for material: String in materials:
		_material_words[material] = RegEx.create_from_string(str(materials[material]))
	_loaded = true
	return true

## Reads the rules this file would otherwise read on first use (load_rules()), on
## the calling thread: LayoutPipeline.warm() calls it on the main thread before the loader's thread works out the
## ways (MapLayout.prepare_vertical()), so that no thread ever makes them while another reads them. Once made they
## are only read; a compiled RegEx is searched from either thread (each search makes its own match data).
static func warm() -> void:
	load_rules()

## The way up or down out of a room: {"kind", "origin", "evidence", "material", "door", "said"},
## `origin` being "hand", "words", "door", "flag" or "terrain", `said` what the words, the door
## and the flags say without the hand. The room's own overlay entry wins, then the other end's.
static func way_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String) -> Dictionary:
	var derived: Dictionary = derived_way(catalogue, id, direction)
	var result: Dictionary = derived.duplicate()
	result["said"] = str(derived["kind"])
	var hand: String = hand_kind(catalogue, overlay, id, direction)
	if not hand.is_empty():
		result["kind"] = str(OWN_KIND.get(hand, hand))
		result["origin"] = "hand"
		result["evidence"] = "set by hand in the overlay"
		result["material"] = material_for(str(result["kind"]),str(derived["material"]), terrains_of(catalogue, id, direction))
	if str(result["kind"]) == "slope" and str(result["material"]) != "stone" and worked(catalogue, id, direction):
		result["material"] = "stone"
	return result

# Words that say a way is cut as steps.
# (the list: data/vocab/room_words.json, "room_ways.WORKED_WORDS")
# Words of a ruin: a slope is cut as steps in a ruin that is built ground (a town's, a building's), not on a hill or in a wood
# that only has ruins on it (FIX.292; the user, 2026-10-25, at 5706 Forest under the Ridge, whose slope up to 5705 Among the
# Ruins stood as a flight of dressed white stone: "Why use this stair model here?").
# (the list: data/vocab/room_words.json, "room_ways.RUIN_WORDS")
## The land a slope over which stays the land's way (a trodden path, rock): RUIN_WORDS do not make it steps.
const NATURAL_LAND: Array[String] = ["FOREST", "HILLS", "MOUNTAINS", "FIELD", "BRUSH", "SHALLOW"]

## Whether a slope is cut as steps rather than left a ramp (the user, 2026-10-04: "by the words and by the zone - in
## cities or buildings etc, stairs"): its room's or the far end's name or description says steps, stairs, carved or
## cut, or a ruin on built ground (RUIN_WORDS; not where the end is natural land, NATURAL_LAND), or either end stands in a city or a building (a CITY or INDOORS room, or a building's or a town's space),
## or the way is a road: either end a ROAD room, or the exit marked ROAD (FIX.290; the user at 3991 Road inside the Walls:
## "Why are we using this brick, if we have better stairs?"). Natural tunnels and caves outside those keep their ramps. A
## slope so worked is stone, which RoomWaysBuilder.hewn() builds as steps (a stair model where one fits, else a flight).
static func worked(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	var worked_words: RegEx = WordLists.rx("room_ways.WORKED_WORDS")
	var ends: Array[String] = [id]
	var other: String = far_end(catalogue, id, direction)
	if not other.is_empty():
		ends.append(other)
	var exit: Dictionary = (catalogue.rooms[id].get("exits", {}) as Dictionary).get(direction, {})
	if "ROAD" in (exit.get("flags", []) as Array):
		return true
	for room: String in ends:
		if catalogue.field(room, "terrain", "") in ["CITY", "INDOORS", "ROAD"]:
			return true
		if catalogue.layout != null:
			if catalogue.layout.family_of(catalogue.layout.space_of(room)) in WayShape.BUILT_SPACES:
				return true
		var words: String = RoomWords.joined(catalogue, room)
		if worked_words.search(words) != null:
			return true
		if not catalogue.field(room, "terrain", "") in NATURAL_LAND and WordLists.rx("room_ways.RUIN_WORDS").search(words) != null:
			return true
	return false

## A kind set by hand for this end of the way, or for the far end of it, or "".
static func hand_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String) -> String:
	if overlay == null:
		return ""
	var own: String = str((overlay.resolve(catalogue, id).get("ways", {}) as Dictionary).get(direction, ""))
	if own in WayShape.KINDS:
		return own
	var other: String = far_end(catalogue, id, direction)
	if other.is_empty():
		return ""
	var theirs: String = str((overlay.resolve(catalogue, other).get("ways", {}) as Dictionary).get(
		MapPresentation.opposite(direction), ""))
	return theirs if theirs in WayShape.KINDS else ""

## The room the way leads to, or "" when it leads nowhere on the map.
static func far_end(catalogue: MapCatalogue, id: String, direction: String) -> String:
	var entry: Dictionary = catalogue.exits_of(id).get(direction, {})
	for target: Variant in entry.get("outgoing", []):
		if catalogue.rooms.has(str(target)):
			return str(target)
	return ""

## What the map says the way is, read once per map, room and way. Any thread: the loader's works the ways out ahead
## (MapLayout.prepare_vertical()) while the main thread may still be drawing the map before. Of two threads reading the
## same way at once, the one to keep it first wins, and the other hands back what it kept: the same either way.
static func derived_way(catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	var key: String = id + ":" + direction
	var kept: Variant = catalogue.derived_get(DERIVED, key)
	if kept != null:
		return kept
	# Read outside the lock, so that one thread's reading does not hold up the other's.
	return catalogue.derived_keep(DERIVED, key, derive(catalogue, id, direction))

## Reads the way from the words of both rooms, the door, the flags and the terrain; see the head
## of the file for the order.
static func derive(catalogue: MapCatalogue, id: String, direction: String) -> Dictionary:
	if not load_rules():
		return {"kind": "stairs", "origin": "terrain", "evidence": "the rules for ways did not load", "material": "stone",
			"door": false}
	var opposite: String = MapPresentation.opposite(direction)
	var entry: Dictionary = catalogue.exits_of(id).get(direction, {})
	var flags: Array = (entry.get("flags", []) as Array).duplicate()
	# Between the bottom of the water and the water over it the way is the water: a body swims up to the
	# surface or dives, and nothing is built. The 165 rooms under water in adra.xml stood on a ramp of
	# earth to the river over them, the terrain's default.
	var ends: Array[String] = terrains_of(catalogue, id, direction)
	if ends.has("UNDERWATER") and ends.all(func(terrain: String) -> bool: return terrain in WayShape.WATER_TERRAINS):
		return {"kind": "water", "origin": "terrain", "evidence": "both ends are water, one the bottom of it",
			"material": "earth", "door": "DOOR" in flags}
	var door_name: String = str(entry.get("door_name", ""))
	var candidates: Array[Dictionary] = []
	gather(catalogue, id, direction, candidates)
	var other: String = far_end(catalogue, id, direction)
	if not other.is_empty():
		gather(catalogue, other, opposite, candidates)
		var back: Dictionary = catalogue.exits_of(other).get(opposite, {})
		if id in back.get("outgoing", []):
			flags.append_array(back.get("flags", []))
			if door_name.is_empty():
				door_name = str(back.get("door_name", ""))
	var terrains: Array[String] = terrains_of(catalogue, id, direction)
	var door: bool = "DOOR" in flags
	var result: Dictionary = {"door": door}
	if not candidates.is_empty():
		var best: Dictionary = candidates[0]
		for candidate: Dictionary in candidates:
			if better(candidate, best):
				best = candidate
		var sentence: String = str(best["sentence"])
		if sentence.length() > 160:
			sentence = sentence.left(157) + "..."
		result["kind"] = best["kind"]
		result["origin"] = "words"
		# The whole sentence the way was read from, for what else it says of the way (deck_mode()).
		result["sentence"] = str(best["sentence"])
		result["evidence"] = "“%s” in the %s of %s" % [sentence, best["where"],
			"this room" if best["room"] == id else "the room " + ("above" if direction == "up" else "below")]
		result["material"] = material_for(str(best["kind"]), said_material(str(best["sentence"])), terrains)
		# The side the sentence puts the way on, where it names one side and only one ("a ladder
		# against the east wall", "stairs lead up to the north"), and whose words they are.
		var lowered: String = str(best["sentence"]).to_lower()
		var found: RegExMatch = (_kind_rules[int(best["priority"])]["words"] as RegEx).search(lowered)
		var sides: Array[String] = RoomProps.directions_near(lowered, found) if found != null else ([] as Array[String])
		result["side"] = sides[0] if sides.size() == 1 else ""
		result["side_room"] = str(best["room"])
		return result
	var kind: String = ""
	if door:
		if not door_name.is_empty():
			for rule: Dictionary in _door_rules:
				if (rule["name"] as RegEx).search(RoomWords.normalize(door_name)) != null:
					kind = str(rule["kind"])
					break
			result["evidence"] = "the door's name: " + door_name
		else:
			var unnamed: Dictionary = _rules.get("unnamed_door", {})
			kind = str(unnamed.get("built", "trapdoor")) if terrains.has("INDOORS") or terrains.has("CITY") \
				else str(unnamed.get("otherwise", "hole"))
			result["evidence"] = "a door with no name"
		result["origin"] = "door"
	elif "CLIMB" in flags:
		var rule: Dictionary = _rules.get("climb_flag", {})
		var built: bool = terrains.has("TUNNEL") or terrains.has("CAVERN") or terrains.has("INDOORS")
		kind = str(rule.get("FOREST", "tree")) if terrains.has("FOREST") and not built else str(rule.get("otherwise", "climb"))
		result["origin"] = "flag"
		result["evidence"] = "the exit is flagged CLIMB"
	else:
		kind = str(_rules.get("otherwise", "slope"))
		for row: Variant in _rules.get("terrain", []):
			if str((row as Array)[0]) in terrains:
				kind = str(row[1])
				break
		result["origin"] = "terrain"
		result["evidence"] = "the words say nothing; the default for %s" % " and ".join(PackedStringArray(terrains))
	result["kind"] = kind if kind in WayShape.KINDS else "stairs"
	result["material"] = material_for(str(result["kind"]), "", terrains)
	return result

## Whether one reading of the words beats another: the better-placed sentence, then the kind
## listed first, then the room and the sentence, so that both ends of a way agree.
static func better(a: Dictionary, b: Dictionary) -> bool:
	if int(a["score"]) != int(b["score"]):
		return int(a["score"]) > int(b["score"])
	if int(a["priority"]) != int(b["priority"]):
		return int(a["priority"]) < int(b["priority"])
	if str(a["room"]) != str(b["room"]):
		return str(a["room"]) < str(b["room"])
	return str(a["sentence"]) < str(b["sentence"])

## Every kind a room's words name, sentence by sentence, scored by how well the sentence speaks
## of going `direction`: 2 when it says that way and not the other, 1 when it says both or
## neither, 0 when it says only the other (and then only where the room has no exit the other
## way for it to be about). The name counts one more.
static func gather(catalogue: MapCatalogue, id: String, direction: String, into: Array[Dictionary]) -> void:
	var room: Dictionary = catalogue.rooms[id]
	var other_way: bool = MapPresentation.visible_exit(room["exits"].get(MapPresentation.opposite(direction), {}))
	for where: String in ["name", "description"]:
		var text: String = str(room.get("name", "")) if where == "name" else catalogue.field(id, "description", "")
		for sentence: String in sentences(text):
			var said: String = RoomWords.normalize(sentence)
			var says_up: bool = _up_words.search(said) != null
			var says_down: bool = _down_words.search(said) != null
			var mine: bool = says_up if direction == "up" else says_down
			var theirs: bool = says_down if direction == "up" else says_up
			var score: int = 2 if mine and not theirs else (1 if mine == theirs else 0)
			if score == 0 and other_way:
				continue
			if where == "name" and score > 0:
				score += 1
			for priority: int in range(_kind_rules.size()):
				var found: RegExMatch = (_kind_rules[priority]["words"] as RegEx).search(said)
				if found != null:
					into.append({"score": score, "priority": priority, "kind": _kind_rules[priority]["kind"],
						"room": id, "where": where, "match": found.get_string(), "sentence": sentence.strip_edges()})

## A text cut into sentences, on a full stop, a question or exclamation mark or a semicolon
## followed by a space, with its lines joined.
static func sentences(text: String) -> PackedStringArray:
	var result: PackedStringArray = []
	var flat: String = text.replace("\n", " ")
	var start: int = 0
	for i: int in range(flat.length()):
		if flat[i] in [".", "!", "?", ";"] and (i + 1 >= flat.length() or flat[i + 1] == " "):
			var piece: String = flat.substr(start, i + 1 - start).strip_edges()
			if not piece.is_empty():
				result.append(piece)
			start = i + 1
	var rest: String = flat.substr(start).strip_edges()
	if not rest.is_empty():
		result.append(rest)
	return result

## The terrains of both rooms a way joins, this one first.
static func terrains_of(catalogue: MapCatalogue, id: String, direction: String) -> Array[String]:
	var result: Array[String] = [catalogue.field(id, "terrain", "FIELD")]
	var other: String = far_end(catalogue, id, direction)
	if not other.is_empty():
		var theirs: String = catalogue.field(other, "terrain", "FIELD")
		if not theirs in result:
			result.append(theirs)
	return result

## "wood" or "stone" where the sentence says so, or "".
static func said_material(sentence: String) -> String:
	for material: String in ["wood", "stone"]:
		var words: RegEx = _material_words.get(material)
		if words != null and words.search(RoomWords.normalize(sentence)) != null:
			return material
	return ""

## What a way of this kind is made of: rope and wood for the hanging kinds, bark for a tree,
## wood or stone for stairs as the words say or else by where they are, and rock, dressed stone
## or earth for a slope, a climb or a hole.
static func material_for(kind: String, said: String, terrains: Array[String]) -> String:
	var underground: bool = terrains.has("TUNNEL") or terrains.has("CAVERN")
	var built: bool = terrains.has("INDOORS") or terrains.has("CITY")
	match kind:
		"ladder", "rope_ladder", "trapdoor":
			return "wood"
		"rope":
			return "rope"
		"tree":
			return "bark"
		"stairs", "winding":
			if said in ["wood", "stone"]:
				return said
			return "wood" if terrains.has("INDOORS") and not underground and not terrains.has("CITY") else "stone"
	if kind in ["climb", "hole"] and not built:
		return "rock"
	# A slope between a tunnel and a built room (a city's or a dwarf-hall's tunnel) is worked: cut as stone steps
	# (RoomWaysBuilder.hewn()), not left a ramp of rock (FIX.47's leftovers, the user 2026-10-04).
	if kind == "slope" and underground and built:
		return "stone"
	if said == "stone" or underground or terrains.has("MOUNTAINS") or terrains.has("HILLS"):
		return "rock" if not built or underground else "stone"
	return "stone" if built else "earth"

# --- Where it stands -------------------------------------------------------------------------

## How far each side's wall reaches into the room, west, north, east, south, from what the side
## is built of, decided as MapRoomView.build_boundary decides it, or as far as the rock of a face there reaches where
## that is further (FaceDepth.face_depth(): FIX.217, the way down of Ice Mound, 60221, stood under the foot of the
## cliff at its north side, and five ways with a door and 30 more under some face's rock across the map). `layout` is
## the layout the room's sides are read on, the catalogue's where null: RoomLayout.placed_ways() names the one it places
## the ways for (package 1.12c).
static func wall_depths(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> Array[float]:
	var result: Array[float] = []
	var masonry: String = str(overlay.resolve(catalogue, id).get("masonry",
		CaveRule.default_family(catalogue.field(id, "terrain", ""))))
	var aloft: bool = RoomFacts.stands_aloft(catalogue, overlay, id, layout)
	for side: int in range(4):
		var boundary: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side, null, true, layout)
		var kind: String = str(boundary["kind"])
		var family: String = MapPresentation.cave_masonry(catalogue, overlay, id, side, null, layout)
		var kit: bool = (not family.is_empty() and kind != "none" and CaveRule.available(family)) \
			or (kind == "stone" and CaveRule.available(masonry))
		# Up a tree a closed side with no door in it is the tree's leaves, whatever it would be on the
		# ground, and a way keeps as clear of them as of a hedge.
		var depth: float = WayShape.WALL_OPEN
		if aloft and not bool(boundary["door"]) and kind != "none":
			depth = WayShape.WALL_CANOPY
		elif kit:
			depth = WayShape.WALL_KIT
		elif kind in ["rock", "hedge"]:
			depth = WayShape.WALL_NATURAL
		result.append(maxf(depth, FaceDepth.face_depth(catalogue, id, side, layout)))
	return result

## The rules that say where a way stands (RoomLayout.placed_ways()), strongest first: a hand's `place`;
## a way over the ground to a room beside (GroundWays, "ground"); the way the room below shares, whose hole a way
## down is (linked()); the room's other way, which a way joins as one stairwell (well_places()); the side the words
## name; the side of the room the way leads towards; and the far corner, north-west for a way down and north-east
## for a way up.
const PLACED_BY: Array[String] = ["hand", "ground", "linked", "well", "described", "toward", "default"]
## The sides of a room as Grid.SIDES has them, west, north, east, south: each one's outward
## normal as (east, north), and the turn in degrees that takes a way's back (+Z at its default
## facing) to it.
const NORMALS: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, -1.0)]
const BACK_TURNS: Array[float] = [-90.0, 180.0, 90.0, 0.0]
## The places a way steps through, in this order, where it would stand on the other way of its room:
## the far corners, the middle of the far side, then the near corners. A corner is its back to the
## side named first, west or east, and its flank along the other, so that a flight there runs along
## the north or the south side, across the view of the camera, which looks north.
const SLOTS: Dictionary = {"nw": [0, 1], "ne": [2, 1], "n": [1, -1], "sw": [0, 3], "se": [2, 3]}
const STEPS: Array[String] = ["nw", "ne", "n", "sw", "se"]
## The first slot of STEPS on the south side, and the north corners WayRules.arrange() tries moved south along their
## side wall before it (WayRules.slid_south()).
const STEPS_SOUTH: String = "sw"
const STEPS_SLID: Array[String] = ["nw", "ne"]
## How far apart two ways of one room keep, where neither is the other's well.
const WAY_CLEARANCE: float = 0.5
## The kinds a way up continues straight on from the way down under it, as one post or one ladder:
## a winding stair round its post, a ladder or a rope ladder up from the hole's back, a rope, a tree's
## trunk, and open water, where nothing is built and one swims on up or down.
const COLUMNS: Array[Array] = [["winding"], ["ladder", "rope_ladder"], ["rope"], ["tree"], ["water"]]
## The kinds that are a straight run of floor, a flight or a slope.
const RUNS: Array[String] = ["stairs", "slope"]
## The kinds that climb a column or a face where they stand (a pair of them between neighbours is drawn once, in the lower room).
const COLUMN_KINDS: Array[String] = ["ladder", "rope", "rope_ladder", "trapdoor", "climb", "tree", "hole", "winding"]
## How far a flight or a slope in a corner stops short of the wall behind it: the landing at its top or
## its foot, where one steps off it. A way down right over a way up is that flight from the top
## (linked()), and its mouth is on the landing, not in the wall.
const LANDING: float = 1.0
## Where people stand in a room whatever else is in it: the middle, where the player comes to, and a
## step each way from it, as far as the approaches of the doorways. A way keeps off them.
const PEOPLE: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(3.0, 0.0), Vector2(-3.0, 0.0), Vector2(0.0, 3.0), Vector2(0.0, -3.0)]
const PERSON: float = 0.45

## Where a way stands in a corner, and how much floor it takes: its back to the side `back`, its flank
## along the side `beside`, which meets it there, as far into the corner as the walls let it and clear
## of the middle of every side: {"at": [east, north], "size": [width, depth], "facing"}. A flight or a
## slope runs along `beside` from the corner, as far as the room allows. `depths` are wall_depths().
static func place_in_corner(kind: String, direction: String, back: int, beside: int, depths: Array[float]) -> Dictionary:
	var size: Vector2 = WayShape.SIZES.get(kind, WayShape.SIZES["stairs"])
	var half: float = Grid.SIZE / 2.0
	var side_depth: float = depths[beside]
	var back_depth: float = depths[back]
	var landing: float = LANDING if kind in RUNS else 0.0
	for attempt: int in range(2):
		if kind in RUNS:
			size.y = clampf(half - back_depth - landing - SIDE_CLEAR, SHORTEST_RUN, float((WayShape.SIZES[kind] as Vector2).y))
		if is_equal_approx(back_depth, WayShape.WALL_KIT) and half - side_depth - size.x < WayShape.SEAM_AT + WayShape.SEAM_HALF:
			back_depth = WayShape.SEAM_DEPTH
		if is_equal_approx(side_depth, WayShape.WALL_KIT) and half - back_depth - landing - size.y < WayShape.SEAM_AT + WayShape.SEAM_HALF:
			side_depth = WayShape.SEAM_DEPTH
	var at: Vector2 = NORMALS[back] * (half - back_depth - landing - size.y / 2.0) + NORMALS[beside] * (half - side_depth - size.x / 2.0)
	return {"at": [snappedf(at.x, 0.01), snappedf(at.y, 0.01)], "size": [snappedf(size.x, 0.01), snappedf(size.y, 0.01)],
		"facing": facing_to(direction, back)}

## Where a way stands against one side, its back to it: in the middle of it, or, where an exit along the
## ground goes through that side (`doorway`) or the middle is where people stand, off towards the side
## `toward`, clear of the doorway and its arch, as place_on_side() stands one beside a joined side. A
## flight, a slope or a winding stair stands in the corner of the two instead, running from it along
## `toward`, and so is clear of the middle.
static func place_against(kind: String, direction: String, side: int, toward: int, doorway: bool, depths: Array[float]) -> Dictionary:
	if kind in RUNS or kind == "winding":
		return place_in_corner(kind, direction, side, toward, depths)
	var size: Vector2 = WayShape.SIZES.get(kind, WayShape.SIZES["stairs"])
	var half: float = Grid.SIZE / 2.0
	var result: Dictionary = {}
	# Off the middle it keeps as near the corner as the wall `toward` lets it, which is clear of a doorway
	# (SIDE_CLEAR and the arch) in every room but one walled by leaves.
	for along: float in [0.0, half - depths[toward] - size.x / 2.0]:
		if doorway and along == 0.0:
			continue
		var at: Vector2 = NORMALS[side] * (half - depths[side] - size.y / 2.0) + NORMALS[toward] * along
		result = {"at": [snappedf(at.x, 0.01), snappedf(at.y, 0.01)], "size": [snappedf(size.x, 0.01), snappedf(size.y, 0.01)],
			"facing": facing_to(direction, side)}
		var placed: Dictionary = result.duplicate()
		placed["way"] = kind
		if fits(RoomLayout.stairwell_rect(direction, placed), depths):
			break
	return result

## The corner a way against `side` keeps to: the north end of a west or an east side, the far one from
## the camera; the east end of the north or the south side for a way up and the west end for a way down.
static func corner_of(direction: String, side: int) -> int:
	if side == 0 or side == 2:
		return 1
	return 2 if direction == "up" else 0

## A slot of STEPS, as place_in_corner() or place_against() stands a way there. `doorways` says, per
## side, whether an exit along the ground goes through it.
static func place_in_slot(kind: String, direction: String, slot: String, depths: Array[float], doorways: Array[bool]) -> Dictionary:
	var sides: Array = SLOTS[slot]
	if int(sides[1]) >= 0:
		return place_in_corner(kind, direction, int(sides[0]), int(sides[1]), depths)
	return place_against(kind, direction, int(sides[0]), corner_of(direction, int(sides[0])), doorways[int(sides[0])], depths)

## The facing of a way whose back is to `side`.
static func facing_to(direction: String, side: int) -> float:
	return fposmod(float(RoomLayout.EXITS[direction]["facing"]) - BACK_TURNS[side], 360.0)

## The way down out of a room standing right over the room below, where that room's way up is: the same
## flight, ladder or hole, seen from the top. `partner` is the way up of the room below, as it was placed.
## A flight or a slope is the same run turned end for end, its top this room's floor, so it keeps the
## facing; any other kind keeps its frame, its back to the same wall, so that a ladder's rails and the
## back of the hole it goes up through are one. The facing is turned square, as the hole is cut.
static func linked(partner: Dictionary, kind: String) -> Dictionary:
	var at: Array = partner.get("at", [0.0, 0.0])
	var size: Vector2 = WayShape.size_of(partner)
	var facing: float = float(partner.get("facing", RoomLayout.EXITS["up"]["facing"]))
	if not kind in RUNS:
		facing += 180.0
	return {"at": [float(at[0]), float(at[1])], "size": [snappedf(size.x, 0.01), snappedf(size.y, 0.01)],
		"facing": fposmod(snappedf(facing, 90.0), 360.0)}

## How far apart two ways of one well stand side by side: room for the newel posts and the rail between.
const WELL_GAP: float = 0.2

## The places a way `kind` going `direction` may take to stand with `anchor`, the room's other way (going
## the other way), as one stairwell, best first, each {"at", "size", "facing", "joined"}; `size` is the
## floor the way would take on its own (a flight as long as its room lets it). WayRules.arrange() takes
## the first that keeps inside the room, off where people stand and out of the other way's approach.
##
## - "post": a winding stair, a ladder, a rope, a tree's trunk or open water going on from where the other
##   goes (COLUMNS), in the same place and the same frame, so that a tower's stair is one post or one ladder
##   through all its storeys;
## - "beside": a real stairwell's two flights, side by side in the same frame, their mouths together at
##   one end: whoever comes up one steps round the rail onto the other, and the next storey's pair turns
##   back the other way over them, so that a building's stair goes up one shaft storey by storey;
## - "turned": a quarter turn, along the next wall, its mouth at the other's, where the other's mouth is
##   against a wall and a flight beside it would stand in the way of whoever comes off it;
## - "end for end": beside it, turned the other way, the mouths at opposite ends.
##
## A way down is turned square, as the hole is cut; a candidate that would need otherwise is left out. A way
## on a side (`border`) is joined beside, never as a post.
static func well_places(kind: String, direction: String, size: Vector2, anchor: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var other: String = "up" if direction == "down" else "down"
	var turn: float = RoomLayout.exit_turn(other, anchor)
	var anchor_kind: String = str(anchor.get("way", ""))
	for column: Array in COLUMNS:
		# A way on a side goes over the side to the room beside, not on up or down through this one's floor or
		# ceiling: nothing continues it as a post.
		if kind in column and anchor_kind in column and not anchor.has("border"):
			# A post is the same whichever end is the anchor: the same place and the same frame.
			var post: Vector2 = WayShape.SIZES.get(kind, WayShape.SIZES["stairs"])
			var at: Array = anchor.get("at", [0.0, 0.0])
			var facing: float = fposmod(float(RoomLayout.EXITS[direction]["facing"]) - rad_to_deg(turn), 360.0)
			result.append({"at": [float(at[0]), float(at[1])], "size": [post.x, post.y],
				"facing": fposmod(snappedf(facing, 90.0), 360.0) if direction == "down" else snappedf(facing, 0.01), "joined": "post"})
	var own: Vector2 = WayShape.size_of(anchor)
	var pivot: Vector3 = RoomLayout.point(anchor)
	var basis := Basis(Vector3.UP, turn)
	# The anchor's side nearer the middle of the room first.
	var lateral: Vector3 = basis * Vector3.RIGHT
	var inward: float = 1.0 if lateral.dot(-pivot) >= 0.0 else -1.0
	var lengths: Array[float] = [size.y]
	if kind in RUNS and size.y > SHORTEST_RUN + 0.01:
		lengths.append(SHORTEST_RUN)
	var mouth_end: float = -own.y / 2.0
	for family: String in ["beside", "turned", "end for end"]:
		for sx: float in [inward, -inward]:
			for length: float in lengths:
				var wide: float = size.x
				var offsets: Array[Vector2] = []
				var turns: Array[float] = []
				match family:
					"beside":
						offsets.append(Vector2(sx * (own.x / 2.0 + WELL_GAP + wide / 2.0), mouth_end + length / 2.0))
						turns.append(0.0)
					"turned":
						# Across the anchor's mouth end, reaching as far into the landing there as it may.
						for into: float in [LANDING, 0.0]:
							offsets.append(Vector2(sx * (own.x / 2.0 + WELL_GAP + length / 2.0), mouth_end - into + wide / 2.0))
							turns.append(sx * PI / 2.0)
					"end for end":
						offsets.append(Vector2(sx * (own.x / 2.0 + WELL_GAP + wide / 2.0), -mouth_end - length / 2.0))
						turns.append(PI)
				for i: int in range(offsets.size()):
					var centre: Vector3 = pivot + basis * Vector3(offsets[i].x, 0.0, offsets[i].y)
					var facing: float = fposmod(float(RoomLayout.EXITS[direction]["facing"]) - rad_to_deg(turn + turns[i]), 360.0)
					if direction == "down" and not is_zero_approx(wrapf(facing - snappedf(facing, 90.0), -180.0, 180.0)):
						continue
					if direction == "down":
						facing = fposmod(snappedf(facing, 90.0), 360.0)
					result.append({"at": [snappedf(centre.x, 0.01), snappedf(-centre.z, 0.01)],
						"size": [snappedf(wide, 0.01), snappedf(length, 0.01)], "facing": snappedf(facing, 0.01), "joined": family})
	return result

## The spurs of rock a room's kit walls have where two pieces meet (SEAM_AT), as rectangles of its floor in
## the renderer's frame (east, south): what a way placed anywhere but a corner slot keeps clear of too.
static func seams(depths: Array[float]) -> Array[Rect2]:
	var result: Array[Rect2] = []
	var half: float = Grid.SIZE / 2.0
	for side: int in range(4):
		if not is_equal_approx(depths[side], WayShape.WALL_KIT):
			continue
		var normal := Vector2(NORMALS[side].x, -NORMALS[side].y)
		var along := Vector2(-normal.y, normal.x)
		for sign: float in [-1.0, 1.0]:
			var middle: Vector2 = normal * (half - WayShape.SEAM_DEPTH / 2.0) + along * sign * WayShape.SEAM_AT
			var extent: Vector2 = (normal * WayShape.SEAM_DEPTH / 2.0).abs() + (along * WayShape.SEAM_HALF).abs()
			result.append(Rect2(middle - extent, extent * 2.0))
	return result

## Whether a way's floor, as RoomLayout.stairwell_rect() gives it, keeps inside the room's walls and off
## where people stand.
static func fits(rect: Rect2, depths: Array[float]) -> bool:
	var half: float = Grid.SIZE / 2.0
	var inner := Rect2(-half + depths[0], -half + depths[1], Grid.SIZE - depths[0] - depths[2],
		Grid.SIZE - depths[1] - depths[3])
	if not inner.grow(0.05).encloses(rect):
		return false
	for spot: Vector2 in PEOPLE:
		if rect.intersects(Rect2(Vector2(spot.x, -spot.y) - Vector2(PERSON, PERSON), Vector2(PERSON, PERSON) * 2.0)):
			return false
	return true


## How the way between a river under a bridge and the bridge goes (FEAT.272 S4, decided by the user 2026-11-30; ADR 0228):
## "through" down through the deck, only where the words name a hatch, a trapdoor or a hole (at either end, the sentence the way was
## read from or the door's name); "flight" a flight down on the bank beside the deck, for stairs or a slope the words or a hand name;
## "ladder" otherwise, the default: a ladder beside the deck at its end on the bank (GroundWays.deck_ladder()). Replaces the through-deck
## kinds of 2026-09-30 and the ladder hung at the middle of the deck's side, both deleted.
static func deck_mode(catalogue: MapCatalogue, overlay: MapOverlay, river: String, bridge: String) -> String:
	var named: Array[String] = []
	for end: Array in [[river, "up"], [bridge, "down"]]:
		var id: String = str(end[0])
		if not catalogue.rooms.has(id):
			continue
		var way: Dictionary = way_of(catalogue, overlay, id, str(end[1]))
		var said: String = (str(derived_way(catalogue, id, str(end[1])).get("sentence", "")) + " " + str(way.get("evidence", ""))).to_lower()
		if WordLists.rx("room_ways.HATCH_WORDS").search(said) != null:
			return "through"
		if str(way.get("origin", "")) in ["words", "hand"]:
			named.append(str(way["kind"]))
	for kind: String in named:
		if kind in RUNS or kind == "winding":
			return "flight"
	return "ladder"

# The words that put a bridge's way down through its deck (deck_mode()).
# (the list: data/vocab/room_words.json, "room_ways.HATCH_WORDS")


# --- How it is built -------------------------------------------------------------------------


## finish() of room `id` asked of the map as MapRoomView builds it (its resolved `masonry` and `hewn`, PlaceFloor's terrain, the look
## sky, the space it stands in): the bake's rules read a room's finish here (WayRules.small_kind()).
static func finish_of_room(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	var patch: Dictionary = overlay.resolve(catalogue, id) if overlay != null else {}
	var terrain: String = PlaceFloor.terrain_of(catalogue, id)
	var in_rock: bool = terrain in ["TUNNEL", "CAVERN"] or RoomSky.look_sky_of(catalogue, overlay, id) == RoomSky.UNDERGROUND
	return WayShape.finish(bool(patch.get("hewn", false)), str(patch.get("masonry", CaveRule.default_family(terrain))), in_rock,
		natural_ground(catalogue, id, terrain))

## Whether room `id` (of terrain `terrain`, PlaceFloor's) is natural ground, not a city's, a building's or a built space's: the one rule
## (MapRoomView.natural_rock() asks it).
static func natural_ground(catalogue: MapCatalogue, id: String, terrain: String) -> bool:
	if terrain in ["CITY", "INDOORS"] or catalogue == null:
		return false
	return not catalogue.layout.family_of(catalogue.layout.space_of(id)) in WayShape.BUILT_SPACES

## Whether a value is a room's `ways`, as an overlay may write it: {"up": kind, "down": kind}.
static func valid_ways(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for key: Variant in value:
		if not key in ["up", "down"] or not value[key] in WayShape.KINDS:
			return false
	return true
