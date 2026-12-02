# tier: fast
extends "res://tests/test_support.gd"

# FIX.800 step 5: the game's terrain_sky() (bake/steps/found_tool.gd: what the found layer leaves out of `facts.sky`) answers the
# rows of tests/fixtures/parity/terrain_sky.json as bake/sky.py does (tests/test_sky_parity.py).
#
#   ./run.sh --headless --script tests/sky_parity_smoke.gd

const FoundTool = preload("res://bake/steps/found_tool.gd")
const FIXTURE: String = "res://tests/fixtures/parity/terrain_sky.json"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var rows: Dictionary = (JsonFile.read(FIXTURE) as Dictionary).get("rows", {})
	check(not rows.is_empty(), "The fixture has rows")
	for terrain: String in rows:
		check_eq(FoundTool.terrain_sky(terrain), str(rows[terrain]), "The sky of terrain %s" % terrain)
	print("Sky parity smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
