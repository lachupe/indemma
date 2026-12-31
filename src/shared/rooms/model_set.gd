class_name ModelSet
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")

static func entry_in(piece: String, kit_light: bool) -> Dictionary:
	LapSpy.lap("model_set:5")
	var models: Dictionary = PropNames.model_set()
	LapSpy.lap("model_set:6")
	var replaced: Dictionary = models["replaced"]
	LapSpy.lap("model_set:7")
	var name: String = replaced.get(piece, piece)
	LapSpy.lap("model_set:8")
	if kit_light:
		LapSpy.lap("model_set:9")
		var light_of: Dictionary = models["light_of"]
		LapSpy.lap("model_set:10")
		if light_of.has(name) and ImportedPieces.has(str(light_of[name])):
			LapSpy.lap("model_set:11")
			name = light_of[name]
	LapSpy.lap("model_set:12")
	return {} if name == piece else ImportedPieces.row(name)

const LEAF_CROWN: String = "m1121_leaf_crown"

static func crown_source(piece: String) -> String:
	LapSpy.lap("model_set:17")
	return LEAF_CROWN if piece in NatureKit.HEDGE_CROWNS and NatureKit.has(LEAF_CROWN) else piece

static func crown_width(piece: String) -> float:
	LapSpy.lap("model_set:20")
	return NatureKit.width_of(piece) if crown_source(piece) != piece else 0.0
