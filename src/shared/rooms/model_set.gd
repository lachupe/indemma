class_name ModelSet
extends RefCounted

const REPLACED: Dictionary = {
	"fern": "m1121_bracken", "stump": "m1121_stump_cut", "log": "m1121_log_fallen", "log_small": "m1121_log_fallen",
	"mushrooms_tan": "m1121_mushrooms", "mushrooms_red": "m1121_mushrooms",
	"flower_yellow": "m1121_wildflowers", "flower_red": "m1121_wildflowers", "flower_purple": "m1121_wildflowers",
	"bush_flowering": "m1121_wild_rose",
}

const LIGHT_OF: Dictionary = {
	"trees_1119_broad_oak": "m1121l_tree_broadleaf", "trees_1119_beech": "m1121l_tree_broadleaf", "trees_1119_elm": "m1121l_tree_broadleaf",
	"m1121_ash": "m1121l_tree_broadleaf", "trees_1119_ancient_giant": "m1121l_tree_ancient_giant", "m1121_mirkwood_oak": "m1121l_tree_ancient_giant",
	"trees_1119_pine": "m1121l_tree_pine", "trees_1119_fir": "m1121l_tree_fir", "m1121_young_fir": "m1121l_tree_fir",
	"trees_1119_birch": "m1121l_tree_slender", "m1121_poplar": "m1121l_tree_slender", "trees_1119_willow": "m1121l_tree_willow",
	"trees_1119_holly": "m1121l_tree_round_dark", "m1121_yew": "m1121l_tree_round_dark", "trees_1119_mallorn": "m1121l_tree_mallorn",
	"m1121_dead_spreading": "m1121l_tree_dead_spreading", "m1121_dead_leaning": "m1121l_tree_dead_spreading",
	"m1121_dead_tall": "m1121l_tree_dead_tall", "m1121_dead_snag": "m1121l_tree_dead_tall", "m1121_young_broadleaf": "m1121l_tree_young",
	"m1121_thicket_dense": "m1121l_thicket", "m1121_thicket_open": "m1121l_thicket", "m1121_leaf_crown": "m1121l_leaf_crown",
	"m1121_wildflowers": "m1121l_flower_patch", "m1121_clover": "m1121l_flower_patch",
	"m1121_wild_rose": "m1121l_bush", "m1121_blackthorn": "m1121l_bush", "m1121_hawthorn": "m1121l_bush",
	"m1121_stump_cut": "m1121l_stump", "m1121_stump_splintered": "m1121l_stump", "m1121_log_fallen": "m1121l_log",
	"m1121_boulder": "m1121l_boulder", "m1121_rock_slab": "m1121l_boulder", "m1121_rock_angular": "m1121l_rock_angular",
	"m1121_scree": "m1121l_rock_angular", "m1121_stones": "m1121l_stones",
	"m1121_fence_split_rail": "m1121l_fence_split_rail", "m1121_fence_wattle": "m1121l_fence_wattle",
	"m1121_gate_field": "m1121l_gate_field", "m1121_gate_palisade": "m1121l_gate_palisade",
}

const KIT_KEY: String = "tree_kit"
const KIT_SETTING: String = "indemma/" + KIT_KEY
const KIT_CHOICES: Array[String] = ["light", "full"]
const KIT_WORDS_BEFORE: Dictionary[String, String] = {"classic": "light", "2k": "full", "high": "full"}

static func kit_word(value: Variant) -> String:
	var word: String = str(KIT_WORDS_BEFORE.get(str(value), value))
	return word if word in KIT_CHOICES else ""

static func light() -> bool:
	return kit_word(ProjectSettings.get_setting(KIT_SETTING, "")) == "light"

static func entry(piece: String) -> Dictionary:
	var name: String = REPLACED.get(piece, piece)
	if light() and LIGHT_OF.has(name) and NatureKit.imported_pieces().has(LIGHT_OF[name]):
		name = LIGHT_OF[name]
	return {} if name == piece else NatureKit.imported_pieces().get(name, {})

const LEAF_CROWN: String = "m1121_leaf_crown"

static func crown_source(piece: String) -> String:
	return LEAF_CROWN if piece in NatureKit.HEDGE_CROWNS and NatureKit.has(LEAF_CROWN) else piece

static func crown_width(piece: String) -> float:
	return NatureKit.width_of(piece) if crown_source(piece) != piece else 0.0
