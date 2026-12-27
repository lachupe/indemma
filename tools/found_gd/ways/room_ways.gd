class_name RoomWays
extends RefCounted


const MapElevation = preload("res://tools/found_gd/ground/map_elevation.gd")

const RULES_PATH: String = "res://data/props/ways.json"

const OWN_KIND: Dictionary = {"ledge": "slope"}

const SHORTEST_RUN: float = 3.4
const SIDE_RUN_PER_RISE: float = 1.4
const SIDE_GAP: float = 0.05
const SIDE_CLEAR: float = 1.6

static var _loaded: bool = false
static var _kind_rules: Array[Dictionary] = []
static var _landscape: RegEx
static var _up_words: RegEx
static var _down_words: RegEx
static var _door_rules: Array[Dictionary] = []
static var _material_words: Dictionary = {}
static var _rules: Dictionary = {}
const DERIVED: StringName = &"ways"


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
		var pattern := RegEx.create_from_string("(?:%s)(?!%s)" % [row["words"], _rules["not_before"]])
		if pattern != null and pattern.is_valid():
			_kind_rules.append({"kind": str(row["kind"]), "words": pattern, "sided": bool((row as Dictionary).get("sided", false)),
				"of_the_land": bool((row as Dictionary).get("of_the_land", false)),
				"built": bool((row as Dictionary).get("built", false))})
	_landscape = RegEx.create_from_string(str(_rules["landscape"]))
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

static func warm() -> void:
	load_rules()

static func way_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String) -> Dictionary:
	var derived: Dictionary = derived_way(catalogue, id, direction, overlay)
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

const NATURAL_LAND: Array[String] = ["FOREST", "HILLS", "MOUNTAINS", "FIELD", "BRUSH", "SHALLOW"]

static func worked(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	var worked_words: RegEx = WordLists.rx("room_ways.WORKED_WORDS")
	var ends: Array[String] = [id]
	var other: String = far_end(catalogue, id, direction)
	if not other.is_empty():
		ends.append(other)
	if "ROAD" in flags_of(ends_of(catalogue, id, direction)):
		return true
	for room: String in ends:
		if catalogue.field(room, "terrain", "") in ["CITY", "INDOORS", "ROAD"]:
			return true
		if catalogue.layout != null:
			if catalogue.layout.family_of(catalogue.layout.space_of(room)) in WayShape.built_spaces():
				return true
		var words: String = RoomWords.joined(catalogue, room)
		if worked_words.search(words) != null:
			return true
		if not catalogue.field(room, "terrain", "") in NATURAL_LAND and WordLists.rx("room_ways.RUIN_WORDS").search(words) != null:
			return true
	return false

static func hand_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String) -> String:
	if overlay == null:
		return ""
	for end: Dictionary in ends_of(catalogue, id, direction):
		var line: String = str((overlay.resolve(catalogue, str(end["room"])).get("ways", {}) as Dictionary).get(end["direction"], ""))
		if line in WayShape.kinds():
			return line
	return ""

static func exits_of(catalogue: MapCatalogue, id: String, all_known: bool) -> Dictionary:
	if not all_known:
		return catalogue.exits_of(id)
	return catalogue.room_table.exits(id) if catalogue.room_table.has(id) else {}

static func outgoing(catalogue: MapCatalogue, id: String, direction: String, all_known: bool) -> Array[String]:
	return catalogue.room_table.outgoing(id, direction) if all_known else catalogue.known_outgoing(id, direction)

static func leads(catalogue: MapCatalogue, id: String, direction: String, all_known: bool) -> Array[String]:
	if not all_known:
		return catalogue.known_targets(id, direction)
	if not catalogue.room_table.has(id):
		return []
	return catalogue.room_table.leads(id, direction)

static func far_end(catalogue: MapCatalogue, id: String, direction: String, all_known: bool = false) -> String:
	return ExitRule.far(catalogue.room_table, leads(catalogue, id, direction, all_known), id, direction)

static func ends_of(catalogue: MapCatalogue, id: String, direction: String) -> Array[Dictionary]:
	var own: Dictionary = {"room": id, "direction": direction, "entry": catalogue.exits_of(id).get(direction, {})}
	var other: String = far_end(catalogue, id, direction)
	var back: String = MapPresentation.opposite(direction)
	if other.is_empty() or far_end(catalogue, other, back) != id:
		return [own]
	var theirs: Dictionary = {"room": other, "direction": back, "entry": catalogue.exits_of(other).get(back, {})}
	if direction == "up":
		return [own, theirs]
	return [theirs, own]

static func flags_of(ends: Array[Dictionary]) -> Array[String]:
	var result: Array[String] = []
	for end: Dictionary in ends:
		for flag: String in (end["entry"] as Dictionary).get("flags", []):
			result.append(flag)
	return result

static func door_said(names: Array[String]) -> Dictionary:
	for rule: Dictionary in _door_rules:
		for name: String in names:
			if (rule["name"] as RegEx).search(RoomWords.normalize(name)) != null:
				return {"kind": str(rule["kind"]), "name": name}
	return {"kind": "", "name": names[0]}

static func derived_way(catalogue: MapCatalogue, id: String, direction: String, overlay: MapOverlay) -> Dictionary:
	var key: String = id + ":" + direction
	var kept: Variant = catalogue.derived_get(DERIVED, key)
	if kept != null:
		return kept
	return catalogue.derived_keep(DERIVED, key, derive(catalogue, id, direction, overlay))

static func deck_over_water(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String) -> String:
	var other: String = far_end(catalogue, id, direction)
	if other.is_empty() or overlay == null:
		return ""
	var deck: String = id if direction == "down" else other
	var water: String = other if direction == "down" else id
	if not catalogue.field(water, "terrain", "FIELD") in Vocab.terrain("water_and_under") or catalogue.field(deck, "terrain", "FIELD") in Vocab.terrain("water_and_under"):
		return ""
	return deck if not MapPresentation.deck_over_water(catalogue, overlay, deck, catalogue.layout).is_empty() else ""

static func derive(catalogue: MapCatalogue, id: String, direction: String, overlay: MapOverlay) -> Dictionary:
	if not load_rules():
		return {"kind": "stairs", "origin": "terrain", "evidence": "the rules for ways did not load", "material": "stone",
			"door": false}
	var opposite: String = MapPresentation.opposite(direction)
	var entry: Dictionary = catalogue.exits_of(id).get(direction, {})
	var ends: Array[Dictionary] = ends_of(catalogue, id, direction)
	var flags: Array[String] = flags_of(ends)
	var terrains: Array[String] = terrains_of(catalogue, id, direction)
	if terrains.has("UNDERWATER") and terrains.all(func(terrain: String) -> bool: return terrain in Vocab.terrain("water_and_under")):
		return {"kind": "water", "origin": "terrain", "evidence": "both ends are water, one the bottom of it",
			"material": "earth", "door": "DOOR" in flags}
	var door_names: Array[String] = []
	for end: Dictionary in ends:
		var door_name: String = str((end["entry"] as Dictionary).get("door_name", ""))
		if not door_name.is_empty():
			door_names.append(door_name)
	var candidates: Array[Dictionary] = []
	var deck: String = deck_over_water(catalogue, overlay, id, direction)
	if not entry.is_empty() and deck in ["", id]:
		gather(catalogue, id, direction, candidates)
	var other: String = far_end(catalogue, id, direction)
	if not other.is_empty():
		if deck in ["", other]:
			gather(catalogue, other, opposite, candidates)
	var door: bool = "DOOR" in flags
	var result: Dictionary = {"door": door}
	var only_asides: bool = candidates.all(func(candidate: Dictionary) -> bool: return bool(candidate["aside"]))
	if not candidates.is_empty() and not (only_asides and (door or "CLIMB" in flags or not deck.is_empty())):
		var best: Dictionary = candidates[0]
		for candidate: Dictionary in candidates:
			if better(candidate, best):
				best = candidate
		var sentence: String = str(best["sentence"])
		if sentence.length() > 160:
			sentence = sentence.left(157) + "..."
		result["kind"] = best["kind"]
		result["origin"] = "words"
		result["sentence"] = str(best["sentence"])
		result["evidence"] = "“%s” in the %s of %s" % [sentence, best["where"],
			"this room" if best["room"] == id else "the room " + ("above" if direction == "up" else "below")]
		var said: String = said_of_kind(candidates, best)
		result["material"] = material_for(str(best["kind"]), said if not said.is_empty() else built_of(catalogue, overlay, id, direction), terrains)
		var lowered: String = str(best["sentence"]).to_lower()
		var found: RegExMatch = of_the_way(_kind_rules[int(best["priority"])], lowered)
		var sides: Array[String] = RoomProps.directions_near(lowered, found) if found != null else ([] as Array[String])
		result["side"] = sides[0] if sides.size() == 1 else ""
		result["side_room"] = str(best["room"])
		return result
	var kind: String = ""
	if door:
		if not door_names.is_empty():
			var door_rule: Dictionary = door_said(door_names)
			kind = door_rule["kind"]
			result["evidence"] = "the door's name: " + str(door_rule["name"])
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
	elif not deck.is_empty():
		kind = str(_rules.get("deck_over_water", "ladder"))
		result["origin"] = "deck"
		result["evidence"] = "a way between a deck and the water under it"
	else:
		kind = str(_rules.get("otherwise", "slope"))
		for row: Variant in _rules.get("terrain", []):
			if str((row as Array)[0]) in terrains:
				kind = str(row[1])
				break
		result["origin"] = "terrain"
		result["evidence"] = "the words say nothing; the default for %s" % " and ".join(PackedStringArray(terrains))
	result["kind"] = kind if kind in WayShape.kinds() else "stairs"
	result["material"] = material_for(str(result["kind"]), built_of(catalogue, overlay, id, direction), terrains)
	return result

static func better(a: Dictionary, b: Dictionary) -> bool:
	if int(a["score"]) != int(b["score"]):
		return int(a["score"]) > int(b["score"])
	if int(a["priority"]) != int(b["priority"]):
		return int(a["priority"]) < int(b["priority"])
	if str(a["room"]) != str(b["room"]):
		return str(a["room"]) < str(b["room"])
	return str(a["sentence"]) < str(b["sentence"])

const VIEW_CUTS: Array[String] = [", ", "; ", " while ", " whereas ", " but ", " which "]

static func clause_of(text: String, start: int, end: int) -> String:
	var before: String = text.substr(0, start)
	var clause_from: int = 0
	var clause_to: int = text.length()
	for cut: String in VIEW_CUTS:
		var at: int = before.rfind(cut)
		if at >= 0:
			clause_from = maxi(clause_from, at + cut.length())
		var after: int = text.find(cut, end)
		if after >= 0:
			clause_to = mini(clause_to, after)
	return text.substr(clause_from, clause_to - clause_from)

static func of_the_way(rule: Dictionary, said: String) -> RegExMatch:
	var pattern: RegEx = rule["words"]
	if not bool(rule["of_the_land"]):
		return pattern.search(said)
	for found: RegExMatch in pattern.search_all(said):
		if _landscape.search(clause_of(said, found.get_start(), found.get_end())) == null:
			return found
	return null

static func gather(catalogue: MapCatalogue, id: String, direction: String, into: Array[Dictionary]) -> void:
	var other_way: bool = MapPresentation.visible_exit(catalogue.room_table.exit_of(id, MapPresentation.opposite(direction)))
	for where: String in ["name", "description"]:
		var text: String = catalogue.room_table.name_of(id) if where == "name" else catalogue.field(id, "description", "")
		for sentence: String in sentences(text):
			var said: String = RoomWords.normalize(sentence)
			var says_up: bool = _up_words.search(said) != null
			var says_down: bool = _down_words.search(said) != null
			var mine: bool = says_up if direction == "up" else says_down
			var theirs: bool = says_down if direction == "up" else says_up
			var score: int = 2 if mine and not theirs else (1 if mine == theirs else 0)
			if score == 0 and other_way:
				continue
			var level: bool = not says_up and not says_down and RoomProps.directions_in(said).any(
				func(side: String) -> bool: return MapPresentation.visible_exit(catalogue.room_table.exit_of(id, side)))
			if where == "name" and score > 0:
				score += 1
			for priority: int in range(_kind_rules.size()):
				var found: RegExMatch = of_the_way(_kind_rules[priority], said)
				if found != null and not (score == 0 and bool(_kind_rules[priority]["sided"])):
					into.append({"score": score, "priority": priority, "kind": _kind_rules[priority]["kind"],
						"room": id, "where": where, "match": found.get_string(), "sentence": sentence.strip_edges(),
						"aside": level and not bool(_kind_rules[priority]["built"])})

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

static func terrains_of(catalogue: MapCatalogue, id: String, direction: String) -> Array[String]:
	var result: Array[String] = [catalogue.field(id, "terrain", "FIELD")]
	var other: String = far_end(catalogue, id, direction)
	if not other.is_empty():
		var theirs: String = catalogue.field(other, "terrain", "FIELD")
		if not theirs in result:
			result.append(theirs)
	return result

const SAID_MATERIALS: Array[String] = ["wood", "stone", "rock", "iron"]
const STONE_WALLS: Array[String] = ["dressed_stone", "rough_stone", "hewn_rock", "marble", "brick"]
const ROCK_WALLS: Array[String] = ["living_rock"]
const WOOD_WALLS: Array[String] = ["timber", "living_wood"]
const WORKED_MASONRY: Array[String] = ["worked", "hewn"]

static func said_of_kind(candidates: Array[Dictionary], best: Dictionary) -> String:
	var same: Array[Dictionary] = candidates.filter(func(candidate: Dictionary) -> bool: return candidate["kind"] == best["kind"])
	same.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return better(a, b))
	for candidate: Dictionary in same:
		var said: String = said_material(str(candidate["sentence"]), str(candidate["match"]))
		if not said.is_empty():
			return said
	return ""

static func said_material(sentence: String, named: String) -> String:
	var said: String = RoomWords.normalize(sentence)
	var at: int = maxi(said.find(named), 0)
	var nearest: String = ""
	var nearest_gap: int = said.length() + 1
	for material: String in SAID_MATERIALS:
		var words: RegEx = _material_words.get(material)
		if words == null:
			continue
		for found: RegExMatch in words.search_all(said):
			var gap: int = absi(found.get_start() - at)
			if gap < nearest_gap:
				nearest_gap = gap
				nearest = material
	return nearest

static func built_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String) -> String:
	if overlay == null:
		return ""
	var found: String = ""
	for room: String in [id, far_end(catalogue, id, direction)]:
		if room.is_empty() or not catalogue.room_table.has(room):
			continue
		var resolved: Dictionary = overlay.resolve(catalogue, room)
		var materials: Variant = resolved.get("materials")
		var walls: String = str((materials as Dictionary).get("walls", "")) if materials is Dictionary else ""
		var masonry: String = str(resolved.get("masonry", ""))
		if walls in STONE_WALLS or (walls.is_empty() and masonry in WORKED_MASONRY):
			return "stone"
		if walls in ROCK_WALLS or (walls.is_empty() and masonry == "natural"):
			if found.is_empty():
				found = "rock"
		elif walls in WOOD_WALLS:
			found = "wood"
	return found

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
			if said in ["wood", "stone", "iron"]:
				return said
			if said == "rock":
				return "stone"
			return "wood" if terrains.has("INDOORS") and not underground and not terrains.has("CITY") else "stone"
	if kind in ["climb", "hole"]:
		if said in ["stone", "wood", "iron"]:
			return said
		if said == "rock":
			return "rock"
		return "stone" if built and not underground else "rock"
	if kind == "slope" and underground and built:
		return "stone"
	if said in ["stone", "rock"] or underground or terrains.has("MOUNTAINS") or terrains.has("HILLS"):
		return "rock" if not built or underground else "stone"
	return "stone" if built else "earth"


static func wall_depths(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> Array[float]:
	var result: Array[float] = []
	var masonry: String = CaveRule.family_of(overlay.resolve(catalogue, id), catalogue.field(id, "terrain", ""),
		RoomFacts.up_a_tree(catalogue, overlay, id))
	var aloft: bool = RoomFacts.stands_aloft(catalogue, overlay, id, layout)
	for side: int in range(4):
		var boundary: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side, null, true, layout)
		var kind: String = str(boundary["kind"])
		var family: String = MapPresentation.cave_masonry(catalogue, overlay, id, side, null, layout)
		var kit: bool = (not family.is_empty() and kind != "none" and WallKits.available(family)) \
			or (kind == "stone" and WallKits.available(masonry))
		var depth: float = WayShape.wall_open()
		if aloft and not bool(boundary["door"]) and kind != "none":
			depth = WayShape.wall_canopy()
		elif kit:
			depth = WayShape.wall_kit()
		elif kind in ["rock", "hedge"]:
			depth = WayShape.wall_natural()
		result.append(maxf(depth, FaceDepth.face_depth(catalogue, id, side, layout)))
	return result

const PLACED_BY: Array[String] = ["hand", "ground", "linked", "well", "described", "toward", "default"]
const NORMALS: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, -1.0)]
const BACK_TURNS: Array[float] = [-90.0, 180.0, 90.0, 0.0]
const SLOTS: Dictionary = {"nw": [0, 1], "ne": [2, 1], "n": [1, -1], "sw": [0, 3], "se": [2, 3]}
const STEPS: Array[String] = ["nw", "ne", "n", "sw", "se"]
const STEPS_SOUTH: String = "sw"
const STEPS_SLID: Array[String] = ["nw", "ne"]
const WAY_CLEARANCE: float = 0.5
const COLUMNS: Array[Array] = [["winding"], ["ladder", "rope_ladder"], ["rope"], ["tree"], ["water"]]
const RUNS: Array[String] = ["stairs", "slope"]
const COLUMN_KINDS: Array[String] = ["ladder", "rope", "rope_ladder", "trapdoor", "climb", "tree", "hole", "winding"]
const LANDING: float = 1.0
const PEOPLE: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(3.0, 0.0), Vector2(-3.0, 0.0), Vector2(0.0, 3.0), Vector2(0.0, -3.0)]
const PERSON: float = 0.45

static func place_in_corner(kind: String, direction: String, back: int, beside: int, depths: Array[float]) -> Dictionary:
	var size: Vector2 = WayShape.size(kind)
	var half: float = Grid.SIZE / 2.0
	var side_depth: float = depths[beside]
	var back_depth: float = depths[back]
	var landing: float = LANDING if kind in RUNS else 0.0
	for attempt: int in range(2):
		if kind in RUNS:
			size.y = clampf(half - back_depth - landing - SIDE_CLEAR, SHORTEST_RUN, WayShape.size(kind).y)
		if is_equal_approx(back_depth, WayShape.wall_kit()) and half - side_depth - size.x < WayShape.seam_at() + WayShape.seam_half():
			back_depth = WayShape.seam_depth()
		if is_equal_approx(side_depth, WayShape.wall_kit()) and half - back_depth - landing - size.y < WayShape.seam_at() + WayShape.seam_half():
			side_depth = WayShape.seam_depth()
	var at: Vector2 = NORMALS[back] * (half - back_depth - landing - size.y / 2.0) + NORMALS[beside] * (half - side_depth - size.x / 2.0)
	return {"at": [snappedf(at.x, 0.01), snappedf(at.y, 0.01)], "size": [snappedf(size.x, 0.01), snappedf(size.y, 0.01)],
		"facing": facing_to(direction, back)}

static func place_against(kind: String, direction: String, side: int, toward: int, doorway: bool, depths: Array[float]) -> Dictionary:
	if kind in RUNS or kind == "winding":
		return place_in_corner(kind, direction, side, toward, depths)
	var size: Vector2 = WayShape.size(kind)
	var half: float = Grid.SIZE / 2.0
	var result: Dictionary = {}
	for along: float in [0.0, half - depths[toward] - size.x / 2.0]:
		if doorway and along == 0.0:
			continue
		var at: Vector2 = NORMALS[side] * (half - depths[side] - size.y / 2.0) + NORMALS[toward] * along
		result = {"at": [snappedf(at.x, 0.01), snappedf(at.y, 0.01)], "size": [snappedf(size.x, 0.01), snappedf(size.y, 0.01)],
			"facing": facing_to(direction, side)}
		var placed: Dictionary = result.duplicate()
		placed["way"] = kind
		if fits(WayShape.stairwell_rect(direction, placed), depths):
			break
	return result

static func corner_of(direction: String, side: int) -> int:
	if side == 0 or side == 2:
		return 1
	return 2 if direction == "up" else 0

static func place_in_slot(kind: String, direction: String, slot: String, depths: Array[float], doorways: Array[bool]) -> Dictionary:
	var sides: Array = SLOTS[slot]
	if int(sides[1]) >= 0:
		return place_in_corner(kind, direction, int(sides[0]), int(sides[1]), depths)
	return place_against(kind, direction, int(sides[0]), corner_of(direction, int(sides[0])), doorways[int(sides[0])], depths)

static func facing_to(direction: String, side: int) -> float:
	return fposmod(float(WayShape.exit_place(direction)["facing"]) - BACK_TURNS[side], 360.0)

static func linked(partner: Dictionary, kind: String) -> Dictionary:
	var at: Array = partner.get("at", [0.0, 0.0])
	var size: Vector2 = WayShape.size_of(partner)
	var facing: float = float(partner.get("facing", WayShape.exit_place("up")["facing"]))
	if not kind in RUNS:
		facing += 180.0
	return {"at": [float(at[0]), float(at[1])], "size": [snappedf(size.x, 0.01), snappedf(size.y, 0.01)],
		"facing": fposmod(snappedf(facing, 90.0), 360.0)}

const WELL_GAP: float = 0.2

static func well_places(kind: String, direction: String, size: Vector2, anchor: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var other: String = "up" if direction == "down" else "down"
	var turn: float = WayShape.exit_turn(other, anchor)
	var anchor_kind: String = str(anchor.get("way", ""))
	for column: Array in COLUMNS:
		if kind in column and anchor_kind in column and not anchor.has("border"):
			var post: Vector2 = WayShape.size(kind)
			var at: Array = anchor.get("at", [0.0, 0.0])
			var facing: float = fposmod(float(WayShape.exit_place(direction)["facing"]) - rad_to_deg(turn), 360.0)
			result.append({"at": [float(at[0]), float(at[1])], "size": [post.x, post.y],
				"facing": fposmod(snappedf(facing, 90.0), 360.0) if direction == "down" else snappedf(facing, 0.01), "joined": "post"})
	var own: Vector2 = WayShape.size_of(anchor)
	var pivot: Vector3 = WayShape.point(anchor)
	var basis := Basis(Vector3.UP, turn)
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
						for into: float in [LANDING, 0.0]:
							offsets.append(Vector2(sx * (own.x / 2.0 + WELL_GAP + length / 2.0), mouth_end - into + wide / 2.0))
							turns.append(sx * PI / 2.0)
					"end for end":
						offsets.append(Vector2(sx * (own.x / 2.0 + WELL_GAP + wide / 2.0), -mouth_end - length / 2.0))
						turns.append(PI)
				for i: int in range(offsets.size()):
					var centre: Vector3 = pivot + basis * Vector3(offsets[i].x, 0.0, offsets[i].y)
					var facing: float = fposmod(float(WayShape.exit_place(direction)["facing"]) - rad_to_deg(turn + turns[i]), 360.0)
					if direction == "down" and not is_zero_approx(wrapf(facing - snappedf(facing, 90.0), -180.0, 180.0)):
						continue
					if direction == "down":
						facing = fposmod(snappedf(facing, 90.0), 360.0)
					result.append({"at": [snappedf(centre.x, 0.01), snappedf(-centre.z, 0.01)],
						"size": [snappedf(wide, 0.01), snappedf(length, 0.01)], "facing": snappedf(facing, 0.01), "joined": family})
	return result

static func seams(depths: Array[float]) -> Array[Rect2]:
	var result: Array[Rect2] = []
	var half: float = Grid.SIZE / 2.0
	for side: int in range(4):
		if not is_equal_approx(depths[side], WayShape.wall_kit()):
			continue
		var normal := Vector2(NORMALS[side].x, -NORMALS[side].y)
		var along := Vector2(-normal.y, normal.x)
		for sign: float in [-1.0, 1.0]:
			var middle: Vector2 = normal * (half - WayShape.seam_depth() / 2.0) + along * sign * WayShape.seam_at()
			var extent: Vector2 = (normal * WayShape.seam_depth() / 2.0).abs() + (along * WayShape.seam_half()).abs()
			result.append(Rect2(middle - extent, extent * 2.0))
	return result

static func inner(depths: Array[float]) -> Rect2:
	var half: float = Grid.SIZE / 2.0
	return Rect2(-half + depths[0], -half + depths[1], Grid.SIZE - depths[0] - depths[2], Grid.SIZE - depths[1] - depths[3])

static func fits(rect: Rect2, depths: Array[float]) -> bool:
	var room: Rect2 = inner(depths)
	if room.size.x <= 0.0 or room.size.y <= 0.0 or not room.grow(0.05).encloses(rect):
		return false
	return clear_of_people(rect)

static func clear_of_people(rect: Rect2) -> bool:
	for spot: Vector2 in PEOPLE:
		if rect.intersects(Rect2(Vector2(spot.x, -spot.y) - Vector2(PERSON, PERSON), Vector2(PERSON, PERSON) * 2.0)):
			return false
	return true


static func deck_mode(catalogue: MapCatalogue, overlay: MapOverlay, river: String, bridge: String) -> String:
	var named: Array[String] = []
	for end: Array in [[river, "up"], [bridge, "down"]]:
		var id: String = str(end[0])
		if not catalogue.room_table.has(id):
			continue
		var way: Dictionary = way_of(catalogue, overlay, id, str(end[1]))
		var said: String = (str(derived_way(catalogue, id, str(end[1]), overlay).get("sentence", "")) + " " + str(way.get("evidence", ""))).to_lower()
		if WordLists.rx("room_ways.HATCH_WORDS").search(said) != null:
			return "through"
		if str(way.get("origin", "")) in ["words", "hand"]:
			named.append(str(way["kind"]))
	for kind: String in named:
		if kind in RUNS or kind == "winding":
			return "flight"
	return "ladder"


static func finish_of_room(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	var patch: Dictionary = overlay.resolve(catalogue, id) if overlay != null else {}
	var terrain: String = PlaceFloor.terrain_of(catalogue, id)
	var in_rock: bool = terrain in ["TUNNEL", "CAVERN"] or SkyRule.on(catalogue, overlay).look_sky(id) == SkyRule.UNDERGROUND
	return WayShape.finish(bool(patch.get("hewn", false)), CaveRule.family_of(patch, terrain, RoomFacts.up_a_tree(catalogue, overlay, id)), in_rock,
		natural_ground(catalogue, id, terrain))

static func natural_ground(catalogue: MapCatalogue, id: String, terrain: String) -> bool:
	if terrain in ["CITY", "INDOORS"] or catalogue == null:
		return false
	return not catalogue.layout.family_of(catalogue.layout.space_of(id)) in WayShape.built_spaces()
