class_name NatureKit
extends RefCounted
const LapSpy_nature_kit = preload("res://tools/lap_spy.gd")

const ROOT: String = "res://assets/nature/%s/%s.glb"
const RUSTIC: String = "res://assets/props/meshy-rustic/Rustic_Bush_%s.glb"

const PIECES: Dictionary = {
	"tree_broadleaf": {"pack": "naturekit", "file": "tree_oak", "width": 0.74, "height": 1.23},
	"tree_broadleaf_b": {"pack": "naturekit", "file": "tree_default", "width": 0.76, "height": 1.71},
	"tree_broadleaf_c": {"pack": "naturekit", "file": "tree_detailed", "width": 0.85, "height": 1.33},
	"tree_broadleaf_d": {"pack": "naturekit", "file": "tree_fat", "width": 0.76, "height": 1.15},
	"tree_pale": {"pack": "naturekit", "file": "tree_thin_fall", "width": 0.68, "height": 1.49},
	"tree_pale_b": {"pack": "naturekit", "file": "tree_default_fall", "width": 0.76, "height": 1.71},
	"tree_pale_c": {"pack": "naturekit", "file": "tree_simple_fall", "width": 0.41, "height": 1.52},
	"tree_pale_d": {"pack": "naturekit", "file": "tree_oak_fall", "width": 0.74, "height": 1.23},
	"tree_conifer": {"pack": "naturekit", "file": "tree_pineDefaultA", "width": 0.53, "height": 1.55},
	"tree_conifer_b": {"pack": "naturekit", "file": "tree_pineRoundA", "width": 0.71, "height": 1.37},
	"tree_conifer_c": {"pack": "naturekit", "file": "tree_pineTallA", "width": 0.39, "height": 1.53},
	"tree_conifer_d": {"pack": "naturekit", "file": "tree_pineDefaultB", "width": 0.53, "height": 1.55},
	"tree_ancient": {"pack": "naturekit", "file": "tree_oak_dark", "width": 0.74, "height": 1.23},
	"tree_ancient_b": {"pack": "naturekit", "file": "tree_detailed_dark", "width": 0.85, "height": 1.33},
	"tree_ancient_c": {"pack": "naturekit", "file": "tree_default_dark", "width": 0.76, "height": 1.71},
	"tree_ancient_d": {"pack": "naturekit", "file": "tree_pineRoundC", "width": 0.55, "height": 1.25},
	"tree_mirk": {"pack": "naturekit", "file": "tree_pineTallB", "width": 0.39, "height": 1.93},
	"tree_mirk_b": {"pack": "naturekit", "file": "tree_pineTallC", "width": 0.55, "height": 1.67},
	"tree_mirk_c": {"pack": "naturekit", "file": "tree_simple_dark", "width": 0.41, "height": 1.52},
	"tree_mirk_d": {"pack": "naturekit", "file": "tree_thin_dark", "width": 0.68, "height": 1.49},
	"plant": {"path": RUSTIC % "A", "width": 0.160, "depth": 0.107, "height": 0.0704},
	"bush": {"path": RUSTIC % "B", "width": 0.132, "depth": 0.116, "height": 0.0689},
	"bush_small": {"path": RUSTIC % "D", "width": 0.162, "depth": 0.097, "height": 0.0737},
	"bush_large": {"path": RUSTIC % "Wide", "width": 0.175, "depth": 0.170, "height": 0.0694},
	"bush_triangle": {"path": RUSTIC % "E", "width": 0.162, "depth": 0.103, "height": 0.0694},
	"bush_c": {"path": RUSTIC % "C", "width": 0.162, "depth": 0.107, "height": 0.0724},
	"bush_f": {"path": RUSTIC % "F", "width": 0.161, "depth": 0.105, "height": 0.0730},
	"bush_double": {"path": RUSTIC % "Double", "width": 0.266, "depth": 0.171, "height": 0.0694},
	"bush_dry": {"path": RUSTIC % "C", "reduced": true, "albedo": "d8c79a", "width": 0.162, "depth": 0.107, "height": 0.0724},
	"bush_dry_b": {"path": RUSTIC % "F", "reduced": true, "albedo": "cdb98f", "width": 0.161, "depth": 0.105, "height": 0.0730},
	"bush_thorn": {"path": RUSTIC % "E", "reduced": true, "albedo": "a89a7c", "width": 0.162, "depth": 0.103, "height": 0.0694},
	"hedge_leaf_a": {"path": RUSTIC % "A", "reduced": true, "width": 0.160, "depth": 0.107, "height": 0.0704},
	"hedge_leaf_b": {"path": RUSTIC % "B", "reduced": true, "width": 0.132, "depth": 0.116, "height": 0.0689},
	"hedge_leaf_c": {"path": RUSTIC % "C", "reduced": true, "width": 0.162, "depth": 0.107, "height": 0.0724},
	"hedge_leaf_d": {"path": RUSTIC % "D", "reduced": true, "width": 0.162, "depth": 0.097, "height": 0.0737},
	"hedge_leaf_e": {"path": RUSTIC % "E", "reduced": true, "width": 0.162, "depth": 0.103, "height": 0.0694},
	"hedge_leaf_f": {"path": RUSTIC % "F", "reduced": true, "width": 0.161, "depth": 0.105, "height": 0.0730},
	"hedge_leaf_wide": {"path": RUSTIC % "Wide", "reduced": true, "width": 0.175, "depth": 0.170, "height": 0.0694},
	"hedge_leaf_double": {"path": RUSTIC % "Double", "reduced": true, "width": 0.266, "depth": 0.171, "height": 0.0694},
	"tree_young": {"pack": "naturekit", "file": "tree_simple", "width": 0.41, "height": 1.52},
	"tree_slender": {"pack": "naturekit", "file": "tree_thin", "width": 0.68, "height": 1.49},
	"fir_small": {"pack": "naturekit", "file": "tree_pineSmallA", "width": 0.50, "height": 0.97},
	"fir_round": {"pack": "naturekit", "file": "tree_pineRoundE", "width": 0.53, "height": 1.26},
	"fence": {"pack": "forest", "file": "fence", "width": 1.10, "height": 0.40},
	"campfire": {"pack": "survival", "file": "campfire-pit", "width": 0.28, "height": 0.11},
	"tent": {"pack": "survival", "file": "tent", "width": 0.56, "height": 0.49},
	"crate": {"pack": "survival", "file": "box", "width": 0.25, "height": 0.25},
	"pot": {"pack": "dungeon", "file": "pot", "width": 0.60, "height": 0.43},
	"banner": {"pack": "dungeon", "file": "banner", "width": 0.60, "height": 0.65},
	"flag": {"pack": "forest", "file": "flag", "width": 0.43, "height": 0.75},
	"target": {"pack": "forest", "file": "target", "width": 0.55, "height": 0.58},
	"mound": {"pack": "castle", "file": "ground-hills", "width": 1.00, "height": 0.29},
	"head_stone_a": {"path": "res://assets/emaceart/models/EA03_Environment_Rock_Head_01a.fbx", "pack": "emaceart",
		"file": "EA03_Environment_Rock_Head_01a", "width": 0.61, "height": 0.49, "centre": true, "rock": true},
	"head_stone_b": {"path": "res://assets/emaceart/models/EA03_Environment_Rock_Head_01b.fbx", "pack": "emaceart",
		"file": "EA03_Environment_Rock_Head_01b", "width": 0.95, "height": 0.55, "centre": true, "rock": true},
	"head_stone_c": {"path": "res://assets/emaceart/models/EA03_Environment_Rock_Head_01c.fbx", "pack": "emaceart",
		"file": "EA03_Environment_Rock_Head_01c", "width": 1.48, "height": 0.54, "centre": true, "rock": true},
	"cathead_a": {"path": "res://assets/emaceart/models/EA03_Environment_Rock_CatHead_01a.fbx", "pack": "emaceart",
		"file": "EA03_Environment_Rock_CatHead_01a", "width": 4.70, "height": 0.67, "centre": true, "rock": true},
	"cathead_b": {"path": "res://assets/emaceart/models/EA03_Environment_Rock_CatHead_01b.fbx", "pack": "emaceart",
		"file": "EA03_Environment_Rock_CatHead_01b", "width": 7.09, "height": 1.65, "centre": true, "rock": true},
	"rock_slice": {"path": "res://assets/emaceart/models/EA03_Env_Rock_Slice_01a.fbx", "pack": "emaceart",
		"file": "EA03_Env_Rock_Slice_01a", "width": 3.71, "height": 6.01, "centre": true, "rock": true},
	"rock_shelf": {"path": "res://assets/emaceart/models/EA03_EnvRock_01a.fbx", "pack": "emaceart",
		"file": "EA03_EnvRock_01a", "width": 6.55, "height": 0.61, "centre": true, "rock": true},
	"rock_ledge": {"path": "res://assets/emaceart/models/EA03_Environment_Rock_Flat_04c.fbx", "pack": "emaceart",
		"file": "EA03_Environment_Rock_Flat_04c", "width": 19.63, "height": 6.22, "centre": true, "rock": true},
	"round_window": {"path": "res://assets/props/quaternius-village/Round_Window.glb", "pack": "quaternius-village",
		"file": "Round_Window", "width": 0.38, "height": 0.38},
	"table": {"pack": "dungeon", "file": "table", "width": 0.88, "height": 0.3146},
	"chair": {"pack": "dungeon", "file": "chair", "width": 0.38, "height": 0.48},
	"bedroll": {"pack": "survival", "file": "bedroll", "width": 0.61, "height": 0.13, "base": -0.05},
	"column": {"pack": "dungeon", "file": "column", "width": 0.50, "height": 1.10},
	"spear": {"pack": "dungeon", "file": "weapon-spear", "width": 0.15, "height": 0.60},
	"sword": {"pack": "dungeon", "file": "weapon-sword", "width": 0.23, "height": 0.45, "base": -0.10},
	"pennant": {"pack": "castle", "file": "flag-pennant", "width": 0.57, "height": 0.87},
	"signpost": {"pack": "survival", "file": "signpost", "width": 0.21, "height": 0.46},
	"workbench": {"pack": "survival", "file": "workbench", "width": 0.33, "height": 0.29},
	"anvil": {"pack": "survival", "file": "workbench-anvil", "width": 0.32, "height": 0.3358},
	"hammer": {"pack": "survival", "file": "tool-hammer", "width": 0.09, "height": 0.15},
	"planks": {"pack": "survival", "file": "resource-planks", "width": 0.63, "height": 0.09},
	"bucket": {"pack": "survival", "file": "bucket", "width": 0.14, "height": 0.19},
	"corn": {"pack": "naturekit", "file": "crops_cornStageC", "width": 0.30, "height": 1.25, "base": -0.05},
	"coffin": {"pack": "graveyard", "file": "coffin", "width": 0.84, "height": 0.33},
	"hay_bale": {"pack": "graveyard", "file": "hay-bale", "width": 0.61, "height": 0.35, "base": 0.01},
	"bench": {"pack": "graveyard", "file": "bench", "width": 0.81, "height": 0.53},
	"altar_stone": {"pack": "graveyard", "file": "altar-stone", "width": 1.04, "height": 0.49},
	"candles": {"pack": "graveyard", "file": "candle-multiple", "width": 0.27, "height": 0.20},
	"lamp_post": {"pack": "graveyard", "file": "lightpost-single", "width": 0.47, "height": 1.27},
	"lamp_post_elven": {"path": "res://assets/props/meshy-elven/Elven_Street_Lamp.glb", "width": 0.60, "height": 1.90, "base": -0.95, "painted_light": false},
	"boulder_tripo": {"path": "res://assets/props/tripo/Boulder_Tripo.glb", "width": 1.33, "height": 1.10},
	"headstone_tripo": {"path": "res://assets/props/tripo/Headstone_Tripo.glb", "width": 0.57, "height": 0.90},
	"crate_tripo": {"path": "res://assets/props/tripo/Crate_Tripo.glb", "width": 1.22, "height": 0.70},
	"brazier": {"pack": "graveyard", "file": "fire-basket", "width": 0.42, "height": 0.17},
	"urn": {"pack": "graveyard", "file": "urn-round", "width": 0.26, "height": 0.38},
	"horse_still": {"path": "res://assets/creatures/quaternius/animals/Horse.gltf", "pack": "quaternius-animals",
		"width": 5.68, "height": 4.82, "base": -0.01},
	"fountain_basin": {"pack": "fantasytown", "file": "fountain-round-detail", "width": 2.00, "height": 0.48},
	"waterwheel": {"pack": "fantasytown", "file": "watermill", "width": 1.80, "height": 1.80, "base": -0.90},
	"windmill_sails": {"pack": "fantasytown", "file": "windmill", "width": 3.11, "height": 3.11, "base": -1.56},
	"ladder": {"pack": "forest", "file": "ladder", "width": 0.51, "height": 1.00},
	"portcullis": {"pack": "castle", "file": "metal-gate", "width": 0.70, "height": 0.73},
	"tower_round": {"pack": "castle", "file": "tower-base", "width": 1.00, "height": 1.31},
	"tower_battlements": {"pack": "castle", "file": "tower-top", "width": 1.00, "height": 0.13},
	"tower_door": {"pack": "castle", "file": "door", "width": 0.36, "height": 0.61},
	"dark_tower_foot": {"pack": "castle", "file": "tower-hexagon-mid", "width": 0.95, "depth": 0.82, "height": 0.46},
	"dark_tower_shaft": {"pack": "castle", "file": "tower-hexagon-base", "width": 0.90, "depth": 0.78, "height": 1.31},
	"dark_tower_top": {"pack": "castle", "file": "tower-hexagon-top", "width": 0.86, "depth": 0.75, "height": 0.13},
	"dark_tower_roof": {"pack": "castle", "file": "tower-hexagon-roof", "width": 0.98, "depth": 0.85, "height": 0.83},
	"hut_wall": {"pack": "fantasytown", "file": "wall-wood", "width": 1.00, "height": 1.00},
	"hut_door": {"pack": "fantasytown", "file": "wall-wood-door", "width": 1.00, "height": 1.00},
	"hut_roof": {"pack": "fantasytown", "file": "roof-high-point", "width": 1.10, "depth": 1.10, "height": 1.00},
	"cave_overhang": {"path": "res://assets/house_parts/rock/overhang.glb",
		"width": 4.00, "depth": 2.05, "height": 0.80},
	"grindstone": {"pack": "survival", "file": "workbench-grind", "width": 0.33, "height": 0.28},
	"palisade": {"pack": "survival", "file": "fence-fortified", "width": 0.50, "height": 0.52},
	"barrel_wood": {"pack": "dungeon", "file": "barrel", "width": 0.52, "height": 0.48},
	"roof_gable": {"pack": "fantasytown", "file": "roof-gable", "width": 1.100, "depth": 1.071, "height": 0.571},
	"roof_hip": {"pack": "fantasytown", "file": "roof-gable-end", "width": 1.085, "depth": 1.071, "height": 0.571},
	"roof_pyramid": {"pack": "fantasytown", "file": "roof-point", "width": 1.100, "depth": 1.100, "height": 0.500},
	"arch": {"path": "res://assets/house_parts/dwarven/gate-cave-rock.glb", "rock_grain": true, "width": 4.00, "height": 4.05},
}

const FOREST_TREES: Array[String] = [
	"tree_broadleaf", "tree_pale", "tree_conifer", "tree_ancient",
]

const TREES: Dictionary = {
	"tree_broadleaf": ["tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_c", "tree_broadleaf_d"],
	"tree_pale": ["tree_pale", "tree_pale_b", "tree_pale_c", "tree_pale_d"],
	"tree_conifer": ["tree_conifer", "tree_conifer_b", "tree_conifer_c", "tree_conifer_d"],
	"tree_ancient": ["tree_ancient", "tree_ancient_b", "tree_ancient_c", "tree_ancient_d"],
	"tree_mirk": ["tree_mirk", "tree_mirk_b", "tree_ancient_c", "tree_mirk_c", "tree_ancient", "tree_mirk_d"],
}

const SHORT_REED: String = "tevy_sedge_tuft"
const TALL_REED: String = "tevy_cattail_clump_sparse"
const ORDINARY_REEDS: Array[String] = [SHORT_REED, TALL_REED]

const UNDERGROWTH: Dictionary = {
	"shrubs": ["plant", "bush", "bush_large", "bush_small", "bush_c", "bush_f"],
	"flowering": ["bush_flowering", "plant", "bush_flowering", "bush"],
	"brush": ["bush_dry", "bush_thorn", "plant", "bush_dry_b", "bush_small", "bush", "bush_large", "bush_c", "bush_f",
		"bush_double"],
	"ferns": ["fern", "reed"],
	"reeds": ORDINARY_REEDS,
	"tufts": ["grass", "grass_large", "grass_leafs"],
	"stones": ["rock_small", "rock", "rock_flat", "grey_stone", "cobble_a", "rock_small_a", "pebble_f", "stones"],
}

const BRUSH_LOOKS: Dictionary = {
	"thorny": ["bush_thorn", "bush_dry", "bush_small", "bush_dry_b", "plant", "bush_f"],
	"dry": ["bush_dry", "bush_dry_b", "bush_thorn", "bush_small", "plant"],
	"green": ["bush", "bush_large", "bush_c", "bush_f", "bush_double", "plant", "bush_small"],
	"mixed": ["bush", "bush_small", "bush_dry", "bush_c", "bush_large", "bush_thorn", "plant"],
}

const BANK_ROCKS: Array[String] = [
	"boulder", "rock", "rock_c", "rock_f", "rock_flat", "rock_tall", "outcrop", "outcrop_b",
	"grey_boulder", "cobble_b", "grey_slab", "cobble_c", "rocks_large", "boulder_round_a", "boulder_round_b",
	"head_stone_b", "head_stone_c",
]
const HEDGE_PLANTS: Array[String] = ["hedge_leaf_a", "hedge_leaf_wide", "hedge_leaf_b", "hedge_leaf_d"]
const FOOT_STONES: Array[String] = ["rock_small", "rock_small_a", "rock_small_c", "rock_small_flat", "grey_stone",
	"cobble_a", "pebble_b", "pebble_h", "head_stone_a"]

const ROCK_POOLS: Dictionary = {
	"crags": ["outcrop", "outcrop_b", "outcrop_c", "outcrop_d", "outcrop_f", "grey_crag", "rock_slice", "rock_ledge"],
	"tors": ["outcrop_b", "outcrop_c", "outcrop_g", "grey_crag", "head_stone_c"],
	"boulders": ["boulder", "rock", "rock_c", "rock_f", "grey_boulder", "cobble_b", "cobble_c", "rocks_large",
		"boulder_round_a", "boulder_round_b", "boulder_round_c", "head_stone_b", "cathead_b"],
	"stones": ["rock_small", "rock_small_a", "rock_small_c", "rock_flat", "grey_stone", "cobble_a", "stones",
		"pebble_f", "pebble_g", "pebble_j", "head_stone_a"],
	"forest": ["rock_small", "rock", "slab_grass", "stones", "rock_small_a", "cobble_a"],
	"water": ["pebble_a", "pebble_b", "pebble_c", "pebble_d", "pebble_e", "pebble_h",
		"cobble_a", "rock_small_c", "grey_stone"],
	"water_big": ["rock", "cobble_b", "cobble_c", "boulder_round_a", "boulder_round_b", "boulder_round_c", "grey_boulder",
		"head_stone_b"],
	"scree": ["scree", "rock_flat", "grey_slab", "slab", "rock_small_flat", "cathead_a", "rock_shelf"],
}

const ROCK_TONES: Dictionary = {
	"warm": Color(0.87, 0.81, 0.73),
	"neutral": Color(0.82, 0.81, 0.79),
	"cool": Color(0.74, 0.78, 0.84),
	"dark": Color(0.68, 0.67, 0.64),
	"wet": Color(0.61, 0.62, 0.66),
	"cliff": Color(1.56, 1.53, 1.46),
}
const ROCK_TONE_WEIGHTS: Dictionary = {
	"MOUNTAINS": {"cool": 3, "neutral": 3, "dark": 2, "warm": 1},
	"HILLS": {"neutral": 3, "warm": 3, "cool": 1, "dark": 1},
	"FIELD": {"warm": 4, "neutral": 2, "dark": 1},
	"ROAD": {"warm": 3, "neutral": 3, "dark": 1},
	"BRUSH": {"warm": 4, "neutral": 2, "cool": 1},
	"FOREST": {"dark": 3, "warm": 2, "neutral": 1},
	"SHALLOW": {"wet": 4, "dark": 2},
	"RAPIDS": {"wet": 4, "dark": 2},
	"WATER": {"wet": 4, "dark": 2},
}
const ROCK_TONE_DEFAULT: Dictionary = {"neutral": 2, "warm": 1, "cool": 1, "dark": 1}

static func is_rock(piece: String, light: bool = GraphicsWords.light()) -> bool:
	LapSpy_nature_kit.lap("nature_kit:212")
	if bool(entry_of(piece, light).get("rock", false)):
		LapSpy_nature_kit.lap("nature_kit:213")
		return true
	LapSpy_nature_kit.lap("nature_kit:214")
	return piece.begins_with("rock") or piece.begins_with("outcrop") or piece.begins_with("grey_") \
		or piece.begins_with("pebble") or piece.begins_with("cobble") or piece.begins_with("boulder") \
		or piece in ["scree", "stones", "slab", "slab_grass", "menhir"]

const PLANT_NAMES: Array[String] = ["bush", "brush", "fern", "flower", "grass", "hedge_", "mushrooms_", "plant", "reed", "scrub_", "shrubs", "tufts"]

static func is_plant(piece: String, light: bool = GraphicsWords.light()) -> bool:
	LapSpy_nature_kit.lap("nature_kit:221")
	if bool(entry_of(piece, light).get("plant", false)):
		LapSpy_nature_kit.lap("nature_kit:222")
		return true
	LapSpy_nature_kit.lap("nature_kit:223")
	for name: String in PLANT_NAMES:
		LapSpy_nature_kit.lap("nature_kit:224")
		if piece.begins_with(name):
			LapSpy_nature_kit.lap("nature_kit:225")
			return true
	LapSpy_nature_kit.lap("nature_kit:226")
	return false

static func pool(name: String) -> Array[String]:
	LapSpy_nature_kit.lap("nature_kit:229")
	var listed: Array[String] = []
	LapSpy_nature_kit.lap("nature_kit:230")
	listed.assign(ROCK_POOLS.get(name, []))
	LapSpy_nature_kit.lap("nature_kit:231")
	return present(listed)

class Presence:
	var mutex := Mutex.new()
	var by_key: Dictionary[int, Array] = {}

static var _present := Presence.new()

static func present(pieces: Array[String]) -> Array[String]:
	LapSpy_nature_kit.lap("nature_kit:240")
	var key: int = pieces.hash()
	LapSpy_nature_kit.lap("nature_kit:241")
	_present.mutex.lock()
	LapSpy_nature_kit.lap("nature_kit:242")
	var cached: Variant = _present.by_key.get(key)
	LapSpy_nature_kit.lap("nature_kit:243")
	_present.mutex.unlock()
	LapSpy_nature_kit.lap("nature_kit:244")
	if cached is Array:
		LapSpy_nature_kit.lap("nature_kit:245")
		return cached
	LapSpy_nature_kit.lap("nature_kit:246")
	var found: Array[String] = []
	LapSpy_nature_kit.lap("nature_kit:247")
	for piece: String in pieces:
		LapSpy_nature_kit.lap("nature_kit:248")
		var path: String = path_of(piece)
		LapSpy_nature_kit.lap("nature_kit:249")
		if not path.is_empty() and ResourceLoader.exists(path):
			LapSpy_nature_kit.lap("nature_kit:250")
			found.append(piece)
	LapSpy_nature_kit.lap("nature_kit:251")
	found.make_read_only()
	LapSpy_nature_kit.lap("nature_kit:252")
	_present.mutex.lock()
	LapSpy_nature_kit.lap("nature_kit:253")
	var kept: Array[String] = _present.by_key.get_or_add(key, found)
	LapSpy_nature_kit.lap("nature_kit:254")
	_present.mutex.unlock()
	LapSpy_nature_kit.lap("nature_kit:255")
	return kept

static func pick(name: String, rng: RandomNumberGenerator, count: int) -> Array[String]:
	LapSpy_nature_kit.lap("nature_kit:258")
	var present: Array[String] = pool(name).duplicate()
	LapSpy_nature_kit.lap("nature_kit:259")
	var chosen: Array[String] = []
	LapSpy_nature_kit.lap("nature_kit:260")
	while chosen.size() < count and not present.is_empty():
		LapSpy_nature_kit.lap("nature_kit:261")
		chosen.append(present.pop_at(0 if chosen.is_empty() else rng.randi() % present.size()))
	LapSpy_nature_kit.lap("nature_kit:262")
	return chosen

static func draw_tone(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	LapSpy_nature_kit.lap("nature_kit:265")
	var total: float = 0.0
	LapSpy_nature_kit.lap("nature_kit:266")
	for weight: Variant in weights.values():
		LapSpy_nature_kit.lap("nature_kit:267")
		total += float(weight)
	LapSpy_nature_kit.lap("nature_kit:268")
	var roll: float = rng.randf() * total
	LapSpy_nature_kit.lap("nature_kit:269")
	for tone: String in weights:
		LapSpy_nature_kit.lap("nature_kit:270")
		roll -= float(weights[tone])
		LapSpy_nature_kit.lap("nature_kit:271")
		if roll < 0.0:
			LapSpy_nature_kit.lap("nature_kit:272")
			return tone
	LapSpy_nature_kit.lap("nature_kit:273")
	return str(weights.keys()[0])
const FOOT_TUFTS: Array[String] = ["grass", "grass_large", "grass_leafs", "fern"]
const HEDGE_SCRUB: Array[String] = ["scrub_low", "scrub_bramble", "scrub_mixed", "scrub_thorn"]
const HEDGE_BODY: Array[String] = ["hedge_oak", "hedge_round", "hedge_young", "hedge_bramble", "hedge_mixed"]
const HEDGE_TALL: Array[String] = ["tall_round", "tall_mixed", "tall_oak"]
const HEDGE_WOOD: Array[String] = ["wood_fir", "hedge_oak", "wood_mixed", "hedge_round", "wood_dark", "hedge_young"]
const HEDGE_LEAFY: Array[String] = ["hedge_leaf_d", "hedge_leaf_b", "hedge_leaf_wide", "hedge_leaf_a"]
const HEDGE_CROWNS: Array[String] = ["tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_d", "tree_young", "tree_slender",
	"fir_round", "tree_conifer_b"]
const HEDGE_MASSES: Dictionary = {
	"scrub_low": [
		["hedge_leaf_b", Vector3(-0.14, 0.0, 0.01), Vector3(1.0, 1.5, 1.0), Vector3(0.0, 1.45, 0.0), 0.9],
		["hedge_leaf_b", Vector3(-0.05, 0.0, -0.02), Vector3(1.05, 1.75, 1.0), Vector3(0.0, 1.8, 0.0), 0.96],
		["hedge_leaf_b", Vector3(0.05, 0.0, 0.02), Vector3(1.0, 1.65, 1.05), Vector3(0.0, 4.5, 0.0), 0.93],
		["hedge_leaf_b", Vector3(0.14, 0.0, -0.01), Vector3(0.95, 1.4, 1.0), Vector3(0.0, 1.6, 0.0), 0.88],
	],
	"scrub_bramble": [
		["bush_dry", Vector3(-0.14, 0.0, 0.01), Vector3(1.0, 1.5, 1.0), Vector3(0.0, 1.45, 0.0), 0.9],
		["bush_dry", Vector3(-0.05, 0.0, -0.02), Vector3(1.05, 1.75, 1.0), Vector3(0.0, 1.8, 0.0), 0.96],
		["bush_dry", Vector3(0.05, 0.0, 0.02), Vector3(1.0, 1.65, 1.05), Vector3(0.0, 4.5, 0.0), 0.93],
		["bush_dry", Vector3(0.14, 0.0, -0.01), Vector3(0.95, 1.4, 1.0), Vector3(0.0, 1.6, 0.0), 0.88],
	],
	"scrub_mixed": [
		["hedge_leaf_d", Vector3(-0.14, 0.0, 0.01), Vector3(1.0, 1.5, 1.0), Vector3(0.0, 1.45, 0.0), 0.9],
		["hedge_leaf_d", Vector3(-0.05, 0.0, -0.02), Vector3(1.05, 1.75, 1.0), Vector3(0.0, 1.8, 0.0), 0.96],
		["hedge_leaf_d", Vector3(0.05, 0.0, 0.02), Vector3(1.0, 1.65, 1.05), Vector3(0.0, 4.5, 0.0), 0.93],
		["hedge_leaf_d", Vector3(0.14, 0.0, -0.01), Vector3(0.95, 1.4, 1.0), Vector3(0.0, 1.6, 0.0), 0.88],
	],
	"scrub_thorn": [
		["bush_thorn", Vector3(-0.14, 0.0, 0.01), Vector3(1.0, 1.5, 1.0), Vector3(0.0, 1.45, 0.0), 0.9],
		["bush_thorn", Vector3(-0.05, 0.0, -0.02), Vector3(1.05, 1.75, 1.0), Vector3(0.0, 1.8, 0.0), 0.96],
		["bush_thorn", Vector3(0.05, 0.0, 0.02), Vector3(1.0, 1.65, 1.05), Vector3(0.0, 4.5, 0.0), 0.93],
		["bush_thorn", Vector3(0.14, 0.0, -0.01), Vector3(0.95, 1.4, 1.0), Vector3(0.0, 1.6, 0.0), 0.88],
	],
	"hedge_oak": [
		["hedge_leaf_a", Vector3(-0.08, 0.0, 0.01), Vector3(1.0, 1.35, 1.0), Vector3(0.0, 1.4, 0.0), 0.9],
		["hedge_leaf_a", Vector3(0.08, 0.0, -0.01), Vector3(1.0, 1.3, 1.05), Vector3(0.0, 4.6, 0.0), 0.92],
		["hedge_leaf_a", Vector3(0.0, 0.0, 0.02), Vector3(1.1, 1.4, 1.0), Vector3(0.0, 1.75, 0.0), 0.95],
		["hedge_leaf_a", Vector3(0.01, 0.045, -0.01), Vector3(1.0, 1.2, 0.95), Vector3(0.0, 4.4, 0.0), 1.0],
	],
	"hedge_round": [
		["hedge_leaf_wide", Vector3(-0.08, 0.0, 0.01), Vector3(1.0, 1.35, 1.0), Vector3(0.0, 1.4, 0.0), 0.9],
		["hedge_leaf_wide", Vector3(0.08, 0.0, -0.01), Vector3(1.0, 1.3, 1.05), Vector3(0.0, 4.6, 0.0), 0.92],
		["hedge_leaf_wide", Vector3(0.0, 0.0, 0.02), Vector3(1.1, 1.4, 1.0), Vector3(0.0, 1.75, 0.0), 0.95],
		["hedge_leaf_wide", Vector3(0.01, 0.045, -0.01), Vector3(1.0, 1.2, 0.95), Vector3(0.0, 4.4, 0.0), 1.0],
	],
	"hedge_young": [
		["hedge_leaf_c", Vector3(-0.08, 0.0, 0.01), Vector3(1.0, 1.35, 1.0), Vector3(0.0, 1.4, 0.0), 0.9],
		["hedge_leaf_c", Vector3(0.08, 0.0, -0.01), Vector3(1.0, 1.3, 1.05), Vector3(0.0, 4.6, 0.0), 0.92],
		["hedge_leaf_c", Vector3(0.0, 0.0, 0.02), Vector3(1.1, 1.4, 1.0), Vector3(0.0, 1.75, 0.0), 0.95],
		["hedge_leaf_c", Vector3(0.01, 0.045, -0.01), Vector3(1.0, 1.2, 0.95), Vector3(0.0, 4.4, 0.0), 1.0],
	],
	"hedge_bramble": [
		["bush_dry_b", Vector3(-0.08, 0.0, 0.01), Vector3(1.0, 1.35, 1.0), Vector3(0.0, 1.4, 0.0), 0.9],
		["bush_dry_b", Vector3(0.08, 0.0, -0.01), Vector3(1.0, 1.3, 1.05), Vector3(0.0, 4.6, 0.0), 0.92],
		["bush_dry_b", Vector3(0.0, 0.0, 0.02), Vector3(1.1, 1.4, 1.0), Vector3(0.0, 1.75, 0.0), 0.95],
		["bush_dry_b", Vector3(0.01, 0.045, -0.01), Vector3(1.0, 1.2, 0.95), Vector3(0.0, 4.4, 0.0), 1.0],
	],
	"hedge_mixed": [
		["hedge_leaf_f", Vector3(-0.08, 0.0, 0.01), Vector3(1.0, 1.35, 1.0), Vector3(0.0, 1.4, 0.0), 0.9],
		["hedge_leaf_f", Vector3(0.08, 0.0, -0.01), Vector3(1.0, 1.3, 1.05), Vector3(0.0, 4.6, 0.0), 0.92],
		["hedge_leaf_f", Vector3(0.0, 0.0, 0.02), Vector3(1.1, 1.4, 1.0), Vector3(0.0, 1.75, 0.0), 0.95],
		["hedge_leaf_f", Vector3(0.01, 0.045, -0.01), Vector3(1.0, 1.2, 0.95), Vector3(0.0, 4.4, 0.0), 1.0],
	],
	"tall_round": [
		["hedge_leaf_wide", Vector3(-0.05, 0.0, 0.0), Vector3(1.0, 1.35, 1.0), Vector3(0.0, 1.5, 0.0), 0.88],
		["hedge_leaf_wide", Vector3(0.05, 0.0, -0.01), Vector3(1.0, 1.3, 1.0), Vector3(0.0, 4.7, 0.0), 0.9],
		["hedge_leaf_wide", Vector3(0.0, 0.06, 0.01), Vector3(1.0, 1.3, 1.0), Vector3(0.0, 1.9, 0.0), 0.96],
		["hedge_leaf_wide", Vector3(0.01, 0.11, -0.005), Vector3(0.85, 1.15, 0.85), Vector3(0.0, 3.3, 0.0), 1.0],
	],
	"tall_mixed": [
		["hedge_leaf_e", Vector3(-0.05, 0.0, 0.0), Vector3(1.0, 1.35, 1.0), Vector3(0.0, 1.5, 0.0), 0.88],
		["hedge_leaf_e", Vector3(0.05, 0.0, -0.01), Vector3(1.0, 1.3, 1.0), Vector3(0.0, 4.7, 0.0), 0.9],
		["hedge_leaf_e", Vector3(0.0, 0.06, 0.01), Vector3(1.0, 1.3, 1.0), Vector3(0.0, 1.9, 0.0), 0.96],
		["hedge_leaf_e", Vector3(0.01, 0.11, -0.005), Vector3(0.85, 1.15, 0.85), Vector3(0.0, 3.3, 0.0), 1.0],
	],
	"tall_oak": [
		["hedge_leaf_double", Vector3(-0.05, 0.0, 0.0), Vector3(1.0, 1.35, 1.0), Vector3(0.0, 1.5, 0.0), 0.88],
		["hedge_leaf_double", Vector3(0.05, 0.0, -0.01), Vector3(1.0, 1.3, 1.0), Vector3(0.0, 4.7, 0.0), 0.9],
		["hedge_leaf_double", Vector3(0.0, 0.06, 0.01), Vector3(1.0, 1.3, 1.0), Vector3(0.0, 1.9, 0.0), 0.96],
		["hedge_leaf_double", Vector3(0.01, 0.11, -0.005), Vector3(0.85, 1.15, 0.85), Vector3(0.0, 3.3, 0.0), 1.0],
	],
	"wood_fir": [
		["fir_round", Vector3.ZERO, Vector3(0.95, 0.9, 0.95), Vector3(0.06, 0.3, -0.08), 1.0],
		["tree_broadleaf", Vector3(0.42, 0.0, 0.05), Vector3(0.72, 0.78, 0.72), Vector3(-0.1, 1.4, 0.12), 0.92],
		["tree_broadleaf_d", Vector3(-0.42, 0.0, -0.05), Vector3(0.62, 0.68, 0.68), Vector3(0.1, 2.6, -0.12), 0.88],
		["tree_broadleaf_b", Vector3(0.05, 0.0, 0.25), Vector3(0.48, 0.42, 0.48), Vector3(0.0, 0.9, 0.0), 0.86],
		["tree_broadleaf", Vector3(0.68, 0.0, -0.04), Vector3(0.4, 0.42, 0.42), Vector3(0.0, 0.2, 0.2), 0.85],
	],
	"wood_mixed": [
		["fir_round", Vector3(-0.15, 0.0, 0.0), Vector3(0.85, 0.82, 0.85), Vector3(0.06, 0.8, 0.06), 1.0],
		["tree_broadleaf_b", Vector3(0.33, 0.0, 0.05), Vector3(0.68, 0.72, 0.72), Vector3(-0.1, 2.0, 0.12), 0.9],
		["tree_young", Vector3(-0.55, 0.0, 0.05), Vector3(1.0, 0.9, 1.0), Vector3(0.1, 0.1, -0.12), 0.93],
		["tree_broadleaf", Vector3(0.65, 0.0, -0.08), Vector3(0.45, 0.5, 0.48), Vector3(0.0, 1.5, 0.2), 0.86],
		["tree_broadleaf", Vector3(0.1, 0.0, -0.25), Vector3(0.5, 0.45, 0.45), Vector3(0.0, 2.6, 0.0), 0.87],
	],
	"wood_dark": [
		["fir_round", Vector3(-0.3, 0.0, 0.02), Vector3(0.88, 0.85, 0.88), Vector3(0.05, 0.0, -0.06), 1.0],
		["fir_round", Vector3(0.25, 0.0, -0.04), Vector3(0.82, 0.72, 0.82), Vector3(-0.06, 0.7, 0.06), 0.95],
		["tree_broadleaf", Vector3(0.0, 0.0, 0.2), Vector3(0.65, 0.52, 0.52), Vector3(0.1, 1.8, 0.0), 0.87],
		["tree_broadleaf_d", Vector3(0.62, 0.0, 0.02), Vector3(0.48, 0.52, 0.52), Vector3(0.0, 2.4, 0.15), 0.88],
		["tree_broadleaf", Vector3(-0.66, 0.0, -0.02), Vector3(0.44, 0.48, 0.48), Vector3(0.0, 0.5, -0.15), 0.87],
	],
}
const HEDGE_TREES: Array[String] = ["tree_broadleaf", "tree_slender", "tree_broadleaf_d", "tree_pale_d", "tree_broadleaf"]
const HEDGE_FIRS: Array[String] = ["fir_small", "fir_round", "fir_small"]
const HEDGE_SHADES: Array[Color] = [
	Color(0.72, 0.75, 0.68), Color(0.82, 0.84, 0.75), Color(0.9, 0.89, 0.77),
	Color(1.0, 0.93, 0.76), Color(1.04, 1.03, 0.96),
]

const MESH_KEY: String = "nature|"
const REDUCED_KEY: String = "nature_reduced|"
const CROWN_KEY: String = "nature_crown|"
const CLUMP_KEY: String = "nature_clump|"
const MADE_KEY: String = "nature"

const TREE_TRIAL_PATH: String = "res://data/props/tree_trial.json"
const TREE_TRIAL_ENV: String = "INDEMMA_TREE_TRIAL"

static func trial_on() -> bool:
	LapSpy_nature_kit.lap("nature_kit:394")
	return OS.get_environment(TREE_TRIAL_ENV) != "0"

static func tree_trial() -> Dictionary:
	LapSpy_nature_kit.lap("nature_kit:397")
	var read: Variant = JsonFile.fixed(TREE_TRIAL_PATH)
	LapSpy_nature_kit.lap("nature_kit:398")
	if not read is Dictionary:
		LapSpy_nature_kit.lap("nature_kit:399")
		return {}
	LapSpy_nature_kit.lap("nature_kit:400")
	var data: Dictionary = read
	LapSpy_nature_kit.lap("nature_kit:401")
	return data if trial_on() else {}

static func trial_wood_names() -> PackedStringArray:
	LapSpy_nature_kit.lap("nature_kit:404")
	var read: Variant = JsonFile.fixed(TREE_TRIAL_PATH)
	LapSpy_nature_kit.lap("nature_kit:405")
	var names := PackedStringArray()
	LapSpy_nature_kit.lap("nature_kit:406")
	if not read is Dictionary:
		LapSpy_nature_kit.lap("nature_kit:407")
		return names
	LapSpy_nature_kit.lap("nature_kit:408")
	var data: Dictionary = read
	LapSpy_nature_kit.lap("nature_kit:409")
	names.append(str(data.get("wood", "Chetwood")).get_slice(",", 0))
	LapSpy_nature_kit.lap("nature_kit:410")
	for name: String in data.get("woods", {}):
		LapSpy_nature_kit.lap("nature_kit:411")
		names.append(name.capitalize())
	LapSpy_nature_kit.lap("nature_kit:412")
	return names

static func trial_wood(room_id: String) -> Dictionary:
	LapSpy_nature_kit.lap("nature_kit:415")
	var trial: Dictionary = tree_trial()
	LapSpy_nature_kit.lap("nature_kit:416")
	if trial.is_empty():
		LapSpy_nature_kit.lap("nature_kit:417")
		return {}
	LapSpy_nature_kit.lap("nature_kit:418")
	if room_id in (trial.get("rooms", []) as Array):
		LapSpy_nature_kit.lap("nature_kit:419")
		return trial
	LapSpy_nature_kit.lap("nature_kit:420")
	for name: String in trial.get("woods", {}):
		LapSpy_nature_kit.lap("nature_kit:421")
		var wood: Dictionary = trial["woods"][name]
		LapSpy_nature_kit.lap("nature_kit:422")
		if (wood.get("rooms", {}) as Dictionary).has(room_id):
			LapSpy_nature_kit.lap("nature_kit:423")
			return wood
	LapSpy_nature_kit.lap("nature_kit:424")
	return trial.get("default", {})

static func is_default_wood(wood: Dictionary) -> bool:
	LapSpy_nature_kit.lap("nature_kit:427")
	return not wood.is_empty() and not wood.has("rooms")

static func trial_value(wood: Dictionary, key: String, otherwise: Variant) -> Variant:
	LapSpy_nature_kit.lap("nature_kit:430")
	if wood.has(key):
		LapSpy_nature_kit.lap("nature_kit:431")
		return wood[key]
	LapSpy_nature_kit.lap("nature_kit:432")
	return tree_trial().get(key, otherwise)

static func trial_models(named: Variant) -> Array:
	LapSpy_nature_kit.lap("nature_kit:435")
	if not named is Array:
		LapSpy_nature_kit.lap("nature_kit:436")
		return []
	LapSpy_nature_kit.lap("nature_kit:437")
	var found: Array = []
	LapSpy_nature_kit.lap("nature_kit:438")
	for model: Variant in named as Array:
		LapSpy_nature_kit.lap("nature_kit:439")
		if has(str(model)):
			LapSpy_nature_kit.lap("nature_kit:440")
			found.append(str(model))
	LapSpy_nature_kit.lap("nature_kit:441")
	return found

const LOOK_KEYS: Dictionary = {"dead": "deep_dead", "young": "young", "young_fir": "young_fir"}
const SAPLING: String = "tree_young"
const CLASSIC_LOOKS: Dictionary = {"tree_dead": "dead", "tree_young": "young", "fir_small": "young_fir"}
static func trial_looks() -> Dictionary:
	LapSpy_nature_kit.lap("nature_kit:447")
	var trial: Dictionary = tree_trial()
	LapSpy_nature_kit.lap("nature_kit:448")
	if trial.is_empty():
		LapSpy_nature_kit.lap("nature_kit:449")
		return {}
	LapSpy_nature_kit.lap("nature_kit:450")
	var wood: Dictionary = trial.get("default", {})
	LapSpy_nature_kit.lap("nature_kit:451")
	var looks: Dictionary = {}
	LapSpy_nature_kit.lap("nature_kit:452")
	var trees: Variant = trial_value(wood, "trees", {})
	LapSpy_nature_kit.lap("nature_kit:453")
	for look: String in ["0", "1", "2", "3"]:
		LapSpy_nature_kit.lap("nature_kit:454")
		var found: Array = trial_models((trees as Dictionary).get(look, []) if trees is Dictionary else [])
		LapSpy_nature_kit.lap("nature_kit:455")
		if not found.is_empty():
			LapSpy_nature_kit.lap("nature_kit:456")
			looks[look] = found
	LapSpy_nature_kit.lap("nature_kit:457")
	for look: String in LOOK_KEYS:
		LapSpy_nature_kit.lap("nature_kit:458")
		var found: Array = trial_models(trial_value(wood, LOOK_KEYS[look], []))
		LapSpy_nature_kit.lap("nature_kit:459")
		if not found.is_empty():
			LapSpy_nature_kit.lap("nature_kit:460")
			looks[look] = found
	LapSpy_nature_kit.lap("nature_kit:461")
	return looks

static func classic_look(piece: String) -> String:
	LapSpy_nature_kit.lap("nature_kit:464")
	if not (piece.begins_with("tree_") or piece.begins_with("fir_")):
		LapSpy_nature_kit.lap("nature_kit:465")
		return ""
	LapSpy_nature_kit.lap("nature_kit:466")
	if CLASSIC_LOOKS.has(piece):
		LapSpy_nature_kit.lap("nature_kit:467")
		return CLASSIC_LOOKS[piece]
	LapSpy_nature_kit.lap("nature_kit:468")
	if piece.begins_with("tree_pale"):
		LapSpy_nature_kit.lap("nature_kit:469")
		return "1"
	LapSpy_nature_kit.lap("nature_kit:470")
	if piece.begins_with("tree_ancient") or piece.begins_with("tree_mirk"):
		LapSpy_nature_kit.lap("nature_kit:471")
		return "3"
	LapSpy_nature_kit.lap("nature_kit:472")
	if piece.begins_with("fir_") or piece.begins_with("tree_conifer"): return "2"
	LapSpy_nature_kit.lap("nature_kit:473")
	return "0"

static func trial_swap(looks: Dictionary, piece: String, pick: int) -> String:
	LapSpy_nature_kit.lap("nature_kit:476")
	var found: Array = TreeSpecies.look_of(looks, piece)
	LapSpy_nature_kit.lap("nature_kit:477")
	return piece if found.is_empty() else str(found[posmod(pick, found.size())])

static func trial_swap_pool(looks: Dictionary, pool: Array[String]) -> Array[String]:
	LapSpy_nature_kit.lap("nature_kit:480")
	if looks.is_empty():
		LapSpy_nature_kit.lap("nature_kit:481")
		return pool
	LapSpy_nature_kit.lap("nature_kit:482")
	var swapped: Array[String] = []
	LapSpy_nature_kit.lap("nature_kit:483")
	for piece: String in pool:
		LapSpy_nature_kit.lap("nature_kit:484")
		var found: Array = TreeSpecies.look_of(looks, piece)
		LapSpy_nature_kit.lap("nature_kit:485")
		for each: Variant in (found if not found.is_empty() else [piece]):
			LapSpy_nature_kit.lap("nature_kit:486")
			if not str(each) in swapped:
				LapSpy_nature_kit.lap("nature_kit:487")
				swapped.append(str(each))
	LapSpy_nature_kit.lap("nature_kit:488")
	return swapped

static func is_tree(piece: String, light: bool = GraphicsWords.light()) -> bool:
	LapSpy_nature_kit.lap("nature_kit:491")
	return piece.begins_with("tree_") or piece.begins_with("fir_") or is_kit_tree(piece, light)

static func trial_mood(wood: Dictionary, room_id: String, read: String = "") -> String:
	LapSpy_nature_kit.lap("nature_kit:494")
	var rooms: Variant = wood.get("rooms", [])
	LapSpy_nature_kit.lap("nature_kit:495")
	if rooms is Dictionary:
		LapSpy_nature_kit.lap("nature_kit:496")
		return str((rooms as Dictionary).get(room_id, ""))
	LapSpy_nature_kit.lap("nature_kit:497")
	return read if is_default_wood(wood) and read in MOOD_NAMES else ""

const MOOD_NAMES: Array[String] = ["dead", "gnarled", "ancient"]

static func read_mood(name: String, description: String) -> String:
	LapSpy_nature_kit.lap("nature_kit:502")
	var text: String = RoomWords.normalize(name + ". " + description.replace("\n", " ")).replace("old forest road", "the road")
	LapSpy_nature_kit.lap("nature_kit:503")
	var rules: Array[RegEx] = [WordLists.rx("nature_kit.MOOD_DEAD"), WordLists.rx("nature_kit.MOOD_GNARLED"), WordLists.rx("nature_kit.MOOD_ANCIENT")]
	LapSpy_nature_kit.lap("nature_kit:504")
	for i: int in range(rules.size()):
		LapSpy_nature_kit.lap("nature_kit:505")
		if rules[i].search(text) != null:
			LapSpy_nature_kit.lap("nature_kit:506")
			return MOOD_NAMES[i]
	LapSpy_nature_kit.lap("nature_kit:507")
	return ""

static func room_mood(catalogue: MapCatalogue, room_id: String) -> String:
	LapSpy_nature_kit.lap("nature_kit:510")
	if not is_default_wood(trial_wood(room_id)):
		LapSpy_nature_kit.lap("nature_kit:511")
		return ""
	LapSpy_nature_kit.lap("nature_kit:512")
	return read_mood(catalogue.room_table.name_of(room_id), catalogue.room_table.field(room_id, "description"))

static func trial_leant(wood: Dictionary, room_id: String, base: Array, read: String = "", species: String = "") -> Array:
	LapSpy_nature_kit.lap("nature_kit:515")
	var leant: Array = trial_models(([species] if not species.is_empty() else []) + ((trial_value(wood, "moods", {}) as Dictionary).get(trial_mood(wood, room_id, read), []) as Array))
	LapSpy_nature_kit.lap("nature_kit:516")
	if leant.is_empty() or base.is_empty():
		LapSpy_nature_kit.lap("nature_kit:517")
		return base
	LapSpy_nature_kit.lap("nature_kit:518")
	var mixed: Array = []
	LapSpy_nature_kit.lap("nature_kit:519")
	for i: int in range(maxi(1, int(trial_value(wood, "lean", 3)))):
		LapSpy_nature_kit.lap("nature_kit:520")
		mixed.append_array(leant)
	LapSpy_nature_kit.lap("nature_kit:521")
	mixed.append_array(base)
	LapSpy_nature_kit.lap("nature_kit:522")
	return mixed

static func trial_trees(room_id: String, variant: int, own: Array, read: String = "", region: String = "", species: String = "") -> Array:
	LapSpy_nature_kit.lap("nature_kit:525")
	var wood: Dictionary = trial_wood(room_id)
	LapSpy_nature_kit.lap("nature_kit:526")
	if wood.is_empty():
		LapSpy_nature_kit.lap("nature_kit:527")
		return own
	LapSpy_nature_kit.lap("nature_kit:528")
	var found: Array = trial_models(TreeSpecies.look_trees(wood, region, variant))
	LapSpy_nature_kit.lap("nature_kit:529")
	return trial_leant(wood, room_id, found, read, species) if not found.is_empty() else own

static func trial_deep(room_id: String, read: String = "", region: String = "", species: String = "") -> Dictionary:
	LapSpy_nature_kit.lap("nature_kit:532")
	var wood: Dictionary = trial_wood(room_id)
	LapSpy_nature_kit.lap("nature_kit:533")
	if wood.is_empty():
		LapSpy_nature_kit.lap("nature_kit:534")
		return {}
	LapSpy_nature_kit.lap("nature_kit:535")
	var found: Array = trial_models(TreeSpecies.region_value(wood, region, "deep", trial_value(wood, "deep", [])))
	LapSpy_nature_kit.lap("nature_kit:536")
	if found.is_empty():
		LapSpy_nature_kit.lap("nature_kit:537")
		return {}
	LapSpy_nature_kit.lap("nature_kit:538")
	return {"trees": trial_leant(wood, room_id, found, read, species), "dead": trial_models(trial_value(wood, "deep_dead", [])),
		"share": clampf(float(trial_value(wood, "deep_share", 1.0)), 0.05, 1.0),
		"dead_share": float(trial_value(wood, "mood_dead", 0.5)) if trial_mood(wood, room_id, read) == "dead" else -1.0}

static func trial_spec(kind: String, spec: Dictionary, room_id: String) -> Dictionary:
	LapSpy_nature_kit.lap("nature_kit:543")
	if kind != "tree":
		LapSpy_nature_kit.lap("nature_kit:544")
		return spec
	LapSpy_nature_kit.lap("nature_kit:545")
	var wood: Dictionary = trial_wood(room_id)
	LapSpy_nature_kit.lap("nature_kit:546")
	var models: Array = trial_models(trial_value(wood, "prop", [])) if not wood.is_empty() else []
	LapSpy_nature_kit.lap("nature_kit:547")
	models = models if not models.is_empty() else (trial_looks().get("0", []) as Array)
	LapSpy_nature_kit.lap("nature_kit:548")
	if models.is_empty() or (spec.get("pieces", []) as Array).is_empty():
		LapSpy_nature_kit.lap("nature_kit:549")
		return spec
	LapSpy_nature_kit.lap("nature_kit:550")
	var result: Dictionary = spec.duplicate(true)
	LapSpy_nature_kit.lap("nature_kit:551")
	var piece: Dictionary = result["pieces"][0]
	LapSpy_nature_kit.lap("nature_kit:552")
	piece["piece"] = str(models[0])
	LapSpy_nature_kit.lap("nature_kit:553")
	piece["any"] = models
	LapSpy_nature_kit.lap("nature_kit:554")
	piece["widest"] = float(trial_value(wood, "prop_widest", 5.0))
	LapSpy_nature_kit.lap("nature_kit:555")
	return result

static func trial_height(kind: String) -> float:
	LapSpy_nature_kit.lap("nature_kit:558")
	if not is_kit_tree(kind):
		LapSpy_nature_kit.lap("nature_kit:559")
		return 1.0
	LapSpy_nature_kit.lap("nature_kit:560")
	return float((tree_trial().get("heights", {}) as Dictionary).get(kind, 1.0))

static func trial_tall(room_id: String, read: String = "") -> float:
	LapSpy_nature_kit.lap("nature_kit:563")
	var wood: Dictionary = trial_wood(room_id)
	LapSpy_nature_kit.lap("nature_kit:564")
	if wood.is_empty():
		LapSpy_nature_kit.lap("nature_kit:565")
		return 1.0
	LapSpy_nature_kit.lap("nature_kit:566")
	return float((trial_value(wood, "mood_heights", {}) as Dictionary).get(trial_mood(wood, room_id, read), 1.0)) * float(wood.get("height", 1.0))

static func trial_crown(room_id: String, tree_scale: float = 1.0) -> float:
	LapSpy_nature_kit.lap("nature_kit:569")
	var wood: Dictionary = trial_wood(room_id)
	LapSpy_nature_kit.lap("nature_kit:570")
	if wood.is_empty():
		LapSpy_nature_kit.lap("nature_kit:571")
		return 1.0
	LapSpy_nature_kit.lap("nature_kit:572")
	if wood.has("crown_share") or not wood.get("crown_shares") is Dictionary:
		LapSpy_nature_kit.lap("nature_kit:573")
		return clampf(float(wood.get("crown_share", 1.0)), 0.1, 1.0)
	LapSpy_nature_kit.lap("nature_kit:574")
	return clampf(crown_between(wood["crown_shares"], tree_scale), 0.1, 1.0)

static func trial_crown_least(room_id: String) -> float:
	LapSpy_nature_kit.lap("nature_kit:577")
	var wood: Dictionary = trial_wood(room_id)
	LapSpy_nature_kit.lap("nature_kit:578")
	return clampf(float(wood.get("crown_least", 1.0)), 0.1, 1.0) if not wood.is_empty() else 1.0

static func crown_between(shares: Dictionary, tree_scale: float) -> float:
	LapSpy_nature_kit.lap("nature_kit:581")
	var points: Array[Vector2] = []
	LapSpy_nature_kit.lap("nature_kit:582")
	for key: Variant in shares:
		LapSpy_nature_kit.lap("nature_kit:583")
		points.append(Vector2(float(str(key)), float(shares[key])))
	LapSpy_nature_kit.lap("nature_kit:584")
	if points.is_empty():
		LapSpy_nature_kit.lap("nature_kit:585")
		return 1.0
	LapSpy_nature_kit.lap("nature_kit:586")
	points.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	LapSpy_nature_kit.lap("nature_kit:587")
	if tree_scale <= points[0].x:
		LapSpy_nature_kit.lap("nature_kit:588")
		return points[0].y
	LapSpy_nature_kit.lap("nature_kit:589")
	for i: int in range(1, points.size()):
		LapSpy_nature_kit.lap("nature_kit:590")
		if tree_scale <= points[i].x:
			LapSpy_nature_kit.lap("nature_kit:591")
			return lerpf(points[i - 1].y, points[i].y, (tree_scale - points[i - 1].x) / maxf(points[i].x - points[i - 1].x, 0.0001))
	LapSpy_nature_kit.lap("nature_kit:592")
	return points[-1].y

static func is_kit_tree(piece: String, light: bool = GraphicsWords.light()) -> bool:
	LapSpy_nature_kit.lap("nature_kit:595")
	return not PIECES.has(piece) and bool(entry_of(piece, light).get("tree", false))

const HOLDER: StringName = &"held_entries"

static func entry_of(piece: String, light: bool = GraphicsWords.light()) -> Dictionary:
	LapSpy_nature_kit.lap("nature_kit:600")
	var loop: MainLoop = Engine.get_main_loop()
	LapSpy_nature_kit.lap("nature_kit:601")
	var sides: Array = loop.call(HOLDER) if loop != null and loop.has_method(HOLDER) else []
	LapSpy_nature_kit.lap("nature_kit:602")
	if sides.is_empty():
		LapSpy_nature_kit.lap("nature_kit:603")
		return entry_read(piece, light)
	LapSpy_nature_kit.lap("nature_kit:604")
	var held: Dictionary = sides[1 if light else 0]
	LapSpy_nature_kit.lap("nature_kit:605")
	if not held.has(piece):
		LapSpy_nature_kit.lap("nature_kit:606")
		held[piece] = entry_read(piece, light)
	LapSpy_nature_kit.lap("nature_kit:607")
	return held[piece]

static func entry_read(piece: String, light: bool) -> Dictionary:
	LapSpy_nature_kit.lap("nature_kit:610")
	var model: Dictionary = ModelSet.entry_in(piece, light)
	LapSpy_nature_kit.lap("nature_kit:611")
	return model if not model.is_empty() else PIECES[piece] if PIECES.has(piece) else ImportedPieces.row(piece)

static func way_pieces(kind: String, material: String) -> Array[String]:
	LapSpy_nature_kit.lap("nature_kit:614")
	var found: Array[String] = []
	LapSpy_nature_kit.lap("nature_kit:615")
	var ways: Dictionary = ImportedPieces.column("way")
	LapSpy_nature_kit.lap("nature_kit:616")
	for piece: String in ways:
		LapSpy_nature_kit.lap("nature_kit:617")
		var way: Dictionary = ways[piece] if ways[piece] is Dictionary else {}
		LapSpy_nature_kit.lap("nature_kit:618")
		if way_serves(way, kind, material) and ResourceLoader.exists(path_of(piece)):
			LapSpy_nature_kit.lap("nature_kit:619")
			found.append(piece)
	LapSpy_nature_kit.lap("nature_kit:620")
	found.sort()
	LapSpy_nature_kit.lap("nature_kit:621")
	return found

static func way_serves(way: Dictionary, kind: String, material: String) -> bool:
	LapSpy_nature_kit.lap("nature_kit:624")
	return str(way.get("kind", "")) == kind and material in (way.get("materials", []) as Array)

static func available() -> bool:
	LapSpy_nature_kit.lap("nature_kit:627")
	return ResourceLoader.exists(path_of("tree_broadleaf"))

static func path_of(piece: String, light: bool = GraphicsWords.light()) -> String:
	LapSpy_nature_kit.lap("nature_kit:630")
	var entry: Dictionary = entry_of(piece, light)
	LapSpy_nature_kit.lap("nature_kit:631")
	if entry.is_empty():
		LapSpy_nature_kit.lap("nature_kit:632")
		return ""
	LapSpy_nature_kit.lap("nature_kit:633")
	if entry.has("path"):
		LapSpy_nature_kit.lap("nature_kit:634")
		return str(entry["path"])
	LapSpy_nature_kit.lap("nature_kit:635")
	return ROOT % [entry["pack"], entry["file"]]

static func has(piece: String) -> bool:
	LapSpy_nature_kit.lap("nature_kit:638")
	return not entry_of(piece).is_empty()

static func height_of(piece: String, light: bool = GraphicsWords.light()) -> float:
	LapSpy_nature_kit.lap("nature_kit:641")
	return float(entry_of(piece, light).get("height", 1.0))

static func width_of(piece: String, light: bool = GraphicsWords.light()) -> float:
	LapSpy_nature_kit.lap("nature_kit:644")
	return float(entry_of(piece, light).get("width", 1.0))

static func depth_of(piece: String, light: bool = GraphicsWords.light()) -> float:
	LapSpy_nature_kit.lap("nature_kit:647")
	var entry: Dictionary = entry_of(piece, light)
	LapSpy_nature_kit.lap("nature_kit:648")
	return float(entry.get("depth", entry.get("width", 1.0)))

static func radius_of(piece: String, light: bool = GraphicsWords.light()) -> float:
	LapSpy_nature_kit.lap("nature_kit:651")
	return float(entry_of(piece, light).get("width", 1.0)) * 0.5

static func base_of(piece: String, light: bool = GraphicsWords.light()) -> float:
	LapSpy_nature_kit.lap("nature_kit:654")
	return float(entry_of(piece, light).get("base", 0.0))

static func drawn_height(piece: String, light: bool = GraphicsWords.light()) -> float:
	LapSpy_nature_kit.lap("nature_kit:657")
	return float(entry_of(piece, light).get("drawn", 0.0))

static func ordinary_reed(tall: float, light: bool = GraphicsWords.light()) -> String:
	LapSpy_nature_kit.lap("nature_kit:660")
	return TALL_REED if tall >= (drawn_height(SHORT_REED, light) + drawn_height(TALL_REED, light)) * 0.5 else SHORT_REED

static func rooted(piece: String, point: Vector3, scale_y: float, light: bool = GraphicsWords.light()) -> Vector3:
	LapSpy_nature_kit.lap("nature_kit:663")
	return point + Vector3.DOWN * (base_of(piece, light) * scale_y) if is_plant(piece, light) else point

static func scale_for(piece: String, height: float, light: bool = GraphicsWords.light()) -> float:
	LapSpy_nature_kit.lap("nature_kit:666")
	var native: float = height_of(piece, light)
	LapSpy_nature_kit.lap("nature_kit:667")
	return height / native if native > 0.0 else 1.0
