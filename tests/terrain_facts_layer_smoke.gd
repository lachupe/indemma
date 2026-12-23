# tier: fast
extends "res://tests/test_support.gd"


const HAND: String = "res://data/world/terrain_facts_hand.json"
const KINDS: Array = ["rise", "peak", "valley", "river", "storey"]

var failed: bool = false

func read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func key_like(key: Variant) -> bool:
	var text: String = str(key)
	return text.begins_with("mume:") or text.begins_with("mm:") or text.begins_with("fp:")

func run() -> void:
	var hand: Variant = read(HAND)
	check(hand is Dictionary, "terrain_facts_hand.json parses as an object")
	if hand is Dictionary:
		check_hand(hand)
	print("terrain_facts_layer_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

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
