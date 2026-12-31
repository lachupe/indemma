class_name FolkSize
extends RefCounted
const LapSpy_folk_size = preload("res://tools/lap_spy.gd")

# How tall a storey and a door are for each people (folk): the game's reader of res://data/folk_sizes.json, the one home of the fact
# (docs/contracts/facts.json `folk.sizes`, ADR 0215). bake/inputs/folk.py reads the same file; neither holds a number of its own. An unknown
# or empty folk is the file's default row (mannish). tests/folk_sizes_smoke.gd holds the base to WallPieces.HEIGHT and MapRoof.RISE.

const PATH: String = "res://data/folk_sizes.json"

## The parsed file, {} where it does not read.
static func table() -> Dictionary:
	LapSpy_folk_size.lap("folk_size:12")
	return TypedRead.dict_of(JsonFile.cached(PATH))

## The row a culture word names (the file's `words`, else the word where it is a row), "" for none.
static func folk_of(word: String) -> String:
	LapSpy_folk_size.lap("folk_size:16")
	var doc: Dictionary = table()
	LapSpy_folk_size.lap("folk_size:17")
	var w: String = word.strip_edges().to_lower().replace("-", " ")
	LapSpy_folk_size.lap("folk_size:18")
	if TypedRead.dict(doc, "folks").has(w):
		LapSpy_folk_size.lap("folk_size:19")
		return w
	LapSpy_folk_size.lap("folk_size:20")
	var words: Dictionary = TypedRead.dict(doc, "words")
	LapSpy_folk_size.lap("folk_size:21")
	return TypedRead.text(words, w, TypedRead.text(words, w.replace(" ", "")))

## A people's row (the default's where `folk` names none), {} where the file does not read.
static func row_of(folk: String) -> Dictionary:
	LapSpy_folk_size.lap("folk_size:25")
	var doc: Dictionary = table()
	LapSpy_folk_size.lap("folk_size:26")
	var name: String = folk_of(folk)
	LapSpy_folk_size.lap("folk_size:27")
	if name.is_empty():
		LapSpy_folk_size.lap("folk_size:28")
		name = TypedRead.text(doc, "default")
	LapSpy_folk_size.lap("folk_size:29")
	var row: Dictionary = TypedRead.dict(TypedRead.dict(doc, "folks"), name)
	# a people with no sizes of its own (silvan, rohan, beorning: O1, ADR 0231) is drawn at its `size_as` row's
	LapSpy_folk_size.lap("folk_size:31")
	if not row.has("k") and row.has("size_as"):
		LapSpy_folk_size.lap("folk_size:32")
		return TypedRead.dict(TypedRead.dict(doc, "folks"), TypedRead.text(row, "size_as"))
	LapSpy_folk_size.lap("folk_size:33")
	return row

## A storey's wall height for `folk`: k times the base storey.
static func storey(folk: String) -> float:
	LapSpy_folk_size.lap("folk_size:37")
	return TypedRead.num(row_of(folk), "k", 1.0) * TypedRead.num(TypedRead.dict(table(), "base"), "storey")

## The roof's rise over a storey for `folk`: the row's own `rise`, else k times the base rise.
static func rise(folk: String) -> float:
	LapSpy_folk_size.lap("folk_size:41")
	var row: Dictionary = row_of(folk)
	LapSpy_folk_size.lap("folk_size:42")
	if row.has("rise"):
		LapSpy_folk_size.lap("folk_size:43")
		return TypedRead.num(row, "rise")
	LapSpy_folk_size.lap("folk_size:44")
	return TypedRead.num(row, "k", 1.0) * TypedRead.num(TypedRead.dict(table(), "base"), "rise")

## The tallest a one-storey building of `folk` stands: its storey and its roof's rise.
static func one_storey(folk: String) -> float:
	LapSpy_folk_size.lap("folk_size:48")
	return storey(folk) + rise(folk)

## The least a door of `folk` stands tall.
static func door_least(folk: String) -> float:
	LapSpy_folk_size.lap("folk_size:52")
	var tall: Array = TypedRead.arr(row_of(folk), "door_tall")
	LapSpy_folk_size.lap("folk_size:53")
	return TypedRead.num_of(tall[0]) if tall.size() > 1 else 0.0

## The most a door of `folk` stands tall.
static func door_most(folk: String) -> float:
	LapSpy_folk_size.lap("folk_size:57")
	var tall: Array = TypedRead.arr(row_of(folk), "door_tall")
	LapSpy_folk_size.lap("folk_size:58")
	return TypedRead.num_of(tall[1]) if tall.size() > 1 else 0.0

## The least a door of `folk` stands wide.
static func door_narrowest(folk: String) -> float:
	LapSpy_folk_size.lap("folk_size:62")
	var wide: Array = TypedRead.arr(row_of(folk), "door_wide")
	LapSpy_folk_size.lap("folk_size:63")
	return TypedRead.num_of(wide[0]) if wide.size() > 1 else 0.0
