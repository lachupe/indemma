class_name ImportedPieces
extends RefCounted
const LapSpy_imported_pieces = preload("res://tools/lap_spy.gd")

const _HELD: JSON = preload("res://data/props/imported_pieces.json")
const PIECES: String = "data/props/imported_pieces.json#pieces"

static func _rows() -> Dictionary:
	LapSpy_imported_pieces.lap("imported_pieces:8")
	if _HELD == null or not _HELD.data is Dictionary:
		LapSpy_imported_pieces.lap("imported_pieces:9")
		return {}
	LapSpy_imported_pieces.lap("imported_pieces:10")
	return (_HELD.data as Dictionary).get("pieces", {})

static func names() -> Array:
	LapSpy_imported_pieces.lap("imported_pieces:13")
	return TableParts.names_of(PIECES, _rows())

static func has(piece: String) -> bool:
	LapSpy_imported_pieces.lap("imported_pieces:16")
	return TableParts.has(PIECES, _rows(), piece)

static func row(piece: String) -> Dictionary:
	LapSpy_imported_pieces.lap("imported_pieces:19")
	return TableParts.row_of(PIECES, _rows(), piece)

static func value(piece: String, field: String, default: Variant = null) -> Variant:
	LapSpy_imported_pieces.lap("imported_pieces:22")
	return TableParts.value_of(PIECES, _rows(), piece, field, default)

static func column(field: String) -> Dictionary:
	LapSpy_imported_pieces.lap("imported_pieces:25")
	return TableParts.column_of(PIECES, _rows(), field)

static func rows() -> Dictionary:
	LapSpy_imported_pieces.lap("imported_pieces:28")
	return TableParts.whole(PIECES, _rows())

static func way_head(piece: String) -> bool:
	LapSpy_imported_pieces.lap("imported_pieces:31")
	return not piece.is_empty() and bool(value(piece, "way_head", false))

static func leveled_row(path: String) -> Dictionary:
	LapSpy_imported_pieces.lap("imported_pieces:34")
	var paths: Dictionary = column("path")
	LapSpy_imported_pieces.lap("imported_pieces:35")
	for piece: String in column("lod"):
		LapSpy_imported_pieces.lap("imported_pieces:36")
		if paths.get(piece) == path:
			LapSpy_imported_pieces.lap("imported_pieces:37")
			return row(piece)
	LapSpy_imported_pieces.lap("imported_pieces:38")
	return {}
