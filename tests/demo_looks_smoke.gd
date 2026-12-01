# tier: fast
extends "res://tests/test_support.gd"

# The demo studio's proposed super-mob looks (data/demo/smob_proposals.json): the table loads with a
# fresh NotableMobs outside the explorer, all 36 rows are there, every row's first model is
# installed, look_of gives each row its model, and a Room.Chars character called Broghha finds the
# broghha row and its Dunlending body. Synthetic; needs no map.
#
#   ./run.sh --headless --script tests/demo_looks_smoke.gd

const NotableMobsScript = preload("res://src/runtime/features/notable_mobs.gd")
const TABLE: String = "res://data/demo/smob_proposals.json"
const ROWS: int = 36

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var table: Node = NotableMobsScript.new()
	check(table.load_table(TABLE), "the proposal table loads: %s" % table.error)
	check(table.notables.size() == ROWS, "all %d rows load, got %d" % [ROWS, table.notables.size()])
	for key: String in table.notables:
		var entry: Dictionary = table.notables[key]
		var models: Array = entry.get("models", [])
		check(not models.is_empty(), "%s names a model" % key)
		if models.is_empty():
			continue
		var first: String = str(models[0])
		check(ResourceLoader.exists(first), "%s: its first model %s is installed" % [key, first])
		if ResourceLoader.exists(first):
			var look: Dictionary = table.look_of(key)
			check(str(look.get("model", "")) == first, "%s: look_of gives %s, got %s" % [key, first, look.get("model", "")])
			check(str(look.get("role", "")) == "notable", "%s: the role is notable" % key)
	var found: String = table.match_key({"name": "Broghha", "type": "npc"}, "")
	check(found == "broghha", "Broghha matches the broghha row, got '%s'" % found)
	var look: Dictionary = table.look_of(found)
	check(str(look.get("model", "")).get_file().begins_with("Dunlending_"), "Broghha's look is a Dunlending body (TODO A.18), got %s" % look.get("model", ""))
	check(table.match_key({"name": "*Broghha*", "type": "player"}, "").is_empty(), "a player called Broghha is not matched")
	table.free()
	print("demo looks smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)
