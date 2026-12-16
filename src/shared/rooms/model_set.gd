class_name ModelSet
extends RefCounted

static func entry(piece: String) -> Dictionary:
	return entry_in(piece, GraphicsWords.light())

static func entry_in(piece: String, kit_light: bool) -> Dictionary:
	var models: Dictionary = PropNames.RULES.data["model_set"]
	var replaced: Dictionary = models["replaced"]
	var name: String = replaced.get(piece, piece)
	if kit_light:
		var light_of: Dictionary = models["light_of"]
		if light_of.has(name) and NatureKit.imported_pieces().has(light_of[name]):
			name = light_of[name]
	return {} if name == piece else NatureKit.imported_pieces().get(name, {})

const LEAF_CROWN: String = "m1121_leaf_crown"

static func crown_source(piece: String) -> String:
	return LEAF_CROWN if piece in NatureKit.HEDGE_CROWNS and NatureKit.has(LEAF_CROWN) else piece

static func crown_width(piece: String) -> float:
	return NatureKit.width_of(piece) if crown_source(piece) != piece else 0.0
