class_name MaterialRule
extends RefCounted


const FAMILY_OF_WALLS: Dictionary = {"dressed_stone": "worked", "rough_stone": "worked", "hewn_rock": "worked",
	"living_rock": "natural", "marble": "worked", "brick": "worked"}
const UNCUT_SAID_WALLS: Dictionary = {"earth": "natural", "living_rock": "natural", "rough_stone": "worked"}
const OWN_WORDS: Array[String] = ["stated", "desc"]
const CULTURE_MASONRY: Dictionary = {"dwarven": "worked", "numenorean": "worked", "elven": "worked", "orcish": "natural",
	"trollish": "natural"}

const TIMBER: String = "timber"
const ROUGH: String = "rough"
const EARTH: String = "earth"
const LOOK_OF_WALLS: Dictionary = {"timber": TIMBER, "living_wood": TIMBER, "rough_stone": ROUGH, "earth": EARTH}
const CANVAS: String = "canvas"
const LEATHER: String = "leather"
const PIECE_LOOKS: Array[String] = [TIMBER, ROUGH, EARTH, CANVAS, LEATHER]

const TONE_TINTS: Dictionary = {
	"pale": Color(1.12, 1.10, 1.06),
	"dark": Color(0.98, 1.0, 1.05),
	"grey": Color(0.98, 1.0, 1.03),
	"green": Color(0.95, 1.04, 0.97),
	"red": Color(1.10, 0.99, 0.94),
	"warm": Color(1.06, 1.01, 0.94),
}
const KIND_TINTS: Dictionary = {
	"marble": Color(1.16, 1.15, 1.12),
	"brick": Color(1.12, 0.98, 0.90),
	"wattle": Color(1.14, 1.11, 1.02),
}
const CULTURE_TINTS: Dictionary = {"elven": Color(1.06, 1.06, 1.04)}

static func masonry_of(materials: Variant, culture: String, rock_or_region: bool = true) -> String:
	if not materials is Dictionary:
		return ""
	var family: String = str(materials.get("family", FAMILY_OF_WALLS.get(str(materials.get("walls", "")), "")))
	if family in OverlaySchema.MASONRY:
		return family
	var by_culture: String = str(CULTURE_MASONRY.get(culture, ""))
	return "" if by_culture == "natural" and not rock_or_region else by_culture

static func walls_said_uncut(materials: Variant, description: String) -> bool:
	if not materials is Dictionary:
		return false
	var how: Variant = (materials as Dictionary).get("how", {})
	if not str((materials as Dictionary).get("walls", "")) in UNCUT_SAID_WALLS or not how is Dictionary \
			or not str((how as Dictionary).get("walls", "")) in OWN_WORDS:
		return false
	return WordLists.rx("material_rule.CUT_WORDS").search(description) == null

static func uncut_masonry(materials: Variant, description: String, masonry: String) -> String:
	if masonry == "natural" or not walls_said_uncut(materials, description):
		return masonry
	return str(UNCUT_SAID_WALLS[str((materials as Dictionary)["walls"])])

static func wall_look(materials: Variant) -> String:
	if not materials is Dictionary:
		return ""
	if str(materials.get("walls", "")) == "hide":
		return tent_look(str(materials.get("evidence", "")))
	return str(LOOK_OF_WALLS.get(str(materials.get("walls", "")), ""))

static func tent_look(evidence: String) -> String:
	var said: String = evidence.to_lower()
	var at: int = said.find("walls hide")
	if at >= 0:
		said = said.substr(at + "walls hide".length())
	if said.find(";") >= 0:
		said = said.substr(0, said.find(";"))
	if said.contains("padded") or said.contains("upholster"):
		return ""
	for word: String in ["canvas", "cloth", "linen", "sailcloth"]:
		if said.contains(word):
			return CANVAS
	for word: String in ["leather", "skin", "hide", "fur", "pelt"]:
		if said.contains(word):
			return LEATHER
	return CANVAS

static func wall_tint(materials: Variant, culture: String) -> Color:
	if not materials is Dictionary:
		return Color.WHITE
	var tint: Color = KIND_TINTS.get(str(materials.get("walls", "")), Color.WHITE)
	var tone: String = str(materials.get("tone", ""))
	if TONE_TINTS.has(tone):
		tint *= TONE_TINTS[tone]
	elif tint == Color.WHITE:
		tint = CULTURE_TINTS.get(culture, Color.WHITE)
	return tint

const STONE_FLOORS: Array[String] = ["flagstones", "cobbles", "tiles", "marble"]
const STREET_WORDS: Array[String] = ["earth", "sand", "gravel", "cobbles", "broken"]
const STREET_COLOURS: Dictionary = {"earth": "7d705b", "sand": "9c957e", "gravel": "8e8a80"}
const STREET_ROADS: Dictionary = {"earth": "dirt", "sand": "gravel", "gravel": "gravel"}

static func street_floor(terrain: String, area: Variant, room: Variant, culture: String) -> String:
	if terrain != "CITY":
		return ""
	var own: Dictionary = room if room is Dictionary else {}
	var floor_said: String = str((own["materials"] as Dictionary).get("floor", "")) if own.get("materials") is Dictionary else ""
	if own.has("streets"):
		if str(own["streets"]) == "paved":
			return "cobbles" if floor_said == "cobbles" else ""
		return str(own["streets"])
	if floor_said in STREET_WORDS:
		return floor_said
	if floor_said in STONE_FLOORS:
		return ""
	var stated: String = str((area as Dictionary).get("streets", "")) if area is Dictionary else ""
	if stated.is_empty() and culture in TIMBER_CULTURES:
		return "earth"
	return "" if stated == "paved" else stated

const TIMBER_CULTURES: Array[String] = ["dunlending"]

static func street_patch(floor: String, stated: Dictionary) -> Dictionary:
	if floor.is_empty():
		return {}
	var result: Dictionary = {"street_floor": floor}
	if STREET_COLOURS.has(floor) and not stated.has("ground_color_own"):
		result["ground_color"] = STREET_COLOURS[floor]
	if STREET_ROADS.has(floor) and not stated.has("road_style_own"):
		result["road_style"] = STREET_ROADS[floor]
	return result
