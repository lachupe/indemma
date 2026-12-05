class_name ComplexRule
extends RefCounted


const COMPLEX: String = "complex"
const NATURAL: String = "natural"
const OWN: String = "own"
const WALLED: Array[String] = ["INDOORS", "TUNNEL", "CAVERN", "CITY"]
const UNCUT_WALLS: Array[String] = ["living_rock", "earth"]
const OTHER_WALLS: Array[String] = ["timber", "living_wood", "wattle", "hide"]
const KIT_WALLS: Array[String] = ["dressed_stone", "hewn_rock", "marble", "brick"]
const ROCK_FLOORS: Array[String] = ["rock"]
const HOW: String = "complex"

static func culture_of(area_patch: Variant) -> String:
	if not area_patch is Dictionary or not bool((area_patch as Dictionary).get("complex", false)):
		return ""
	var culture: String = str((area_patch as Dictionary).get("culture", ""))
	return culture if WallKitRule.CULTURE_KITS.has(culture) else ""

static func masonry_of(culture: String) -> String:
	return WallKitRule.base(str(WallKitRule.CULTURE_KITS.get(culture, "")))

static func verdict(culture: String, terrain: String, name: String, description: String, materials: Variant,
		stated_masonry: String = "", builders: String = "") -> Dictionary:
	var said: Dictionary = materials if materials is Dictionary else {}
	var how: Dictionary = said.get("how", {}) if said.get("how") is Dictionary else {}
	var walls: String = str(said.get("walls", ""))
	var walls_own: bool = str(how.get("walls", "")) in MaterialRule.OWN_WORDS
	if not builders.is_empty() and builders != culture and str(how.get("culture", "")) in MaterialRule.OWN_WORDS:
		return {"wears": OWN, "why": "built by %s in its own words" % builders}
	if walls_own and walls in OTHER_WALLS:
		return {"wears": OWN, "why": "walls of %s in its own words" % walls}
	if stated_masonry == "natural":
		return {"wears": NATURAL, "why": "stated natural by hand"}
	var text: String = description.replace("\n", " ")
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

static func lay(resolved: Dictionary, culture: String, found: Dictionary) -> void:
	resolved["dressing"] = found
	var wears: String = str(found.get("wears", OWN))
	if wears == OWN:
		return
	var said: Dictionary = (resolved["materials"] as Dictionary).duplicate(true) if resolved.get("materials") is Dictionary else {}
	var how: Dictionary = said.get("how", {}) if said.get("how") is Dictionary else {}
	var walls: String = str(said.get("walls", ""))
	if wears == COMPLEX:
		if not walls.is_empty() and not walls in KIT_WALLS:
			said["walls"] = "dressed_stone"
			how["walls"] = HOW
		if not walls.is_empty() or said.has("family"):
			said["family"] = masonry_of(culture)
		if str(said.get("floor", "")) in ROCK_FLOORS:
			said.erase("floor")
			how.erase("floor")
	else:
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
