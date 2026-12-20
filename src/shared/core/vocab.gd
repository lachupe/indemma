class_name Vocab
extends RefCounted

const DIR: String = "res://data/vocab/"

static func table(name: String) -> Dictionary:
	var parsed: Variant = JsonFile.fixed(DIR + name + ".json")
	if not parsed is Dictionary:
		push_error("Vocab: %s%s.json is missing or not an object" % [DIR, name])
		return {}
	return parsed

static func _terrain_names(kind: String) -> Array:
	var names: Variant = table("terrain_kinds").get(kind)
	if not names is Array:
		push_error("Vocab: terrain_kinds.json has no set %s" % kind)
		return []
	return names

static func has_terrain(kind: String, terrain_name: String) -> bool:
	return terrain_name in _terrain_names(kind)

static func terrain(kind: String) -> Array[String]:
	var out: Array[String] = []
	for name: Variant in _terrain_names(kind):
		out.append(str(name))
	return out

static func ground_colours() -> Dictionary:
	return TypedRead.dict(table("ground_colours"), "colours")

static func ground_colour(terrain: String) -> String:
	return str(ground_colours().get(terrain, ground_colour_none()))

static func ground_colour_none() -> String:
	return str(table("ground_colours").get("none", ""))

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
