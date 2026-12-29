class_name ModelSet
extends RefCounted

static func entry_in(piece: String, kit_light: bool) -> Dictionary:
	var models: Dictionary = PropNames.model_set()
	var replaced: Dictionary = models["replaced"]
	var name: String = replaced.get(piece, piece)
	if kit_light:
		var light_of: Dictionary = models["light_of"]
		if light_of.has(name) and ImportedPieces.has(str(light_of[name])):
			name = light_of[name]
	return {} if name == piece else ImportedPieces.row(name)

static func drawn_piece(piece: String, light: bool = GraphicsWords.light()) -> String:
	if not light:
		return piece
	var models := PropNames.model_set()
	var full := TypedRead.text(TypedRead.dict(models, "replaced"), piece, piece)
	var placed := TypedRead.text(TypedRead.dict(models, "light_of"), full, full)
	var pairs := TypedRead.dict(models, "light_pairs")
	return TypedRead.text(pairs, full, TypedRead.text(pairs, placed, piece))

const LEAF_CROWN: String = "m1121_leaf_crown"

static func crown_source(piece: String) -> String:
	return LEAF_CROWN if piece in NatureKit.HEDGE_CROWNS and NatureKit.has(LEAF_CROWN) else piece

static func crown_width(piece: String) -> float:
	return NatureKit.width_of(piece) if crown_source(piece) != piece else 0.0
