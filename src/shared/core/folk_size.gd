class_name FolkSize
extends RefCounted

# How tall a storey and a door are for each people (folk): the game's reader of res://data/folk_sizes.json, the one home of the fact
# (docs/contracts/facts.json `folk.sizes`, ADR 0215). bake/folk.py reads the same file; neither holds a number of its own. An unknown
# or empty folk is the file's default row (mannish). tests/folk_sizes_smoke.gd holds the base to WallPieces.HEIGHT and MapRoof.RISE.

const PATH: String = "res://data/folk_sizes.json"

## The parsed file, {} where it does not read.
static func table() -> Dictionary:
	var doc: Variant = JsonFile.cached(PATH)
	return doc as Dictionary if doc is Dictionary else {}

## The row a culture word names (the file's `words`, else the word where it is a row), "" for none.
static func folk_of(word: String) -> String:
	var doc: Dictionary = table()
	var w: String = word.strip_edges().to_lower().replace("-", " ")
	var folks: Dictionary = doc.get("folks", {})
	if folks.has(w):
		return w
	var words: Dictionary = doc.get("words", {})
	return str(words.get(w, words.get(w.replace(" ", ""), "")))

## A people's row (the default's where `folk` names none), {} where the file does not read.
static func row_of(folk: String) -> Dictionary:
	var doc: Dictionary = table()
	var name: String = folk_of(folk)
	if name.is_empty():
		name = str(doc.get("default", ""))
	return (doc.get("folks", {}) as Dictionary).get(name, {})

## A storey's wall height for `folk`: k times the base storey.
static func storey(folk: String) -> float:
	return float(row_of(folk).get("k", 1.0)) * float((table().get("base", {}) as Dictionary).get("storey", 0.0))

## The roof's rise over a storey for `folk`: the row's own `rise`, else k times the base rise.
static func rise(folk: String) -> float:
	var row: Dictionary = row_of(folk)
	if row.has("rise"):
		return float(row["rise"])
	return float(row.get("k", 1.0)) * float((table().get("base", {}) as Dictionary).get("rise", 0.0))

## The tallest a one-storey building of `folk` stands: its storey and its roof's rise.
static func one_storey(folk: String) -> float:
	return storey(folk) + rise(folk)

## The least a door of `folk` stands tall.
static func door_least(folk: String) -> float:
	return float((row_of(folk).get("door_tall", [0.0, 0.0]) as Array)[0])

## The most a door of `folk` stands tall.
static func door_most(folk: String) -> float:
	return float((row_of(folk).get("door_tall", [0.0, 0.0]) as Array)[1])
