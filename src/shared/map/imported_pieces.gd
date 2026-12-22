class_name ImportedPieces
extends RefCounted

const _HELD: JSON = preload("res://data/props/imported_pieces.json")
const PIECES: String = "data/props/imported_pieces.json#pieces"

static func _rows() -> Dictionary:
	if _HELD == null or not _HELD.data is Dictionary:
		return {}
	return (_HELD.data as Dictionary).get("pieces", {})

static func names() -> Array:
	return TableParts.names(PIECES, _rows())

static func has(piece: String) -> bool:
	return TableParts.has(PIECES, _rows(), piece)

static func row(piece: String) -> Dictionary:
	return TableParts.row(PIECES, _rows(), piece)

static func value(piece: String, field: String, default: Variant = null) -> Variant:
	return TableParts.value(PIECES, _rows(), piece, field, default)

static func column(field: String) -> Dictionary:
	return TableParts.column(PIECES, _rows(), field)

static func rows() -> Dictionary:
	return TableParts.whole(PIECES, _rows())

static func way_head(piece: String) -> bool:
	return not piece.is_empty() and bool(value(piece, "way_head", false))
