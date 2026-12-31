class_name CoverCodecs
extends RefCounted
const LapSpy_cover_codecs = preload("res://tools/lap_spy.gd")

const TEXELS_PER_CELL: int = 3
const REGION_TEXEL: int = 2
const PATCH_MASK: int = 7
const LITTERED_SHIFT: int = 5
const LITTERED_LAST_BIT: int = 7
const KIND_MASK: int = 31
const ROW_SHIFT: int = 5
const ROW_STEPS: int = 64
const BASE_KIND_COUNT: int = 31
const ACCENT_KIND_COUNT: int = 25
const LAYER_COUNT: int = 28
const STATE_MASK: int = 7
const BLOOM_BIT: int = 8
const SHARP_EAST: int = 64
const CROP_FIRST: int = 7
const CROP_LAST: int = 11
const SHARP_SOUTH: int = 128
const VARIANT_SHIFT: int = 4
const VARIANT_MASK: int = 3
const VARIANT_CRACKED: int = 1
const VARIANT_STUBBLE: int = 2
const VARIANT_WILD: int = 3
const ACCENT_KIND_MASK: int = 31
const ACCENT_SIZE_SHIFT: int = 5
const ACCENT_SIZE_MASK: int = 3
const ACCENT_SEEDED: int = 128
const ACCENT_SLOTS: int = 4
const ROAD_SURFACE_SHIFT: int = 4
const ROAD_SURFACE_MASK: int = 15
const ROAD_SURFACE_COUNT: int = 16
const ROAD_CONDITION_SHIFT: int = 5
const ROAD_CONDITION_MASK: int = 3
const EDGE_SHIFT: int = 5
const EDGE_KIND_SHIFT: int = 6
const EDGE_KIND_MASK: int = 3
const FIELD_PICTURES: int = 5
const FIELD_NEAR_PICTURES: int = 6
const FIELD_ALL_PICTURES: int = 7
const FIELD_ENTRIES: int = 4
const FIELD_GRASS_PICTURE: int = 5
const FIELD_GRASS_STATE_SHIFT: int = 5
const FIELD_KEYS_AT: int = 0
const FIELD_WEIGHTS_AT: int = 4
const FIELD_STATES_AT: int = 8
const FIELD_ACCENTS_AT: int = 12
const FIELD_ACCENT_SHARES_AT: int = 16
const FIELD_GRASS_AT: int = 20
const FIELD_PULL_AT: int = 24
const FIELD_VARIANT_SHIFT: int = 5
const FIELD_STATE_B_SHIFT: int = 3
const FIELD_FEW_BIT: int = 32
const GRASS_KIND: int = 1
const MEADOW_KIND: int = 2
const PASTURE_KIND: int = 12
const LOAM_KIND: int = 23
const STATE_GROWING: int = 0
const EDGE_OPEN: int = 0
const EDGE_ROAD: int = 1
const EDGE_BRUSH: int = 2
const EDGE_WATER: int = 3
const ROAD_UNKNOWN: int = 0
const ROAD_DIRT: int = 1
const ROAD_GRASSY: int = 2
const ROAD_PAVED: int = 3
const ROAD_COBBLES: int = 4
const ROAD_BROKEN: int = 5
const ROAD_WHITE_STONE: int = 6
const ROAD_STONY: int = 7
const ROAD_GRAVEL: int = 8
const ROAD_RUTTED: int = 9
const ROAD_SAND: int = 10
const ROAD_MUD: int = 11
const ROAD_FLAGSTONES: int = 12
const ROAD_SETTS: int = 13
const ROAD_DWARVEN_TILES: int = 14
const ROAD_DARK_SETTS: int = 15
const ROAD_KEPT: int = 0
const ROAD_WORN: int = 1
const ROAD_OVERGROWN: int = 2
const ROAD_RUINED: int = 3
const LAYER_GRASS_WILD: int = 0
const LAYER_GRASS_SHORT: int = 1
const LAYER_GRASS_LUSH: int = 2
const LAYER_WORN_GROUND: int = 3
const LAYER_FOREST_FLOOR: int = 4
const LAYER_LEAF_DRIFT: int = 5
const LAYER_PACKED_EARTH: int = 6
const LAYER_GRAVEL: int = 7
const LAYER_MUD: int = 8
const LAYER_SAND: int = 9
const LAYER_HEATH_MOSS: int = 10
const LAYER_STONY: int = 11
const LAYER_ROCK: int = 12
const LAYER_SCREE: int = 13
const LAYER_TILLED_SOIL: int = 14
const LAYER_CRACKED_EARTH: int = 15
const LAYER_GRANITE: int = 16
const LAYER_LAYERED_ROCK: int = 17
const LAYER_DARK_ROCK: int = 18
const LAYER_FLAGSTONES: int = 19
const LAYER_COBBLES: int = 20
const LAYER_TILES: int = 21
const LAYER_MARBLE: int = 22
const LAYER_PLANKS: int = 23
const LAYER_ELVEN_PAVING: int = 24
const LAYER_CAVE_ROCK: int = 25
const LAYER_STRAW: int = 26
const LAYER_SNOW: int = 27

const LAYER_NAMES: Array[String] = ["grass_wild", "grass_short", "grass_lush", "worn_ground", "forest_floor", "leaf_drift", "packed_earth", "gravel", "mud", "sand", "heath_moss", "stony", "rock", "scree", "tilled_soil", "cracked_earth", "granite", "layered_rock", "dark_rock", "flagstones", "cobbles", "tiles", "marble", "planks", "elven_paving", "cave_rock", "straw", "snow"]
const PATCHES: Array[String] = ["none", "low", "plain", "whole", "filled"]
const BASE_KINDS: Array[String] = ["unknown", "grass", "meadow", "turf", "tall_grass", "dry_grass", "heath", "crop_grain", "crop_vegetables", "orchard", "vineyard", "crop_other", "pasture", "fallow", "marsh_grass", "mud", "sand", "dunes", "salt", "gravel", "scree", "bare_earth", "clay", "loam", "peat", "chalk", "bare_rock", "ash", "snow", "leaf_litter", "moss"]
const ACCENT_KINDS: Array[String] = ["none", "wildflowers", "clover", "named_bloom", "bushes", "hedge", "thorns", "thistles", "nettles", "brambles", "roses", "thicket", "weeds", "bracken", "gorse", "reeds", "boulders", "stones", "stumps", "fallen_trees", "charred_beams", "debris", "burned_trees", "ruined_barn", "burned_house"]
const SIZES: Array[String] = ["none", "few", "patches", "whole"]
const STATES: Array[String] = ["growing", "harvested", "fallow", "withered", "burnt", "frozen", "unknown"]
const ROAD_SURFACES: Array[String] = ["unknown", "dirt", "grassy", "paved", "cobbles", "broken", "white_stone", "stony", "gravel", "rutted", "sand", "mud", "flagstones", "setts", "dwarven_tiles", "dark_setts"]
const ROAD_CONDITIONS: Array[String] = ["kept", "worn", "overgrown", "ruined"]
const FLOOR_MATERIALS: Array[String] = ["flagstones", "cobbles", "tiles", "marble", "planks", "earth", "rushes", "carpet", "rock", "sand", "broken", "mud", "filth", "unknown"]
const PEOPLES: Array[String] = ["elven", "dwarven", "mannish", "numenorean", "hobbit", "orcish", "trollish", "natural", "unknown"]
const ROCK_FAMILIES: Array[String] = ["clay", "sandstone", "ice", "bank", "chalk", "granite", "limestone", "slate_shale", "dark_rock", "grey_rock", "peat", "plain"]
const ROCK_TINTS: Array[String] = ["grey", "black", "white", "red", "brown", "yellow", "green", "none"]
const EDGE_KINDS: Array[String] = ["open", "road", "brush", "water"]
const SIZE_SHARE: Array[float] = [0.0, 0.08, 0.3, 0.85]
const ROAD_BANDS: Array[float] = [0.8, 1.3, 2.5]
const BLOOM_STRENGTH: Array[float] = [0.5, 1.0]
const ELVEN_PAVING_LAYER: int = 24
const RADIAL_CORE: float = 0.3
const RADIAL_REACH: float = 0.7
const RADIAL_KINDS: float = 3.0
const FIELD_MARGIN: float = 0.06
const FIELD_EDGE_BAND: float = 0.05
const CHAR_DARK: float = 0.7
const ACCENT_GAIN: float = 1.5
const ACCENT_MOST: float = 0.6
const ACCENT_GRAIN: float = 0.12
const LIGHT_MIN: float = 0.11213
const LIGHT_MAX: float = 0.19223
const LAND_DETAIL_SCALE: float = 1.0
const FEW_RADIUS: float = 1.6
const FEW_AWAY_NEAR: float = 3.5
const FEW_AWAY_FAR: float = 6.0
const NOISE_SD: float = 0.105
const MASK_EDGE: float = 0.035
const ROAD_SINK: float = 0.12
const ROAD_LIGHT_LO: float = 0.9
const ROAD_LIGHT_HI: float = 1.12
const ROAD_STONE_LIGHT_LO: float = 0.74
const ROAD_STONE_LIGHT_HI: float = 0.88
const PATCH_NOISE_SCALE: float = 9.0
const PATCH_NOISE_AMP: float = 0.14
const EDGE_OUT: float = 0.12
const EDGE_GRAIN_SCALE: float = 7.0
const EDGE_GRAIN_AMP: float = 0.35
const CRACKED_TINT: Array[float] = [0.97, 0.96, 0.97]
const LUSH_TINT: Array[float] = [0.76, 1.18, 0.8]
const ACCENT_COUNTS: Dictionary = {"burned_house": [1, 1, 1], "burned_trees": [2, 3, 5], "charred_beams": [1, 2, 3], "debris": [1, 2, 3], "fallen_trees": [1, 3, 6], "ruined_barn": [1, 1, 1], "stumps": [1, 3, 6]}

const BASE_TABLE: Array = [
	[1.0, -1.0, 1.0, 1.0, 1.0, 1.0, 0.6, 0.5, 0.9, 1.0],
	[1.0, -1.0, 1.0, 1.0, 1.0, 1.0, 0.6, 0.5, 0.9, 1.0],
	[2.0, 1.0, 0.98, 1.03, 0.96, 1.0, 0.6, 0.6, 0.9, 1.0],
	[1.0, -1.0, 0.97, 1.0, 0.96, 0.6, 0.4, 0.5, 0.9, 1.0],
	[0.0, -1.0, 1.03, 1.02, 0.94, 1.2, 0.7, 0.6, 0.9, 0.0],
	[0.0, -1.0, 1.12, 1.02, 0.84, 1.2, 0.7, 0.4, 0.9, 0.0],
	[10.0, -1.0, 1.03, 0.93, 1.02, 1.0, 0.7, 0.6, 0.9, 0.0],
	[14.0, -1.0, 1.04, 1.0, 0.9, 1.0, 0.8, 0.5, 0.95, 0.0],
	[14.0, -1.0, 0.98, 0.96, 0.9, 1.0, 0.8, 0.5, 0.95, 0.0],
	[1.0, -1.0, 0.98, 1.0, 0.96, 1.0, 0.6, 0.5, 0.9, 0.0],
	[14.0, -1.0, 1.0, 0.96, 0.94, 1.0, 0.8, 0.5, 0.95, 0.0],
	[14.0, -1.0, 1.0, 1.0, 0.93, 1.0, 0.8, 0.5, 0.95, 0.0],
	[1.0, 0.0, 1.0, 1.02, 0.95, 1.0, 0.6, 0.5, 0.9, 1.0],
	[0.0, 3.0, 1.04, 1.0, 0.92, 1.1, 0.7, 0.4, 0.95, 0.0],
	[2.0, 8.0, 0.93, 1.0, 0.93, 1.0, 0.6, 0.6, 0.7, 0.0],
	[8.0, -1.0, 1.0, 1.0, 1.0, 1.0, 0.6, 0.5, 0.45, 0.0],
	[9.0, -1.0, 1.0, 1.0, 1.0, 1.0, 0.3, 0.5, 0.95, 0.0],
	[9.0, -1.0, 1.04, 1.01, 0.95, 2.0, 0.9, 0.5, 0.95, 0.0],
	[9.0, -1.0, 1.16, 1.16, 1.16, 1.0, 0.3, 0.2, 0.8, 0.0],
	[7.0, 11.0, 1.0, 1.0, 1.0, 1.0, 0.7, 0.5, 0.9, 0.0],
	[13.0, -1.0, 1.0, 1.0, 1.0, 1.0, 0.9, 0.5, 0.95, 0.0],
	[6.0, 3.0, 1.0, 1.0, 1.0, 1.0, 0.6, 0.5, 0.95, 0.0],
	[6.0, -1.0, 1.12, 0.95, 0.88, 1.0, 0.5, 0.6, 0.8, 0.0],
	[14.0, 6.0, 0.86, 0.83, 0.81, 1.0, 0.6, 0.5, 0.95, 0.0],
	[8.0, 6.0, 0.76, 0.73, 0.72, 1.0, 0.5, 0.4, 0.6, 0.0],
	[3.0, -1.0, 1.2, 1.2, 1.24, 1.0, 0.4, 0.15, 0.95, 0.0],
	[12.0, -1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.5, 0.95, 0.0],
	[6.0, -1.0, 0.76, 0.76, 0.79, 1.0, 0.5, 0.2, 0.95, 0.0],
	[1.0, -1.0, 1.0, 1.0, 1.0, 1.0, 0.6, 0.5, 0.9, 0.0],
	[4.0, 5.0, 0.97, 0.96, 0.94, 1.0, 0.7, 0.5, 0.95, 0.0],
	[10.0, -1.0, 0.93, 1.06, 0.91, 1.0, 0.6, 0.6, 0.9, 0.0],
]

const STATE_TABLE: Array = [
	[1.0, 1.0, 1.0, 0.0, 0.0, 0.0],
	[1.1, 1.05, 0.9, 0.1, 0.0, 0.0],
	[1.03, 1.0, 0.94, 0.08, 0.0, 0.0],
	[1.05, 0.98, 0.88, 0.3, 0.0, 1.0],
	[0.8, 0.79, 0.79, 0.45, 0.5, 1.0],
	[1.0, 1.0, 1.0, 0.0, 0.0, 0.0],
	[1.0, 1.0, 1.0, 0.0, 0.0, 0.0],
]

const ACCENT_TABLE: Array = [
	[-1.0, 1.0, 1.0, 1.0, 0.0, 1.0, 0.0],
	[-1.0, 1.12, 1.08, 0.88, 0.45, 6.0, 40.0],
	[-1.0, 0.9, 0.97, 0.88, 0.35, 5.0, 50.0],
	[-1.0, 1.12, 1.1, 1.0, 0.45, 6.0, 40.0],
	[-1.0, 0.85, 0.92, 0.84, 0.35, 8.0, 4.0],
	[-1.0, 0.83, 0.9, 0.81, 0.3, 8.0, 0.0],
	[-1.0, 0.86, 0.9, 0.83, 0.35, 8.0, 4.0],
	[-1.0, 0.95, 0.93, 1.02, 0.3, 6.0, 25.0],
	[-1.0, 0.86, 0.93, 0.84, 0.4, 6.0, 30.0],
	[-1.0, 0.83, 0.88, 0.81, 0.4, 7.0, 5.0],
	[-1.0, 1.06, 0.93, 0.95, 0.3, 7.0, 4.0],
	[-1.0, 0.81, 0.87, 0.81, 0.5, 10.0, 3.0],
	[-1.0, 0.96, 1.02, 0.89, 0.3, 5.0, 35.0],
	[-1.0, 0.93, 1.04, 0.87, 0.4, 7.0, 20.0],
	[-1.0, 1.08, 1.06, 0.85, 0.4, 7.0, 5.0],
	[-1.0, 0.97, 0.98, 0.85, 0.4, 6.0, 30.0],
	[11.0, 1.0, 1.0, 1.0, 0.4, 9.0, 1.0],
	[11.0, 1.0, 1.0, 1.0, 0.35, 5.0, 6.0],
	[-1.0, 0.9, 0.87, 0.84, 0.1, 12.0, 0.0],
	[-1.0, 0.9, 0.87, 0.84, 0.1, 12.0, 0.0],
	[-1.0, 0.82, 0.8, 0.8, 0.15, 12.0, 0.0],
	[-1.0, 0.92, 0.89, 0.85, 0.1, 12.0, 0.0],
	[-1.0, 0.84, 0.82, 0.8, 0.1, 12.0, 0.0],
	[-1.0, 0.94, 0.92, 0.88, 0.05, 12.0, 0.0],
	[-1.0, 0.82, 0.8, 0.8, 0.15, 12.0, 0.0],
]

const ROAD_TABLE: Array = [
	[6.0, 1.04, 1.0, 0.92, 0.3, 0.35, 0.0, 2.6, 1.0, 1.0, 0.3, 0.0, 0.0],
	[6.0, 1.04, 1.0, 0.92, 0.3, 0.35, 0.0, 2.6, 1.0, 1.0, 0.3, 0.0, 0.0],
	[6.0, 1.02, 1.0, 0.96, 0.35, 0.4, 0.0, 2.6, 0.9, 1.0, 0.45, 0.0, 0.0],
	[19.0, 0.99, 0.99, 1.0, 0.12, 0.08, 0.0, 3.4, 1.6, 0.0, 0.0, 0.0, 1.0],
	[20.0, 0.98, 0.98, 0.99, 0.12, 0.08, 0.0, 1.8, 1.8, 0.0, 0.0, 0.0, 1.0],
	[19.0, 0.99, 0.96, 0.9, 0.15, 0.2, 0.2, 3.4, 1.6, 0.0, 0.0, 0.3, 1.0],
	[24.0, 1.08, 1.08, 1.06, 0.1, 0.06, 0.0, 3.5, 1.0, 0.0, 0.0, 0.0, 1.0],
	[11.0, 1.0, 1.0, 1.0, 0.3, 0.3, 0.3, 2.4, 1.3, 0.0, 0.0, 0.0, 0.0],
	[7.0, 1.0, 0.99, 0.97, 0.25, 0.3, 0.2, 2.2, 1.1, 1.0, 0.0, 0.0, 0.0],
	[6.0, 0.98, 0.93, 0.88, 0.3, 0.35, 0.0, 2.6, 1.2, 2.0, 0.24, 0.0, 0.0],
	[9.0, 1.0, 1.0, 1.0, 0.45, 0.5, 0.0, 3.0, 0.8, 1.0, 0.0, 0.0, 0.0],
	[8.0, 0.92, 0.92, 0.92, 0.4, 0.5, 0.0, 2.6, 1.0, 2.0, 0.0, 0.0, 0.0],
	[19.0, 0.99, 0.99, 1.0, 0.12, 0.08, 0.0, 3.4, 1.6, 0.0, 0.0, 0.0, 1.0],
	[20.0, 0.98, 0.98, 0.99, 0.12, 0.08, 0.0, 1.8, 1.8, 0.0, 0.0, 0.0, 1.0],
	[19.0, 0.92, 0.93, 0.96, 0.12, 0.08, 0.0, 3.4, 1.0, 0.0, 0.0, 0.0, 1.0],
	[20.0, 0.98, 0.98, 0.99, 0.12, 0.08, 0.0, 1.8, 1.8, 0.0, 0.0, 0.0, 1.0],
]

const ROAD_CONDITION_TABLE: Array = [
	[0.0, 0.7, 0.0, 0.0],
	[0.25, 1.2, 0.0, 0.0],
	[0.0, 1.0, 0.3, 0.0],
	[0.15, 1.2, 0.1, 0.25],
]

const FLOOR_TABLE: Array = [
	[19.0, 1.0, 1.0, 1.0, 0.0],
	[20.0, 1.0, 1.0, 1.0, 0.0],
	[21.0, 1.0, 1.0, 1.0, 0.0],
	[22.0, 1.0, 1.0, 1.0, 0.0],
	[23.0, 1.0, 1.0, 1.0, 0.0],
	[6.0, 1.0, 1.0, 1.0, 0.0],
	[26.0, 1.0, 1.0, 1.0, 0.0],
	[23.0, 1.0, 1.0, 1.0, 0.0],
	[25.0, 1.0, 1.0, 1.0, 0.0],
	[9.0, 1.0, 1.0, 1.0, 0.0],
	[19.0, 0.9, 0.9, 0.9, 1.0],
	[8.0, 1.0, 1.0, 1.0, 0.0],
	[8.0, 0.55, 0.5, 0.42, 0.0],
	[-1.0, 1.0, 1.0, 1.0, 0.0],
]

const PEOPLE_TABLE: Array = [
	[1.15, 1.15, 1.1, 1.6, 0.04, 0.05],
	[0.55, 0.62, 0.58, 1.8, 0.03, 0.1],
	[0.85, 0.85, 0.85, 0.9, 0.08, 0.35],
	[1.1, 1.1, 1.06, 2.2, 0.05, 0.25],
	[1.15, 0.85, 0.7, 0.7, 0.06, 0.15],
	[0.55, 0.5, 0.42, 1.0, 0.12, 0.6],
	[0.45, 0.42, 0.38, 1.2, 0.12, 0.6],
	[1.0, 1.0, 1.0, 1.0, 0.0, 0.3],
	[1.0, 1.0, 1.0, 1.0, 0.06, 0.3],
]

const ROCK_TABLE: Array = [
	[-1.0, 1.35, 0.8, 0.55, 1.0],
	[17.0, 1.25, 0.95, 0.65, 1.0],
	[-1.0, 0.8, 0.95, 1.1, 1.0],
	[-1.0, 0.8, 0.68, 0.55, 1.0],
	[-1.0, 1.45, 1.45, 1.4, 1.0],
	[16.0, 1.0, 1.0, 1.0, 1.0],
	[17.0, 1.4, 1.35, 1.25, 1.0],
	[17.0, 0.6, 0.65, 0.78, 2.0],
	[18.0, 1.0, 1.0, 1.0, 1.0],
	[12.0, 1.0, 1.0, 1.0, 1.0],
	[-1.0, 0.38, 0.33, 0.3, 1.0],
	[12.0, 1.0, 1.0, 1.0, 1.0],
]

const ROCK_TINT_TABLE: Array = [
	[0.85, 0.85, 0.87],
	[0.35, 0.35, 0.37],
	[1.3, 1.3, 1.3],
	[1.3, 0.7, 0.55],
	[0.8, 0.65, 0.5],
	[1.25, 1.1, 0.6],
	[0.65, 0.95, 0.6],
	[1.0, 1.0, 1.0],
]

const LAYER_TABLE: Array = [
	[0.379, 0.426, 0.188, 0.75, 0.85, 1.15],
	[0.267, 0.359, 0.158, 0.75, 0.85, 1.15],
	[0.256, 0.287, 0.116, 0.75, 0.85, 1.15],
	[0.598, 0.576, 0.343, 0.75, 0.85, 1.1],
	[0.406, 0.353, 0.294, 0.75, 0.85, 1.15],
	[0.568, 0.429, 0.225, 0.6, 0.85, 1.15],
	[0.482, 0.411, 0.319, 0.75, 0.85, 1.15],
	[0.701, 0.594, 0.445, 0.75, 0.95, 1.2],
	[0.463, 0.383, 0.282, 0.75, 0.9, 1.15],
	[0.611, 0.545, 0.429, 0.75, 0.95, 1.15],
	[0.435, 0.359, 0.167, 0.55, 0.85, 1.15],
	[0.492, 0.405, 0.244, 0.65, 0.85, 1.15],
	[0.311, 0.301, 0.272, 0.75, 0.7, 1.15],
	[0.388, 0.39, 0.36, 0.75, 0.85, 1.15],
	[0.329, 0.245, 0.2, 0.6, 0.85, 1.15],
	[0.478, 0.329, 0.217, 0.5, 0.85, 1.15],
	[0.708, 0.695, 0.677, 0.75, 0.85, 1.15],
	[0.461, 0.449, 0.382, 0.75, 0.85, 1.15],
	[0.062, 0.102, 0.115, 0.75, 0.85, 1.15],
	[0.627, 0.608, 0.556, 0.75, 0.85, 1.15],
	[0.603, 0.61, 0.601, 0.75, 0.85, 1.15],
	[0.714, 0.71, 0.697, 0.75, 0.85, 1.15],
	[0.676, 0.681, 0.714, 0.75, 0.85, 1.15],
	[0.574, 0.506, 0.391, 0.75, 0.85, 1.15],
	[0.714, 0.695, 0.664, 0.75, 0.85, 1.15],
	[0.378, 0.357, 0.342, 0.75, 0.85, 1.15],
	[0.43, 0.386, 0.329, 0.75, 0.85, 1.15],
	[0.783, 0.787, 0.789, 0.75, 0.85, 1.15],
]

const WARP_TABLE: Array = [
	[7.0, 40.0, 0.61],
	[2.5, 12.0, -1.13],
]

const PATCH_TABLE: Array = [
	[0.0, 0.0, 0.0],
	[0.15, 0.45, 0.7],
	[0.28, 0.52, 1.0],
	[0.3, 0.7, 1.0],
	[0.1, 0.4, 0.5],
]

const CROP_ROW_TABLE: Array = [
	[1.0, 0.55, 0.0, 1.1, 1.04, 0.84, 26.0, 1.04, 1.0, 0.92],
	[1.1, 0.5, 0.0, 0.84, 0.9, 0.76, 3.0, 1.0, 0.98, 0.96],
	[4.0, 0.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0],
	[1.2, 0.35, 1.0, 0.92, 0.98, 0.88, 0.0, 1.02, 0.97, 0.9],
	[0.9, 0.5, 0.0, 0.98, 1.04, 0.9, 26.0, 1.0, 1.0, 0.96],
]

const EDGE_TABLE: Array = [
	[0.34, 0.9, 0.9, -1.0, -1.0, 1.0, 0.0, 0.0],
	[0.24, 0.95, 0.6, 1.0, 1.0, 1.0, 4.0, 0.18],
	[0.3, 0.65, 0.2, -1.0, -1.0, 1.0, 4.0, 0.55],
	[0.22, 0.85, 0.85, 14.0, 15.0, 0.6, 15.0, 0.75],
]

const SHADER_TABLES: Array = [BASE_TABLE, STATE_TABLE, ACCENT_TABLE, ROAD_TABLE, ROAD_CONDITION_TABLE, FLOOR_TABLE, PEOPLE_TABLE, ROCK_TABLE, ROCK_TINT_TABLE, LAYER_TABLE, WARP_TABLE, PATCH_TABLE, CROP_ROW_TABLE, EDGE_TABLE]

const HELD_TABLES: Array = [ROAD_TABLE, LAYER_TABLE]

static func tables_image() -> Image:
	LapSpy_cover_codecs.lap("cover_codecs:378")
	var rows: Array[PackedFloat32Array] = []
	LapSpy_cover_codecs.lap("cover_codecs:379")
	var width: int = 1
	LapSpy_cover_codecs.lap("cover_codecs:380")
	for table: Array in SHADER_TABLES:
		LapSpy_cover_codecs.lap("cover_codecs:381")
		var flat := PackedFloat32Array()
		LapSpy_cover_codecs.lap("cover_codecs:382")
		for row: Array in table:
			LapSpy_cover_codecs.lap("cover_codecs:383")
			for value: float in row:
				LapSpy_cover_codecs.lap("cover_codecs:384")
				flat.append(value)
		LapSpy_cover_codecs.lap("cover_codecs:385")
		rows.append(flat)
		LapSpy_cover_codecs.lap("cover_codecs:386")
		width = maxi(width, flat.size())
	LapSpy_cover_codecs.lap("cover_codecs:387")
	var image := Image.create_empty(width, rows.size(), false, Image.FORMAT_RF)
	LapSpy_cover_codecs.lap("cover_codecs:388")
	for y: int in range(rows.size()):
		LapSpy_cover_codecs.lap("cover_codecs:389")
		for x: int in range(rows[y].size()):
			LapSpy_cover_codecs.lap("cover_codecs:390")
			image.set_pixel(x, y, Color(rows[y][x], 0.0, 0.0))
	LapSpy_cover_codecs.lap("cover_codecs:391")
	return image

static func held_tables() -> PackedFloat32Array:
	LapSpy_cover_codecs.lap("cover_codecs:394")
	var flat := PackedFloat32Array()
	LapSpy_cover_codecs.lap("cover_codecs:395")
	for table: Array in HELD_TABLES:
		LapSpy_cover_codecs.lap("cover_codecs:396")
		for row: Array in table:
			LapSpy_cover_codecs.lap("cover_codecs:397")
			for value: float in row:
				LapSpy_cover_codecs.lap("cover_codecs:398")
				flat.append(value)
	LapSpy_cover_codecs.lap("cover_codecs:399")
	return flat

static func all_tables() -> PackedVector4Array:
	LapSpy_cover_codecs.lap("cover_codecs:402")
	var flat := PackedFloat32Array()
	LapSpy_cover_codecs.lap("cover_codecs:403")
	for table: Array in SHADER_TABLES:
		LapSpy_cover_codecs.lap("cover_codecs:404")
		for row: Array in table:
			LapSpy_cover_codecs.lap("cover_codecs:405")
			for value: float in row:
				LapSpy_cover_codecs.lap("cover_codecs:406")
				flat.append(value)
	LapSpy_cover_codecs.lap("cover_codecs:407")
	var packed := PackedVector4Array()
	LapSpy_cover_codecs.lap("cover_codecs:408")
	for at: int in range(0, flat.size(), 4):
		LapSpy_cover_codecs.lap("cover_codecs:409")
		packed.append(Vector4(flat[at], flat[at + 1] if at + 1 < flat.size() else 0.0, flat[at + 2] if at + 2 < flat.size() else 0.0,
			flat[at + 3] if at + 3 < flat.size() else 0.0))
	LapSpy_cover_codecs.lap("cover_codecs:411")
	return packed

static func base_kind_name(n: int) -> String:
	LapSpy_cover_codecs.lap("cover_codecs:414")
	return BASE_KINDS[n] if n >= 0 and n < BASE_KINDS.size() else "unknown"

static func split_base(r: int, g: int, b: int, a: int) -> Dictionary:
	LapSpy_cover_codecs.lap("cover_codecs:417")
	return {"a": r & KIND_MASK, "b": g & KIND_MASK, "share_a": float(b) / 255.0, "state": a & STATE_MASK, "bloom": (a & BLOOM_BIT) != 0,
		"variant": (a >> VARIANT_SHIFT) & VARIANT_MASK, "row": ((r >> ROW_SHIFT) << 3) | (g >> ROW_SHIFT)}

static func row_dir(step: int) -> Vector2:
	LapSpy_cover_codecs.lap("cover_codecs:421")
	var angle: float = float(posmod(step, ROW_STEPS)) * PI / float(ROW_STEPS)
	LapSpy_cover_codecs.lap("cover_codecs:422")
	return Vector2(cos(angle), sin(angle))

static func split_region(r: int, g: int, b: int, a: int) -> Dictionary:
	LapSpy_cover_codecs.lap("cover_codecs:425")
	return {"a": r & KIND_MASK, "b": g & KIND_MASK, "share_a": float(b) / 255.0, "patch": a & PATCH_MASK}

static func is_crop(kind: int) -> bool:
	LapSpy_cover_codecs.lap("cover_codecs:428")
	return kind >= CROP_FIRST and kind <= CROP_LAST

static func split_accent(v: int) -> Dictionary:
	LapSpy_cover_codecs.lap("cover_codecs:431")
	return {"kind": v & ACCENT_KIND_MASK, "size": (v >> ACCENT_SIZE_SHIFT) & ACCENT_SIZE_MASK, "seeded": (v & ACCENT_SEEDED) != 0}

static func ground_layers_problem(texture: Texture) -> String:
	LapSpy_cover_codecs.lap("cover_codecs:434")
	var layered: TextureLayered = texture as TextureLayered
	LapSpy_cover_codecs.lap("cover_codecs:435")
	if layered == null:
		LapSpy_cover_codecs.lap("cover_codecs:436")
		return "%s is not a layered texture" % texture.resource_path
	LapSpy_cover_codecs.lap("cover_codecs:437")
	if layered.get_layers() < LAYER_COUNT:
		LapSpy_cover_codecs.lap("cover_codecs:438")
		return "%s has %d layers, the cover draws %d: layers %d and up draw their plain colour (tools/store.sh pull, the \"ground\" pack)" % [
			texture.resource_path, layered.get_layers(), LAYER_COUNT, layered.get_layers()]
	LapSpy_cover_codecs.lap("cover_codecs:440")
	return ""

static func checked_ground(maps: Dictionary[String, Texture]) -> Dictionary[String, Texture]:
	LapSpy_cover_codecs.lap("cover_codecs:443")
	for parameter: String in maps:
		LapSpy_cover_codecs.lap("cover_codecs:444")
		var problem: String = ground_layers_problem(maps[parameter])
		LapSpy_cover_codecs.lap("cover_codecs:445")
		if not problem.is_empty():
			LapSpy_cover_codecs.lap("cover_codecs:446")
			push_error("CoverCodecs: %s" % problem)
	LapSpy_cover_codecs.lap("cover_codecs:447")
	return maps

static func littered(r: int, g: int, slot: int) -> bool:
	LapSpy_cover_codecs.lap("cover_codecs:450")
	return ((g >> (LITTERED_SHIFT + slot)) & 1) != 0 if slot < 3 else ((r >> LITTERED_LAST_BIT) & 1) != 0

static func split_road(r: int, _g: int, _b: int, a: int) -> Dictionary:
	LapSpy_cover_codecs.lap("cover_codecs:453")
	return {"surface": (a >> ROAD_SURFACE_SHIFT) & ROAD_SURFACE_MASK, "condition": (r >> ROAD_CONDITION_SHIFT) & ROAD_CONDITION_MASK}
