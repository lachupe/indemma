class_name WallKitRule
extends RefCounted


const CULTURE_KITS: Dictionary = {"dwarven": "dwarven", "elven": "elven", "numenorean": "numenorean", "orcish": "orcish",
	"mannish": "mannish", "dunlending": "mannish"}
const MASONRY_KITS: Dictionary = {"orcish": {"worked": "orcish_hewn"}}
const HEWN_WALLS: Array[String] = ["hewn_rock"]
const UNCUT_WALLS: Array[String] = ["living_rock"]
const INDOOR_LOOKS: Dictionary = {"hobbit": "timber", "silvan": "timber", "trollish": "rough"}
const INDOOR_KIT: String = "mannish"
const ORC_LOOK: String = "timber"
const ORC_ROCK_KIT: String = "orcish_hewn"
const STATE_KITS: Dictionary = {"defiled": {"dwarven": "dwarven_defiled"},
	"ruined": {"dwarven": "dwarven_ruined", "elven": "elven_ruined", "numenorean": "numenorean_ruined", "mannish": "mannish_ruined"},
	"abandoned": {"dwarven": "dwarven_ruined"}, "neglected": {"dwarven": "dwarven_ruined"}}


static func whole_file(file: String) -> bool:
	return file.begins_with(WallKits.whole_files())

static func look_leaf(look: String, name: String) -> WallKits.Leaf:
	var row: Dictionary = WallKits.look_row(look)
	var said: String = name.to_lower()
	for word: Variant in row.get("has", []):
		if said.contains(str(word)):
			return WallKits.leaf_from(row)
	if bool(row.get("plain", false)) and (said.is_empty() or not MapPresentation.material_door(said) or wooden_name(said)):
		return WallKits.leaf_from(row)
	return null

static func wooden_name(said: String) -> bool:
	return said.begins_with("wood") or said.begins_with("oak") or said.begins_with("pine")

static func roofed(terrain: String, patch: Dictionary) -> bool:
	if patch.has("look_sky"):
		return str(patch["look_sky"]) != "open"
	if patch.has("sky"):
		return str(patch["sky"]) != "open"
	return SkyRule.terrain_sky(terrain) != SkyRule.OPEN or bool(patch.get("building", false))

static func built_of(culture: String, roofed: bool, stated: String = "", under: bool = false, stone: bool = false) -> Array[String]:
	if stated == "dungeon":
		return ["", ""]
	if culture == "orcish" and not stone:
		if under:
			return [WallKits.under_roof(ORC_ROCK_KIT) if roofed else ORC_ROCK_KIT, ""]
		return ["", ORC_LOOK]
	if INDOOR_LOOKS.has(culture):
		return ["", str(INDOOR_LOOKS[culture])]
	return [WallKits.under_roof(INDOOR_KIT) if roofed else INDOOR_KIT, ""]

static func kit_for(culture: String, state: String, masonry: String, is_roofed: bool, look: String = "", walls: String = "") -> String:
	var kit: String = str(CULTURE_KITS.get(culture, ""))
	if kit.is_empty() or not look.is_empty():
		return ""
	if WallKits.base(kit) != masonry:
		kit = str((MASONRY_KITS.get(kit, {}) as Dictionary).get(masonry, "")) if walls in HEWN_WALLS else ""
		if kit.is_empty():
			return ""
	elif WallKits.base(kit) == "natural" and walls in UNCUT_WALLS:
		return ""
	kit = str((STATE_KITS.get(state, {}) as Dictionary).get(kit, kit))
	return WallKits.under_roof(kit) if is_roofed else kit

const RURAL_WORDS: Array[String] = ["orchard", "farm", "farms", "farmyard", "farmstead", "pasture", "paddock", "meadow", "croft",
	"vineyard", "barnyard", "sheepfold"]
const COUNTRY_TERRAINS: Array[String] = ["FIELD", "BRUSH", "FOREST", "HILLS"]
const TOWN_CARVED_KITS: Array[String] = ["elven", "elven_house", "elven_ruined", "elven_house_ruined", "numenorean", "numenorean_ruined", "dwarven", "dwarven_ruined", "dwarven_defiled", "dwarven_cut"]

static func rural(name: String, terrain: String) -> bool:
	if not terrain in COUNTRY_TERRAINS:
		return false
	for word: String in name.to_lower().replace("-", " ").replace("'", " ").split(" ", false):
		if word in RURAL_WORDS:
			return true
	return false

static func rural_kit(kit: String, name: String, terrain: String) -> String:
	if kit in TOWN_CARVED_KITS and rural(name, terrain):
		return "mannish"
	return kit

const HEWN_KITS: Dictionary = {"": "cut_rock", "dwarven": "dwarven_cut"}
static func hewn_kit(culture: String) -> String:
	return str(HEWN_KITS.get(culture, HEWN_KITS[""]))
