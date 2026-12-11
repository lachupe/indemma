class_name Vocab
extends RefCounted

# The vocabularies the client and the Python tools share, read from data/vocab/*.json (ARCH.6): the terrain kinds (named sets of
# MMapper terrain names) and the step words (what the words of a room say about how high a way up or down is). bake/shared/vocab.py reads
# the same files; tests/test_vocab_parity.py and tests/vocab_parity_smoke.gd compare the readers with the files. A file that cannot
# be read is an error, not an empty set: a set emptied by a missing file would change what the world draws. The files are read once
# per process (JsonFile.fixed(); no static variable here), so a hot path may ask on every call; the arrays returned are the
# caller's own.
#
#   Vocab.terrain("enclosed")       Array[String], in the file's order
#   Vocab.step_rows("elevation")    [[word, step, pattern]] strongest first (MapElevation's STEP_WORDS table)
#   Vocab.step_default("elevation")
#   Vocab.directions(4)             Array[String]: the first 4 of directions.json's order (the compass); no count: all six
#   Vocab.letters()                 Dictionary[String, String]: {name: letter}, in that order
#   Vocab.opposite()                Dictionary[String, String]: {name: opposite name}

const DIR: String = "res://data/vocab/"

static func table(name: String) -> Dictionary:
	var parsed: Variant = JsonFile.fixed(DIR + name + ".json")
	if not parsed is Dictionary:
		push_error("Vocab: %s%s.json is missing or not an object" % [DIR, name])
		return {}
	return parsed

static func terrain(kind: String) -> Array[String]:
	var out: Array[String] = []
	var names: Variant = table("terrain_kinds").get(kind)
	if not names is Array:
		push_error("Vocab: terrain_kinds.json has no set %s" % kind)
		return out
	for name: Variant in names:
		out.append(str(name))
	return out

static func step_rows(which: String) -> Array:
	var out: Array = []
	for row: Dictionary in TypedRead.arr(TypedRead.dict(table("step_words"), which), "rows"):
		out.append([str(row["word"]), TypedRead.num(row, "step"), str(row["pattern"])])
	return out

static func step_default(which: String) -> float:
	return TypedRead.num(TypedRead.dict(table("step_words"), which), "default")

static func directions(count: int = 6) -> Array[String]:
	var out: Array[String] = []
	var order: Variant = table("directions").get("order")
	if not order is Array:
		push_error("Vocab: directions.json has no order")
		return out
	var listed: Array = order
	for name: Variant in listed.slice(0, count):
		out.append(str(name))
	return out

static func letters(count: int = 6) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	var spec: Dictionary = table("directions").get("letter", {})
	for name: String in directions(count):
		out[name] = str(spec.get(name, ""))
	return out

static func opposite(count: int = 6) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	var spec: Dictionary = table("directions").get("opposite", {})
	for name: String in directions(count):
		out[name] = str(spec.get(name, ""))
	return out
