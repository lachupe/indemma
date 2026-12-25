class_name SurfaceRank
extends RefCounted

enum Layer {
	LAND,
	MODEL_FLOOR,
	SURROUND_GROUND,
	FOUNDATION,
	FRAME_LAND,
	FOOT_GROUND,
	PLATE,
	PAD,
	DECK,
	WAY_PIECE,
	PROP_BASE,
	WATER,
	SHELL_FLOOR,
	WELL,
	APRON,
	COVER,
	WATER_SHEET,
	TRACK,
}

const STEP: float = 0.02
const LAND_UNDER: float = 0.3
const EASE_OVER_LAND: float = 0.06
const RANKS: Dictionary = {
	Layer.MODEL_FLOOR: -4,
	Layer.SURROUND_GROUND: -3,
	Layer.FOUNDATION: -2,
	Layer.FRAME_LAND: -1,
	Layer.FOOT_GROUND: -1,
	Layer.PLATE: 0,
	Layer.PAD: 0,
	Layer.DECK: 0,
	Layer.WAY_PIECE: 0,
	Layer.PROP_BASE: 0,
	Layer.WATER: 0,
	Layer.SHELL_FLOOR: 0,
	Layer.WELL: 1,
	Layer.APRON: 1,
	Layer.COVER: 2,
	Layer.WATER_SHEET: 2,
	Layer.TRACK: 3,
}

static func offset(layer: Layer) -> float:
	if not RANKS.has(layer):
		return -LAND_UNDER
	return float(RANKS[layer]) * STEP
