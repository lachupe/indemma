# tier: fast
extends "res://tests/test_support.gd"

# FIX.800 step 6 (ADR 0212): GemSchema and OverlaySchema answer the shared rows of tests/fixtures/parity/hand_rows.json,
# which tests/test_hand_parity.py holds the bake's and the tools' Python copies to: one rule of a hand row's validity.
#
#   ./run.sh --headless --script tests/hand_parity_smoke.gd

const FIXTURE: String = "res://tests/fixtures/parity/hand_rows.json"

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var rows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var answers: int = 0
	for name: String in rows:
		if name.begins_with("_"):
			continue
		for row: Dictionary in rows[name]:
			var value: Variant = row["value"]
			if row.has("fault"):
				var why: String = _fault(name, value)
				check(why == str(row["fault"]), "%s(%s): %s, the rows say %s" % [name, value, why, row["fault"]])
			else:
				var ok: bool = _ok(name, value)
				check(ok == bool(row["ok"]), "%s(%s): %s, the rows say %s" % [name, value, ok, row["ok"]])
			answers += 1
	check(answers > 0, "the shared rows were read")
	print("hand_parity: %d answers" % answers)
	end_test(1 if failed else 0)

func _fault(name: String, value: Variant) -> String:
	match name:
		"curtain_fault":
			return GemSchema.curtain_fault(value)
		"ditch_fault":
			return GemSchema.ditch_fault(value)
		"waterway_fault":
			return GemSchema._waterway_fault(value)
		"exact_hand_error":
			return OverlaySchema.exact_hand_error(value)
	check(false, "no game rule for %s" % name)
	return "?"

func _ok(name: String, value: Variant) -> bool:
	match name:
		"hedge_open_ok":
			return GemSchema.hedge_open_ok(value)
		"part_ok":
			return GemSchema._gem_part_ok(value)
		"water_dry":
			return OverlaySchema.valid_value("water_dry", value)
		"envelope":
			return OverlaySchema.valid_value("envelope", value)
		"envelope_side":
			return OverlaySchema.valid_envelope_side(value)
	check(false, "no game rule for %s" % name)
	return false

var failed: bool = false
