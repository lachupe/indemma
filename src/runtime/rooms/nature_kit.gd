class_name NatureKit
extends RefCounted

# Semantic access to the outdoor meshes, mirroring CaveKit underground.
#
# Terrain code asks for a conifer or a boulder; nothing outside this file knows which pack
# answers or what the file is called. Every piece is a single surface, so a room's scatter
# still batches into one MultiMesh per kind.
#
# Native sizes are recorded here because the scatter has to know a piece's real footprint
# before it places it -- a tree scaled to stand seven units tall is no use if its crown
# then covers the middle of the room.
#
# Sources: Kenney Nature Kit, Survival Kit, Mini Forest, Mini Dungeon and Castle Kit, all
# CC0. See data/asset-provenance.json. Beside the terrain pieces it also names the props MapProps
# stands in rooms: furniture, arms, tools and the like.

## Each pack keeps its own directory, because each ships its own colour map and pieces from
## one pack read the wrong palette if they are made to share another's.
const ROOT: String = "res://assets/nature/%s/%s.glb"
## The Meshy rustic bushes (PIECES' bush roles) and their reduced copies, by the model's letter or name.
const RUSTIC: String = "res://assets/props/meshy-rustic/Rustic_Bush_%s.glb"
const RUSTIC_LOD: String = "res://assets/props/meshy-rustic-lod/Rustic_Bush_%s_Lod.glb"

## Semantic name -> pack and file, and the piece's own width and height before scaling.
const PIECES: Dictionary = {
	# Trees, undergrowth and rock are the Nature Kit's (see TREES and the tones in Palette): one
	# flat colour per material, so bark, leaves and moss each take a colour of their own rather
	# than one colormap muted as a whole, which left the survival kit's trees grey-mint with
	# green trunks and its birches salmon pink. `width` is the footprint across its wider side.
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
	# The trees of a dark wood (TerrainDressing.dress_deep_forest()): tall, narrow firs and dark broadleaves.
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
	# The bushes (FEAT bushes record): the Meshy rustic set (data/asset-provenance.json meshy-rustic-timber-stone; the
	# user, 2026-10-25, of the Kenney bushes: "too shiny and too lowpoly for the picked style") in place of the Nature
	# Kit's plant_bush* (16-104 triangles), under the same role names. A drawn piece is the model as made (about 4,000
	# triangles; Wide and Double 6,000) with its reduced copy (`lod`, 650-800: tools/blender/bush_reduce.py,
	# assets/props/meshy-rustic-lod/) appended as its level of detail (with_lod()), so the renderer draws the whole mesh
	# near the camera only; under Barrier detail "light" (GraphicsSettings.live_barrier_detail()) the reduced copy alone.
	# A `reduced` piece is the reduced copy always: a hedgerow's leaves and masses, the dry ones. `albedo` multiplies the
	# model's own colour (dry, brown-olive bushes for scrub and thorny brush). Each copy stands in its model's own frame
	# (its foot on the origin, centred), measured as tools/bush_lineup.gd measures; `width` is along z, its longer side.
	"plant": {"path": RUSTIC % "A", "lod": RUSTIC_LOD % "A", "width": 0.160, "depth": 0.107, "height": 0.0704},
	# The one bush fixed first (the user, 2026-10-25, of the lineup: "plastic and burned by the fire"): its leaves keep more of
	# their green (`saturation`, times the room's) and their light under the country's tint (`gain`), and its copies were
	# reduced welded (bush_reduce.py --weld), so they are a surface and not shards.
	"bush": {"path": RUSTIC % "B", "lod": RUSTIC_LOD % "B", "width": 0.132, "depth": 0.116, "height": 0.0689,
		"saturation": 2.6, "gain": 1.45},
	"bush_small": {"path": RUSTIC % "D", "lod": RUSTIC_LOD % "D", "width": 0.162, "depth": 0.097, "height": 0.0737},
	"bush_large": {"path": RUSTIC % "Wide", "lod": RUSTIC_LOD % "Wide", "width": 0.175, "depth": 0.170, "height": 0.0694},
	"bush_triangle": {"path": RUSTIC % "E", "lod": RUSTIC_LOD % "E", "width": 0.162, "depth": 0.103, "height": 0.0694},
	"bush_c": {"path": RUSTIC % "C", "lod": RUSTIC_LOD % "C", "width": 0.162, "depth": 0.107, "height": 0.0724},
	"bush_f": {"path": RUSTIC % "F", "lod": RUSTIC_LOD % "F", "width": 0.161, "depth": 0.105, "height": 0.0730},
	"bush_double": {"path": RUSTIC % "Double", "lod": RUSTIC_LOD % "Double", "width": 0.266, "depth": 0.171, "height": 0.0694},
	# Scrub and thorny brush: dry copies, reduced.
	"bush_dry": {"path": RUSTIC % "C", "lod": RUSTIC_LOD % "C", "reduced": true, "albedo": "d8c79a",
		"width": 0.162, "depth": 0.107, "height": 0.0724},
	"bush_dry_b": {"path": RUSTIC % "F", "lod": RUSTIC_LOD % "F", "reduced": true, "albedo": "cdb98f",
		"width": 0.161, "depth": 0.105, "height": 0.0730},
	"bush_thorn": {"path": RUSTIC % "E", "lod": RUSTIC_LOD % "E", "reduced": true, "albedo": "a89a7c",
		"width": 0.162, "depth": 0.103, "height": 0.0694},
	# A hedgerow's leaves: the reduced copies (HEDGE_PLANTS, the "hedge" accent, HEDGE_MASSES).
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
	# A flowering bush (the Stylized Nature MegaKit, Quaternius, CC0; copied to assets/nature/megakit-bushes/ as its rocks
	# were): cut-out leaf cards (Palette.CUTOUT_SHADER), leaves and flowers two surfaces. For a meadow.
	"bush_flowering": {"path": "res://assets/nature/megakit-bushes/Bush_Common_Flowers.gltf", "pack": "megakit-bushes",
		"file": "Bush_Common_Flowers", "width": 1.965, "height": 1.582, "centre": true},
	"boulder": {"pack": "naturekit", "file": "rock_largeD", "width": 1.07, "height": 0.57},
	"rock": {"pack": "naturekit", "file": "rock_largeB", "width": 1.02, "height": 0.43},
	"rock_flat": {"pack": "naturekit", "file": "rock_largeE", "width": 1.10, "height": 0.29},
	"rock_small": {"pack": "naturekit", "file": "rock_smallB", "width": 0.36, "height": 0.18},
	"rock_tall": {"pack": "naturekit", "file": "rock_tallB", "width": 0.77, "height": 0.88},
	# More of the kit's rocks, so a bank or the foot of one is not one stone over and over.
	"rock_c": {"pack": "naturekit", "file": "rock_largeC", "width": 1.06, "height": 0.32},
	"rock_f": {"pack": "naturekit", "file": "rock_largeF", "width": 1.10, "height": 0.48},
	"rock_small_a": {"pack": "naturekit", "file": "rock_smallA", "width": 0.36, "height": 0.19},
	"rock_small_c": {"pack": "naturekit", "file": "rock_smallC", "width": 0.36, "height": 0.12},
	"rock_small_flat": {"pack": "naturekit", "file": "rock_smallFlatA", "width": 0.50, "height": 0.06},
	"slab": {"pack": "survival", "file": "rock-flat", "width": 1.79, "height": 0.19, "rock": true, "tone": 0.78},
	"slab_grass": {"pack": "survival", "file": "rock-flat-grass", "width": 1.79, "height": 0.23},
	# More of the kit's growth for a hedgerow (RoomHedges.hedge_run()): a young broadleaf and a slender one, whose
	# crowns grow in its body and the slender one standing up out of it whole; small firs where the country is wooded.
	# Measured as tools/kit_probe.gd measures; the slender tree stands a little off its origin.
	"tree_young": {"pack": "naturekit", "file": "tree_simple", "width": 0.41, "height": 1.52},
	"tree_slender": {"pack": "naturekit", "file": "tree_thin", "width": 0.68, "height": 1.49},
	"fir_small": {"pack": "naturekit", "file": "tree_pineSmallA", "width": 0.50, "height": 0.97},
	"fir_round": {"pack": "naturekit", "file": "tree_pineRoundE", "width": 0.53, "height": 1.26},
	"stones": {"pack": "forest", "file": "stones", "width": 0.90, "height": 0.45, "rock": true},
	"scree": {"pack": "naturekit", "file": "rock_largeA", "width": 1.02, "height": 0.26},
	"fence": {"pack": "forest", "file": "fence", "width": 1.10, "height": 0.40},
	"campfire": {"pack": "survival", "file": "campfire-pit", "width": 0.28, "height": 0.11},
	"tent": {"pack": "survival", "file": "tent", "width": 0.56, "height": 0.49},
	# No barrel: the survival kit's is a yellow plastic drum, which is not Middle-earth
	# whatever a settlement would otherwise keep outside its door.
	"crate": {"pack": "survival", "file": "box", "width": 0.25, "height": 0.25},
	"pot": {"pack": "dungeon", "file": "pot", "width": 0.60, "height": 0.43},
	"banner": {"pack": "dungeon", "file": "banner", "width": 0.60, "height": 0.65},
	"flag": {"pack": "forest", "file": "flag", "width": 0.43, "height": 0.75},
	"target": {"pack": "forest", "file": "target", "width": 0.55, "height": 0.58},
	# The castle kit's grass hill tile, no longer scattered: hills are shaped in the ground itself
	# now (TerrainFacts.relief_height), and the tile's square base showed on every slope.
	"mound": {"pack": "castle", "file": "ground-hills", "width": 1.00, "height": 0.29},
	# Crags: tall rock that stands up, stretched further for a mountain.
	"outcrop": {"pack": "naturekit", "file": "rock_tallA", "width": 0.98, "height": 1.00},
	"outcrop_b": {"pack": "naturekit", "file": "rock_tallH", "width": 0.66, "height": 0.71},
	"outcrop_c": {"pack": "naturekit", "file": "rock_tallI", "width": 0.46, "height": 0.81},
	"outcrop_small": {"pack": "castle", "file": "rocks-small", "width": 1.11, "height": 0.50, "rock": true},
	# Every other rock the packs have (TODO 4.3: "use everything available, esp. where it fits"), measured as
	# tools/kit_probe.gd measures. The Nature Kit's tall rocks not used before, and its grey stone_ set: one flat
	# material, 'stone', drawn in its tone (Palette.TONES), cooler than the rock's 'dirt'. They were left out because
	# they came out nearly white; that was the kit's own pale blue (ddf2f5) only muted, before 'stone' had a tone.
	"outcrop_d": {"pack": "naturekit", "file": "rock_tallC", "width": 0.46, "height": 0.78},
	"outcrop_e": {"pack": "naturekit", "file": "rock_tallE", "width": 0.53, "height": 0.44},
	"outcrop_f": {"pack": "naturekit", "file": "rock_tallG", "width": 0.49, "height": 0.78},
	"outcrop_g": {"pack": "naturekit", "file": "rock_tallJ", "width": 0.54, "height": 0.62},
	"grey_boulder": {"pack": "naturekit", "file": "stone_largeA", "width": 1.02, "height": 0.26},
	"grey_slab": {"pack": "naturekit", "file": "stone_largeC", "width": 1.06, "height": 0.32},
	"grey_stone": {"pack": "naturekit", "file": "stone_smallA", "width": 0.36, "height": 0.19},
	"grey_crag": {"pack": "naturekit", "file": "stone_tallB", "width": 0.77, "height": 0.88},
	# The textured packs' rocks, each drawn from its pack's colour map with the rock's grain (`rock`, mesh()) and, where
	# the colour map is paler than the rock round it, darkened by `tone` (the source material's albedo, which Palette.shade
	# multiplies in), so that none stands out white.
	"cobble_a": {"pack": "survival", "file": "rock-a", "width": 0.62, "height": 0.39, "rock": true},
	"cobble_b": {"pack": "survival", "file": "rock-b", "width": 0.83, "height": 0.42, "rock": true},
	"cobble_c": {"pack": "survival", "file": "rock-c", "width": 0.78, "height": 0.51, "rock": true},
	"rocks_large": {"pack": "castle", "file": "rocks-large", "width": 1.35, "height": 0.50, "rock": true},
	"rocks_low": {"pack": "forest", "file": "rocks-low", "width": 1.00, "height": 0.52, "rock": true},
	# The Stylized Nature MegaKit's rocks and pebbles (Quaternius, CC0), copied out of the pack's .gdignore'd folder into
	# assets/nature/megakit-rocks/. Modelled off their origin, so `centre` stands each on its middle.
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
	# The EmacEArt town pack's rocks, where the pack is installed (it is gitignored; TownKit): its level of detail LOD1,
	# drawn from the pack's one palette texture, as its buildings are (TownKit.source_material()). Without the pack these
	# are simply missing and the pools (pool()) go without them.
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
	# Props: what the map says stands in a room, placed by MapProps. `base` is where the
	# mesh's origin sits relative to its underside, for the few pieces not modelled standing
	# on the floor, so they can be lifted onto it.
	# The chest is Quaternius's iron-banded one (Ultimate RPG Items, CC0) rather than the survival
	# kit's small rounded one, so that a chest the room's words name looks like the one MUME lists
	# there, which the container view draws with the same model.
	"chest": {"path": "res://assets/props/quaternius-items/Chest_Closed.fbx", "pack": "quaternius-items",
		"file": "Chest_Closed", "width": 0.95, "height": 0.82},
	# A hobbit-hole's round window (Smial), Quaternius's, fetched from Poly Pizza (CC0).
	"round_window": {"path": "res://assets/props/quaternius-village/Round_Window.glb", "pack": "quaternius-village",
		"file": "Round_Window", "width": 0.38, "height": 0.38},
	# Native heights as the merged mesh measures (NatureKit.mesh()): a rule's height is then what is drawn (0.85, 0.8).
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
	# The anvil with its hammer lying on top (the scene's second node, 0.2958 up): 0.3358 together.
	"anvil": {"pack": "survival", "file": "workbench-anvil", "width": 0.32, "height": 0.3358},
	"hammer": {"pack": "survival", "file": "tool-hammer", "width": 0.09, "height": 0.15},
	"pickaxe": {"pack": "survival", "file": "tool-pickaxe", "width": 0.18, "height": 0.24},
	"timbering": {"pack": "dungeon", "file": "wood-support", "width": 1.09, "height": 1.00},
	"stone_pile": {"pack": "survival", "file": "resource-stone-large", "width": 0.38, "height": 0.16},
	"planks": {"pack": "survival", "file": "resource-planks", "width": 0.63, "height": 0.09},
	"bucket": {"pack": "survival", "file": "bucket", "width": 0.14, "height": 0.19},
	# From the room-content survey (docs/current/props-and-figures.md, "Where a prop stands"): pieces the map's words asked
	# for that the packs above did not have. The Nature Kit is flat-coloured rather than
	# textured; the Graveyard and Fantasy Town kits each ship their own colormap.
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
	# The elven street lamp (Meshy, TODO FEAT.3; data/asset-provenance.json meshy-wall-kits-2026-10-06): the `lamp`
	# prop's elven appearance (data/props/rules.json), modelled about its middle.
	"lamp_post_elven": {"path": "res://assets/props/meshy-elven/Elven_Street_Lamp.glb", "width": 0.60, "height": 1.90, "base": -0.95},
	# Tripo P1 props (docs/current/assets-and-models.md, "Tripo"; data/asset-provenance.json tripo-trial-2026-10-06), prompted from the room
	# texts: "black granite boulders" with "dark mosses and lichens" on one side; "a large headstone", plain and rounded,
	# no cross. Standing on y 0, centred, front to +Z.
	"boulder_tripo": {"path": "res://assets/props/tripo/Boulder_Tripo.glb", "width": 1.33, "height": 1.10},
	"headstone_tripo": {"path": "res://assets/props/tripo/Headstone_Tripo.glb", "width": 0.57, "height": 0.90},
	# "Wooden provision crates are stacked neatly along the perimeter": made at 1,000 faces, since at 500 P1 left both
	# ends open.
	"crate_tripo": {"path": "res://assets/props/tripo/Crate_Tripo.glb", "width": 1.22, "height": 0.70},
	"iron_fence": {"pack": "graveyard", "file": "iron-fence", "width": 1.00, "height": 0.88},
	"brazier": {"pack": "graveyard", "file": "fire-basket", "width": 0.42, "height": 0.17},
	"urn": {"pack": "graveyard", "file": "urn-round", "width": 0.26, "height": 0.38},
	# Its shafts point to -Z, its wheels are at the middle; it is 0.89 across and 1.34 long.
	"cart_kit": {"pack": "fantasytown", "file": "cart", "width": 1.34, "height": 0.54},
	# The Quaternius horse (Ultimate Animated Animals, CC0) that draws a wagon (the `wagon` kind): the rigged mob
	# model's mesh taken on its own, so it stands in its bind pose, still, facing +Z. 5.68 nose to tail, 4.82 to the
	# ears; the mob of the same model (EntityView) is 2.0 tall.
	"horse_still": {"path": "res://assets/creatures/quaternius/animals/Horse.gltf", "pack": "quaternius-animals",
		"width": 5.68, "height": 4.82, "base": -0.01},
	"fountain_basin": {"pack": "fantasytown", "file": "fountain-round-detail", "width": 2.00, "height": 0.48},
	"stall": {"pack": "fantasytown", "file": "stall-red", "width": 1.00, "height": 1.24},
	# The mill pieces are the moving part only -- a wheel, a set of sails -- modelled about
	# their axle; the building each turns on is built by RoomObjectView.
	"waterwheel": {"pack": "fantasytown", "file": "watermill", "width": 1.80, "height": 1.80, "base": -0.90},
	"windmill_sails": {"pack": "fantasytown", "file": "windmill", "width": 3.11, "height": 3.11, "base": -1.56},
	"ladder": {"pack": "forest", "file": "ladder", "width": 0.51, "height": 1.00},
	"portcullis": {"pack": "castle", "file": "metal-gate", "width": 0.70, "height": 0.73},
	# The castle kit's round tower, its battlements and its door, for a local space drawn as the
	# model of a tower or a gate (PortalIcon). The door is modelled thin along X, its face across Z.
	"tower_round": {"pack": "castle", "file": "tower-base", "width": 1.00, "height": 1.31},
	"tower_battlements": {"pack": "castle", "file": "tower-top", "width": 1.00, "height": 0.13},
	"tower_door": {"pack": "castle", "file": "door", "width": 0.36, "height": 0.61},
	# The castle kit's hexagonal tower, for a dark tower (PortalIcon): its squat ground storey with the
	# door, the shaft stacked over it, the battlement ring -- which also rims a shaft down -- and the
	# pointed roof.
	"dark_tower_foot": {"pack": "castle", "file": "tower-hexagon-mid", "width": 0.95, "depth": 0.82, "height": 0.46},
	"dark_tower_shaft": {"pack": "castle", "file": "tower-hexagon-base", "width": 0.90, "depth": 0.78, "height": 1.31},
	"dark_tower_top": {"pack": "castle", "file": "tower-hexagon-top", "width": 0.86, "depth": 0.75, "height": 0.13},
	"dark_tower_roof": {"pack": "castle", "file": "tower-hexagon-roof", "width": 0.98, "depth": 0.85, "height": 0.83},
	# A hut, from the fantasy town kit: a panel of planking (a unit cell's east face; turned for the
	# other three), the same with a door in it, and a steep pointed roof.
	"hut_wall": {"pack": "fantasytown", "file": "wall-wood", "width": 1.00, "height": 1.00},
	"hut_door": {"pack": "fantasytown", "file": "wall-wood-door", "width": 1.00, "height": 1.00},
	"hut_roof": {"pack": "fantasytown", "file": "roof-high-point", "width": 1.10, "depth": 1.10, "height": 1.00},
	# The graveyard kit's crypt door, the way into a barrow or a tomb.
	"crypt_door": {"pack": "graveyard", "file": "crypt-door", "width": 0.33, "depth": 0.13, "height": 0.74},
	# The cave kit's overhanging brow of rock, over a cave's mouth; modelled at the kit's own room
	# scale, its underside 3.25 over the floor.
	"cave_overhang": {"path": "res://assets/cavekit/gate-overhang.glb", "pack": "cavekit", "file": "gate-overhang",
		"width": 4.00, "depth": 2.05, "height": 0.80},
	"grindstone": {"pack": "survival", "file": "workbench-grind", "width": 0.33, "height": 0.28},
	"palisade": {"pack": "survival", "file": "fence-fortified", "width": 0.50, "height": 0.52},
	"barrel_wood": {"pack": "dungeon", "file": "barrel", "width": 0.52, "height": 0.48},
	# Roofs, for the lids over buildings. Their ridges run along X and they slope down in Z,
	# which is read off the geometry rather than guessed: a gable's top edge is a line of
	# vertices at z = 0 spanning the full width, and the hipped end's is half of one reaching
	# from the middle to +X, so that piece hips towards its own -X.
	#
	# `depth` is the span across the ridge, which for these is a separate question from the
	# width and cannot be inferred from it.
	"roof_gable": {"pack": "fantasytown", "file": "roof-gable", "width": 1.100, "depth": 1.071, "height": 0.571},
	"roof_hip": {"pack": "fantasytown", "file": "roof-gable-end", "width": 1.085, "depth": 1.071, "height": 0.571},
	"roof_pyramid": {"pack": "fantasytown", "file": "roof-point", "width": 1.100, "depth": 1.100, "height": 0.500},
	# The cave kit's rock arch, at the kit's own room scale, read where it already lives.
	"arch": {"path": "res://assets/cavekit/gate-rock.glb", "pack": "cavekit", "file": "gate-rock", "width": 4.00, "height": 4.05},
}

## Which tree each forest variant is made of: broadleaf, birchwood, conifer, old dense wood.
const FOREST_TREES: Array[String] = [
	"tree_broadleaf", "tree_pale", "tree_conifer", "tree_ancient",
]

## The trees each kind of wood mixes, the first being the one it is named after. One tree
## repeated across a whole wood was what made it look like a toy set; four of a kind, of
## differing shapes, read as a wood.
const TREES: Dictionary = {
	"tree_broadleaf": ["tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_c", "tree_broadleaf_d"],
	"tree_pale": ["tree_pale", "tree_pale_b", "tree_pale_c", "tree_pale_d"],
	"tree_conifer": ["tree_conifer", "tree_conifer_b", "tree_conifer_c", "tree_conifer_d"],
	"tree_ancient": ["tree_ancient", "tree_ancient_b", "tree_ancient_c", "tree_ancient_d"],
	"tree_mirk": ["tree_mirk", "tree_mirk_b", "tree_ancient_c", "tree_mirk_c", "tree_ancient", "tree_mirk_d"],
}

## What grows low down, by kind of place: the shrubs, ferns and tufts undergrowth is drawn
## from, most common first.
const UNDERGROWTH: Dictionary = {
	"shrubs": ["plant", "bush", "bush_large", "bush_small", "bush_c", "bush_f"],
	# A meadow's (TerrainDressing.dress_field(), its flowering look): a flowering bush among the leafy ones.
	"flowering": ["bush_flowering", "plant", "bush_flowering", "bush"],
	# Scrubland (TerrainDressing.dress_brush()): dry and thorny bushes first, a green one among them.
	"brush": ["bush_dry", "bush_thorn", "plant", "bush_dry_b", "bush_small"],
	"ferns": ["fern", "reed"],
	"tufts": ["grass", "grass_large", "grass_leafs"],
	"stones": ["rock_small", "rock", "rock_flat", "grey_stone", "cobble_a", "rock_small_a", "pebble_f", "stones"],
}

## What a rocky bank is built from, stone by stone: broad boulders and low slabs, and a few that
## stand up. A bank never puts the same one twice side by side; see
## RoomBorders.inline_run(). The first is the rock a bank's face and a plinth are drawn in.
## Every pack's boulders are in it, the grey stone_ ones among them (rendered grey, not white, since
## 'stone' has its tone), the EmacEArt ones only where that pack is installed (pool()).
const BANK_ROCKS: Array[String] = [
	"boulder", "rock", "rock_c", "rock_f", "rock_flat", "rock_tall", "outcrop", "outcrop_b",
	"grey_boulder", "cobble_b", "grey_slab", "cobble_c", "rocks_large", "boulder_round_a", "boulder_round_b",
	"head_stone_b", "head_stone_c",
]
## What a hedgerow is grown from where it is a row of single bushes (the old natural run, a door of growth): the
## bushes' reduced copies.
const HEDGE_PLANTS: Array[String] = ["hedge_leaf_a", "hedge_leaf_wide", "hedge_leaf_b", "hedge_leaf_d"]
## What lies at the foot of a bank or a hedge.
const FOOT_STONES: Array[String] = ["rock_small", "rock_small_a", "rock_small_c", "rock_small_flat", "grey_stone",
	"cobble_a", "pebble_b", "pebble_h", "head_stone_a"]

## The rock that fits each kind of place (MapTerrain.dress_*): a room draws a few of its pool's pieces (pick()), so
## neighbouring rooms differ and a room is not all one stone. Every rock in the packs is in one or more of them.
## Crags stand up on a mountain; tors on a craggy hilltop; boulders lie on hills and in the fields; stones are strewn
## anywhere; a wood's floor has mossy rock among its roots; a river's bed and banks rounded, water-worn stones and
## pebbles; scree and shelves of rock lie on the mountains' slopes.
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

## The tones rock is drawn in, as a multiplier on its own colour: warm brown-grey, neutral, cool blue-grey, dark and
## wet. Rock was the lightest thing in a field, pale grey under the sun: "I think I didn't like full all-white rocks
## everywhere." Each is darker than the rock's own tone, and a room mixes two of them (TerrainDressing.rock_tone()).
const ROCK_TONES: Dictionary = {
	"warm": Color(0.87, 0.81, 0.73),
	"neutral": Color(0.82, 0.81, 0.79),
	"cool": Color(0.74, 0.78, 0.84),
	"dark": Color(0.68, 0.67, 0.64),
	"wet": Color(0.61, 0.62, 0.66),
	# The land's own rock, for a cliff (MapRoomView.build_cliff(), cliff_colour(); round 8 of docs/current/map-knowledge.md, "The relief reading"):
	# not a tone a room's rock is drawn from. It is over 1 because a cliff's vertex colour carries the shade of its
	# facets, the land's relief light and the row's streaks under it, each at the most 1 (MapRoomView.
	# CLIFF_LIGHT_MOST): set so that a cliff's facet at its mean shade comes out as the land's rock (the mountains'
	# ground of the shipped layers) does at the same normal, by tools/slope_light_probe.gd --cliff.
	# E26b (2026-10-18): the mountains' ground went from 75736c to 62625e, a sixth darker; the tone with it.
	"cliff": Color(1.56, 1.53, 1.46),
}
## Which tones rock takes by terrain, and how often: the mountains cool and grey, hills and fields warmer, a wood's
## floor dark with moss and shade, and by water wet.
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

## Whether a piece is rock, for what settles into the ground and takes a rock's tone.
static func is_rock(piece: String) -> bool:
	if bool(entry_of(piece).get("rock", false)):
		return true
	return piece.begins_with("rock") or piece.begins_with("outcrop") or piece.begins_with("grey_") \
		or piece.begins_with("pebble") or piece.begins_with("cobble") or piece.begins_with("boulder") \
		or piece in ["scree", "stones", "slab", "slab_grass", "menhir"]

## The beginnings of the names of the pieces that grow out of the ground (is_plant()).
const PLANT_NAMES: Array[String] = ["bush", "brush", "fern", "flower", "grass", "hedge_", "mushrooms_", "plant", "reed", "scrub_", "shrubs", "tufts"]

## Whether a piece is a plant that grows out of the ground (a bush, a hedge, grass, ferns, flowers, scrub; not a tree, which stands on
## its trunk): what MapProps.seat() beds into a slope as far as a stone (MapProps.BED_PLANT).
static func is_plant(piece: String) -> bool:
	if bool(entry_of(piece).get("plant", false)):
		return true
	for name: String in PLANT_NAMES:
		if piece.begins_with(name):
			return true
	return false

## The pieces of a pool (ROCK_POOLS) whose meshes are here: the EmacEArt ones only where that pack is installed.
static func pool(name: String) -> Array[String]:
	var listed: Array[String] = []
	listed.assign(ROCK_POOLS.get(name, []))
	return present(listed)

## The pieces of `pieces` whose meshes are here, in order; remembered by the list. The list handed out is the one
## remembered, and read-only: a caller that appended to it changed what every later caller was given (BandGrowth.band_steep(),
## 2026-10-02: the trees of a side followed how many sides had been built before it). Copy it to change it.
static var _present: Dictionary[int, Array] = {}
static func present(pieces: Array[String]) -> Array[String]:
	var key: int = pieces.hash()
	if _present.has(key):
		return _present[key]
	var found: Array[String] = []
	for piece: String in pieces:
		if mesh(piece) != null:
			found.append(piece)
	found.make_read_only()
	_present[key] = found
	return found

## `count` pieces of pool `name`, drawn with `rng`, the first always the pool's own first where it is here so a room
## still has its commonest rock: what one room draws its rock from.
static func pick(name: String, rng: RandomNumberGenerator, count: int) -> Array[String]:
	var present: Array[String] = pool(name).duplicate()
	var chosen: Array[String] = []
	while chosen.size() < count and not present.is_empty():
		chosen.append(present.pop_at(0 if chosen.is_empty() else rng.randi() % present.size()))
	return chosen

## One of ROCK_TONES by `weights` (tone name to weight), drawn with `rng`.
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
## What a hedgerow along a closed side of open country grows (RoomHedges.hedge_run()), by how high a stretch of
## it stands: masses of growth (HEDGE_MASSES, clump()), each one mesh, low bands of bushes where it is scrub, and to a
## person's height or over it elsewhere. A wood's hedgerow has dark fir crowns in it too. Pools of their own, so that a
## door of growth (MapRoomView.hang_clump_leaf()) keeps HEDGE_PLANTS. The leafy bushes stood alone in these pools once,
## and so did single crowns: a bush's leaves splay out from a narrow foot and cover a third of the ground under them, so a
## stretch of bushes read from above and at eye level as tufts with the ground between them, a gap in the hedge; a crown
## drawn out along the edge stood as a smooth dome, a boulder.
const HEDGE_SCRUB: Array[String] = ["scrub_low", "scrub_bramble", "scrub_mixed", "scrub_thorn"]
const HEDGE_BODY: Array[String] = ["hedge_oak", "hedge_round", "hedge_young", "hedge_bramble", "hedge_mixed"]
const HEDGE_TALL: Array[String] = ["tall_round", "tall_mixed", "tall_oak"]
const HEDGE_WOOD: Array[String] = ["wood_fir", "hedge_oak", "wood_mixed", "hedge_round", "wood_dark", "hedge_young"]
## The leafy bushes alone, which a hedgerow no longer grows on their own: they are its masses' leaves (HEDGE_MASSES).
## tests/variance_smoke.gd counts any it finds in a hedgerow.
const HEDGE_LEAFY: Array[String] = ["hedge_leaf_d", "hedge_leaf_b", "hedge_leaf_wide", "hedge_leaf_a"]
## The trees whose crowns a hedgerow's masses are grown from (crown()).
const HEDGE_CROWNS: Array[String] = ["tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_d", "tree_young", "tree_slender",
	"fir_round", "tree_conifer_b"]
## A hedgerow's masses, one mesh each (clump()). Each part is [the piece, where its foot stands, its size, its turn (Euler
## angles), how light it is], in the pieces' own units: x along the hedge, z across it.
## The open country's masses (scrub, hedge and tall) are the Meshy rustic bushes' reduced copies (the bushes record): four
## copies of ONE bush each, so that a mass is one textured surface in that bush's material, packed along the hedge (a bush
## is long along z, so each is turned about a quarter round), two more raised on them (the tall ones in three tiers),
## each stretched up a little; how light is the
## vertex colour the palette's shader multiplies in. Scrub is a low band about three times as long as it is high, the hedge
## about two, the tall ones a little longer than high: each is drawn to its stretch's height (RoomHedges.hedge_run())
## and not much out of its own shape. The thorny ones (bramble, thorn) are the dry copies.
## A wood's masses are crowns (HEDGE_CROWNS, crown()) grown into each other, a fir among them, drawn in the lightest part's
## flat material, each part's colour over it (part_tone()); the Kenney bushes that stood out of their tops are gone with the
## Kenney bushes.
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
## The trees that now and then stand up out of a hedgerow: broadleaves in open country, a pale one among them, small firs
## where the country on both sides of it is wooded. Only trees whose leaves start low, since a tree in a hedgerow is drawn
## whole in its leaves' colour and the hedge hides its trunk (RoomHedges.build_hedge_tree()): the young tree and the
## birch stand on a long bare trunk.
const HEDGE_TREES: Array[String] = ["tree_broadleaf", "tree_slender", "tree_broadleaf_d", "tree_pale_d", "tree_broadleaf"]
const HEDGE_FIRS: Array[String] = ["fir_small", "fir_round", "fir_small"]
## How much darker or warmer each stretch of a hedgerow is drawn than the room's colours: from the deep green of holly
## and yew to the warm olive-brown of hawthorn and bramble, still muted. A wall's SHADES (MapRoomView) stay within a
## tenth of the room's own colour, which left the shrubs the colour of the field they stand in, so a hedge hardly read
## as one. Five, so the materials stay few and shared across rooms.
const HEDGE_SHADES: Array[Color] = [
	Color(0.72, 0.75, 0.68), Color(0.82, 0.84, 0.75), Color(0.9, 0.89, 0.77),
	Color(1.0, 0.93, 0.76), Color(1.04, 1.03, 0.96),
]

static var _cache: Dictionary[String, Mesh] = {}

## Pieces brought in by tools/meshy_kit/install.py (Meshy kits, split per item), kept as data so an import adds a
## model without editing this file: piece name -> the same keys as PIECES ("path", "width", "height", "depth", ...).
## PIECES wins on a clash. docs/current/assets-and-models.md, "Meshy kits".
## Held here (IMPORTED), read once with this script: it was read through load() at every question, on the word that the
## resource cache keeps the parsed file -- which it does only while somebody holds the resource, and nobody did. So
## every entry_of() of an imported piece read and parsed the whole file again (146 KB, 1.6 ms), a prop of a Meshy kit
## asked a dozen times and more (its height, its width, its base, each model of its `any`), and one such prop cost
## the room's build 20-55 ms of the main thread: the frames of 100-130 ms tests/reach_preload_smoke.gd met in the
## standing fill, since the file grew from 24 KB to 128 (the Meshy batch, 2026-10-07).
const IMPORTED_PATH: String = "res://data/props/imported_pieces.json"
const IMPORTED: JSON = preload(IMPORTED_PATH)

## The imported pieces by name (IMPORTED's `pieces`); empty where the file states none.
static func imported_pieces() -> Dictionary:
	if IMPORTED == null or not IMPORTED.data is Dictionary:
		return {}
	return (IMPORTED.data as Dictionary).get("pieces", {})

## The kit-trees trial (TODO A.15; the user, 2026-10-07: "Try in one wood, show me"): the trees of the Meshy kit
## Evolution of a Tree (pieces grove_*, held back as flat bright green and cartoonish) drawn in ONE wood in place of
## the wood's own, to be judged there under the rooms' palette; since "How would the mirkwood and fangorn look like?"
## (2026-10-07) in a stretch of each of those too (the trial's `woods`, trial_wood()). Since PERF.35 (2026-11-21: the two levels, the classic
## trees retired) always on; INDEMMA_TREE_TRIAL=0 turns it off for one run (trial_on()), a developer's look at the old trees.
const TREE_TRIAL_PATH: String = "res://data/props/tree_trial.json"
const TREE_TRIAL_ENV: String = "INDEMMA_TREE_TRIAL"

## Whether the trial is on for this run: always, but where INDEMMA_TREE_TRIAL is 0.
static func trial_on() -> bool:
	return OS.get_environment(TREE_TRIAL_ENV) != "0"

## The trial as its file states it, or {} while it is off (trial_on()) or the file is not there.
static func tree_trial() -> Dictionary:
	if not ResourceLoader.exists(TREE_TRIAL_PATH):
		return {}
	var file: JSON = load(TREE_TRIAL_PATH) as JSON
	if file == null or not file.data is Dictionary:
		return {}
	var data: Dictionary = file.data
	return data if trial_on() else {}

## The woods the trial draws kit trees in, for the dialog's note: its first wood and each of its `woods`, capitalised.
static func trial_wood_names() -> PackedStringArray:
	var file: JSON = load(TREE_TRIAL_PATH) as JSON if ResourceLoader.exists(TREE_TRIAL_PATH) else null
	var names := PackedStringArray()
	if file == null or not file.data is Dictionary:
		return names
	var data: Dictionary = file.data
	names.append(str(data.get("wood", "Chetwood")).get_slice(",", 0))
	for name: String in data.get("woods", {}):
		names.append(name.capitalize())
	return names

## The trial's wood a room stands in while the trial is on, or {}: the trial itself for a room of its first wood (its
## own `rooms`, Chetwood), or one of its `woods` (each with `rooms`: room -> what its description says of its trees,
## "dead", "gnarled", "ancient" or "", matched once by hand and kept as data, so a room's pick never changes), or for
## any other room the trial's `default` (since 2026-10-16, the user: kit trees in every forest, not three woods; a
## room's mood read from its description, read_mood()). The hand woods win over the default. A wood states only what
## differs; trial_value() reads the rest from the trial. Only the woods' dressing asks (TerrainDressing.dress_forest(),
## dress_deep_forest(), and the colour of their kit-tree batches): the default stands nothing elsewhere.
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

## Whether a wood of the trial (trial_wood()) is its `default`, the wood of every room no hand wood lists.
static func is_default_wood(wood: Dictionary) -> bool:
	return not wood.is_empty() and not wood.has("rooms")

## What a wood of the trial (trial_wood()) says for `key`, the trial's own word where the wood has none.
static func trial_value(wood: Dictionary, key: String, otherwise: Variant) -> Variant:
	if wood.has(key):
		return wood[key]
	return tree_trial().get(key, otherwise)

## How far from the camera, in units, a room's scattered kit trees are still drawn (0: no end; the classic trees have
## none): the trial's `ranges` for the Graphics dialog's small-prop detail (GraphicsSettings.live_prop_detail()). Since
## 2026-10-21 tied to that row, as Kit (light) (120) and Kit (full) (no end) were to the Balanced and Full presets.
static func trial_range() -> float:
	var ranges: Variant = tree_trial().get("ranges", {})
	if not ranges is Dictionary:
		return 0.0
	return maxf(0.0, float((ranges as Dictionary).get(GraphicsSettings.live_prop_detail(), 0.0)))

## The models of a list that are there to be drawn (the level's model under each one's name: ModelSet.entry()).
static func trial_models(named: Variant) -> Array:
	if not named is Array:
		return []
	var found: Array = []
	for model: Variant in named as Array:
		if has(str(model)):
			found.append(str(model))
	return found

## The trial's lists of the looks beside its trees' (trial_looks()), and the classic trees of those looks (classic_look(); the young, PERF.35).
const LOOK_KEYS: Dictionary = {"dead": "deep_dead", "young": "young", "young_fir": "young_fir"}
const CLASSIC_LOOKS: Dictionary = {"tree_dead": "dead", "tree_young": "young", "fir_small": "young_fir"}
## The kit's trees that stand in for the classic ones everywhere else a tree is drawn while the trial is on (the user, 2026-10-21: every tree swapped, not only the woods' own:
## a room's border trees, a band's trees and its hedges', the forest band past the woods, a portal's thicket): by the look trial_swap() reads in a classic tree, "0" broadleaf,
## "1" birchwood, "3" old dense wood (the trial's lines, as its `default` wood draws them) and LOOK_KEYS', each as the pieces of the trial's set. {} while the trial is off,
## and every tree stays as it was. Asked on the main thread and handed to what may run on a worker (a band's body, the forest band's pieces): the trial is a file read.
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

## The look of a classic tree, for trial_looks(): CLASSIC_LOOKS' (the bare one, the young broadleaf and small fir), "1" the pale (birch) ones, "3" the ancient and
## Mirkwood ones, "2" conifers and firs (FEAT.321's pine and fir; else the broadleaf: TreeSpecies.look_of()), "0" every other broadleaf; "" else.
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

## The tree drawn for `piece`: a kit tree of its look (`looks`, trial_looks()), the `pick`th of them (any whole number:
## the same pick, the same tree), or `piece` itself where `looks` is empty (the trial off), it is no classic tree or the
## kit has none of its look. The ONE place a tree is chosen under the Trees switch (tests/test_kit_trees.py).
static func trial_swap(looks: Dictionary, piece: String, pick: int) -> String:
	var found: Array = TreeSpecies.look_of(looks, piece)
	return piece if found.is_empty() else str(found[posmod(pick, found.size())])

## A pool of trees with each classic one's look swapped for all of the kit's trees of that look (trial_swap()), the
## others kept, in the order first met. `pool` itself where `looks` is empty.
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

## How far from the camera, in units, trees still cast their shadow under Tree shadows "near" (cast_tree_shadow()):
## about three rooms, where at a play framing (the camera some 29 back) the player's room and those beside it stand.
const TREE_SHADOW_NEAR: float = 48.0
## The name of a tree's shadow twin (cast_tree_shadow()).
const TREE_SHADOW_TWIN: String = "TreeShadow"

## Whether a piece is a tree, classic or a kit's (the trees whose shadow follows the Tree shadows row).
static func is_tree(piece: String) -> bool:
	return piece.begins_with("tree_") or piece.begins_with("fir_") or is_kit_tree(piece)

## Lays Game > Graphics… > Tree shadows (GraphicsSettings.live_tree_shadows(), or `mode`) on a tree's node, once it has
## its mesh and material: "off" no shadow, "all" its shadow, "near" none from the node itself but from a twin child
## (TREE_SHADOW_TWIN) that shares its mesh or MultiMesh and material and draws only into the shadow map, ending
## TREE_SHADOW_NEAR from the camera (its visibility range, which Godot measures from the camera for the shadow pass
## too): far trees leave the sun's pass, with nothing to update as the camera moves. The Shadows row off turns the sun's
## shadow off, these with it. Trees built from then on.
static func cast_tree_shadow(node: GeometryInstance3D, mode: String = "") -> void:
	if mode.is_empty():
		mode = GraphicsSettings.live_tree_shadows()
	if mode == "all":
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		return
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mode != "near":
		return
	var twin: GeometryInstance3D
	if node is MultiMeshInstance3D:
		var many := MultiMeshInstance3D.new()
		many.multimesh = (node as MultiMeshInstance3D).multimesh
		twin = many
	elif node is MeshInstance3D:
		var one := MeshInstance3D.new()
		one.mesh = (node as MeshInstance3D).mesh
		twin = one
	else:
		return
	twin.name = TREE_SHADOW_TWIN
	twin.material_override = node.material_override
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	twin.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	twin.layers = node.layers
	twin.visibility_range_end = TREE_SHADOW_NEAR if node.visibility_range_end <= 0.0 \
		else minf(TREE_SHADOW_NEAR, node.visibility_range_end)
	node.add_child(twin)

## What a room's description says of its trees, for a room of one of the trial's `woods`: "dead", "gnarled",
## "ancient" or "".
## A room of the trial's `default` wood has what its description says read from it (`read`: read_mood(), which
## TerrainDressing.build_details() keeps on the room as it dresses it, room_mood()); a hand wood's list wins.
static func trial_mood(wood: Dictionary, room_id: String, read: String = "") -> String:
	var rooms: Variant = wood.get("rooms", [])
	if rooms is Dictionary:
		return str((rooms as Dictionary).get(room_id, ""))
	return read if is_default_wood(wood) and read in MOOD_NAMES else ""

## The words of pick_rooms.py (storage/perf/kit-trees/pictures-2 beside the checkout), which picked the hand woods' moods: a
## tree word, and the words that name dead trees (near it, either side), gnarled ones (anywhere: a "twisted creeper"
## counts, as there) and ancient ones (just before it).
const MOOD_NAMES: Array[String] = ["dead", "gnarled", "ancient"]

## What a room's name and description say of its trees, the first of MOOD_NAMES whose words they hold, else "". The
## same words give the same mood: a room's is the same every time it is built.
static func read_mood(name: String, description: String) -> String:
	var text: String = RoomWords.normalize(name + ". " + description.replace("\n", " ")).replace("old forest road", "the road")
	var rules: Array[RegEx] = [WordLists.rx("nature_kit.MOOD_DEAD"), WordLists.rx("nature_kit.MOOD_GNARLED"), WordLists.rx("nature_kit.MOOD_ANCIENT")]
	for i: int in range(rules.size()):
		if rules[i].search(text) != null:
			return MOOD_NAMES[i]
	return ""

## A room's mood from the map's words (read_mood()) where the trial's `default` wood holds it, "" elsewhere and while the
## trial is off (TerrainDressing.build_details(), before the room's wood is dressed).
static func room_mood(catalogue: MapCatalogue, room_id: String) -> String:
	if not is_default_wood(trial_wood(room_id)):
		return ""
	var room: Dictionary = catalogue.rooms.get(room_id, {})
	return read_mood(str(room.get("name", "")), MapCatalogue.first_field(room, "description"))

## `base` with the room's mood leant on: the trial's models for the mood (`moods`), `lean` times over, before the
## wood's mix, so that the first tree planted and most of the draws are the mood's, after the tree the room's words name (`species`).
static func trial_leant(wood: Dictionary, room_id: String, base: Array, read: String = "", species: String = "") -> Array:
	var leant: Array = trial_models(([species] if not species.is_empty() else []) + ((trial_value(wood, "moods", {}) as Dictionary).get(trial_mood(wood, room_id, read), []) as Array))
	if leant.is_empty() or base.is_empty():
		return base
	var mixed: Array = []
	for i: int in range(maxi(1, int(trial_value(wood, "lean", 3)))):
		mixed.append_array(leant)
	mixed.append_array(base)
	return mixed

## The trees a wood's room mixes (TerrainDressing.dress_forest()): `own` (TREES), or while the trial is on its wood's for the look
## (`variant`, by region: TreeSpecies.look_trees()), leant towards the tree its words name and its mood (trial_leant()).
static func trial_trees(room_id: String, variant: int, own: Array, read: String = "", region: String = "", species: String = "") -> Array:
	var wood: Dictionary = trial_wood(room_id)
	if wood.is_empty():
		return own
	var found: Array = trial_models(TreeSpecies.look_trees(wood, region, variant))
	return trial_leant(wood, room_id, found, read, species) if not found.is_empty() else own

## The kit's trees for a room of a dark wood (TerrainDressing.dress_deep_forest(), a region with a `canopy`) in one of
## the trial's woods while the trial is on: {"trees": the wood's `deep` models leant towards the room's mood, "dead":
## those that stand where the wood's dead trees stood (`deep_dead`), "share": how many of the wood's close-set places
## take a tree (`deep_share`: the kit's crowns are several times as wide as the dark wood's own), "dead_share": how
## many of them are dead ones in a room whose description names dead trees (`mood_dead`), -1 elsewhere}. {} for any
## other room, and while the trial is off.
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

## A prop kind's spec in a room (MapProps.build()): itself, or for the `tree` kind in a room of one of the trial's woods
## while the trial is on, the same with the kit's trees as its models (the trial's `prop`: one a room and slot, `any`).
static func trial_spec(kind: String, spec: Dictionary, room_id: String) -> Dictionary:
	if kind != "tree":
		return spec
	var wood: Dictionary = trial_wood(room_id)
	var models: Array = trial_models(trial_value(wood, "prop", [])) if not wood.is_empty() else []
	models = models if not models.is_empty() else (trial_looks().get("0", []) as Array)     # any other room's `tree`: a kit broadleaf, not the classic
	if models.is_empty() or (spec.get("pieces", []) as Array).is_empty():
		return spec
	var result: Dictionary = spec.duplicate(true)
	var piece: Dictionary = result["pieces"][0]
	piece["piece"] = str(models[0])
	piece["any"] = models
	piece["widest"] = float(trial_value(wood, "prop_widest", 5.0))
	return result

## How tall a tree of the trial stands beside the height the wood gives its own (a sapling lower, a great oak
## higher: the trial's `heights`), 1 for anything else.
static func trial_height(kind: String) -> float:
	if not is_kit_tree(kind):
		return 1.0
	return float((tree_trial().get("heights", {}) as Dictionary).get(kind, 1.0))

## How much taller the kit's trees stand in a room of one of the trial's woods for what its description says of its
## trees (the trial's `mood_heights`: an ancient wood's taller), 1 elsewhere and while the trial is off.
static func trial_tall(room_id: String, read: String = "") -> float:
	var wood: Dictionary = trial_wood(room_id)
	if wood.is_empty():
		return 1.0
	return float((trial_value(wood, "mood_heights", {}) as Dictionary).get(trial_mood(wood, room_id, read), 1.0)) * float(wood.get("height", 1.0))

## How much of a kit tree's crown the clearance rule holds it to in a room of one of the trial's woods
## (TerrainDressing.dress_forest(); a wood's `crown_share`), 1 elsewhere: the kit's oaks are nearly as wide as tall,
## and at an old wood's heights the rule (TerrainDressing.MAX_FOOTPRINT, the walkable cross) turns nearly all away.
## A wood with no `crown_share` of its own but `crown_shares` (the trial's `default`: tree_scale -> share) takes it from the
## region's `tree_scale` (TerrainDressing.build_details()), straight between the two nearest it names and the end ones
## past them: taller trees, less of the crown held clear.
static func trial_crown(room_id: String, tree_scale: float = 1.0) -> float:
	var wood: Dictionary = trial_wood(room_id)
	if wood.is_empty():
		return 1.0
	if wood.has("crown_share") or not wood.get("crown_shares") is Dictionary:
		return clampf(float(wood.get("crown_share", 1.0)), 0.1, 1.0)
	return clampf(crown_between(wood["crown_shares"], tree_scale), 0.1, 1.0)

## The least share a wood's kit trees are held to where none of a room's stood at trial_crown()'s (TerrainDressing.dress_forest(),
## a second pass): the wood's `crown_least`, 1 where it states none (the hand woods: as they were tuned).
static func trial_crown_least(room_id: String) -> float:
	var wood: Dictionary = trial_wood(room_id)
	return clampf(float(wood.get("crown_least", 1.0)), 0.1, 1.0) if not wood.is_empty() else 1.0

## The share `shares` (tree_scale as text -> share) gives `tree_scale`: straight between the nearest two either side, the
## nearest one's past the ends; 1 where it names none.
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

## Whether a piece is a tree of an imported kit (its entry's `tree`, from its catalogue item): the scatter keeps the ways clear of its trunk, not of its whole crown.
static func is_kit_tree(piece: String) -> bool:
	return not PIECES.has(piece) and bool(entry_of(piece).get("tree", false))

## A piece's entry: the model set's where it answers for the piece (ModelSet.entry(): REPLACED, the light level), else PIECES, else the imported pieces.
static func entry_of(piece: String) -> Dictionary:
	var model: Dictionary = ModelSet.entry(piece)
	return model if not model.is_empty() else PIECES[piece] if PIECES.has(piece) else imported_pieces().get(piece, {})

## The imported pieces that may stand in for a built way of `kind` in `material` (stair models: their entries' "way",
## written by tools/meshy_kit/install.py), by name; empty where the way stays built. RoomWaysBuilder.chosen_model()
## picks among them.
static func way_pieces(kind: String, material: String) -> Array[String]:
	var found: Array[String] = []
	var pieces: Dictionary = imported_pieces()
	for piece: String in pieces:
		var way: Dictionary = (pieces[piece] as Dictionary).get("way", {})
		if str(way.get("kind", "")) == kind and material in (way.get("materials", []) as Array) \
				and ResourceLoader.exists(path_of(piece)):
			found.append(piece)
	found.sort()
	return found

## True when the pack is present. Without it the terrain falls back to the built-in shapes
## rather than rendering nothing.
static func available() -> bool:
	return ResourceLoader.exists(path_of("tree_broadleaf"))

static func path_of(piece: String) -> String:
	var entry: Dictionary = entry_of(piece)
	if entry.is_empty():
		return ""
	# A piece borrowed from one of the other kits names its file outright, so the cave kit's
	# rock arch can stand in a room without a second copy reading the wrong colormap.
	if entry.has("path"):
		return str(entry["path"])
	return ROOT % [entry["pack"], entry["file"]]

static func has(piece: String) -> bool:
	return not entry_of(piece).is_empty()

## Native height of a piece, used to work out the scale that makes it stand a given height.
static func height_of(piece: String) -> float:
	return float(entry_of(piece).get("height", 1.0))

## Native width of a piece, which for a roof is the span along its ridge.
static func width_of(piece: String) -> float:
	return float(entry_of(piece).get("width", 1.0))

## Native span across the ridge, for the pieces where that differs from the width.
static func depth_of(piece: String) -> float:
	var entry: Dictionary = entry_of(piece)
	return float(entry.get("depth", entry.get("width", 1.0)))

## Native half-width, which is what the room's clearance rule is measured against.
static func radius_of(piece: String) -> float:
	return float(entry_of(piece).get("width", 1.0)) * 0.5

## Height of the mesh origin above the piece's underside. Zero for a piece modelled standing
## on the floor, negative for one modelled around its middle.
static func base_of(piece: String) -> float:
	return float(entry_of(piece).get("base", 0.0))

## The scale that makes a piece stand `height` units tall.
static func scale_for(piece: String, height: float) -> float:
	var native: float = height_of(piece)
	return height / native if native > 0.0 else 1.0

## Whether the mesh of `piece` is made and kept already (KitWarmer lets its file go then).
static func cached(piece: String) -> bool:
	return _cache.has(piece)

## The mesh of `piece`, made from its file the first time and kept. Its file is read in the background ahead of the
## rooms that want it (KitWarmer, MapWindow.warmer); KitLoad.scene() takes it, or reads it where it is not, named
## "kit.load" in the long-frame log, and the mesh's making "kit.mesh". What this file makes from a model keeps its arrays
## (GpuReadback.add_surface()), so that what reads a piece again (its trunk, crown, LOD copies) waits for no GPU.
static func mesh(piece: String) -> Mesh:
	if _cache.has(piece):
		return _cache[piece]
	var path: String = path_of(piece)
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	# A barrier's pieces (barrier_piece()) are named apart: FEAT.91 packages 1 and 3.
	var barrier: bool = barrier_piece(piece)
	var load_label: StringName = &"kit.load.barrier" if barrier else &"kit.load"
	var mesh_label: StringName = &"kit.mesh.barrier" if barrier else &"kit.mesh"
	var scene: PackedScene = KitLoad.scene(path, load_label)
	FrameBudget.begin(mesh_label, path)
	var bytes: int = GpuReadback.gpu_bytes()
	var found: Mesh = from_scene(scene, making_entry(piece))
	GpuReadback.charge(mesh_label, GpuReadback.gpu_bytes() - bytes)
	if found != null:
		_cache[piece] = found
	FrameBudget.end(mesh_label)
	return found

## Lets every made mesh, crown and clump go: the level moved (Graphics > Trees; SideDraw.follow_trees() and MapFiller, which see the row
## change, call it), so the pieces built from then on draw its models (ModelSet.entry()).
static func forget_made() -> void:
	_cache.clear()
	_crowns.clear()
	_clumps.clear()

## The mesh of a piece of `entry` (entry_of()) made from its `scene`, nothing kept: mesh()'s making, and BarrierPreload's on a
## worker (no static state read or written but TownKit.source_material(), which the caller makes first).
static func from_scene(scene: PackedScene, entry: Dictionary) -> Mesh:
	if scene == null:
		return null
	var node: Node3D = scene.instantiate()
	var found: Mesh = null
	if str(entry.get("pack", "")) == "emaceart":
		# The town pack ships three levels of detail side by side; one, as TownKit takes it.
		for child: Node in node.find_children("*_" + TownKit.DETAIL, "MeshInstance3D", true, false):
			found = (child as MeshInstance3D).mesh
			break
	else:
		found = merged_mesh(GemLeaves.body_of(node, entry))     # (a cut gem model's leaves are not its body: FEAT.324)
	# Never in a tree: freed at once (a worker may not queue a free).
	node.free()
	if found != null and bool(entry.get("centre", false)): found = centred(found)
	if found != null and bool(entry.get("rock", false)): found = as_rock(found, str(entry.get("pack", "")), float(entry.get("tone", 1.0)))
	if found != null and entry.has("lod"):
		found = bush_mesh(found, entry)
	elif found != null:
		found = KitDarken.of(found, entry)       # the entry's albedo and gain, where it has them (a ruin wall's weathered stone)
	return FarLevels.with_levels(FarTree.with_far(found) if FarTree.wanted(entry) else found) if found != null else null   # FEAT.314: far levels

## How coarse a bush's reduced copy may look before the renderer draws it (with_lod()), as a share of the bush's height: the
## level of detail's key, which Godot compares with the size of a pixel where the bush stands (mesh_lod_threshold), so the
## whole mesh is drawn to some 20 m at a bush's usual size and the reduced copy beyond.
const BUSH_LOD_ERROR: float = 0.012

## The entry mesh() and BarrierPreload make a piece from: entry_of(), with "light" where Barrier detail is "light"
## (GraphicsSettings.live_barrier_detail(), read here on the main thread: a bush is then its reduced copy, bush_mesh()).
static func making_entry(piece: String) -> Dictionary:
	var entry: Dictionary = entry_of(piece)
	if not entry.has("lod"):
		return entry
	entry = entry.duplicate()
	entry["light"] = GraphicsSettings.live_barrier_detail() == "light"
	return entry

## A bush of `entry` (a PIECES entry with `lod`) from its model's mesh `full`. Its copies: the reduced one (the file `lod`,
## geometry only) and a far one (beside it, `_Far` for `_Lod`, about 240 triangles). The reduced copy with the far one as its
## level of detail where the entry is `reduced` or "light" (making_entry()), else the whole mesh with both as its levels
## (with_lod()); each in the model's material, `albedo` multiplying its colour (a copy). The far copy rides on the mesh as
## its FAR meta, for a hedgerow's mass (clump_of()). Nothing kept, no static state: BarrierPreload makes it on a worker.
const FAR: StringName = &"far_copy"
static func bush_mesh(full: Mesh, entry: Dictionary) -> Mesh:
	var material := full.surface_get_material(0) as StandardMaterial3D
	if material != null and (entry.has("albedo") or entry.has("saturation") or entry.has("gain")):
		material = material.duplicate() as StandardMaterial3D
		material.albedo_color *= Color(str(entry.get("albedo", "ffffff"))) * float(entry.get("gain", 1.0))
		# Palette.shade() multiplies the room's saturation by it (Palette.SATURATION_META).
		if entry.has("saturation"):
			material.set_meta(Palette.SATURATION_META, float(entry["saturation"]))
	var reduced: Mesh = geometry_of(str(entry["lod"]))
	var far: Mesh = geometry_of(str(entry["lod"]).replace("_Lod.", "_Far."))
	var levels: Array[Mesh] = []
	var base: Mesh = full
	if reduced != null and (bool(entry.get("reduced", false)) or bool(entry.get("light", false))):
		base = reduced
	elif reduced != null:
		levels.append(reduced)
	if far != null:
		levels.append(far)
	var result: ArrayMesh = with_lod(base, levels, material, 1 if base == full else 2)
	if far != null:
		var alone := ArrayMesh.new()
		GpuReadback.add_surface(alone, Mesh.PRIMITIVE_TRIANGLES, GpuReadback.arrays(far, 0))
		alone.surface_set_material(0, material)
		result.set_meta(FAR, alone)
	return result

## The meshes of a model file merged (merged_mesh()), or null where it is not there. Thread-safe.
static func geometry_of(path: String) -> Mesh:
	if not ResourceLoader.exists(path):
		return null
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return null
	var node: Node3D = scene.instantiate()
	var found: Mesh = merged_mesh(node)
	node.free()
	return found

## `full` with `levels` (the same model decimated, each coarser, in the same frame) as its levels of detail: each level's
## vertices appended to the full mesh's and its triangles as that level's index array, keyed BUSH_LOD_ERROR of the mesh's
## height times `step` for the first and twice as far again for each after, drawn in `material`. Godot then draws the whole
## mesh near the camera and the coarser ones further off, for a single mesh and a MultiMesh (a room's batch) alike, shadows
## too: the whole of a bush 1.2 m high to some 17 m, its reduced copy to some 50 m, its far one beyond (tools/bush_lineup.gd
## --lod).
const LOD_ATTRIBUTES: Array[int] = [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2,
	Mesh.ARRAY_COLOR]
static func with_lod(full: Mesh, levels: Array[Mesh], material: Material, step: int = 1) -> ArrayMesh:
	var whole: Array = GpuReadback.arrays(full, 0)
	for kind: int in range(Mesh.ARRAY_MAX):
		if not kind in LOD_ATTRIBUTES and kind != Mesh.ARRAY_INDEX:
			whole[kind] = null
	var first: int = (whole[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	if whole[Mesh.ARRAY_INDEX] == null:
		whole[Mesh.ARRAY_INDEX] = PackedInt32Array(range(first))
	var lods: Dictionary = {}
	var key: float = full.get_aabb().size.y * BUSH_LOD_ERROR * step
	for level: Mesh in levels:
		var part: Array = GpuReadback.arrays(level, 0)
		var offset: int = (whole[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var extra: int = (part[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for kind: int in LOD_ATTRIBUTES:
			if whole[kind] != null:
				whole[kind] = whole[kind] + filled(part[kind], kind, extra)
		var coarse := PackedInt32Array()
		var theirs: PackedInt32Array = part[Mesh.ARRAY_INDEX] if part[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(extra))
		for index: int in theirs:
			coarse.append(offset + index)
		lods[key] = coarse
		key *= 3.0
	var result := ArrayMesh.new()
	GpuReadback.add_surface(result, Mesh.PRIMITIVE_TRIANGLES, whole, [], lods)
	result.surface_set_material(0, material)
	return result

## An attribute array of `count` vertices: `given` where the copy has it, else filled with a neutral value (a tangent along
## x, texture coordinates at 0, white, a normal up), so a mesh's arrays stay of one length.
static func filled(given: Variant, kind: int, count: int) -> Variant:
	if given != null:
		return given
	match kind:
		Mesh.ARRAY_TANGENT:
			var tangents := PackedFloat32Array()
			for i: int in range(count):
				tangents.append_array([1.0, 0.0, 0.0, 1.0])
			return tangents
		Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2:
			var uvs := PackedVector2Array()
			uvs.resize(count)
			return uvs
		Mesh.ARRAY_COLOR:
			var colours := PackedColorArray()
			colours.resize(count)
			colours.fill(Color.WHITE)
			return colours
	var normals := PackedVector3Array()
	normals.resize(count)
	normals.fill(Vector3.UP)
	return normals

## Takes meshes made ahead (BarrierPreload): piece -> mesh into the kit's cache, crowns (crown()) and masses (clump()) into
## theirs, each only where none is kept yet (a room that asked first keeps the one it drew). Main thread.
## How many it took.
static func adopt(meshes: Dictionary, crowns: Dictionary, clumps: Dictionary) -> int:
	var taken: int = 0
	for piece: String in meshes:
		if not _cache.has(piece) and meshes[piece] != null:
			_cache[piece] = meshes[piece]
			taken += 1
	for piece: String in crowns:
		if not _crowns.has(piece) and crowns[piece] != null:
			_crowns[piece] = crowns[piece]
			taken += 1
	for name: String in clumps:
		if not _clumps.has(name) and clumps[name] != null:
			_clumps[name] = clumps[name]
			taken += 1
	return taken

## Whether crown() and clump() keep the crown of `piece`, the mass `name`, already.
static func crown_cached(piece: String) -> bool:
	return _crowns.has(piece)

static func clump_cached(name: String) -> bool:
	return _clumps.has(name)

## Whether `piece` is a barrier's (kit.load.barrier / kit.mesh.barrier in the long-frame log; what BarrierPreload makes
## ahead): a bank's rocks, a hedge's plants, the trees a hedge's crowns are taken from and every part of its masses, the
## stones at a border's foot, a land border's accents (RoomBorders.ACCENTS).
## Asked only where a mesh is made (mesh()'s first call for a piece), so the list is gathered each time.
static func barrier_piece(piece: String) -> bool:
	return piece in barrier_pieces()

## The pieces barrier_piece() names, in a fixed order.
static func barrier_pieces() -> Array[String]:
	var found: Array[String] = []
	var pools: Array = [BANK_ROCKS, HEDGE_PLANTS, HEDGE_CROWNS, [ModelSet.LEAF_CROWN] if has(ModelSet.LEAF_CROWN) else [], FOOT_STONES]
	for accent: String in RoomBorders.ACCENTS:
		pools.append((RoomBorders.ACCENTS[accent] as Dictionary)["pieces"])
	# Every part of a hedge's masses (clump()).
	for name: String in HEDGE_MASSES:
		pools.append((HEDGE_MASSES[name] as Array).map(func(part: Array) -> String: return part[0]))
	for pool: Array in pools:
		for piece: Variant in pool:
			if not str(piece) in found:
				found.append(str(piece))
	return found

## A copy of `whole` standing on its middle: the bottom of its bounds at the origin, centred across. For pieces modelled
## off their origin, which the scatter would otherwise place beside where it meant.
static func centred(whole: Mesh) -> Mesh:
	var bounds: AABB = whole.get_aabb()
	var shift := Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z)
	var result := ArrayMesh.new()
	for surface: int in range(whole.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(whole, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in range(vertices.size()):
			vertices[i] += shift
		arrays[Mesh.ARRAY_VERTEX] = vertices
		GpuReadback.add_surface(result, whole.surface_get_primitive_type(surface), arrays)
		result.surface_set_material(surface, whole.surface_get_material(surface))
	return result

## A textured pack's rock with materials that take the rock's grain (Palette.detail_of() reads the `detail` meta): its
## pack's colour map is shared with pieces that are not stone, so the pack alone cannot say. The EmacEArt pack's imported
## materials name a colour sheet it does not ship, so its rocks are drawn from the one it does (TownKit.source_material()).
static func as_rock(whole: Mesh, pack: String, tone: float = 1.0) -> Mesh:
	var copy: Mesh = GpuReadback.copy(whole)
	for surface: int in range(copy.get_surface_count()):
		var source := whole.surface_get_material(surface) as StandardMaterial3D
		if pack == "emaceart":
			source = TownKit.source_material()
		if source == null or source.albedo_texture == null:
			continue
		var rock := source.duplicate() as StandardMaterial3D
		rock.set_meta("detail", Palette.DETAIL_ROCK)
		rock.albedo_color = Color(rock.albedo_color * tone, rock.albedo_color.a)
		copy.surface_set_material(surface, rock)
	return copy

## Where a tree's trunk stands `height` over its mesh's origin, in its mesh's own frame (x, z), the mesh's own units: the middle of the trunk's vertices
## in a band about `height`, followed up from the foot band by band (TRUNK_BAND), each band kept to the vertices within TRUNK_REACH of
## the band below's middle, so that a crown spreading at that height is not counted. A leaning or a twisted trunk (the kit's grove
## trees) stands off its pose's origin up its height: what hangs between trunks hangs between them as they are drawn (review
## 2026-10-18 E18, a cobweb at 105936 Old Forest Trail hung with one end in the air). Vector2.INF where the mesh has no vertices
## there. Kept on the mesh (its TRUNKS meta) per band.
const TRUNK_BAND: float = 0.25
const TRUNKS: StringName = &"trunk_bands"

static func trunk_at(piece: String, height: float) -> Vector2:
	var model: Mesh = mesh(piece)
	if model == null:
		return Vector2.INF
	# bands counted up from the mesh's foot to `height` over its origin
	var band: int = maxi(0, int((height - model.get_aabb().position.y) / TRUNK_BAND))
	var kept: Dictionary = model.get_meta(TRUNKS, {})
	if kept.has(band):
		return kept[band]
	var found := Vector2.INF
	if model.get_surface_count() > 0:
		var points := PackedVector3Array()
		for surface: int in range(model.get_surface_count()):
			var arrays: Array = GpuReadback.arrays(model, surface)
			if arrays.size() > Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				points.append_array(arrays[Mesh.ARRAY_VERTEX])
		var box: AABB = model.get_aabb()
		var reach: float = maxf(box.size.x, box.size.z) * 0.12
		var middle := Vector2.INF
		for step: int in range(band + 1):
			var low: float = box.position.y + step * TRUNK_BAND
			var sum := Vector2.ZERO
			var count: int = 0
			for point: Vector3 in points:
				if point.y < low or point.y >= low + TRUNK_BAND:
					continue
				var flat := Vector2(point.x, point.z)
				if middle != Vector2.INF and flat.distance_to(middle) > reach:
					continue
				sum += flat
				count += 1
			if count > 0:
				middle = sum / float(count)
		found = middle
	kept[band] = found
	model.set_meta(TRUNKS, kept)
	return found

static var _crowns: Dictionary[String, Mesh] = {}

## A tree's leaves alone (or the model set's leaf crown: ModelSet.crown_of()), the bottom of its bounds at the origin and in the middle: what a
## hedgerow's body is grown from (HEDGE_CROWNS). Null without the piece.
static func crown(piece: String) -> Mesh:
	if _crowns.has(piece):
		return _crowns[piece]
	var whole: Mesh = mesh(ModelSet.crown_source(piece))   # the model set's leaf crown where installed (PERF.35)
	if whole == null:
		return null
	FrameBudget.begin(&"kit.mesh.barrier")
	var leaves: Mesh = ModelSet.crown_of(whole, piece)
	if leaves != null:
		_crowns[piece] = leaves
	FrameBudget.end(&"kit.mesh.barrier")
	return leaves

## The leaves of `whole` (crown()), nothing kept: null where it has none. Thread-safe (BarrierPreload).
static func crown_of(whole: Mesh) -> Mesh:
	for surface: int in range(whole.get_surface_count()):
		var material := whole.surface_get_material(surface) as StandardMaterial3D
		if material == null or not material.resource_name.begins_with("leafs"):
			continue
		var arrays: Array = GpuReadback.arrays(whole, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bounds := AABB(vertices[0], Vector3.ZERO)
		for vertex: Vector3 in vertices:
			bounds = bounds.expand(vertex)
		var shift := Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z)
		for i: int in range(vertices.size()):
			vertices[i] += shift
		arrays[Mesh.ARRAY_VERTEX] = vertices
		var leaves := ArrayMesh.new()
		GpuReadback.add_surface(leaves, whole.surface_get_primitive_type(surface), arrays)
		leaves.surface_set_material(0, material)
		return leaves
	return null

static var _clumps: Dictionary[String, Mesh] = {}

## One of HEDGE_MASSES as one mesh standing on its origin, the bottom of its bounds at the origin and in the middle: each
## part set, sized and turned where the mass says (clump_of()). Null without the pieces. Built once, shared by every
## hedgerow.
static func clump(name: String) -> Mesh:
	if _clumps.has(name):
		return _clumps[name]
	var parts: Array = HEDGE_MASSES.get(name, [])
	if parts.is_empty():
		return null
	# The parts' meshes first (each its own label), then the mass.
	var leaves: Dictionary = {}
	for part: Array in parts:
		var piece: String = part[0]
		leaves[piece] = crown(piece) if piece in HEDGE_CROWNS else mesh(piece)
	FrameBudget.begin(&"kit.mesh.barrier")
	var result: Mesh = clump_of(name, leaves)
	if result != null:
		_clumps[name] = result
	FrameBudget.end(&"kit.mesh.barrier")
	return result

## Mass `name` of HEDGE_MASSES (clump()) from each part's mesh in `leaves_of` (piece -> its crown or mesh), nothing kept: null
## where a part is missing. Thread-safe (BarrierPreload). A mass of textured parts (the rustic bushes' copies, one bush a
## mass) is drawn in that bush's material, its texture coordinates and tangents kept, each part's vertices coloured by how
## light it is, and where every part carries its far copy (bush_mesh(), FAR) the mass of far copies is its level of detail
## (keyed as a reduced bush's first level, with_lod()); a mass of flat crowns in the lightest part's material, each vertex
## coloured by how its part stands to that (part_tone()). The palette's shader multiplies the vertex colour in.
static func clump_of(name: String, leaves_of: Dictionary) -> Mesh:
	var parts: Array = HEDGE_MASSES.get(name, [])
	if parts.is_empty():
		return null
	var base: StandardMaterial3D = null
	var far: bool = true
	for part: Array in parts:
		var leaves: Mesh = leaves_of.get(part[0])
		if leaves == null:
			return null
		var own := leaves.surface_get_material(0) as StandardMaterial3D
		if base == null or tone_light(own) > tone_light(base):
			base = own
		far = far and leaves.has_meta(FAR)
	var textured: bool = base != null and base.albedo_texture != null
	far = far and textured
	var built: Dictionary = {"vertices": PackedVector3Array(), "normals": PackedVector3Array(), "tangents": PackedFloat32Array(),
		"uvs": PackedVector2Array(), "colours": PackedColorArray()}
	var near: PackedInt32Array = PackedInt32Array()
	for part: Array in parts:
		near.append_array(add_part(built, leaves_of.get(part[0]), part, base, textured))
	var coarse := PackedInt32Array()
	if far:
		for part: Array in parts:
			coarse.append_array(add_part(built, (leaves_of.get(part[0]) as Mesh).get_meta(FAR), part, base, textured))
	var vertices: PackedVector3Array = built["vertices"]
	# Its bounds by the whole parts (the far copies within them).
	var bounds := AABB(vertices[0], Vector3.ZERO)
	for index: int in near:
		bounds = bounds.expand(vertices[index])
	var shift := Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z)
	for i: int in range(vertices.size()):
		vertices[i] += shift
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = built["normals"]
	arrays[Mesh.ARRAY_COLOR] = built["colours"]
	arrays[Mesh.ARRAY_INDEX] = near
	if textured:
		arrays[Mesh.ARRAY_TEX_UV] = built["uvs"]
		arrays[Mesh.ARRAY_TANGENT] = built["tangents"]
	var result := ArrayMesh.new()
	GpuReadback.add_surface(result, Mesh.PRIMITIVE_TRIANGLES, arrays, [], {bounds.size.y * BUSH_LOD_ERROR * 2.0: coarse} if far else {})
	result.surface_set_material(0, base)
	return result

## One part of a mass (clump_of()): `leaves` set, sized and turned as `part` says, its vertices appended to `built`'s arrays
## (coloured by how light it is, with texture coordinates and tangents where `textured`); its triangles, as indices into them.
static func add_part(built: Dictionary, leaves: Mesh, part: Array, base: StandardMaterial3D, textured: bool) -> PackedInt32Array:
	var arrays: Array = GpuReadback.arrays(leaves, 0)
	var place := Transform3D(Basis.from_euler(part[3]) * Basis.from_scale(part[2]), part[1])
	var turn: Basis = place.basis.inverse().transposed()
	var light: float = float(part[4])
	var tone: Color = Color(light, light, light) if textured \
		else part_tone(leaves.surface_get_material(0) as StandardMaterial3D, base, light)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var facing: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var vertices: PackedVector3Array = built["vertices"]
	var normals: PackedVector3Array = built["normals"]
	var colours: PackedColorArray = built["colours"]
	var first: int = vertices.size()
	for i: int in range(points.size()):
		vertices.append(place * points[i])
		normals.append((turn * facing[i]).normalized())
		colours.append(tone)
	built["vertices"] = vertices
	built["normals"] = normals
	built["colours"] = colours
	if textured:
		var uvs: PackedVector2Array = built["uvs"]
		uvs.append_array(filled(arrays[Mesh.ARRAY_TEX_UV], Mesh.ARRAY_TEX_UV, points.size()))
		built["uvs"] = uvs
		var tangents: PackedFloat32Array = built["tangents"]
		var along: PackedFloat32Array = filled(arrays[Mesh.ARRAY_TANGENT], Mesh.ARRAY_TANGENT, points.size())
		for i: int in range(points.size()):
			var t: Vector3 = (place.basis * Vector3(along[i * 4], along[i * 4 + 1], along[i * 4 + 2])).normalized()
			tangents.append_array([t.x, t.y, t.z, along[i * 4 + 3]])
		built["tangents"] = tangents
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
	var indices := PackedInt32Array()
	for index: int in order:
		indices.append(first + index)
	return indices

## How light a flat material's colour is as Palette.TONES has it (a textured one: 1), for the base of a mass (clump_of()).
static func tone_light(material: StandardMaterial3D) -> float:
	if material == null:
		return 0.0
	if material.albedo_texture != null:
		return 1.0
	return Color(str(Palette.TONES.get(material.resource_name, "535c43"))).get_luminance()

## The vertex colour of a mass's part drawn in `material` (a crown's leaves, a fir's needles, a bush's leaves) when the
## mass is drawn in `base`: the part's own colour over the base's, each as Palette.TONES has it, times `light`, a share of
## the colour as the renderer reads a vertex's colour (as it reads a tint: rock_mass.gd, encoded()). At most 1: the base
## is the lightest of them.
static func part_tone(material: StandardMaterial3D, base: StandardMaterial3D, light: float) -> Color:
	var own := Color(str(Palette.TONES.get(material.resource_name if material != null else "", "535c43")))
	var theirs := Color(str(Palette.TONES.get(base.resource_name if base != null else "", "535c43")))
	return Color(clampf(own.r / maxf(theirs.r, 0.01) * light, 0.0, 1.0), clampf(own.g / maxf(theirs.g, 0.01) * light, 0.0, 1.0),
		clampf(own.b / maxf(theirs.b, 0.01) * light, 0.0, 1.0))

## What a hedgerow's piece is drawn with: one of HEDGE_MASSES (clump()), a tree's crown for one of HEDGE_CROWNS, else the
## piece itself.
static func hedge_mesh(piece: String) -> Mesh:
	if HEDGE_MASSES.has(piece):
		return clump(piece)
	return crown(piece) if piece in HEDGE_CROWNS else mesh(piece)

## A piece's meshes as one, each part where its scene puts it.
##
## A few pieces are modelled from several meshes -- a chest and its lid, a cart and its
## wheels -- and a room draws a piece as one mesh, scattering it as one MultiMesh. Taking
## the first mesh alone drew the chest without its lid. A single mesh at the origin is
## returned as it is, so the common case costs nothing.
static func merged_mesh(root: Node3D) -> Mesh:
	var parts: Array[MeshInstance3D] = []
	for child: Node in root.find_children("*", "MeshInstance3D", true, false):
		parts.append(child)
	if parts.is_empty():
		return null
	if parts.size() == 1 and relative_transform(parts[0], root).is_equal_approx(Transform3D.IDENTITY):
		return parts[0].mesh
	var merged := ArrayMesh.new()
	for part: MeshInstance3D in parts:
		var placement: Transform3D = relative_transform(part, root)
		for surface: int in range(part.mesh.get_surface_count()):
			var arrays: Array = GpuReadback.arrays(part.mesh, surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i: int in range(vertices.size()):
				vertices[i] = placement * vertices[i]
			arrays[Mesh.ARRAY_VERTEX] = vertices
			if arrays[Mesh.ARRAY_NORMAL] != null:
				var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				for i: int in range(normals.size()):
					normals[i] = (placement.basis * normals[i]).normalized()
				arrays[Mesh.ARRAY_NORMAL] = normals
			GpuReadback.add_surface(merged, part.mesh.surface_get_primitive_type(surface), arrays)
			merged.surface_set_material(merged.get_surface_count() - 1, part.mesh.surface_get_material(surface))
	return merged

## Where a node sits relative to an ancestor, through every Node3D between them.
static func relative_transform(node: Node3D, ancestor: Node3D) -> Transform3D:
	var result := Transform3D()
	var current: Node = node
	while current != null and current != ancestor:
		if current is Node3D:
			result = (current as Node3D).transform * result
		current = current.get_parent()
	return result
