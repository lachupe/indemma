# tier: fast
extends "res://tests/test_support.gd"

# FEAT.137 P1: the client's reader of the landmark registry (LandmarkRegistry), on a fixture file (tests/fixtures/landmarks_hand.json).
# No map, no shipped registry numbers:
#   - the entries are read in file order, entry(id) finds one and gives {} without;
#   - labels() lists the entries with a label fact, with their anchors; an unknown fact kind is skipped;
#   - a missing file and a broken file are empty registries, not a crash.
#
#   ./run.sh --headless --script tests/landmark_registry_smoke.gd

const FIXTURE: String = "res://tests/fixtures/landmarks_hand.json"

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var registry := LandmarkRegistry.read(FIXTURE)
	check(registry.entries().size() == 3, "three entries read: %d" % registry.entries().size())
	check(str(registry.entries()[0]["id"]) == "LM.alpha", "in file order")
	check(str(registry.entry("LM.beta").get("name", "")) == "Beta", "entry(id) finds one")
	check(registry.entry("LM.nothing").is_empty(), "entry() without it is empty")
	var labels: Array[Dictionary] = registry.labels()
	check(labels.size() == 2, "two labels (an entry without a label fact has none): %d" % labels.size())
	check(str(labels[0]["id"]) == "LM.alpha" and (labels[0]["at"] as Dictionary).get("room") == "10", "alpha is anchored to room 10")
	check(int(labels[1]["tier"]) == 2 and (labels[1]["at"] as Dictionary).has("cell"), "beta: tier 2, anchored to a cell, its unknown fact skipped")
	var broken: String = "user://landmark_registry_broken-%d.json" % OS.get_process_id()
	var file := FileAccess.open(broken, FileAccess.WRITE)
	file.store_string("{ not json")
	file.close()
	check(LandmarkRegistry.read(broken).entries().is_empty(), "a broken file is an empty registry")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(broken))
	check(LandmarkRegistry.read("res://tests/fixtures/no_such_registry.json").entries().is_empty(), "a missing file is an empty registry")
	end_test(1 if failed else 0)

var failed: bool = false
