# tier: fast
extends "res://tests/test_support.gd"

const FIXTURE: String = "res://tests/fixtures/parity/terrain_sky.json"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var rows: Dictionary = (JsonFile.read(FIXTURE) as Dictionary).get("rows", {})
	check(not rows.is_empty(), "The fixture has rows")
	for terrain: String in rows:
		check_eq(SkyRule.terrain_sky(terrain), str(rows[terrain]), "The sky of terrain %s" % terrain)
	print("Sky parity smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
