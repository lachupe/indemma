class_name MasonryRule
extends RefCounted


static func of(merged: String, room_stated: String, room_materials: Variant, materials: Variant,
		description: String, rock_or_region: bool, verdict: Dictionary, complex: String, builders: String, read_builders: String,
		in_rock: bool = false) -> Dictionary:
	var masonry: String = merged
	var cut_rock: bool = false
	if room_materials != null and room_stated.is_empty():
		var family: String = MaterialRule.masonry_of(room_materials, read_builders, rock_or_region)
		if not family.is_empty():
			masonry = cut_in_rock(family, room_materials, description) if in_rock else family
			cut_rock = in_rock and masonry == "hewn"
	masonry = of_words(masonry, materials, description)
	cut_rock = cut_rock and masonry == "hewn"
	match str(verdict.get("wears", ComplexRule.OWN)):
		ComplexRule.COMPLEX:
			masonry = "hewn" if bool(verdict.get("cut", false)) or room_stated == "hewn" or cut_rock else ComplexRule.masonry_of(complex)
		ComplexRule.NATURAL:
			masonry = "hewn" if cuts_caves(complex, room_stated) else "natural"
	var answer: Dictionary = {"masonry": masonry, "hewn": false, "cut_kit": "", "stated": masonry}
	if masonry != "hewn":
		return answer
	var cut_kit: String = str((WallKitRule.MASONRY_KITS.get(str(WallKitRule.CULTURE_KITS.get(builders, "")), {}) as Dictionary).get("worked", ""))
	answer["masonry"] = "worked" if not cut_kit.is_empty() else "natural"
	answer["hewn"] = true
	answer["cut_kit"] = cut_kit
	return answer

static func in_rock(terrain: String, place_states: bool, name: String) -> bool:
	return CaveRule.applies_to(terrain) and (not place_states or way_through(name))

static func way_through(name: String) -> bool:
	return passage_named(name) or MapBuildings.corridor_name(name) or WordLists.rx("masonry_rule.DUG_WORDS").search(name) != null

const ROOM_PLACES: Array[String] = ["masonry_rule.ROOM_PLACE", "found_family.BUILDING_WORDS", "found_family.CAVE_WORDS",
	"ground_edges.POND_WORDS"]

static func passage_named(name: String) -> bool:
	return WordLists.rx("masonry_rule.PASSAGE_NAME").search(name) != null and WordLists.rx("masonry_rule.CHAMBER_NAME").search(name) == null

static func chamber(name: String, terrain: String) -> bool:
	return not passage_named(name) and (terrain == "CAVERN" or WordLists.rx("masonry_rule.CHAMBER_NAME").search(name) != null \
			or room_place(name))

## Whether the name calls the room itself a place one is in: quarters, an infirmary, a kennel, a tomb, a lake. A way so named ("Corridor to the
## Kennels") is a way, and a place the room is only by ("Above the Vault") is another room.
static func room_place(name: String) -> bool:
	if way_through(name):
		return false
	var said: String = name.to_lower()
	for key: String in ROOM_PLACES:
		for found: RegExMatch in WordLists.rx(key).search_all(said):
			if WordLists.rx("masonry_rule.PLACE_ELSEWHERE").search(said.left(found.get_start())) == null:
				return true
	return false

static func cut_in_rock(family: String, materials: Variant, description: String) -> String:
	if family != "worked" or not materials is Dictionary:
		return family
	var walls: String = str((materials as Dictionary).get("walls", ""))
	if walls in WallKitRule.HEWN_WALLS:
		return "hewn"
	return "hewn" if walls.is_empty() and WordLists.rx("masonry_rule.DUG_WORDS").search(description) != null else family

static func of_words(masonry: String, materials: Variant, description: String) -> String:
	return MaterialRule.uncut_masonry(materials, description, masonry)

static func cuts_caves(complex: String, room_stated: String) -> bool:
	return room_stated != "natural" and ComplexRule.masonry_of(complex) == "worked"

static func wet(terrain: String) -> bool:
	return terrain in Vocab.terrain("water_and_under")

static func cave_terrain(terrain: String) -> bool:
	return terrain in Vocab.terrain("enclosed") and not wet(terrain)
const SHELL: String = "shell"
const BUILDER: String = "builder"
const BUILT_LOOKS: Array[String] = [MaterialRule.TIMBER, MaterialRule.CANVAS, MaterialRule.LEATHER]
const HOUSE_FINISH: String = "finish_"

static func _has(key: String, text: String) -> bool:
	return WordLists.rx(key).search(text) != null

const LAID_WALLS: Array[String] = ["dressed_stone", "rough_stone", "marble", "brick"]

static func said_built(patch: Dictionary, terrain: String, name: String, description: String) -> bool:
	if CaveRule.said_a_building(patch):
		return true
	if bool(patch.get("hewn", false)) or terrain in ["CAVERN", "TUNNEL"] and _has("masonry_rule.CAVE_NAME", name):
		return false
	var materials: Variant = patch.get("materials")
	if not materials is Dictionary:
		return false
	var how: Variant = (materials as Dictionary).get("how")
	return how is Dictionary and str((how as Dictionary).get("walls", "")) in MaterialRule.OWN_WORDS \
			and str((materials as Dictionary).get("walls", "")) in LAID_WALLS and _has("masonry_rule.LAID_WORDS", description)

const ROOM_SAID: Array[String] = ["stated", "desc", "implied"]

static func own_rock(patch: Dictionary, terrain: String, name: String, description: String, under_rock: bool, kit: String, family: String) -> String:
	if terrain != "INDOORS":
		return ""
	var materials: Dictionary = TypedRead.dict_of(patch.get("materials"))
	var walls: String = str(materials.get("walls", ""))
	var how: String = str(TypedRead.dict_of(materials.get("how")).get("walls", ""))
	var said: bool = how in ROOM_SAID
	var bare: bool = said and walls == "living_rock" and kit.is_empty() and family == "natural" \
			and (how != "implied" or _has("masonry_rule.SAYS_ROCK", name + "\n" + description))
	var cave: bool = under_rock and not said and not _has("masonry_rule.SAYS_SQUARED", description) \
			and (_has("masonry_rule.ROCK_NAME", name) or _has("masonry_rule.SAYS_CAVE", description))
	if bare or cave:
		return "rough" if _has("masonry_rule.HAND_WORKED", name) or _has("masonry_rule.CARVED_OUT", description) else "natural"
	return "rough" if under_rock and said and walls == "hewn_rock" and _has("masonry_rule.SAYS_ROUGH_HEWN", description) else ""

static func drawer(answer: Dictionary, terrain: String, name: String, description: String, under_rock: bool, up_a_tree: bool, kit: String,
		family: String, look: String = "", said_a_building: bool = false, rock: String = "") -> Dictionary:
	var built: Dictionary = {"drawer": BUILDER, "finish": ""}
	if said_a_building or kit.begins_with(HOUSE_FINISH):
		return built
	var unclaimed: Dictionary = built if rock.is_empty() else {"drawer": SHELL, "finish": rock}
	var woven: bool = up_a_tree and CaveRule.applies_to(terrain)
	var has_walls: bool = not kit.is_empty() or look in BUILT_LOOKS
	var city_cave: bool = terrain == "CITY" and under_rock and _has("masonry_rule.INDOOR_CAVE", name) \
			and (bool(answer.get("hewn", false)) or kit.begins_with("orcish") or family == "natural")
	if not wet(terrain) and not cave_terrain(terrain) and not city_cave:
		return unclaimed
	if terrain == "INDOORS":
		if not has_walls and not _has("masonry_rule.INDOOR_CAVE", name) \
				and not (under_rock and family == "natural" and _has("masonry_rule.INDOOR_CAVE_DESC", name + "\n" + description)):
			return unclaimed
	elif not under_rock and not woven and not _has("masonry_rule.INDOOR_CAVE", name):
		return unclaimed
	var finish: String = ""
	if not has_walls:
		finish = "natural"
	elif bool(answer.get("hewn", false)) or kit.begins_with("orcish") or family == "natural":
		finish = "finished" if kit.begins_with("dwarven") else "rough"
	if finish.is_empty() and (woven or terrain in ["CAVERN", "TUNNEL"] and _has("masonry_rule.CAVE_NAME", name)):
		finish = "natural"
	if finish.is_empty() and terrain in ["CAVERN", "TUNNEL"] and _has("masonry_rule.CAVE_WATER", description):
		return {"drawer": SHELL, "finish": "rough" if _has("masonry_rule.HAND_WORKED", description) else "natural"}
	if finish.is_empty():
		return unclaimed
	if finish == "natural" and _has("masonry_rule.ROAD_NAME", name):
		finish = "finished"
	elif finish == "natural" and _has("masonry_rule.HAND_WORKED", name):
		finish = "rough"
	return {"drawer": SHELL, "finish": finish}
