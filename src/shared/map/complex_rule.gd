class_name ComplexRule
extends RefCounted

# One wall dressing per complex (FIX.537; the user, 2026-11-15, of the Blue Mountains: "Why is like half of blue mountains carved in
# dwarven style and half in new rough stone? ... Blue mountains is one complex, more or less. It shouldn't change dressing that easily.
# Only if the room descriptions, room type (cave, crevice maybe) strongly suggest that the change is needed.").
#
# A complex is an area whose entry says so (data/overlays/regions.json `areas`: `complex: true` beside its `culture`, a people with a wall
# kit): one people's halls, mines and streets under one mountain. Every walled room of it (WALLED) wears ONE of two dressings, never a
# third chosen by a single room's reading:
#
#   COMPLEX  the complex's: its people's kit on its masonry (WallKitRule.CULTURE_KITS), its state still the room's own (a ruined hall
#            is the same kit broken), its floor the paving. Words that only grade the same stone do not switch it: "rough" walls, a
#            neighbour's look taken over by the readings (`how.walls: building`), rock underfoot.
#   NATURAL  the mountain's own rock, the cave kit: only on STRONG evidence in the room's OWN words or its type, and only where its words
#            say nothing of work (WORKED_WORDS: hewn, carved, excavated, dug ...) --
#              its walls are living rock or earth in its own words (MaterialRule.OWN_WORDS: stated or its description);
#              its description calls the place natural, or says nobody worked there (NATURAL_WORDS);
#              nobody is read as its builder, and it is a cave by its name (CAVE_NAMES: a cavern, a fissure, a crevice, a lair) or its
#              terrain (CAVERN), or a plain passage with no word of work (the rock passages of a cave system under the halls).
#   OWN      untouched: another people's by its own words, walls of wood, wattle or cloth in its own words.
#   A hand's masonry stated natural makes a room NATURAL (a part of the complex the user sees as the mountain's own rock: the great
#   cavern Gabil Felak, 2026-11-29); words of unfinished work (UNFINISHED_WORDS: walls still scarred by the picks) make it the
#   complex's cut rock (`cut`).
#
# MapOverlay.resolve() asks verdict() and lays it (lay()) before the kit is chosen, so the edge bake's faces (KitFace.of()), the rooms'
# walls, floors and ceilings and the door looks all follow from the one answer. tools/dressing_census.gd counts every complex's rooms
# by verdict and reason; tests/dressing_ratchet.json holds the share that is not the complex's (it only falls).
#
# Threads: constants and pure functions only; any thread may ask.

const COMPLEX: String = "complex"
const NATURAL: String = "natural"
const OWN: String = "own"
## The terrains whose rooms have walls of their own in a complex: under rock or a roof, and its streets.
const WALLED: Array[String] = ["INDOORS", "TUNNEL", "CAVERN", "CITY"]
## The walls nobody cut, which a room's own words may state (NATURAL).
const UNCUT_WALLS: Array[String] = ["living_rock", "earth"]
## The walls that are no stone: a room's own words of them keep its look (OWN).
const OTHER_WALLS: Array[String] = ["timber", "living_wood", "wattle", "hide"]
## The stone walls the complex's kit stands for as they are; every other kind a complex room's reading names becomes the kit's stone.
const KIT_WALLS: Array[String] = ["dressed_stone", "hewn_rock", "marble", "brick"]
## The floors that are the rock as found: a complex room's is its paving.
const ROCK_FLOORS: Array[String] = ["rock"]
## How a field laid by this rule is marked in `materials.how`.
const HOW: String = "complex"

## The culture of the complex an area's entry (`areas` of the overlay) states, or "": `complex: true` and a `culture` with a wall kit.
static func culture_of(area_patch: Variant) -> String:
	if not area_patch is Dictionary or not bool((area_patch as Dictionary).get("complex", false)):
		return ""
	var culture: String = str((area_patch as Dictionary).get("culture", ""))
	return culture if WallKitRule.CULTURE_KITS.has(culture) else ""

## The masonry a complex of `culture` is built in: its kit's base.
static func masonry_of(culture: String) -> String:
	return WallKitRule.base(str(WallKitRule.CULTURE_KITS.get(culture, "")))

## What a walled room of a complex of `culture` wears: {"wears": COMPLEX, NATURAL or OWN, "why": the reason in a few words}.
## `materials` the room's merged readings (or null), `stated_masonry` the room's own entry's `masonry` and `room_culture` its
## `culture` ("" for none: its place's people, tools/place_culture.py, where its reading names none).
static func verdict(culture: String, terrain: String, name: String, description: String, materials: Variant,
		stated_masonry: String = "", room_culture: String = "") -> Dictionary:
	var said: Dictionary = materials if materials is Dictionary else {}
	var how: Dictionary = said.get("how", {}) if said.get("how") is Dictionary else {}
	var walls: String = str(said.get("walls", ""))
	var walls_own: bool = str(how.get("walls", "")) in MaterialRule.OWN_WORDS
	var builders: String = WallKitRule.culture_of(said, room_culture)
	if not builders.is_empty() and builders != culture and str(how.get("culture", "")) in MaterialRule.OWN_WORDS:
		return {"wears": OWN, "why": "built by %s in its own words" % builders}
	if walls_own and walls in OTHER_WALLS:
		return {"wears": OWN, "why": "walls of %s in its own words" % walls}
	# A part of the complex stated natural by hand (the great cavern of the Blue Mountains, the user, 2026-11-29): the natural
	# rock as one block, whatever each room's own words grade its walls.
	if stated_masonry == "natural":
		return {"wears": NATURAL, "why": "stated natural by hand"}
	var text: String = description.replace("\n", " ")
	# Walls left as the picks cut them ("unfinished and unadorned, the walls still scarred by the picks"): the complex's, cut.
	var unfinished: RegExMatch = WordLists.rx("complex_rule.UNFINISHED_WORDS").search(text)
	if unfinished != null:
		return {"wears": COMPLEX, "cut": true, "why": "its words say unfinished work: \"%s\"" % unfinished.get_string()}
	var work: RegExMatch = WordLists.rx("complex_rule.WORKED_WORDS").search(text)
	if work != null:
		return {"wears": COMPLEX, "why": "its words say work: \"%s\"" % work.get_string()}
	if walls_own and walls in UNCUT_WALLS:
		return {"wears": NATURAL, "why": "its own words: walls of %s" % walls}
	var natural: RegExMatch = WordLists.rx("complex_rule.NATURAL_WORDS").search(text)
	if natural != null:
		return {"wears": NATURAL, "why": "its words: \"%s\"" % natural.get_string()}
	if builders.is_empty():
		var cave: RegExMatch = WordLists.rx("complex_rule.CAVE_NAMES").search(name)
		if cave != null:
			return {"wears": NATURAL, "why": "a %s by its name, no builder read" % cave.get_string().to_lower()}
		if terrain == "CAVERN":
			return {"wears": NATURAL, "why": "a cavern, no builder read"}
		return {"wears": NATURAL, "why": "no builder read, no word of work"}
	return {"wears": COMPLEX, "why": "the complex's" if builders == culture else "a weak reading of %s does not switch it" % builders}

## Lays a verdict() over a room's resolved values (MapOverlay.resolve(): after its readings' masonry, before the cut kit and the
## wall kit are chosen): the complex's masonry and stone and its paving, or the natural rock; OWN changes nothing. Records the
## verdict as `dressing` {"wears", "why"}. `resolved["materials"]` is replaced by a copy, never changed in place.
static func lay(resolved: Dictionary, culture: String, found: Dictionary) -> void:
	resolved["dressing"] = found
	var wears: String = str(found.get("wears", OWN))
	if wears == OWN:
		return
	var said: Dictionary = (resolved["materials"] as Dictionary).duplicate(true) if resolved.get("materials") is Dictionary else {}
	var how: Dictionary = said.get("how", {}) if said.get("how") is Dictionary else {}
	var walls: String = str(said.get("walls", ""))
	if wears == COMPLEX:
		# Cut by hand and left so: rock cut (`masonry: hewn`), which resolve() dresses in the people's cut kit (WallKitRule.hewn_kit()).
		resolved["masonry"] = "hewn" if bool(found.get("cut", false)) else masonry_of(culture)
		if str(said.get("culture", "")) != culture:
			said["culture"] = culture
			how["culture"] = HOW
		if not walls.is_empty() and not walls in KIT_WALLS:
			said["walls"] = "dressed_stone"
			how["walls"] = HOW
		if not walls.is_empty() or said.has("family"):
			said["family"] = masonry_of(culture)
		if str(said.get("floor", "")) in ROCK_FLOORS:
			said.erase("floor")
			how.erase("floor")
	else:
		resolved["masonry"] = "natural"
		if not walls.is_empty() and not walls in UNCUT_WALLS:
			said["walls"] = "living_rock"
			how["walls"] = HOW
		if not walls.is_empty() or said.has("family"):
			said["family"] = "natural"
	if said.is_empty():
		return
	if not how.is_empty():
		said["how"] = how
	resolved["materials"] = said
