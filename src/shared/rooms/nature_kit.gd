class_name NatureKit
extends RefCounted

const ROOT: String = "res://assets/nature/%s/%s.glb"
const RUSTIC: String = "res://assets/props/meshy-rustic/Rustic_Bush_%s.glb"
const RUSTIC_LOD: String = "res://assets/props/meshy-rustic-lod/Rustic_Bush_%s_Lod.glb"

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
	"stump": {"pack": "naturekit", "file": "stump_old", "width": 0.37, "height": 0.27},
	"log": {"pack": "naturekit", "file": "log_large", "width": 1.00, "height": 0.42},
	"log_small": {"pack": "naturekit", "file": "log", "width": 0.71, "height": 0.17},
	"grass": {"pack": "naturekit", "file": "grass", "width": 0.39, "height": 0.25},
	"grass_large": {"pack": "naturekit", "file": "grass_large", "width": 0.41, "height": 0.25},
	"grass_leafs": {"pack": "naturekit", "file": "grass_leafsLarge", "width": 0.49, "height": 0.14},
	"reed": {"pack": "naturekit", "file": "plant_flatTall", "width": 0.27, "height": 0.28},
	"fern": {"pack": "naturekit", "file": "plant_flatShort", "width": 0.28, "height": 0.24},
	"plant": {"path": RUSTIC % "A", "lod": RUSTIC_LOD % "A", "width": 0.160, "depth": 0.107, "height": 0.0704},
	"bush": {"path": RUSTIC % "B", "lod": RUSTIC_LOD % "B", "width": 0.132, "depth": 0.116, "height": 0.0689,
		"saturation": 2.6, "gain": 1.45},
	"bush_small": {"path": RUSTIC % "D", "lod": RUSTIC_LOD % "D", "width": 0.162, "depth": 0.097, "height": 0.0737},
	"bush_large": {"path": RUSTIC % "Wide", "lod": RUSTIC_LOD % "Wide", "width": 0.175, "depth": 0.170, "height": 0.0694},
	"bush_triangle": {"path": RUSTIC % "E", "lod": RUSTIC_LOD % "E", "width": 0.162, "depth": 0.103, "height": 0.0694},
	"bush_c": {"path": RUSTIC % "C", "lod": RUSTIC_LOD % "C", "width": 0.162, "depth": 0.107, "height": 0.0724},
	"bush_f": {"path": RUSTIC % "F", "lod": RUSTIC_LOD % "F", "width": 0.161, "depth": 0.105, "height": 0.0730},
	"bush_double": {"path": RUSTIC % "Double", "lod": RUSTIC_LOD % "Double", "width": 0.266, "depth": 0.171, "height": 0.0694},
	"bush_dry": {"path": RUSTIC % "C", "lod": RUSTIC_LOD % "C", "reduced": true, "albedo": "d8c79a",
		"width": 0.162, "depth": 0.107, "height": 0.0724},
	"bush_dry_b": {"path": RUSTIC % "F", "lod": RUSTIC_LOD % "F", "reduced": true, "albedo": "cdb98f",
		"width": 0.161, "depth": 0.105, "height": 0.0730},
	"bush_thorn": {"path": RUSTIC % "E", "lod": RUSTIC_LOD % "E", "reduced": true, "albedo": "a89a7c",
		"width": 0.162, "depth": 0.103, "height": 0.0694},
	"hedge_leaf_a": {"path": RUSTIC % "A", "lod": RUSTIC_LOD % "A", "reduced": true, "width": 0.160, "depth": 0.107, "height": 0.0704},
	"hedge_leaf_b": {"path": RUSTIC % "B", "lod": RUSTIC_LOD % "B", "reduced": true, "width": 0.132, "depth": 0.116, "height": 0.0689},
	"hedge_leaf_c": {"path": RUSTIC % "C", "lod": RUSTIC_LOD % "C", "reduced": true, "width": 0.162, "depth": 0.107, "height": 0.0724},
	"hedge_leaf_d": {"path": RUSTIC % "D", "lod": RUSTIC_LOD % "D", "reduced": true, "width": 0.162, "depth": 0.097, "height": 0.0737},
	"hedge_leaf_e": {"path": RUSTIC % "E", "lod": RUSTIC_LOD % "E", "reduced": true, "width": 0.162, "depth": 0.103, "height": 0.0694},
	"hedge_leaf_f": {"path": RUSTIC % "F", "lod": RUSTIC_LOD % "F", "reduced": true, "width": 0.161, "depth": 0.105, "height": 0.0730},
	"hedge_leaf_wide": {"path": RUSTIC % "Wide", "lod": RUSTIC_LOD % "Wide", "reduced": true,
		"width": 0.175, "depth": 0.170, "height": 0.0694},
	"hedge_leaf_double": {"path": RUSTIC % "Double", "lod": RUSTIC_LOD % "Double", "reduced": true,
		"width": 0.266, "depth": 0.171, "height": 0.0694},
	"bush_flowering": {"path": "res://assets/nature/megakit-bushes/Bush_Common_Flowers.gltf", "pack": "megakit-bushes",
		"file": "Bush_Common_Flowers", "width": 1.965, "height": 1.582, "centre": true},
	"boulder": {"pack": "naturekit", "file": "rock_largeD", "width": 1.07, "height": 0.57},
	"rock": {"pack": "naturekit", "file": "rock_largeB", "width": 1.02, "height": 0.43},
	"rock_flat": {"pack": "naturekit", "file": "rock_largeE", "width": 1.10, "height": 0.29},
	"rock_small": {"pack": "naturekit", "file": "rock_smallB", "width": 0.36, "height": 0.18},
	"rock_tall": {"pack": "naturekit", "file": "rock_tallB", "width": 0.77, "height": 0.88},
	"rock_c": {"pack": "naturekit", "file": "rock_largeC", "width": 1.06, "height": 0.32},
	"rock_f": {"pack": "naturekit", "file": "rock_largeF", "width": 1.10, "height": 0.48},
	"rock_small_a": {"pack": "naturekit", "file": "rock_smallA", "width": 0.36, "height": 0.19},
	"rock_small_c": {"pack": "naturekit", "file": "rock_smallC", "width": 0.36, "height": 0.12},
	"rock_small_flat": {"pack": "naturekit", "file": "rock_smallFlatA", "width": 0.50, "height": 0.06},
	"slab": {"pack": "survival", "file": "rock-flat", "width": 1.79, "height": 0.19, "rock": true, "tone": 0.78},
	"slab_grass": {"pack": "survival", "file": "rock-flat-grass", "width": 1.79, "height": 0.23},
	"tree_young": {"pack": "naturekit", "file": "tree_simple", "width": 0.41, "height": 1.52},
	"tree_slender": {"pack": "naturekit", "file": "tree_thin", "width": 0.68, "height": 1.49},
	"fir_small": {"pack": "naturekit", "file": "tree_pineSmallA", "width": 0.50, "height": 0.97},
	"fir_round": {"pack": "naturekit", "file": "tree_pineRoundE", "width": 0.53, "height": 1.26},
	"stones": {"pack": "forest", "file": "stones", "width": 0.90, "height": 0.45, "rock": true},
	"scree": {"pack": "naturekit", "file": "rock_largeA", "width": 1.02, "height": 0.26},
	"fence": {"pack": "forest", "file": "fence", "width": 1.10, "height": 0.40},
	"campfire": {"pack": "survival", "file": "campfire-pit", "width": 0.28, "height": 0.11},
	"tent": {"pack": "survival", "file": "tent", "width": 0.56, "height": 0.49},
	"crate": {"pack": "survival", "file": "box", "width": 0.25, "height": 0.25},
	"pot": {"pack": "dungeon", "file": "pot", "width": 0.60, "height": 0.43},
	"banner": {"pack": "dungeon", "file": "banner", "width": 0.60, "height": 0.65},
	"flag": {"pack": "forest", "file": "flag", "width": 0.43, "height": 0.75},
	"target": {"pack": "forest", "file": "target", "width": 0.55, "height": 0.58},
	"mound": {"pack": "castle", "file": "ground-hills", "width": 1.00, "height": 0.29},
	"outcrop": {"pack": "naturekit", "file": "rock_tallA", "width": 0.98, "height": 1.00},
	"outcrop_b": {"pack": "naturekit", "file": "rock_tallH", "width": 0.66, "height": 0.71},
	"outcrop_c": {"pack": "naturekit", "file": "rock_tallI", "width": 0.46, "height": 0.81},
	"outcrop_small": {"pack": "castle", "file": "rocks-small", "width": 1.11, "height": 0.50, "rock": true},
	"outcrop_d": {"pack": "naturekit", "file": "rock_tallC", "width": 0.46, "height": 0.78},
	"outcrop_e": {"pack": "naturekit", "file": "rock_tallE", "width": 0.53, "height": 0.44},
	"outcrop_f": {"pack": "naturekit", "file": "rock_tallG", "width": 0.49, "height": 0.78},
	"outcrop_g": {"pack": "naturekit", "file": "rock_tallJ", "width": 0.54, "height": 0.62},
	"grey_boulder": {"pack": "naturekit", "file": "stone_largeA", "width": 1.02, "height": 0.26},
	"grey_slab": {"pack": "naturekit", "file": "stone_largeC", "width": 1.06, "height": 0.32},
	"grey_stone": {"pack": "naturekit", "file": "stone_smallA", "width": 0.36, "height": 0.19},
	"grey_crag": {"pack": "naturekit", "file": "stone_tallB", "width": 0.77, "height": 0.88},
	"cobble_a": {"pack": "survival", "file": "rock-a", "width": 0.62, "height": 0.39, "rock": true},
	"cobble_b": {"pack": "survival", "file": "rock-b", "width": 0.83, "height": 0.42, "rock": true},
	"cobble_c": {"pack": "survival", "file": "rock-c", "width": 0.78, "height": 0.51, "rock": true},
	"rocks_large": {"pack": "castle", "file": "rocks-large", "width": 1.35, "height": 0.50, "rock": true},
	"rocks_low": {"pack": "forest", "file": "rocks-low", "width": 1.00, "height": 0.52, "rock": true},
	"boulder_round_a": {"path": "res://assets/nature/megakit-rocks/Rock_Medium_1.gltf", "pack": "megakit-rocks",
		"file": "Rock_Medium_1", "tone": 1.3, "width": 3.23, "height": 2.26, "centre": true, "rock": true},
	"boulder_round_b": {"path": "res://assets/nature/megakit-rocks/Rock_Medium_2.gltf", "pack": "megakit-rocks",
		"file": "Rock_Medium_2", "tone": 1.3, "width": 3.05, "height": 1.90, "centre": true, "rock": true},
	"boulder_round_c": {"path": "res://assets/nature/megakit-rocks/Rock_Medium_3.gltf", "pack": "megakit-rocks",
		"file": "Rock_Medium_3", "tone": 1.3, "width": 3.48, "height": 2.32, "centre": true, "rock": true},
	"pebble_a": {"path": "res://assets/nature/megakit-rocks/Pebble_Round_1.gltf", "pack": "megakit-rocks",
		"file": "Pebble_Round_1", "width": 0.50, "height": 0.10, "centre": true, "rock": true},
	"pebble_b": {"path": "res://assets/nature/megakit-rocks/Pebble_Round_2.gltf", "pack": "megakit-rocks",
		"file": "Pebble_Round_2", "width": 0.45, "height": 0.09, "centre": true, "rock": true},
	"pebble_c": {"path": "res://assets/nature/megakit-rocks/Pebble_Round_3.gltf", "pack": "megakit-rocks",
		"file": "Pebble_Round_3", "width": 0.48, "height": 0.10, "centre": true, "rock": true},
	"pebble_d": {"path": "res://assets/nature/megakit-rocks/Pebble_Round_4.gltf", "pack": "megakit-rocks",
		"file": "Pebble_Round_4", "width": 0.45, "height": 0.10, "centre": true, "rock": true},
	"pebble_e": {"path": "res://assets/nature/megakit-rocks/Pebble_Round_5.gltf", "pack": "megakit-rocks",
		"file": "Pebble_Round_5", "width": 0.42, "height": 0.10, "centre": true, "rock": true},
	"pebble_f": {"path": "res://assets/nature/megakit-rocks/Pebble_Square_1.gltf", "pack": "megakit-rocks",
		"file": "Pebble_Square_1", "width": 0.44, "height": 0.13, "centre": true, "rock": true},
	"pebble_g": {"path": "res://assets/nature/megakit-rocks/Pebble_Square_2.gltf", "pack": "megakit-rocks",
		"file": "Pebble_Square_2", "width": 0.39, "height": 0.14, "centre": true, "rock": true},
	"pebble_h": {"path": "res://assets/nature/megakit-rocks/Pebble_Square_3.gltf", "pack": "megakit-rocks",
		"file": "Pebble_Square_3", "width": 0.37, "height": 0.16, "centre": true, "rock": true},
	"pebble_i": {"path": "res://assets/nature/megakit-rocks/Pebble_Square_4.gltf", "pack": "megakit-rocks",
		"file": "Pebble_Square_4", "width": 0.34, "height": 0.17, "centre": true, "rock": true},
	"pebble_j": {"path": "res://assets/nature/megakit-rocks/Pebble_Square_5.gltf", "pack": "megakit-rocks",
		"file": "Pebble_Square_5", "width": 0.45, "height": 0.15, "centre": true, "rock": true},
	"pebble_k": {"path": "res://assets/nature/megakit-rocks/Pebble_Square_6.gltf", "pack": "megakit-rocks",
		"file": "Pebble_Square_6", "width": 0.46, "height": 0.14, "centre": true, "rock": true},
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
	"chest": {"path": "res://assets/props/quaternius-items/Chest_Closed.fbx", "pack": "quaternius-items",
		"file": "Chest_Closed", "width": 0.95, "height": 0.82},
	"round_window": {"path": "res://assets/props/quaternius-village/Round_Window.glb", "pack": "quaternius-village",
		"file": "Round_Window", "width": 0.38, "height": 0.38},
	"table": {"pack": "dungeon", "file": "table", "width": 0.88, "height": 0.3146},
	"chair": {"pack": "dungeon", "file": "chair", "width": 0.38, "height": 0.48},
	"bedroll": {"pack": "survival", "file": "bedroll", "width": 0.61, "height": 0.13, "base": -0.05},
	"column": {"pack": "dungeon", "file": "column", "width": 0.50, "height": 1.10},
	"spear": {"pack": "dungeon", "file": "weapon-spear", "width": 0.15, "height": 0.60},
	"sword": {"pack": "dungeon", "file": "weapon-sword", "width": 0.23, "height": 0.45, "base": -0.10},
	"shield_round": {"pack": "dungeon", "file": "shield-round", "width": 0.38, "height": 0.38, "base": -0.19},
	"banner_long": {"pack": "castle", "file": "flag-banner-long", "width": 0.63, "height": 2.17},
	"pennant": {"pack": "castle", "file": "flag-pennant", "width": 0.57, "height": 0.87},
	"signpost": {"pack": "survival", "file": "signpost", "width": 0.21, "height": 0.46},
	"workbench": {"pack": "survival", "file": "workbench", "width": 0.33, "height": 0.29},
	"anvil": {"pack": "survival", "file": "workbench-anvil", "width": 0.32, "height": 0.3358},
	"hammer": {"pack": "survival", "file": "tool-hammer", "width": 0.09, "height": 0.15},
	"pickaxe": {"pack": "survival", "file": "tool-pickaxe", "width": 0.18, "height": 0.24},
	"timbering": {"pack": "dungeon", "file": "wood-support", "width": 1.09, "height": 1.00},
	"stone_pile": {"pack": "survival", "file": "resource-stone-large", "width": 0.38, "height": 0.16},
	"planks": {"pack": "survival", "file": "resource-planks", "width": 0.63, "height": 0.09},
	"bucket": {"pack": "survival", "file": "bucket", "width": 0.14, "height": 0.19},
	"bridge_wood": {"pack": "naturekit", "file": "bridge_wood", "width": 1.04, "height": 0.40, "base": -0.05},
	"bridge_stone": {"pack": "naturekit", "file": "bridge_stone", "width": 1.04, "height": 0.40, "base": -0.05},
	"canoe": {"pack": "naturekit", "file": "canoe", "width": 1.15, "height": 0.18, "base": -0.05},
	"lily_large": {"pack": "naturekit", "file": "lily_large", "width": 0.31, "height": 0.10, "base": -0.05},
	"lily_small": {"pack": "naturekit", "file": "lily_small", "width": 0.22, "height": 0.04, "base": -0.05},
	"mushrooms_tan": {"pack": "naturekit", "file": "mushroom_tanGroup", "width": 0.27, "height": 0.25, "base": -0.05},
	"mushrooms_red": {"pack": "naturekit", "file": "mushroom_redGroup", "width": 0.27, "height": 0.25, "base": -0.05},
	"flower_yellow": {"pack": "naturekit", "file": "flower_yellowA", "width": 0.18, "height": 0.19, "base": -0.05},
	"flower_red": {"pack": "naturekit", "file": "flower_redA", "width": 0.18, "height": 0.29, "base": -0.05},
	"flower_purple": {"pack": "naturekit", "file": "flower_purpleA", "width": 0.18, "height": 0.24, "base": -0.05},
	"wheat": {"pack": "naturekit", "file": "crops_wheatStageB", "width": 0.54, "height": 0.54, "base": -0.05},
	"corn": {"pack": "naturekit", "file": "crops_cornStageC", "width": 0.30, "height": 1.25, "base": -0.05},
	"stepping_stone": {"pack": "naturekit", "file": "path_stone", "width": 1.00, "height": 0.05, "base": -0.05},
	"stepping_stone_round": {"pack": "naturekit", "file": "path_stoneCircle", "width": 0.93, "height": 0.05, "base": -0.05},
	"menhir": {"pack": "naturekit", "file": "rock_tallA", "width": 0.98, "height": 1.00, "base": -0.05},
	"broken_column": {"pack": "naturekit", "file": "statue_columnDamaged", "width": 0.30, "height": 0.70, "base": -0.05},
	"plinth": {"pack": "naturekit", "file": "statue_block", "width": 0.40, "height": 0.40, "base": -0.05},
	"coffin": {"pack": "graveyard", "file": "coffin", "width": 0.84, "height": 0.33},
	"gravestone_round": {"pack": "graveyard", "file": "gravestone-round", "width": 0.45, "height": 0.58},
	"gravestone_cross": {"pack": "graveyard", "file": "gravestone-cross", "width": 0.45, "height": 0.92},
	"gravestone_wide": {"pack": "graveyard", "file": "gravestone-wide", "width": 0.85, "height": 0.57},
	"hay_bale": {"pack": "graveyard", "file": "hay-bale", "width": 0.61, "height": 0.35, "base": 0.01},
	"bench": {"pack": "graveyard", "file": "bench", "width": 0.81, "height": 0.53},
	"altar_stone": {"pack": "graveyard", "file": "altar-stone", "width": 1.04, "height": 0.49},
	"candles": {"pack": "graveyard", "file": "candle-multiple", "width": 0.27, "height": 0.20},
	"lamp_post": {"pack": "graveyard", "file": "lightpost-single", "width": 0.47, "height": 1.27},
	"lamp_post_elven": {"path": "res://assets/props/meshy-elven/Elven_Street_Lamp.glb", "width": 0.60, "height": 1.90, "base": -0.95},
	"boulder_tripo": {"path": "res://assets/props/tripo/Boulder_Tripo.glb", "width": 1.33, "height": 1.10},
	"headstone_tripo": {"path": "res://assets/props/tripo/Headstone_Tripo.glb", "width": 0.57, "height": 0.90},
	"crate_tripo": {"path": "res://assets/props/tripo/Crate_Tripo.glb", "width": 1.22, "height": 0.70},
	"iron_fence": {"pack": "graveyard", "file": "iron-fence", "width": 1.00, "height": 0.88},
	"brazier": {"pack": "graveyard", "file": "fire-basket", "width": 0.42, "height": 0.17},
	"urn": {"pack": "graveyard", "file": "urn-round", "width": 0.26, "height": 0.38},
	"cart_kit": {"pack": "fantasytown", "file": "cart", "width": 1.34, "height": 0.54},
	"horse_still": {"path": "res://assets/creatures/quaternius/animals/Horse.gltf", "pack": "quaternius-animals",
		"width": 5.68, "height": 4.82, "base": -0.01},
	"fountain_basin": {"pack": "fantasytown", "file": "fountain-round-detail", "width": 2.00, "height": 0.48},
	"stall": {"pack": "fantasytown", "file": "stall-red", "width": 1.00, "height": 1.24},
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
	"crypt_door": {"pack": "graveyard", "file": "crypt-door", "width": 0.33, "depth": 0.13, "height": 0.74},
	"cave_overhang": {"path": "res://assets/cavekit/gate-overhang.glb", "pack": "cavekit", "file": "gate-overhang",
		"width": 4.00, "depth": 2.05, "height": 0.80},
	"grindstone": {"pack": "survival", "file": "workbench-grind", "width": 0.33, "height": 0.28},
	"palisade": {"pack": "survival", "file": "fence-fortified", "width": 0.50, "height": 0.52},
	"barrel_wood": {"pack": "dungeon", "file": "barrel", "width": 0.52, "height": 0.48},
	"roof_gable": {"pack": "fantasytown", "file": "roof-gable", "width": 1.100, "depth": 1.071, "height": 0.571},
	"roof_hip": {"pack": "fantasytown", "file": "roof-gable-end", "width": 1.085, "depth": 1.071, "height": 0.571},
	"roof_pyramid": {"pack": "fantasytown", "file": "roof-point", "width": 1.100, "depth": 1.100, "height": 0.500},
	"arch": {"path": "res://assets/cavekit/gate-rock.glb", "pack": "cavekit", "file": "gate-rock", "width": 4.00, "height": 4.05},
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

const UNDERGROWTH: Dictionary = {
	"shrubs": ["plant", "bush", "bush_large", "bush_small", "bush_c", "bush_f"],
	"flowering": ["bush_flowering", "plant", "bush_flowering", "bush"],
	"brush": ["bush_dry", "bush_thorn", "plant", "bush_dry_b", "bush_small", "bush", "bush_large", "bush_c", "bush_f",
		"bush_double"],
	"ferns": ["fern", "reed"],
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
	"tors": ["outcrop_b", "outcrop_c", "outcrop_e", "outcrop_g", "grey_crag", "head_stone_c"],
	"boulders": ["boulder", "rock", "rock_c", "rock_f", "grey_boulder", "cobble_b", "cobble_c", "rocks_large",
		"boulder_round_a", "boulder_round_b", "boulder_round_c", "head_stone_b", "cathead_b"],
	"stones": ["rock_small", "rock_small_a", "rock_small_c", "rock_flat", "grey_stone", "cobble_a", "stones",
		"pebble_f", "pebble_g", "pebble_j", "head_stone_a"],
	"forest": ["rock_small", "rock", "rocks_low", "slab_grass", "stones", "rock_small_a", "cobble_a"],
	"water": ["pebble_a", "pebble_b", "pebble_c", "pebble_d", "pebble_e", "pebble_h", "pebble_i", "pebble_k",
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
	if bool(entry_of(piece, light).get("rock", false)):
		return true
	return piece.begins_with("rock") or piece.begins_with("outcrop") or piece.begins_with("grey_") \
		or piece.begins_with("pebble") or piece.begins_with("cobble") or piece.begins_with("boulder") \
		or piece in ["scree", "stones", "slab", "slab_grass", "menhir"]

const PLANT_NAMES: Array[String] = ["bush", "brush", "fern", "flower", "grass", "hedge_", "mushrooms_", "plant", "reed", "scrub_", "shrubs", "tufts"]

static func is_plant(piece: String, light: bool = GraphicsWords.light()) -> bool:
	if bool(entry_of(piece, light).get("plant", false)):
		return true
	for name: String in PLANT_NAMES:
		if piece.begins_with(name):
			return true
	return false

static func pool(name: String) -> Array[String]:
	var listed: Array[String] = []
	listed.assign(ROCK_POOLS.get(name, []))
	return present(listed)

static var _present: Dictionary[int, Array] = {}
static func present(pieces: Array[String]) -> Array[String]:
	var key: int = pieces.hash()
	if _present.has(key):
		return _present[key]
	var found: Array[String] = []
	for piece: String in pieces:
		var path: String = path_of(piece)
		if not path.is_empty() and ResourceLoader.exists(path):
			found.append(piece)
	found.make_read_only()
	_present[key] = found
	return found

static func pick(name: String, rng: RandomNumberGenerator, count: int) -> Array[String]:
	var present: Array[String] = pool(name).duplicate()
	var chosen: Array[String] = []
	while chosen.size() < count and not present.is_empty():
		chosen.append(present.pop_at(0 if chosen.is_empty() else rng.randi() % present.size()))
	return chosen

static func draw_tone(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total: float = 0.0
	for weight: Variant in weights.values():
		total += float(weight)
	var roll: float = rng.randf() * total
	for tone: String in weights:
		roll -= float(weights[tone])
		if roll < 0.0:
			return tone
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
const CROWN_KEY: String = "nature_crown|"
const CLUMP_KEY: String = "nature_clump|"
const MADE_KEY: String = "nature"

const TREE_TRIAL_PATH: String = "res://data/props/tree_trial.json"
const TREE_TRIAL_ENV: String = "INDEMMA_TREE_TRIAL"

static func trial_on() -> bool:
	return OS.get_environment(TREE_TRIAL_ENV) != "0"

static func tree_trial() -> Dictionary:
	var read: Variant = JsonFile.fixed(TREE_TRIAL_PATH)
	if not read is Dictionary:
		return {}
	var data: Dictionary = read
	return data if trial_on() else {}

static func trial_wood_names() -> PackedStringArray:
	var read: Variant = JsonFile.fixed(TREE_TRIAL_PATH)
	var names := PackedStringArray()
	if not read is Dictionary:
		return names
	var data: Dictionary = read
	names.append(str(data.get("wood", "Chetwood")).get_slice(",", 0))
	for name: String in data.get("woods", {}):
		names.append(name.capitalize())
	return names

static func trial_wood(room_id: String) -> Dictionary:
	var trial: Dictionary = tree_trial()
	if trial.is_empty():
		return {}
	if room_id in (trial.get("rooms", []) as Array):
		return trial
	for name: String in trial.get("woods", {}):
		var wood: Dictionary = trial["woods"][name]
		if (wood.get("rooms", {}) as Dictionary).has(room_id):
			return wood
	return trial.get("default", {})

static func is_default_wood(wood: Dictionary) -> bool:
	return not wood.is_empty() and not wood.has("rooms")

static func trial_value(wood: Dictionary, key: String, otherwise: Variant) -> Variant:
	if wood.has(key):
		return wood[key]
	return tree_trial().get(key, otherwise)

static func trial_models(named: Variant) -> Array:
	if not named is Array:
		return []
	var found: Array = []
	for model: Variant in named as Array:
		if has(str(model)):
			found.append(str(model))
	return found

const LOOK_KEYS: Dictionary = {"dead": "deep_dead", "young": "young", "young_fir": "young_fir"}
const CLASSIC_LOOKS: Dictionary = {"tree_dead": "dead", "tree_young": "young", "fir_small": "young_fir"}
static func trial_looks() -> Dictionary:
	var trial: Dictionary = tree_trial()
	if trial.is_empty():
		return {}
	var wood: Dictionary = trial.get("default", {})
	var looks: Dictionary = {}
	var trees: Variant = trial_value(wood, "trees", {})
	for look: String in ["0", "1", "2", "3"]:
		var found: Array = trial_models((trees as Dictionary).get(look, []) if trees is Dictionary else [])
		if not found.is_empty():
			looks[look] = found
	for look: String in LOOK_KEYS:
		var found: Array = trial_models(trial_value(wood, LOOK_KEYS[look], []))
		if not found.is_empty():
			looks[look] = found
	return looks

static func classic_look(piece: String) -> String:
	if not (piece.begins_with("tree_") or piece.begins_with("fir_")):
		return ""
	if CLASSIC_LOOKS.has(piece):
		return CLASSIC_LOOKS[piece]
	if piece.begins_with("tree_pale"):
		return "1"
	if piece.begins_with("tree_ancient") or piece.begins_with("tree_mirk"):
		return "3"
	if piece.begins_with("fir_") or piece.begins_with("tree_conifer"): return "2"
	return "0"

static func trial_swap(looks: Dictionary, piece: String, pick: int) -> String:
	var found: Array = TreeSpecies.look_of(looks, piece)
	return piece if found.is_empty() else str(found[posmod(pick, found.size())])

static func trial_swap_pool(looks: Dictionary, pool: Array[String]) -> Array[String]:
	if looks.is_empty():
		return pool
	var swapped: Array[String] = []
	for piece: String in pool:
		var found: Array = TreeSpecies.look_of(looks, piece)
		for each: Variant in (found if not found.is_empty() else [piece]):
			if not str(each) in swapped:
				swapped.append(str(each))
	return swapped

static func is_tree(piece: String, light: bool = GraphicsWords.light()) -> bool:
	return piece.begins_with("tree_") or piece.begins_with("fir_") or is_kit_tree(piece, light)

static func trial_mood(wood: Dictionary, room_id: String, read: String = "") -> String:
	var rooms: Variant = wood.get("rooms", [])
	if rooms is Dictionary:
		return str((rooms as Dictionary).get(room_id, ""))
	return read if is_default_wood(wood) and read in MOOD_NAMES else ""

const MOOD_NAMES: Array[String] = ["dead", "gnarled", "ancient"]

static func read_mood(name: String, description: String) -> String:
	var text: String = RoomWords.normalize(name + ". " + description.replace("\n", " ")).replace("old forest road", "the road")
	var rules: Array[RegEx] = [WordLists.rx("nature_kit.MOOD_DEAD"), WordLists.rx("nature_kit.MOOD_GNARLED"), WordLists.rx("nature_kit.MOOD_ANCIENT")]
	for i: int in range(rules.size()):
		if rules[i].search(text) != null:
			return MOOD_NAMES[i]
	return ""

static func room_mood(catalogue: MapCatalogue, room_id: String) -> String:
	if not is_default_wood(trial_wood(room_id)):
		return ""
	var room: Dictionary = catalogue.rooms.get(room_id, {})
	return read_mood(str(room.get("name", "")), MapCatalogue.first_field(room, "description"))

static func trial_leant(wood: Dictionary, room_id: String, base: Array, read: String = "", species: String = "") -> Array:
	var leant: Array = trial_models(([species] if not species.is_empty() else []) + ((trial_value(wood, "moods", {}) as Dictionary).get(trial_mood(wood, room_id, read), []) as Array))
	if leant.is_empty() or base.is_empty():
		return base
	var mixed: Array = []
	for i: int in range(maxi(1, int(trial_value(wood, "lean", 3)))):
		mixed.append_array(leant)
	mixed.append_array(base)
	return mixed

static func trial_trees(room_id: String, variant: int, own: Array, read: String = "", region: String = "", species: String = "") -> Array:
	var wood: Dictionary = trial_wood(room_id)
	if wood.is_empty():
		return own
	var found: Array = trial_models(TreeSpecies.look_trees(wood, region, variant))
	return trial_leant(wood, room_id, found, read, species) if not found.is_empty() else own

static func trial_deep(room_id: String, read: String = "", region: String = "", species: String = "") -> Dictionary:
	var wood: Dictionary = trial_wood(room_id)
	if wood.is_empty():
		return {}
	var found: Array = trial_models(TreeSpecies.region_value(wood, region, "deep", trial_value(wood, "deep", [])))
	if found.is_empty():
		return {}
	return {"trees": trial_leant(wood, room_id, found, read, species), "dead": trial_models(trial_value(wood, "deep_dead", [])),
		"share": clampf(float(trial_value(wood, "deep_share", 1.0)), 0.05, 1.0),
		"dead_share": float(trial_value(wood, "mood_dead", 0.5)) if trial_mood(wood, room_id, read) == "dead" else -1.0}

static func trial_spec(kind: String, spec: Dictionary, room_id: String) -> Dictionary:
	if kind != "tree":
		return spec
	var wood: Dictionary = trial_wood(room_id)
	var models: Array = trial_models(trial_value(wood, "prop", [])) if not wood.is_empty() else []
	models = models if not models.is_empty() else (trial_looks().get("0", []) as Array)
	if models.is_empty() or (spec.get("pieces", []) as Array).is_empty():
		return spec
	var result: Dictionary = spec.duplicate(true)
	var piece: Dictionary = result["pieces"][0]
	piece["piece"] = str(models[0])
	piece["any"] = models
	piece["widest"] = float(trial_value(wood, "prop_widest", 5.0))
	return result

static func trial_height(kind: String) -> float:
	if not is_kit_tree(kind):
		return 1.0
	return float((tree_trial().get("heights", {}) as Dictionary).get(kind, 1.0))

static func trial_tall(room_id: String, read: String = "") -> float:
	var wood: Dictionary = trial_wood(room_id)
	if wood.is_empty():
		return 1.0
	return float((trial_value(wood, "mood_heights", {}) as Dictionary).get(trial_mood(wood, room_id, read), 1.0)) * float(wood.get("height", 1.0))

static func trial_crown(room_id: String, tree_scale: float = 1.0) -> float:
	var wood: Dictionary = trial_wood(room_id)
	if wood.is_empty():
		return 1.0
	if wood.has("crown_share") or not wood.get("crown_shares") is Dictionary:
		return clampf(float(wood.get("crown_share", 1.0)), 0.1, 1.0)
	return clampf(crown_between(wood["crown_shares"], tree_scale), 0.1, 1.0)

static func trial_crown_least(room_id: String) -> float:
	var wood: Dictionary = trial_wood(room_id)
	return clampf(float(wood.get("crown_least", 1.0)), 0.1, 1.0) if not wood.is_empty() else 1.0

static func crown_between(shares: Dictionary, tree_scale: float) -> float:
	var points: Array[Vector2] = []
	for key: Variant in shares:
		points.append(Vector2(float(str(key)), float(shares[key])))
	if points.is_empty():
		return 1.0
	points.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	if tree_scale <= points[0].x:
		return points[0].y
	for i: int in range(1, points.size()):
		if tree_scale <= points[i].x:
			return lerpf(points[i - 1].y, points[i].y, (tree_scale - points[i - 1].x) / maxf(points[i].x - points[i - 1].x, 0.0001))
	return points[-1].y

static func is_kit_tree(piece: String, light: bool = GraphicsWords.light()) -> bool:
	return not PIECES.has(piece) and bool(entry_of(piece, light).get("tree", false))

static func entry_of(piece: String, light: bool = GraphicsWords.light()) -> Dictionary:
	var model: Dictionary = ModelSet.entry_in(piece, light)
	return model if not model.is_empty() else PIECES[piece] if PIECES.has(piece) else ImportedPieces.row(piece)

static func way_pieces(kind: String, material: String) -> Array[String]:
	var found: Array[String] = []
	var ways: Dictionary = ImportedPieces.column("way")
	for piece: String in ways:
		var way: Dictionary = ways[piece] if ways[piece] is Dictionary else {}
		if str(way.get("kind", "")) == kind and material in (way.get("materials", []) as Array) \
				and ResourceLoader.exists(path_of(piece)):
			found.append(piece)
	found.sort()
	return found

static func available() -> bool:
	return ResourceLoader.exists(path_of("tree_broadleaf"))

static func path_of(piece: String, light: bool = GraphicsWords.light()) -> String:
	var entry: Dictionary = entry_of(piece, light)
	if entry.is_empty():
		return ""
	if entry.has("path"):
		return str(entry["path"])
	return ROOT % [entry["pack"], entry["file"]]

static func has(piece: String) -> bool:
	return not entry_of(piece).is_empty()

static func height_of(piece: String, light: bool = GraphicsWords.light()) -> float:
	return float(entry_of(piece, light).get("height", 1.0))

static func width_of(piece: String, light: bool = GraphicsWords.light()) -> float:
	return float(entry_of(piece, light).get("width", 1.0))

static func depth_of(piece: String, light: bool = GraphicsWords.light()) -> float:
	var entry: Dictionary = entry_of(piece, light)
	return float(entry.get("depth", entry.get("width", 1.0)))

static func radius_of(piece: String, light: bool = GraphicsWords.light()) -> float:
	return float(entry_of(piece, light).get("width", 1.0)) * 0.5

static func base_of(piece: String, light: bool = GraphicsWords.light()) -> float:
	return float(entry_of(piece, light).get("base", 0.0))

static func scale_for(piece: String, height: float, light: bool = GraphicsWords.light()) -> float:
	var native: float = height_of(piece, light)
	return height / native if native > 0.0 else 1.0
