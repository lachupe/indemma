# tier: fast
extends "res://tests/test_support.gd"

# FEAT.287: GemSchema.gem_fault() holds every row of the special places' hand layer (data/overlays/gems_hand.json):
#   - every shipped row is sound;
#   - the sound fixture rows pass and every bad one is refused for its own reason (tests/fixtures/gems_rows.json, which
#     tests/test_gems.py holds the bake's reader to, so the two readers keep one rule).
#
#   ./run.sh --headless --script tests/gems_schema_smoke.gd

const FIXTURE: String = "res://tests/fixtures/gems_rows.json"

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var shipped: Variant = JSON.parse_string(FileAccess.get_file_as_string(GemSchema.GEMS_LAYER))
	check(shipped is Dictionary and (shipped as Dictionary).get("gems") is Array, "gems_hand.json has a list of gems")
	if shipped is Dictionary:
		for row: Variant in (shipped as Dictionary).get("gems", []):
			var why: String = GemSchema.gem_fault(row)
			check(why.is_empty(), "shipped row %s: %s" % [(row as Dictionary).get("id", "?") if row is Dictionary else "?", why])
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var good: Dictionary = fixture["good"]
	check(GemSchema.gem_fault(good).is_empty(), "the good row passes: %s" % GemSchema.gem_fault(good))
	for case: Dictionary in fixture["good_too"]:
		var why: String = GemSchema.gem_fault(_changed(good, case))
		check(why.is_empty(), "a sound variant passes (%s): %s" % [case, why])
	for case: Dictionary in fixture["bad"]:
		var why: String = GemSchema.gem_fault(_changed(good, case))
		check(not why.is_empty() and str(case["why"]) in why, "refused for %s (%s): %s" % [case["why"], case, why])
	end_test(1 if failed else 0)

func _changed(good: Dictionary, case: Dictionary) -> Dictionary:
	var row: Dictionary = good.duplicate(true)
	for key: Variant in case.get("set", {}):
		row[key] = case["set"][key]
	for key: Variant in case.get("drop", []):
		row.erase(key)
	return row

var failed: bool = false
