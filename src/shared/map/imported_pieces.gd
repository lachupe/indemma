class_name ImportedPieces
extends RefCounted

const PATH: String = "res://data/props/imported_pieces.json"
const HELD: JSON = preload(PATH)

static func all() -> Dictionary:
	if HELD == null or not HELD.data is Dictionary:
		return {}
	return (HELD.data as Dictionary).get("pieces", {})

static func way_head(piece: String) -> bool:
	return not piece.is_empty() and bool((all().get(piece, {}) as Dictionary).get("way_head", false))
