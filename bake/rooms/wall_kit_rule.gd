class_name WallKitRule
extends RefCounted


const ROOT: String = "res://assets/wallkits/%s.glb"
const DESOLATION: String = "../props/meshy-desolation-models/"
const OWN_COLOUR := Color.WHITE

const TIMBER_GATE_LEAF: Dictionary = {"file": "timber/gate-leaf", "size": Vector3(1.43, 3.46, 0.2), "pair": true}
const IRON_GATE_LEAF: Dictionary = {"file": "mannish/gate-leaf-iron", "size": Vector3(1.32, 2.8, 0.12), "pair": true}
const MANNISH_LEAF: Dictionary = {"file": "mannish/door-leaf", "size": Vector3(2.62, 3.36, 0.25), "pair": false}
const MANNISH_LEAVES: Array = [{"has": ["irongate", "metalgate", "iron gate", "metal gate", "bars", "grate", "portcullis"],
	"file": IRON_GATE_LEAF["file"], "size": IRON_GATE_LEAF["size"], "pair": true}]
const NUMENOREAN_LEAF: Dictionary = {"file": "numenorean/door-leaf", "size": Vector3(1.1, 2.2, 0.31), "pair": true}
const DWARVEN_LEAVES: Array = [
	{"has": ["stone", "marble", "granite", "slab", "rock"]},
	{"has": ["door", "gate", "iron", "oak", "wood"], "file": "dwarven/door-leaf-iron", "size": Vector3(1.38, 2.69, 0.25), "pair": false},
]
const ORCISH_LEAF: Dictionary = {"file": "orcish/door-leaf", "size": Vector3(1.38, 2.69, 0.25), "pair": false}
const DEFILED_LEAVES: Array = [
	{"has": ["iron"], "file": "orcish/door-leaf", "size": Vector3(1.38, 2.69, 0.25), "pair": false},
	{"has": ["stone", "marble", "granite", "slab", "rock"]},
	{"has": ["door", "gate", "oak", "wood"], "file": "dwarven/door-leaf-iron", "size": Vector3(1.38, 2.69, 0.25), "pair": false},
]
const ORCISH_LEAVES: Array = [
	{"has": ["wood", "board", "plank", "oak"], "file": "dwarven/door-leaf-iron", "size": Vector3(1.38, 2.69, 0.25), "pair": false},
	{"has": ["rock", "stone", "slab"], "file": "dwarven/door-leaf", "size": Vector3(1.38, 2.69, 0.25), "pair": false},
]
const ORCISH_TINT := Color(0.64, 0.64, 0.66)
const ORCISH_PILLAR: Dictionary = {"foot": "orcish/pillar-foot", "shaft": "orcish/pillar-shaft", "head": "orcish/pillar-head"}
const ORCISH_FILES: Dictionary = {"wall": "orcish/wall", "wall_half": "orcish/wall-half", "wall_detail": "orcish/wall-shored",
	"gate": "orcish/gate"}
const ORCISH_VARIANTS: Dictionary = {"wall_detail": ["orcish/wall-eye", "orcish/wall-shored"]}
const DWARVEN_LEAF: Dictionary = {"file": "dwarven/door-leaf", "size": Vector3(1.38, 2.69, 0.25), "pair": false}
const ELVEN_LEAF: Dictionary = {"file": "elven/door-leaf", "size": Vector3(0.82, 3.6, 0.12), "pair": true}
const KITS: Dictionary = {
	"dwarven": {
		"dir": "dwarven", "base": "worked", "own_colour": true, "leaf": "stone",
		"files": {"wall": "dwarven/wall", "wall_half": "dwarven/wall-half", "wall_detail": "dwarven/wall",
			"corner": "dwarven/corner", "gate": "dwarven/gate", "pillar": "dwarven/pillar"},
		"variants": {"wall_detail": ["dwarven/wall-half-column", "dwarven/wall-niche", "dwarven/wall-band"]},
		"detail_share": 0.2, "pillar_parts": {"foot": "dwarven/pillar-foot", "shaft": "dwarven/pillar-shaft", "head": "dwarven/pillar-head"},
		"own_leaf": DWARVEN_LEAF, "named_leaves": DWARVEN_LEAVES, "course": {"wall": "dwarven/wall-course", "wall_half": "dwarven/wall-half-course"},
	},
	"numenorean": {
		"dir": "numenorean", "base": "worked", "own_colour": true, "leaf": "stone",
		"files": {"wall": "numenorean/wall", "wall_half": "numenorean/wall-half", "wall_detail": "numenorean/wall",
			"gate": "numenorean/gate", "corner": "numenorean/corner"},
		"kept": ["numenorean/wall-pilaster", "numenorean/wall-arch-blind"],
		"pillar_parts": {"foot": "numenorean/pillar-foot", "shaft": "numenorean/pillar-shaft", "head": "numenorean/pillar-head"},
		"own_leaf": NUMENOREAN_LEAF,
	},
	"dwarven_ruined": {
		"dir": "dwarven", "base": "worked", "own_colour": true, "leaf": "stone",
		"files": {"wall": "dwarven/wall", "wall_half": "dwarven/wall-half", "wall_detail": "dwarven/wall-ruined",
			"corner": "dwarven/corner", "gate": "dwarven/gate", "pillar": "dwarven/pillar"},
		"variants": {"wall_detail": ["dwarven/wall-ruined", "dwarven/wall-ruined-b"],
			"gate": ["dwarven/gate", "dwarven/gate-ruined"], "corner": ["dwarven/corner", "dwarven/corner", "dwarven/corner-broken"]},
		"pillar_parts": {"foot": "dwarven/pillar-foot", "shaft": "dwarven/pillar-shaft", "head": "dwarven/pillar-head"},
		"own_leaf": DWARVEN_LEAF, "named_leaves": DWARVEN_LEAVES, "course": {"wall": "dwarven/wall-course", "wall_half": "dwarven/wall-half-course"},
	},
	"dwarven_defiled": {
		"dir": "dwarven_defiled", "base": "worked", "own_colour": true, "leaf": "stone",
		"files": {"wall": "dwarven_defiled/wall", "wall_half": "dwarven_defiled/wall-half", "wall_detail": "dwarven_defiled/wall-frieze",
			"corner": "dwarven/corner", "gate": "dwarven/gate", "pillar": "dwarven/pillar"},
		"variants": {"wall_detail": ["dwarven_defiled/wall-frieze", "dwarven_defiled/wall-niche", "dwarven_defiled/wall-chains"],
			"gate": ["dwarven/gate", "dwarven_defiled/gate"], "pillar": ["dwarven/pillar", "dwarven_defiled/pillar"]},
		"own_leaf": DWARVEN_LEAF, "named_leaves": DEFILED_LEAVES, "outside": "dwarven", "course": {"wall": "dwarven/wall-course", "wall_half": "dwarven/wall-half-course"},
		"pillar_parts": {"foot": "dwarven/pillar-foot", "shaft": "dwarven/pillar-shaft", "head": "dwarven/pillar-head"},
		"pillar_parts_of": {"dwarven_defiled/pillar": {"foot": "dwarven_defiled/pillar-foot", "shaft": "dwarven_defiled/pillar-shaft", "head": "dwarven_defiled/pillar-head"}},
	},
	"orcish": {
		"dir": "orcish", "base": "natural", "own_colour": true, "leaf": "base",
		"files": ORCISH_FILES, "variants": ORCISH_VARIANTS, "pillar_parts": ORCISH_PILLAR, "course": {"wall": "orcish/wall-course", "wall_half": "orcish/wall-half-course"}, "bare_outside": true, "tint": ORCISH_TINT, "detail_share": 0.25, "own_leaf": ORCISH_LEAF, "named_leaves": ORCISH_LEAVES,
	},
	"orcish_hewn": {
		"dir": "orcish", "base": "worked", "own_colour": true, "leaf": "base",
		"files": ORCISH_FILES, "variants": ORCISH_VARIANTS, "pillar_parts": ORCISH_PILLAR, "course": {"wall": "orcish/wall-course", "wall_half": "orcish/wall-half-course"}, "bare_outside": true, "tint": ORCISH_TINT, "detail_share": 0.25, "own_leaf": ORCISH_LEAF, "named_leaves": ORCISH_LEAVES,
	},
	"mannish": {
		"dir": "mannish", "base": "worked", "own_colour": true, "leaf": "base",
		"files": {"wall": "mannish/wall", "wall_half": "mannish/wall-half", "wall_detail": "mannish/wall-buttress",
			"corner": "mannish/corner", "gate": "mannish/gate"},
		"course": {"wall": "mannish/wall-course", "wall_half": "mannish/wall-half-course"},
		"pillar_parts": {"foot": "mannish/pillar-foot", "shaft": "mannish/pillar-shaft", "head": "mannish/pillar-head"},
		"detail_share": 0.15, "variants": {"wall_detail": ["mannish/wall-buttress"]},
		"own_leaf": MANNISH_LEAF, "named_leaves": MANNISH_LEAVES,
	},
	"elven": {
		"dir": "elven", "base": "worked", "own_colour": true, "leaf": "none", "beside_roof": "elven_house",
		"files": {"wall": "elven/wall", "wall_half": "elven/wall-half", "wall_detail": "elven/wall", "corner": "elven/corner",
			"gate": "elven/gate-open", "gate_open": "elven/gate-open"},
		"kept": ["elven/gate"], "course": {"wall": "elven/wall-course", "wall_half": "elven/wall-half-course"},
		"pillar_parts": {"foot": "elven/pillar-foot", "shaft": "elven/pillar-shaft", "head": "elven/pillar-head"},
		"own_leaf": ELVEN_LEAF,
	},
	"elven_house": {
		"dir": "elven_house", "base": "worked", "own_colour": true, "leaf": "none",
		"files": {"wall": "elven_house/wall-plain", "wall_half": "elven_house/wall-half", "wall_detail": "elven_house/wall",
			"gate": "elven/gate-open", "gate_open": "elven/gate-open"},
		"own_leaf": ELVEN_LEAF, "pillar_parts": {"foot": "elven/pillar-foot", "shaft": "elven/pillar-shaft", "head": "elven/pillar-head"},
	},
	"elven_ruined": {
		"dir": "elven_ruined", "base": "worked", "own_colour": true, "leaf": "none", "beside_roof": "elven_house_ruined",
		"files": {"wall": "elven_ruined/wall", "wall_half": "elven/wall-half", "wall_detail": "elven_ruined/wall-b",
			"corner": "elven_ruined/corner", "gate": "elven_ruined/gate", "gate_open": "elven_ruined/gate"},
		"variants": {"wall_detail": ["elven_ruined/wall-b", "elven_ruined/wall-half-ruined"]},
		"kept": ["elven_ruined/pillar-stump"],
		"pillar_parts": {"foot": "elven/pillar-foot", "shaft": "elven/pillar-shaft", "head": "elven/pillar-head"},
		"own_leaf": ELVEN_LEAF,
	},
	"elven_house_ruined": {
		"dir": "elven_house_ruined", "base": "worked", "own_colour": true, "leaf": "none",
		"files": {"wall": "elven_house_ruined/wall-ruined", "wall_half": "elven_house/wall-half", "wall_detail": "elven_house_ruined/wall-window-empty",
			"gate": "elven/gate-open", "gate_open": "elven/gate-open"},
		"variants": {"wall_detail": ["elven_house_ruined/wall-window-empty"]},
		"own_leaf": ELVEN_LEAF, "pillar_parts": {"foot": "elven/pillar-foot", "shaft": "elven/pillar-shaft", "head": "elven/pillar-head"},
	},
	"numenorean_ruined": {
		"dir": "numenorean", "base": "worked", "own_colour": true, "leaf": "stone",
		"files": {"wall": DESOLATION + "Ruin_Wall_Numenorean_Run", "wall_half": "numenorean/wall-half", "wall_detail": "numenorean/wall-weathered",
			"gate": "numenorean/gate", "corner": "numenorean/corner"},
		"variants": {"wall_detail": ["numenorean/wall-weathered"]},
		"pillar_parts": {"foot": "numenorean/pillar-foot", "shaft": "numenorean/pillar-shaft", "head": "numenorean/pillar-head"},
		"own_leaf": NUMENOREAN_LEAF,
	},
	"mannish_ruined": {
		"dir": "mannish", "base": "worked", "own_colour": true, "leaf": "base",
		"files": {"wall": DESOLATION + "Ruin_Wall_Mannish_Run", "wall_half": "mannish/wall-half", "wall_detail": DESOLATION + "Ruin_Wall_Mannish_Run",
			"corner": "mannish/corner", "gate": DESOLATION + "Ruin_Doorway_Mannish"},
		"pillar_parts": {"foot": "mannish/pillar-foot", "shaft": "mannish/pillar-shaft", "head": "mannish/pillar-head"},
		"own_leaf": MANNISH_LEAF, "named_leaves": MANNISH_LEAVES,
	},
	"cut_rock": {
		"dir": "hewn", "base": "natural", "leaf": "base",
		"files": {"wall": "hewn/wall", "wall_half": "hewn/wall-half", "wall_detail": "hewn/wall"},
	},
	"dwarven_cut": {
		"dir": "hewn", "base": "natural", "leaf": "base",
		"files": {"wall": "hewn/wall", "wall_half": "hewn/wall-half", "wall_detail": "hewn/wall-band"},
		"variants": {"wall_detail": ["hewn/wall-band"]}, "detail_share": 0.3,
	},
}

const CULTURE_KITS: Dictionary = {"dwarven": "dwarven", "elven": "elven", "numenorean": "numenorean", "orcish": "orcish",
	"mannish": "mannish", "dunlending": "mannish"}
const MASONRY_KITS: Dictionary = {"orcish": {"worked": "orcish_hewn"}}
const HEWN_WALLS: Array[String] = ["hewn_rock"]
const UNCUT_WALLS: Array[String] = ["living_rock"]
const ROOFED_KITS: Dictionary = {"elven": "elven_house", "elven_ruined": "elven_house_ruined"}
const INDOOR_LOOKS: Dictionary = {"hobbit": "timber", "silvan": "timber", "trollish": "rough"}
const INDOOR_KIT: String = "mannish"
const STATE_KITS: Dictionary = {"defiled": {"dwarven": "dwarven_defiled"},
	"ruined": {"dwarven": "dwarven_ruined", "elven": "elven_ruined", "numenorean": "numenorean_ruined", "mannish": "mannish_ruined"},
	"abandoned": {"dwarven": "dwarven_ruined"}, "neglected": {"dwarven": "dwarven_ruined"}}


static func has(kit: String) -> bool:
	return KITS.has(kit)

static func base(kit: String) -> String:
	return str((KITS.get(kit, {}) as Dictionary).get("base", ""))

static func whole_file(file: String) -> bool:
	return file.begins_with(DESOLATION)

static func has_piece(kit: String, piece: String) -> bool:
	return ((KITS.get(kit, {}) as Dictionary).get("files", {}) as Dictionary).has(piece)

static func path_of(kit: String, piece: String) -> String:
	var file: String = str(((KITS.get(kit, {}) as Dictionary).get("files", {}) as Dictionary).get(piece, ""))
	return "" if file.is_empty() else ROOT % file

static func tint_of(kit: String) -> Color:
	var given: Variant = (KITS.get(kit, {}) as Dictionary).get("tint")
	return given if given is Color else OWN_COLOUR

static func outside_kit(kit: String) -> String:
	return str((KITS.get(kit, {}) as Dictionary).get("outside", kit))

static func bare_outside(kit: String) -> bool:
	return bool((KITS.get(kit, {}) as Dictionary).get("bare_outside", false))

const LOOK_PILLARS: Dictionary = {"timber": {"foot": "timber/post-foot", "shaft": "timber/post-shaft", "head": "timber/post-head"}}
const PILLAR_PARTS: Array[String] = ["foot", "shaft", "head"]

static func pillar_parts(kit: String, key: String = "") -> PackedStringArray:
	var row: Dictionary = KITS.get(kit, {})
	var varied: String = variant(kit, "pillar", key)
	if not varied.is_empty() and (row.get("pillar_parts_of", {}) as Dictionary).has(varied):
		return parts_from(row["pillar_parts_of"][varied])
	return parts_from(row.get("pillar_parts"))

static func look_pillar_parts(look: String) -> PackedStringArray:
	return parts_from(LOOK_PILLARS.get(look))

static func parts_from(entry: Variant) -> PackedStringArray:
	var found: PackedStringArray = []
	if entry is Dictionary:
		for part: String in PILLAR_PARTS:
			if str((entry as Dictionary).get(part, "")).is_empty():
				return PackedStringArray()
			found.append(ROOT % str(entry[part]))
	return found

static func course_of(kit: String, piece: String) -> String:
	var file: String = str(((KITS.get(kit, {}) as Dictionary).get("course", {}) as Dictionary).get(piece, ""))
	return "" if file.is_empty() else ROOT % file

static func own_colour(kit: String) -> bool:
	return bool((KITS.get(kit, {}) as Dictionary).get("own_colour", false))

static func hangs_leaf(kit: String) -> bool:
	return leaf_of(kit) != null or str((KITS.get(kit, {}) as Dictionary).get("leaf", "base")) != "none"

class Leaf extends RefCounted:
	var path: String = ""
	var size: Vector3 = Vector3.ZERO
	var pair: bool = false

const LOOK_LEAVES: Dictionary = {"timber": {"has": ["gate"], "plain": true, "leaf": TIMBER_GATE_LEAF}}

static func look_leaf(look: String, name: String) -> Leaf:
	var row: Dictionary = LOOK_LEAVES.get(look, {})
	var said: String = name.to_lower()
	for word: Variant in row.get("has", []):
		if said.contains(str(word)):
			return leaf_from(row.get("leaf"))
	if bool(row.get("plain", false)) and (said.is_empty() or not MapPresentation.material_door(said) or wooden_name(said)):
		return leaf_from(row.get("leaf"))
	return null

static func wooden_name(said: String) -> bool:
	return said.begins_with("wood") or said.begins_with("oak") or said.begins_with("pine")

static func leaf_from(entry: Variant) -> Leaf:
	if not entry is Dictionary:
		return null
	var given: Dictionary = entry
	var file: String = str(given.get("file", ""))
	var native: Variant = given.get("size")
	if file.is_empty() or not native is Vector3:
		return null
	var size: Vector3 = native
	if size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
		return null
	var leaf := Leaf.new()
	leaf.path = ROOT % file
	leaf.size = size
	leaf.pair = bool(given.get("pair", false))
	return leaf

static func leaf_of(kit: String, name: String = "") -> Leaf:
	var row: Dictionary = KITS.get(kit, {})
	var said: String = name.to_lower()
	if not said.is_empty():
		for entry: Variant in row.get("named_leaves", []):
			for word: Variant in (entry as Dictionary).get("has", []):
				if said.contains(str(word)):
					var named: Leaf = leaf_from(entry)
					return named if named != null else leaf_from(row.get("own_leaf"))
	return leaf_from(row.get("own_leaf"))

const PLAIN: String = "wall"
const VARIED_SHARE: float = 0.35

static func variants_of(kit: String, piece: String) -> Array:
	return ((KITS.get(kit, {}) as Dictionary).get("variants", {}) as Dictionary).get(piece, [])

static func variant(kit: String, piece: String, key: String) -> String:
	var files: Array = variants_of(kit, piece)
	if files.is_empty() or key.is_empty():
		return ""
	if piece != "wall_detail":
		return str(files[mixed(key) % files.size()])
	var share: float = float((KITS.get(kit, {}) as Dictionary).get("detail_share", VARIED_SHARE))
	if float(mixed(key + ":share") % 1000) >= 1000.0 * share / VARIED_SHARE:
		return PLAIN
	var cut: int = key.rfind(":")
	var along: int = floori(float(key.substr(cut + 1)) / 4.0) if cut >= 0 else 0
	return str(files[posmod(mixed(key.left(maxi(cut, 0))) + along, files.size())])

static func mixed(text: String) -> int:
	var stirred: int = (text.hash() * 2654435761) & 0xffffffff
	return (stirred ^ (stirred >> 15)) & 0x7fffffff

static func stone_leaf(kit: String) -> bool:
	return str((KITS.get(kit, {}) as Dictionary).get("leaf", "base")) == "stone"

static func roofed(terrain: String, patch: Dictionary) -> bool:
	if patch.has("look_sky"):
		return str(patch["look_sky"]) != "open"
	if patch.has("sky"):
		return str(patch["sky"]) != "open"
	return SkyRule.terrain_sky(terrain) != SkyRule.OPEN or bool(patch.get("building", false))

static func under_roof(kit: String) -> String:
	return str(ROOFED_KITS.get(kit, kit))

static func built_of(culture: String, roofed: bool, stated: String = "") -> Array[String]:
	if stated == "dungeon":
		return ["", ""]
	if INDOOR_LOOKS.has(culture):
		return ["", str(INDOOR_LOOKS[culture])]
	return [under_roof(INDOOR_KIT) if roofed else INDOOR_KIT, ""]

static func kit_for(culture: String, state: String, masonry: String, is_roofed: bool, look: String = "", walls: String = "") -> String:
	var kit: String = str(CULTURE_KITS.get(culture, ""))
	if kit.is_empty() or not look.is_empty():
		return ""
	if base(kit) != masonry:
		kit = str((MASONRY_KITS.get(kit, {}) as Dictionary).get(masonry, "")) if walls in HEWN_WALLS else ""
		if kit.is_empty():
			return ""
	elif base(kit) == "natural" and walls in UNCUT_WALLS:
		return ""
	kit = str((STATE_KITS.get(state, {}) as Dictionary).get(kit, kit))
	return under_roof(kit) if is_roofed else kit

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

static func face_kit(own: String, across_roofed: bool) -> String:
	var instead: String = str((KITS.get(own, {}) as Dictionary).get("beside_roof", ""))
	return instead if across_roofed and not instead.is_empty() else own

static func side_kit(a: String, a_roofed: bool, b: String, b_roofed: bool) -> String:
	var first: String = face_kit(a, b_roofed)
	var second: String = face_kit(b, a_roofed)
	if first.is_empty() or second.is_empty():
		return first + second
	return first if first < second else second
