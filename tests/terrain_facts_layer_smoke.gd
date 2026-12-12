# tier: map
extends "res://tests/test_support.gd"


const FACTS: String = "res://data/world/terrain_facts.json"
const HAND: String = "res://data/world/terrain_facts_hand.json"
const KINDS: Array = ["rise", "peak", "valley", "river", "storey"]
const SOURCES: Array = ["room_desc"]
const FIELDS: Array = ["id", "kind", "a", "b", "value", "sigma", "source", "evidence", "rev", "area"]

var failed: bool = false

func read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func key_like(key: Variant) -> bool:
	var text: String = str(key)
	return text.begins_with("mume:") or text.begins_with("mm:") or text.begins_with("fp:")

func run() -> void:
	if not FileAccess.file_exists(FACTS):
		print("WARN: no %s: step 1t's output, in the world pack from the next release bake" % FACTS)
		return
	var data: Variant = read(FACTS)
	check(data is Dictionary, "terrain_facts.json parses as an object")
	if data is Dictionary:
		check_facts(data)
	var hand: Variant = read(HAND)
	check(hand is Dictionary, "terrain_facts_hand.json parses as an object")
	if hand is Dictionary:
		check_hand(hand)
	print("terrain_facts_layer_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func check_facts(data: Dictionary) -> void:
	check(int(data.get("schema", 0)) == 1, "facts: schema 1")
	check(data.get("areas") is Dictionary and not (data["areas"] as Dictionary).is_empty(), "facts: an areas table")
	check(data.get("facts") is Array, "facts: a facts list")
	if not (data.get("facts") is Array and data.get("areas") is Dictionary):
		return
	var areas: Dictionary = data["areas"]
	var seen: Dictionary = {}
	var counts: Dictionary = {}
	for item: Variant in data["facts"]:
		check(item is Dictionary, "a fact is an object")
		if not item is Dictionary:
			continue
		var f: Dictionary = item
		var id: String = str(f.get("id", ""))
		for field: String in FIELDS:
			check(f.has(field), "%s has the field %s" % [id, field])
		check(not id.is_empty() and not seen.has(id), "%s: a unique id" % id)
		seen[id] = true
		check(str(f.get("kind", "")) in KINDS, "%s: kind %s is one of %s" % [id, f.get("kind"), KINDS])
		check(str(f.get("source", "")) in SOURCES, "%s: source %s is valid (never hand)" % [id, f.get("source")])
		check(not str(f.get("evidence", "")).strip_edges().is_empty(), "%s has evidence" % id)
		check(not str(f.get("rev", "")).is_empty(), "%s has a rev" % id)
		check(key_like(f.get("a")), "%s: a is an overlay key" % id)
		var two: bool = str(f.get("kind", "")) in ["rise", "storey"]
		check(f.get("b") == null if not two else key_like(f.get("b")), "%s: b is %s" % [id, "a key" if two else "null"])
		check(typeof(f.get("value")) in [TYPE_INT, TYPE_FLOAT], "%s: a number value" % id)
		check(typeof(f.get("sigma")) in [TYPE_INT, TYPE_FLOAT] and float(f.get("sigma", 0.0)) > 0.0, "%s: sigma above 0" % id)
		check(areas.has(f.get("area", "")), "%s: its area %s is in the areas table" % [id, f.get("area")])
		counts[f.get("area", "")] = int(counts.get(f.get("area", ""), 0)) + 1
	for name: String in areas:
		check(int((areas[name] as Dictionary).get("facts", -1)) == int(counts.get(name, 0)), "area %s: the count of its facts agrees" % name)

func check_hand(hand: Dictionary) -> void:
	check(int(hand.get("schema", 0)) == 1, "hand: schema 1")
	check(hand.get("about") is String and not str(hand["about"]).is_empty(), "hand: an about text")
	check(hand.get("facts") is Array, "hand: facts is a list")
	check(hand.get("veto") is Array, "hand: veto is a list")
	check(hand.get("height") is Dictionary, "hand: height is an object")
	check(not hand.has("generated_by"), "hand: no tool wrote this file")
	if hand.get("facts") is Array:
		for item: Variant in hand["facts"]:
			check(item is Dictionary, "a hand fact is an object")
			if item is Dictionary:
				var f: Dictionary = item
				check(str(f.get("kind", "")) in KINDS + ["height", "order"], "hand fact %s: a valid kind" % f.get("id"))
				check(key_like(f.get("a")), "hand fact %s: a is an overlay key" % f.get("id"))
				check(not str(f.get("evidence", "")).strip_edges().is_empty(), "hand fact %s has evidence" % f.get("id"))
	if hand.get("veto") is Array:
		for id: Variant in hand["veto"]:
			check(id is String and not str(id).is_empty(), "a veto names a fact id")
	if hand.get("height") is Dictionary:
		for key: Variant in hand["height"]:
			check(key_like(key), "hand height %s: an overlay key" % key)
			check(typeof(hand["height"][key]) in [TYPE_INT, TYPE_FLOAT], "hand height %s: a number" % key)
