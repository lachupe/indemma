class_name ModelSet
extends RefCounted

static var _models: Dictionary = PropNames.RULES.data["model_set"]
static var _replaced: Dictionary = _models["replaced"]
static var _light_of: Dictionary = _models["light_of"]

static func entry(piece: String) -> Dictionary:
	var name: String = _replaced.get(piece, piece)
	if GraphicsWords.light() and _light_of.has(name) and NatureKit.imported_pieces().has(_light_of[name]):
		name = _light_of[name]
	return {} if name == piece else NatureKit.imported_pieces().get(name, {})

const LEAF_CROWN: String = "m1121_leaf_crown"

static func crown_source(piece: String) -> String:
	return LEAF_CROWN if piece in NatureKit.HEDGE_CROWNS and NatureKit.has(LEAF_CROWN) else piece

static func crown_width(piece: String) -> float:
	return NatureKit.width_of(piece) if crown_source(piece) != piece else 0.0
