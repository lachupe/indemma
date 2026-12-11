class_name FolkSize
extends RefCounted

# How tall a storey and a door are for each people (folk): the game's reader of res://data/folk_sizes.json, the one home of the fact
# (docs/contracts/facts.json `folk.sizes`, ADR 0215). bake/inputs/folk.py reads the same file; neither holds a number of its own. An unknown
# or empty folk is the file's default row (mannish). tests/folk_sizes_smoke.gd holds the base to WallPieces.HEIGHT and MapRoof.RISE.

const PATH: String = "res://data/folk_sizes.json"

## The parsed file, {} where it does not read.
static func table() -> Dictionary:
	return TypedRead.dict_of(JsonFile.cached(PATH))

## The row a culture word names (the file's `words`, else the word where it is a row), "" for none.
static func folk_of(word: String) -> String:
	var doc: Dictionary = table()
	var w: String = word.strip_edges().to_lower().replace("-", " ")
	if TypedRead.dict(doc, "folks").has(w):
		return w
	var words: Dictionary = TypedRead.dict(doc, "words")
	return TypedRead.text(words, w, TypedRead.text(words, w.replace(" ", "")))

## A people's row (the default's where `folk` names none), {} where the file does not read.
static func row_of(folk: String) -> Dictionary:
	var doc: Dictionary = table()
	var name: String = folk_of(folk)
	if name.is_empty():
		name = TypedRead.text(doc, "default")
	var row: Dictionary = TypedRead.dict(TypedRead.dict(doc, "folks"), name)
	# a people with no sizes of its own (silvan, rohan, beorning: O1, ADR 0231) is drawn at its `size_as` row's
	if not row.has("k") and row.has("size_as"):
		return TypedRead.dict(TypedRead.dict(doc, "folks"), TypedRead.text(row, "size_as"))
	return row

## A storey's wall height for `folk`: k times the base storey.
static func storey(folk: String) -> float:
	return TypedRead.num(row_of(folk), "k", 1.0) * TypedRead.num(TypedRead.dict(table(), "base"), "storey")

## The roof's rise over a storey for `folk`: the row's own `rise`, else k times the base rise.
static func rise(folk: String) -> float:
	var row: Dictionary = row_of(folk)
	if row.has("rise"):
		return TypedRead.num(row, "rise")
	return TypedRead.num(row, "k", 1.0) * TypedRead.num(TypedRead.dict(table(), "base"), "rise")

## The tallest a one-storey building of `folk` stands: its storey and its roof's rise.
static func one_storey(folk: String) -> float:
	return storey(folk) + rise(folk)

## The least a door of `folk` stands tall.
static func door_least(folk: String) -> float:
	var tall: Array = TypedRead.arr(row_of(folk), "door_tall")
	return TypedRead.num_of(tall[0]) if tall.size() > 1 else 0.0

## The most a door of `folk` stands tall.
static func door_most(folk: String) -> float:
	var tall: Array = TypedRead.arr(row_of(folk), "door_tall")
	return TypedRead.num_of(tall[1]) if tall.size() > 1 else 0.0

## The least a door of `folk` stands wide.
static func door_narrowest(folk: String) -> float:
	var wide: Array = TypedRead.arr(row_of(folk), "door_wide")
	return TypedRead.num_of(wide[0]) if wide.size() > 1 else 0.0
