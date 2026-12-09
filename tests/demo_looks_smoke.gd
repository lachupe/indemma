# tier: fast
extends "res://tests/test_support.gd"

# The demo studio's proposed super-mob looks (data/demo/smob_proposals.json): the table loads with a
# fresh NotableMobs outside the explorer, every row has a body, and look_of draws a row with the model made for it
# (data/mobs/made_for.json, FEAT.507) or else its first installed model; a Room.Chars character called Broghha finds
# the broghha row and a player of that name none. Synthetic; needs no map.
#
#   ./run.sh --headless --script tests/demo_looks_smoke.gd

const NotableMobsScript = preload("res://src/runtime/features/notable_mobs.gd")
const TABLE: String = "res://data/demo/smob_proposals.json"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var table: Node = NotableMobsScript.new()
	check(table.load_table(TABLE), "the proposal table loads: %s" % table.error)
	check(not table.notables.is_empty(), "the table has rows")
	for key: String in table.notables:
		var entry: Dictionary = table.notables[key]
		var bound: String = table.made_for.model_of_notable(key)
		var models: Array = entry.get("models", [])
		check(bound.is_empty() != models.is_empty(), "%s: one writer of its body, the binding or its models" % key)
		var first: String = bound if not bound.is_empty() else str(models[0]) if not models.is_empty() else ""
		check(ResourceLoader.exists(first), "%s: its body %s is installed" % [key, first])
		if ResourceLoader.exists(first):
			var look: Dictionary = table.look_of(key)
			check(str(look.get("model", "")) == first, "%s: look_of gives %s, got %s" % [key, first, look.get("model", "")])
			check(str(look.get("role", "")) == "notable", "%s: the role is notable" % key)
	var found: String = table.match_key({"name": "Broghha", "type": "npc"}, "")
	check(found == "broghha", "Broghha matches the broghha row, got '%s'" % found)
	check(table.match_key({"name": "*Broghha*", "type": "player"}, "").is_empty(), "a player called Broghha is not matched")
	table.free()
	print("demo looks smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)
